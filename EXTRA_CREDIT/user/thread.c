// THREADS: a small user-level thread library on top of clone()/join().
#include "kernel/types.h"
#include "user/user.h"

#define TSTACK 4096 // one page: clone() uses exactly one page of stack

static lock_t memlock; // malloc()/free() are not thread-safe

// Every thread starts here, so that returning from fn ends the thread
// cleanly with exit(0) instead of jumping to a bad address.
static void
thread_start(void *fn, void *arg)
{
  ((void (*)(void *))fn)(arg);
  exit(0);
}

// Start a new thread running fn(arg). Returns its thread id, or -1.
int
thread_create(void (*fn)(void *), void *arg)
{
  lock_acquire(&memlock);
  void *stack = malloc(TSTACK);
  lock_release(&memlock);
  if (stack == 0)
    return -1;

  int tid = clone(thread_start, (void *)fn, arg, stack);
  if (tid < 0) {
    lock_acquire(&memlock);
    free(stack);
    lock_release(&memlock);
  }
  return tid;
}

// Wait for one thread created by the caller to finish, and free its
// stack. Returns its thread id, or -1 if there are no threads.
int
thread_join(void)
{
  void *stack;
  int tid = join(&stack);
  if (tid > 0) {
    lock_acquire(&memlock);
    free(stack);
    lock_release(&memlock);
  }
  return tid;
}

void
lock_init(lock_t *lk)
{
  lk->locked = 0;
}

// Spin lock. The atomic swap (amoswap) makes sure only one thread sees
// the lock go from 0 to 1.
void
lock_acquire(lock_t *lk)
{
  int spins = 0;
  while (__sync_lock_test_and_set(&lk->locked, 1) != 0) {
    // The FCFS scheduler never preempts, so if the lock holder is not
    // running we would spin forever. After a while, sleep for one tick
    // to give the holder a CPU.
    if (++spins >= 1000) {
      pause(1);
      spins = 0;
    }
  }
  __sync_synchronize(); // critical section loads/stores stay after this
}

void
lock_release(lock_t *lk)
{
  __sync_synchronize(); // critical section loads/stores stay before this
  __sync_lock_release(&lk->locked);
}
