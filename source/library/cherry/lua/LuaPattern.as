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
  /** Lua's pattern matching (string.find, match, gmatch, gsub) over the bytes of a string. */
  internal class LuaPattern {
    private static const CAP_UNFINISHED:int = -1;
    private static const CAP_POSITION:int = -2;
    private static const MAX_CAPTURES:int = 32;
    private static const MAX_DEPTH:int = 200;

    public var src:String;
    public var pat:String;
    public var level:int = 0;
    private var capStart:Array = new Array();
    private var capLen:Array = new Array();
    private var slen:int;
    private var plen:int;
    private var depth:int = MAX_DEPTH;
    private var vm:LuaVM;

    public function LuaPattern(vm:LuaVM, src:String, pat:String) {
      this.vm = vm;
      this.src = src;
      this.pat = pat;
      slen = src.length;
      plen = pat.length;
    }

    private function fail(msg:String):LuaError { return vm.error(msg); }

    /** Tries to match the pattern from `pstart` at `s`; the index after the match, or -1. */
    public function matchAt(s:int, pstart:int):int {
      level = 0;
      depth = MAX_DEPTH;
      return doMatch(s, pstart);
    }

    private function classEnd(p:int):int {
      if (p >= plen) { throw fail("malformed pattern (ends with '%')"); }
      var c:int = pat.charCodeAt(p++);
      if (c == 37) {
        if (p >= plen) { throw fail("malformed pattern (ends with '%')"); }
        return p + 1;
      }
      if (c == 91) {
        if (p < plen && pat.charCodeAt(p) == 94) { p++; }
        do {
          if (p >= plen) { throw fail("malformed pattern (missing ']')"); }
          var cc:int = pat.charCodeAt(p++);
          if (cc == 37 && p < plen) { p++; }
        } while (p >= plen || pat.charCodeAt(p) != 93);
        return p + 1;
      }
      return p;
    }

    private function matchClass(c:int, cl:int):Boolean {
      var res:Boolean;
      var lower:int = cl | 32;
      switch (lower) {
        case 97: res = (c >= 65 && c <= 90) || (c >= 97 && c <= 122); break;
        case 99: res = c < 32 || c == 127; break;
        case 100: res = c >= 48 && c <= 57; break;
        case 103: res = c > 32 && c < 127; break;
        case 108: res = c >= 97 && c <= 122; break;
        case 112: res = (c >= 33 && c <= 47) || (c >= 58 && c <= 64) || (c >= 91 && c <= 96) || (c >= 123 && c <= 126); break;
        case 115: res = c == 32 || (c >= 9 && c <= 13); break;
        case 117: res = c >= 65 && c <= 90; break;
        case 119: res = (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122); break;
        case 120: res = (c >= 48 && c <= 57) || (c >= 65 && c <= 70) || (c >= 97 && c <= 102); break;
        default: return cl == c;
      }
      if (cl >= 65 && cl <= 90) { return !res; }
      return res;
    }

    private function matchBracketClass(c:int, p:int, ec:int):Boolean {
      var sig:Boolean = true;
      if (pat.charCodeAt(p + 1) == 94) { sig = false; p++; }
      while (++p < ec) {
        var pc:int = pat.charCodeAt(p);
        if (pc == 37) {
          p++;
          if (matchClass(c, pat.charCodeAt(p))) { return sig; }
        } else if (p + 2 < ec && pat.charCodeAt(p + 1) == 45) {
          p += 2;
          if (pc <= c && c <= pat.charCodeAt(p)) { return sig; }
        } else if (pc == c) { return sig; }
      }
      return !sig;
    }

    private function singleMatch(s:int, p:int, ep:int):Boolean {
      if (s >= slen) { return false; }
      var c:int = src.charCodeAt(s);
      var pc:int = pat.charCodeAt(p);
      switch (pc) {
        case 46: return true;
        case 37: return matchClass(c, pat.charCodeAt(p + 1));
        case 91: return matchBracketClass(c, p, ep - 1);
        default: return pc == c;
      }
    }

    private function matchBalance(s:int, p:int):int {
      if (p + 1 >= plen) { throw fail("malformed pattern (missing arguments to '%b')"); }
      if (s >= slen || src.charCodeAt(s) != pat.charCodeAt(p)) { return -1; }
      var b:int = pat.charCodeAt(p);
      var e:int = pat.charCodeAt(p + 1);
      var cont:int = 1;
      while (++s < slen) {
        var c:int = src.charCodeAt(s);
        if (c == e) { if (--cont == 0) { return s + 1; } }
        else if (c == b) { cont++; }
      }
      return -1;
    }

    private function maxExpand(s:int, p:int, ep:int):int {
      var i:int = 0;
      while (singleMatch(s + i, p, ep)) { i++; }
      while (i >= 0) {
        var res:int = doMatch(s + i, ep + 1);
        if (res != -1) { return res; }
        i--;
      }
      return -1;
    }

    private function minExpand(s:int, p:int, ep:int):int {
      for (;;) {
        var res:int = doMatch(s, ep + 1);
        if (res != -1) { return res; }
        if (singleMatch(s, p, ep)) { s++; } else { return -1; }
      }
      return -1;
    }

    private function startCapture(s:int, p:int, what:int):int {
      if (level >= MAX_CAPTURES) { throw fail("too many captures"); }
      capStart[level] = s;
      capLen[level] = what;
      level++;
      var res:int = doMatch(s, p);
      if (res == -1) { level--; }
      return res;
    }

    private function endCapture(s:int, p:int):int {
      var l:int = -1;
      for (var i:int = level - 1; i >= 0; i--) { if (capLen[i] == CAP_UNFINISHED) { l = i; break; } }
      if (l < 0) { throw fail("invalid pattern capture"); }
      capLen[l] = s - capStart[l];
      var res:int = doMatch(s, p);
      if (res == -1) { capLen[l] = CAP_UNFINISHED; }
      return res;
    }

    private function matchCapture(s:int, ch:int):int {
      var l:int = ch - 49;
      if (l < 0 || l >= level || capLen[l] == CAP_UNFINISHED) { throw fail("invalid capture index %" + (l + 1)); }
      var len:int = capLen[l];
      if (slen - s >= len && src.substr(capStart[l], len) == src.substr(s, len)) { return s + len; }
      return -1;
    }

    private function doMatch(s:int, p:int):int {
      if (depth-- == 0) { throw fail("pattern too complex"); }
      var r:int = step(s, p);
      depth++;
      return r;
    }

    private function step(s:int, p:int):int {
      for (;;) {
        if (p >= plen) { return s; }
        var pc:int = pat.charCodeAt(p);
        var plain:Boolean = false;
        switch (pc) {
          case 40:
            if (p + 1 < plen && pat.charCodeAt(p + 1) == 41) { return startCapture(s, p + 2, CAP_POSITION); }
            return startCapture(s, p + 1, CAP_UNFINISHED);
          case 41: return endCapture(s, p + 1);
          case 36:
            if (p + 1 == plen) { return s == slen ? s : -1; }
            plain = true;
            break;
          case 37: {
            var nx:int = p + 1 < plen ? pat.charCodeAt(p + 1) : 0;
            if (nx == 98) {
              s = matchBalance(s, p + 2);
              if (s == -1) { return -1; }
              p += 4;
              continue;
            }
            if (nx == 102) {
              p += 2;
              if (p >= plen || pat.charCodeAt(p) != 91) { throw fail("missing '[' after '%f' in pattern"); }
              var ep0:int = classEnd(p);
              var prev:int = s == 0 ? 0 : src.charCodeAt(s - 1);
              var cur:int = s < slen ? src.charCodeAt(s) : 0;
              if (!matchBracketClass(prev, p, ep0 - 1) && matchBracketClass(cur, p, ep0 - 1)) { p = ep0; continue; }
              return -1;
            }
            if (nx >= 48 && nx <= 57) {
              s = matchCapture(s, nx);
              if (s == -1) { return -1; }
              p += 2;
              continue;
            }
            plain = true;
            break;
          }
          default: plain = true;
        }
        var ep:int = classEnd(p);
        var epc:int = ep < plen ? pat.charCodeAt(ep) : 0;
        if (!singleMatch(s, p, ep)) {
          if (epc == 42 || epc == 63 || epc == 45) { p = ep + 1; continue; }
          return -1;
        }
        switch (epc) {
          case 63: {
            var res:int = doMatch(s + 1, ep + 1);
            if (res != -1) { return res; }
            p = ep + 1;
            continue;
          }
          case 43: return maxExpand(s + 1, p, ep);
          case 42: return maxExpand(s, p, ep);
          case 45: return minExpand(s, p, ep);
          default: s++; p = ep; continue;
        }
      }
      return -1;
    }

    /** Capture `i` (0-based) of a match that spans s..e: a string, or a number for a position capture. */
    public function capture(i:int, s:int, e:int):* {
      if (i >= level) {
        if (i == 0) { return src.substring(s, e); }
        throw fail("invalid capture index %" + (i + 1));
      }
      var l:int = capLen[i];
      if (l == CAP_UNFINISHED) { throw fail("unfinished capture"); }
      if (l == CAP_POSITION) { return capStart[i] + 1; }
      return src.substr(capStart[i], l);
    }

    /** All the captures of a match (the whole match when the pattern has none and `whole` is true). */
    public function captures(s:int, e:int, whole:Boolean):Array {
      var n:int = (level == 0 && whole) ? 1 : level;
      var out:Array = new Array();
      for (var i:int = 0; i < n; i++) { out.push(capture(i, s, e)); }
      return out;
    }
  }
}
