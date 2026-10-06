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
    public var w:Number;
    public var next:O;
    public function O(val:int) {
      v = val;
      w = val * 2.5;
      next = null;
    }
    public function getV():int {
      return v;
    }
    public function get fieldV():int {
      return v;
    }
  }

  public class Container {
    public var items:Vector.<O>;
    public function Container() {
      items = new Vector.<O>();
    }
  }

  public function returnParam(o:O):O {
    return o;
  }

  public function returnThisField(obj:O):O {
    var o:O = new O(1);
    o.next = obj;
    return o.next;
  }

  public function returnVectorElement(v:Vector.<O>, i:int):O {
    return v[i];
  }

  public function returnArrayElement(a:Array, i:int):O {
    return a[i];
  }

  public function returnObjectProperty(obj:Object, key:String):O {
    return obj[key];
  }

  public function returnFunctionResult(o:O):O {
    return returnParam(o);
  }

  public function returnLocalVar():O {
    var o:O = new O(42);
    return o;
  }

  public function returnNewObject():O {
    return new O(99);
  }

  public function returnConditional(cond:Boolean, a:O, b:O):O {
    return cond ? a : b;
  }

  public function returnTryFinally():O {
    var o:O = new O(55);
    try {
      return o;
    } finally {
    }
  }

  public class Main {
    public function Main() {
      var checksum:Number = 0;
      var garbage:Vector.<O> = new Vector.<O>();

      var obj:O = new O(100);

      for (var i:int = 0; i < 50000; i++) {
        var result:O = returnParam(obj);
        if (result.v != 100) throw new Error("returnParam failed");
        checksum += result.v;

        garbage = new Vector.<O>();
        for (var g:int = 0; g < 100; g++) {
          garbage.push(new O(i));
        }
      }

      var vec:Vector.<O> = new Vector.<O>();
      vec.push(new O(200));
      checksum = 0;
      for (var i:int = 0; i < 50000; i++) {
        var result:O = returnVectorElement(vec, 0);
        if (result.v != 200) throw new Error("returnVectorElement failed");
        checksum += result.v;

        garbage = new Vector.<O>();
        for (var g:int = 0; g < 100; g++) {
          garbage.push(new O(i));
        }
      }

      var arr:Array = [new O(300)];
      checksum = 0;
      for (var i:int = 0; i < 50000; i++) {
        var result:O = returnArrayElement(arr, 0);
        if (result.v != 300) throw new Error("returnArrayElement failed");
        checksum += result.v;

        garbage = new Vector.<O>();
        for (var g:int = 0; g < 100; g++) {
          garbage.push(new O(i));
        }
      }

      var dict:Object = { key: new O(400) };
      checksum = 0;
      for (var i:int = 0; i < 50000; i++) {
        var result:O = returnObjectProperty(dict, "key");
        if (result.v != 400) throw new Error("returnObjectProperty failed");
        checksum += result.v;

        garbage = new Vector.<O>();
        for (var g:int = 0; g < 100; g++) {
          garbage.push(new O(i));
        }
      }

      var chained:O = new O(500);
      checksum = 0;
      for (var i:int = 0; i < 50000; i++) {
        var result:O = returnFunctionResult(chained);
        if (result.v != 500) throw new Error("returnFunctionResult failed");
        checksum += result.v;

        garbage = new Vector.<O>();
        for (var g:int = 0; g < 100; g++) {
          garbage.push(new O(i));
        }
      }

      checksum = 0;
      for (var i:int = 0; i < 50000; i++) {
        var result:O = returnLocalVar();
        if (result.v != 42) throw new Error("returnLocalVar failed");
        checksum += result.v;

        garbage = new Vector.<O>();
        for (var g:int = 0; g < 100; g++) {
          garbage.push(new O(i));
        }
      }

      checksum = 0;
      for (var i:int = 0; i < 50000; i++) {
        var result:O = returnNewObject();
        if (result.v != 99) throw new Error("returnNewObject failed");
        checksum += result.v;

        garbage = new Vector.<O>();
        for (var g:int = 0; g < 100; g++) {
          garbage.push(new O(i));
        }
      }

      var a:O = new O(600);
      var b:O = new O(700);
      checksum = 0;
      for (var i:int = 0; i < 50000; i++) {
        var result:O = returnConditional(true, a, b);
        if (result.v != 600) throw new Error("returnConditional(true) failed");
        checksum += result.v;

        garbage = new Vector.<O>();
        for (var g:int = 0; g < 100; g++) {
          garbage.push(new O(i));
        }
      }

      checksum = 0;
      for (var i:int = 0; i < 50000; i++) {
        var result:O = returnTryFinally();
        if (result.v != 55) throw new Error("returnTryFinally failed");
        checksum += result.v;

        garbage = new Vector.<O>();
        for (var g:int = 0; g < 100; g++) {
          garbage.push(new O(i));
        }
      }

      var vecForDrop:Vector.<O> = new Vector.<O>();
      vecForDrop.push(new O(800));
      var x:O = returnVectorElement(vecForDrop, 0);
      vecForDrop = null;
      garbage = new Vector.<O>();
      for (var g:int = 0; g < 100; g++) {
        garbage.push(new O(g));
      }
      if (x.v != 800) throw new Error("returnVectorElement after container drop failed");

      trace("ok");
    }
  }
}
