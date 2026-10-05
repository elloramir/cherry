/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/FinalInternalClass.as

package FinalInternalClassPackage {
  final internal class FinalInternalClass {

    var array:Array;
    static var statFunction:Function;
    var finNumber:Number;
    static var finStatNumber:Number;

    internal var internalArray:Array;
    internal static var internalStatFunction:Function;
    internal var internalFinNumber:Number;
    internal static var internalFinStatNumber:Number;

    private var privDate:Date;
    private static var privStatString:String;
    private var privFinalString:String;
    private static var privFinalStaticString:String

    public var pubBoolean:Boolean;
    public static var pubStatObject:Object;
    public var pubFinArray:Array;
    public static var pubFinalStaticNumber:Number

    public static var constructorCount : int = 0;

    function FinalInternalClass () {
      FinalInternalClass.constructorCount ++;
    }

    function getArray() : Array { return array; }
    function setArray( a:Array ):* { array = a; }

    virtual function getVirtualArray() : Array { return array; }
    virtual function setVirtualArray( a:Array ):* { array = a; }

    static function setStatFunction(f:Function):* { statFunction = f; }
    static function getStatFunction() : Function { return statFunction; }

    final function setFinNumber(n:Number):* { finNumber = n; }
    final function getFinNumber() : Number { return finNumber; }

    internal function getInternalArray() : Array { return internalArray; }
    internal function setInternalArray( a:Array ):* { internalArray = a; }

    internal virtual function getInternalVirtualArray() : Array { return internalArray; }
    internal virtual function setInternalVirtualArray( a:Array ):* { internalArray = a; }

    internal static function setInternalStatFunction(f:Function):* { FinalInternalClass.internalStatFunction = f; }
    internal static function getInternalStatFunction() : Function { return FinalInternalClass.internalStatFunction; }

    internal final function setInternalFinNumber(n:Number):* { internalFinNumber = n; }
    internal final function getInternalFinNumber() : Number { return internalFinNumber; }

    private function getPrivDate() : Date { return privDate; }
    private function setPrivDate( d:Date ):* { privDate = d; }

    public function testGetSetPrivDate(d:Date) : Date {
      setPrivDate(d);
      return getPrivDate();
    }

    private virtual function getPrivVirtualDate() : Date { return privDate; }
    private virtual function setPrivVirtualDate( d:Date ):* { privDate = d; }

    public function testGetSetPrivVirtualDate(d:Date) : Date {
      setPrivVirtualDate(d);
      return getPrivVirtualDate();
    }

    private static function setPrivStatString(s:String):* { privStatString = s; }
    private static function getPrivStatString() : String { return privStatString; }

    public function testGetSetPrivStatString(s:String) : String {
      setPrivStatString(s);
      return getPrivStatString();
    }

    private final function setPrivFinalString(s:String):* { privFinalString = s; }
    private final function getPrivFinalString() : String { return privFinalString; }

    public function testGetSetPrivFinalString(s:String) : String {
      setPrivFinalString(s);
      return getPrivFinalString();
    }

    public function setPubBoolean( b:Boolean ):* { pubBoolean = b; }
    public function getPubBoolean() : Boolean { return pubBoolean; }

    public virtual function setPubVirtualBoolean( b:Boolean ):* { pubBoolean = b; }
    public virtual function getPubVirtualBoolean() : Boolean { return pubBoolean; }

    public static function setPubStatObject(o:Object):* { FinalInternalClass.pubStatObject = o; }
    public static function getPubStatObject() : Object { return FinalInternalClass.pubStatObject; }

    public final function setPubFinArray(a:Array):* { pubFinArray = a; }
    public final function getPubFinArray() : Array { return pubFinArray; }

  }

  public class FinalInternalClassAccessor {
    private var Obj:FinalInternalClass = new FinalInternalClass();

    public function testConstructorOne() : int {
      var foo = new FinalInternalClass();
      return FinalInternalClass.constructorCount;
    }
    public function testConstructorTwo() : int {
      var foo = new FinalInternalClass;
      return FinalInternalClass.constructorCount;
    }

    public function testGetSetArray(a:Array) : Array {
      Obj.setArray(a);
      return Obj.getArray();
    }

    public function testGetSetVirtualArray(a:Array) : Array {
      Obj.setVirtualArray(a);
      return Obj.getVirtualArray();
    }

    public function testGetSetStatFunction(f:Function) : Function {
      FinalInternalClass.setStatFunction(f);
      return FinalInternalClass.getStatFunction();
    }

    public function testGetSetFinNumber(n:Number) : Number {
      Obj.setFinNumber(n);
      return Obj.getFinNumber();
    }

    public function testGetSetInternalArray(a:Array) : Array {
      Obj.setInternalArray(a);
      return Obj.getInternalArray();
    }

    public function testGetSetInternalVirtualArray(a:Array) : Array {
      Obj.setInternalVirtualArray(a);
      return Obj.getInternalVirtualArray();
    }

    public function testGetSetInternalStatFunction(f:Function) : Function {
      FinalInternalClass.setInternalStatFunction(f);
      return FinalInternalClass.getInternalStatFunction();
    }

    public function testGetSetInternalFinNumber(n:Number) : Number {
      Obj.setInternalFinNumber(n);
      return Obj.getInternalFinNumber();
    }

    public function testGetSetPrivDate(d:Date) : Date {
      return Obj.testGetSetPrivDate(d);
    }

    public function testGetSetPrivVirtualDate(d:Date) : Date {
      return Obj.testGetSetPrivVirtualDate(d);
    }

    public function testGetSetPrivStatString(s:String) : String {
      return Obj.testGetSetPrivStatString(s);
    }

    public function testGetSetPrivFinalString(s:String) : String {
      return Obj.testGetSetPrivFinalString(s);
    }

    public function setPubBoolean( b:Boolean ):* { Obj.setPubBoolean(b); }
    public function getPubBoolean() : Boolean { return Obj.getPubBoolean(); }

    public function setPubVirtualBoolean( b:Boolean ):* { Obj.setPubVirtualBoolean(b); }
    public function getPubVirtualBoolean() : Boolean { return Obj.getPubVirtualBoolean(); }

    public function setPubStatObject(o:Object):* { FinalInternalClass.setPubStatObject(o); }
    public function getPubStatObject() : Object { return FinalInternalClass.getPubStatObject(); }

    public function setPubFinArray(a:Array):* { Obj.setPubFinArray(a); }
    public function getPubFinArray() : Array { return Obj.getPubFinArray(); }

  }

}

package {
  import cherry.test.Assert;
  import FinalInternalClassPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var arr = new Array(1,2,3);
      var arr2 = new Array(3,2,1);
      var Obj = new FinalInternalClassAccessor();
      var d = new Date(0);
      var d2 = new Date(1);
      var f = new Function();
      var str = "Test";
      var ob = new Object();
      Assert.eq( "*** No param constructor test ***", 1, 1 );
      Assert.eq( "new FinalInternalClass(), FinalInternalClass.constructorCount", 2, Obj.testConstructorOne() );
      Assert.eq( "*** No param constructor test ***", 1, 1 );
      Assert.eq( "new FinalInternalClass, FinalInternalClass.constructorCount", 3, Obj.testConstructorOne() );
      Assert.eq( "*** Access default method of a class ***", 1, 1 );
      Assert.eq( "Obj.setArray(arr), Obj.getArray()", arr, Obj.testGetSetArray(arr) );
      Assert.eq( "*** Access default virtual method of a class ***", 1, 1 );
      Assert.eq( "Obj.setVirtualArray(arr2), Obj.getVirtualArray()", arr2, Obj.testGetSetVirtualArray(arr2) );
      Assert.eq( "*** Access static method of a class ***", 1, 1 );
      Assert.eq( "Obj.setStatFunction(f), Obj.getStatFunction()", f, Obj.testGetSetStatFunction(f) );
      Assert.eq( "*** Access final method of a class ***", 1, 1 );
      Assert.eq( "Obj.setFinNumber(10), Obj.getFinNumber()", 10, Obj.testGetSetFinNumber(10) );
      Assert.eq( "*** Access internal method of a class ***", 1, 1 );
      Assert.eq( "Obj.setInternalArray(arr), Obj.getInternalArray()", arr, Obj.testGetSetInternalArray(arr) );
      Assert.eq( "*** Access internal virtual method of a class ***", 1, 1 );
      Assert.eq( "Obj.setInternalVirtualArray(arr2), Obj.getInternalVirtualArray()", arr2, Obj.testGetSetInternalVirtualArray(arr2) );
      Assert.eq( "*** Access internal static method of a class ***", 1, 1 );
      Assert.eq( "Obj.setInternalStatFunction(f), Obj.getInternalStatFunction()", f, Obj.testGetSetInternalStatFunction(f) );
      Assert.eq( "*** Access internal final method of a class ***", 1, 1 );
      Assert.eq( "Obj.setInternalFinNumber(10), Obj.getInternalFinNumber()", 10, Obj.testGetSetInternalFinNumber(10) );
      Assert.eq( "*** Access private method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPrivDate(date), Obj.getPrivDate()", d.getFullYear(), Obj.testGetSetPrivDate(d).getFullYear() );
      Assert.eq( "*** Access private virtual method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPrivVirtualDate(date2), Obj.getPrivVirtaulDate()", d2.getFullYear(), Obj.testGetSetPrivVirtualDate(d2).getFullYear() );
      Assert.eq( "*** Access private static method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPrivStatString(s), Obj.getPrivStatString", str, Obj.testGetSetPrivStatString(str) );
      Assert.eq( "*** Access private final method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPrivFinalString(s), Obj.getPrivFinalString", str, Obj.testGetSetPrivFinalString(str) );
      Assert.eq( "*** Access public method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPubBoolean(b), Obj.getPubBoolean()", true, (Obj.setPubBoolean(true), Obj.getPubBoolean()) );
      Assert.eq( "*** Access public virtual method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPubVirtualBoolean(false), Obj.getPubVirtualBoolean()", false, (Obj.setPubVirtualBoolean(false), Obj.getPubVirtualBoolean()) );
      Assert.eq( "*** Access public static method of a class ***", 1, 1 );
      Assert.eq( "Obj..setPubStatObject(ob), Obj.getPubStatObject()", ob, (Obj.setPubStatObject(ob), Obj.getPubStatObject()) );
      Assert.eq( "*** Access public final method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPubFinArray(arr), Obj.getPubFinArray()", arr, (Obj.setPubFinArray(arr), Obj.getPubFinArray()) );
    }
  }
}
