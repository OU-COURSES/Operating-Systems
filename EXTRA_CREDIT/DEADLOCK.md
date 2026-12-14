# 4. Deadlock

## 4.1 How it worked before (default xv6)

A **deadlock** happens when processes wait for each other in a circle. A
holds something B needs, and B holds something A needs. Neither can go on,
so both wait forever.

**Inside the kernel**, xv6 uses spin locks and sleep locks and handles
deadlock only by **prevention through careful coding**:

- **Lock ordering.** The kernel code always takes locks in the same order
  (for example `wait_lock` before a `p->lock`). If everyone takes locks in the
  same order, a circle cannot form. Nothing checks this rule; the
  programmers have to get it right.
- **One simple check.** `acquire()` panics with `"acquire"` if a CPU tries to
  take a spin lock **it already holds**, the simplest deadlock there is.
  Anything bigger (two CPUs, two locks) is not detected. The machine just
  hangs.

**For user programs**, there was nothing at all:

- **No locks the kernel knows about.** User programs had no lock system
  calls. They could only build their own spin loops on shared memory, or
  coordinate through pipes.
- **Deadlocks just hang.** If process A waits to read a pipe that B should
  write, while B waits to read a pipe A should write, both sleep forever. The
  kernel does not notice, nothing is printed, and the only way out is to kill
  them.


## 4.2 What I implemented and how it differs

I added **kernel mutexes for user processes and threads, with deadlock
detection**. New system calls:

| Call | What it does |
|------|--------------|
| `int mutex_create(void)` | Makes a new unlocked mutex and returns its id (0-31), or -1 if none are left. Any process that knows the id can use it (for example a child after `fork()`, or all threads of a process). |
| `int mutex_lock(int id)` | Locks the mutex. If someone else holds it, the caller **sleeps** until it is free. Returns 0 on success. **Returns `MUTEX_DEADLOCK` (-2) instead of sleeping if waiting would cause a deadlock.** Returns -1 for a bad id or if the caller is killed while waiting. |
| `int mutex_unlock(int id)` | Unlocks it. Only the owner can unlock (-1 otherwise). Wakes the waiters. |
| `int mutex_destroy(int id)` | Frees an unlocked mutex. |

**How this differs from default xv6:**

| | Default xv6 | Now |
|--|-------------|-----|
| Locks for user programs | None | `mutex_create / lock / unlock / destroy` |
| Waiting for a lock | Spin loops in user space | The kernel puts the waiter to sleep (no CPU wasted) |
| Deadlock between user programs | Hangs forever, silently | **Detected before it happens.** The request that would close the circle is refused with `MUTEX_DEADLOCK`, and the kernel prints the circle. |
| Locking a lock you already hold | Hangs forever (user space) | Refused with `MUTEX_DEADLOCK` |
| Owner exits (or crashes) while holding a lock | n/a: others would wait forever | The kernel releases its mutexes when it exits, and waiters continue |
| Killing a process that waits for a lock | n/a | It wakes up, `mutex_lock()` returns -1, and it exits |

This is **deadlock detection and avoidance**, not prevention. Programs may
take locks in any order they like. The kernel checks every wait and refuses
only the one request that would complete a cycle. The refused process can
then **back off**: unlock what it holds so the others can finish, then try
again.

FCFS scheduling, threads and `getprocs()` work the same as before. Threads
can use these mutexes too, since every thread is its own `struct proc`.


## 4.3 What parts of the code were modified

Every change is marked with a `DEADLOCK:` comment.

| File | Change |
|------|--------|
| `kernel/mutex.c` (new) | The mutex table, `kmutex_create()`, `kmutex_lock()` (with the deadlock check `would_deadlock()`), `kmutex_unlock()`, `kmutex_destroy()`, and `mutex_exit()` for cleanup. |
| `kernel/proc.h` | New field `waitmutex` in `struct proc`: which mutex this process is waiting for (-1 if none). |
| `kernel/proc.c` | `allocproc()` sets `waitmutex = -1`. `kexit()` calls `mutex_exit()` to release the mutexes the process still holds. |
| `kernel/main.c` | Calls `mutexinit()` at boot. |
| `kernel/sysproc.c` | New `sys_mutex_create()`, `sys_mutex_lock()`, `sys_mutex_unlock()`, `sys_mutex_destroy()`. |
| `kernel/syscall.h`, `kernel/syscall.c`, `kernel/defs.h` | System call numbers 26-29 and declarations. |
| `user/usys.pl`, `user/user.h` | User-space stubs, prototypes, and `MUTEX_DEADLOCK`. |
| `user/deadlocktest.c` (new) | Test program. |
| `Makefile` | Adds `mutex.o` to the kernel and builds `_deadlocktest`. |


## 4.4 How the code works at a low level

### The data
- `mutexes[32]`: a global table. Each entry has `used` (allocated or not) and
  `owner` (the `struct proc` holding it, or 0 if free).
- `p->waitmutex`: in each process, the id of the mutex it is waiting for, or
  -1.
- `mtxlock`: one spin lock that protects the whole table **and** every
  `waitmutex` field. Every check and change happens while holding it, so the
  picture never changes in the middle of a check.

### The wait-for graph
These two fields together form a **wait-for graph**: an arrow from each
process to the process it is waiting for.

```
process P --waits for--> mutex M --owned by--> process Q
```

So P waits for Q. A deadlock is a **cycle** in this graph:
P waits for Q, Q waits for R, ..., something waits for P.

Each process can wait for at most **one** mutex at a time (it is asleep while
waiting). So from any process there is at most one arrow out, and the graph
is just chains. To find a cycle you don't need a general graph search; you
only **follow the one chain**:

```c
o = owner of the mutex P wants
while (o exists):
    if o == P:            -> cycle! P would wait for itself
    if o is not waiting:  -> no cycle (o is running and will unlock)
    o = owner of the mutex o is waiting for
```

The loop stops after at most 64 steps (one per process slot).

### `mutex_lock(id)` step by step (`kmutex_lock()`)
1. Take `mtxlock`. Reject a bad or destroyed id.
2. If the mutex is free, make the caller the owner, set `waitmutex = -1`,
   and return 0.
3. Otherwise run `would_deadlock()`, which follows the chain above. If it
   leads back to the caller, print the cycle, release `mtxlock`, and
   **return `MUTEX_DEADLOCK` without sleeping**. This also covers locking a
   mutex you already hold: the chain is one step long and points right back
   at you.
4. If the caller has been killed, return -1.
5. Otherwise record the arrow (`p->waitmutex = id`) so that other
   processes' checks can see it, then sleep on the mutex
   (`sleep_prepare(&mutexes[id])`, release `mtxlock`, `sleep()`).
6. When woken, take `mtxlock` again and go back to step 2. Several waiters
   may wake at once; only one gets the mutex, and the rest check again.

Why it is correct to check only at this moment: a cycle can only be created
by adding a new arrow, and arrows are only added in step 5. Every new arrow
is checked first, while holding `mtxlock`, so a cycle can never form.

### `mutex_unlock(id)` (`kmutex_unlock()`)
Only the owner may unlock. It sets `owner = 0` and calls
`wakeup(&mutexes[id])` to wake every process sleeping on that mutex.

### Cleanup when a process exits (`mutex_exit()`)
`kexit()` calls `mutex_exit(p)` early, before the process becomes a zombie.
It goes through the table, frees every mutex `p` still owns, wakes their
waiters, and prints a message. Without this, a process that crashed while
holding a mutex would leave everyone else waiting forever. (For threads:
when a leader exits, `killthreads()` kills its threads first. A thread
sleeping in `mutex_lock()` sees it was killed, returns -1, and exits, which
releases its mutexes the same way.)


### Relevant functions

| Function | File | Role |
|----------|------|------|
| `mutexinit()` | kernel/mutex.c | Sets up `mtxlock` at boot. |
| `kmutex_create()` / `kmutex_destroy()` | kernel/mutex.c | Allocate / free a table entry. |
| `kmutex_lock()` | kernel/mutex.c | Take the mutex, sleep if busy, or refuse if waiting would deadlock. |
| `would_deadlock()` | kernel/mutex.c | Follows the wait-for chain; returns 1 and prints the cycle if it leads back to the caller. |
| `kmutex_unlock()` | kernel/mutex.c | Release and wake waiters. |
| `mutex_exit()` | kernel/mutex.c | Called by `kexit()`; releases everything the exiting process holds. |
| `sleep_prepare()` / `sleep()` / `wakeup()` | kernel/proc.c | xv6's existing sleep and wakeup, used for waiting (unchanged). |
| `kexit()` | kernel/proc.c | Now calls `mutex_exit()`. |


### Execution flow

```
Two processes, two mutexes. P holds A, Q holds B.

Q: mutex_lock(A)                      [system call 27]
   kmutex_lock(A): A is held by P
     would_deadlock: owner P -> P waits for nothing -> no cycle
     Q->waitmutex = A; sleep on A          (graph: Q -> P)

P: mutex_lock(B)
   kmutex_lock(B): B is held by Q
     would_deadlock: owner Q -> Q waits for A -> owner of A is P == me
       -> CYCLE: print "deadlock detected: ..."
     return MUTEX_DEADLOCK (-2); P does NOT sleep

P backs off: mutex_unlock(A)
   kmutex_unlock(A): owner = 0, wakeup(A)

Q wakes up in kmutex_lock(A): A is free -> Q owns A, returns 0
Q finishes, unlocks A and B. No one waited forever.
```


## 4.5 Test results and observations

### Test program: `deadlocktest`
Run it from the xv6 shell (default `make qemu`, 3 CPUs). The lines starting
with `deadlock detected` and `pid ... exited holding` are printed by the
**kernel**:

```
$ deadlocktest
deadlocktest starting (pid 3)
test 1: 3 threads x 20000 increments protected by a mutex
  counter = 60000 (expected 60000)
  PASS: no lost updates
test 2: a process locks the same mutex twice
deadlock detected: pid 3 wants mutex 0 (held by pid 3) -> refused
  first lock = 0, second lock = -2
  PASS: second lock refused as a deadlock
test 3: parent holds A and wants B, child holds B and wants A
deadlock detected: pid 7 wants mutex 0 (held by pid 3), pid 3 wants mutex 1 (held by pid 7) -> refused
  parent got 0, child got -2, finished in 0 ticks
  PASS: exactly one side was refused (no hang)
  PASS: both mutexes are free afterwards
test 4: thread i holds mutex i and wants mutex i+1 (a 3-way cycle)
deadlock detected: pid 10 wants mutex 0 (held by pid 8), pid 8 wants mutex 1 (held by pid 9), pid 9 wants mutex 2 (held by pid 10) -> refused
  refused 1, finished 3
  PASS: exactly one thread refused, all three finished
test 5: a child exits while holding a mutex the parent waits for
pid 11 exited holding mutex 0: released it
  parent's lock returned 0 after 5 ticks
  PASS: kernel released the mutex when its owner exited
test 6: kill a child that is waiting for a mutex
  PASS: waiting child was killed and exited
test 7: bad requests are rejected
  PASS: unlock a mutex nobody holds
  PASS: bad mutex id
  PASS: unlock by a process that is not the owner
  PASS: destroy a locked mutex
  PASS: destroy an unlocked mutex
  PASS: lock a destroyed mutex
deadlocktest: 13 passed, 0 failed
```

All 13 checks passed in 4 runs. In 3 of those runs I also ran `threadtest`
(10/10) and `proctest` (18/18) in the same session, and they still passed.

### What each test shows
- **Test 1, mutual exclusion:** the mutex really protects shared data. 3
  threads did 60,000 increments with none lost. Waiting threads sleep instead
  of spinning.
- **Test 2, self-deadlock:** in default xv6 this would hang forever. Now the
  second lock is refused immediately.
- **Test 3, the classic two-process deadlock:** both processes hold one
  mutex and ask for the other. The one that **closed** the cycle (the child,
  pid 7, which asked last) was refused. It backed off, and the parent got
  its lock. Everything finished in 0 ticks instead of hanging.
- **Test 4, a three-way cycle with threads:** threads 8, 9, 10 each hold a
  mutex and want the next one. The kernel followed the chain 10 → 8 → 9 → 10
  and printed the whole cycle. Exactly one thread was refused, and once it
  backed off the other two got their mutexes one after another. All 3
  finished.
- **Test 5, the owner exits:** the child exited without unlocking. The
  kernel released the mutex in `kexit()`, and the parent, which had been
  waiting about 5 ticks, got it. Without this cleanup the parent would wait
  forever.
- **Test 6, killing a waiter:** a process sleeping in `mutex_lock()` can
  still be killed; it does not stay stuck.
- **Test 7:** wrong use (bad id, unlocking someone else's mutex, destroying
  a locked mutex) gets an error instead of corrupting the table.

### Observations
- **Only the process that closes the cycle is refused.** The others are
  waiting on normal chains and simply keep waiting. Which process gets
  refused depends on timing: whoever asks **last**. A program must check
  for `MUTEX_DEADLOCK` and back off (unlock and try again later), the same
  way real systems handle "deadlock detected" errors.
- **Cheap check.** Since each process waits for at most one mutex, checking
  is just following one chain (at most 64 steps), not a full graph search.
  It runs only when a process is about to wait, not on every lock.
- **Works with FCFS and threads.** Waiters sleep, so they do not hold a CPU
  the way the spin lock from the threads section does. That matters with a
  scheduler that never preempts.

### xv6 usertests
I ran xv6's full test suite (`usertests -C`, one full pass of quick and
slow tests, 3 CPUs). As in the earlier sections, `preempt` was left out of
the list because the FCFS scheduler can never finish it.

**Result: all 74 tests passed**, with no lost memory pages. The new
`mutex_exit()` call in `kexit()` runs for every exiting process, so this
also checks that it doesn't break normal exits.

### Limitations
- **Only mutexes are checked.** Deadlocks through other kinds of waiting
  (pipes, `wait()`, the kernel's own locks) are still not detected. For
  example, two processes each waiting to read a pipe the other should write
  will still hang.
- **Mutexes are global and limited to 32.** Any process can use any id.
  Programs should `mutex_destroy()` what they create; a mutex that is never
  destroyed stays allocated until reboot (it is unlocked when its owner
  exits, but not freed).
- **The program must handle the error.** The kernel refuses the request,
  but it does not decide what to do next. If a program ignores
  `MUTEX_DEADLOCK` and keeps going as if it had the lock, its data is not
  protected.
