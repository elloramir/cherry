/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/PublicDynamicClass.as

package PublicDynamicClassPackage {
  public dynamic class PublicDynamicClass {

    var array:Array;
    var finNumber:Number;
    static var statFunction:Function;
    static var finStatNumber:Number;

    internal var internalArray:Array;
    internal var internalFinNumber:Number;
    internal static var internalStatFunction:Function;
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

    function PublicDynamicClass () {
      PublicDynamicClass.constructorCount ++;
    }

    function getArray() : Array { return array; }
    function setArray( a:Array ):* { array = a; }

    public function testGetSetArray(a:Array) : Array {
      setArray(a);
      return getArray();
    }

    virtual function getVirtualArray() : Array { return array; }
    virtual function setVirtualArray( a:Array ):* { array = a; }

    public function testGetSetVirtualArray(a:Array) : Array {
      setVirtualArray(a);
      return getVirtualArray();
    }

    static function setStatFunction(f:Function):* { PublicDynamicClass.statFunction = f; }
    static function getStatFunction() : Function { return PublicDynamicClass.statFunction; }

    public function testGetSetStatFunction(f:Function) : Function {
      PublicDynamicClass.setStatFunction(f);
      return PublicDynamicClass.getStatFunction();
    }

    final function setFinNumber(n:Number):* { finNumber = n; }
    final function getFinNumber() : Number { return finNumber; }

    public function testGetSetFinNumber(n:Number) : Number {
      setFinNumber(n);
      return getFinNumber();
    }

    internal function getInternalArray() : Array { return internalArray; }
    internal function setInternalArray( a:Array ):* { internalArray = a; }

    public function testGetSetInternalArray(a:Array) : Array {
      setInternalArray(a);
      return getInternalArray();
    }

    internal virtual function getInternalVirtualArray() : Array { return internalArray; }
    internal virtual function setInternalVirtualArray( a:Array ):* { internalArray = a; }

    public function testGetSetInternalVirtualArray(a:Array) : Array {
      setInternalVirtualArray(a);
      return getInternalVirtualArray();
    }

    internal static function setInternalStatFunction(f:Function):* { internalStatFunction = f; }
    internal static function getInternalStatFunction() : Function { return internalStatFunction; }

    public function testGetSetInternalStatFunction(f:Function) : Function {
      setInternalStatFunction(f);
      return getInternalStatFunction();
    }

    internal final function setInternalFinNumber(n:Number):* { internalFinNumber = n; }
    internal final function getInternalFinNumber() : Number { return internalFinNumber; }

    public function testGetSetInternalFinNumber(n:Number) : Number {
      setInternalFinNumber(n);
      return getInternalFinNumber();
    }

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

    private static function setPrivStatString(s:String):* { PublicDynamicClass.privStatString = s; }
    private static function getPrivStatString() : String { return PublicDynamicClass.privStatString; }

    public function testGetSetPrivStatString(s:String) : String {
      PublicDynamicClass.setPrivStatString(s);
      return PublicDynamicClass.getPrivStatString();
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

    public static function setPubStatObject(o:Object):* { PublicDynamicClass.pubStatObject = o; }
    public static function getPubStatObject() : Object { return PublicDynamicClass.pubStatObject; }

    public final function setPubFinArray(a:Array):* { pubFinArray = a; }
    public final function getPubFinArray() : Array { return pubFinArray; }

  }
}

package {
  import cherry.test.Assert;
  import PublicDynamicClassPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var arr = new Array(1,2,3);
      var arr2 = new Array(3,2,1);
      var Obj = new PublicDynamicClass();
      var d = new Date(0);
      var d2 = new Date(1);
      var f = new Function();
      var str = "Test";
      var ob = new Object();
      var foo:*;
      Assert.eq( "*** No param constructor test ***", 1, 1 );
      Assert.eq( "var foo = new PublicDynamicClass(), PublicDynamicClass.constructorCount", 2, (foo = new PublicDynamicClass(), PublicDynamicClass.constructorCount) );
      Assert.eq( "*** No param constructor test ***", 1, 1 );
      Assert.eq( "var foo = new PublicDynamicClass, PublicDynamicClass.constructorCount", 3, (foo = new PublicDynamicClass, PublicDynamicClass.constructorCount) );
      Assert.eq( "*** Access default method of a class ***", 1, 1 );
      Assert.eq( "Obj.setArray(arr), Obj.getArray()", arr, Obj.testGetSetArray(arr) );
      Assert.eq( "*** Access default virtual method of a class ***", 1, 1 );
      Assert.eq( "Obj.setVirtArray(arr), Obj.getVirtArray()", arr2, Obj.testGetSetVirtualArray(arr2) );
      Assert.eq( "*** Access static method of a class ***", 1, 1 );
      Assert.eq( "Obj.setStatFunction(f), Obj.getStatFunction()", f, Obj.testGetSetStatFunction(f) );
      Assert.eq( "*** Access final method of a class ***", 1, 1 );
      Assert.eq( "Obj.setFinNumber(10), Obj.getFinNumber()", 10, Obj.testGetSetFinNumber(10) );
      Assert.eq( "*** Access internal method of a class ***", 1, 1 );
      Assert.eq( "Obj.setInternalArray(arr), Obj.getInternalArray()", arr, Obj.testGetSetInternalArray(arr) );
      Assert.eq( "*** Access internal virtual method of a class ***", 1, 1 );
      Assert.eq( "Obj.setInternalVirtualArray(arr), Obj.getInternalVirtualArray()", arr2, Obj.testGetSetInternalVirtualArray(arr2) );
      Assert.eq( "*** Access internal static method of a class ***", 1, 1 );
      Assert.eq( "Obj.setInternalStatFunction(f), Obj.getInternalStatFunction()", f, Obj.testGetSetInternalStatFunction(f) );
      Assert.eq( "*** Access internal final method of a class ***", 1, 1 );
      Assert.eq( "Obj.setInternalFinNumber(10), Obj.getInternalFinNumber()", 10, Obj.testGetSetInternalFinNumber(10) );
      Assert.eq( "*** Access private method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPrivDate(date), Obj.getPrivDate()", d.getFullYear(), Obj.testGetSetPrivDate(d).getFullYear() );
      Assert.eq( "*** Access private virtual method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPrivVirtualDate(date), Obj.getPrivVirtualDate()", d2.getFullYear(), Obj.testGetSetPrivVirtualDate(d2).getFullYear() );
      Assert.eq( "*** Access private static method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPrivStatString(s), Obj.getPrivStatString", str, Obj.testGetSetPrivStatString(str) );
      Assert.eq( "*** Access private final method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPrivFinalString(s), Obj.getPrivFinalString", str, Obj.testGetSetPrivFinalString(str) );
      Assert.eq( "*** Access public method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPubBoolean(b), Obj.getPubBoolean()", true, (Obj.setPubBoolean(true), Obj.getPubBoolean()) );
      Assert.eq( "*** Access public virtual method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPubVirtualBoolean(b), Obj.getPubVirtualBoolean()", false, (Obj.setPubBoolean(false), Obj.getPubBoolean()) );
      Assert.eq( "*** Access public static method of a class ***", 1, 1 );
      Assert.eq( "PublicDynamicClass.setPubStatObject(ob), PublicDynamicClass.getPubStatObject()", ob, (PublicDynamicClass.setPubStatObject(ob), PublicDynamicClass.getPubStatObject()) );
      Assert.eq( "*** Access public final method of a class ***", 1, 1 );
      Assert.eq( "Obj.setPubFinArray(arr), Obj.getPubFinArray()", arr, (Obj.setPubFinArray(arr), Obj.getPubFinArray()) );
      Assert.eq( "*** Access public property of a class ***", 1, 1 );
      Assert.eq( "Obj.pubBoolean = true, Obj.pubBoolean", true, (Obj.pubBoolean = true, Obj.pubBoolean) );
      Assert.eq( "*** Access public satic property of a class ***", 1, 1 );
      Assert.eq( "PublicDynamicClass.pubStatObject = ob, PublicDynamicClass.pubStatObject", ob, (PublicDynamicClass.pubStatObject = ob, PublicDynamicClass.pubStatObject) );
      Assert.eq( "*** Access public final property of a class ***", 1, 1 );
      Assert.eq( "Obj.pubFinArray = arr, Obj.pubFinArray", arr, (Obj.pubFinArray = arr, Obj.pubFinArray) );
      Assert.eq( "*** Access public final static property of a class ***", 1, 1 );
      Assert.eq( "PublicDynamicClass.pubFinalStaticNumber = 10, PublicDynamicClass.pubFinalStaticNumber", 10, (PublicDynamicClass.pubFinalStaticNumber = 10, PublicDynamicClass.pubFinalStaticNumber) );
    }
  }
}
