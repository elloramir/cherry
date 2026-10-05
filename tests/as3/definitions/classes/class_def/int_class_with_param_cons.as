/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/intClassWithParamCons.as

package testInternalClassWithParamCons{

  internal class intClassWithParamCons{
    private var x:Number;
    private var y:Number;

    public function intClassWithParamCons(a:Number,b:Number){
      x = a;
      y = b;
    }

    public function Add():Number{
      var z = x+y;
      return z;
    }
  }

  public class wrapintClassWithParamCons{

    var intWithParamCons:intClassWithParamCons=new intClassWithParamCons(20,40);

    public function getAdd():*{
      var R = intWithParamCons.Add();
      return R;
    }
  }
}

package {
  import cherry.test.Assert;
  import testInternalClassWithParamCons.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var wrapintWithParamCons:wrapintClassWithParamCons = new wrapintClassWithParamCons();
      Assert.eq("calling public Instance method",60,wrapintWithParamCons.getAdd());
    }
  }
}
