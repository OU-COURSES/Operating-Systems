# 3. Processes

## 3.1 How it worked before (default xv6)

Every process in xv6 is a `struct proc` in the kernel's process table
(`proc[]`, 64 slots). The kernel knows a lot about each one: its pid, its
parent, its state (sleeping, runnable, running, zombie), its memory size, and
its name.

**But user programs could not see any of it.**

- **No way to list processes.** There was no `ps` command and no system call
  to read the process table. The only view was the **Ctrl-P** debug dump
  (`procdump()`), which prints `pid state name` straight to the console. A
  program cannot call it or read its output.
- **A program could only learn about itself.** `getpid()` gives your own
  pid, and `wait()` tells you when a child exits. There was no way to find
  your parent's pid, see whether another process was sleeping or running, or
  see how much memory it used.
- **No CPU time accounting.** The kernel did not track how much CPU time a
  process used. It only counted the global `ticks` clock. There was no way to
  tell a process that worked hard for 10 ticks from one that slept for 10
  ticks.


## 3.2 What I implemented and how it differs

I added **process information and CPU-time accounting**:

1. **CPU time per process.** Each process now has a counter, `rtime`. On
   every timer interrupt, the CPU adds 1 to the `rtime` of the process it is
   running. So `rtime` = how many ticks the process actually spent on a CPU.
2. **A new system call, `getprocs()`**, that copies a snapshot of the process
   table to a user program:

   ```c
   int getprocs(struct procinfo *buf, int max);
   ```

   It fills `buf` with up to `max` entries (one per live process) and returns
   how many it copied, or -1 on a bad buffer. Each entry is:

   | Field | Meaning |
   |-------|---------|
   | `pid` | process id |
   | `ppid` | parent's pid (0 for init) |
   | `state` | used / sleep / runnable / run / zombie |
   | `isthread`, `leader` | is it a thread (from the threads feature), and which process owns its memory |
   | `ctime` | tick when it was created (from the FCFS feature) |
   | `rtime` | ticks it spent running (new) |
   | `sz` | memory size in bytes |
   | `name` | program name |

3. **A new `ps` command** that uses `getprocs()` to print a table of all
   processes and threads.

| | Default xv6 | Now |
|--|-------------|-----|
| List processes from a program | Not possible | `getprocs()` system call |
| `ps` command | None (only Ctrl-P on the console) | `ps` prints pid, parent, state, type, CPU time, age, memory, name |
| CPU time used by a process | Not tracked | `rtime`, counted on every timer tick |
| See threads | n/a | Threads are listed as `thr(<leader pid>)` |

The FCFS scheduler and the thread code work the same as before. This feature
only adds one field (`rtime`) and reads the fields that were already there.


## 3.3 What parts of the code were modified

Every change is marked with a `PROCESS:` comment.

| File | Change |
|------|--------|
| `kernel/procinfo.h` (new) | `struct procinfo`: the layout of one entry, shared by the kernel and user programs. |
| `kernel/proc.h` | New field `rtime` in `struct proc`. |
| `kernel/proc.c` | `allocproc()` sets `rtime = 0`. New function `kgetprocs()`. |
| `kernel/trap.c` | `clockintr()` adds 1 to the running process's `rtime` on every timer tick. |
| `kernel/sysproc.c` | New `sys_getprocs()`. |
| `kernel/syscall.h`, `kernel/syscall.c`, `kernel/defs.h` | System call number 25 and declarations. |
| `user/usys.pl`, `user/user.h` | User-space stub and prototype for `getprocs()`. |
| `user/ps.c` (new) | The `ps` command. |
| `user/proctest.c` (new) | Test program. |
| `Makefile` | Builds `_ps` and `_proctest`. |


## 3.4 How the code works at a low level

### Counting CPU time (`rtime`)
The RISC-V timer interrupts **every CPU** about 10 times a second. Each
interrupt goes to `clockintr()`. I added this at the top:

```c
struct proc *p = myproc();
if (p != 0 && p->state == RUNNING)
  p->rtime++;
```

`myproc()` is the process this CPU is running right now (0 if the CPU is
idle in the scheduler). Because each CPU has its own timer, a process running
on CPU 1 and another on CPU 2 both get charged for the same tick. That is
correct, since both really used a CPU for that tick. No lock is needed: only
the CPU running a process ever changes that process's `rtime`.

A process that is sleeping (waiting for a pipe, the disk, `wait()`, ...) is
not on any CPU, so it is never charged. That is the difference between
**CPU time** (`rtime`) and **age** (`ticks - ctime`, time since it was
created).

### Copying the process table to user space (`kgetprocs`)
User programs cannot read kernel memory, so the kernel has to copy the
information out:

1. Loop over all 64 slots of `proc[]`.
2. For each slot, take `wait_lock` (protects `p->parent`) and `p->lock`
   (protects `state` and `pid`). This is the same lock order `wait()` uses,
   so it cannot deadlock.
3. Skip `UNUSED` slots. For a live one, fill a `struct procinfo` on the
   kernel stack: pid, parent's pid, state, thread info, `ctime`, `rtime`,
   `sz`, name.
4. Release both locks, **then** `copyout()` the entry to the user's buffer
   at `buf + n * sizeof(struct procinfo)`. `copyout()` may need to allocate
   a page (lazy memory) and take other locks, so it is called with no locks
   held.
5. Stop after `max` entries. Return the count, or -1 if `copyout()` fails
   (bad address).

Each entry is a consistent snapshot of one process. The list as a whole is
not frozen: a process may exit or start while the loop runs, just like the
Linux `ps`.

### The `ps` program
`ps` calls `getprocs(procs, NPROC)` with a global array of 64 entries. The
array is global because 64 entries is about 3.5 KB, close to the size of a
user stack. It then prints one row per process. xv6's `printf` cannot pad
columns, so `ps` pads them itself. `AGE` is `uptime() - ctime`.


### Relevant functions

| Function | File | Role |
|----------|------|------|
| `clockintr()` | kernel/trap.c | Runs on every timer interrupt on every CPU; now adds 1 to the running process's `rtime`. |
| `allocproc()` | kernel/proc.c | Sets up a new process; now starts `rtime` at 0 (`ctime` was already set here by FCFS). |
| `kgetprocs()` | kernel/proc.c | Walks `proc[]` and copies one `struct procinfo` per live process to user space. |
| `sys_getprocs()` | kernel/sysproc.c | Reads the arguments (`buf`, `max`), rejects a negative `max`, calls `kgetprocs()`. |
| `copyout()` | kernel/vm.c | Copies kernel data into a user buffer (unchanged). |
| `main()` | user/ps.c | Calls `getprocs()` and prints the table. |


### Execution flow

```
Process created (fork / clone / first process)
  -> allocproc(): pid, ctime = ticks, rtime = 0

Every timer tick, on every CPU
  -> usertrap() / kerneltrap() -> devintr() -> clockintr()
       if this CPU is running a process p: p->rtime++
       (CPU 0 only) ticks++

User types "ps"
  -> ps: getprocs(procs, 64)               [ecall: system call 25]
       kernel: sys_getprocs() -> kgetprocs(buf, 64)
         for each slot in proc[]:
           lock wait_lock, lock p->lock
           skip if UNUSED; else fill struct procinfo
           unlock both
           copyout(entry -> buf[n]); n++
         return n
  -> ps prints n rows: PID PPID STATE TYPE CPU AGE MEM NAME
```


## 3.5 Test results and observations

### `ps`
Right after boot:

```
$ ps
PID  PPID  STATE   TYPE      CPU   AGE   MEM(KB)  NAME
1    0     sleep   proc      0     47    16       init
2    1     sleep   proc      0     46    20       sh
3    2     run     proc      0     0     16       ps
3 processes. CPU = ticks spent running, AGE = ticks since created
```

While busy processes run: I started `fcfstest &` in the background (it
forks 3 children that each spin on the CPU), then typed `ps`:

```
$ fcfstest &
$ ps
PID  PPID  STATE   TYPE      CPU   AGE   MEM(KB)  NAME
1    0     sleep   proc      0     77    16       init
2    1     sleep   proc      0     76    20       sh
4    1     sleep   proc      0     31    16       fcfstest
7    4     run     proc      31    31    16       fcfstest
8    2     run     proc      0     0     16       ps
5 processes. CPU = ticks spent running, AGE = ticks since created
```

(The children's own messages were printed at the same time and mixed into
the console output; they are left out here.)

What this shows:
- **Busy child (pid 7):** CPU = AGE = 31. It was on a CPU for its whole
  life.
- **Parent `fcfstest` (pid 4):** CPU 0. It spent the whole time sleeping in
  `wait()`. Its parent is `init` (1), not the shell: for `&`, the shell forks
  a helper that starts `fcfstest` and exits right away, so `fcfstest` is
  given to `init`.
- **`ps` itself was delayed by FCFS.** The 3 children took all 3 CPUs, and
  FCFS never preempts, so `ps` could not start until a child finished (at
  tick 77). By then children 5 and 6 had exited and been reaped, and only
  pid 7 was still finishing.

### Test program: `proctest`

```
$ proctest
proctest starting (pid 4)
test 1: getprocs() sees this process
  getprocs returned 3 entries
  PASS: at least init, sh and proctest are listed
  PASS: own pid is in the list
  me: pid 4 ppid 2 state 4 name proctest mem 20480 bytes
  PASS: name is proctest
  PASS: state is RUNNING (we are running now)
  PASS: not a thread
  PASS: parent is the shell
  PASS: pid 1 is init and has no parent
test 2: CPU time of a busy child vs. a sleeping child
  PASS: sleeping child shows state SLEEPING
  busy child:     ran 10 ticks of CPU during ~10 ticks
  sleeping child: ran 0 ticks of CPU during ~10 ticks
  PASS: exited child shows state ZOMBIE
  PASS: busy child used about 10 ticks of CPU
  PASS: sleeping child used almost no CPU
  PASS: after wait() they are gone
test 3: threads are listed with their leader
  PASS: both threads listed as threads of this process
  PASS: threads report the same memory size as the process
test 4: buffer size and bad pointers
  PASS: max = 0 copies nothing
  PASS: max = 1 copies one entry
  PASS: bad buffer address returns -1
  PASS: negative max returns -1
proctest: 18 passed, 0 failed
```

All 18 checks passed in 4 runs in a row.

### Observations
- **CPU time vs. wall-clock time.** Both children in test 2 existed for
  about 10 ticks. The busy one was charged exactly 10 ticks of CPU and the
  sleeping one 0. Before this change, xv6 had no way to tell them apart.
- **Zombies are visible.** After a child exits, its slot stays in the table
  as a ZOMBIE until the parent calls `wait()`. Its final `rtime` can still
  be read then. After `wait()`, it is gone from the list.
- **Threads show up correctly.** Threads from the threads feature are listed
  with their leader's pid, and they report the same memory size as their
  process because they share its memory.
- **A surprise while testing: `pause()` wakes up every tick.** My first
  version of test 2 used `pause(10)` for the sleeping child, and it
  sometimes showed up as RUNNABLE instead of SLEEPING. The reason: xv6's
  `sys_pause()` does not sleep straight through. It sleeps on the global
  `ticks` channel, so **every** timer tick wakes **every** pausing process,
  and each one runs for a moment to check if its time is up, then sleeps
  again. The test itself also used `pause(1)` between checks, so it was
  woken by the same tick and looked at the child in that short moment. I
  changed the sleeping child to block on reading an empty pipe, which stays
  asleep until it is actually woken. `ps` helped find this: it shows things
  about the kernel that were invisible before.
- **The snapshot is per process, not global.** Each entry is read under
  that process's lock, but processes can start or exit while `getprocs()`
  walks the table, so the list is a "nearly at the same time" picture.

### xv6 usertests
I ran xv6's full test suite (`usertests -C`, one full pass of quick and
slow tests, 3 CPUs). As in the earlier sections, `preempt` was left out of
the list because the FCFS scheduler can never finish it.

**Result: all 74 tests passed**, with no lost memory pages. `threadtest`
also still passes 10/10, so the thread feature works the same as before.
