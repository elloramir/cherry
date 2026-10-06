/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/GetSetSameName.as

package GetSetSameName {

  public class GetSetSame {

    private var _x:Array = [1,2,3];

    public function get GetSetSameName():Array {
      return _x;
    }
    public function set GetSetSameName( a:Array ) {
      _x=a;
    }

  }

}

package GetSetSameName {

  public class GetSetSameName {

    private static var _x:Array = [1,2,3];

    public static function get x():Array {
      return _x;
    }
    public static function set x( a:Array ) {
      _x=a;
    }

  }

}

package GetSetSameName {

  public class GetSetSameNameArg

  {
    var _e = 4;
    public function get e():* { return _e}
    public function set e(e:*) { _e = e;}

  }

}

package {
  import cherry.test.Assert;
  import GetSetSameName.*;
  import cherry.test.Assert;

  var result:*;
  var ff:*;

  public class Main {
    public function Main() {
      var g = new GetSetSameNameArg();
      Assert.eq("Calling getter of same name as argument", 4, g.e);
      Assert.eq("Calling setter of same name as argument", 5, (g.e = 5, g.e));
      var h = new GetSetSame();
      try {
        result = h.GetSetSameName.toString();
      } catch (e1) {
        result = "exception";

      }
      Assert.eq("Calling getter of same name as package", "1,2,3", result);
      try {
        h.GetSetSameName = [7,8,9];

        result = h.GetSetSameName.toString();
      } catch (e2) {
        result = "exception";

      }
      Assert.eq("Calling setter of same name as package", "7,8,9", result);
      try {
        ff = GetSetSameName.GetSetSameName.x.toString();

      } catch (e3) {
        ff = "exception";
      }
      Assert.eq("Calling static getter in matching package/class", "1,2,3", GetSetSameName.GetSetSameName.x.toString());
      try {
        GetSetSameName.GetSetSameName.x = [4,5,6];
        ff = GetSetSameName.GetSetSameName.x.toString();
      } catch (e4) {
        ff = "exception";
      }
      Assert.eq("Calling static setter in matching package/class", "4,5,6", ff);
    }
  }
}
