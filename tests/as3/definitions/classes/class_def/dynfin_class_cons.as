/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/dynfinClassCons.as

package testdynfinalClassCons{

  dynamic public final class dynfinClassCons{
    private var x:Number = 20;
    private var y:Number = 40;
    public function dynfinClassCons(){
    }

    public function Add():*{
      var z = x+y;
      return z;
    }
  }
}

package {
  import cherry.test.Assert;
  import testdynfinalClassCons.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var deffinCons:dynfinClassCons = new dynfinClassCons();
      Assert.eq("calling public Instance method",60,deffinCons.Add());
    }
  }
}
