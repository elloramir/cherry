/*
** wasm3 unity build. The upstream sources live in ./wasm3/.
** Single translation unit so the host only compiles one file.
*/

#include "wasm3/m3_core.c"
#include "wasm3/m3_parse.c"
#include "wasm3/m3_env.c"
#include "wasm3/m3_module.c"
#include "wasm3/m3_function.c"
#include "wasm3/m3_code.c"
#include "wasm3/m3_compile.c"
#include "wasm3/m3_exec.c"
#include "wasm3/m3_emit.c"
#include "wasm3/m3_optimize.c"
#include "wasm3/m3_bind.c"
#include "wasm3/m3_info.c"
#include "wasm3/m3_api_libc.c"
