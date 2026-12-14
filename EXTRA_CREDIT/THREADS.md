# 2. Threads

## 2.1 How it worked before (default xv6)

**Default xv6 has no threads that users can create.** Every process has
exactly **one** thread of execution: one set of registers, one user stack,
and one kernel stack. All of it is stored in the process's `struct proc`.
Process and thread are the same thing.

- **Running things at the same time meant `fork()`.** `kfork()` creates a
  new `struct proc` and calls `uvmcopy()` to make a full **copy** of the
  parent's memory in a brand-new page table. After that, parent and child
  have separate memory. A global variable changed by the child is never seen
  by the parent.
- **Processes could only share data through the kernel.** To pass results
  back, programs had to use pipes or files (or the exit status from
  `wait()`). Each of those means extra system calls and copying data.
- **One page table per process.** Each `struct proc` owned its page table.
  It was created in `allocproc()` and freed in `freeproc()` when the parent
  called `wait()`. Nothing else ever used it.
- **One trapframe per page table, at a fixed address.** Each process's
  saved user registers (its trapframe) were always mapped at the same
  virtual address, `TRAPFRAME`, and `trampoline.S` used that fixed address
  on every system call and interrupt. That works only because no two
  running flows of execution ever share a page table.
- **Memory changes did not need a lock.** Only the one process could call
  `sbrk()` or page-fault in its own page table, so `growproc()` and
  `vmfault()` never had to worry about another CPU changing it at the same
  time.
- **The only "threads" were inside the kernel.** Each CPU runs its own
  scheduler loop on its own stack, and xv6 switches between a process and
  the scheduler with `swtch()`. User programs could not create threads.

## 2.2 What I implemented and how it differs from xv6

**What I added: kernel threads.** A thread is like a process (it has its own
registers, its own stack, its own id, and the scheduler runs it on any CPU),
but it **shares the memory** of the process that created it. If one thread
writes a global variable, every other thread sees the new value right away.

New system calls:

| Call | What it does |
|------|--------------|
| `int clone(void (*fn)(void *, void *), void *arg1, void *arg2, void *stack)` | Starts a new thread that shares the caller's memory and runs `fn(arg1, arg2)` on the one-page `stack`. Returns the thread id. |
| `int join(void **stack)` | Waits for a thread the caller created to finish, frees it, and returns its id. Stores the thread's stack pointer in `*stack` so it can be freed. Returns -1 if there are no threads. |

A small user library (`user/thread.c`) makes them easier to use:

| Function | What it does |
|----------|--------------|
| `thread_create(fn, arg)` | Allocates a 4 KB stack with `malloc()` and calls `clone()`. |
| `thread_join()` | Calls `join()` and frees the thread's stack. |
| `lock_init / lock_acquire / lock_release` | A spin lock built on the atomic swap instruction, so threads can safely update shared data. |

**Rules I chose (and why):**

| Situation | Behavior |
|-----------|----------|
| `wait()` | Only returns child *processes*, never threads. Threads are collected with `join()`. |
| Main process exits while threads still run | The kernel kills its threads and frees them *before* the process finishes exiting, so no thread is left running in freed memory. |
| `exec()` while threads exist | Refused (returns -1). `exec()` would throw away the memory the threads are using. |
| A thread calls `sbrk()` | The memory grows for **all** threads in the group. |
| A thread calls `fork()` | Works. The child is a normal process with a copy of the memory. |
| Thread function returns | With `thread_create()`, the thread calls `exit(0)` for you. With raw `clone()`, returning jumps to a bad address and the thread is killed. |
| Open files | Each thread gets its own reference to the same open files (like `fork()`). |


## 2.3 What parts of the code were modified

Every change is marked with a `THREADS:` comment.

| File | Change |
|------|--------|
| `kernel/proc.h` | New fields in `struct proc`: `isthread`, `leader` (owner of the shared memory), `trapva` (where this thread's trapframe is mapped), `ustack`, `vmlock`, `threaded`. |
| `kernel/memlayout.h` | `THREADTF(i)`: the address of each thread's trapframe. `THREADTOP`: memory limit once a process has threads. |
| `kernel/trampoline.S` | Finds the trapframe through the `sscratch` register instead of the fixed `TRAPFRAME` address. |
| `kernel/riscv.h` | `w_sscratch()` helper to write that register. |
| `kernel/trap.c` | `prepare_return()` puts the current thread's trapframe address in `sscratch`. |
| `kernel/proc.c` | New: `kclone()`, `kjoin()`, `killthreads()`, `canexec()`, `ksbrk()`. Changed: `allocproc()`, `freeproc()`, `kfork()`, `reparent()`, `kexit()`, `kwait()`, `growproc()`. |
| `kernel/vm.c` | `vmfault()` locks the shared page table and handles two threads faulting on the same page. |
| `kernel/sysproc.c` | New `sys_clone()`, `sys_join()`; `sys_sbrk()` now uses `ksbrk()`. |
| `kernel/exec.c` | Calls `canexec()` first and fails if threads exist. |
| `kernel/syscall.h`, `kernel/syscall.c`, `kernel/defs.h` | Syscall numbers 23 (`clone`) and 24 (`join`) and declarations. |
| `user/usys.pl`, `user/user.h` | User-space stubs and prototypes. |
| `user/thread.c` (new) | Thread library: `thread_create`, `thread_join`, locks. |
| `user/threadtest.c` (new) | Test program. |
| `Makefile` | Adds `thread.o` to `ULIB` and `_threadtest` to `UPROGS`. |


## 2.4 How the code works at a low level

### Idea: a thread is a `struct proc` that borrows another proc's page table
Each thread gets its own `struct proc` slot. That gives it its own kernel
stack, saved registers (`trapframe`, `context`), state, and pid, so the
existing scheduler can run threads without any changes. The difference is
that its `pagetable` pointer points at the **leader's** page table instead of
a new one. The leader is the original process that owns the memory.

### Problem 1: every trapframe was at the same address
When a program makes a system call or gets an interrupt, the code in
`trampoline.S` saves all 32 user registers into the *trapframe* page. In
default xv6 the trapframe is always mapped at the same virtual address,
`TRAPFRAME`, in every process's page table. That works because each process
has its own page table. But threads share one page table, and two threads
cannot both have their trapframe at `TRAPFRAME`.

**Fix:**
- Each thread's trapframe is mapped at its own address below `TRAPFRAME`:
  `THREADTF(i) = TRAPFRAME - (i+1)*4096`, where `i` is the thread's slot in
  `proc[]`. Slots are unique, so addresses never collide. The address is
  stored in `p->trapva`. Normal processes still use `TRAPFRAME`.
- Before returning to user space, `prepare_return()` writes `p->trapva` into
  the `sscratch` CPU register.
- In `uservec` (trap entry), `csrrw a0, sscratch, a0` **swaps** `a0` and
  `sscratch` in one instruction. Now `a0` points at this thread's trapframe,
  and the user's `a0` is parked in `sscratch` to be saved a moment later.
- In `userret` (trap exit), `csrr a0, sscratch` loads the trapframe address
  again before the registers are restored.
- Once a process has threads, its memory may only grow up to `THREADTOP` (64
  pages below `TRAPFRAME`) so it never runs into the thread trapframes. A
  process without threads keeps the full original limit.

### Problem 2: threads changing the shared memory at the same time
Threads run on different CPUs at the same moment. Two of them could call
`sbrk()` together, or both page-fault on the same lazily allocated page and
both try to map it (xv6 panics on a double map).

**Fix:** the leader's `vmlock` spin lock guards the shared page table.
- `ksbrk()` grows or shrinks memory under the lock and then copies the new
  size into the `sz` of **every** proc in the group (`setgroupsz()`), so all
  threads agree on how big memory is.
- `vmfault()` does its "is the page mapped? if not, allocate and map it"
  step under the lock. If another thread mapped the page a moment earlier,
  it uses that page instead of failing.
- `kclone()` maps the new trapframe, and `freeproc()` unmaps it, under the
  lock.
- `kfork()` takes the lock while copying memory, if the process has threads.

### Problem 3: who frees the shared memory?
The page table must be freed exactly once, and only after nobody uses it.
- When a **thread** is freed (`freeproc()`), only its own trapframe mapping
  is removed. The page table stays.
- When the **leader** exits, `kexit()` first calls `killthreads()`. That
  marks every thread in the group as killed, wakes any sleeping ones, waits
  until they are zombies, and frees them. Only then does the leader finish
  exiting. Its page table is freed later, in the normal way, when its parent
  calls `wait()`.
- A spinning thread notices it was killed at its next timer interrupt
  (`usertrap()` checks `killed` on every trap), so it cannot hold things up
  forever.


### Relevant functions

| Function | File | Role |
|----------|------|------|
| `kclone()` | kernel/proc.c | Makes the thread: new proc slot, shares page table, maps trapframe at `THREADTF(i)`, sets `epc=fn`, `a0=arg1`, `a1=arg2`, `sp=top of stack`. |
| `kjoin()` | kernel/proc.c | Waits for a zombie thread child, frees it, returns its id and stack. |
| `killthreads()` | kernel/proc.c | Used by an exiting leader to kill and free all its threads. |
| `canexec()` | kernel/proc.c | Says no to `exec()` while threads exist. |
| `ksbrk()` | kernel/proc.c | Grows/shrinks shared memory under `vmlock` and updates every thread's `sz`. |
| `freeproc()` | kernel/proc.c | Thread: unmap only its trapframe. Process: free the whole page table. |
| `kwait()` / `reparent()` | kernel/proc.c | `wait()` skips threads; orphaned threads go to the leader. |
| `prepare_return()` | kernel/trap.c | Loads `sscratch` with this proc's trapframe address. |
| `uservec` / `userret` | kernel/trampoline.S | Save/restore registers using the address in `sscratch`. |
| `vmfault()` | kernel/vm.c | Lazy page allocation, now safe with several threads. |
| `thread_create()` / `thread_join()` | user/thread.c | User wrappers that handle stacks. |
| `lock_acquire()` / `lock_release()` | user/thread.c | Atomic spin lock (`amoswap`). |


### Execution flow

```
main calls thread_create(fn, arg)
  -> malloc(4096) for the stack
  -> clone(thread_start, fn, arg, stack)          [ecall: system call 23]
       kernel: sys_clone() -> kclone()
         allocproc()            new proc slot, pid, kernel stack, trapframe
         free its new page table; use the caller's page table instead
         lock vmlock
           map trapframe page at THREADTF(slot) in the shared page table
           isthread = 1, leader = caller's leader, sz = caller's sz
         unlock vmlock
         copy caller's registers, then epc = thread_start,
           a0 = fn, a1 = arg, sp = stack + 4096
         dup open files, state = RUNNABLE
       returns the thread id to main

scheduler (on any CPU) picks the thread
  -> forkret() -> prepare_return(): sscratch = p->trapva
  -> userret: csrr a0, sscratch; restore registers; sret
  -> thread runs thread_start(fn, arg) -> fn(arg) in user space
     (same memory as main, its own stack and registers)

thread makes a system call / gets an interrupt
  -> uservec: csrrw a0, sscratch, a0 -> save registers into ITS trapframe
  -> usertrap() ... -> prepare_return() -> userret (as above)

fn returns -> thread_start calls exit(0)
  -> kexit(): close files, wake parent (and leader), state = ZOMBIE

main calls thread_join()
  -> join(&stack) -> kjoin(): find zombie thread child
       freeproc(): unmap its trapframe from shared page table, free it
       copy its stack pointer to user, return its id
  -> free(stack)

main exits while threads still run
  -> kexit() -> killthreads(): mark threads killed, wait, free them
  -> then exit normally; parent's wait() frees the shared page table
```


## 2.5 Test results and observations

### Test program: `threadtest`
Run it from the xv6 shell (default `make qemu`, 3 CPUs):

```
$ threadtest
threadtest starting (main pid 3)
test 1: create 3 threads that write to a global array
  thread 0: tid 4, getpid() in thread 4, wrote 100
  thread 1: tid 5, getpid() in thread 5, wrote 200
  thread 2: tid 6, getpid() in thread 6, wrote 300
  PASS: each thread wrote its slot; main sees the writes
  PASS: a thread has its own id, not main's pid
test 2: 3 threads x 200000 increments WITH a lock
  counter = 600000 (expected 600000), took 0 ticks
  PASS: no lost updates with lock
test 3: 3 threads x 20000000 increments WITHOUT a lock
  counter = 31603004 (expected 60000000), lost 28396996 updates, took 1 ticks
  (lost updates show the threads really ran at the same time)
test 4: a thread calls sbrk(); main reads that memory
  main read: "written by thread"
  PASS: address space (and its size) is shared
test 5: wait() does not return threads
  PASS: wait() returns -1 (no child processes)
  PASS: join() returns the thread's id
  PASS: join() returns -1 when there are no threads
test 6: exec() is refused while threads exist
  PASS: exec() returned -1
test 7: process exits while its threads spin forever
  wait() returned after 3 ticks, status 7
  PASS: process exited; its threads were cleaned up
test 8: create 20 threads at once
  created 20, joined 20, count 20
  PASS: all threads ran and were joined
threadtest: 10 passed, 0 failed
```

### Observations
- **Memory really is shared.** In test 1, values written by threads are seen
  by main. With `fork()` they would have been written to a copy and lost.
  In test 4, memory that a *thread* added with `sbrk()` can be read by main.
- **Threads run in parallel, so shared data needs locks.** Without a lock
  (test 3), about 28 million of 60 million increments were lost. `counter++`
  is really three steps (load, add, store). When two CPUs do it at the same
  time, one write overwrites the other. With the lock (test 2), the count is
  exact every time.
- **Test 3 needed big numbers to show the race.** With only 1 million
  increments per thread, each thread finished before the next one started,
  so nothing was lost. With 20 million they overlap.
- **Interaction with my FCFS scheduler.** The scheduler never takes the CPU
  away from a running thread, so a thread waiting for a lock could spin
  forever while the holder waits for a CPU. To avoid that, `lock_acquire()`
  sleeps for one tick (`pause(1)`) after 1000 failed tries. For the same
  reason, tests that use spinning threads (test 7) need more CPUs than
  spinning threads; run with the default 3 CPUs, not `CPUS=1`.
- **Cleanup works.** In test 7, two threads loop forever and the process
  exits anyway: `killthreads()` stopped and freed them within about 3 ticks.
  Test 8 shows 20 threads at once (20 different trapframe addresses) all
  created and joined.

### xv6 usertests
The thread changes touch code every process uses (the trampoline, trap
return, page faults, `sbrk`, `fork`, `exit`, `wait`, `exec`). So I ran xv6's
full test suite (`usertests -C`, one full pass of quick and slow tests, 3
CPUs) to check that normal programs still work.

**Result: all 74 tests passed**, and usertests' check for lost memory pages
found no leaks. As in the FCFS section, `preempt` was left out of the list
because the non-preemptive FCFS scheduler can never finish it. That is
caused by the scheduler, not by threads.

### Limitations
- `malloc()`/`free()` are not thread-safe. The library protects its own calls
  with a lock, but user threads calling `malloc()` at the same time can still
  corrupt the heap.
- Each thread's stack is one page (4 KB) and has no guard page, so deep
  recursion in a thread can overwrite other data.
- When memory shrinks (`sbrk` with a negative number), other CPUs are not
  told to flush their TLB (xv6 has no TLB shootdown). A thread could briefly
  still reach memory that was just removed.
