/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/OverrideGetterSetter.as

package GetterSetter {

  public class BaseClass {
    private var _string:String;

    public function get string() : String { return _string; }
    public function set string( s:String ) { _string=s; }

  }

}

package GetterSetter {

  public class OverrideGetterSetter extends BaseClass {
    public var orGet:Boolean = false;
    public var orSet:Boolean = false;

    override public function get string() : String {
      orGet = true;
      return super.string;
    }

    override public function set string( s:String ) {
      orSet = true;
      super.string = s;
    }

  }

}

package {
  import cherry.test.Assert;
  import GetterSetter.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var CLASSDEFN = new OverrideGetterSetter();
      Assert.eq( "OverrideGetterSetter.string = 'new value'", "new value", (CLASSDEFN.string = "new value", CLASSDEFN.string) );
      Assert.eq( "CLASSDEFN.orSet", true, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", true, CLASSDEFN.orGet );
    }
  }
}
