// fcfstest: shows the order in which CPU-bound processes run.
// Forks NCHILD children; each does a long busy loop and prints when it
// starts and finishes. Under FCFS (run with CPUS=1) each child should
// start and finish before the next one starts. Under round-robin the
// children's output interleaves.
#include "kernel/types.h"
#include "kernel/stat.h"
#include "user/user.h"

#define NCHILD 3
#define WORK 3000000000UL

int
main(void)
{
  int i;

  printf("fcfstest: forking %d CPU-bound children\n", NCHILD);
  for (i = 1; i <= NCHILD; i++) {
    int pid = fork();
    if (pid < 0) {
      printf("fork failed\n");
      exit(1);
    }
    if (pid == 0) {
      int start = uptime();
      printf("child %d (pid %d) started  at tick %d\n", i, getpid(), start);
      volatile unsigned long x = 0;
      for (unsigned long j = 0; j < WORK; j++)
        x += j;
      (void)x;
      int end = uptime();
      printf("child %d (pid %d) finished at tick %d (ran %d ticks)\n", i,
             getpid(), end, end - start);
      exit(0);
    }
  }
  for (i = 0; i < NCHILD; i++)
    wait(0);
  printf("fcfstest: done\n");
  exit(0);
}
