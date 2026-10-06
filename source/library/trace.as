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
  /** Text used by trace() and string concatenation for any value. */
  public function __str(v:*):String {
    if (box_tag(v) == 5) { return "undefined"; }
    if (v == null) { return "null"; }
    if (v is String) { var s:String = v; return s; }
    if (v is Number) { var n:Number = v; return "" + n; }
    if (v is Boolean) { var b:Boolean = v; return b ? "true" : "false"; }
    return Object(v).toString();
  }

  /** Prints the values separated by spaces, followed by a newline. */
  public function trace(...args):void {
    var s:String = "";
    var i:int = 0;
    while (i < args.length) {
      if (i > 0) { s = s + " "; }
      s = s + __str(args[i]);
      i += 1;
    }
    cherry_print(s);
  }

  /** Same as trace(). */
  public function print(...args):void {
    var s:String = "";
    var i:int = 0;
    while (i < args.length) {
      if (i > 0) { s = s + " "; }
      s = s + __str(args[i]);
      i += 1;
    }
    cherry_print(s);
  }

  /** Called when an exception escapes main(): prints it to the error output. */
  public function __reportUncaught(v:*):void {
    cherry_eprint("Uncaught " + __str(v));
  }
}
