/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/SuperDifferentNamespace.as

package SuperDifferentNamespace {
  public namespace ns1;
  public namespace ns2;

  public class BaseClass {
    ns1 function echo() : String { return "echo() from BaseClass.ns1"; }

    ns2 function echo() : String { return "echo() from BaseClass.ns2"; }
  }
}

package SuperDifferentNamespace {
  public class SuperDifferentNamespace extends BaseClass {

    override ns1 function echo() : String {
      return super.ns2::echo() + " override";
    }

  }
}

package {
  import cherry.test.Assert;
  import SuperDifferentNamespace.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new SuperDifferentNamespace();
      use namespace ns1;
      Assert.eq( "obj.echo()", "echo() from BaseClass.ns2 override", obj.echo() );
    }
  }
}
