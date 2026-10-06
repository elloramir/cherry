/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/AccNSStatMethSubClassMeth.as

package StaticPropertyPackage {

  public namespace ns1;

  public class BaseClass {
    ns1 static function echo( s:String ) : String {
      return s;
    }
  }

  public class AccNSStatPropSubClassMeth extends BaseClass {
    public function callEcho( s:String ) : String {
      return ns1::echo(s);
    }

    public function callBaseEcho( s:String ) : String {
      return BaseClass.ns1::echo(s);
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
      Assert.eq( "*** Access the static method via base class ***", 1, 1 );
      Assert.eq( "BaseClass.ns1::echo('hello')", "hello", BaseClass.ns1::echo("hello") );
      Assert.eq( "*** Access the static method via sub class using unadorned method name ***", 1, 1 );
      Assert.eq( "obj.callEcho('world')", "world", obj.callEcho("world") );
      Assert.eq( "*** Access the static method via sub class using adorned method name ***", 1, 1 );
      Assert.eq( "obj.callBaseEcho('elvis')", "elvis", obj.callBaseEcho("elvis") );
    }
  }
}
