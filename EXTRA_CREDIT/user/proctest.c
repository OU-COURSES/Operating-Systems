// proctest: tests for the getprocs() system call and per-process CPU
// time accounting (rtime). Run with the default 3 CPUs.
#include "kernel/types.h"
#include "kernel/param.h"
#include "kernel/procinfo.h"
#include "user/user.h"

#define SLEEPING 2
#define RUNNING 4
#define ZOMBIE 5

struct procinfo procs[NPROC];
int passed, failed;

static void
check(int ok, char *name)
{
  if (ok) {
    printf("  PASS: %s\n", name);
    passed++;
  } else {
    printf("  FAIL: %s\n", name);
    failed++;
  }
}

// find pid in a fresh snapshot; returns 0 if not there
struct procinfo *
find(int pid)
{
  int n = getprocs(procs, NPROC);
  for (int i = 0; i < n; i++)
    if (procs[i].pid == pid)
      return &procs[i];
  return 0;
}

// wait until pid is a zombie (it exited but nobody called wait() yet)
struct procinfo *
wait_zombie(int pid)
{
  struct procinfo *p;
  for (int i = 0; i < 200; i++) {
    p = find(pid);
    if (p && p->state == ZOMBIE)
      return p;
    pause(1);
  }
  return 0;
}

void
test_self(void)
{
  printf("test 1: getprocs() sees this process\n");
  int n = getprocs(procs, NPROC);
  printf("  getprocs returned %d entries\n", n);
  check(n >= 3, "at least init, sh and proctest are listed");

  struct procinfo *me = find(getpid());
  check(me != 0, "own pid is in the list");
  if (me == 0)
    return;
  printf("  me: pid %d ppid %d state %d name %s mem %d bytes\n", me->pid,
         me->ppid, me->state, me->name, (int)me->sz);
  check(strcmp(me->name, "proctest") == 0, "name is proctest");
  check(me->state == RUNNING, "state is RUNNING (we are running now)");
  check(me->isthread == 0 && me->leader == me->pid, "not a thread");
  int ppid = me->ppid;
  struct procinfo *parent = find(ppid);
  check(parent != 0 && strcmp(parent->name, "sh") == 0, "parent is the shell");
  struct procinfo *init = find(1);
  check(init != 0 && strcmp(init->name, "init") == 0 && init->ppid == 0,
        "pid 1 is init and has no parent");
}

void
test_cpu_time(void)
{
  printf("test 2: CPU time of a busy child vs. a sleeping child\n");

  // busy child: spins for 10 ticks of wall-clock time
  int busy = fork();
  if (busy == 0) {
    int start = uptime();
    while (uptime() - start < 10)
      ;
    exit(0);
  }
  // sleeping child: blocks reading an empty pipe until the parent closes
  // it. (pause() is not used here: xv6 wakes every pausing process on
  // every tick to re-check its time, so it is briefly RUNNABLE each tick.)
  int fds[2];
  pipe(fds);
  int sleepy = fork();
  if (sleepy == 0) {
    char c;
    close(fds[1]);
    read(fds[0], &c, 1); // sleeps here
    exit(0);
  }
  close(fds[0]);
  int t0 = uptime();

  // give the sleeping child a moment to start and block in read()
  struct procinfo *s = 0;
  for (int i = 0; i < 5; i++) {
    pause(1);
    s = find(sleepy);
    if (s && s->state == SLEEPING)
      break;
  }
  check(s != 0 && s->state == SLEEPING, "sleeping child shows state SLEEPING");

  // let ~10 ticks pass, then wake the sleeping child so it exits
  while (uptime() - t0 < 10)
    pause(1);
  close(fds[1]);

  // zombies stay in the table until wait(), so their totals can be read
  struct procinfo *b = wait_zombie(busy);
  int brt = b ? (int)b->rtime : -1;
  s = wait_zombie(sleepy);
  int srt = s ? (int)s->rtime : -1;
  printf("  busy child:     ran %d ticks of CPU during ~10 ticks\n", brt);
  printf("  sleeping child: ran %d ticks of CPU during ~10 ticks\n", srt);
  check(b != 0 && b->state == ZOMBIE, "exited child shows state ZOMBIE");
  check(brt >= 8 && brt <= 12, "busy child used about 10 ticks of CPU");
  check(srt >= 0 && srt <= 1, "sleeping child used almost no CPU");
  wait(0);
  wait(0);
  check(find(busy) == 0 && find(sleepy) == 0, "after wait() they are gone");
}

void
worker(void *arg)
{
  pause(5);
}

void
test_threads(void)
{
  printf("test 3: threads are listed with their leader\n");
  int t1 = thread_create(worker, 0);
  int t2 = thread_create(worker, 0);
  struct procinfo *a = find(t1);
  int ok1 = a && a->isthread && a->leader == getpid() && a->ppid == getpid();
  struct procinfo *b = find(t2);
  int ok2 = b && b->isthread && b->leader == getpid();
  struct procinfo *me = find(getpid());
  int ok3 = me && b && me->sz == b->sz;
  check(ok1 && ok2, "both threads listed as threads of this process");
  check(ok3, "threads report the same memory size as the process");
  thread_join();
  thread_join();
}

void
test_limits(void)
{
  printf("test 4: buffer size and bad pointers\n");
  check(getprocs(procs, 0) == 0, "max = 0 copies nothing");
  check(getprocs(procs, 1) == 1, "max = 1 copies one entry");
  check(getprocs((struct procinfo *)0xffffffffffff0000ULL, NPROC) == -1,
        "bad buffer address returns -1");
  check(getprocs(procs, -1) == -1, "negative max returns -1");
}

int
main(void)
{
  printf("proctest starting (pid %d)\n", getpid());
  test_self();
  test_cpu_time();
  test_threads();
  test_limits();
  printf("proctest: %d passed, %d failed\n", passed, failed);
  exit(failed == 0 ? 0 : 1);
}
