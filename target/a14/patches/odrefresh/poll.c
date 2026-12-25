// SPDX-License-Identifier: GPL-3.0-or-later
// odrefresh kills dex2oat after 120 seconds, the speed filter needs longer

#define SYS_ppoll 73
#define SYS_waitid 95
#define P_PIDFD 3
#define WNOHANG 1
#define WEXITED 4
#define WNOWAIT 0x01000000
#define EINTR 4

#define DEX2OAT_TIMEOUT 480

struct pollfd {
    int fd;
    short events;
    short revents;
};

struct timespec {
    long tv_sec;
    long tv_nsec;
};

static long syscall5(long nr, long a, long b, long c, long d, long e)
{
    register long x8 __asm__("x8") = nr;
    register long x0 __asm__("x0") = a;
    register long x1 __asm__("x1") = b;
    register long x2 __asm__("x2") = c;
    register long x3 __asm__("x3") = d;
    register long x4 __asm__("x4") = e;

    __asm__ volatile("svc #0" : "+r"(x0)
                     : "r"(x8), "r"(x1), "r"(x2), "r"(x3), "r"(x4)
                     : "memory", "cc");
    return x0;
}

int poll(struct pollfd *fds, unsigned long count, int timeout)
{
    struct timespec ts = { timeout / 1000, timeout % 1000 * 1000000L };
    long ret;

    if (count == 1 && !syscall5(SYS_waitid, P_PIDFD, fds->fd, 0,
                                WEXITED | WNOHANG | WNOWAIT, 0)) {
        ts.tv_sec = DEX2OAT_TIMEOUT;
        ts.tv_nsec = 0;
    }

    do {
        ret = syscall5(SYS_ppoll, (long)fds, count,
                       timeout < 0 ? 0 : (long)&ts, 0, 0);
    } while (ret == -EINTR);

    return ret < 0 ? -1 : ret;
}
