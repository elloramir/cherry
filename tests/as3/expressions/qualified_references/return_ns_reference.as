/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/QualifiedReferences/ReturnNSReference.as

package ns {

  namespace Baseball;
  namespace Basketball;
  namespace Hockey;

  public class foo {

    Baseball var teamName = "Giants";
    Basketball var teamName = "Kings";
    Hockey var teamName = "Sharks";

    public function getTeam1():*{
      return Baseball::teamName;
    }

    public function getTeam2():*{
      return Basketball::teamName;
    }

    public function getTeam3():*{
      return Hockey::teamName;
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
      Assert.eq( "function getTeam1():*{return Baseball::teamName}", "Giants", f.getTeam1() );
      Assert.eq( "function getTeam2():*{return Basketball::teamName}", "Kings", f.getTeam2() );
      Assert.eq( "function getTeam3():*{return Hockey::teamName}", "Sharks", f.getTeam3() );
    }
  }
}
