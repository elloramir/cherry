/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/QualifiedReferences/NSSingleFunc.as

package ns {
  public namespace Baseball;
  public namespace Basketball;
  public namespace Hockey;

  public class foo {

    Baseball function getTeam():*{
      return "Giants";
    }
    Basketball function getTeam():*{
      return "Kings";
    }
    Hockey function getTeam():*{
      return "Sharks";
    }
  }
}

package {
  import cherry.test.Assert;
  import ns.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var f:foo = new foo();
      Assert.eq( "f.Baseball::getTeam()", "Giants", f.Baseball::getTeam() );
      Assert.eq( "f.Hockey::getTeam()", "Sharks", f.Hockey::getTeam() );
      use namespace Basketball;
      Assert.eq( "use namespace Basketball, f.getTeam()", "Kings", f.getTeam() );
    }
  }
}
