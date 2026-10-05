/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/DynamicClassProp.as

package DynamicClassPropPackage {

  public dynamic class DynamicClassProp {

    var array:Array;

    private var privDate:Date;

    public var pubBoolean:Boolean;

    static var statFunction:Function;

    private static var privStatString:String;

    public static var pubStatObject:Object;

    internal var finNumber:Number;

    public var pubFinArray:Array;

    internal static var finStatNumber:Number;

    function getArray() : Array { return array; }
    function setArray( a:Array ):* { array = a; }

    public function testGetSetArray(a:Array) : Array {
      setArray(a);
      return getArray();
    }

    private function getPrivDate() : Date { return privDate; }
    private function setPrivDate( d:Date ):* { privDate = d; }

    public function testGetSetPrivDate(d:Date) : Date {
      setPrivDate(d);
      return getPrivDate();
    }

    public function setPubBoolean( b:Boolean ):* { pubBoolean = b; }
    public function getPubBoolean() : Boolean { return pubBoolean; }

    static function setStatFunction(f:Function):* { statFunction = f; }
    static function getStatFunction():* { return statFunction; }

    public function testGetSetStatFunction(f:Function) : Function {
      setStatFunction(f);
      return getStatFunction();
    }

    private static function setPrivStatString(s:String):* { privStatString = s; }
    private static function getPrivStatString():* { return privStatString; }

    public function testGetSetPrivStatString(s:String) : String {
      setPrivStatString(s);
      return getPrivStatString();
    }

    public static function setPubStatObject(o:Object):* { pubStatObject = o; }
    public static function getPubStatObject():* { return pubStatObject; }

    final function setFinNumber(n:Number):* { finNumber = n; }
    final function getFinNumber():* { return finNumber; }

    public function testGetSetFinNumber(n:Number) : Number {
      setFinNumber(n);
      return getFinNumber();
    }

    public final function setPubFinArray(a:Array):* { pubFinArray = a; }
    public final function getPubFinArray():* { return pubFinArray; }

  }

}

package {
  import cherry.test.Assert;
  import DynamicClassPropPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var Obj = new DynamicClassProp();
      var arr = new Array(1,2,3);
      var d = new Date(0);
      var str = "Test";
      var ob = new Object();
      Obj.prop1 = 100;
      Obj.prop2 = "Test";
      Obj.prop3 = true;
      Obj.prop4 = arr;
      Obj.prop5 = d;
      Obj.prop6 = ob;
      Assert.eq( "*** Access property of type Number ***", 1, 1 );
      Assert.eq( "Obj.prop1", 100, Obj.prop1 );
      Assert.eq( "*** Access property of type String ***", 1, 1 );
      Assert.eq( "Obj.prop2", "Test", Obj.prop2 );
      Assert.eq( "*** Access property of type Boolean ***", 1, 1 );
      Assert.eq( "Obj.prop3", true, Obj.prop3 );
      Assert.eq( "*** Access property of type Array ***", 1, 1 );
      Assert.eq( "Obj.prop4", arr, Obj.prop4 );
      Assert.eq( "*** Access property of type Date ***", 1, 1 );
      Assert.eq( "Obj.prop5", d, Obj.prop5 );
      Assert.eq( "*** Access property of type Object ***", 1, 1 );
      Assert.eq( "Obj.prop6", ob, Obj.prop6 );
    }
  }
}
