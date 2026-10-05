/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/ExtPublicOverRideProtected.as

package PublicClassPackage {

  public class PublicClass {

    var array:Array;
    var boolean:Boolean;
    var date:Date;
    var myFunction:Function;
    var math:Math;
    var number:Number;
    var object:Object;
    var string:String;

    function PublicClass() {
    }

    protected function getArray() : Array { return array; }
    protected function getBoolean() : Boolean { return boolean; }
    protected function getDate() : Date { return date; }
    protected function getFunction() : Function { return myFunction; }
    protected function getMath() : Math { return math; }
    protected function getNumber() : Number { return number; }
    protected function getObject() : Object { return object; }
    protected function getString() : String { return string; }

    protected function setArray( a:Array ):* { array = a; }
    protected function setBoolean( b:Boolean ):* { boolean = b; }
    protected function setDate( d:Date ):* { date = d; }
    protected function setFunction( f:Function ):* { myFunction = f; }
    protected function setMath( m:Math ):* { math = m; }
    protected function setNumber( n:Number ):* { number = n; }
    protected function setObject( o:Object ):* { object = o; }
    protected function setString( s:String ):* { string = s; }

  }
}

package PublicClassPackage {

  import PublicClassPackage.*;

  class ExtPublicOverRideProtectedInner extends PublicClass {

    public var orSet = false;
    public var orGet = false;

    override protected function setBoolean( b:Boolean ):* {
      orSet = true;
      this.boolean = b;
    }

    override protected function getBoolean() : Boolean {
      orGet = true;
      return this.boolean;
    }

    public function setGetBoolean(b:Boolean):Boolean {
      this.setBoolean(b);
      return this.getBoolean();
    }

  }

  public class ExtPublicOverRideProtected extends ExtPublicOverRideProtectedInner {}

}

package {
  import cherry.test.Assert;
  import PublicClassPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var CLASSDEFN = new ExtPublicOverRideProtected();
      var booleanValue:Boolean = true;
      Assert.eq( "CLASSDEFN.setGetBoolean(booleanValue)", booleanValue, CLASSDEFN.setGetBoolean(booleanValue));
      Assert.eq( "CLASSDEFN.orSet", true, CLASSDEFN.orSet );
      Assert.eq( "CLASSDEFN.orGet", true, CLASSDEFN.orGet );
    }
  }
}
