/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/SuperSameNamespace.as

package SuperSameNamespace {
  public namespace ns1;

  public class BaseClass {
    ns1 function echo() : String { return "echo() from BaseClass"; }
  }
}

package SuperSameNamespace {
  public class SuperSameNamespace extends BaseClass {
    override ns1 function echo() : String {
      return super.ns1::echo() + " override";
    }
  }
}

package {
  import cherry.test.Assert;
  import SuperSameNamespace.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new SuperSameNamespace();
      use namespace ns1;
      Assert.eq( "obj.echo()", "echo() from BaseClass override", obj.echo() );
    }
  }
}
