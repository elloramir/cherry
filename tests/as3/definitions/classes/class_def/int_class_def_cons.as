/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/intClassDefCons.as

package testInternalClassDefCons{

  internal class intClassDefCons{
    private var x:Number = 20;
    private var y:Number = 40;

    public function Add():*{
      var z = x+y;
      return z;
    }
  }

  public class wrapintClassDefCons{
    var intDefCons:intClassDefCons=new intClassDefCons();

    public function getAdd():*{
      var R = intDefCons.Add();
      return R;
    }
  }
}

package {
  import cherry.test.Assert;
  import testInternalClassDefCons.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var wrapintDefCons:wrapintClassDefCons = new wrapintClassDefCons();
      Assert.eq("calling public Instance method",60,wrapintDefCons.getAdd());
    }
  }
}
