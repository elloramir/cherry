/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/AccStatPropSubClassStatMeth.as

package StaticPropertyPackage {

  public class BaseClass {
    public static var i:int;
  }

  public class AccStatPropSubClassStatMeth extends BaseClass {

    public static function getInt(): int {
      return i;
    }

    public static function getBaseInt(): int {
      return BaseClass.i;
    }

  }
}

package {
  import cherry.test.Assert;
  import StaticPropertyPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq( "*** Access the static property via base class ***", 1, 1 );
      Assert.eq( "BaseClass.i = 12, BaseClass.i", 12, (BaseClass.i = 12, BaseClass.i) );
      Assert.eq( "*** Access the static property via sub class using unadorned property name ***", 1, 1 );
      Assert.eq( "AccStatPropSubClassStatMeth.getInt()", BaseClass.i, AccStatPropSubClassStatMeth.getInt() );
      Assert.eq( "*** Access the static property via sub class using unadorned property name ***", 1, 1 );
      Assert.eq( "AccStatPropSubClassStatMeth.getBaseInt()", BaseClass.i, AccStatPropSubClassStatMeth.getBaseInt() );
    }
  }
}
