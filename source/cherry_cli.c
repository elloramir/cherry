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

/* The cherry command line: the only entry point of the project.
**
**   cherry build  game.as [--target=wasm|desktop|web] [-o out]
**   cherry run    game.as | game.wasm | folder [-I dirs]
**   cherry check  game.as
**   cherry ast    game.as
**   cherry tokens game.as
**   cherry doc    source/library -o docs/api
**
** A standalone executable (build --target=desktop) is a copy of this binary with the
** compiled module glued to its tail; such a binary just runs its module.
*/

#define _POSIX_C_SOURCE 200809L
#define _XOPEN_SOURCE 700
#if defined(__APPLE__)
  #define _DARWIN_C_SOURCE
#endif

#include "common/cherry_platform.c"
#include "common/cherry_array.c"
#include "common/cherry_arena.c"
#include "common/cherry_string.c"
#include "common/cherry_file.c"
#include "cherry_lexer.c"
#include "cherry_ast.c"
#include "cherry_walk.c"
#include "cherry_parser.c"
#include "sema/cherry_sema.c"
#include "sema/cherry_sema_types.c"
#include "sema/cherry_sema_scope.c"
#include "sema/cherry_sema_member.c"
#include "sema/cherry_sema_decl.c"
#include "sema/cherry_sema_expr.c"
#include "sema/cherry_sema_layout.c"
#include "cherry_wasm.c"
#include "codegen/cherry_cg.c"
#include "codegen/cherry_cg_emit.c"
#include "codegen/cherry_cg_runtime.c"
#include "codegen/cherry_cg_closure.c"
#include "codegen/cherry_cg_expr.c"
#include "codegen/cherry_cg_stmt.c"
#include "codegen/cherry_cg_inline.c"
#include "codegen/cherry_cg_entry.c"
#include "cherry_compiler.c"

#define SOKOL_NO_ENTRY
#include "runtime/desktop/sokol/sokol.c"
#include "runtime/desktop/wasm3/wasm3.c"
#include "runtime/desktop/desktop_base.c"
#include "runtime/desktop/desktop_fs.c"
#include "runtime/desktop/desktop_window.c"
#include "runtime/desktop/desktop_opengl.c"
#include "runtime/desktop/desktop_audio.c"
#include "runtime/desktop/desktop.c"

#include "common/cherry_argparse.c"
#include "common/cherry_embed.c"

#define CHERRY_PATHMAX 4096
#define CHERRY_VERSION "0.1.0"

#include "cherry_doc.c"

#include <unistd.h>

typedef enum { TARGET_WASM, TARGET_DESKTOP, TARGET_WEB } TargetKind;

static const struct { const char *name; TargetKind kind; const char *help; } target_table[] = {
  { "wasm",    TARGET_WASM,    "a .wasm module, for any host that provides the cherry imports" },
  { "desktop", TARGET_DESKTOP, "a standalone executable with the desktop runtime" },
  { "web",     TARGET_WEB,     "a folder with a web page, the runtime for the browser (WebGL 2) and the module" },
};

static const Cherry_TargetCallback window_callbacks[] = {
  { "dispatchInit" }, { "dispatchFrame" }, { "dispatchEvent" }, { "dispatchClose" },
  { "dispatchResize" }, { "dispatchFocus" }, { "dispatchCloseRequest" }, { "dispatchDrop" }
};

static const Cherry_Target window_target = {
  .base_class = "Window",
  .dispatcher_export = "__cherry_dispatch_callback",
  .callbacks = window_callbacks,
  .callback_count = sizeof(window_callbacks) / sizeof(*window_callbacks)
};

static int use_color;

static const char* paint(const char *code) { return use_color ? code : ""; }
#define C_RESET paint("\033[0m")
#define C_BOLD  paint("\033[1m")
#define C_DIM   paint("\033[2m")
#define C_RED   paint("\033[31m")
#define C_GREEN paint("\033[32m")
#define C_CYAN  paint("\033[36m")
#define C_PINK  paint("\033[35m")

static void fail_msg(const char *fmt, const char *arg) {
  fprintf(stderr, "%s%serror:%s ", C_BOLD, C_RED, C_RESET);
  fprintf(stderr, fmt, arg);
  fputc('\n', stderr);
}

static const struct { const char *name; const char *args; const char *help; } command_table[] = {
  { "build",  "<file.as|folder>",  "compile a program to wasm, or to an executable with --target" },
  { "run",    "<file.as|.wasm|folder>", "compile if needed and run in the desktop runtime" },
  { "check",  "<file.as|folder>",  "compile without writing anything" },
  { "ast",    "<file.as>",         "print the syntax tree of the program" },
  { "tokens", "<file.as>",         "print the tokens of the program" },
  { "doc",    "<dir|file.as>...",  "generate the API reference (Markdown) from doc comments" },
  { "version", "",                 "print the version" },
};

static const struct { const char *flags; const char *help; } option_table[] = {
  { "-o, --output <file>",   "output file (build: the module or executable, the folder for web; doc: the directory)" },
  { "-t, --target <name>",   "build target: wasm (default), desktop or web" },
  { "-I, --include <dirs>",  "folder programs: more folders to search for imports (a:b:c); a folder program is <folder>/Main.as plus the files it imports" },
  { "    --platform <name>",  "desktop target: the system of the executable, linux, windows or macos (default: this one)" },
  { "    --runtime <file>",   "desktop target: the cherry binary of that system to build from (default: runtime/ next to this one)" },
  { "    --embed-data <path>", "web target: a file or folder for the program to read at run time, under the same path (repeat for more)" },
  { "    --with-lib",        "ast, tokens: include the builtin library" },
  { "    --time",            "print how long each phase takes" },
  { "    --stats",           "print the size of the produced module" },
  { "-q, --quiet",           "do not print progress messages" },
  { "    --no-color",        "disable colored output" },
  { "-V, --version",         "print the version" },
  { "-h, --help",            "show this help" },
};

static void cli_help(ArgParse *p, FILE *out) {
  size_t i;
  int colored = use_color && out == stderr ? 1 : (use_color && out == stdout);
  int saved = use_color;
  use_color = colored;
  fprintf(out, "%s%scherry%s %s - an ActionScript 3 to WebAssembly compiler\n\n", C_BOLD, C_PINK, C_RESET, CHERRY_VERSION);
  fprintf(out, "%susage%s\n  cherry <command> [options] <input>\n  cherry <file.as> [-o out.wasm]   %s(same as build)%s\n  cherry <file.wasm>               %s(same as run)%s\n\n",
    C_BOLD, C_RESET, C_DIM, C_RESET, C_DIM, C_RESET);
  fprintf(out, "%scommands%s\n", C_BOLD, C_RESET);
  for (i = 0; i < sizeof(command_table) / sizeof(*command_table); i++) {
    fprintf(out, "  %s%-8s%s %-18s %s\n", C_CYAN, command_table[i].name, C_RESET, command_table[i].args, command_table[i].help);
  }
  fprintf(out, "\n%soptions%s\n", C_BOLD, C_RESET);
  for (i = 0; i < sizeof(option_table) / sizeof(*option_table); i++) {
    fprintf(out, "  %s%-22s%s %s\n", C_GREEN, option_table[i].flags, C_RESET, option_table[i].help);
  }
  fprintf(out, "\n%stargets%s\n", C_BOLD, C_RESET);
  for (i = 0; i < sizeof(target_table) / sizeof(*target_table); i++) {
    fprintf(out, "  %s%-8s%s %s\n", C_GREEN, target_table[i].name, C_RESET, target_table[i].help);
  }
  fprintf(out, "\n%sexamples%s\n", C_BOLD, C_RESET);
  fprintf(out, "  cherry run examples/cube.as\n");
  fprintf(out, "  cherry build game.as --target=desktop -o game\n");
  fprintf(out, "  cherry build game.as --target=desktop --platform=windows -o game.exe\n");
  fprintf(out, "  cherry ast game.as\n");
  (void) p;
  use_color = saved;
}

static uint8_t* readfile(const char *path, uint32_t *out_size) {
  size_t size;
  uint8_t *buf = (uint8_t*) file_read(path, &size);
  *out_size = (uint32_t) size;
  return buf;
}

static int writefile(const char *path, const unsigned char *data, size_t size) {
  return file_write(path, data, size);
}

static int has_extension(const char *path, const char *ext) {
  const char *dot = strrchr(path, '.');
  return dot && strcmp(dot, ext) == 0;
}

static void default_output(char *out, size_t n, const char *input, const char *ext) {
  const char *base = strrchr(input, '/');
  char *dot;
  base = base ? base + 1 : input;
  snprintf(out, n, "%s", base);
  dot = strrchr(out, '.');
  if (dot && strcmp(dot, ".as") == 0) { *dot = '\0'; }
  if (ext[0]) { strncat(out, ext, n - strlen(out) - 1); }
}

static int is_folder(const char *path) {
  struct stat st;
  return stat(path, &st) == 0 && S_ISDIR(st.st_mode);
}

#include "runtime/web/web.c"

static double now_ms(void) {
  return platform_monotonic_ms();
}

typedef struct Options {
  TargetKind target;
  const char *output;
  const char *incs;
  int folder;
  const char *dir;
  int with_lib;
  int time;
  int stats;
  int quiet;
  const char *const *embeds;
  int nembeds;
  const char *platform;
  const char *runtime;
} Options;

static int frontend(Arena *arena, Node **root, const char *input, const Options *opt) {
  int errors = 0;
  double t0 = now_ms();
  cherry_frontend(arena, root, input, opt->folder, opt->incs, &errors);
  if (errors) {
    fprintf(stderr, "%s%s%d error(s)%s\n", C_BOLD, C_RED, errors, C_RESET);
    return 0;
  }
  if (opt->time) { fprintf(stderr, "%sfrontend%s %8.2f ms\n", C_DIM, C_RESET, now_ms() - t0); }
  return 1;
}

static unsigned char* compile(const char *input, size_t *size, const Options *opt) {
  Arena arena;
  Node *root;
  int errors = 0;
  unsigned char *wasm;
  double t0;
  if (!frontend(&arena, &root, input, opt)) { return NULL; }
  t0 = now_ms();
  wasm = codegen_build(&arena, root, input, size, &errors, &window_target);
  if (!wasm || errors) {
    fprintf(stderr, "%s%s%d error(s)%s\n", C_BOLD, C_RED, errors ? errors : 1, C_RESET);
    free(wasm);
    return NULL;
  }
  if (opt->time) { fprintf(stderr, "%scodegen%s  %8.2f ms\n", C_DIM, C_RESET, now_ms() - t0); }
  if (opt->stats) { fprintf(stderr, "%smodule%s   %8zu bytes\n", C_DIM, C_RESET, *size); }
  return wasm;
}

static int cmd_check(const char *input, const Options *opt) {
  size_t size = 0;
  unsigned char *wasm = compile(input, &size, opt);
  if (!wasm) { return EXIT_FAILURE; }
  free(wasm);
  if (!opt->quiet) { printf("%s%sok%s %s\n", C_BOLD, C_GREEN, C_RESET, input); }
  return EXIT_SUCCESS;
}

static int cmd_ast(const char *input, const Options *opt) {
  Arena arena;
  Node *root;
  int i;
  if (!frontend(&arena, &root, input, opt)) { return EXIT_FAILURE; }
  for (i = 0; i < root->as.program.body.count; i++) {
    Node *n = root->as.program.body.items[i];
    if (n->is_lib && !opt->with_lib) { continue; }
    node_dump(n);
  }
  return EXIT_SUCCESS;
}

static int cmd_tokens(const char *input, const Options *opt) {
  char *src = cherry_readfile(input);
  Lexer lx;
  Token t;
  if (!src) { fail_msg("could not open '%s'", input); return EXIT_FAILURE; }
  if (opt->with_lib) {
    Lexer lib;
    lexer_init(&lib, (const char*) cherry_lib_src);
    while ((t = lexer_next(&lib)).type != TOK_EOF) {
      printf("%s%4d%s  %-12s %.*s\n", C_DIM, t.line, C_RESET, token_type_name(t.type), t.length, t.start);
    }
  }
  lexer_init(&lx, src);
  while ((t = lexer_next(&lx)).type != TOK_EOF) {
    printf("%s%4d%s  %s%-12s%s %.*s\n", C_DIM, t.line, C_RESET, C_CYAN, token_type_name(t.type), C_RESET, t.length, t.start);
  }
  free(src);
  return EXIT_SUCCESS;
}

static int run_module(const unsigned char *wasm, uint32_t size) {
  return desktop_start((uint8_t*) wasm, size);
}

static int cmd_run(const char *input, const Options *opt) {
  unsigned char *wasm;
  uint32_t size = 0;
  size_t csize = 0;
  int rc;
  if (opt->target == TARGET_WEB) { return web_start(NULL, 0) ? EXIT_SUCCESS : EXIT_FAILURE; }
  if (has_extension(input, ".wasm")) {
    wasm = readfile(input, &size);
    if (!wasm) { fail_msg("could not open '%s'", input); return EXIT_FAILURE; }
  } else {
    wasm = compile(input, &csize, opt);
    if (!wasm) { return EXIT_FAILURE; }
    size = (uint32_t) csize;
  }
  rc = run_module(wasm, size);
  free(wasm);
  return rc;
}

static int cmd_build(const char *input, const Options *opt) {
  unsigned char *wasm;
  size_t size = 0;
  char out[CHERRY_PATHMAX];
  int ok = 0;
  wasm = compile(input, &size, opt);
  if (!wasm) { return EXIT_FAILURE; }
  switch (opt->target) {
    case TARGET_WASM:
      if (opt->output) { snprintf(out, sizeof out, "%s", opt->output); }
      else { default_output(out, sizeof out, opt->folder ? opt->dir : input, ".wasm"); }
      ok = writefile(out, wasm, size);
      if (!ok) { fail_msg("could not write '%s'", out); }
      break;
    case TARGET_DESKTOP: {
      char runtime[CHERRY_PATHMAX];
      const char *use = opt->runtime;
      if (opt->output) { snprintf(out, sizeof out, "%s", opt->output); }
      else { default_output(out, sizeof out, opt->folder ? opt->dir : input, ""); }
      if (strcmp(opt->platform, "windows") == 0 && !has_extension(out, ".exe")) { strncat(out, ".exe", sizeof out - strlen(out) - 1); }
      if (strcmp(opt->platform, "macos") == 0 && !has_extension(out, ".app")) { strncat(out, ".app", sizeof out - strlen(out) - 1); }
      if (!use && strcmp(opt->platform, CHERRY_PLATFORM) != 0) {
        /* another system: its runtime is a build of cherry for it, kept in runtime/ next to this binary */
        if (!platform_exe_dir(runtime, sizeof runtime)) { fail_msg("%s", "could not locate the running binary"); break; }
        strncat(runtime, strcmp(opt->platform, "windows") == 0 ? "/runtime/cherry-windows.exe" : (strcmp(opt->platform, "macos") == 0 ? "/runtime/cherry-macos" : "/runtime/cherry-linux"), sizeof runtime - strlen(runtime) - 1);
        if (access(runtime, R_OK) != 0) {
          fail_msg("no runtime for this platform at '%s' (build it with ./build.sh, or give one with --runtime)", runtime);
          break;
        }
        use = runtime;
      }
      ok = embed_write(out, wasm, size, use, opt->platform);
      break;
    }
    case TARGET_WEB: {
      char name[CHERRY_PATHMAX];
      default_output(name, sizeof name, opt->folder ? opt->dir : input, "");
      if (opt->output) { snprintf(out, sizeof out, "%s", opt->output); }
      else { snprintf(out, sizeof out, "%s-web", name); }
      ok = web_build(name, wasm, size, out, opt->embeds, opt->nembeds);
      break;
    }
  }
  free(wasm);
  if (ok && !opt->quiet) { printf("%s%sbuilt%s %s\n", C_BOLD, C_GREEN, C_RESET, out); }
  return ok ? EXIT_SUCCESS : EXIT_FAILURE;
}

static int parse_target(const char *name, TargetKind *kind) {
  size_t i;
  for (i = 0; i < sizeof(target_table) / sizeof(*target_table); i++) {
    if (strcmp(name, target_table[i].name) == 0) { *kind = target_table[i].kind; return 1; }
  }
  return 0;
}

int main(int argc, char **argv) {
  ArgParse ap;
  Options opt;
  const char *cmd;
  const char *input;
  const char *target;
  size_t i;

  {
    uint32_t size;
    unsigned char *wasm = embed_read_self(&size);
    if (wasm) {
      int rc = run_module(wasm, size);
      free(wasm);
      return rc;
    }
  }
  {
    /* a macOS application bundle: the module is a file of it and the program runs in its Resources */
    char resources[CHERRY_PATHMAX];
    uint32_t size;
    unsigned char *wasm = embed_read_bundle(&size, resources, sizeof resources);
    if (wasm) {
      int rc;
      if (chdir(resources) != 0) { fprintf(stderr, "could not enter '%s'\n", resources); }
      rc = run_module(wasm, size);
      free(wasm);
      return rc;
    }
  }

#if defined(_WIN32)
  /* the output is the same bytes as elsewhere: UTF-8, and \n without \r */
  SetConsoleOutputCP(CP_UTF8);
  _setmode(_fileno(stdout), _O_BINARY);
  _setmode(_fileno(stderr), _O_BINARY);
#endif
  arg_init(&ap, argv[0]);
  ap.help = cli_help;
  for (i = 0; i < sizeof(command_table) / sizeof(*command_table); i++) {
    arg_command(&ap, command_table[i].name, command_table[i].help);
  }
  arg_option(&ap, "--output", 'o', 1, "");
  arg_option(&ap, "--target", 't', 1, "");
  arg_option(&ap, "--include", 'I', 1, "");
  arg_option(&ap, "--embed-data", 0, 1, "");
  arg_option(&ap, "--platform", 0, 1, "");
  arg_option(&ap, "--runtime", 0, 1, "");
  arg_option(&ap, "--with-lib", 0, 0, "");
  arg_option(&ap, "--time", 0, 0, "");
  arg_option(&ap, "--stats", 0, 0, "");
  arg_option(&ap, "--quiet", 'q', 0, "");
  arg_option(&ap, "--no-color", 0, 0, "");
  arg_option(&ap, "--version", 'V', 0, "");

  use_color = isatty(STDERR_FILENO) && isatty(STDOUT_FILENO) && !getenv("NO_COLOR");
  for (i = 1; i < (size_t) argc; i++) {
    if (strcmp(argv[i], "--no-color") == 0) { use_color = 0; }
  }

  if (!arg_parse(&ap, argc, argv)) { return EXIT_FAILURE; }

  cmd = ap.command;
  input = ap.npositionals ? ap.positionals[0] : NULL;

  if (arg_flag(&ap, "--version") || (cmd && strcmp(cmd, "version") == 0)) {
    printf("cherry %s\n", CHERRY_VERSION);
    return EXIT_SUCCESS;
  }

  memset(&opt, 0, sizeof opt);
  opt.target = TARGET_WASM;
  opt.output = arg_value(&ap, "--output");
  opt.incs = arg_value(&ap, "--include");
  opt.embeds = arg_values(&ap, "--embed-data", &opt.nembeds);
  opt.with_lib = arg_flag(&ap, "--with-lib");
  opt.time = arg_flag(&ap, "--time");
  opt.stats = arg_flag(&ap, "--stats");
  opt.quiet = arg_flag(&ap, "--quiet");
  opt.platform = arg_value(&ap, "--platform");
  opt.runtime = arg_value(&ap, "--runtime");
  if (!opt.platform) { opt.platform = CHERRY_PLATFORM; }
  if (strcmp(opt.platform, "linux") != 0 && strcmp(opt.platform, "windows") != 0 && strcmp(opt.platform, "macos") != 0) {
    fail_msg("unknown platform '%s' (linux, windows or macos)", opt.platform);
    return EXIT_FAILURE;
  }
  target = arg_value(&ap, "--target");
  if (target && !parse_target(target, &opt.target)) {
    fail_msg("unknown target '%s' (wasm, desktop or web)", target);
    return EXIT_FAILURE;
  }

  if (cmd && strcmp(cmd, "doc") == 0) {
    if (!ap.npositionals) { arg_usage(&ap); return EXIT_FAILURE; }
    return cherry_doc(ap.positionals, ap.npositionals, opt.output ? opt.output : "docs/api") ? EXIT_SUCCESS : EXIT_FAILURE;
  }

  if (!input) {
    arg_usage(&ap);
    return EXIT_FAILURE;
  }

  if (is_folder(input)) {
    static char entry[CHERRY_PATHMAX], dir[CHERRY_PATHMAX];
    size_t n = strlen(input);
    snprintf(dir, sizeof dir, "%s", input);
    while (n > 1 && dir[n - 1] == '/') { dir[--n] = '\0'; }
    if (strcmp(dir, ".") == 0 || strcmp(dir, "..") == 0) {
      char *real = realpath(dir, NULL);
      if (real) { snprintf(dir, sizeof dir, "%s", real); free(real); }
    }
    snprintf(entry, sizeof entry, "%s/Main.as", dir);
    if (access(entry, R_OK) != 0) {
      fprintf(stderr, "%s: error: no Main.as in this folder\n", input);
      return EXIT_FAILURE;
    }
    opt.folder = 1;
    opt.dir = dir;
    input = entry;
  } else if (opt.incs) {
    fail_msg("%s", "-I needs a folder program: cherry run <folder> -I <dirs>");
    return EXIT_FAILURE;
  }

  if (!cmd) { cmd = has_extension(input, ".wasm") ? "run" : "build"; }

  if (strcmp(cmd, "run") == 0) { return cmd_run(input, &opt); }
  if (strcmp(cmd, "build") == 0) { return cmd_build(input, &opt); }
  if (strcmp(cmd, "check") == 0) { return cmd_check(input, &opt); }
  if (strcmp(cmd, "ast") == 0) { return cmd_ast(input, &opt); }
  if (strcmp(cmd, "tokens") == 0) { return cmd_tokens(input, &opt); }
  arg_usage(&ap);
  return EXIT_FAILURE;
}
