
user/_fcfstest:     file format elf64-littleriscv


Disassembly of section .text:

0000000000000000 <main>:
#define NCHILD 3
#define WORK 3000000000UL

int
main(void)
{
   0:	7139                	addi	sp,sp,-64
   2:	fc06                	sd	ra,56(sp)
   4:	f822                	sd	s0,48(sp)
   6:	f426                	sd	s1,40(sp)
   8:	f04a                	sd	s2,32(sp)
   a:	0080                	addi	s0,sp,64
  int i;

  printf("fcfstest: forking %d CPU-bound children\n", NCHILD);
   c:	458d                	li	a1,3
   e:	00001517          	auipc	a0,0x1
  12:	99250513          	addi	a0,a0,-1646 # 9a0 <malloc+0xfe>
  16:	7d0000ef          	jal	7e6 <printf>
  for (i = 1; i <= NCHILD; i++) {
  1a:	4485                	li	s1,1
  1c:	4911                	li	s2,4
    int pid = fork();
  1e:	362000ef          	jal	380 <fork>
    if (pid < 0) {
  22:	02054963          	bltz	a0,54 <main+0x54>
      printf("fork failed\n");
      exit(1);
    }
    if (pid == 0) {
  26:	c129                	beqz	a0,68 <main+0x68>
  for (i = 1; i <= NCHILD; i++) {
  28:	2485                	addiw	s1,s1,1
  2a:	ff249ae3          	bne	s1,s2,1e <main+0x1e>
  2e:	ec4e                	sd	s3,24(sp)
             getpid(), end, end - start);
      exit(0);
    }
  }
  for (i = 0; i < NCHILD; i++)
    wait(0);
  30:	4501                	li	a0,0
  32:	35e000ef          	jal	390 <wait>
  36:	4501                	li	a0,0
  38:	358000ef          	jal	390 <wait>
  3c:	4501                	li	a0,0
  3e:	352000ef          	jal	390 <wait>
  printf("fcfstest: done\n");
  42:	00001517          	auipc	a0,0x1
  46:	9fe50513          	addi	a0,a0,-1538 # a40 <malloc+0x19e>
  4a:	79c000ef          	jal	7e6 <printf>
  exit(0);
  4e:	4501                	li	a0,0
  50:	338000ef          	jal	388 <exit>
  54:	ec4e                	sd	s3,24(sp)
      printf("fork failed\n");
  56:	00001517          	auipc	a0,0x1
  5a:	97a50513          	addi	a0,a0,-1670 # 9d0 <malloc+0x12e>
  5e:	788000ef          	jal	7e6 <printf>
      exit(1);
  62:	4505                	li	a0,1
  64:	324000ef          	jal	388 <exit>
  68:	ec4e                	sd	s3,24(sp)
      int start = uptime();
  6a:	3b6000ef          	jal	420 <uptime>
  6e:	892a                	mv	s2,a0
  70:	89aa                	mv	s3,a0
      printf("child %d (pid %d) started  at tick %d\n", i, getpid(), start);
  72:	396000ef          	jal	408 <getpid>
  76:	862a                	mv	a2,a0
  78:	86ca                	mv	a3,s2
  7a:	85a6                	mv	a1,s1
  7c:	00001517          	auipc	a0,0x1
  80:	96450513          	addi	a0,a0,-1692 # 9e0 <malloc+0x13e>
  84:	762000ef          	jal	7e6 <printf>
      volatile unsigned long x = 0;
  88:	fc043423          	sd	zero,-56(s0)
      for (unsigned long j = 0; j < WORK; j++)
  8c:	4781                	li	a5,0
  8e:	596836b7          	lui	a3,0x59683
  92:	0686                	slli	a3,a3,0x1
  94:	e0068693          	addi	a3,a3,-512 # 59682e00 <base+0x59681df0>
        x += j;
  98:	fc843703          	ld	a4,-56(s0)
  9c:	973e                	add	a4,a4,a5
  9e:	fce43423          	sd	a4,-56(s0)
      for (unsigned long j = 0; j < WORK; j++)
  a2:	0785                	addi	a5,a5,1
  a4:	fed79ae3          	bne	a5,a3,98 <main+0x98>
      (void)x;
  a8:	fc843783          	ld	a5,-56(s0)
      int end = uptime();
  ac:	374000ef          	jal	420 <uptime>
  b0:	892a                	mv	s2,a0
      printf("child %d (pid %d) finished at tick %d (ran %d ticks)\n", i,
  b2:	356000ef          	jal	408 <getpid>
  b6:	862a                	mv	a2,a0
  b8:	4139073b          	subw	a4,s2,s3
  bc:	86ca                	mv	a3,s2
  be:	85a6                	mv	a1,s1
  c0:	00001517          	auipc	a0,0x1
  c4:	94850513          	addi	a0,a0,-1720 # a08 <malloc+0x166>
  c8:	71e000ef          	jal	7e6 <printf>
      exit(0);
  cc:	4501                	li	a0,0
  ce:	2ba000ef          	jal	388 <exit>

00000000000000d2 <start>:
//
// wrapper so that it's OK if main() does not call exit().
//
void
start(int argc, char **argv)
{
  d2:	1141                	addi	sp,sp,-16
  d4:	e406                	sd	ra,8(sp)
  d6:	e022                	sd	s0,0(sp)
  d8:	0800                	addi	s0,sp,16
  int r;
  extern int main(int argc, char **argv);
  r = main(argc, argv);
  da:	f27ff0ef          	jal	0 <main>
  exit(r);
  de:	2aa000ef          	jal	388 <exit>

00000000000000e2 <strcpy>:
}

char *
strcpy(char *s, const char *t)
{
  e2:	1141                	addi	sp,sp,-16
  e4:	e406                	sd	ra,8(sp)
  e6:	e022                	sd	s0,0(sp)
  e8:	0800                	addi	s0,sp,16
  char *os;

  os = s;
  while ((*s++ = *t++) != 0)
  ea:	87aa                	mv	a5,a0
  ec:	0585                	addi	a1,a1,1
  ee:	0785                	addi	a5,a5,1
  f0:	fff5c703          	lbu	a4,-1(a1)
  f4:	fee78fa3          	sb	a4,-1(a5)
  f8:	fb75                	bnez	a4,ec <strcpy+0xa>
    ;
  return os;
}
  fa:	60a2                	ld	ra,8(sp)
  fc:	6402                	ld	s0,0(sp)
  fe:	0141                	addi	sp,sp,16
 100:	8082                	ret

0000000000000102 <strcmp>:

int
strcmp(const char *p, const char *q)
{
 102:	1141                	addi	sp,sp,-16
 104:	e406                	sd	ra,8(sp)
 106:	e022                	sd	s0,0(sp)
 108:	0800                	addi	s0,sp,16
  while (*p && *p == *q)
 10a:	00054783          	lbu	a5,0(a0)
 10e:	cb91                	beqz	a5,122 <strcmp+0x20>
 110:	0005c703          	lbu	a4,0(a1)
 114:	00f71763          	bne	a4,a5,122 <strcmp+0x20>
    p++, q++;
 118:	0505                	addi	a0,a0,1
 11a:	0585                	addi	a1,a1,1
  while (*p && *p == *q)
 11c:	00054783          	lbu	a5,0(a0)
 120:	fbe5                	bnez	a5,110 <strcmp+0xe>
  return (uchar)*p - (uchar)*q;
 122:	0005c503          	lbu	a0,0(a1)
}
 126:	40a7853b          	subw	a0,a5,a0
 12a:	60a2                	ld	ra,8(sp)
 12c:	6402                	ld	s0,0(sp)
 12e:	0141                	addi	sp,sp,16
 130:	8082                	ret

0000000000000132 <strlen>:

uint
strlen(const char *s)
{
 132:	1141                	addi	sp,sp,-16
 134:	e406                	sd	ra,8(sp)
 136:	e022                	sd	s0,0(sp)
 138:	0800                	addi	s0,sp,16
  int n;

  for (n = 0; s[n]; n++)
 13a:	00054783          	lbu	a5,0(a0)
 13e:	cf91                	beqz	a5,15a <strlen+0x28>
 140:	00150793          	addi	a5,a0,1
 144:	86be                	mv	a3,a5
 146:	0785                	addi	a5,a5,1
 148:	fff7c703          	lbu	a4,-1(a5)
 14c:	ff65                	bnez	a4,144 <strlen+0x12>
 14e:	40a6853b          	subw	a0,a3,a0
    ;
  return n;
}
 152:	60a2                	ld	ra,8(sp)
 154:	6402                	ld	s0,0(sp)
 156:	0141                	addi	sp,sp,16
 158:	8082                	ret
  for (n = 0; s[n]; n++)
 15a:	4501                	li	a0,0
 15c:	bfdd                	j	152 <strlen+0x20>

000000000000015e <memset>:

void *
memset(void *dst, int c, uint n)
{
 15e:	1141                	addi	sp,sp,-16
 160:	e406                	sd	ra,8(sp)
 162:	e022                	sd	s0,0(sp)
 164:	0800                	addi	s0,sp,16
  char *cdst = (char *)dst;
  int i;
  for (i = 0; i < n; i++) {
 166:	ca19                	beqz	a2,17c <memset+0x1e>
 168:	87aa                	mv	a5,a0
 16a:	1602                	slli	a2,a2,0x20
 16c:	9201                	srli	a2,a2,0x20
 16e:	00a60733          	add	a4,a2,a0
    cdst[i] = c;
 172:	00b78023          	sb	a1,0(a5)
  for (i = 0; i < n; i++) {
 176:	0785                	addi	a5,a5,1
 178:	fee79de3          	bne	a5,a4,172 <memset+0x14>
  }
  return dst;
}
 17c:	60a2                	ld	ra,8(sp)
 17e:	6402                	ld	s0,0(sp)
 180:	0141                	addi	sp,sp,16
 182:	8082                	ret

0000000000000184 <strchr>:

char *
strchr(const char *s, char c)
{
 184:	1141                	addi	sp,sp,-16
 186:	e406                	sd	ra,8(sp)
 188:	e022                	sd	s0,0(sp)
 18a:	0800                	addi	s0,sp,16
  for (; *s; s++)
 18c:	00054783          	lbu	a5,0(a0)
 190:	c799                	beqz	a5,19e <strchr+0x1a>
    if (*s == c)
 192:	00f58763          	beq	a1,a5,1a0 <strchr+0x1c>
  for (; *s; s++)
 196:	0505                	addi	a0,a0,1
 198:	00054783          	lbu	a5,0(a0)
 19c:	fbfd                	bnez	a5,192 <strchr+0xe>
      return (char *)s;
  return 0;
 19e:	4501                	li	a0,0
}
 1a0:	60a2                	ld	ra,8(sp)
 1a2:	6402                	ld	s0,0(sp)
 1a4:	0141                	addi	sp,sp,16
 1a6:	8082                	ret

00000000000001a8 <gets>:

char *
gets(char *buf, int max)
{
 1a8:	711d                	addi	sp,sp,-96
 1aa:	ec86                	sd	ra,88(sp)
 1ac:	e8a2                	sd	s0,80(sp)
 1ae:	e4a6                	sd	s1,72(sp)
 1b0:	e0ca                	sd	s2,64(sp)
 1b2:	fc4e                	sd	s3,56(sp)
 1b4:	f852                	sd	s4,48(sp)
 1b6:	f456                	sd	s5,40(sp)
 1b8:	f05a                	sd	s6,32(sp)
 1ba:	ec5e                	sd	s7,24(sp)
 1bc:	e862                	sd	s8,16(sp)
 1be:	1080                	addi	s0,sp,96
 1c0:	8baa                	mv	s7,a0
 1c2:	8a2e                	mv	s4,a1
  int i, cc;
  char c;

  for (i = 0; i + 1 < max;) {
 1c4:	892a                	mv	s2,a0
 1c6:	4481                	li	s1,0
    cc = read(0, &c, 1);
 1c8:	faf40b13          	addi	s6,s0,-81
 1cc:	4a85                	li	s5,1
  for (i = 0; i + 1 < max;) {
 1ce:	8c26                	mv	s8,s1
 1d0:	0014899b          	addiw	s3,s1,1
 1d4:	84ce                	mv	s1,s3
 1d6:	0349d863          	bge	s3,s4,206 <gets+0x5e>
    cc = read(0, &c, 1);
 1da:	8656                	mv	a2,s5
 1dc:	85da                	mv	a1,s6
 1de:	4501                	li	a0,0
 1e0:	1c0000ef          	jal	3a0 <read>
    if (cc < 1)
 1e4:	02a05163          	blez	a0,206 <gets+0x5e>
      break;
    buf[i++] = c;
 1e8:	faf44783          	lbu	a5,-81(s0)
 1ec:	00f90023          	sb	a5,0(s2)
    if (c == '\n' || c == '\r')
 1f0:	0905                	addi	s2,s2,1
 1f2:	ff678713          	addi	a4,a5,-10
 1f6:	00173713          	seqz	a4,a4
 1fa:	17cd                	addi	a5,a5,-13
 1fc:	0017b793          	seqz	a5,a5
 200:	8fd9                	or	a5,a5,a4
 202:	d7f1                	beqz	a5,1ce <gets+0x26>
    buf[i++] = c;
 204:	8c4e                	mv	s8,s3
      break;
  }
  buf[i] = '\0';
 206:	9c5e                	add	s8,s8,s7
 208:	000c0023          	sb	zero,0(s8)
  return buf;
}
 20c:	855e                	mv	a0,s7
 20e:	60e6                	ld	ra,88(sp)
 210:	6446                	ld	s0,80(sp)
 212:	64a6                	ld	s1,72(sp)
 214:	6906                	ld	s2,64(sp)
 216:	79e2                	ld	s3,56(sp)
 218:	7a42                	ld	s4,48(sp)
 21a:	7aa2                	ld	s5,40(sp)
 21c:	7b02                	ld	s6,32(sp)
 21e:	6be2                	ld	s7,24(sp)
 220:	6c42                	ld	s8,16(sp)
 222:	6125                	addi	sp,sp,96
 224:	8082                	ret

0000000000000226 <stat>:

int
stat(const char *n, struct stat *st)
{
 226:	1101                	addi	sp,sp,-32
 228:	ec06                	sd	ra,24(sp)
 22a:	e822                	sd	s0,16(sp)
 22c:	e04a                	sd	s2,0(sp)
 22e:	1000                	addi	s0,sp,32
 230:	892e                	mv	s2,a1
  int fd;
  int r;

  fd = open(n, O_RDONLY);
 232:	4581                	li	a1,0
 234:	194000ef          	jal	3c8 <open>
  if (fd < 0)
 238:	02054263          	bltz	a0,25c <stat+0x36>
 23c:	e426                	sd	s1,8(sp)
 23e:	84aa                	mv	s1,a0
    return -1;
  r = fstat(fd, st);
 240:	85ca                	mv	a1,s2
 242:	19e000ef          	jal	3e0 <fstat>
 246:	892a                	mv	s2,a0
  close(fd);
 248:	8526                	mv	a0,s1
 24a:	166000ef          	jal	3b0 <close>
  return r;
 24e:	64a2                	ld	s1,8(sp)
}
 250:	854a                	mv	a0,s2
 252:	60e2                	ld	ra,24(sp)
 254:	6442                	ld	s0,16(sp)
 256:	6902                	ld	s2,0(sp)
 258:	6105                	addi	sp,sp,32
 25a:	8082                	ret
    return -1;
 25c:	57fd                	li	a5,-1
 25e:	893e                	mv	s2,a5
 260:	bfc5                	j	250 <stat+0x2a>

0000000000000262 <atoi>:

int
atoi(const char *s)
{
 262:	1141                	addi	sp,sp,-16
 264:	e406                	sd	ra,8(sp)
 266:	e022                	sd	s0,0(sp)
 268:	0800                	addi	s0,sp,16
  int n;

  n = 0;
  while ('0' <= *s && *s <= '9')
 26a:	00054683          	lbu	a3,0(a0)
 26e:	fd06879b          	addiw	a5,a3,-48
 272:	0ff7f793          	zext.b	a5,a5
 276:	4625                	li	a2,9
 278:	02f66963          	bltu	a2,a5,2aa <atoi+0x48>
 27c:	872a                	mv	a4,a0
  n = 0;
 27e:	4501                	li	a0,0
    n = n * 10 + *s++ - '0';
 280:	0705                	addi	a4,a4,1
 282:	0025179b          	slliw	a5,a0,0x2
 286:	9fa9                	addw	a5,a5,a0
 288:	0017979b          	slliw	a5,a5,0x1
 28c:	9fb5                	addw	a5,a5,a3
 28e:	fd07851b          	addiw	a0,a5,-48
  while ('0' <= *s && *s <= '9')
 292:	00074683          	lbu	a3,0(a4)
 296:	fd06879b          	addiw	a5,a3,-48
 29a:	0ff7f793          	zext.b	a5,a5
 29e:	fef671e3          	bgeu	a2,a5,280 <atoi+0x1e>
  return n;
}
 2a2:	60a2                	ld	ra,8(sp)
 2a4:	6402                	ld	s0,0(sp)
 2a6:	0141                	addi	sp,sp,16
 2a8:	8082                	ret
  n = 0;
 2aa:	4501                	li	a0,0
 2ac:	bfdd                	j	2a2 <atoi+0x40>

00000000000002ae <memmove>:

void *
memmove(void *vdst, const void *vsrc, int n)
{
 2ae:	1141                	addi	sp,sp,-16
 2b0:	e406                	sd	ra,8(sp)
 2b2:	e022                	sd	s0,0(sp)
 2b4:	0800                	addi	s0,sp,16
  char *dst;
  const char *src;

  dst = vdst;
  src = vsrc;
  if (src > dst) {
 2b6:	02b57563          	bgeu	a0,a1,2e0 <memmove+0x32>
    while (n-- > 0)
 2ba:	00c05f63          	blez	a2,2d8 <memmove+0x2a>
 2be:	1602                	slli	a2,a2,0x20
 2c0:	9201                	srli	a2,a2,0x20
 2c2:	00c507b3          	add	a5,a0,a2
  dst = vdst;
 2c6:	872a                	mv	a4,a0
      *dst++ = *src++;
 2c8:	0585                	addi	a1,a1,1
 2ca:	0705                	addi	a4,a4,1
 2cc:	fff5c683          	lbu	a3,-1(a1)
 2d0:	fed70fa3          	sb	a3,-1(a4)
    while (n-- > 0)
 2d4:	fee79ae3          	bne	a5,a4,2c8 <memmove+0x1a>
    src += n;
    while (n-- > 0)
      *--dst = *--src;
  }
  return vdst;
}
 2d8:	60a2                	ld	ra,8(sp)
 2da:	6402                	ld	s0,0(sp)
 2dc:	0141                	addi	sp,sp,16
 2de:	8082                	ret
    while (n-- > 0)
 2e0:	fec05ce3          	blez	a2,2d8 <memmove+0x2a>
    dst += n;
 2e4:	00c50733          	add	a4,a0,a2
    src += n;
 2e8:	95b2                	add	a1,a1,a2
 2ea:	fff6079b          	addiw	a5,a2,-1
 2ee:	1782                	slli	a5,a5,0x20
 2f0:	9381                	srli	a5,a5,0x20
 2f2:	fff7c793          	not	a5,a5
 2f6:	97ba                	add	a5,a5,a4
      *--dst = *--src;
 2f8:	15fd                	addi	a1,a1,-1
 2fa:	177d                	addi	a4,a4,-1
 2fc:	0005c683          	lbu	a3,0(a1)
 300:	00d70023          	sb	a3,0(a4)
    while (n-- > 0)
 304:	fef71ae3          	bne	a4,a5,2f8 <memmove+0x4a>
 308:	bfc1                	j	2d8 <memmove+0x2a>

000000000000030a <memcmp>:

int
memcmp(const void *s1, const void *s2, uint n)
{
 30a:	1141                	addi	sp,sp,-16
 30c:	e406                	sd	ra,8(sp)
 30e:	e022                	sd	s0,0(sp)
 310:	0800                	addi	s0,sp,16
  const char *p1 = s1, *p2 = s2;
  while (n-- > 0) {
 312:	ce19                	beqz	a2,330 <memcmp+0x26>
 314:	1602                	slli	a2,a2,0x20
 316:	9201                	srli	a2,a2,0x20
 318:	00c506b3          	add	a3,a0,a2
    if (*p1 != *p2) {
 31c:	00054783          	lbu	a5,0(a0)
 320:	0005c703          	lbu	a4,0(a1)
 324:	00e79b63          	bne	a5,a4,33a <memcmp+0x30>
      return *p1 - *p2;
    }
    p1++;
 328:	0505                	addi	a0,a0,1
    p2++;
 32a:	0585                	addi	a1,a1,1
  while (n-- > 0) {
 32c:	fed518e3          	bne	a0,a3,31c <memcmp+0x12>
  }
  return 0;
 330:	4501                	li	a0,0
}
 332:	60a2                	ld	ra,8(sp)
 334:	6402                	ld	s0,0(sp)
 336:	0141                	addi	sp,sp,16
 338:	8082                	ret
      return *p1 - *p2;
 33a:	40e7853b          	subw	a0,a5,a4
 33e:	bfd5                	j	332 <memcmp+0x28>

0000000000000340 <memcpy>:

void *
memcpy(void *dst, const void *src, uint n)
{
 340:	1141                	addi	sp,sp,-16
 342:	e406                	sd	ra,8(sp)
 344:	e022                	sd	s0,0(sp)
 346:	0800                	addi	s0,sp,16
  return memmove(dst, src, n);
 348:	f67ff0ef          	jal	2ae <memmove>
}
 34c:	60a2                	ld	ra,8(sp)
 34e:	6402                	ld	s0,0(sp)
 350:	0141                	addi	sp,sp,16
 352:	8082                	ret

0000000000000354 <sbrk>:

char *
sbrk(int n)
{
 354:	1141                	addi	sp,sp,-16
 356:	e406                	sd	ra,8(sp)
 358:	e022                	sd	s0,0(sp)
 35a:	0800                	addi	s0,sp,16
  return sys_sbrk(n, SBRK_EAGER);
 35c:	4585                	li	a1,1
 35e:	0b2000ef          	jal	410 <sys_sbrk>
}
 362:	60a2                	ld	ra,8(sp)
 364:	6402                	ld	s0,0(sp)
 366:	0141                	addi	sp,sp,16
 368:	8082                	ret

000000000000036a <sbrklazy>:

char *
sbrklazy(int n)
{
 36a:	1141                	addi	sp,sp,-16
 36c:	e406                	sd	ra,8(sp)
 36e:	e022                	sd	s0,0(sp)
 370:	0800                	addi	s0,sp,16
  return sys_sbrk(n, SBRK_LAZY);
 372:	4589                	li	a1,2
 374:	09c000ef          	jal	410 <sys_sbrk>
}
 378:	60a2                	ld	ra,8(sp)
 37a:	6402                	ld	s0,0(sp)
 37c:	0141                	addi	sp,sp,16
 37e:	8082                	ret

0000000000000380 <fork>:
# generated by usys.pl - do not edit
#include "kernel/syscall.h"
.global fork
fork:
 li a7, SYS_fork
 380:	4885                	li	a7,1
 ecall
 382:	00000073          	ecall
 ret
 386:	8082                	ret

0000000000000388 <exit>:
.global exit
exit:
 li a7, SYS_exit
 388:	4889                	li	a7,2
 ecall
 38a:	00000073          	ecall
 ret
 38e:	8082                	ret

0000000000000390 <wait>:
.global wait
wait:
 li a7, SYS_wait
 390:	488d                	li	a7,3
 ecall
 392:	00000073          	ecall
 ret
 396:	8082                	ret

0000000000000398 <pipe>:
.global pipe
pipe:
 li a7, SYS_pipe
 398:	4891                	li	a7,4
 ecall
 39a:	00000073          	ecall
 ret
 39e:	8082                	ret

00000000000003a0 <read>:
.global read
read:
 li a7, SYS_read
 3a0:	4895                	li	a7,5
 ecall
 3a2:	00000073          	ecall
 ret
 3a6:	8082                	ret

00000000000003a8 <write>:
.global write
write:
 li a7, SYS_write
 3a8:	48c1                	li	a7,16
 ecall
 3aa:	00000073          	ecall
 ret
 3ae:	8082                	ret

00000000000003b0 <close>:
.global close
close:
 li a7, SYS_close
 3b0:	48d5                	li	a7,21
 ecall
 3b2:	00000073          	ecall
 ret
 3b6:	8082                	ret

00000000000003b8 <kill>:
.global kill
kill:
 li a7, SYS_kill
 3b8:	4899                	li	a7,6
 ecall
 3ba:	00000073          	ecall
 ret
 3be:	8082                	ret

00000000000003c0 <exec>:
.global exec
exec:
 li a7, SYS_exec
 3c0:	489d                	li	a7,7
 ecall
 3c2:	00000073          	ecall
 ret
 3c6:	8082                	ret

00000000000003c8 <open>:
.global open
open:
 li a7, SYS_open
 3c8:	48bd                	li	a7,15
 ecall
 3ca:	00000073          	ecall
 ret
 3ce:	8082                	ret

00000000000003d0 <mknod>:
.global mknod
mknod:
 li a7, SYS_mknod
 3d0:	48c5                	li	a7,17
 ecall
 3d2:	00000073          	ecall
 ret
 3d6:	8082                	ret

00000000000003d8 <unlink>:
.global unlink
unlink:
 li a7, SYS_unlink
 3d8:	48c9                	li	a7,18
 ecall
 3da:	00000073          	ecall
 ret
 3de:	8082                	ret

00000000000003e0 <fstat>:
.global fstat
fstat:
 li a7, SYS_fstat
 3e0:	48a1                	li	a7,8
 ecall
 3e2:	00000073          	ecall
 ret
 3e6:	8082                	ret

00000000000003e8 <link>:
.global link
link:
 li a7, SYS_link
 3e8:	48cd                	li	a7,19
 ecall
 3ea:	00000073          	ecall
 ret
 3ee:	8082                	ret

00000000000003f0 <mkdir>:
.global mkdir
mkdir:
 li a7, SYS_mkdir
 3f0:	48d1                	li	a7,20
 ecall
 3f2:	00000073          	ecall
 ret
 3f6:	8082                	ret

00000000000003f8 <chdir>:
.global chdir
chdir:
 li a7, SYS_chdir
 3f8:	48a5                	li	a7,9
 ecall
 3fa:	00000073          	ecall
 ret
 3fe:	8082                	ret

0000000000000400 <dup>:
.global dup
dup:
 li a7, SYS_dup
 400:	48a9                	li	a7,10
 ecall
 402:	00000073          	ecall
 ret
 406:	8082                	ret

0000000000000408 <getpid>:
.global getpid
getpid:
 li a7, SYS_getpid
 408:	48ad                	li	a7,11
 ecall
 40a:	00000073          	ecall
 ret
 40e:	8082                	ret

0000000000000410 <sys_sbrk>:
.global sys_sbrk
sys_sbrk:
 li a7, SYS_sbrk
 410:	48b1                	li	a7,12
 ecall
 412:	00000073          	ecall
 ret
 416:	8082                	ret

0000000000000418 <pause>:
.global pause
pause:
 li a7, SYS_pause
 418:	48b5                	li	a7,13
 ecall
 41a:	00000073          	ecall
 ret
 41e:	8082                	ret

0000000000000420 <uptime>:
.global uptime
uptime:
 li a7, SYS_uptime
 420:	48b9                	li	a7,14
 ecall
 422:	00000073          	ecall
 ret
 426:	8082                	ret

0000000000000428 <sync>:
.global sync
sync:
 li a7, SYS_sync
 428:	48d9                	li	a7,22
 ecall
 42a:	00000073          	ecall
 ret
 42e:	8082                	ret

0000000000000430 <putc>:

static char digits[] = "0123456789ABCDEF";

static void
putc(int fd, char c)
{
 430:	1101                	addi	sp,sp,-32
 432:	ec06                	sd	ra,24(sp)
 434:	e822                	sd	s0,16(sp)
 436:	1000                	addi	s0,sp,32
 438:	feb407a3          	sb	a1,-17(s0)
  write(fd, &c, 1);
 43c:	4605                	li	a2,1
 43e:	fef40593          	addi	a1,s0,-17
 442:	f67ff0ef          	jal	3a8 <write>
}
 446:	60e2                	ld	ra,24(sp)
 448:	6442                	ld	s0,16(sp)
 44a:	6105                	addi	sp,sp,32
 44c:	8082                	ret

000000000000044e <printint>:

static void
printint(int fd, long long xx, int base, int sgn)
{
 44e:	715d                	addi	sp,sp,-80
 450:	e486                	sd	ra,72(sp)
 452:	e0a2                	sd	s0,64(sp)
 454:	f84a                	sd	s2,48(sp)
 456:	f44e                	sd	s3,40(sp)
 458:	0880                	addi	s0,sp,80
 45a:	892a                	mv	s2,a0
  char buf[20];
  int i, neg;
  unsigned long long x;

  neg = 0;
  if (sgn && xx < 0) {
 45c:	00d036b3          	snez	a3,a3
 460:	03f5d793          	srli	a5,a1,0x3f
 464:	8efd                	and	a3,a3,a5
  neg = 0;
 466:	4301                	li	t1,0
  if (sgn && xx < 0) {
 468:	c681                	beqz	a3,470 <printint+0x22>
    neg = 1;
    x = -xx;
 46a:	40b005b3          	neg	a1,a1
    neg = 1;
 46e:	4305                	li	t1,1
  } else {
    x = xx;
  }

  i = 0;
 470:	fb840993          	addi	s3,s0,-72
  neg = 0;
 474:	86ce                	mv	a3,s3
  i = 0;
 476:	4701                	li	a4,0
  do {
    buf[i++] = digits[x % base];
 478:	00000817          	auipc	a6,0x0
 47c:	5e080813          	addi	a6,a6,1504 # a58 <digits>
 480:	88ba                	mv	a7,a4
 482:	0017051b          	addiw	a0,a4,1
 486:	872a                	mv	a4,a0
 488:	02c5f7b3          	remu	a5,a1,a2
 48c:	97c2                	add	a5,a5,a6
 48e:	0007c783          	lbu	a5,0(a5)
 492:	00f68023          	sb	a5,0(a3)
  } while ((x /= base) != 0);
 496:	87ae                	mv	a5,a1
 498:	02c5d5b3          	divu	a1,a1,a2
 49c:	0685                	addi	a3,a3,1
 49e:	fec7f1e3          	bgeu	a5,a2,480 <printint+0x32>
  if (neg)
 4a2:	00030b63          	beqz	t1,4b8 <printint+0x6a>
    buf[i++] = '-';
 4a6:	fd040793          	addi	a5,s0,-48
 4aa:	953e                	add	a0,a0,a5
 4ac:	02d00793          	li	a5,45
 4b0:	fef50423          	sb	a5,-24(a0)
 4b4:	0028871b          	addiw	a4,a7,2

  while (--i >= 0)
 4b8:	02e05563          	blez	a4,4e2 <printint+0x94>
 4bc:	fc26                	sd	s1,56(sp)
 4be:	377d                	addiw	a4,a4,-1
 4c0:	00e984b3          	add	s1,s3,a4
 4c4:	19fd                	addi	s3,s3,-1
 4c6:	99ba                	add	s3,s3,a4
 4c8:	1702                	slli	a4,a4,0x20
 4ca:	9301                	srli	a4,a4,0x20
 4cc:	40e989b3          	sub	s3,s3,a4
    putc(fd, buf[i]);
 4d0:	0004c583          	lbu	a1,0(s1)
 4d4:	854a                	mv	a0,s2
 4d6:	f5bff0ef          	jal	430 <putc>
  while (--i >= 0)
 4da:	14fd                	addi	s1,s1,-1
 4dc:	ff349ae3          	bne	s1,s3,4d0 <printint+0x82>
 4e0:	74e2                	ld	s1,56(sp)
}
 4e2:	60a6                	ld	ra,72(sp)
 4e4:	6406                	ld	s0,64(sp)
 4e6:	7942                	ld	s2,48(sp)
 4e8:	79a2                	ld	s3,40(sp)
 4ea:	6161                	addi	sp,sp,80
 4ec:	8082                	ret

00000000000004ee <vprintf>:
}

// Print to the given fd. Only understands %d, %x, %p, %c, %s.
void
vprintf(int fd, const char *fmt, va_list ap)
{
 4ee:	711d                	addi	sp,sp,-96
 4f0:	ec86                	sd	ra,88(sp)
 4f2:	e8a2                	sd	s0,80(sp)
 4f4:	e4a6                	sd	s1,72(sp)
 4f6:	1080                	addi	s0,sp,96
  char *s;
  int c0, c1, c2, i, state;

  state = 0;
  for (i = 0; fmt[i]; i++) {
 4f8:	0005c483          	lbu	s1,0(a1)
 4fc:	2a048063          	beqz	s1,79c <vprintf+0x2ae>
 500:	e0ca                	sd	s2,64(sp)
 502:	fc4e                	sd	s3,56(sp)
 504:	f852                	sd	s4,48(sp)
 506:	f456                	sd	s5,40(sp)
 508:	f05a                	sd	s6,32(sp)
 50a:	ec5e                	sd	s7,24(sp)
 50c:	e862                	sd	s8,16(sp)
 50e:	8b2a                	mv	s6,a0
 510:	8a2e                	mv	s4,a1
 512:	8bb2                	mv	s7,a2
  state = 0;
 514:	4981                	li	s3,0
  for (i = 0; fmt[i]; i++) {
 516:	4901                	li	s2,0
 518:	4701                	li	a4,0
      if (c0 == '%') {
        state = '%';
      } else {
        putc(fd, c0);
      }
    } else if (state == '%') {
 51a:	02500a93          	li	s5,37
      c1 = c2 = 0;
      if (c0)
        c1 = fmt[i + 1] & 0xff;
      if (c1)
        c2 = fmt[i + 2] & 0xff;
      if (c0 == 'd') {
 51e:	06400c13          	li	s8,100
 522:	a00d                	j	544 <vprintf+0x56>
        putc(fd, c0);
 524:	85a6                	mv	a1,s1
 526:	855a                	mv	a0,s6
 528:	f09ff0ef          	jal	430 <putc>
 52c:	a019                	j	532 <vprintf+0x44>
    } else if (state == '%') {
 52e:	03598363          	beq	s3,s5,554 <vprintf+0x66>
  for (i = 0; fmt[i]; i++) {
 532:	0019079b          	addiw	a5,s2,1
 536:	893e                	mv	s2,a5
 538:	873e                	mv	a4,a5
 53a:	97d2                	add	a5,a5,s4
 53c:	0007c483          	lbu	s1,0(a5)
 540:	24048763          	beqz	s1,78e <vprintf+0x2a0>
    c0 = fmt[i] & 0xff;
 544:	0004879b          	sext.w	a5,s1
    if (state == 0) {
 548:	fe0993e3          	bnez	s3,52e <vprintf+0x40>
      if (c0 == '%') {
 54c:	fd579ce3          	bne	a5,s5,524 <vprintf+0x36>
        state = '%';
 550:	89be                	mv	s3,a5
 552:	b7c5                	j	532 <vprintf+0x44>
        c1 = fmt[i + 1] & 0xff;
 554:	00ea06b3          	add	a3,s4,a4
 558:	0016c603          	lbu	a2,1(a3)
      if (c1)
 55c:	24060563          	beqz	a2,7a6 <vprintf+0x2b8>
      if (c0 == 'd') {
 560:	0b878763          	beq	a5,s8,60e <vprintf+0x120>
        printint(fd, va_arg(ap, int), 10, 1);
      } else if (c0 == 'l' && c1 == 'd') {
 564:	f9478693          	addi	a3,a5,-108
 568:	0016b693          	seqz	a3,a3
 56c:	f9c60593          	addi	a1,a2,-100
 570:	0015b593          	seqz	a1,a1
 574:	8df5                	and	a1,a1,a3
 576:	e9c5                	bnez	a1,626 <vprintf+0x138>
        c2 = fmt[i + 2] & 0xff;
 578:	9752                	add	a4,a4,s4
 57a:	00274503          	lbu	a0,2(a4)
        printint(fd, va_arg(ap, uint64), 10, 1);
        i += 1;
      } else if (c0 == 'l' && c1 == 'l' && c2 == 'd') {
 57e:	f9460713          	addi	a4,a2,-108
 582:	00173713          	seqz	a4,a4
 586:	8f75                	and	a4,a4,a3
 588:	f9c50593          	addi	a1,a0,-100
 58c:	0015b593          	seqz	a1,a1
 590:	8df9                	and	a1,a1,a4
 592:	e5dd                	bnez	a1,640 <vprintf+0x152>
        printint(fd, va_arg(ap, uint64), 10, 1);
        i += 2;
      } else if (c0 == 'u') {
 594:	07500593          	li	a1,117
 598:	0cb78163          	beq	a5,a1,65a <vprintf+0x16c>
        printint(fd, va_arg(ap, uint32), 10, 0);
      } else if (c0 == 'l' && c1 == 'u') {
 59c:	f8b60593          	addi	a1,a2,-117
 5a0:	0015b593          	seqz	a1,a1
 5a4:	8df5                	and	a1,a1,a3
 5a6:	e5f1                	bnez	a1,672 <vprintf+0x184>
        printint(fd, va_arg(ap, uint64), 10, 0);
        i += 1;
      } else if (c0 == 'l' && c1 == 'l' && c2 == 'u') {
 5a8:	f8b50593          	addi	a1,a0,-117
 5ac:	0015b593          	seqz	a1,a1
 5b0:	8df9                	and	a1,a1,a4
 5b2:	ede9                	bnez	a1,68c <vprintf+0x19e>
        printint(fd, va_arg(ap, uint64), 10, 0);
        i += 2;
      } else if (c0 == 'x') {
 5b4:	07800593          	li	a1,120
 5b8:	0eb78763          	beq	a5,a1,6a6 <vprintf+0x1b8>
        printint(fd, va_arg(ap, uint32), 16, 0);
      } else if (c0 == 'l' && c1 == 'x') {
 5bc:	f8860613          	addi	a2,a2,-120
 5c0:	00163613          	seqz	a2,a2
 5c4:	8ef1                	and	a3,a3,a2
 5c6:	0e069c63          	bnez	a3,6be <vprintf+0x1d0>
        printint(fd, va_arg(ap, uint64), 16, 0);
        i += 1;
      } else if (c0 == 'l' && c1 == 'l' && c2 == 'x') {
 5ca:	f8850513          	addi	a0,a0,-120
 5ce:	00153513          	seqz	a0,a0
 5d2:	8f69                	and	a4,a4,a0
 5d4:	10071263          	bnez	a4,6d8 <vprintf+0x1ea>
        printint(fd, va_arg(ap, uint64), 16, 0);
        i += 2;
      } else if (c0 == 'p') {
 5d8:	07000713          	li	a4,112
 5dc:	10e78a63          	beq	a5,a4,6f0 <vprintf+0x202>
        printptr(fd, va_arg(ap, uint64));
      } else if (c0 == 'c') {
 5e0:	06300713          	li	a4,99
 5e4:	14e78a63          	beq	a5,a4,738 <vprintf+0x24a>
        putc(fd, va_arg(ap, uint32));
      } else if (c0 == 's') {
 5e8:	07300713          	li	a4,115
 5ec:	16e78063          	beq	a5,a4,74c <vprintf+0x25e>
        if ((s = va_arg(ap, char *)) == 0)
          s = "(null)";
        for (; *s; s++)
          putc(fd, *s);
      } else if (c0 == '%') {
 5f0:	02500713          	li	a4,37
 5f4:	18e78863          	beq	a5,a4,784 <vprintf+0x296>
        putc(fd, '%');
      } else {
        // Unknown % sequence.  Print it to draw attention.
        putc(fd, '%');
 5f8:	02500593          	li	a1,37
 5fc:	855a                	mv	a0,s6
 5fe:	e33ff0ef          	jal	430 <putc>
        putc(fd, c0);
 602:	85a6                	mv	a1,s1
 604:	855a                	mv	a0,s6
 606:	e2bff0ef          	jal	430 <putc>
      }

      state = 0;
 60a:	4981                	li	s3,0
 60c:	b71d                	j	532 <vprintf+0x44>
        printint(fd, va_arg(ap, int), 10, 1);
 60e:	008b8493          	addi	s1,s7,8
 612:	4685                	li	a3,1
 614:	4629                	li	a2,10
 616:	000ba583          	lw	a1,0(s7)
 61a:	855a                	mv	a0,s6
 61c:	e33ff0ef          	jal	44e <printint>
 620:	8ba6                	mv	s7,s1
      state = 0;
 622:	4981                	li	s3,0
 624:	b739                	j	532 <vprintf+0x44>
        printint(fd, va_arg(ap, uint64), 10, 1);
 626:	008b8493          	addi	s1,s7,8
 62a:	4685                	li	a3,1
 62c:	4629                	li	a2,10
 62e:	000bb583          	ld	a1,0(s7)
 632:	855a                	mv	a0,s6
 634:	e1bff0ef          	jal	44e <printint>
        i += 1;
 638:	2905                	addiw	s2,s2,1
        printint(fd, va_arg(ap, uint64), 10, 1);
 63a:	8ba6                	mv	s7,s1
      state = 0;
 63c:	4981                	li	s3,0
 63e:	bdd5                	j	532 <vprintf+0x44>
        printint(fd, va_arg(ap, uint64), 10, 1);
 640:	008b8493          	addi	s1,s7,8
 644:	4685                	li	a3,1
 646:	4629                	li	a2,10
 648:	000bb583          	ld	a1,0(s7)
 64c:	855a                	mv	a0,s6
 64e:	e01ff0ef          	jal	44e <printint>
        i += 2;
 652:	2909                	addiw	s2,s2,2
        printint(fd, va_arg(ap, uint64), 10, 1);
 654:	8ba6                	mv	s7,s1
      state = 0;
 656:	4981                	li	s3,0
        i += 2;
 658:	bde9                	j	532 <vprintf+0x44>
        printint(fd, va_arg(ap, uint32), 10, 0);
 65a:	008b8493          	addi	s1,s7,8
 65e:	4681                	li	a3,0
 660:	4629                	li	a2,10
 662:	000be583          	lwu	a1,0(s7)
 666:	855a                	mv	a0,s6
 668:	de7ff0ef          	jal	44e <printint>
 66c:	8ba6                	mv	s7,s1
      state = 0;
 66e:	4981                	li	s3,0
 670:	b5c9                	j	532 <vprintf+0x44>
        printint(fd, va_arg(ap, uint64), 10, 0);
 672:	008b8493          	addi	s1,s7,8
 676:	4681                	li	a3,0
 678:	4629                	li	a2,10
 67a:	000bb583          	ld	a1,0(s7)
 67e:	855a                	mv	a0,s6
 680:	dcfff0ef          	jal	44e <printint>
        i += 1;
 684:	2905                	addiw	s2,s2,1
        printint(fd, va_arg(ap, uint64), 10, 0);
 686:	8ba6                	mv	s7,s1
      state = 0;
 688:	4981                	li	s3,0
 68a:	b565                	j	532 <vprintf+0x44>
        printint(fd, va_arg(ap, uint64), 10, 0);
 68c:	008b8493          	addi	s1,s7,8
 690:	4681                	li	a3,0
 692:	4629                	li	a2,10
 694:	000bb583          	ld	a1,0(s7)
 698:	855a                	mv	a0,s6
 69a:	db5ff0ef          	jal	44e <printint>
        i += 2;
 69e:	2909                	addiw	s2,s2,2
        printint(fd, va_arg(ap, uint64), 10, 0);
 6a0:	8ba6                	mv	s7,s1
      state = 0;
 6a2:	4981                	li	s3,0
        i += 2;
 6a4:	b579                	j	532 <vprintf+0x44>
        printint(fd, va_arg(ap, uint32), 16, 0);
 6a6:	008b8493          	addi	s1,s7,8
 6aa:	4681                	li	a3,0
 6ac:	4641                	li	a2,16
 6ae:	000be583          	lwu	a1,0(s7)
 6b2:	855a                	mv	a0,s6
 6b4:	d9bff0ef          	jal	44e <printint>
 6b8:	8ba6                	mv	s7,s1
      state = 0;
 6ba:	4981                	li	s3,0
 6bc:	bd9d                	j	532 <vprintf+0x44>
        printint(fd, va_arg(ap, uint64), 16, 0);
 6be:	008b8493          	addi	s1,s7,8
 6c2:	4681                	li	a3,0
 6c4:	4641                	li	a2,16
 6c6:	000bb583          	ld	a1,0(s7)
 6ca:	855a                	mv	a0,s6
 6cc:	d83ff0ef          	jal	44e <printint>
        i += 1;
 6d0:	2905                	addiw	s2,s2,1
        printint(fd, va_arg(ap, uint64), 16, 0);
 6d2:	8ba6                	mv	s7,s1
      state = 0;
 6d4:	4981                	li	s3,0
 6d6:	bdb1                	j	532 <vprintf+0x44>
        printint(fd, va_arg(ap, uint64), 16, 0);
 6d8:	008b8493          	addi	s1,s7,8
 6dc:	4641                	li	a2,16
 6de:	000bb583          	ld	a1,0(s7)
 6e2:	855a                	mv	a0,s6
 6e4:	d6bff0ef          	jal	44e <printint>
        i += 2;
 6e8:	2909                	addiw	s2,s2,2
        printint(fd, va_arg(ap, uint64), 16, 0);
 6ea:	8ba6                	mv	s7,s1
      state = 0;
 6ec:	4981                	li	s3,0
        i += 2;
 6ee:	b591                	j	532 <vprintf+0x44>
 6f0:	e466                	sd	s9,8(sp)
        printptr(fd, va_arg(ap, uint64));
 6f2:	008b8793          	addi	a5,s7,8
 6f6:	8cbe                	mv	s9,a5
 6f8:	000bb983          	ld	s3,0(s7)
  putc(fd, '0');
 6fc:	03000593          	li	a1,48
 700:	855a                	mv	a0,s6
 702:	d2fff0ef          	jal	430 <putc>
  putc(fd, 'x');
 706:	07800593          	li	a1,120
 70a:	855a                	mv	a0,s6
 70c:	d25ff0ef          	jal	430 <putc>
 710:	44c1                	li	s1,16
    putc(fd, digits[x >> (sizeof(uint64) * 8 - 4)]);
 712:	00000b97          	auipc	s7,0x0
 716:	346b8b93          	addi	s7,s7,838 # a58 <digits>
 71a:	03c9d793          	srli	a5,s3,0x3c
 71e:	97de                	add	a5,a5,s7
 720:	0007c583          	lbu	a1,0(a5)
 724:	855a                	mv	a0,s6
 726:	d0bff0ef          	jal	430 <putc>
  for (i = 0; i < (sizeof(uint64) * 2); i++, x <<= 4)
 72a:	0992                	slli	s3,s3,0x4
 72c:	34fd                	addiw	s1,s1,-1
 72e:	f4f5                	bnez	s1,71a <vprintf+0x22c>
        printptr(fd, va_arg(ap, uint64));
 730:	8be6                	mv	s7,s9
      state = 0;
 732:	4981                	li	s3,0
 734:	6ca2                	ld	s9,8(sp)
 736:	bbf5                	j	532 <vprintf+0x44>
        putc(fd, va_arg(ap, uint32));
 738:	008b8493          	addi	s1,s7,8
 73c:	000bc583          	lbu	a1,0(s7)
 740:	855a                	mv	a0,s6
 742:	cefff0ef          	jal	430 <putc>
 746:	8ba6                	mv	s7,s1
      state = 0;
 748:	4981                	li	s3,0
 74a:	b3e5                	j	532 <vprintf+0x44>
        if ((s = va_arg(ap, char *)) == 0)
 74c:	008b8993          	addi	s3,s7,8
 750:	000bb483          	ld	s1,0(s7)
 754:	cc91                	beqz	s1,770 <vprintf+0x282>
        for (; *s; s++)
 756:	0004c583          	lbu	a1,0(s1)
 75a:	c195                	beqz	a1,77e <vprintf+0x290>
          putc(fd, *s);
 75c:	855a                	mv	a0,s6
 75e:	cd3ff0ef          	jal	430 <putc>
        for (; *s; s++)
 762:	0485                	addi	s1,s1,1
 764:	0004c583          	lbu	a1,0(s1)
 768:	f9f5                	bnez	a1,75c <vprintf+0x26e>
        if ((s = va_arg(ap, char *)) == 0)
 76a:	8bce                	mv	s7,s3
      state = 0;
 76c:	4981                	li	s3,0
 76e:	b3d1                	j	532 <vprintf+0x44>
          s = "(null)";
 770:	00000497          	auipc	s1,0x0
 774:	2e048493          	addi	s1,s1,736 # a50 <malloc+0x1ae>
        for (; *s; s++)
 778:	02800593          	li	a1,40
 77c:	b7c5                	j	75c <vprintf+0x26e>
        if ((s = va_arg(ap, char *)) == 0)
 77e:	8bce                	mv	s7,s3
      state = 0;
 780:	4981                	li	s3,0
 782:	bb45                	j	532 <vprintf+0x44>
        putc(fd, '%');
 784:	85be                	mv	a1,a5
 786:	855a                	mv	a0,s6
 788:	ca9ff0ef          	jal	430 <putc>
 78c:	bdbd                	j	60a <vprintf+0x11c>
 78e:	6906                	ld	s2,64(sp)
 790:	79e2                	ld	s3,56(sp)
 792:	7a42                	ld	s4,48(sp)
 794:	7aa2                	ld	s5,40(sp)
 796:	7b02                	ld	s6,32(sp)
 798:	6be2                	ld	s7,24(sp)
 79a:	6c42                	ld	s8,16(sp)
    }
  }
}
 79c:	60e6                	ld	ra,88(sp)
 79e:	6446                	ld	s0,80(sp)
 7a0:	64a6                	ld	s1,72(sp)
 7a2:	6125                	addi	sp,sp,96
 7a4:	8082                	ret
      if (c0 == 'd') {
 7a6:	06400713          	li	a4,100
 7aa:	e6e782e3          	beq	a5,a4,60e <vprintf+0x120>
      } else if (c0 == 'l' && c1 == 'd') {
 7ae:	f9478693          	addi	a3,a5,-108
 7b2:	0016b693          	seqz	a3,a3
      c1 = c2 = 0;
 7b6:	8532                	mv	a0,a2
      } else if (c0 == 'l' && c1 == 'l' && c2 == 'd') {
 7b8:	4701                	li	a4,0
 7ba:	bbe9                	j	594 <vprintf+0xa6>

00000000000007bc <fprintf>:

void
fprintf(int fd, const char *fmt, ...)
{
 7bc:	715d                	addi	sp,sp,-80
 7be:	ec06                	sd	ra,24(sp)
 7c0:	e822                	sd	s0,16(sp)
 7c2:	1000                	addi	s0,sp,32
 7c4:	e010                	sd	a2,0(s0)
 7c6:	e414                	sd	a3,8(s0)
 7c8:	e818                	sd	a4,16(s0)
 7ca:	ec1c                	sd	a5,24(s0)
 7cc:	03043023          	sd	a6,32(s0)
 7d0:	03143423          	sd	a7,40(s0)
  va_list ap;

  va_start(ap, fmt);
 7d4:	8622                	mv	a2,s0
 7d6:	fe843423          	sd	s0,-24(s0)
  vprintf(fd, fmt, ap);
 7da:	d15ff0ef          	jal	4ee <vprintf>
}
 7de:	60e2                	ld	ra,24(sp)
 7e0:	6442                	ld	s0,16(sp)
 7e2:	6161                	addi	sp,sp,80
 7e4:	8082                	ret

00000000000007e6 <printf>:

void
printf(const char *fmt, ...)
{
 7e6:	711d                	addi	sp,sp,-96
 7e8:	ec06                	sd	ra,24(sp)
 7ea:	e822                	sd	s0,16(sp)
 7ec:	1000                	addi	s0,sp,32
 7ee:	e40c                	sd	a1,8(s0)
 7f0:	e810                	sd	a2,16(s0)
 7f2:	ec14                	sd	a3,24(s0)
 7f4:	f018                	sd	a4,32(s0)
 7f6:	f41c                	sd	a5,40(s0)
 7f8:	03043823          	sd	a6,48(s0)
 7fc:	03143c23          	sd	a7,56(s0)
  va_list ap;

  va_start(ap, fmt);
 800:	00840613          	addi	a2,s0,8
 804:	fec43423          	sd	a2,-24(s0)
  vprintf(1, fmt, ap);
 808:	85aa                	mv	a1,a0
 80a:	4505                	li	a0,1
 80c:	ce3ff0ef          	jal	4ee <vprintf>
}
 810:	60e2                	ld	ra,24(sp)
 812:	6442                	ld	s0,16(sp)
 814:	6125                	addi	sp,sp,96
 816:	8082                	ret

0000000000000818 <free>:
static Header base;
static Header *freep;

void
free(void *ap)
{
 818:	1141                	addi	sp,sp,-16
 81a:	e406                	sd	ra,8(sp)
 81c:	e022                	sd	s0,0(sp)
 81e:	0800                	addi	s0,sp,16
  Header *bp, *p;

  bp = (Header *)ap - 1;
 820:	ff050713          	addi	a4,a0,-16
  for (p = freep; !(bp > p && bp < p->s.ptr); p = p->s.ptr)
 824:	00000797          	auipc	a5,0x0
 828:	7dc7b783          	ld	a5,2012(a5) # 1000 <freep>
 82c:	a095                	j	890 <free+0x78>
    if (p >= p->s.ptr && (bp > p || bp < p->s.ptr))
      break;
  if (bp + bp->s.size == p->s.ptr) {
 82e:	ff852583          	lw	a1,-8(a0)
 832:	6390                	ld	a2,0(a5)
 834:	02059813          	slli	a6,a1,0x20
 838:	01c85693          	srli	a3,a6,0x1c
 83c:	96ba                	add	a3,a3,a4
 83e:	02d60563          	beq	a2,a3,868 <free+0x50>
    bp->s.size += p->s.ptr->s.size;
    bp->s.ptr = p->s.ptr->s.ptr;
 842:	fec53823          	sd	a2,-16(a0)
  } else
    bp->s.ptr = p->s.ptr;
  if (p + p->s.size == bp) {
 846:	4790                	lw	a2,8(a5)
 848:	02061593          	slli	a1,a2,0x20
 84c:	01c5d693          	srli	a3,a1,0x1c
 850:	96be                	add	a3,a3,a5
 852:	02d70263          	beq	a4,a3,876 <free+0x5e>
    p->s.size += bp->s.size;
    p->s.ptr = bp->s.ptr;
 856:	e398                	sd	a4,0(a5)
  } else
    p->s.ptr = bp;
  freep = p;
 858:	00000717          	auipc	a4,0x0
 85c:	7af73423          	sd	a5,1960(a4) # 1000 <freep>
}
 860:	60a2                	ld	ra,8(sp)
 862:	6402                	ld	s0,0(sp)
 864:	0141                	addi	sp,sp,16
 866:	8082                	ret
    bp->s.size += p->s.ptr->s.size;
 868:	4614                	lw	a3,8(a2)
 86a:	9ead                	addw	a3,a3,a1
 86c:	fed52c23          	sw	a3,-8(a0)
    bp->s.ptr = p->s.ptr->s.ptr;
 870:	6394                	ld	a3,0(a5)
 872:	6290                	ld	a2,0(a3)
 874:	b7f9                	j	842 <free+0x2a>
    p->s.size += bp->s.size;
 876:	ff852703          	lw	a4,-8(a0)
 87a:	9f31                	addw	a4,a4,a2
 87c:	c798                	sw	a4,8(a5)
    p->s.ptr = bp->s.ptr;
 87e:	ff053703          	ld	a4,-16(a0)
 882:	bfd1                	j	856 <free+0x3e>
    if (p >= p->s.ptr && (bp > p || bp < p->s.ptr))
 884:	6394                	ld	a3,0(a5)
 886:	00d7e463          	bltu	a5,a3,88e <free+0x76>
 88a:	fad762e3          	bltu	a4,a3,82e <free+0x16>
 88e:	87b6                	mv	a5,a3
  for (p = freep; !(bp > p && bp < p->s.ptr); p = p->s.ptr)
 890:	fee7fae3          	bgeu	a5,a4,884 <free+0x6c>
 894:	6394                	ld	a3,0(a5)
 896:	f8d76ce3          	bltu	a4,a3,82e <free+0x16>
    if (p >= p->s.ptr && (bp > p || bp < p->s.ptr))
 89a:	f8d7fae3          	bgeu	a5,a3,82e <free+0x16>
 89e:	87b6                	mv	a5,a3
 8a0:	bfc5                	j	890 <free+0x78>

00000000000008a2 <malloc>:
  return freep;
}

void *
malloc(uint nbytes)
{
 8a2:	7139                	addi	sp,sp,-64
 8a4:	fc06                	sd	ra,56(sp)
 8a6:	f822                	sd	s0,48(sp)
 8a8:	f04a                	sd	s2,32(sp)
 8aa:	ec4e                	sd	s3,24(sp)
 8ac:	0080                	addi	s0,sp,64
  Header *p, *prevp;
  uint nunits;

  nunits = (nbytes + sizeof(Header) - 1) / sizeof(Header) + 1;
 8ae:	02051993          	slli	s3,a0,0x20
 8b2:	0209d993          	srli	s3,s3,0x20
 8b6:	09bd                	addi	s3,s3,15
 8b8:	0049d993          	srli	s3,s3,0x4
 8bc:	2985                	addiw	s3,s3,1
 8be:	894e                	mv	s2,s3
  if ((prevp = freep) == 0) {
 8c0:	00000517          	auipc	a0,0x0
 8c4:	74053503          	ld	a0,1856(a0) # 1000 <freep>
 8c8:	c905                	beqz	a0,8f8 <malloc+0x56>
    base.s.ptr = freep = prevp = &base;
    base.s.size = 0;
  }
  for (p = prevp->s.ptr;; prevp = p, p = p->s.ptr) {
 8ca:	611c                	ld	a5,0(a0)
    if (p->s.size >= nunits) {
 8cc:	4798                	lw	a4,8(a5)
 8ce:	09377663          	bgeu	a4,s3,95a <malloc+0xb8>
 8d2:	f426                	sd	s1,40(sp)
 8d4:	e852                	sd	s4,16(sp)
 8d6:	e456                	sd	s5,8(sp)
 8d8:	e05a                	sd	s6,0(sp)
  if (nu < 4096)
 8da:	8a4e                	mv	s4,s3
 8dc:	6705                	lui	a4,0x1
 8de:	00e9f363          	bgeu	s3,a4,8e4 <malloc+0x42>
 8e2:	6a05                	lui	s4,0x1
 8e4:	000a0b1b          	sext.w	s6,s4
  p = sbrk(nu * sizeof(Header));
 8e8:	004a1a1b          	slliw	s4,s4,0x4
        p->s.size = nunits;
      }
      freep = prevp;
      return (void *)(p + 1);
    }
    if (p == freep)
 8ec:	00000497          	auipc	s1,0x0
 8f0:	71448493          	addi	s1,s1,1812 # 1000 <freep>
  if (p == SBRK_ERROR)
 8f4:	5afd                	li	s5,-1
 8f6:	a83d                	j	934 <malloc+0x92>
 8f8:	f426                	sd	s1,40(sp)
 8fa:	e852                	sd	s4,16(sp)
 8fc:	e456                	sd	s5,8(sp)
 8fe:	e05a                	sd	s6,0(sp)
    base.s.ptr = freep = prevp = &base;
 900:	00000797          	auipc	a5,0x0
 904:	71078793          	addi	a5,a5,1808 # 1010 <base>
 908:	00000717          	auipc	a4,0x0
 90c:	6ef73c23          	sd	a5,1784(a4) # 1000 <freep>
 910:	e39c                	sd	a5,0(a5)
    base.s.size = 0;
 912:	0007a423          	sw	zero,8(a5)
    if (p->s.size >= nunits) {
 916:	b7d1                	j	8da <malloc+0x38>
        prevp->s.ptr = p->s.ptr;
 918:	6398                	ld	a4,0(a5)
 91a:	e118                	sd	a4,0(a0)
 91c:	a899                	j	972 <malloc+0xd0>
  hp->s.size = nu;
 91e:	01652423          	sw	s6,8(a0)
  free((void *)(hp + 1));
 922:	0541                	addi	a0,a0,16
 924:	ef5ff0ef          	jal	818 <free>
  return freep;
 928:	6088                	ld	a0,0(s1)
      if ((p = morecore(nunits)) == 0)
 92a:	c125                	beqz	a0,98a <malloc+0xe8>
  for (p = prevp->s.ptr;; prevp = p, p = p->s.ptr) {
 92c:	611c                	ld	a5,0(a0)
    if (p->s.size >= nunits) {
 92e:	4798                	lw	a4,8(a5)
 930:	03277163          	bgeu	a4,s2,952 <malloc+0xb0>
    if (p == freep)
 934:	6098                	ld	a4,0(s1)
 936:	853e                	mv	a0,a5
 938:	fef71ae3          	bne	a4,a5,92c <malloc+0x8a>
  p = sbrk(nu * sizeof(Header));
 93c:	8552                	mv	a0,s4
 93e:	a17ff0ef          	jal	354 <sbrk>
  if (p == SBRK_ERROR)
 942:	fd551ee3          	bne	a0,s5,91e <malloc+0x7c>
        return 0;
 946:	4501                	li	a0,0
 948:	74a2                	ld	s1,40(sp)
 94a:	6a42                	ld	s4,16(sp)
 94c:	6aa2                	ld	s5,8(sp)
 94e:	6b02                	ld	s6,0(sp)
 950:	a03d                	j	97e <malloc+0xdc>
 952:	74a2                	ld	s1,40(sp)
 954:	6a42                	ld	s4,16(sp)
 956:	6aa2                	ld	s5,8(sp)
 958:	6b02                	ld	s6,0(sp)
      if (p->s.size == nunits)
 95a:	fae90fe3          	beq	s2,a4,918 <malloc+0x76>
        p->s.size -= nunits;
 95e:	4137073b          	subw	a4,a4,s3
 962:	c798                	sw	a4,8(a5)
        p += p->s.size;
 964:	02071693          	slli	a3,a4,0x20
 968:	01c6d713          	srli	a4,a3,0x1c
 96c:	97ba                	add	a5,a5,a4
        p->s.size = nunits;
 96e:	0137a423          	sw	s3,8(a5)
      freep = prevp;
 972:	00000717          	auipc	a4,0x0
 976:	68a73723          	sd	a0,1678(a4) # 1000 <freep>
      return (void *)(p + 1);
 97a:	01078513          	addi	a0,a5,16
  }
}
 97e:	70e2                	ld	ra,56(sp)
 980:	7442                	ld	s0,48(sp)
 982:	7902                	ld	s2,32(sp)
 984:	69e2                	ld	s3,24(sp)
 986:	6121                	addi	sp,sp,64
 988:	8082                	ret
 98a:	74a2                	ld	s1,40(sp)
 98c:	6a42                	ld	s4,16(sp)
 98e:	6aa2                	ld	s5,8(sp)
 990:	6b02                	ld	s6,0(sp)
 992:	b7f5                	j	97e <malloc+0xdc>
