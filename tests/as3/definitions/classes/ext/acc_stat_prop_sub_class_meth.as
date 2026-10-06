/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/AccStatPropSubClassMeth.as

package StaticPropertyPackage {

  public class BaseClass {
    static public var boolean:Boolean = true;
    static public var date:Date = new Date(0);
  }

  public class AccStatPropSubClassMeth extends BaseClass {

    public function getBoolean() : Boolean {
      return boolean;
    }

    public function getBaseDate() : Date {
      return BaseClass.date;
    }
  }
}

package {
  import cherry.test.Assert;
  import StaticPropertyPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new AccStatPropSubClassMeth();
      Assert.eq( "*** Access the static property via base class ***", 1, 1 );
      Assert.eq( "BaseClass.boolean", true, BaseClass.boolean );
      Assert.eq( "*** Access the static property via sub class using unadorned property name ***", 1, 1 );
      Assert.eq( "obj.getBoolean()", BaseClass.boolean, obj.getBoolean() );
      Assert.eq( "*** Access the static property via sub class using unadorned property name ***", 1, 1 );
      Assert.eq( "obj.getBaseDate()", BaseClass.date.getFullYear(), obj.getBaseDate().getFullYear() );
    }
  }
}
