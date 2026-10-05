/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/SuperSameMethod.as

package SuperSameMethod {
  public class BaseClass {
    public function echo() : String { return "echo() from BaseClass"; }
  }
}

package SuperSameMethod {
  public class SuperSameMethod extends BaseClass {
    override public function echo() : String {
      return super.echo() + " override";
    }
  }
}

package {
  import cherry.test.Assert;
  import SuperSameMethod.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new SuperSameMethod();
      Assert.eq( "obj.echo()", "echo() from BaseClass override", obj.echo() );
    }
  }
}
