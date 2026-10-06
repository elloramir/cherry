/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/AccStatPropIntermediateSubClassMeth.as

package StaticPropertyPackage {
  public class BaseClass {
    public static var string:String = "static string";

  }

  public class IntermediateClass extends BaseClass {
    public var foo:String = "foo";
  }
  public class AccStatPropIntermediateSubClassMeth extends IntermediateClass {

    public function getString() : String {
      return string;
    }

    public function getBaseString() : String {
      return BaseClass.string;
    }

  }
}

package {
  import cherry.test.Assert;
  import StaticPropertyPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new AccStatPropIntermediateSubClassMeth();
      Assert.eq( "*** Access the static property via base class ***", 1, 1 );
      Assert.eq( "BaseClass.string", "static string", BaseClass.string );
      Assert.eq( "*** Access the static property via sub class using unadorned property name ***", 1, 1 );
      Assert.eq( "obj.getString()", BaseClass.string, obj.getString() );
      Assert.eq( "*** Access the static property via sub class using unadorned property name ***", 1, 1 );
      Assert.eq( "obj.getBaseString()", BaseClass.string, obj.getBaseString() );
    }
  }
}
