/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Super/SuperImplicitlyCalled.as

package SuperImplicitlyCalledPackage {
  public class SuperImplicitlyCalled {
    private static var x : Number = 0
    function SuperImplicitlyCalled() {
      x = x + 1
    }
    public static function howManyObjects() : Number {
      return x
    }
  }
  public class SuperImplicitlyCalled1 extends SuperImplicitlyCalled {
    function SuperImplicitlyCalled1() {
      var x : Number = 0

      x = 42
      super()
    }
  }
  public class SuperImplicitlyCalled2 extends SuperImplicitlyCalled {
    function SuperImplicitlyCalled2() {

    }
  }

  public class SuperImplicitlyCalled3 extends SuperImplicitlyCalled {

  }
}

package {
  import cherry.test.Assert;
  import SuperImplicitlyCalledPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq( "initial counter", 0, SuperImplicitlyCalled.howManyObjects() );
      var explicitCase = new SuperImplicitlyCalled1();
      Assert.eq( "explicit counter", 1, SuperImplicitlyCalled.howManyObjects() );
      var implicitCase = new SuperImplicitlyCalled2();
      Assert.eq( "implicit counter", 2, SuperImplicitlyCalled.howManyObjects() );
      implicitCase = new SuperImplicitlyCalled2();
      Assert.eq( "implicit counter with no constructor defined", 3, SuperImplicitlyCalled.howManyObjects() );
    }
  }
}
