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
  /** One element of a compiled regular expression (internal to RegExp). */
  public class RxNode {
    public static const CHAR:int = 0;
    public static const ANY:int = 1;
    public static const CLASS:int = 2;
    public static const BOL:int = 3;
    public static const EOL:int = 4;
    public static const WORDB:int = 5;
    public static const NWORDB:int = 6;
    public static const GROUP:int = 7;
    public static const GROUPEND:int = 8;
    public static const BACKREF:int = 9;
    public static const LOOP:int = 10;
    public static const LOOPEND:int = 11;
    public static const LOOK:int = 12;
    public static const LOOKEND:int = 13;
    public static const SLOOP:int = 14;

    public var type:int;
    public var ch:int;
    public var ranges:Array;
    public var neg:Boolean;
    public var min:int;
    public var max:int;
    public var greedy:Boolean;
    public var alts:Array;
    public var idx:int;
    public var atom:RxNode;
    public var bodySeq:Array;
    public var body:RxNode;
    public var next:RxNode;
    public var owner:RxNode;

    public function RxNode(t:int) {
      type = t;
      ch = 0;
      neg = false;
      min = 0;
      max = 0;
      greedy = true;
      idx = 0;
    }
  }

  /**
   * Regular expression with the AS3/JavaScript syntax: alternation, groups
   * (capturing, `(?:...)`, lookahead `(?=...)` / `(?!...)`), classes, the
   * shorthand classes, anchors, `\b`, back-references and the greedy/lazy
   * quantifiers `* + ? {n,m}`. Flags: g (global), i, m (multiline), s (dotall), x.
   * Text is matched byte by byte.
   */
  public class RegExp {
    /** The pattern text. */
    public var source:String;
    public var global:Boolean;
    public var ignoreCase:Boolean;
    public var multiline:Boolean;
    public var dotall:Boolean;
    public var extended:Boolean;
    /** Where the next global search starts. */
    public var lastIndex:int;

    private var head:RxNode;
    private var groupCount:int;
    private var loopCount:int;
    private var pat:String;
    private var ppos:int;
    private var input:String;
    private var len:int;
    private var caps:Array;
    private var counts:Array;
    private var lastPos:Array;
    private var endPos:int;

    public function RegExp(pattern:*, flags:String = "") {
      if (pattern is RegExp) {
        var other:RegExp = pattern;
        source = other.source;
        if (flags == "") { flags = other.flagString(); }
      } else {
        source = String(pattern);
      }
      global = str_indexOf(flags, "g") >= 0;
      ignoreCase = str_indexOf(flags, "i") >= 0;
      multiline = str_indexOf(flags, "m") >= 0;
      dotall = str_indexOf(flags, "s") >= 0;
      extended = str_indexOf(flags, "x") >= 0;
      lastIndex = 0;
      pat = source;
      ppos = 0;
      groupCount = 0;
      loopCount = 0;
      var alts:Array = parseAlternation();
      if (ppos < pat.length) { throw new ArgumentError("Unbalanced ) in regular expression: " + source); }
      var group:RxNode = new RxNode(RxNode.GROUP);
      group.idx = 0;
      group.alts = alts;
      var seq:Array = [group];
      head = link(seq, null);
    }

    public function flagString():String {
      var f:String = "";
      if (global) { f += "g"; }
      if (ignoreCase) { f += "i"; }
      if (multiline) { f += "m"; }
      if (dotall) { f += "s"; }
      if (extended) { f += "x"; }
      return f;
    }

    public function toString():String { return "/" + source + "/" + flagString(); }

    private function peek():int {
      if (ppos >= pat.length) { return -1; }
      return str_charCodeAt(pat, ppos);
    }

    private function parseAlternation():Array {
      var alts:Array = [];
      alts.push(parseSequence());
      while (peek() == 124) {
        ppos += 1;
        alts.push(parseSequence());
      }
      return alts;
    }

    private function parseSequence():Array {
      var seq:Array = [];
      while (true) {
        var c:int = peek();
        if (c == -1 || c == 124 || c == 41) { break; }
        var atom:RxNode = parseAtom();
        if (atom == null) { continue; }
        atom = parseQuantifier(atom);
        seq.push(atom);
      }
      return seq;
    }

    private function parseQuantifier(atom:RxNode):RxNode {
      var c:int = peek();
      var lo:int = -1;
      var hi:int = -1;
      if (c == 42) { lo = 0; hi = 2147483647; ppos += 1; }
      else if (c == 43) { lo = 1; hi = 2147483647; ppos += 1; }
      else if (c == 63) { lo = 0; hi = 1; ppos += 1; }
      else if (c == 123) {
        var save:int = ppos;
        ppos += 1;
        var a:int = readInt();
        if (a >= 0) {
          lo = a;
          hi = a;
          if (peek() == 44) {
            ppos += 1;
            var b:int = readInt();
            hi = b >= 0 ? b : 2147483647;
          }
          if (peek() == 125) { ppos += 1; } else { lo = -1; }
        }
        if (lo < 0) { ppos = save; return atom; }
      } else {
        return atom;
      }
      var greedy:Boolean = true;
      if (peek() == 63) { greedy = false; ppos += 1; }
      var loop:RxNode;
      if (atom.type == RxNode.CHAR || atom.type == RxNode.ANY || atom.type == RxNode.CLASS) {
        loop = new RxNode(RxNode.SLOOP);
        loop.atom = atom;
      } else {
        loop = new RxNode(RxNode.LOOP);
        loop.bodySeq = [atom];
        loop.idx = loopCount;
        loopCount += 1;
      }
      loop.min = lo;
      loop.max = hi;
      loop.greedy = greedy;
      return loop;
    }

    private function readInt():int {
      var n:int = -1;
      while (true) {
        var c:int = peek();
        if (c < 48 || c > 57) { break; }
        if (n < 0) { n = 0; }
        n = n * 10 + (c - 48);
        ppos += 1;
      }
      return n;
    }

    private function charNode(code:int):RxNode {
      var n:RxNode = new RxNode(RxNode.CHAR);
      n.ch = code;
      return n;
    }

    private function parseAtom():RxNode {
      var c:int = peek();
      ppos += 1;
      if (c == 46) { return new RxNode(RxNode.ANY); }
      if (c == 94) { return new RxNode(RxNode.BOL); }
      if (c == 36) { return new RxNode(RxNode.EOL); }
      if (c == 40) { return parseGroup(); }
      if (c == 91) { return parseClass(); }
      if (c == 92) { return parseEscape(false); }
      if (extended && (c == 32 || c == 9 || c == 10 || c == 13)) { return null; }
      return charNode(c);
    }

    private function parseGroup():RxNode {
      var node:RxNode;
      if (peek() == 63) {
        ppos += 1;
        var k:int = peek();
        ppos += 1;
        if (k == 58) {
          node = new RxNode(RxNode.GROUP);
          node.idx = -1;
        } else if (k == 61 || k == 33) {
          node = new RxNode(RxNode.LOOK);
          node.neg = k == 33;
        } else if (k == 80) {
          // (?P<name>...): the name is ignored, the group still captures
          while (peek() != 62 && peek() != -1) { ppos += 1; }
          ppos += 1;
          groupCount += 1;
          node = new RxNode(RxNode.GROUP);
          node.idx = groupCount;
        } else {
          throw new ArgumentError("Unsupported group in regular expression: " + source);
        }
      } else {
        groupCount += 1;
        node = new RxNode(RxNode.GROUP);
        node.idx = groupCount;
      }
      node.alts = parseAlternation();
      if (peek() != 41) { throw new ArgumentError("Missing ) in regular expression: " + source); }
      ppos += 1;
      return node;
    }

    private function addRange(r:Array, lo:int, hi:int):void {
      r.push(lo);
      r.push(hi);
    }

    private function addShorthand(r:Array, code:int):void {
      if (code == 100) { addRange(r, 48, 57); }
      else if (code == 68) { addRange(r, 0, 47); addRange(r, 58, 255); }
      else if (code == 119) { addRange(r, 48, 57); addRange(r, 65, 90); addRange(r, 95, 95); addRange(r, 97, 122); }
      else if (code == 87) { addRange(r, 0, 47); addRange(r, 58, 64); addRange(r, 91, 94); addRange(r, 96, 96); addRange(r, 123, 255); }
      else if (code == 115) { addRange(r, 9, 13); addRange(r, 32, 32); addRange(r, 160, 160); }
      else if (code == 83) { addRange(r, 0, 8); addRange(r, 14, 31); addRange(r, 33, 159); addRange(r, 161, 255); }
    }

    private function isShorthand(code:int):Boolean {
      return code == 100 || code == 68 || code == 119 || code == 87 || code == 115 || code == 83;
    }

    private function escapeCode(code:int):int {
      if (code == 110) { return 10; }
      if (code == 116) { return 9; }
      if (code == 114) { return 13; }
      if (code == 102) { return 12; }
      if (code == 118) { return 11; }
      if (code == 48) { return 0; }
      if (code == 120) { return readHex(2); }
      if (code == 117) { return readHex(4); }
      return code;
    }

    private function readHex(digits:int):int {
      var v:int = 0;
      var i:int = 0;
      while (i < digits) {
        var c:int = peek();
        var d:int = -1;
        if (c >= 48 && c <= 57) { d = c - 48; }
        else if (c >= 97 && c <= 102) { d = c - 87; }
        else if (c >= 65 && c <= 70) { d = c - 55; }
        if (d < 0) { break; }
        v = v * 16 + d;
        ppos += 1;
        i += 1;
      }
      return v;
    }

    private function parseEscape(inClass:Boolean):RxNode {
      var c:int = peek();
      ppos += 1;
      if (isShorthand(c)) {
        var n:RxNode = new RxNode(RxNode.CLASS);
        n.ranges = [];
        addShorthand(n.ranges, c);
        return n;
      }
      if (!inClass) {
        if (c == 98) { return new RxNode(RxNode.WORDB); }
        if (c == 66) { return new RxNode(RxNode.NWORDB); }
        if (c >= 49 && c <= 57) {
          var b:RxNode = new RxNode(RxNode.BACKREF);
          b.idx = c - 48;
          return b;
        }
      }
      return charNode(escapeCode(c));
    }

    private function parseClass():RxNode {
      var node:RxNode = new RxNode(RxNode.CLASS);
      node.ranges = [];
      if (peek() == 94) { node.neg = true; ppos += 1; }
      var first:Boolean = true;
      while (true) {
        var c:int = peek();
        if (c == -1) { throw new ArgumentError("Missing ] in regular expression: " + source); }
        if (c == 93 && !first) { ppos += 1; break; }
        if (c == 93 && first) { ppos += 1; break; }
        first = false;
        ppos += 1;
        var lo:int = c;
        if (c == 92) {
          var e:int = peek();
          if (isShorthand(e)) { ppos += 1; addShorthand(node.ranges, e); continue; }
          ppos += 1;
          lo = e == 98 ? 8 : escapeCode(e);
        }
        var hi:int = lo;
        if (peek() == 45 && ppos + 1 < pat.length && str_charCodeAt(pat, ppos + 1) != 93) {
          ppos += 1;
          var h:int = peek();
          ppos += 1;
          if (h == 92) {
            var e2:int = peek();
            ppos += 1;
            h = escapeCode(e2);
          }
          hi = h;
        }
        addRange(node.ranges, lo, hi);
      }
      return node;
    }

    /** Chains a sequence, ending in `tail`, and returns its first node. */
    private function link(seq:Array, tail:RxNode):RxNode {
      var nextNode:RxNode = tail;
      var i:int = seq.length - 1;
      while (i >= 0) {
        var n:RxNode = seq[i];
        n.next = nextNode;
        if (n.type == RxNode.GROUP || n.type == RxNode.LOOK) {
          var heads:Array = [];
          var seqs:Array = n.alts;
          var a:int = 0;
          while (a < seqs.length) {
            var endN:RxNode;
            if (n.type == RxNode.GROUP) {
              endN = new RxNode(RxNode.GROUPEND);
              endN.next = nextNode;
            } else {
              endN = new RxNode(RxNode.LOOKEND);
            }
            endN.idx = n.idx;
            var one:Array = seqs[a];
            heads.push(link(one, endN));
            a += 1;
          }
          n.alts = heads;
        } else if (n.type == RxNode.LOOP) {
          var le:RxNode = new RxNode(RxNode.LOOPEND);
          le.owner = n;
          n.body = link(n.bodySeq, le);
        }
        nextNode = n;
        i -= 1;
      }
      return nextNode;
    }

    private function fold(c:int):int {
      if (c >= 65 && c <= 90) { return c + 32; }
      return c;
    }

    private function inRanges(r:Array, c:int):Boolean {
      var i:int = 0;
      while (i < r.length) {
        if (c >= r[i] && c <= r[i + 1]) { return true; }
        i += 2;
      }
      return false;
    }

    private function isWord(c:int):Boolean {
      return (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || c == 95 || (c >= 97 && c <= 122);
    }

    private function atomAt(a:RxNode, pos:int):Boolean {
      if (pos >= len) { return false; }
      var c:int = str_charCodeAt(input, pos);
      if (a.type == RxNode.CHAR) {
        if (ignoreCase) { return fold(c) == fold(a.ch); }
        return c == a.ch;
      }
      if (a.type == RxNode.ANY) { return dotall || (c != 10 && c != 13); }
      var r:Boolean = inRanges(a.ranges, c);
      if (!r && ignoreCase) {
        if (c >= 97 && c <= 122) { r = inRanges(a.ranges, c - 32); }
        else if (c >= 65 && c <= 90) { r = inRanges(a.ranges, c + 32); }
      }
      return a.neg ? !r : r;
    }

    private function loopStep(n:RxNode, pos:int):Boolean {
      var c:int = counts[n.idx];
      if (c < n.min) {
        counts[n.idx] = c + 1;
        var lp0:int = lastPos[n.idx];
        lastPos[n.idx] = pos;
        if (run(n.body, pos)) { return true; }
        counts[n.idx] = c;
        lastPos[n.idx] = lp0;
        return false;
      }
      var canIterate:Boolean = c < n.max && pos != lastPos[n.idx];
      if (n.greedy) {
        if (canIterate) {
          counts[n.idx] = c + 1;
          var lp1:int = lastPos[n.idx];
          lastPos[n.idx] = pos;
          if (run(n.body, pos)) { return true; }
          counts[n.idx] = c;
          lastPos[n.idx] = lp1;
        }
        return exitLoop(n, pos);
      }
      if (exitLoop(n, pos)) { return true; }
      if (canIterate) {
        counts[n.idx] = c + 1;
        var lp2:int = lastPos[n.idx];
        lastPos[n.idx] = pos;
        if (run(n.body, pos)) { return true; }
        counts[n.idx] = c;
        lastPos[n.idx] = lp2;
      }
      return false;
    }

    private function exitLoop(n:RxNode, pos:int):Boolean {
      var c:int = counts[n.idx];
      var lp:int = lastPos[n.idx];
      var ok:Boolean = run(n.next, pos);
      if (!ok) { counts[n.idx] = c; lastPos[n.idx] = lp; }
      return ok;
    }

    private function run(start:RxNode, startPos:int):Boolean {
      var n:RxNode = start;
      var pos:int = startPos;
      while (true) {
        if (n == null) { endPos = pos; return true; }
        var t:int = n.type;
        if (t == RxNode.CHAR || t == RxNode.ANY || t == RxNode.CLASS) {
          if (!atomAt(n, pos)) { return false; }
          pos += 1;
          n = n.next;
        } else if (t == RxNode.BOL) {
          if (pos == 0 || (multiline && str_charCodeAt(input, pos - 1) == 10)) { n = n.next; } else { return false; }
        } else if (t == RxNode.EOL) {
          if (pos == len || (multiline && str_charCodeAt(input, pos) == 10)) { n = n.next; } else { return false; }
        } else if (t == RxNode.WORDB || t == RxNode.NWORDB) {
          var before:Boolean = pos > 0 && isWord(str_charCodeAt(input, pos - 1));
          var after:Boolean = pos < len && isWord(str_charCodeAt(input, pos));
          var atBoundary:Boolean = before != after;
          if ((t == RxNode.WORDB) == atBoundary) { n = n.next; } else { return false; }
        } else if (t == RxNode.GROUP) {
          var gi:int = n.idx;
          var os:int = 0;
          var oe:int = 0;
          if (gi >= 0) { os = caps[gi * 2]; oe = caps[gi * 2 + 1]; }
          var k:int = 0;
          while (k < n.alts.length) {
            if (gi >= 0) { caps[gi * 2] = pos; caps[gi * 2 + 1] = -1; }
            var altHead:RxNode = n.alts[k];
            if (run(altHead, pos)) { return true; }
            k += 1;
          }
          if (gi >= 0) { caps[gi * 2] = os; caps[gi * 2 + 1] = oe; }
          return false;
        } else if (t == RxNode.GROUPEND) {
          var gj:int = n.idx;
          if (gj < 0) { n = n.next; continue; }
          var prevEnd:int = caps[gj * 2 + 1];
          caps[gj * 2 + 1] = pos;
          if (run(n.next, pos)) { return true; }
          caps[gj * 2 + 1] = prevEnd;
          return false;
        } else if (t == RxNode.BACKREF) {
          var s0:int = caps[n.idx * 2];
          var e0:int = caps[n.idx * 2 + 1];
          if (s0 >= 0 && e0 >= 0) {
            var blen:int = e0 - s0;
            if (pos + blen > len) { return false; }
            var q:int = 0;
            while (q < blen) {
              var x:int = str_charCodeAt(input, s0 + q);
              var y:int = str_charCodeAt(input, pos + q);
              if (ignoreCase) { x = fold(x); y = fold(y); }
              if (x != y) { return false; }
              q += 1;
            }
            pos += blen;
          }
          n = n.next;
        } else if (t == RxNode.SLOOP) {
          var count:int = 0;
          var limit:int = n.max;
          if (n.greedy) {
            while (count < limit && atomAt(n.atom, pos + count)) { count += 1; }
            if (count < n.min) { return false; }
            while (count >= n.min) {
              if (run(n.next, pos + count)) { return true; }
              count -= 1;
            }
            return false;
          }
          while (count < n.min) {
            if (!atomAt(n.atom, pos + count)) { return false; }
            count += 1;
          }
          while (true) {
            if (run(n.next, pos + count)) { return true; }
            if (count >= limit || !atomAt(n.atom, pos + count)) { return false; }
            count += 1;
          }
        } else if (t == RxNode.LOOP) {
          var oc:int = counts[n.idx];
          var olp:int = lastPos[n.idx];
          counts[n.idx] = 0;
          lastPos[n.idx] = -1;
          var r:Boolean = loopStep(n, pos);
          if (!r) { counts[n.idx] = oc; lastPos[n.idx] = olp; }
          return r;
        } else if (t == RxNode.LOOPEND) {
          return loopStep(n.owner, pos);
        } else if (t == RxNode.LOOK) {
          var saved:Array = caps.slice();
          var found:Boolean = false;
          var m:int = 0;
          var savedEnd:int = endPos;
          while (m < n.alts.length && !found) {
            var lh:RxNode = n.alts[m];
            if (run(lh, pos)) { found = true; }
            m += 1;
          }
          endPos = savedEnd;
          if (found == n.neg) {
            caps = saved;
            return false;
          }
          if (n.neg) { caps = saved; }
          n = n.next;
        } else if (t == RxNode.LOOKEND) {
          return true;
        } else {
          return false;
        }
      }
      return false;
    }

    private function reset(s:String):void {
      input = s;
      len = s.length;
      caps = new Array();
      var i:int = 0;
      while (i < (groupCount + 1) * 2) { caps.push(-1); i += 1; }
      counts = new Array();
      lastPos = new Array();
      i = 0;
      while (i < loopCount) { counts.push(0); lastPos.push(-1); i += 1; }
    }

    /** Tries to match starting exactly at `from` or later; fills caps on success. */
    private function search(s:String, from:int):Boolean {
      var start:int = from;
      while (start <= s.length) {
        reset(s);
        if (run(head, start)) {
          caps[0] = start;
          caps[1] = endPos;
          return true;
        }
        start += 1;
      }
      return false;
    }

    private function capture(i:int):* {
      var a:int = caps[i * 2];
      var b:int = caps[i * 2 + 1];
      if (a < 0 || b < 0) { return null; }
      return str_substring(input, a, b);
    }

    /** True when the pattern matches somewhere in `str`. */
    public function test(str:String):Boolean {
      return exec(str) != null;
    }

    /**
     * Finds the next match. Returns an array of the match and its groups with
     * `index` and `input` set, or null. A global expression continues from lastIndex.
     */
    public function exec(str:String):Array {
      var from:int = global ? lastIndex : 0;
      if (from > str.length) { lastIndex = 0; return null; }
      if (!search(str, from)) {
        if (global) { lastIndex = 0; }
        return null;
      }
      var out:Array = new Array();
      var g:int = 0;
      while (g <= groupCount) { out.push(capture(g)); g += 1; }
      out.index = caps[0];
      out.input = str;
      if (global) { lastIndex = caps[1] == caps[0] ? caps[1] + 1 : caps[1]; }
      return out;
    }

    public function __groups():int { return groupCount; }
    public function __matchStart():int { return caps[0]; }
    public function __matchEnd():int { return caps[1]; }
    public function __group(i:int):* { return capture(i); }
    public function __find(str:String, from:int):Boolean { return search(str, from); }
  }
}
