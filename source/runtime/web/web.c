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

/* The web runtime: a stub. The target is selected with `cherry build --target=web`; producing the
** page and the JavaScript glue is not implemented yet. */

static const char *const web_note =
  "the web target is not implemented yet (see docs/runtime.md); "
  "use --target=wasm to get a module for your own loader";

static int web_build(const char *input, const unsigned char *wasm, size_t size, const char *output) {
  (void) wasm;
  (void) output;
  fprintf(stderr, "%s: compiled %zu bytes of wasm, but %s\n", input, size, web_note);
  return 0;
}

static int web_start(const unsigned char *wasm, size_t size) {
  (void) wasm;
  (void) size;
  fprintf(stderr, "%s\n", web_note);
  return 0;
}
