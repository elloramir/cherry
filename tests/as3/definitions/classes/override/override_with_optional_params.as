/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/OverrideWithOptionalParams.as

package OptionalParams {

  public class BaseClass {
    public var i:int;
    public var s:String;

    public function setInt( input:int = 0 ):* {
      i = input;
    }

    public function setString( string:String = "default" ):* {
      s = string;
    }

    public function setAll( input:int = 0, string:String = "default" ):* {
      i = input;
      s = string;
    }

  }

}

package OptionalParams {

  public class OverrideWithOptionalParams extends BaseClass {

    override public function setInt( input:int = 1 ):* {
      i = input;
    }

    override public function setString( string:String = "override" ):* {
      s = string;
    }

    override public function setAll( input:int = 1, string:String = "override" ):* {
      i = input;
      s = string;
    }

  }

}

package {
  import cherry.test.Assert;
  import OptionalParams.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var base = new BaseClass();
      var obj = new OverrideWithOptionalParams();
      Assert.eq( "base.setInt(), base.i", 0, ( base.setInt(), base.i ) );
      Assert.eq( "base.setInt(3), base.i", 3, ( base.setInt(3), base.i ) );
      Assert.eq( "base.setString(), base.s", "default", ( base.setString(), base.s ) );
      Assert.eq( "base.setString('here'), base.s", "here", ( base.setString("here"), base.s ) );
      Assert.eq( "base.setAll(), base.i base.s", "0default", ( base.setAll(), (base.i + base.s) ) );
      Assert.eq( "base.setAll(6, 'here'), base.i base.s", "6here", ( base.setAll(6, "here"), (base.i + base.s) ) );
      Assert.eq( "obj.setInt(), obj.i", 1, ( obj.setInt(), obj.i ) );
      Assert.eq( "obj.setInt(3), obj.i", 3, ( obj.setInt(3), obj.i ) );
      Assert.eq( "obj.setString(), obj.s", "override", ( obj.setString(), obj.s ) );
      Assert.eq( "obj.setString('here'), obj.s", "here", ( obj.setString("here"), obj.s ) );
      Assert.eq( "obj.setAll(), obj.i obj.s", "1override", ( obj.setAll(), (obj.i + obj.s) ) );
      Assert.eq( "obj.setAll(6, 'here'), obj.i obj.s", "6here", ( obj.setAll(6, "here"), (obj.i + obj.s) ) );
    }
  }
}
