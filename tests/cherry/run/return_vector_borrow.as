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
  public class O {
    public var v:int;
    public var x:Number;
    public var y:Number;
    public var owner:Container;
    public var idx:int;

    public function O(val:int) {
      v = val;
      x = val * 1.5;
      y = val * 2.5;
      owner = null;
      idx = 0;
    }

    public function bump():void {
      var temp:int = this.v;
      owner.cs[idx] = new O(temp + 1000);
      temp = this.v;
      if (temp != v) throw new Error("bump: value changed");
    }
  }

  public class Container {
    public var cs:Vector.<O>;

    public function Container() {
      cs = new Vector.<O>();
    }
  }

  public class Main {
    public function Main() {
      var container:Container = new Container();

      for (var i:int = 0; i < 300; i++) {
        var obj:O = new O(i + 1);
        obj.owner = container;
        obj.idx = i;
        container.cs.push(obj);
      }

      var pairCount:int = 0;
      for (var i:int = 0; i < 300; i++) {
        for (var j:int = i + 1; j < 300; j++) {
          var dx:Number = container.cs[i].x - container.cs[j].x;
          var dy:Number = container.cs[i].y - container.cs[j].y;
          var dist2:Number = dx * dx + dy * dy;
          if (dist2 < 4) {
            pairCount++;
          }
        }
      }

      if (pairCount != 0) throw new Error("pairCount mismatch: expected 0");

      for (var i:int = 0; i < 100; i++) {
        container.cs[i].bump();
      }

      for (var i:int = 0; i < 300; i++) {
        container.cs[i].v = container.cs[i].v + 1;
      }

      var checksum:int = 0;
      for (var i:int = 0; i < 100; i++) {
        checksum += container.cs[i].v;
      }

      for (var i:int = 100; i < 300; i++) {
        checksum += container.cs[i].v;
      }

      var expectedChecksum:int = 0;
      for (var i:int = 0; i < 100; i++) {
        expectedChecksum += (i + 1) + 1000 + 1;
      }
      for (var i:int = 100; i < 300; i++) {
        expectedChecksum += (i + 1) + 1;
      }

      if (checksum != expectedChecksum) throw new Error("checksum mismatch");

      trace("ok");
    }
  }
}
