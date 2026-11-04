/*
** Copyright (c) 2026 Elloramir
**
** Permission is hereby granted, free of charge, to any person obtaining a copy
** of this software and associated documentation files (the "Software"), to
** deal in the Software without restriction, including without limitation the
** rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
** sell copies of the Software, and to permit persons to whom the Software is
** furnished to do so, subject to the following conditions:
**
** The above copyright notice and this permission notice shall be included in
** all copies or substantial portions of the Software.
**
** THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
** IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
** FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
** AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
** LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
** FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
** IN THE SOFTWARE.
*/

/* What differs between the systems, in one place, before anything else is included. The rest of the program is written against
** POSIX; on Windows (MinGW-w64) the few calls it lacks are given here under their POSIX names, and the three things every system does
** its own way are functions: the path of the running executable, the folders of the user and a clock. */

#include <stdint.h>
#include <math.h>

#if defined(_WIN32)
  #ifndef WIN32_LEAN_AND_MEAN
    #define WIN32_LEAN_AND_MEAN
  #endif
  #ifndef NOMINMAX
    #define NOMINMAX
  #endif
  #include <windows.h>
  #include <mmsystem.h>
  #include <direct.h>
  #include <io.h>
  #include <fcntl.h>
  /* names of the Windows headers that the compiler uses for its own things */
  #define TokenType Cherry_TokenType
  #undef CALLBACK_EVENT
  #include <sys/stat.h>
  #include <stdio.h>
  #include <stdlib.h>
  #include <string.h>
  #include <errno.h>
  #include <time.h>

  /* mkdir takes no mode on Windows */
  #define mkdir(path, mode) _mkdir(path)

  /* realpath: the full path of a file that exists, like POSIX (NULL and errno ENOENT when it does not) */
  static char* cherry_realpath(const char *path, char *out) {
    char full[MAX_PATH * 4];
    DWORD n;
    char *p;
    if (GetFileAttributesA(path) == INVALID_FILE_ATTRIBUTES) { errno = ENOENT; return NULL; }
    n = GetFullPathNameA(path, (DWORD) sizeof full, full, NULL);
    if (n == 0 || n >= sizeof full) { errno = ENAMETOOLONG; return NULL; }
    for (p = full; *p; p++) { if (*p == '\\') { *p = '/'; } }
    if (!out) { return _strdup(full); }
    memcpy(out, full, (size_t) n + 1);
    return out;
  }
  #define realpath(path, out) cherry_realpath(path, out)

  static struct tm* cherry_localtime_r(const time_t *t, struct tm *out) { return localtime_s(out, t) == 0 ? out : NULL; }
  static struct tm* cherry_gmtime_r(const time_t *t, struct tm *out) { return gmtime_s(out, t) == 0 ? out : NULL; }
  #undef localtime_r
  #undef gmtime_r
  #define localtime_r cherry_localtime_r
  #define gmtime_r cherry_gmtime_r
#else
  #include <unistd.h>
  #include <sys/stat.h>
  #include <time.h>
  #include <stdio.h>
  #include <stdlib.h>
  #include <string.h>
  #include <errno.h>
  #if defined(__APPLE__)
    #include <mach-o/dyld.h>
  #endif
#endif

#define CHERRY_PLATFORM_PATHMAX 4096

#if defined(_WIN32)
  #define CHERRY_PLATFORM "windows"
#elif defined(__APPLE__)
  #define CHERRY_PLATFORM "macos"
#else
  #define CHERRY_PLATFORM "linux"
#endif

/* The path of the running executable, with '/' between folders; 0 when it cannot be known. */
static int platform_exe_path(char *buf, size_t n) {
#if defined(_WIN32)
  DWORD k = GetModuleFileNameA(NULL, buf, (DWORD) n);
  char *p;
  if (k == 0 || (size_t) k >= n) { return 0; }
  for (p = buf; *p; p++) { if (*p == '\\') { *p = '/'; } }
  return 1;
#elif defined(__APPLE__)
  char raw[CHERRY_PLATFORM_PATHMAX];
  uint32_t k = (uint32_t) sizeof raw;
  if (_NSGetExecutablePath(raw, &k) != 0) { return 0; }
  if (!realpath(raw, buf)) { snprintf(buf, n, "%s", raw); }
  return 1;
#else
  ssize_t k = readlink("/proc/self/exe", buf, n - 1);
  if (k <= 0) { return 0; }
  buf[k] = '\0';
  return 1;
#endif
}

/* The folder of the running executable. */
static int platform_exe_dir(char *buf, size_t n) {
  char *slash;
  if (!platform_exe_path(buf, n)) { return 0; }
  slash = strrchr(buf, '/');
  if (slash && slash != buf) { *slash = '\0'; }
  return 1;
}

/* A folder of the user: 0 home, 1 temp, 2 data, 3 config, 4 cache (5, the executable's, is platform_exe_dir). Each system has its
** conventions: XDG on Linux, ~/Library on macOS, the known folders of the profile on Windows. */
static int platform_user_dir(int which, char *buf, size_t n) {
  const char *env;
#if defined(_WIN32)
  const char *home = getenv("USERPROFILE");
  char *p;
  if (!home) { home = "C:/"; }
  switch (which) {
    case 0: snprintf(buf, n, "%s", home); break;
    case 1: {
      DWORD k = GetTempPathA((DWORD) n, buf);
      if (k == 0 || (size_t) k >= n) { return 0; }
      if (k > 1 && (buf[k - 1] == '\\' || buf[k - 1] == '/')) { buf[k - 1] = '\0'; }
      break;
    }
    case 2: case 3: env = getenv("APPDATA"); if (env) { snprintf(buf, n, "%s", env); } else { snprintf(buf, n, "%s/AppData/Roaming", home); } break;
    case 4: env = getenv("LOCALAPPDATA"); if (env) { snprintf(buf, n, "%s", env); } else { snprintf(buf, n, "%s/AppData/Local", home); } break;
    default: return 0;
  }
  for (p = buf; *p; p++) { if (*p == '\\') { *p = '/'; } }
  return 1;
#elif defined(__APPLE__)
  const char *home = getenv("HOME");
  if (!home) { home = "/"; }
  switch (which) {
    case 0: snprintf(buf, n, "%s", home); break;
    case 1: env = getenv("TMPDIR"); snprintf(buf, n, "%s", env ? env : "/tmp"); { size_t k = strlen(buf); if (k > 1 && buf[k - 1] == '/') { buf[k - 1] = '\0'; } } break;
    case 2: case 3: snprintf(buf, n, "%s/Library/Application Support", home); break;
    case 4: snprintf(buf, n, "%s/Library/Caches", home); break;
    default: return 0;
  }
  return 1;
#else
  const char *home = getenv("HOME");
  if (!home) { home = "/"; }
  switch (which) {
    case 0: snprintf(buf, n, "%s", home); break;
    case 1: env = getenv("TMPDIR"); snprintf(buf, n, "%s", env ? env : "/tmp"); break;
    case 2: env = getenv("XDG_DATA_HOME"); if (env) { snprintf(buf, n, "%s", env); } else { snprintf(buf, n, "%s/.local/share", home); } break;
    case 3: env = getenv("XDG_CONFIG_HOME"); if (env) { snprintf(buf, n, "%s", env); } else { snprintf(buf, n, "%s/.config", home); } break;
    case 4: env = getenv("XDG_CACHE_HOME"); if (env) { snprintf(buf, n, "%s", env); } else { snprintf(buf, n, "%s/.cache", home); } break;
    default: return 0;
  }
  return 1;
#endif
}

/* Milliseconds on a clock that only goes forward. */
static double platform_monotonic_ms(void) {
#if defined(_WIN32)
  static LARGE_INTEGER freq;
  LARGE_INTEGER now;
  if (!freq.QuadPart) { QueryPerformanceFrequency(&freq); }
  QueryPerformanceCounter(&now);
  return (double) now.QuadPart * 1000.0 / (double) freq.QuadPart;
#else
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (double) ts.tv_sec * 1000.0 + (double) ts.tv_nsec / 1000000.0;
#endif
}

/* Milliseconds since 1970 (UTC). */
static double platform_wall_ms(void) {
#if defined(_WIN32)
  FILETIME ft;
  ULARGE_INTEGER t;
  GetSystemTimeAsFileTime(&ft);
  t.LowPart = ft.dwLowDateTime;
  t.HighPart = ft.dwHighDateTime;
  /* 100 ns ticks since 1601 */
  return (double) ((t.QuadPart - 116444736000000000ULL) / 10000ULL);
#else
  struct timespec ts;
  clock_gettime(CLOCK_REALTIME, &ts);
  return (double) ts.tv_sec * 1000.0 + (double) (ts.tv_nsec / 1000000);
#endif
}

/* Sleeps about `ms` milliseconds. */
static void platform_sleep_ms(double ms) {
#if defined(_WIN32)
  static int fine;
  if (!fine) { timeBeginPeriod(1); fine = 1; }
  Sleep((DWORD) ms);
#else
  struct timespec ts;
  ts.tv_sec = (time_t) (ms / 1000.0);
  ts.tv_nsec = (long) ((ms - (double) ts.tv_sec * 1000.0) * 1000000.0);
  nanosleep(&ts, NULL);
#endif
}

/* A lock between the program and the audio thread. */
#if defined(_WIN32)
  typedef SRWLOCK platform_Mutex;
  #define PLATFORM_MUTEX_INIT SRWLOCK_INIT
  static void platform_lock(platform_Mutex *m) { AcquireSRWLockExclusive(m); }
  static void platform_unlock(platform_Mutex *m) { ReleaseSRWLockExclusive(m); }
#else
  #include <pthread.h>
  typedef pthread_mutex_t platform_Mutex;
  #define PLATFORM_MUTEX_INIT PTHREAD_MUTEX_INITIALIZER
  static void platform_lock(platform_Mutex *m) { pthread_mutex_lock(m); }
  static void platform_unlock(platform_Mutex *m) { pthread_mutex_unlock(m); }
#endif

/* An error a person should see: on Windows a game has no console (it is a window program), so it is shown in a dialog too. */
static void platform_alert(const char *msg) {
#if defined(_WIN32)
  if (!GetConsoleWindow()) { MessageBoxA(NULL, msg, "Error", MB_OK | MB_ICONERROR); }
#else
  (void) msg;
#endif
}
