/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/IntExtInternalOverRidePublic.as

package InternalClassPackage {
  internal class InternalClass {

    var date:Date;

    function InternalClass() {
    }

    public function getDate() : Date { return date; }
    public function setDate( d:Date ):* { date = d; }
  }

}

package InternalClassPackage {
  internal class IntExtInternalOverRidePublicInner extends InternalClass {
    public var orSet:Boolean = false;
    public var orGet:Boolean = false;

    override public function getDate() : Date {
      orGet = true;
      return date;
    }
    override public function setDate( d:Date ):* {
      orSet = true;
      date = d;
    }

    public function setGetDate( d:Date ) : Date {
      setDate(d);
      return getDate();
    }

  }

  public class IntExtInternalOverRidePublic extends IntExtInternalOverRidePublicInner {}

}

package {
  import cherry.test.Assert;
  import InternalClassPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var CLASSDEFN = new IntExtInternalOverRidePublic();
      var d:Date = new Date(0);
      Assert.eq( "CLASSDEFN.orSet", false, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", false, CLASSDEFN.orGet );
      Assert.eq( "CLASSDEFN.setGetDate(d).getFullYear()", d.getFullYear(), CLASSDEFN.setGetDate(d).getFullYear());
      Assert.eq( "CLASSDEFN.orSet", true, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", true, CLASSDEFN.orGet );
    }
  }
}
