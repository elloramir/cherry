/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/NSInterfacefunc.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  namespace English
  namespace French
  interface IPod {
    function playMusic()

    function rewind()

    function forward()

  }
  class MP3Player implements IPod {

    public function playMusic():* {
      return "Dead Souls";
    }
    public function rewind():* {
      return "Monday Paracetamol";
    }
    public function forward():* {
      return "Dead Cities";
    }

  }

  public class Main {
    public function Main() {
      var p = new MP3Player();
      Assert.eq("Public function in interface", "Dead Souls", p.playMusic() );
      Assert.eq("Namespace function in interface", "Dead Cities", p.IPod::forward() );
    }
  }
}
