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
  public class Main {
    public static function main():void {
      var d:Date = new Date(Date.UTC(2024, 9, 4, 15, 30, 5, 123));
      trace(d.getUTCFullYear()); trace(d.getUTCMonth()); trace(d.getUTCDate()); trace(d.getUTCDay());
      trace(d.getUTCHours()); trace(d.getUTCMinutes()); trace(d.getUTCSeconds()); trace(d.getUTCMilliseconds());
      trace(d.toISOString()); trace(d.toUTCString());
      trace(d.getTime());
      var e:Date = new Date("2000-02-29T12:00:00Z");
      trace(e.toISOString()); trace(e.getUTCDay());
      e.setUTCDate(e.getUTCDate() + 1); trace(e.toISOString());
      e.setUTCMonth(12); trace(e.toISOString());
      var f:Date = new Date(2020, 0, 31, 10, 20, 30, 0);
      trace(f.getFullYear()); trace(f.getMonth()); trace(f.getDate()); trace(f.getHours());
      f.month = 1; trace(f.getMonth()); trace(f.date);
      trace(new Date().getTime() > 1.6e12); trace(Date.now() > 1.6e12);
      trace(new Date(0).getUTCFullYear());
    }
  }
}
