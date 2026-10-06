/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/AccStatMethSubClassMeth.as

package StaticPropertyPackage {

  public class BaseClass {

    public static function echo(s:String): String {
      return s;
    }
  }

  public class AccStatMethSubClassMeth extends BaseClass {

    public function callEcho(s:String): String {
      return echo(s);
    }

    public function callBaseEcho(s:String): String {
      return BaseClass.echo(s);
    }

  }
}

package {
  import cherry.test.Assert;
  import StaticPropertyPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new AccStatMethSubClassMeth();
      Assert.eq( "*** Access the static method via base class ***", 1, 1 );
      Assert.eq( "BaseClass.echo('hello')", "hello", BaseClass.echo("hello") );
      Assert.eq( "*** Access the static method via sub class using unadorned method call ***", 1, 1 );
      Assert.eq( "obj.callEcho('world')", "world", obj.callEcho("world") );
      Assert.eq( "*** Access the static method via sub class using base class method call ***", 1, 1 );
      Assert.eq( "obj.callBaseEcho('here')", "here", obj.callBaseEcho("here") );
    }
  }
}
