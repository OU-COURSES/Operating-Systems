// ps: list all processes and threads, using the getprocs() system call.
#include "kernel/types.h"
#include "kernel/param.h"
#include "kernel/procinfo.h"
#include "user/user.h"

static struct procinfo procs[NPROC]; // global: too big for the stack

static char *states[] = {"unused", "used", "sleep", "runble", "run", "zombie"};

// print s, then spaces up to width w (xv6 printf has no widths)
static void
col(char *s, int w)
{
  int n = strlen(s);
  printf("%s", s);
  for (; n < w; n++)
    printf(" ");
}

// integer to string
static char *
itoa(int x, char *buf)
{
  char tmp[16];
  int i = 0, j = 0;
  if (x == 0)
    tmp[i++] = '0';
  while (x > 0) {
    tmp[i++] = '0' + x % 10;
    x /= 10;
  }
  while (i > 0)
    buf[j++] = tmp[--i];
  buf[j] = 0;
  return buf;
}

int
main(void)
{
  char buf[16];
  int now = uptime();

  int n = getprocs(procs, NPROC);
  if (n < 0) {
    printf("ps: getprocs failed\n");
    exit(1);
  }

  col("PID", 5); col("PPID", 6); col("STATE", 8); col("TYPE", 10);
  col("CPU", 6); col("AGE", 6); col("MEM(KB)", 9); printf("NAME\n");
  for (int i = 0; i < n; i++) {
    struct procinfo *p = &procs[i];
    col(itoa(p->pid, buf), 5);
    col(itoa(p->ppid, buf), 6);
    col(p->state >= 0 && p->state <= 5 ? states[p->state] : "???", 8);
    if (p->isthread) {
      printf("thr(");
      itoa(p->leader, buf);
      printf("%s)", buf);
      col("", 10 - 5 - strlen(buf));
    } else {
      col("proc", 10);
    }
    col(itoa(p->rtime, buf), 6);
    col(itoa(now - p->ctime, buf), 6);
    col(itoa(p->sz / 1024, buf), 9);
    printf("%s\n", p->name);
  }
  printf("%d processes. CPU = ticks spent running, AGE = ticks since created\n", n);
  exit(0);
}
