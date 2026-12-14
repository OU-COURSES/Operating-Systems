# 1. CPU Scheduling

For this assignment I replaced xv6's default round-robin (RR) scheduler with a
First Come, First Served (FCFS) scheduler.

FCFS works like a line at a store: the process that arrived first is served
first, and it keeps the CPU until it is done (or until it has to wait for
something, like disk I/O or a child process). Nobody gets kicked out of the
line early.


## 1.1 How it worked before the changes (Round-Robin)

xv6 originally used round-robin scheduling:

- Every CPU runs a loop in `scheduler()` (kernel/proc.c). The loop walks
  through the process table `proc[]` from start to end and runs every process
  whose state is RUNNABLE, one after another.
- A hardware timer interrupts the CPU about every 1/10th of a second (one
  "tick"). In `usertrap()` and `kerneltrap()` (kernel/trap.c), when the
  interrupt comes from the timer, the kernel calls `yield()`.
- `yield()` marks the running process RUNNABLE again and switches back to the
  scheduler, which moves on to the next RUNNABLE process in the table.

So each process got a small time slice (one tick), and then it was forced to
let the next process run. Processes took turns in a circle, which is why it is
called round-robin. It is fair, but no process finishes early, because they
all share the CPU at the same time.


## 1.2 What code was modified

| File            | Change                                                        |
|-----------------|---------------------------------------------------------------|
| kernel/proc.h   | Added `uint ctime;` to `struct proc`: the tick when the       |
|                 | process was created (its "arrival time").                     |
| kernel/proc.c   | In `allocproc()`: set `p->ctime = ticks;` when a process is   |
|                 | created.                                                      |
| kernel/proc.c   | Rewrote `scheduler()` to pick the RUNNABLE process with the   |
|                 | smallest `ctime` instead of the next one in the table.        |
| kernel/trap.c   | Commented out the timer `yield()` in `usertrap()` and         |
|                 | `kerneltrap()`, so a running process is no longer preempted.  |
| user/fcfstest.c | New test program (added to UPROGS in the Makefile).           |


## 1.3 How the code works at a low level

### Recording arrival time
Every new process (from `fork()`, or the first process at boot) is set up by
`allocproc()`. Right after the process gets its pid, we save the current value
of the global tick counter:

    p->ctime = ticks;

`ticks` is read without taking `tickslock`. `allocproc()` is already holding
`p->lock`, and the clock interrupt takes `tickslock` first and then process
locks (through `wakeup()`). Taking the two locks in the opposite order here
could deadlock. Reading a single `uint` is safe without the lock.

### Choosing who runs (the new scheduler)
The new `scheduler()` loop does two passes each time it looks for work:

1. **Find the oldest.** Walk through all of `proc[]`. For each process, take
   its lock, and if it is RUNNABLE, compare it to the best one found so far.
   Keep the one with the smallest `ctime`. If two have the same `ctime`
   (created in the same tick), keep the one with the smaller pid, since pids
   are handed out in creation order. Release the lock and move on.
2. **Run it.** Take the chosen process's lock again and check that it is
   *still* RUNNABLE. This check is needed because xv6 runs on 3 CPUs, and
   another CPU might have grabbed the same process between pass 1 and pass 2.
   If it is still RUNNABLE, set it to RUNNING and call `swtch()` to jump into
   it.

If no process is RUNNABLE, the CPU runs `wfi` (wait for interrupt) to sleep
until something happens.

### Making it non-preemptive
The timer interrupt still happens and still increments `ticks` (so `sleep()`
and `uptime()` keep working), but we no longer call `yield()` on a timer
interrupt. So once a process gets the CPU it keeps it until it does one of
these:
- calls `exit()` (it is finished),
- blocks, for example in `wait()`, `sleep()`, or reading a pipe or the disk,
- calls `yield()` itself.

### Note on processes that wake up
`ctime` is set only once, when the process is created. If a process sleeps
and later wakes up, it keeps its original place in line. So an older process
that comes back from I/O goes ahead of newer processes.


## 1.4 Relevant functions

| Function        | File          | Role                                                     |
|-----------------|---------------|----------------------------------------------------------|
| `allocproc()`   | kernel/proc.c | Creates a process slot; now records `ctime`.             |
| `scheduler()`   | kernel/proc.c | Per-CPU loop that picks the next process (now FCFS).     |
| `swtch()`       | kernel/swtch.S| Saves/restores registers to switch between scheduler and process. |
| `sched()`       | kernel/proc.c | Called by a process to switch back to the scheduler.     |
| `yield()`       | kernel/proc.c | Gives up the CPU voluntarily (no longer called by timer).|
| `sleep()` / `wakeup()` | kernel/proc.c | Block a process / make it RUNNABLE again.         |
| `kexit()`       | kernel/proc.c | Ends a process; it never runs again.                     |
| `usertrap()`    | kernel/trap.c | Handles traps from user mode; timer `yield()` removed.   |
| `kerneltrap()`  | kernel/trap.c | Handles traps from kernel mode; timer `yield()` removed. |
| `clockintr()`   | kernel/trap.c | Increments `ticks` on each timer interrupt (unchanged).  |


## 1.5 Execution flow

    fork()
      -> allocproc()            : new proc gets pid and ctime = ticks
      -> state = RUNNABLE

    scheduler() on each CPU (loops forever):
      pass 1: scan proc[], find RUNNABLE proc with smallest (ctime, pid)
      none found? -> wfi, try again
      pass 2: lock it, still RUNNABLE?
                -> state = RUNNING
                -> swtch() into the process

    process runs ...
      timer interrupt -> clockintr(): ticks++   (NO yield, keeps running)
      process blocks  -> sleep() -> sched() -> swtch() back to scheduler
      process exits   -> kexit() -> sched() -> swtch() back to scheduler

    back in scheduler() -> pick the next oldest RUNNABLE process


## 1.6 Test results and observations

### Test program: fcfstest
`user/fcfstest.c` forks 3 children. Each child does a long CPU-only loop (no
I/O) and prints the tick when it starts and finishes. Run it from the xv6
shell with:

    $ fcfstest

For comparison, I ran the same program on a copy of xv6 with the original
round-robin scheduler.

**FCFS, 1 CPU** (`make qemu CPUS=1`):

    child 1 (pid 4) started  at tick 47
    child 1 (pid 4) finished at tick 76 (ran 29 ticks)
    child 2 (pid 5) started  at tick 76
    child 2 (pid 5) finished at tick 104 (ran 28 ticks)
    child 3 (pid 6) started  at tick 105
    child 3 (pid 6) finished at tick 133 (ran 28 ticks)

**Round-robin (original), 1 CPU:**

    child 1 (pid 4) started  at tick 47
    child 2 (pid 5) started  at tick 48
    child 3 (pid 6) started  at tick 49
    child 2 (pid 5) finished at tick 129 (ran 81 ticks)
    child 1 (pid 4) finished at tick 132 (ran 85 ticks)
    child 3 (pid 6) finished at tick 133 (ran 84 ticks)

**FCFS, 3 CPUs** (default `make qemu`): all three children started at about
the same tick (47) and finished at ticks 77-78. With 3 CPUs, each child gets
its own CPU, so they run in parallel. Their "started" lines are mixed together
because three CPUs print to the console at the same time.

### Observations
- **FCFS runs jobs one at a time in arrival order.** On 1 CPU, child 2 does
  not start until child 1 is finished, and child 3 waits for child 2.
- **Round-robin runs jobs together.** All three start right away and take
  turns, so all three finish near the end (ticks 129-133).
- **Same total time, different waiting.** Both schedulers finished all the
  work at about tick 133. But under FCFS the first job was done at tick 76
  instead of 132. The average completion time was lower with FCFS
  (about 57 ticks after the start vs. about 84 for RR), because jobs that
  finish early do not wait for the others.
- **Convoy effect (downside of FCFS).** While a long job runs, every job
  behind it has to wait, even a short one. With `CPUS=1`, the shell itself
  cannot respond while a CPU-bound program is running, because it is never
  preempted. With the default 3 CPUs this is less noticeable, since the other
  CPUs can still run the shell.
- **Context switches.** FCFS switches only when a process blocks or exits.
  RR switches every tick, so it has more switching overhead.

### xv6 usertests
I ran xv6's built-in test suite on the FCFS kernel with the default 3 CPUs.

**Result: 74 of 75 tests passed. The `preempt` test hangs, and that is
expected for FCFS.**

- **`preempt` never finishes.** This test checks that the kernel can take the
  CPU away from a process. It creates three children that loop forever
  (`for(;;);`) and never block. With 3 CPUs, the three children end up
  holding all 3 CPUs. The parent is woken up by a pipe write, but with no
  preemption none of the looping children ever gives up its CPU. So the
  parent never runs again to kill them, and the test waits forever. This shows
  the main weakness of non-preemptive FCFS: **a process that never blocks can
  hold a CPU forever, and everything else starves.**
- **Every other test passed.** I removed only `preempt` from the test list in
  a separate copy of the code and ran `usertests -C` for one full pass. All 74
  remaining tests (quick and slow) printed OK. Some tests print
  "usertrap(): unexpected scause" or "balloc: out of blocks". Those messages
  are normal, because those tests crash a process or fill the disk on purpose.
- **`rwsbrk` failed once, then passed.** In an earlier `usertests -q` run,
  `rwsbrk` failed with
  `read(fd, 0x0000000000013000, 10) returned 0, not -1`. The same failure
  happened on the original round-robin kernel, and the test passed in the
  later full run. So it is an intermittent memory (`sbrk`) test issue that has
  nothing to do with the scheduler.