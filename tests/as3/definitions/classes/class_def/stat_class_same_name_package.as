/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/StatClassSameNamePackage.as

package StatClassSameNamePackage {
  public class StatClassSameNamePackage {
    public static var aStatic : String  = "x.x.a";
    public static function fStatic() : String {
      return "x.x.f()";
    }
  }
}

package {
  import cherry.test.Assert;
  import StatClassSameNamePackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq( "Access static property via package/class with same name", "x.x.a", StatClassSameNamePackage.StatClassSameNamePackage.aStatic );
      Assert.eq( "Call static method via package/class with same name", "x.x.f()", StatClassSameNamePackage.StatClassSameNamePackage.fStatic() );
    }
  }
}
