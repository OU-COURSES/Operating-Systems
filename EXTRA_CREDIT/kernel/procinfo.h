// PROCESS: one entry of the process table, as copied to user space by
// the getprocs() system call. Shared by the kernel and user programs.
struct procinfo {
  int pid;
  int ppid;       // parent's pid (0 if none)
  int state;      // enum procstate value (UNUSED, USED, SLEEPING, ...)
  int isthread;   // 1 if created by clone()
  int leader;     // pid of the process that owns the memory (itself if not a thread)
  uint ctime;     // tick when the process was created
  uint rtime;     // ticks spent running on a CPU
  uint64 sz;      // size of user memory in bytes
  char name[16];
};
