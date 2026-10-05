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
  public class Tokenizer {
    private var src:String;
    private var pos:int = 0;
    public function Tokenizer(src:String) { this.src = src; }
    public function tokens():Array {
      var out:Array = [];
      var re:RegExp = /\s*(\d+\.?\d*|[-+*\/()])/g;
      var m:Array;
      while ((m = re.exec(src)) != null) { out.push(m[1]); }
      return out;
    }
  }
  public class Parser {
    private var toks:Array;
    private var i:int = 0;
    public function Parser(toks:Array) { this.toks = toks; }
    private function peek():String { return i < toks.length ? toks[i] : null; }
    private function next():String { return toks[i++]; }
    public function expr():Number {
      var v:Number = term();
      while (peek() == "+" || peek() == "-") {
        var op:String = next();
        var r:Number = term();
        v = op == "+" ? v + r : v - r;
      }
      return v;
    }
    private function term():Number {
      var v:Number = factor();
      while (peek() == "*" || peek() == "/") {
        var op:String = next();
        var r:Number = factor();
        v = op == "*" ? v * r : v / r;
      }
      return v;
    }
    private function factor():Number {
      var t:String = next();
      if (t == "(") { var v:Number = expr(); next(); return v; }
      if (t == "-") { return -factor(); }
      return parseFloat(t);
    }
  }
  public class Main {
    static function memoize(f:Function):Function {
      var cache:Object = {};
      return function(n:int):* {
        var key:String = String(n);
        if (cache.hasOwnProperty(key)) { return cache[key]; }
        var v:* = f(n);
        cache[key] = v;
        return v;
      };
    }
    public static function main():void {
      var exprs:Array = ["1 + 2 * 3", "(1 + 2) * 3", "10 / 4 - 1", "-(2 + 3) * 2.5"];
      for each (var e:String in exprs) { trace(e + " = " + new Parser(new Tokenizer(e).tokens()).expr()); }
      var fib:Function = memoize(function(n:int):int { return n < 2 ? n : fib(n - 1) + fib(n - 2); });
      trace(fib(40));
      var words:Array = "the quick brown fox jumps over the lazy dog the end".split(" ");
      var freq:Object = {};
      for each (var w:String in words) { freq[w] = freq.hasOwnProperty(w) ? freq[w] + 1 : 1; }
      var keys:Array = [];
      for (var k:String in freq) { keys.push(k); }
      keys.sort(function(a:String, b:String):Number { return freq[b] - freq[a] || (a < b ? -1 : 1); });
      trace(keys.slice(0, 3).map(function(k:String, i:int, arr:Array):String { return k + ":" + freq[k]; }).join(" "));
      trace("a-b_c d".replace(/[-_ ](\w)/g, function(m:String, c:String, idx:int, s:String):String { return c.toUpperCase(); }));
    }
  }
}
