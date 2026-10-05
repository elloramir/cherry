/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/IntExtPublicOverRideInternal.as

package PublicClassPackage {
  public class PublicClass {

    var date:Date;

    function PublicClass() {
    }

    internal function getDate() : Date { return date; }
    internal function setDate( d:Date ):* { date = d; }
  }

}

package PublicClassPackage {
  internal class IntExtPublicOverRideInternalInner extends PublicClass {
    public var orSet:Boolean = false;
    public var orGet:Boolean = false;

    override internal function getDate() : Date {
      orGet = true;
      return date;
    }
    override internal function setDate( d:Date ):* {
      orSet = true;
      date = d;
    }

    public function setGetDate( d:Date ) : Date {
      setDate(d);
      return getDate();
    }

  }

  public class IntExtPublicOverRideInternal extends IntExtPublicOverRideInternalInner {}

}

package {
  import cherry.test.Assert;
  import PublicClassPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var CLASSDEFN = new IntExtPublicOverRideInternal();
      var d:Date = new Date(0);
      Assert.eq( "CLASSDEFN.orSet", false, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", false, CLASSDEFN.orGet );
      Assert.eq( "CLASSDEFN.setGetDate(d).getFullYear()", d.getFullYear(), CLASSDEFN.setGetDate(d).getFullYear());
      Assert.eq( "CLASSDEFN.orSet", true, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", true, CLASSDEFN.orGet );
    }
  }
}
