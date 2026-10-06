/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/NsAttributeVar.as

package P {

  public namespace nsPublic1
  public namespace nsPublic2
  internal namespace nsInternal1
  internal namespace nsInternal2

  public class Game{

    protected namespace nsProtected1
    protected namespace nsProtected2
    private namespace nsPrivate1
    private namespace nsPrivate2

    nsPublic1 var x:int = 10;
    nsPublic2 var x:String = "team1";
    nsInternal1 var y:int = 10;
    nsInternal2 var y:String = "team1";
    nsPrivate1 var z:int = 10;
    nsPrivate2 var z:String = "team1";
    nsProtected1 var a:int = 10;
    nsProtected2 var a:String = "team1";

    public function accintvar1():*{return nsInternal1::y}
    public function accintvar2():*{return nsInternal2::y}
    public function accprivvar1():*{return nsPrivate1::z}
    public function accprivvar2():*{return nsPrivate2::z}
    public function accprotvar1():*{return nsProtected1::a}
    public function accprotvar2():*{return nsProtected2::a}

  }
}

package {
  import cherry.test.Assert;
  import P.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var game = new Game();
      Assert.eq( "Public Namespace as variable attribute x = 10", 10, game.nsPublic1::x);
      Assert.eq( "Public Namespace as variable attribute x = 'team1'", "team1", game.nsPublic2::x);
      Assert.eq( "Internal Namespace as variable attribute y = 10", 10, game.accintvar1());
      Assert.eq( "Internal Namespace as variable attribute y = 'team1'", "team1", game.accintvar2());
      Assert.eq( "Private Namespace as variable attribute z = 10", 10, game.accprivvar1());
      Assert.eq( "Private Namespace as variable attribute z = 'team1'", "team1", game.accprivvar2());
      Assert.eq( "Protected Namespace as variable attribute a = 10", 10, game.accprotvar1());
      Assert.eq( "Protected Namespace as variable attribute a = 'team1'", "team1", game.accprotvar2());
    }
  }
}
