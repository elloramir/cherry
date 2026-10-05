/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/Bug162570.as

package same {
  public class same {
    function same() {}
  }
}

package test {
  public class More {
    function More() {}

    public static var a:int = 0;
    public static function foo(foo:int):void { More.a = foo; }

    public var b:Boolean = false;
    public function bar(bar:Boolean):void { b = bar; }
  }
}

package {
  import cherry.test.Assert;
  import same.*;
  import test.*;
  import cherry.test.Assert;

  dynamic class C {}

  public class Main {
    public function Main() {
      var s:same = new same();
      Assert.eq("s is same", true, (s is same));
      Assert.eq("More.foo(1)", 1, (More.foo(1), More.a));
      var m:More = new More();
      Assert.eq("m.bar(true)", true, (m.bar(true), m.b));
      var bar:More = new More();
      Assert.eq("bar.bar(true)", true, (bar.bar(true), bar.b));
      var b:More = new More();
      Assert.eq("b.bar(true)", true, (b.bar(true), b.b));
      var c:C = new C();
      c.a = false;
      c.b = function (b:Boolean):void { c.a = b; }
      Assert.eq("c.b(true)", true, (c.b(true), c.a));
    }
  }
}
