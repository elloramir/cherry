/*
** wasm3 unity build. The upstream sources live next to this file.
** Single translation unit so the host only compiles one file.
*/

#include "m3_core.c"
#include "m3_parse.c"
#include "m3_env.c"
#include "m3_module.c"
#include "m3_function.c"
#include "m3_code.c"
#include "m3_compile.c"
#include "m3_exec.c"
#include "m3_emit.c"
#include "m3_optimize.c"
#include "m3_bind.c"
#include "m3_info.c"
#include "m3_api_libc.c"
