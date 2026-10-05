/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/OverrideNoParamType.as

package MyPackage {
  public class BaseClass {
    public function echo(s:*) : String {
      return "echo: " + s;
    }
  }
}

package MyPackage {
  public class OverrideNoParamType extends BaseClass {
    override public function echo(s:*) : String {
      return "[override] " + super.echo(s);
    }
  }
}

package {
  import cherry.test.Assert;
  import MyPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var CLASSDEFN = new OverrideNoParamType();
      Assert.eq( "CLASSDEFN.echo('hello')", "[override] echo: hello", CLASSDEFN.echo("hello") );
    }
  }
}
