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


/* Calls into the memory manager and value helpers, which are written in the lib (Heap.as). Their
   parameters are ints and Numbers (f64) while the generated code passes i32 references: the call
   site converts. */
#define CG_HOOK_BASE 0x20000000
typedef struct { const char *native; const char *fn; const char *args; char ret; int guard; } HookDef;
enum {
  HOOK_ALLOC, HOOK_RETAIN, HOOK_RELEASE, HOOK_FREE, HOOK_BOX_F64, HOOK_BOX_REF, HOOK_UNBOX_F64,
  HOOK_UNBOX_REF, HOOK_BOX_TAG, HOOK_TRUTHY, HOOK_VALUE_EQUAL, HOOK_VALUE_HASH, HOOK_STR_OF_BOX,
  HOOK_NUMSTR, HOOK_HEAP_FREE, HOOK_ANY_TO_NUMBER, HOOK_LOOSE_EQ, HOOK_STRICT_EQ, HOOK_FMOD, HOOK_COUNT
};
static const HookDef hook_defs[HOOK_COUNT] = {
  { NULL, "__gcAlloc", "i", 'i', 0 },
  { "__retain", "__gcRetain", "i", 'i' },
  { "__release", "__gcRelease", "i", 'b' },
  { "__free", "__gcFree", "i", 'v' },
  { NULL, "__boxF64", "F", 'i' },
  { NULL, "__boxRef", "ii", 'i' },
  { NULL, "__unboxF64", "i", 'F', 1 },
  { NULL, "__unboxRef", "i", 'i', 1 },
  { "__tag", "__boxTag", "i", 'F', 1 },
  { NULL, "__valueTruthy", "i", 'b' },
  { "__equal", "__valueEqual", "ii", 'b' },
  { "__hash", "__valueHash", "i", 'F' },
  { NULL, "__strOfBox", "i", 'b', 1 },
  { NULL, "__numStr", "F", 'b' },
  { NULL, "__heapFree", "i", 'v' },
  { NULL, "__anyToNumber", "i", 'F' },
  { NULL, "__looseEquals", "ii", 'b' },
  { NULL, "__strictEquals", "ii", 'b' },
  { NULL, "__numMod", "FF", 'F' }
};

static int cg_hook_id(String name) {
  int i;
  for (i = 0; i < HOOK_COUNT; i++) {
    if (hook_defs[i].native && string_equal_cstr(name, hook_defs[i].native)) { return i; }
  }
  return -1;
}

/* __gcRetain / __gcRelease (Heap.as) written out in place: they run on every reference assignment. A managed
   block has bit 31 of the word before its payload set; the rest is the count. Anything below the heap
   base (word at address 4) is a literal and is never counted. */
/* i32.const of the address where the managed heap starts: known when the program is laid out, written in then. */
static void cg_heap_base(Codegen *cg) {
  static const unsigned char pad[5] = { 0x80, 0x80, 0x80, 0x80, 0x00 };
  if (cg->nhb == cg->chb) {
    cg->chb = cg->chb ? cg->chb * 2 : 256;
    cg->hb = realloc(cg->hb, sizeof(*cg->hb) * (size_t) cg->chb);
  }
  cg_op(cg, 0x41);
  cg->hb[cg->nhb].func = cg->cur_fidx;
  cg->hb[cg->nhb].offset = (int) cg->cur->code.len;
  cg->nhb++;
  wasm_buf_bytes(&cg->cur->code, pad, 5);
}

static void cg_inline_retain(Codegen *cg) {
  cg_tee(cg, SCR(cg, hk_t, WASM_I32));
  cg_heap_base(cg);
  cg_op(cg, 0x4F);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_a, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_r, WASM_I32));
  cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0); cg_op(cg, 0x48);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 1); cg_op(cg, 0x6A); cg_store(cg, 0x36, 0, 2);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
}

static void cg_inline_release(Codegen *cg) {
  cg_set(cg, SCR(cg, hk_t, WASM_I32));
  cg_i32(cg, 0); cg_set(cg, SCR(cg, hk_res, WASM_I32));
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_heap_base(cg);
  cg_op(cg, 0x4F);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_a, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_r, WASM_I32));
  cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0); cg_op(cg, 0x48);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0x1FFFFFFF); cg_op(cg, 0x71); cg_i32(cg, 1); cg_op(cg, 0x4D);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0x60000000); cg_op(cg, 0x71); cg_store(cg, 0x36, 0, 2);
  cg_i32(cg, 1); cg_set(cg, SCR(cg, hk_res, WASM_I32));
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 1); cg_op(cg, 0x6B); cg_store(cg, 0x36, 0, 2);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_res, WASM_I32));
}

/* Drops the construction reference of a new object without freeing it: the count goes back to zero. */
static void cg_inline_unretain(Codegen *cg) {
  cg_tee(cg, SCR(cg, hk_t, WASM_I32));
  cg_heap_base(cg);
  cg_op(cg, 0x4F);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_a, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_r, WASM_I32));
  cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0); cg_op(cg, 0x48);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 0x1FFFFFFF); cg_op(cg, 0x71); cg_op(cg, 0x45); cg_op(cg, 0x45);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_r, WASM_I32)); cg_i32(cg, 1); cg_op(cg, 0x6B); cg_store(cg, 0x36, 0, 2);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
}

/* Counts a block allocated (address 16) or freed (address 148) in the paths that skip the lib; the lib counts the rest. cherry.system.Perf reads them. */
static void cg_count_block(Codegen *cg, int address) {
  cg_i32(cg, address);
  cg_i32(cg, address); cg_load(cg, 0x28, 0, 2);
  cg_i32(cg, 1); cg_op(cg, 0x6A);
  cg_store(cg, 0x36, 0, 2);
}

/* __gcAlloc with the small-block free list handled in place; anything else calls the lib. */
static void cg_hook_plain(Codegen *cg, int id);
/* An allocation of a size known when compiling (an object, a box, a closure): the free list of that size class is taken at once. */
static void cg_inline_alloc_dyn(Codegen *cg);

static void cg_inline_alloc(Codegen *cg) {
  int size, need, slot, off;
  if (!(cg_last_ins(cg, LI_CONST) && cg->cur->code.p[cg->li_pos] == 0x41)) { cg_inline_alloc_dyn(cg); return; }
  size = cg->li_idx;
  need = (size + 15) & -8;
  if (size < 0 || need > 256) { cg_inline_alloc_dyn(cg); return; }
  cg->cur->code.len = (size_t) cg->li_pos;
  cg->li_kind = LI_NONE;
  slot = 16 + (need >> 3) * 4;
  cg_i32(cg, slot); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_b, WASM_I32));
  cg_get(cg, SCR(cg, hk_b, WASM_I32));
  cg_if_begin(cg);
  cg->cur->code.p[cg->cur->code.len - 1] = WASM_I32;
  cg_i32(cg, slot); cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_load(cg, 0x28, 4, 2); cg_store(cg, 0x36, 0, 2);
  cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_i32(cg, (int) 0x80000000u); cg_store(cg, 0x36, 4, 2);
  cg_count_block(cg, 16);
  cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_i32(cg, 8); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_res, WASM_I32));
  if (size <= 96) {
    for (off = 0; off < size; off += 8) {
      cg_get(cg, SCR(cg, hk_res, WASM_I32));
      cg_op(cg, 0x42); cg_op(cg, 0x00);
      cg_store(cg, 0x37, off, 3);
    }
  } else {
    cg_get(cg, SCR(cg, hk_res, WASM_I32)); cg_i32(cg, 0); cg_i32(cg, size);
    cg_op(cg, 0xFC); cg_op(cg, 0x0B); cg_op(cg, 0x00);
  }
  cg_get(cg, SCR(cg, hk_res, WASM_I32));
  cg_op(cg, 0x05);
  cg_i32(cg, size);
  cg_hook_plain(cg, HOOK_ALLOC);
  cg_block_end(cg);
}

static void cg_inline_alloc_dyn(Codegen *cg) {
  cg_set(cg, SCR(cg, hk_t, WASM_I32));
  cg_i32(cg, 0); cg_set(cg, SCR(cg, hk_res, WASM_I32));
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, 15); cg_op(cg, 0x6A); cg_i32(cg, -8); cg_op(cg, 0x71); cg_set(cg, SCR(cg, hk_n, WASM_I32));
  cg_get(cg, SCR(cg, hk_n, WASM_I32)); cg_i32(cg, 256); cg_op(cg, 0x4D);
  cg_if_begin(cg);
  cg_i32(cg, 16);
  cg_get(cg, SCR(cg, hk_n, WASM_I32)); cg_i32(cg, 3); cg_op(cg, 0x76); cg_i32(cg, 2); cg_op(cg, 0x74);
  cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_a, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_b, WASM_I32));
  cg_get(cg, SCR(cg, hk_b, WASM_I32));
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_load(cg, 0x28, 4, 2); cg_store(cg, 0x36, 0, 2);
  cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_i32(cg, (int) 0x80000000u); cg_store(cg, 0x36, 4, 2);
  cg_count_block(cg, 16);
  cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_i32(cg, 8); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_res, WASM_I32));
  cg_get(cg, SCR(cg, hk_res, WASM_I32)); cg_i32(cg, 0); cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_op(cg, 0xFC); cg_op(cg, 0x0B); cg_op(cg, 0x00);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_res, WASM_I32)); cg_op(cg, 0x45);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_hook_plain(cg, HOOK_ALLOC);
  cg_set(cg, SCR(cg, hk_res, WASM_I32));
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_res, WASM_I32));
}

/* __gcFree with plain objects handled in place; strings and boxes holding a reference take the lib. */
static void cg_inline_free(Codegen *cg) {
  cg_set(cg, SCR(cg, hk_t, WASM_I32));
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_heap_base(cg); cg_op(cg, 0x4F);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_load(cg, 0x28, 0, 2);
  cg_i32(cg, 0x40000000); cg_op(cg, 0x46);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_hook_plain(cg, HOOK_FREE);
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_i32(cg, 0x424F5831); cg_op(cg, 0x46);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_load(cg, 0x28, 4, 2); cg_i32(cg, 2); cg_op(cg, 0x6B); cg_i32(cg, 1); cg_op(cg, 0x4D);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_hook_plain(cg, HOOK_FREE);
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_hook_plain(cg, HOOK_HEAP_FREE);
  cg_block_end(cg);
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_load(cg, 0x28, 0, 2);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_load(cg, 0x28, 0, 2); cg_i32(cg, 0x20000000); cg_op(cg, 0x71);
  cg_op(cg, 0x72);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_op(cg, 0x10); wasm_buf_leb(&cg->cur->code, (uint32_t) cg->destroy_fn);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, hk_t, WASM_I32)); cg_i32(cg, -8); cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_a, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_set(cg, SCR(cg, hk_n, WASM_I32));
  cg_get(cg, SCR(cg, hk_n, WASM_I32)); cg_i32(cg, 256); cg_op(cg, 0x4D);
  cg_if_begin(cg);
  cg_i32(cg, 16); cg_get(cg, SCR(cg, hk_n, WASM_I32)); cg_i32(cg, 3); cg_op(cg, 0x76); cg_i32(cg, 2); cg_op(cg, 0x74);
  cg_op(cg, 0x6A); cg_set(cg, SCR(cg, hk_b, WASM_I32));
  cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_store(cg, 0x36, 4, 2);
  cg_get(cg, SCR(cg, hk_b, WASM_I32)); cg_get(cg, SCR(cg, hk_a, WASM_I32)); cg_store(cg, 0x36, 0, 2);
  cg_count_block(cg, 148);
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, hk_t, WASM_I32));
  cg_hook_plain(cg, HOOK_HEAP_FREE);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_block_end(cg);
  cg_block_end(cg);
}

/* box_f64 and unbox_f64 (Heap.as) in place: every number crossing a * boundary goes through them. */
static void cg_inline_box_f64(Codegen *cg) {
  cg_set(cg, SCR(cg, scratch_f, WASM_F64));
  cg_i32(cg, 16);
  cg_inline_alloc(cg);
  cg_tee(cg, SCR(cg, cc_b, WASM_I32));
  cg_i32(cg, 0x424F5831);
  cg_store(cg, 0x36, 0, 2);
  cg_get(cg, SCR(cg, cc_b, WASM_I32));
  cg_get(cg, SCR(cg, scratch_f, WASM_F64));
  cg_store(cg, 0x39, 8, 3);
  cg_get(cg, SCR(cg, cc_b, WASM_I32));
}

static void cg_inline_unbox_f64(Codegen *cg) {
  cg_set(cg, SCR(cg, cc_a, WASM_I32));
  cg_f64(cg, 0.0 / 0.0);
  cg_set(cg, SCR(cg, scratch_f, WASM_F64));
  cg_get(cg, SCR(cg, cc_a, WASM_I32));
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, cc_a, WASM_I32)); cg_load(cg, 0x28, 0, 2); cg_i32(cg, 0x424F5831); cg_op(cg, 0x46);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, cc_a, WASM_I32)); cg_load(cg, 0x28, 4, 2); cg_i32(cg, 1); cg_op(cg, 0x4D);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, cc_a, WASM_I32)); cg_load(cg, 0x2B, 8, 3); cg_set(cg, SCR(cg, scratch_f, WASM_F64));
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, cc_a, WASM_I32));
  cg_hook_plain(cg, HOOK_ANY_TO_NUMBER);
  cg_set(cg, SCR(cg, scratch_f, WASM_F64));
  cg_block_end(cg);
  cg_op(cg, 0x05);
  cg_get(cg, SCR(cg, cc_a, WASM_I32));
  cg_hook_plain(cg, HOOK_ANY_TO_NUMBER);
  cg_set(cg, SCR(cg, scratch_f, WASM_F64));
  cg_block_end(cg);
  cg_block_end(cg);
  cg_get(cg, SCR(cg, scratch_f, WASM_F64));
}

static void cg_hook_call(Codegen *cg, int id) {
  if (id == HOOK_BOX_F64) { cg_inline_box_f64(cg); return; }
  if (id == HOOK_UNBOX_F64) { cg_inline_unbox_f64(cg); return; }
  if (id == HOOK_FREE) { cg_inline_free(cg); return; }
  if (id == HOOK_ALLOC) { cg_inline_alloc(cg); return; }
  cg_hook_plain(cg, id);
}

static void cg_hook_plain(Codegen *cg, int id) {
  const HookDef *h = &hook_defs[id];
  if (id == HOOK_RETAIN) { cg_inline_retain(cg); return; }
  if (id == HOOK_RELEASE) { cg_inline_release(cg); return; }
  if (id == HOOK_FMOD) { cg_call(cg, cg_func_index(cg, NULL, string_from_cstr(h->fn))); return; }
  if (h->args[1]) {
    int tb = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
    cg_set(cg, tb);
    cg_op(cg, 0xB8);
    cg_get(cg, tb);
    cg_op(cg, 0xB8);
  } else if (h->args[0] == 'i') {
    cg_op(cg, 0xB8);
  }
  if (h->guard) {
    /* may run while an exception is pending (matching a catch clause): the helper must not see it */
    int saved = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
    cg_gget(cg, cg->exc_global);
    cg_set(cg, saved);
    cg_i32(cg, 0);
    cg_gset(cg, cg->exc_global);
    cg_call(cg, cg_func_index(cg, NULL, string_from_cstr(h->fn)));
    cg_get(cg, saved);
    cg_gset(cg, cg->exc_global);
  } else {
    cg_call(cg, cg_func_index(cg, NULL, string_from_cstr(h->fn)));
  }
  if (h->ret == 'i') { cg_toint32(cg); }
}

/* Number % Number, exact like the C fmod (Heap.as); stack: a b -> result. */
static void cg_fmod(Codegen *cg) {
  cg_hook_plain(cg, HOOK_FMOD);
}

static void cg_call(Codegen *cg, int func_index) {
  if (func_index >= CG_HOOK_BASE && func_index < CG_INTRINSIC_BASE) { cg_hook_call(cg, func_index - CG_HOOK_BASE); return; }
  if (func_index >= CG_INTRINSIC_BASE) { cg_intrinsic(cg, (Intrinsic) (func_index - CG_INTRINSIC_BASE)); return; }
  wasm_buf_u8(&cg->cur->code, 0x10);
  wasm_buf_leb(&cg->cur->code, (uint32_t) func_index);
}

static void cg_load(Codegen *cg, unsigned char op, int offset, int align) {
  cg_op(cg, op);
  wasm_buf_leb(&cg->cur->code, (uint32_t) align);
  wasm_buf_leb(&cg->cur->code, (uint32_t) offset);
}

static void cg_store(Codegen *cg, unsigned char op, int offset, int align) {
  cg_op(cg, op);
  wasm_buf_leb(&cg->cur->code, (uint32_t) align);
  wasm_buf_leb(&cg->cur->code, (uint32_t) offset);
}

/* A field of type int or uint takes four bytes; the value comes out as the f64 of the int, with the conversion noted so that a use that
** wants the i32 can drop it. */
static void cg_field_load(Codegen *cg, Type *ft, int offset) {
  if (ft && (ft->kind == TYPE_INT || ft->kind == TYPE_UINT)) { cg_load(cg, 0x28, offset, 2); cg_cvt_i32(cg, ft->kind == TYPE_UINT); return; }
  if (wasm_type_of(ft) == WASM_F64) { cg_load(cg, 0x2B, offset, 3); }
  else { cg_load(cg, 0x28, offset, 2); }
}

static void cg_toint32(Codegen *cg);

static void cg_field_store(Codegen *cg, Type *ft, int offset) {
  if (ft && (ft->kind == TYPE_INT || ft->kind == TYPE_UINT)) { cg_toint32(cg); cg_store(cg, 0x36, offset, 2); return; }
  if (wasm_type_of(ft) == WASM_F64) { cg_store(cg, 0x39, offset, 3); }
  else { cg_store(cg, 0x36, offset, 2); }
}

static void cg_retain(Codegen *cg) {
  /* a constant below the heap is not a reference */
  if (cg_last_ins(cg, LI_CONST) && cg->cur->code.p[cg->li_pos] == 0x41 && cg->li_idx >= 0 && cg->li_idx < 65536) { return; }
  cg_call(cg, cg->import_retain);
}

static int cg_int_like(Type *t) {
  return t && (t->kind == TYPE_INT || t->kind == TYPE_UINT || t->kind == TYPE_BOOL);
}

static int cg_nonan(Node *e) {
  return e->type == NODE_NUMBER || cg_int_like((Type*) e->stype);
}

static unsigned char cg_cmp_op(TokenType op, unsigned char wt) {
  int eq = (op == TOK_EQ || op == TOK_SEQ);
  int ne = (op == TOK_NE || op == TOK_SNE);
  if (wt == WASM_F64) {
    if (eq) { return 0x61; }
    if (ne) { return 0x62; }
    if (op == TOK_LT) { return 0x63; }
    if (op == TOK_GT) { return 0x64; }
    if (op == TOK_LE) { return 0x65; }
    return 0x66;
  }
  if (eq) { return 0x46; }
  if (ne) { return 0x47; }
  if (op == TOK_LT) { return 0x48; }
  if (op == TOK_GT) { return 0x4A; }
  if (op == TOK_LE) { return 0x4C; }
  return 0x4E;
}

static TokenType cg_compound_op(TokenType t) {
  switch (t) {
    case TOK_ADD_ASSIGN: return TOK_ADD;
    case TOK_SUB_ASSIGN: return TOK_SUB;
    case TOK_MUL_ASSIGN: return TOK_MUL;
    case TOK_DIV_ASSIGN: return TOK_DIV;
    case TOK_MOD_ASSIGN: return TOK_MOD;
    case TOK_SHL_ASSIGN: return TOK_SHL;
    case TOK_SHR_ASSIGN: return TOK_SHR;
    case TOK_USHR_ASSIGN: return TOK_USHR;
    case TOK_AND_ASSIGN: return TOK_AND;
    case TOK_OR_ASSIGN: return TOK_OR;
    case TOK_XOR_ASSIGN: return TOK_XOR;
    default: return t;
  }
}

static unsigned char cg_arith_op(TokenType op, unsigned char wt);

/* Emits a binary arithmetic/bitwise operator; stack holds both operands as `wt`. */
static void cg_binop(Codegen *cg, TokenType op, unsigned char wt) {
  if (wt == WASM_F64) {
    if (op == TOK_MOD) { cg_fmod(cg); return; }
    if (cg_is_bitop(op)) {
      cg_set(cg, SCR(cg, fmod_b, WASM_F64));
      cg_toint32(cg);
      cg_get(cg, SCR(cg, fmod_b, WASM_F64));
      cg_toint32(cg);
      cg_op(cg, cg_arith_op(op, WASM_I32));
      cg_op(cg, op == TOK_USHR ? 0xB8 : 0xB7);
      return;
    }
  }
  cg_op(cg, cg_arith_op(op, wt));
}

static unsigned char cg_arith_op(TokenType op, unsigned char wt) {
  if (wt == WASM_F64) {
    if (op == TOK_ADD) { return 0xA0; }
    if (op == TOK_SUB) { return 0xA1; }
    if (op == TOK_MUL) { return 0xA2; }
    return 0xA3;
  }
  if (op == TOK_ADD) { return 0x6A; }
  if (op == TOK_SUB) { return 0x6B; }
  if (op == TOK_MUL) { return 0x6C; }
  if (op == TOK_DIV) { return 0x6D; }
  if (op == TOK_MOD) { return 0x6F; }
  if (op == TOK_AND) { return 0x71; }
  if (op == TOK_OR)  { return 0x72; }
  if (op == TOK_XOR) { return 0x73; }
  if (op == TOK_SHL) { return 0x74; }
  if (op == TOK_SHR) { return 0x75; }
  return 0x76;
}

/* Converts the value on the stack (static type t) to a String for concatenation. */
static void cg_to_string(Codegen *cg, Type *t, unsigned char wt) {
  if (t && t->kind == TYPE_STRING) { return; }
  if (t && t->kind == TYPE_NULL) {
    cg_op(cg, 0x1A);
    cg_i32(cg, cg_string(cg, GetStr("null")));
    return;
  }
  if (wt == WASM_F64) { cg_call(cg, cg->import_numstr); cg_note(cg, &t_string); return; }
  if (t && t->kind == TYPE_BOOL) {
    cg_set(cg, SCR(cg, vtmp, WASM_I32));
    cg_i32(cg, cg_string(cg, GetStr("true")));
    cg_i32(cg, cg_string(cg, GetStr("false")));
    cg_get(cg, SCR(cg, vtmp, WASM_I32));
    cg_op(cg, 0x1B);
    return;
  }
  cg_call(cg, cg_func_index(cg, NULL, GetStr("__str")));
}

/* Temporaries: a fresh value (call result, new, literal, box, concatenation) is kept in a pool local and
   holds one reference until its statement ends, so a callee that retains and releases it cannot free it
   under the caller. Whatever the statement stored has its own references and survives the release. */
/* Whether freeing an instance has work to do besides returning the block: a dispose method or a reference
   field (the property bag is set up lazily and raises the flag itself). The answer is stored in the first word of the header. */
static int cg_needs_destroy(Type *t) {
  Type *c;
  if (t && class_find_method(t, GetStr("dispose"))) { return 1; }
  for (c = t; c && c->info; c = c->info->super) {
    int j;
    for (j = 0; j < c->info->field_count; j++) {
      Field *f = &c->info->fields[j];
      if ((f->flags & MOD_STATIC) || !is_ref_type(f->type)) { continue; }
      if (string_equal_cstr(f->name, "__dyn")) { continue; }
      return 1;
    }
  }
  return 0;
}

/* A constructor that never lets `this` escape (no calls, no bare this, no closures) cannot free the new object
   under itself, so `new` can skip the construction reference. */
static int cb_this_escapes(Node *n, void *ud) {
  int *bad = ud;
  switch (n->type) {
    case NODE_CALL: case NODE_FUNCTION: case NODE_THIS: case NODE_SUPER: *bad = 1; return 1;
    case NODE_MEMBER:
      if (n->as.member.obj && n->as.member.obj->type == NODE_THIS) { return 1; }
      return 0;
    default: return 0;
  }
}

static int cg_ctor_simple(Type *t) {
  Type *c;
  for (c = t; c && c->info; c = c->info->super) {
    Method *m = class_find_method(c, c->name);
    int bad = 0, j;
    if (m && m->decl && m->owner == c) { ast_walk(m->decl->as.function.body, cb_this_escapes, &bad); }
    for (j = 0; j < c->info->field_count && !bad; j++) {
      Field *f = &c->info->fields[j];
      if (!(f->flags & MOD_STATIC) && f->init) { ast_walk(f->init, cb_this_escapes, &bad); }
    }
    if (bad) { return 0; }
  }
  return 1;
}

static void cg_note(Codegen *cg, Type *t) {
  if (cg->ntmp >= 32 || !is_ref_type(t)) { return; }
  if (cg->npool <= cg->ntmp) {
    cg->pool[cg->npool++] = wasm_add_local(cg->cur, WASM_I32) + cg->nparams;
  }
  cg->pool_type[cg->ntmp] = t;
  cg_tee(cg, cg->pool[cg->ntmp]);
  cg_retain(cg);
  cg->ntmp++;
}

static void cg_flush_from(Codegen *cg, int base, int zero) {
  int i;
  for (i = cg->ntmp - 1; i >= base; i--) {
    int l = cg->pool[i];
    cg_get(cg, l);
    cg_if_begin(cg);
    cg_get(cg, l);
    cg_release_value(cg, cg->pool_type[i]);
    cg_block_end(cg);
    if (zero) { cg_i32(cg, 0); cg_set(cg, l); }
  }
}

static void cg_flush(Codegen *cg, int base) {
  cg_flush_from(cg, base, 1);
  cg->ntmp = base;
}

/* A result nobody uses: freed on the spot when it is a fresh value. */
static void cg_discard(Codegen *cg, Type *t) {
  cg_set(cg, SCR(cg, cc_a, WASM_I32));
  cg_get(cg, SCR(cg, cc_a, WASM_I32)); cg_heap_base(cg); cg_op(cg, 0x4F);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, cc_a, WASM_I32)); cg_i32(cg, -4); cg_op(cg, 0x6A); cg_load(cg, 0x28, 0, 2);
  cg_i32(cg, (int) 0x9FFFFFFFu); cg_op(cg, 0x71); cg_i32(cg, (int) 0x80000000u); cg_op(cg, 0x46);
  cg_if_begin(cg);
  cg_get(cg, SCR(cg, cc_a, WASM_I32));
  cg_release_value(cg, t);
  cg_block_end(cg);
  cg_block_end(cg);
}

static void cg_clear_pool(Codegen *cg) {
  int i;
  for (i = 0; i < cg->npool; i++) { cg_i32(cg, 0); cg_set(cg, cg->pool[i]); }
}

/* A name the compiler marked with a leading '!' (a property written from another package) is looked up through the
** "Out" variant of the run-time function, which only finds public members. */
static int cg_dyn_fn(Codegen *cg, String name, const char *base) {
  if (name.size && name.c_str[0] == '!') { return cg_func_index(cg, NULL, string_concat(string_from_cstr(base), GetStr("Out"))); }
  return cg_func_index(cg, NULL, string_from_cstr(base));
}

static String cg_dyn_key(String name) {
  return name.size && name.c_str[0] == '!' ? string_from_parts(name.c_str + 1, name.size - 1) : name;
}

static void cg_concat(Codegen *cg) {
  cg_call(cg, cg->import_concat);
  cg_note(cg, &t_string);
}

/* a op b on two untyped values, both boxed on the stack: the lib decides at run time (text for +, numbers otherwise). */
static unsigned char cg_dyn_arith(Codegen *cg, TokenType op) {
  static const TokenType ops[] = { TOK_SUB, TOK_MUL, TOK_DIV, TOK_MOD, TOK_AND, TOK_OR, TOK_XOR, TOK_SHL, TOK_SHR, TOK_USHR };
  int k;
  if (op == TOK_ADD) {
    cg_call(cg, cg_func_index(cg, NULL, GetStr("__dynAdd")));
  } else {
    for (k = 0; k < 9 && ops[k] != op; k++) {}
    cg_f64(cg, k);
    cg_call(cg, cg_func_index(cg, NULL, GetStr("__dynOp")));
  }
  cg_note(cg, &t_any);
  cg_exc_check(cg);
  return WASM_I32;
}

static unsigned char cg_combine(Codegen *cg, Type *target, Type *vtype, TokenType bop,
    unsigned char wt, int compound) {
  if (!compound) { return cg_coerce_to(cg, vtype, target); }
  if (target && target->kind == TYPE_ANY) {
    if (vtype && vtype->kind != TYPE_ANY) { cg_coerce_to(cg, vtype, &t_any); }
    return cg_dyn_arith(cg, bop);
  }
  if (target && target->kind == TYPE_STRING && bop == TOK_ADD) {
    cg_to_string(cg, vtype, wt);
    cg_concat(cg);
    return WASM_I32;
  }
  if (vtype && vtype->kind == TYPE_ANY) {
    cg_call(cg, cg->import_unbox_f64);
    wt = WASM_F64;
  }
  cg_convert(cg, wt, wasm_type_of(target));
  cg_binop(cg, bop, wasm_type_of(target));
  if (target && (target->kind == TYPE_INT || target->kind == TYPE_UINT) && !cg->no_wrap) {
    cg_wrap_int(cg, target->kind == TYPE_UINT);
  }
  return wasm_type_of(target);
}

static int cg_is_cmp(TokenType op) {
  switch (op) {
    case TOK_EQ: case TOK_NE: case TOK_SEQ: case TOK_SNE:
    case TOK_LT: case TOK_GT: case TOK_LE: case TOK_GE:
      return 1;
    default:
      return 0;
  }
}

static void cg_is_check(Codegen *cg, Type *ct) {
  int first = 1;
  int i, j;
  for (i = 0; i < cg->nfuncs; i++) {
    Type *o = cg->funcs[i].owner;
    if (!o || !class_is_a(o, ct)) { continue; }
    for (j = 0; j < i; j++) { if (cg->funcs[j].owner == o) { break; } }
    if (j < i) { continue; }
    cg_get(cg, SCR(cg, vtmp2, WASM_I32));
    cg_load(cg, 0x28, 4, 2);
    cg_i32(cg, o->info ? o->info->id : 0);
    cg_op(cg, 0x46);
    if (!first) { cg_op(cg, 0x72); }
    first = 0;
  }
  if (first) { cg_i32(cg, 0); }
}

/* Locals captured by a closure live in heap cells; the local holds the cell pointer. */
static void cg_local_get(Codegen *cg, CGLocal *l) {
  cg_get(cg, l->index);
  if (l->narrow) { cg_cvt_i32(cg, l->is_uint); return; }
  if (!l->is_cell) { return; }
  if (l->wtype == WASM_F64) { cg_load(cg, 0x2B, CG_CELL_VALUE, 3); }
  else { cg_load(cg, 0x28, CG_CELL_VALUE, 2); }
}

static void cg_local_set(Codegen *cg, CGLocal *l) {
  int tmp;
  if (l->narrow) {
    if (!cg_drop_cvt(cg)) { cg_toint32(cg); }
    cg_set(cg, l->index);
    return;
  }
  if (!l->is_cell) { cg_set(cg, l->index); return; }
  tmp = l->wtype == WASM_F64 ? SCR(cg, cell_tmp_f, WASM_F64) : SCR(cg, cell_tmp_i, WASM_I32);
  cg_set(cg, tmp);
  cg_get(cg, l->index);
  cg_get(cg, tmp);
  if (l->wtype == WASM_F64) { cg_store(cg, 0x39, CG_CELL_VALUE, 3); }
  else { cg_store(cg, 0x36, CG_CELL_VALUE, 2); }
}

static void cg_local_tee(Codegen *cg, CGLocal *l) {
  if (l->narrow) {
    if (!cg_drop_cvt(cg)) { cg_toint32(cg); }
    cg_tee(cg, l->index);
    cg_cvt_i32(cg, l->is_uint);
    return;
  }
  if (!l->is_cell) { cg_tee(cg, l->index); return; }
  cg_local_set(cg, l);
  cg_local_get(cg, l);
}


