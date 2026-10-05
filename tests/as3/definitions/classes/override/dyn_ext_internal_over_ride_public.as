/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/DynExtInternalOverRidePublic.as

package InternalClassPackage {
  class InternalClass {
    internal var array:Array;
    internal var boolean:Boolean;
    internal var date:Date;
    internal var myFunction:Function;
    internal var math:Math;
    internal var number:Number;
    internal var object:Object;
    internal var string:String;

    function InternalClass() {}

    public function getArray() : Array { return array; }
    public function getBoolean() : Boolean { return boolean; }
    public function getDate() : Date { return date; }
    public function getFunction() : Function { return myFunction; }
    public function getMath() : Math { return math; }
    public function getNumber() : Number { return number; }
    public function getObject() : Object { return object; }
    public function getString() : String { return string; }

    public function setArray( a:Array ):* { array = a; }
    public function setBoolean( b:Boolean ):* { boolean = b; }
    public function setDate( d:Date ):* { date = d; }
    public function setFunction( f:Function ):* { myFunction = f; }
    public function setMath( m:Math ):* { math = m; }
    public function setNumber( n:Number ):* { number = n; }
    public function setObject( o:Object ):* { object = o; }
    public function setString( s:String ):* { string = s; }

  }

}

package InternalClassPackage {

  import InternalClassPackage.*;

  dynamic class DynExtInternalOverRidePublicInner extends InternalClass {

    public var orSet = false;
    public var orGet = false;

    override public function getBoolean(): Boolean {
      orGet = true;
      return this.boolean;
    }

    override public function setBoolean( b:Boolean ):* {
      orSet = true;
      this.boolean = b;
    }

  }
  public class DynExtInternalOverRidePublic extends DynExtInternalOverRidePublicInner {}

}

package {
  import cherry.test.Assert;
  import InternalClassPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var CLASSDEFN = new DynExtInternalOverRidePublic();
      var booleanValue:Boolean = true;
      Assert.eq( "CLASSDEFN.setBoolean( booleanValue ); CLASSDEFN.getBoolean()", booleanValue, ( CLASSDEFN.setBoolean( booleanValue ), CLASSDEFN.getBoolean() ) );
      Assert.eq( "CLASSDEFN.orSet", true, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", true, CLASSDEFN.orGet );
    }
  }
}
