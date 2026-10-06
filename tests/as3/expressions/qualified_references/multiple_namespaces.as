/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/QualifiedReferences/MultipleNamespaces.as

package poo {
  public namespace Baseball;
  public namespace Football;
  public namespace Basketball;
  public namespace Hockey;

  public class foo {
    public var teamName = "Macromedia";
    Baseball var teamName = "Giants";
    Baseball var teamColor = "green";
    Football var teamName = "Chargers";
    Basketball var teamName = "Kings";
    Hockey var teamName = "Sharks";
    Hockey var teamColor = "yellow";
  }
}

package {
  import cherry.test.Assert;
  import poo.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var f:foo = new foo();
      Assert.eq( "f.teamName = 'Macromedia'", "Macromedia", f.teamName );
      Assert.eq( "f.public::teamName = 'Macromedia'", "Macromedia", f.public::teamName );
      Assert.eq( "f.Baseball::teamName = 'Giants'", "Giants", f.Baseball::teamName );
      Assert.eq( "f.Football::teamName = 'Chargers'", "Chargers", f.Football::teamName );
      Assert.eq( "f.Basketball::teamName = 'Kings'", "Kings", f.Basketball::teamName );
      Assert.eq( "f.Hockey::teamName = 'Sharks'", "Sharks", f.Hockey::teamName );
      Assert.eq( "f.Hockey::teamColor = 'yellow'", "yellow", f.Hockey::teamColor );
    }
  }
}
