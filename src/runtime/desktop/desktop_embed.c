/* Entry point for standalone builds: runs the wasm embedded by `cherry build`. */

#include "desktop.c"
#include "cherry_embed.h"

int main(void) {
  return desktop_start((uint8_t*) cherry_wasm, (uint32_t) cherry_wasm_size);
}
