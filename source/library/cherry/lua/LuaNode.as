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

package cherry.lua {
  /** A node of the syntax tree. What `a`, `b`, `c`, `x`, `y`, `s` and `n` hold depends on `k` (see LuaParser). */
  internal class LuaNode {
    public static const NIL:int = 1;
    public static const TRUE:int = 2;
    public static const FALSE:int = 3;
    public static const NUM:int = 4;
    public static const STR:int = 5;
    public static const VARARG:int = 6;
    public static const LOCAL:int = 7;
    public static const UPVAL:int = 8;
    public static const GLOBAL:int = 9;
    public static const INDEX:int = 10;
    public static const CALL:int = 11;
    public static const METHOD:int = 12;
    public static const FUNC:int = 13;
    public static const BIN:int = 14;
    public static const AND:int = 15;
    public static const OR:int = 16;
    public static const NOT:int = 17;
    public static const NEG:int = 18;
    public static const LEN:int = 19;
    public static const BNOT:int = 20;
    public static const TABLE:int = 21;
    public static const PAREN:int = 22;
    public static const ITEM:int = 23;
    public static const PAIR:int = 24;

    public static const S_LOCAL:int = 30;
    public static const S_ASSIGN:int = 31;
    public static const S_CALL:int = 32;
    public static const S_DO:int = 33;
    public static const S_WHILE:int = 34;
    public static const S_REPEAT:int = 35;
    public static const S_IF:int = 36;
    public static const S_FORNUM:int = 37;
    public static const S_FORIN:int = 38;
    public static const S_LOCALFUNC:int = 39;
    public static const S_RETURN:int = 40;
    public static const S_BREAK:int = 41;

    public static const ADD:int = 1;
    public static const SUB:int = 2;
    public static const MUL:int = 3;
    public static const DIV:int = 4;
    public static const MOD:int = 5;
    public static const POW:int = 6;
    public static const IDIV:int = 7;
    public static const CONCAT:int = 8;
    public static const EQ:int = 9;
    public static const NE:int = 10;
    public static const LT:int = 11;
    public static const LE:int = 12;
    public static const GT:int = 13;
    public static const GE:int = 14;
    public static const BAND:int = 15;
    public static const BOR:int = 16;
    public static const BXOR:int = 17;
    public static const SHL:int = 18;
    public static const SHR:int = 19;

    public var k:int;
    public var line:int;
    public var n:Number;
    public var s:String;
    public var v:*;
    public var a:LuaNode;
    public var b:LuaNode;
    public var c:LuaNode;
    public var x:Array;
    public var y:Array;
    public var z:Array;

    public function LuaNode(k:int, line:int) {
      this.k = k;
      this.line = line;
    }
  }
}
