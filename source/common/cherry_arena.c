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

#include <stddef.h>
#include <string.h>

typedef struct Arena Arena;
struct Arena {
  unsigned char *buf;
  size_t size;
  size_t offset;
};

void arena_init(Arena *a, void *mem, size_t size);
void* arena_alloc(Arena *a, size_t size, size_t align);

typedef union { void *p; double d; long l; } ArenaAlign;
#define ARENA_ALIGN sizeof(ArenaAlign)

#define arena_alloc_t(a, T)    (T*) arena_alloc((a), sizeof(T), ARENA_ALIGN)
#define arena_alloc_n(a, T, n) (T*) arena_alloc((a), sizeof(T) * (n), ARENA_ALIGN)

void arena_init(Arena *a, void *mem, size_t size) {
  a->buf = mem;
  a->size = size;
  a->offset = 0;
}

void* arena_alloc(Arena *a, size_t size, size_t align) {
  size_t off = (a->offset + align - 1) & ~(align - 1);
  if (off + size > a->size) { return NULL; }
  a->offset = off + size;
  memset(a->buf + off, 0, size);
  return a->buf + off;
}
