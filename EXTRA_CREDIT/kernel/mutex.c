// DEADLOCK: kernel mutexes for user processes and threads, with
// deadlock detection.
//
// A process (or thread) that asks for a mutex held by someone else
// sleeps until it is free. Before it sleeps, the kernel follows the
// "wait-for" chain: the owner of the mutex, the mutex that owner is
// waiting for, that mutex's owner, and so on. If the chain comes back
// to the caller, sleeping would mean waiting forever (a deadlock), so
// mutex_lock() returns MUTEX_DEADLOCK instead and prints the cycle.

#include "types.h"
#include "param.h"
#include "memlayout.h"
#include "riscv.h"
#include "spinlock.h"
#include "proc.h"
#include "defs.h"

#define NMUTEX 32           // mutexes in the whole system
#define MUTEX_DEADLOCK (-2) // mutex_lock() result when it would deadlock

struct umutex {
  int used;            // 1 if allocated by mutex_create()
  struct proc *owner;  // proc holding it, or 0 if free
};

// mtxlock protects the mutex table and every proc's waitmutex field.
static struct spinlock mtxlock;
static struct umutex mutexes[NMUTEX];

void
mutexinit(void)
{
  initlock(&mtxlock, "mutex");
}

// Allocate a new, unlocked mutex. Returns its id, or -1 if none left.
// Any process that knows the id can use it (for example a child after
// fork(), or all threads of a process).
int
kmutex_create(void)
{
  acquire(&mtxlock);
  for (int i = 0; i < NMUTEX; i++) {
    if (!mutexes[i].used) {
      mutexes[i].used = 1;
      mutexes[i].owner = 0;
      release(&mtxlock);
      return i;
    }
  }
  release(&mtxlock);
  return -1;
}

// Free a mutex. Fails if it is locked.
int
kmutex_destroy(int id)
{
  if (id < 0 || id >= NMUTEX)
    return -1;
  acquire(&mtxlock);
  if (!mutexes[id].used || mutexes[id].owner != 0) {
    release(&mtxlock);
    return -1;
  }
  mutexes[id].used = 0;
  release(&mtxlock);
  return 0;
}

// Would p waiting for mutex m close a cycle in the wait-for graph?
// Each proc waits for at most one mutex, so the graph is a set of
// chains: follow p's chain and see if it leads back to p.
// If so, print the cycle. Caller holds mtxlock.
static int
would_deadlock(struct proc *p, int id)
{
  struct proc *o = mutexes[id].owner;
  int steps = 0;

  while (o != 0 && steps++ < NPROC) {
    if (o == p) {
      // Found a cycle. Print it: p -> id -> owner -> ... -> p
      printk("deadlock detected: pid %d wants mutex %d", p->pid, id);
      o = mutexes[id].owner;
      while (o != p) {
        printk(" (held by pid %d), pid %d wants mutex %d", o->pid, o->pid,
               o->waitmutex);
        o = mutexes[o->waitmutex].owner;
      }
      printk(" (held by pid %d) -> refused\n", p->pid);
      return 1;
    }
    if (o->waitmutex < 0)
      return 0; // owner is not waiting, so it will unlock eventually
    o = mutexes[o->waitmutex].owner;
  }
  return 0;
}

// Lock a mutex, sleeping while someone else holds it.
// Returns 0 when locked, MUTEX_DEADLOCK if waiting would deadlock,
// or -1 for a bad id or if the caller is killed while waiting.
int
kmutex_lock(int id)
{
  struct proc *p = myproc();

  if (id < 0 || id >= NMUTEX)
    return -1;

  acquire(&mtxlock);
  if (!mutexes[id].used) {
    release(&mtxlock);
    return -1;
  }
  for (;;) {
    if (mutexes[id].owner == 0) {
      // Free: take it.
      mutexes[id].owner = p;
      p->waitmutex = -1;
      release(&mtxlock);
      return 0;
    }
    // Held. Check for deadlock before deciding to wait. (This also
    // catches a proc locking a mutex it already holds.)
    if (would_deadlock(p, id)) {
      p->waitmutex = -1;
      release(&mtxlock);
      return MUTEX_DEADLOCK;
    }
    if (killed(p)) {
      p->waitmutex = -1;
      release(&mtxlock);
      return -1;
    }
    // Record the edge "p waits for mutex id" so that others' checks
    // can see it, then sleep until the mutex is unlocked.
    p->waitmutex = id;
    sleep_prepare(&mutexes[id]);
    release(&mtxlock);
    sleep();
    acquire(&mtxlock);
  }
}

// Unlock a mutex. Only the owner may unlock it.
int
kmutex_unlock(int id)
{
  struct proc *p = myproc();

  if (id < 0 || id >= NMUTEX)
    return -1;
  acquire(&mtxlock);
  if (!mutexes[id].used || mutexes[id].owner != p) {
    release(&mtxlock);
    return -1;
  }
  mutexes[id].owner = 0;
  wakeup(&mutexes[id]); // waiters re-check; one of them gets it
  release(&mtxlock);
  return 0;
}

// Called by kexit(): release every mutex p still holds, so that
// processes waiting for them do not wait forever.
void
mutex_exit(struct proc *p)
{
  acquire(&mtxlock);
  for (int i = 0; i < NMUTEX; i++) {
    if (mutexes[i].used && mutexes[i].owner == p) {
      printk("pid %d exited holding mutex %d: released it\n", p->pid, i);
      mutexes[i].owner = 0;
      wakeup(&mutexes[i]);
    }
  }
  p->waitmutex = -1;
  release(&mtxlock);
}
