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
  native function cherry_print(value:*):void;

  native function mem_load_f64(ptr:int):Number;
  native function mem_store_f64(ptr:int, value:Number):void;
  native function mem_load_i32(ptr:int):int;
  native function mem_store_i32(ptr:int, value:int):void;
  native function mem_load_ptr(ptr:int):*;
  native function mem_store_ptr(ptr:int, value:*):void;
  native function mem_load_f32(ptr:int):Number;
  native function mem_store_f32(ptr:int, value:Number):void;
  native function mem_load_u8(ptr:int):int;
  native function mem_store_u8(ptr:int, value:int):void;
  native function mem_copy(dst:int, src:int, n:int):void;
  native function mem_fill(dst:int, value:int, n:int):void;
  native function mem_pages():int;
  native function mem_grow(pages:int):int;
  native function num_format(mode:int, v:Number, digits:Number, buf:int):int;
  native function __str_addr(s:String):int;
  native function __addr_str(addr:int):String;
  native function __destroy(addr:int):void;
  native function __obj_addr(o:Object):int;
  native function __addr_obj(addr:int):Object;
  native function __any_addr(v:*):int;
  native function __addr_any(addr:int):*;
  native function box_tag(v:*):Number;
  native function value_equal(a:*, b:*):Boolean;
  native function value_hash(v:*):int;
  native function gc_retain_ref(v:*):*;

  native function cherry_eprint(value:*):void;
  native function date_now():Number;
  native function date_tzEast(utcMs:Number):Number;
  native function __release(v:*):Boolean;
  native function ref_free(v:*):void;
}
