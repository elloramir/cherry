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
#include <stdlib.h>

typedef struct ArrayHeader ArrayHeader;
struct ArrayHeader {
  size_t capacity;
  size_t size;
};

#define ArrayHeader_(a) ((ArrayHeader*) (a) - 1)
#define ArraySize(a)    ((a) ? ArrayHeader_(a)->size : 0)
#define ArrayPush(a, v) (array_grow((void**) &(a), sizeof(*(a))), \
                         (a)[ArrayHeader_(a)->size++] = (v))
#define ArrayClear(a)   ((a) ? (void) (ArrayHeader_(a)->size = 0) : (void) 0)
#define ArrayFree(a)    do { if (a) { free(ArrayHeader_(a)); (a) = NULL; } } while (0)
#define Grow(items, count, cap, init) do { \
    if ((count) == (cap)) { (cap) = (cap) ? (cap) * 2 : (init); (items) = realloc((items), sizeof(*(items)) * (size_t) (cap)); } \
  } while (0)

void array_grow(void **a, size_t vsize);

void array_grow(void **a, size_t vsize) {
  ArrayHeader *hdr;
  if (!*a) {
    hdr = malloc(sizeof(ArrayHeader) + 8 * vsize);
    hdr->capacity = 8;
    hdr->size = 0;
    *a = hdr + 1;
    return;
  }
  hdr = ArrayHeader_(*a);
  if (hdr->size < hdr->capacity) { return; }
  hdr->capacity *= 2;
  hdr = realloc(hdr, sizeof(ArrayHeader) + hdr->capacity * vsize);
  *a = hdr + 1;
}
