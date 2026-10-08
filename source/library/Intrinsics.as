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
  native function trace_print(value:*):void;

  native function __memLoadF64(ptr:int):Number;
  native function __memStoreF64(ptr:int, value:Number):void;
  native function __memLoadI32(ptr:int):int;
  native function __memStoreI32(ptr:int, value:int):void;
  native function __memLoadPtr(ptr:int):*;
  native function __memStorePtr(ptr:int, value:*):void;
  native function __memLoadF32(ptr:int):Number;
  native function __memStoreF32(ptr:int, value:Number):void;
  native function __memLoadU8(ptr:int):int;
  native function __memStoreU8(ptr:int, value:int):void;
  native function __memCopy(dst:int, src:int, n:int):void;
  native function __memFill(dst:int, value:int, n:int):void;
  native function __memPages():int;
  native function __memGrow(pages:int):int;
  native function number_format(mode:int, v:Number, digits:Number, buf:int):int;
  native function __strAddr(s:String):int;
  native function __addrStr(addr:int):String;
  native function __destroy(addr:int):void;
  native function __objAddr(o:Object):int;
  native function __addrObj(addr:int):Object;
  native function __anyAddr(v:*):int;
  native function __addrAny(addr:int):*;
  native function __tag(v:*):Number;
  native function __equal(a:*, b:*):Boolean;
  native function __hash(v:*):int;
  native function __retain(v:*):*;

  native function trace_error(value:*):void;
  native function date_now():Number;
  native function date_tzEast(utcMs:Number):Number;
  native function __release(v:*):Boolean;
  native function __free(v:*):void;
}
