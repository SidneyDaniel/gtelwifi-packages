#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/syscall.h>
#include <unistd.h>

#if defined(__arm__) && SYS_memfd_create != 385
#error Unexpected ARM EABI memfd_create number
#endif
#define CHECK(expr) do { if (!(expr)) { fprintf(stderr, "line %d: %s (%s)\n", __LINE__, #expr, strerror(errno)); return 1; } } while (0)
#define FAILS(expr, err) do { errno = 0; CHECK((expr) == -1 && errno == (err)); } while (0)

int main(void)
{
    int fd = syscall(SYS_memfd_create, "r10-test", MFD_ALLOW_SEALING | MFD_CLOEXEC);
    CHECK(fd >= 0);
    CHECK(fcntl(fd, F_GETFD) & FD_CLOEXEC);
    CHECK(fcntl(fd, F_GET_SEALS) == 0);
    FAILS(fcntl(fd, F_ADD_SEALS, 0x40000000), EINVAL);
    CHECK(ftruncate(fd, 4096) == 0);
    CHECK(fcntl(fd, F_ADD_SEALS, F_SEAL_GROW | F_SEAL_SHRINK) == 0);
    FAILS(ftruncate(fd, 4097), EPERM);
    FAILS(ftruncate(fd, 4095), EPERM);
    FAILS(pwrite(fd, "x", 1, 4096), EPERM);
    CHECK(pwrite(fd, "OK", 2, 0) == 2);
    void *p = mmap(NULL, 4096, PROT_WRITE | PROT_READ, MAP_SHARED, fd, 0);
    CHECK(p != MAP_FAILED);
    FAILS(fcntl(fd, F_ADD_SEALS, F_SEAL_WRITE), EBUSY);
    CHECK(munmap(p, 4096) == 0);
    CHECK(fcntl(fd, F_ADD_SEALS, F_SEAL_WRITE | F_SEAL_SEAL) == 0);
    CHECK(fcntl(fd, F_GET_SEALS) == 15);
    FAILS(pwrite(fd, "!", 1, 0), EPERM);
    FAILS(fallocate(fd, FALLOC_FL_PUNCH_HOLE | FALLOC_FL_KEEP_SIZE, 0, 4096), EPERM);
    errno = 0;
    CHECK(mmap(NULL, 4096, PROT_WRITE, MAP_SHARED, fd, 0) == MAP_FAILED && errno == EPERM);
    FAILS(fcntl(fd, F_ADD_SEALS, 0), EPERM);
    char buf[2];
    CHECK(pread(fd, buf, sizeof(buf), 0) == 2 && !memcmp(buf, "OK", 2));
    CHECK(close(fd) == 0);
    fd = syscall(SYS_memfd_create, "no-sealing", 0);
    CHECK(fd >= 0 && fcntl(fd, F_GET_SEALS) == F_SEAL_SEAL);
    FAILS(fcntl(fd, F_ADD_SEALS, F_SEAL_GROW), EPERM);
    CHECK(close(fd) == 0);
    FAILS(syscall(SYS_memfd_create, "invalid", 0x80000000U), EINVAL);
    puts("PASS memfd, CLOEXEC, seals, truncate, write, fallocate, mmap");
    return 0;
}
