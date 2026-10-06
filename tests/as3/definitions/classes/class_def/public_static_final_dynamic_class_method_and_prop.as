/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/PublicStaticFinalDynamicClassMethodAndProp.as

package PublicStaticFinalDynamicClassMethodAndProp {

  public class AccPubStatFinDynClassMAndP {

    var array:Array;

    private var privDate:Date;

    public var pubBoolean:Boolean;

    static var statFunction:Function;

    private static var privStatString:String;

    public static var pubStatObject:Object;

    var finNumber:Number;

    public var pubFinArray:Array;

    static var finStatNumber:Number;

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
  import PublicStaticFinalDynamicClassMethodAndProp.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var arr = new Array(1,2,3);
      var Obj = new AccPubStatFinDynClassMAndP();
      var d = new Date(0);
      var f = new Function();
      var str = "Test";
      var ob = new Object();
      Assert.eq( "*** Access default method of a class ***", 1, 1 );
      Assert.eq( "Obj.setArray(arr), Obj.getArray()", arr, Obj.testGetSetArray(arr) );
      Assert.eq( "*** Access private method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPrivDate(date), Obj.getPrivDate()", d.getFullYear(), Obj.testGetSetPrivDate(d).getFullYear() );
      Assert.eq( "*** Access public method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPubBoolean(b), Obj.getPubBoolean()", true, (Obj.setPubBoolean(true), Obj.getPubBoolean()) );
      Assert.eq( "*** Access static method of a class ***", 1, 1 );
      Assert.eq( "Obj.setStatFunction(f), Obj.getStatFunction()", f, Obj.testGetSetStatFunction(f) );
      Assert.eq( "*** Access private static method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPrivStatString(s), Obj.getPrivStatString", str, Obj.testGetSetPrivStatString(str) );
      Assert.eq( "*** Access public static method of a class ***", 1, 1 );
      Assert.eq( "AccPubStatFinDynClassMAndP.setPubStatObject(ob), AccPubStatFinDynClassMAndP.getPubStatObject()", ob,
        (AccPubStatFinDynClassMAndP.setPubStatObject(ob), AccPubStatFinDynClassMAndP.getPubStatObject()) );
      Assert.eq( "*** Access final method of a class ***", 1, 1 );
      Assert.eq( "Obj.setFinNumber(10), Obj.getFinNumber()", 10, Obj.testGetSetFinNumber(10) );
      Assert.eq( "*** Access public final method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPubFinArray(arr), Obj.getPubFinArray()", arr, (Obj.setPubFinArray(arr), Obj.getPubFinArray()) );
      Assert.eq( "*** Access public property of a class ***", 1, 1 );
      Assert.eq( "Obj.pubBoolean = true, Obj.pubBoolean", true, (Obj.pubBoolean = true, Obj.pubBoolean) );
      Assert.eq( "*** Access public satic property of a class ***", 1, 1 );
      Assert.eq( "AccPubStatFinDynClassMAndP.pubStatObject = ob, AccPubStatFinDynClassMAndP.pubStatObject", ob, (AccPubStatFinDynClassMAndP.pubStatObject = ob, AccPubStatFinDynClassMAndP.pubStatObject) );
      Assert.eq( "*** Access public final property of a class ***", 1, 1 );
      Assert.eq( "Obj.pubFinArray = arr, Obj.pubFinArray", arr, (Obj.pubFinArray = arr, Obj.pubFinArray) );
    }
  }
}
