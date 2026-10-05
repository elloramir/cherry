/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/MultiplePackageDefSame2.as

package foo{

  import bar.*;

  var c = new ClassB();
}

package foo{
  public var a = "This is var b";

  function func2():*{ return "This is func2"; }

  interface IntB{
    function testInt():*;
  }

  public class ClassB {

    function test():*{ return "This is test in ClassB"; }
    public function testInt():* { return "This is testInt in ClassB"; }
  }
}

package {
  import cherry.test.Assert;
  import foo.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq( "access variable in second package from first", "This is var b", a );
    }
  }
}
