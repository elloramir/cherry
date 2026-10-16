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

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct ArgCommand {
  const char *name;
  const char *help;
} ArgCommand;

typedef struct ArgOption {
  const char *name;
  char short_name;
  int takes_value;
  int present;
  const char *value;
  const char *values[16];
  int nvalues;
  const char *help;
} ArgOption;

typedef struct ArgParse ArgParse;
struct ArgParse {
  const char *prog;
  const char *usage;
  const char *description;
  const char *positional_label;
  const char *command;
  const char *command_help;
  ArgCommand commands[12];
  int ncommands;
  ArgOption options[24];
  int noptions;
  const char *positionals[32];
  int npositionals;
  /* when set, replaces the built-in help text; `out` is stdout for --help and stderr for errors */
  void (*help)(struct ArgParse *p, FILE *out);
};

static void arg_init(ArgParse *p, const char *prog) {
  memset(p, 0, sizeof *p);
  p->prog = prog;
  p->positional_label = " <file>";
}

static void arg_command(ArgParse *p, const char *name, const char *help) {
  ArgCommand *c = &p->commands[p->ncommands++];
  c->name = name;
  c->help = help;
}

static void arg_option(ArgParse *p, const char *name, char short_name,
    int takes_value, const char *help) {
  ArgOption *o = &p->options[p->noptions++];
  o->name = name;
  o->short_name = short_name;
  o->takes_value = takes_value;
  o->help = help;
}

static const char* arg_value(ArgParse *p, const char *name) {
  int i;
  for (i = 0; i < p->noptions; i++) {
    if (strcmp(p->options[i].name, name) == 0) { return p->options[i].value; }
  }
  return NULL;
}

/* Every value of an option given more than once, in order. */
static const char* const* arg_values(ArgParse *p, const char *name, int *count) {
  int i;
  for (i = 0; i < p->noptions; i++) {
    if (strcmp(p->options[i].name, name) == 0) { *count = p->options[i].nvalues; return p->options[i].values; }
  }
  *count = 0;
  return NULL;
}

static int arg_flag(ArgParse *p, const char *name) {
  int i;
  for (i = 0; i < p->noptions; i++) {
    if (strcmp(p->options[i].name, name) == 0) { return p->options[i].present; }
  }
  return 0;
}

static void arg_usage_to(ArgParse *p, FILE *out);

static void arg_usage(ArgParse *p) {
  arg_usage_to(p, stderr);
}

static void arg_usage_to(ArgParse *p, FILE *out) {
  int i;
  if (p->help) { p->help(p, out); return; }
  if (p->usage) {
    fprintf(out, "usage: %s\n", p->usage);
  } else {
    fprintf(out, "usage: %s", p->prog);
    if (p->ncommands) { fprintf(out, " <command>"); }
    fprintf(out, " [options]%s\n", p->positional_label);
  }
  if (p->description) { fprintf(out, "\n%s\n", p->description); }
  if (p->ncommands) {
    fprintf(out, "\ncommands:\n");
    for (i = 0; i < p->ncommands; i++) {
      fprintf(out, "  %-10s %s\n", p->commands[i].name, p->commands[i].help);
    }
  }
  fprintf(out, "\noptions:\n");
  for (i = 0; i < p->noptions; i++) {
    char label[48];
    ArgOption *o = &p->options[i];
    if (o->short_name) { snprintf(label, sizeof label, "-%c, %s", o->short_name, o->name); }
    else { snprintf(label, sizeof label, "%s", o->name); }
    fprintf(out, "  %-14s %s\n", label, o->help);
  }
  fprintf(out, "  %-14s %s\n", "-h, --help", "show this help");
}

static int arg_parse(ArgParse *p, int argc, char **argv) {
  int i = 1;
  if (i < argc && argv[i][0] != '-' && p->ncommands) {
    int c;
    for (c = 0; c < p->ncommands; c++) {
      if (strcmp(argv[i], p->commands[c].name) == 0) {
        p->command = p->commands[c].name;
        p->command_help = p->commands[c].help;
        i++;
        break;
      }
    }
  }
  for (; i < argc; i++) {
    const char *a = argv[i];
    char name[64];
    const char *value = NULL;
    const char *eq;
    int o, matched = 0;
    if (strcmp(a, "-h") == 0 || strcmp(a, "--help") == 0) {
      arg_usage_to(p, stdout);
      exit(EXIT_SUCCESS);
    }
    if (a[0] != '-' || !a[1]) {
      if (p->npositionals < 32) { p->positionals[p->npositionals++] = a; }
      continue;
    }
    eq = strchr(a, '=');
    if (eq) {
      size_t len = (size_t)(eq - a);
      if (len >= sizeof name) { len = sizeof name - 1; }
      memcpy(name, a, len);
      name[len] = '\0';
      value = eq + 1;
    } else {
      snprintf(name, sizeof name, "%s", a);
    }
    for (o = 0; o < p->noptions; o++) {
      ArgOption *op = &p->options[o];
      int match = strcmp(name, op->name) == 0;
      if (!match && op->short_name && name[0] == '-' && name[2] == '\0'
          && name[1] == op->short_name) {
        match = 1;
      }
      if (!match) { continue; }
      matched = 1;
      if (op->takes_value && !value) {
        if (i + 1 < argc) { value = argv[++i]; }
        else {
          fprintf(stderr, "%s: option '%s' requires a value\n", p->prog, name);
          arg_usage(p);
          return 0;
        }
      }
      op->present = 1;
      if (op->takes_value) {
        op->value = value;
        if (op->nvalues < 16) { op->values[op->nvalues++] = value; }
      }
      break;
    }
    if (!matched) {
      fprintf(stderr, "%s: unknown option '%s'\n", p->prog, a);
      arg_usage(p);
      return 0;
    }
  }
  return 1;
}
