/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/IntExtDefaultOverRideProtected.as

package DefaultClassPackage {
  class DefaultClass {
    var date:Date;

    function DefaultClass() {}

    protected function getDate() : Date { return date; }
    protected function setDate( d:Date ):* { date = d; }

  }

}

package DefaultClassPackage {
  internal class IntExtDefaultOverRideProtectedInner extends DefaultClass {
    public var orSet:Boolean = false;
    public var orGet:Boolean = false;

    override protected function getDate() : Date {
      orGet = true;
      return date;
    }
    override protected function setDate( d:Date ):* {
      orSet = true;
      date = d;
    }

    public function setGetDate( d:Date ) : Date {
      setDate(d);
      return getDate();
    }

  }

  public class IntExtDefaultOverRideProtected extends IntExtDefaultOverRideProtectedInner {}

}

package {
  import cherry.test.Assert;
  import DefaultClassPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var CLASSDEFN = new IntExtDefaultOverRideProtected();
      var d:Date = new Date(0);
      Assert.eq( "CLASSDEFN.orSet", false, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", false, CLASSDEFN.orGet );
      Assert.eq( "CLASSDEFN.setGetDate(d).getFullYear()", d.getFullYear(), CLASSDEFN.setGetDate(d).getFullYear());
      Assert.eq( "CLASSDEFN.orSet", true, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", true, CLASSDEFN.orGet );
    }
  }
}
