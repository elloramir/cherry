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
  public function throwText():Number {
    throw "text";
  }

  public function throwNumber():Number {
    throw 42;
  }

  public function returnWithFinally():Number {
    try {
      return 7;
    } finally {
      trace("finally:return");
    }
  }

  public class Main {
    public function Main() {
      trace(returnWithFinally());

      try {
        trace("value=" + throwText());
        trace("unreachable");
      } catch (e:Number) {
        trace("wrong:number");
      } catch (e:String) {
        trace("catch:string");
      } finally {
        trace("finally:caught");
      }

      try {
        throwNumber();
      } catch (e:String) {
        trace("wrong:string");
      } catch (e:Number) {
        trace("catch:number");
      }
    }
  }
}
