/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/AccNSStatPropSubClassMeth.as

package StaticPropertyPackage {

  public namespace ns1;

  public class BaseClass {
    ns1 static var i:int;
  }

  public class AccNSStatPropSubClassMeth extends BaseClass {

    public function getInt(): int {
      return ns1::i;
    }

    public function getBaseInt(): int {
      return BaseClass.ns1::i;
    }

  }
}

package {
  import cherry.test.Assert;
  import StaticPropertyPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new AccNSStatPropSubClassMeth();
      Assert.eq( "*** Access the static property via base class ***", 1, 1 );
      Assert.eq( "BaseClass.ns1::i = 12, BaseClass.ns1::i", 12, (BaseClass.ns1::i = 12, BaseClass.ns1::i) );
      Assert.eq( "*** Access the static property via sub class using unadorned property name ***", 1, 1 );
      Assert.eq( "obj.getInt()", BaseClass.ns1::i, obj.getInt() );
      Assert.eq( "*** Access the static property via sub class using unadorned property name ***", 1, 1 );
      Assert.eq( "obj.getBaseInt()", BaseClass.ns1::i, obj.getBaseInt() );
    }
  }
}
