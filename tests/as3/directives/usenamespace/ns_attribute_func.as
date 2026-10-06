/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/NsAttributeFunc.as

package P {

  public namespace nsPublic

  internal namespace nsInternal

  public class Game{

    protected namespace nsProtected
    private namespace nsPrivate
    nsPublic function whoplay():*{return "Steve"}
    nsPrivate function whoplay():*{return "Joe"}
    nsInternal function whoplay():*{return "Luis"}
    nsProtected function whoplay():*{return "Peter"}

    public function accprivwhoplay():*{return nsPrivate::whoplay()}
    public function accintwhoplay():*{return nsInternal::whoplay()}
    public function accprotwhoplay():*{return nsProtected::whoplay()}

  }
}

package {
  import cherry.test.Assert;
  import P.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var game = new Game();
      Assert.eq( "(Public Namespace function) Who is going to play = 'Steve'", "Steve", game.nsPublic::whoplay());
      Assert.eq( "(Private Namespace function) Who is going to play = 'Joe'", "Joe", game.accprivwhoplay());
      Assert.eq( "(Internal Namespace function) Who is going to play = 'Luis'", "Luis", game.accintwhoplay());
      Assert.eq( "(Protected Namespace function) Who is going to play = 'Peter'", "Peter", game.accprotwhoplay());
    }
  }
}
