# xv6 Extra Credit: Scheduling, Threads, Processes, Deadlock

This project changes the xv6 teaching operating system in four ways.
Each part has a longer write-up in its own file (FCFS.md, THREADS.md,
PROCESS.md, DEADLOCK.md). This README is the short version.


# 1. CPU Scheduling (FCFS.md)

**Before:** xv6 used round-robin. Every program got a tiny turn on the
CPU (about 1/10th of a second), then a timer forced it to step aside so the
next one could go. Programs took turns in a circle. It's fair, but nobody
finishes early because everyone shares the CPU at once.

**What I did:** I replaced it with First Come, First Served (FCFS). It works
like a line at a store: whoever arrives first gets served first and keeps the
CPU until they're done (or until they have to wait for something, like the
disk).

**What changed:**
- kernel/proc.h: each process now remembers when it was created (`ctime`).
- kernel/proc.c: `allocproc()` sets `ctime`. `scheduler()` now picks the
  oldest waiting process instead of the next one in the list. If two arrived
  at the same time, the one with the smaller pid goes first.
- kernel/trap.c: the timer no longer kicks a process off the CPU.
- user/fcfstest.c: a new test program.

Because xv6 runs on 3 CPUs, the scheduler double-checks that the process it
picked wasn't grabbed by another CPU in the meantime.

**Result:** On 1 CPU, FCFS finished the first job at tick 76 instead of
132, and the average wait was lower. The downside: one long job makes
everyone behind it wait (the "convoy effect"), and a program that never stops
can hog a CPU forever. That's why xv6's `preempt` test never finishes. The
other 74 tests pass.


# 2. Threads (THREADS.md)

**Before:** xv6 had no threads. The only way to run two things at once was
`fork()`, which makes a full **copy** of the program's memory. A change made
by the child was never seen by the parent.

**What I did:** I added threads. A thread is like a mini-process with its own
registers and stack, but it **shares memory** with the process that made it.
If one thread changes a variable, all the others see it right away.

- New system calls: `clone()` starts a thread, `join()` waits for one to
  finish.
- A small library (user/thread.c) adds `thread_create()`, `thread_join()`,
  and a simple lock so threads don't step on each other's data.

**Tricky parts I had to fix:**
- Every process used to save its registers at the same memory address. Threads
  share memory, so each thread now gets its own address for that.
- Two threads could grow memory at the same time, so a lock now guards it.
- When the main process exits, the kernel stops and cleans up its threads
  first.

**Result:** `threadtest` passes 10 of 10 checks. Without a lock, 3 threads
adding to one counter lost about 28 million out of 60 million updates. With
the lock, none were lost. All 74 xv6 tests still pass.


# 3. Processes (PROCESS.md)

**Before:** The kernel knew a lot about each process (its id, parent, state,
memory), but programs couldn't see any of it. There was no `ps` command, and
xv6 didn't track how much CPU time each process used.

**What I did:**
- Each process now has a CPU-time counter (`rtime`). Every timer tick, the
  running process gets +1.
- A new system call, `getprocs()`, copies a snapshot of all processes to a
  program.
- A new `ps` command prints a table: pid, parent, state, thread or not, CPU
  time, age, memory, and name.

**Why CPU time matters:** a process that worked hard for 10 ticks and one
that slept for 10 ticks are the same age, but `rtime` shows the difference
(10 vs. 0).

**Result:** `proctest` passes 18 of 18 checks. All 74 xv6 tests still pass.


# 4. Deadlock (DEADLOCK.md)

**What's a deadlock?** Two (or more) processes waiting on each other in a
circle. A has something B needs, B has something A needs, so both wait
forever.

**Before:** User programs had no real locks, and if they got stuck in a
deadlock, the system just hung silently.

**What I did:** I added kernel locks (mutexes) that programs and threads can
use: `mutex_create()`, `mutex_lock()`, `mutex_unlock()`, `mutex_destroy()`.

- If a lock is busy, the waiting process **sleeps** instead of wasting CPU.
- Before letting a process wait, the kernel follows the chain of "who is
  waiting on whom." If the chain loops back to the same process, that would
  be a deadlock, so the kernel **refuses** the request and returns
  `MUTEX_DEADLOCK` (-2). The program can then let go of its locks and try
  again.
- If a process exits while holding a lock, the kernel unlocks it so nobody
  waits forever.

**Result:** `deadlocktest` passes 13 of 13 checks, including a 2-process and
a 3-thread deadlock that were both caught instead of hanging. All 74 xv6
tests still pass. Limit: only these mutexes are checked; other kinds of
waiting (like pipes) can still deadlock.