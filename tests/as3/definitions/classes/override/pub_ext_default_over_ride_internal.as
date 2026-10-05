/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/PubExtDefaultOverRideInternal.as

package DefaultClassPackage {
  class DefaultClass {
    internal var array:Array;
    internal var boolean:Boolean;
    internal var date:Date;
    internal var myFunction:Function;
    internal var math:Math;
    internal var number:Number;
    internal var object:Object;
    internal var string:String;

    function DefaultClass() {}

    internal function getArray() : Array { return array; }
    internal function getBoolean() : Boolean { return boolean; }
    internal function getDate() : Date { return date; }
    internal function getFunction() : Function { return myFunction; }
    internal function getMath() : Math { return math; }
    internal function getNumber() : Number { return number; }
    internal function getObject() : Object { return object; }
    internal function getString() : String { return string; }

    internal function setArray( a:Array ):* { array = a; }
    internal function setBoolean( b:Boolean ):* { boolean = b; }
    internal function setDate( d:Date ):* { date = d; }
    internal function setFunction( f:Function ):* { myFunction = f; }
    internal function setMath( m:Math ):* { math = m; }
    internal function setNumber( n:Number ):* { number = n; }
    internal function setObject( o:Object ):* { object = o; }
    internal function setString( s:String ):* { string = s; }

  }

}

package DefaultClassPackage {

  import DefaultClassPackage.*;

  public class PubExtDefaultOverRideInternal extends DefaultClass {

    public var orSet = false;
    public var orGet = false;

    override internal function getBoolean(): Boolean {
      orGet = true;
      return this.boolean;
    }

    override internal function setBoolean( b:Boolean ):* {
      orSet = true;
      this.boolean = b;
    }

    public function setGetBoolean(b:Boolean):Boolean {
      this.setBoolean(b);
      return this.getBoolean();
    }
  }
}

package {
  import cherry.test.Assert;
  import DefaultClassPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var CLASSDEFN = new PubExtDefaultOverRideInternal();
      var booleanValue:Boolean = true;
      Assert.eq( "CLASSDEFN.orSet", false, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", false, CLASSDEFN.orGet );
      Assert.eq( "CLASSDEFN.setGetBoolean(booleanValue)", booleanValue, CLASSDEFN.setGetBoolean(booleanValue));
      Assert.eq( "CLASSDEFN.orSet", true, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", true, CLASSDEFN.orGet );
    }
  }
}
