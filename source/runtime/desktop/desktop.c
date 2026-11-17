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

/* The entry of the desktop runtime: loads the module, links the natives of every part, runs `main` and, if the program opened a
** window, hands the loop to it. It comes last because it needs all of them. */

static int fail(const char *where, M3Result result) {
  M3ErrorInfo info;
  m3_GetErrorInfo(desktop_runtime.runtime, &info);
  fprintf(stderr, "%s: %s", where, result);
  if (info.message) { fprintf(stderr, " (%s)", info.message); }
  fputc('\n', stderr);
  {
    char msg[1024];
    snprintf(msg, sizeof msg, "%s: %s%s%s%s", where, result, info.message ? " (" : "", info.message ? info.message : "", info.message ? ")" : "");
    platform_alert(msg);
  }
#if d_m3RecordBacktraces
  {
    IM3BacktraceInfo bt = m3_GetBacktrace(desktop_runtime.runtime);
    IM3BacktraceFrame fr = bt ? bt->frames : NULL;
    for (; fr; fr = fr->next) {
      fprintf(stderr, "  at %s +%u\n", fr->function && m3_GetFunctionName(fr->function) ? m3_GetFunctionName(fr->function) : "?", fr->moduleOffset);
    }
  }
#endif
  return EXIT_FAILURE;
}

static int desktop_start(uint8_t *wasm, uint32_t size) {
  IM3Function fn;
  M3Result result;

  desktop_runtime.env = m3_NewEnvironment();
  desktop_runtime.runtime = m3_NewRuntime(desktop_runtime.env, 16 * 1024 * 1024, NULL);
  result = m3_ParseModule(desktop_runtime.env, &desktop_runtime.module, wasm, size);
  if (result) { return fail("parse", result); }
  result = m3_LoadModule(desktop_runtime.runtime, desktop_runtime.module);
  if (result) { return fail("load", result); }
  desktop_core_link(desktop_runtime.module);
  desktop_fs_link(desktop_runtime.module);
  desktop_opengl_link(desktop_runtime.module);
  desktop_window_link(desktop_runtime.module);
  desktop_audio_link(desktop_runtime.module);
  desktop_runtime.mem = m3_GetMemory(desktop_runtime.runtime,
    &desktop_runtime.mem_size, 0);

  result = m3_FindFunction(&fn, desktop_runtime.runtime, "main");
  if (result) { return fail("main", result); }
  result = m3_CallV(fn);
  if (result) { return fail("run", result); }
  desktop_window_run();
  if (W.failed) { return EXIT_FAILURE; }

  m3_FreeRuntime(desktop_runtime.runtime);
  m3_FreeEnvironment(desktop_runtime.env);
  return EXIT_SUCCESS;
}
