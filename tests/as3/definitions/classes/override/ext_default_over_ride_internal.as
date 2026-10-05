/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/ExtDefaultOverRideInternal.as

package DefaultClass {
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

package DefaultClass {

  import DefaultClass.*;

  class ExtDefaultOverRideInternalInner extends DefaultClass {

    override internal function setArray( a:Array ):* {
      array = ["override","worked"];
      array.push(a);
    }

    override internal function getArray() : Array{
      return array;
    }

    public function setGetArray(arr:Array) : Array {
      setArray(arr);
      return getArray();
    }

  }

  public class ExtDefaultOverRideInternal extends ExtDefaultOverRideInternalInner {}

}

package {
  import cherry.test.Assert;
  import DefaultClass.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var CLASSDEFN = new ExtDefaultOverRideInternal();
      Assert.eq( "*** Default Methods and Default properites ***", 1, 1 );
      Assert.eq( "CLASSDEFN.setGetArray([test])", ["override","worked","test"].toString(), ( CLASSDEFN.setGetArray(["test"]).toString()) );
    }
  }
}
