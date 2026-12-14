// deadlocktest: tests for kernel mutexes with deadlock detection
// (mutex_create, mutex_lock, mutex_unlock, mutex_destroy).
// Run with the default 3 CPUs.
#include "kernel/types.h"
#include "user/user.h"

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

// ---------- test 1: mutual exclusion between threads ----------
#define NT 3
#define ITERS 20000
int m_counter;
volatile int counter;

void
count_worker(void *arg)
{
  for (int i = 0; i < ITERS; i++) {
    mutex_lock(m_counter);
    counter++;
    mutex_unlock(m_counter);
  }
}

void
test_mutual_exclusion(void)
{
  printf("test 1: %d threads x %d increments protected by a mutex\n", NT, ITERS);
  m_counter = mutex_create();
  counter = 0;
  for (int i = 0; i < NT; i++)
    thread_create(count_worker, 0);
  for (int i = 0; i < NT; i++)
    thread_join();
  printf("  counter = %d (expected %d)\n", counter, NT * ITERS);
  check(counter == NT * ITERS, "no lost updates");
  mutex_destroy(m_counter);
}

// ---------- test 2: locking a mutex you already hold ----------
void
test_self_deadlock(void)
{
  printf("test 2: a process locks the same mutex twice\n");
  int m = mutex_create();
  int r1 = mutex_lock(m);
  int r2 = mutex_lock(m); // would wait for itself forever
  printf("  first lock = %d, second lock = %d\n", r1, r2);
  check(r1 == 0 && r2 == MUTEX_DEADLOCK, "second lock refused as a deadlock");
  mutex_unlock(m);
  mutex_destroy(m);
}

// ---------- test 3: classic two-process deadlock (A then B vs. B then A) ----------
// Each side holds one mutex and asks for the other. Whoever closes the
// cycle is refused; it backs off (unlocks what it holds) so the other
// side can finish.
int
take_second(int mine, int other)
{
  int r = mutex_lock(other);
  if (r == MUTEX_DEADLOCK) {
    mutex_unlock(mine); // back off: let the other side continue
    return r;
  }
  mutex_unlock(other);
  mutex_unlock(mine);
  return r;
}

void
test_two_process(void)
{
  printf("test 3: parent holds A and wants B, child holds B and wants A\n");
  int a = mutex_create();
  int b = mutex_create();
  int ready[2], go[2];
  pipe(ready);
  pipe(go);
  char c = 'x';

  mutex_lock(a);
  int pid = fork();
  if (pid == 0) {
    mutex_lock(b);
    write(ready[1], &c, 1); // "I hold B"
    read(go[0], &c, 1);     // wait until parent holds A too
    int r = take_second(b, a);
    exit(r == MUTEX_DEADLOCK ? 2 : 0);
  }
  read(ready[0], &c, 1); // child holds B, we hold A
  write(go[1], &c, 1);
  int t0 = uptime();
  int pr = take_second(a, b);
  int status;
  wait(&status);
  int t1 = uptime();
  int cr = (status == 2) ? MUTEX_DEADLOCK : 0;
  printf("  parent got %d, child got %d, finished in %d ticks\n", pr, cr, t1 - t0);
  check((pr == MUTEX_DEADLOCK) + (cr == MUTEX_DEADLOCK) == 1,
        "exactly one side was refused (no hang)");
  check(mutex_destroy(a) == 0 && mutex_destroy(b) == 0,
        "both mutexes are free afterwards");
  close(ready[0]); close(ready[1]); close(go[0]); close(go[1]);
}

// ---------- test 4: three-thread cycle ----------
int ring[3];
volatile int ready_count;
volatile int refused;
volatile int finished;

void
ring_worker(void *arg)
{
  int i = (int)(uint64)arg;
  mutex_lock(ring[i]);
  __sync_fetch_and_add(&ready_count, 1);
  while (ready_count < 3) // wait until every thread holds its mutex
    pause(1);
  pause(i); // ask in order 0, 1, 2 so thread 2 closes the cycle
  if (take_second(ring[i], ring[(i + 1) % 3]) == MUTEX_DEADLOCK)
    __sync_fetch_and_add(&refused, 1);
  __sync_fetch_and_add(&finished, 1);
}

void
test_three_threads(void)
{
  printf("test 4: thread i holds mutex i and wants mutex i+1 (a 3-way cycle)\n");
  for (int i = 0; i < 3; i++)
    ring[i] = mutex_create();
  ready_count = refused = finished = 0;
  for (int i = 0; i < 3; i++)
    thread_create(ring_worker, (void *)(uint64)i);
  for (int i = 0; i < 3; i++)
    thread_join();
  printf("  refused %d, finished %d\n", refused, finished);
  check(refused == 1 && finished == 3,
        "exactly one thread refused, all three finished");
  for (int i = 0; i < 3; i++)
    mutex_destroy(ring[i]);
}

// ---------- test 5: owner exits while holding the mutex ----------
void
test_owner_exit(void)
{
  printf("test 5: a child exits while holding a mutex the parent waits for\n");
  int m = mutex_create();
  int p[2];
  pipe(p);
  char c = 'x';
  int pid = fork();
  if (pid == 0) {
    mutex_lock(m);
    write(p[1], &c, 1);
    pause(5);
    exit(0); // never unlocks
  }
  read(p[0], &c, 1);
  int t0 = uptime();
  int r = mutex_lock(m); // waits until the child exits
  printf("  parent's lock returned %d after %d ticks\n", r, uptime() - t0);
  check(r == 0, "kernel released the mutex when its owner exited");
  wait(0);
  mutex_unlock(m);
  mutex_destroy(m);
  close(p[0]); close(p[1]);
}

// ---------- test 6: killing a process that is waiting ----------
void
test_kill_waiter(void)
{
  printf("test 6: kill a child that is waiting for a mutex\n");
  int m = mutex_create();
  mutex_lock(m);
  int pid = fork();
  if (pid == 0) {
    mutex_lock(m); // blocks: parent holds it
    exit(0);
  }
  pause(3);
  kill(pid);
  int status = 0;
  int r = wait(&status);
  check(r == pid && status == -1, "waiting child was killed and exited");
  mutex_unlock(m);
  mutex_destroy(m);
}

// ---------- test 7: errors ----------
void
test_errors(void)
{
  printf("test 7: bad requests are rejected\n");
  int m = mutex_create();
  check(mutex_unlock(m) == -1, "unlock a mutex nobody holds");
  check(mutex_lock(99) == -1 && mutex_lock(-1) == -1, "bad mutex id");
  mutex_lock(m);
  int pid = fork();
  if (pid == 0)
    exit(mutex_unlock(m) == -1 ? 0 : 1); // not the owner
  int status;
  wait(&status);
  check(status == 0, "unlock by a process that is not the owner");
  check(mutex_destroy(m) == -1, "destroy a locked mutex");
  mutex_unlock(m);
  check(mutex_destroy(m) == 0, "destroy an unlocked mutex");
  check(mutex_lock(m) == -1, "lock a destroyed mutex");
}

int
main(void)
{
  printf("deadlocktest starting (pid %d)\n", getpid());
  test_mutual_exclusion();
  test_self_deadlock();
  test_two_process();
  test_three_threads();
  test_owner_exit();
  test_kill_waiter();
  test_errors();
  printf("deadlocktest: %d passed, %d failed\n", passed, failed);
  exit(failed == 0 ? 0 : 1);
}
