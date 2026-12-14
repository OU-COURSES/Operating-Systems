// threadtest: tests for clone()/join() kernel threads and the user
// thread library (thread_create, thread_join, lock_t).
// Run with the default 3 CPUs.
#include "kernel/types.h"
#include "user/user.h"

#define NT 3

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

// ---------- test 1: threads run and share global memory ----------
int results[NT];
int tids_seen[NT];

void
basic_worker(void *arg)
{
  int i = (int)(uint64)arg;
  results[i] = (i + 1) * 100;
  tids_seen[i] = getpid();
}

void
test_basic(void)
{
  int tids[NT];
  printf("test 1: create %d threads that write to a global array\n", NT);
  for (int i = 0; i < NT; i++)
    tids[i] = thread_create(basic_worker, (void *)(uint64)i);
  for (int i = 0; i < NT; i++)
    thread_join();
  int ok = 1;
  for (int i = 0; i < NT; i++) {
    printf("  thread %d: tid %d, getpid() in thread %d, wrote %d\n", i,
           tids[i], tids_seen[i], results[i]);
    if (results[i] != (i + 1) * 100 || tids_seen[i] != tids[i])
      ok = 0;
  }
  check(ok, "each thread wrote its slot; main sees the writes");
  check(tids_seen[0] != getpid(), "a thread has its own id, not main's pid");
}

// ---------- test 2 + 3: shared counter with and without a lock ----------
#define LOCKED_ITERS 200000
#define RACE_ITERS 20000000
lock_t counter_lock;
volatile int counter;

void
locked_worker(void *arg)
{
  for (int i = 0; i < LOCKED_ITERS; i++) {
    lock_acquire(&counter_lock);
    counter++;
    lock_release(&counter_lock);
  }
}

void
racy_worker(void *arg)
{
  for (int i = 0; i < RACE_ITERS; i++)
    counter++; // load, add, store: not atomic
}

void
test_counter(void)
{
  int t0, t1;

  printf("test 2: %d threads x %d increments WITH a lock\n", NT, LOCKED_ITERS);
  lock_init(&counter_lock);
  counter = 0;
  t0 = uptime();
  for (int i = 0; i < NT; i++)
    thread_create(locked_worker, 0);
  for (int i = 0; i < NT; i++)
    thread_join();
  t1 = uptime();
  printf("  counter = %d (expected %d), took %d ticks\n", counter,
         NT * LOCKED_ITERS, t1 - t0);
  check(counter == NT * LOCKED_ITERS, "no lost updates with lock");

  printf("test 3: %d threads x %d increments WITHOUT a lock\n", NT, RACE_ITERS);
  counter = 0;
  t0 = uptime();
  for (int i = 0; i < NT; i++)
    thread_create(racy_worker, 0);
  for (int i = 0; i < NT; i++)
    thread_join();
  t1 = uptime();
  printf("  counter = %d (expected %d), lost %d updates, took %d ticks\n",
         counter, NT * RACE_ITERS, NT * RACE_ITERS - counter, t1 - t0);
  printf("  (lost updates show the threads really ran at the same time)\n");
}

// ---------- test 4: memory grown by a thread is seen by main ----------
char *thread_mem;

void
sbrk_worker(void *arg)
{
  char *p = sbrk(4096);
  strcpy(p, "written by thread");
  thread_mem = p;
}

void
test_sbrk(void)
{
  printf("test 4: a thread calls sbrk(); main reads that memory\n");
  thread_create(sbrk_worker, 0);
  thread_join();
  printf("  main read: \"%s\"\n", thread_mem);
  check(thread_mem != SBRK_ERROR && strcmp(thread_mem, "written by thread") == 0,
        "address space (and its size) is shared");
}

// ---------- test 5 + 6: wait() and exec() with threads ----------
void
sleepy_worker(void *arg)
{
  pause(5);
}

void
test_wait_exec(void)
{
  printf("test 5: wait() does not return threads\n");
  int tid = thread_create(sleepy_worker, 0);
  check(wait(0) == -1, "wait() returns -1 (no child processes)");
  check(thread_join() == tid, "join() returns the thread's id");
  check(thread_join() == -1, "join() returns -1 when there are no threads");

  printf("test 6: exec() is refused while threads exist\n");
  tid = thread_create(sleepy_worker, 0);
  char *argv[] = {"echo", "  exec ran (this should NOT print)", 0};
  int r = exec("echo", argv);
  check(r == -1, "exec() returned -1");
  thread_join();
}

// ---------- test 7: leader exit cleans up running threads ----------
void
spin_worker(void *arg)
{
  for (;;)
    ;
}

void
test_leader_exit(void)
{
  int status = -1;

  printf("test 7: process exits while its threads spin forever\n");
  int pid = fork();
  if (pid == 0) {
    thread_create(spin_worker, 0);
    thread_create(spin_worker, 0);
    pause(2);
    exit(7); // must kill and free both threads first
  }
  int t0 = uptime();
  int r = wait(&status);
  printf("  wait() returned after %d ticks, status %d\n", uptime() - t0,
         status);
  check(r == pid && status == 7, "process exited; its threads were cleaned up");
}

// ---------- test 8: many threads ----------
#define MANY 20
lock_t many_lock;
int many_count;

void
many_worker(void *arg)
{
  lock_acquire(&many_lock);
  many_count++;
  lock_release(&many_lock);
}

void
test_many(void)
{
  printf("test 8: create %d threads at once\n", MANY);
  lock_init(&many_lock);
  many_count = 0;
  int created = 0;
  for (int i = 0; i < MANY; i++)
    if (thread_create(many_worker, 0) > 0)
      created++;
  int joined = 0;
  while (thread_join() > 0)
    joined++;
  printf("  created %d, joined %d, count %d\n", created, joined, many_count);
  check(created == MANY && joined == MANY && many_count == MANY,
        "all threads ran and were joined");
}

int
main(void)
{
  printf("threadtest starting (main pid %d)\n", getpid());
  test_basic();
  test_counter();
  test_sbrk();
  test_wait_exec();
  test_leader_exit();
  test_many();
  printf("threadtest: %d passed, %d failed\n", passed, failed);
  exit(failed == 0 ? 0 : 1);
}
