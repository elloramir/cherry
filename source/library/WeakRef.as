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

package {
  /**
   * A reference that does not keep its target alive. `target` gives the object back while somebody else
   * still holds it and null once it has been freed. Use it for the back-pointer of a parent/child pair:
   * reference cycles are not collected, a weak link is what breaks them.
   */
  public final class WeakRef {
    private var addr:int;

    public function WeakRef(target:Object) {
      if (target != null) {
        addr = __obj_addr(target);
        weakAdd(addr, __obj_addr(this));
      }
    }

    /** The object, or null when it is gone. */
    public function get target():Object {
      return addr == 0 ? null : __addr_obj(addr);
    }

    internal function forget():void {
      addr = 0;
    }

    public function dispose():void {
      if (addr != 0) {
        weakRemove(addr, __obj_addr(this));
        addr = 0;
      }
    }
  }

  /*
   * Weak references live in a table of chains keyed by the address of the target (word 176 of the
   * allocator state points at 1024 bucket heads). An object with weak references has bit 29 set in
   * its count word, so only those objects pay a lookup when they are freed.
   */

  internal function weakSlot(target:int):int {
    var b:int = mem_load_i32(176);
    if (b == 0) {
      b = mem_alloc(4096);
      mem_fill(b, 0, 4096);
      mem_store_i32(176, b);
    }
    return b + ((target >> 3) & 1023) * 4;
  }

  internal function weakAdd(target:int, ref:int):void {
    var slot:int = weakSlot(target);
    var node:int = mem_alloc(12);
    mem_store_i32(node, target);
    mem_store_i32(node + 4, ref);
    mem_store_i32(node + 8, mem_load_i32(slot));
    mem_store_i32(slot, node);
    mem_store_i32(target - 4, mem_load_i32(target - 4) | 536870912);
  }

  /** Called when `target` is freed: every weak reference to it becomes null. */
  public function weakClear(target:int):void {
    var slot:int = weakSlot(target);
    var prev:int = 0;
    var node:int = mem_load_i32(slot);
    while (node != 0) {
      var next:int = mem_load_i32(node + 8);
      if (mem_load_i32(node) == target) {
        if (prev == 0) { mem_store_i32(slot, next); } else { mem_store_i32(prev + 8, next); }
        WeakRef(__addr_obj(mem_load_i32(node + 4))).forget();
        mem_free(node);
      } else {
        prev = node;
      }
      node = next;
    }
  }

  /** Called when a WeakRef is freed while its target is alive. */
  internal function weakRemove(target:int, ref:int):void {
    var slot:int = weakSlot(target);
    var prev:int = 0;
    var node:int = mem_load_i32(slot);
    while (node != 0) {
      var next:int = mem_load_i32(node + 8);
      if (mem_load_i32(node) == target && mem_load_i32(node + 4) == ref) {
        if (prev == 0) { mem_store_i32(slot, next); } else { mem_store_i32(prev + 8, next); }
        mem_free(node);
        return;
      }
      prev = node;
      node = next;
    }
  }
}
