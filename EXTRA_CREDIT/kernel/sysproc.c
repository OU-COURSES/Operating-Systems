#include "types.h"
#include "riscv.h"
#include "defs.h"
#include "param.h"
#include "memlayout.h"
#include "spinlock.h"
#include "proc.h"
#include "vm.h"

uint64
sys_exit(void)
{
  int n;
  argint(0, &n);
  kexit(n);
  return 0; // not reached
}

uint64
sys_getpid(void)
{
  return myproc()->pid;
}

uint64
sys_fork(void)
{
  return kfork();
}

uint64
sys_wait(void)
{
  uint64 p;
  argaddr(0, &p);
  return kwait(p);
}

uint64
sys_sbrk(void)
{
  int t;
  int n;

  argint(0, &n);
  argint(1, &t);

  // THREADS: ksbrk() grows the memory and returns the old size in one
  // locked step, so threads calling sbrk() at the same time each get
  // their own region. Shrinking is always eager.
  return ksbrk(n, t != SBRK_EAGER && n >= 0);
}

uint64
sys_pause(void)
{
  int n;
  uint ticks0;

  argint(0, &n);
  if (n < 0)
    n = 0;
  acquire(&tickslock);
  ticks0 = ticks;
  while (ticks - ticks0 < n) {
    if (killed(myproc())) {
      release(&tickslock);
      return -1;
    }
    sleep_prepare(&ticks);
    release(&tickslock);
    sleep();
    acquire(&tickslock);
  }
  release(&tickslock);
  return 0;
}

uint64
sys_kill(void)
{
  int pid;

  argint(0, &pid);
  return kkill(pid);
}

// return how many clock tick interrupts have occurred
// since start.
uint64
sys_uptime(void)
{
  uint xticks;

  acquire(&tickslock);
  xticks = ticks;
  release(&tickslock);
  return xticks;
}

// THREADS: clone(fn, arg1, arg2, stack) starts a new thread that shares
// this process's memory and runs fn(arg1, arg2) on the given stack.
uint64
sys_clone(void)
{
  uint64 fn, arg1, arg2, stack;

  argaddr(0, &fn);
  argaddr(1, &arg1);
  argaddr(2, &arg2);
  argaddr(3, &stack);
  return kclone(fn, arg1, arg2, stack);
}

// THREADS: join(&stack) waits for a thread to exit and returns its id.
uint64
sys_join(void)
{
  uint64 addr;

  argaddr(0, &addr);
  return kjoin(addr);
}

// PROCESS: getprocs(buf, max) copies up to max struct procinfo entries
// describing the live processes into buf. Returns the number copied.
uint64
sys_getprocs(void)
{
  uint64 addr;
  int max;

  argaddr(0, &addr);
  argint(1, &max);
  if (max < 0)
    return -1;
  return kgetprocs(addr, max);
}

// DEADLOCK: mutex system calls (see mutex.c).
uint64
sys_mutex_create(void)
{
  return kmutex_create();
}

uint64
sys_mutex_lock(void)
{
  int id;

  argint(0, &id);
  return kmutex_lock(id);
}

uint64
sys_mutex_unlock(void)
{
  int id;

  argint(0, &id);
  return kmutex_unlock(id);
}

uint64
sys_mutex_destroy(void)
{
  int id;

  argint(0, &id);
  return kmutex_destroy(id);
}
