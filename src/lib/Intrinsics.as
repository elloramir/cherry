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

  native function mem_alloc(size:int):int;
  native function mem_load_f64(ptr:int):Number;
  native function mem_store_f64(ptr:int, value:Number):void;
  native function mem_load_i32(ptr:int):int;
  native function mem_store_i32(ptr:int, value:int):void;
  native function mem_load_ptr(ptr:int):*;
  native function mem_store_ptr(ptr:int, value:*):void;
  native function str_equal(a:String, b:String):Boolean;
  native function box_tag(v:*):Number;
  native function value_equal(a:*, b:*):Boolean;
  native function value_hash(v:*):int;
  native function gc_retain_ref(v:*):*;

  native function str_charAt(s:String, i:int):String;
  native function str_charCodeAt(s:String, i:int):int;
  native function str_find(s:String, sub:String):int;
  native function str_substr(s:String, start:int, length:int):String;
  native function str_substring(s:String, start:int, end:int):String;
  native function str_toUpperCase(s:String):String;
  native function str_toLowerCase(s:String):String;
  native function str_trim(s:String):String;
  native function str_fromCode(code:Number):String;
  native function str_fromByte(code:Number):String;
  native function cherry_eprint(value:*):void;
  native function date_now():Number;
  native function date_tzEast(utcMs:Number):Number;
  native function num_toFixed(n:Number, digits:Number = 0):String;
  native function num_toPrecision(n:Number, digits:Number = 1):String;
  native function num_toExponential(n:Number, digits:Number = 6):String;
  native function __release(v:Object):Boolean;
  native function ref_free(v:Object):void;
  native function mem_free(ptr:int):void;
}
