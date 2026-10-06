/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/FinExtPublicImplDef.as

package PublicClass {

  public class PublicClass {

    var array:Array;
    var boolean:Boolean;
    var date:Date;
    var myFunction:Function;
    var math:Math;
    var number:Number;
    var object:Object;
    var string:String;

    public var pubArray:Array;
    public var pubBoolean:Boolean;
    public var pubDate:Date;
    public var pubFunction:Function;
    public var pubMath:Math;
    public var pubNumber:Number;
    public var pubObject:Object;
    public var pubString:String;

    private var privArray:Array;
    private var privBoolean:Boolean;
    private var privDate:Date;
    private var privFunction:Function;
    private var privMath:Math;
    private var privNumber:Number;
    private var privObject:Object;
    private var privString:String;

    static var statArray:Array;
    static var statBoolean:Boolean;
    static var statDate:Date;
    static var statFunction:Function;
    static var statMath:Math;
    static var statNumber:Number;
    static var statObject:Object;
    static var statString:String;

    internal var finArray:Array;
    internal var finBoolean:Boolean;
    internal var finDate:Date;
    internal var finMyFunction:Function;
    internal var finMath:Math;
    internal var finNumber:Number;
    internal var finObject:Object;
    internal var finString:String;

    public static var pubStatArray:Array;
    public static var pubStatBoolean:Boolean;
    public static var pubStatDate:Date;
    public static var pubStatFunction:Function;
    public static var pubStatMath:Math;
    public static var pubStatNumber:Number;
    public static var pubStatObject:Object;
    public static var pubStatString:String;

    private static var privStatArray:Array;
    private static var privStatBoolean:Boolean;
    private static var privStatDate:Date;
    private static var privStatFunction:Function;
    private static var privStatMath:Math;
    private static var privStatNumber:Number;
    private static var privStatObject:Object;
    private static var privStatString:String;

    var overLoadVar:*;
    public var pubOverLoadVar:*;
    private var privOverLoadVar:*;
    static var statOverLoadVar:*;
    public static var pubStatOverLoadVar:*;
    private static var privStatOverLoadVar:*;

    function DefaultClass():* {
    }

    function getArray() : Array { return array; }
    function getBoolean() : Boolean { return boolean; }
    function getDate() : Date { return date; }
    function getFunction() : Function { return myFunction; }
    function getMath() : Math { return math; }
    function getNumber() : Number { return number; }
    function getObject() : Object { return object; }
    function getString() : String { return string; }

    function setArray( a:Array ):* { array = a; }
    function setBoolean( b:Boolean ):* { boolean = b; }
    function setDate( d:Date ):* { date = d; }
    function setFunction( f:Function ):* { myFunction = f; }
    function setMath( m:Math ):* { math = m; }
    function setNumber( n:Number ):* { number = n; }
    function setObject( o:Object ):* { object = o; }
    function setString( s:String ):* { string = s; }

    function setAll( a:Array,
      b:Boolean,
      d:Date,
      f:Function,
      m:Math,
      n:Number,
      o:Object,
      s:String):* {

      array = a;
      boolean = b;
      date = d;
      myFunction = f;
      math = m;
      number = n;
      object = o;
      string = s;

    }

    public function setPubArray( a:Array ):* { pubArray = a; }
    public function setPubBoolean( b:Boolean ):* { pubBoolean = b; }
    public function setPubDate( d:Date ):* { pubDate = d; }
    public function setPubFunction( f:Function ):* { pubFunction = f; }
    public function setPubMath( m:Math ):* { pubMath = m; }
    public function setPubNumber( n:Number ):* { pubNumber = n; }
    public function setPubObject( o:Object ):* { pubObject = o; }
    public function setPubString( s:String ):* { pubString = s; }

    public function getPubArray() : Array { return this.pubArray; }
    public function getPubBoolean() : Boolean { return this.pubBoolean; }
    public function getPubDate() : Date { return this.pubDate; }
    public function getPubFunction() : Function { return this.pubFunction; }
    public function getPubMath() : Math { return this.pubMath; }
    public function getPubNumber() : Number { return this.pubNumber; }
    public function getPubObject() : Object { return this.pubObject; }
    public function getPubString() : String { return this.pubString; }

    private function getPrivArray() : Array { return privArray; }
    private function getPrivBoolean() : Boolean { return privBoolean; }
    private function getPrivDate() : Date { return privDate; }
    private function getPrivFunction() : Function { return privFunction; }
    private function getPrivMath() : Math { return privMath; }
    private function getPrivNumber() : Number { return privNumber; }
    private function getPrivObject() : Object { return privObject; }
    private function getPrivString() : String { return privString; }

    private function setPrivArray( a:Array ):* { privArray = a; }
    private function setPrivBoolean( b:Boolean ):* { privBoolean = b; }
    private function setPrivDate( d:Date ):* { privDate = d; }
    private function setPrivFunction( f:Function ):* { privFunction = f; }
    private function setPrivMath( m:Math ):* { privMath = m; }
    private function setPrivNumber( n:Number ):* { privNumber = n; }
    private function setPrivObject( o:Object ):* { privObject = o; }
    private function setPrivString( s:String ):* { privString = s; }

    final function setFinArray(a:Array):* { finArray=a; }
    final function getFinArray():Array { return finArray; }

    static function setStatArray(a:Array):* { statArray=a; }
    static function setStatBoolean( b:Boolean ):* { statBoolean = b; }

    static function getStatArray():* { return statArray; }

    public static function setPubStatArray(a:Array):* { pubStatArray=a; }
    public static function setPubStatBoolean( b:Boolean ):* { pubStatBoolean = b; }

    public static function getPubStatArray():* { return pubStatArray; }

    private static function setPrivStatArray(a:Array):* { privStatArray=a; }
    private static function setPrivStatBoolean( b:Boolean ):* { privStatBoolean = b; }

    private static function getPrivStatArray():* { return privStatArray; }

    function overLoad():* { return "This is the parent class"; }
    public function pubOverLoad():* { return "This is the parent class"; }
    private function privOverLoad():* { return "This is the parent class"; }
    static function statOverLoad():* { return "This is the parent class"; }
    public static function pubStatOverLoad():* { return "This is the parent class"; }
    private static function privStatOverLoad():* { return "This is the parent class"; }

  }
}

package PublicClass {

  interface DefaultIntDef {

    function iGetBoolean() : Boolean

  }

}

package PublicClass {

  import PublicClass.*;

  final class FinExtPublicImplDef extends PublicClass implements DefaultIntDef {

    public function iGetBoolean() : Boolean { return this.boolean; }

    public function testGetSetBoolean( flag:Boolean ) : Boolean {

      setBoolean(flag);
      return iGetBoolean();
    }

    public function iGetPubBoolean(): Boolean {return false;}

    function iGetNumber() : Number { return this.number; }

    public function testGetSetNumber( num:Number ) : Number {

      setNumber(num);
      return iGetNumber();
    }

    public function iGetPubNumber() : Number { return this.pubNumber; }

    public function testPubGetSetNumber( num:Number ) : Number {

      setPubNumber(num);
      return iGetPubNumber();
    }

    function subGetArray() : Array { return this.getArray(); }
    function subSetArray(a:Array):* { this.setArray(a); }

    public function testGetSubArray(a:Array) : Array {
      this.subSetArray(a);
      return this.subGetArray();
    }

    public function pubSubGetArray() : Array { return this.getArray(); }
    public function pubSubSetArray(a:Array):* { this.setArray(a); }

    private function privSubGetArray() : Array { return this.getArray(); }
    private function privSubSetArray(a:Array):* { this.setArray(a); }

    public function testPrivSubArray(a:Array) : Array {
      this.privSubSetArray(a);
      return this.privSubGetArray();
    }

    final function finSubGetArray() : Array { return this.getArray(); }
    final function finSubSetArray(a:Array):* { this.setArray(a); }

    public function testFinSubArray(a:Array) : Array {
      this.finSubSetArray(a);
      return this.finSubGetArray();
    }

    function subGetDPArray() : Array { return array; }
    function subSetDPArray(a:Array):* { array = a; }

    public function testSubGetDPArray(a:Array) : Array {
      this.subSetDPArray(a);
      return this.subGetDPArray();
    }

    public function pubSubGetDPArray() : Array { return this.array; }
    public function pubSubSetDPArray(a:Array):* { this.array = a; }

    private function privSubGetDPArray() : Array { return this.array; }
    private function privSubSetDPArray(a:Array):* { this.array = a; }

    public function testPrivSubGetDPArray(a:Array) : Array {
      this.privSubSetDPArray(a);
      return this.privSubGetDPArray();
    }
  }

  var FINEXTDCLASS:* = new FinExtPublicImplDef();

  public function setPubArray( a:Array ):*  { return FINEXTDCLASS.setPubArray( a ); }
  public function setPubBoolean( a:Boolean ):*  { return FINEXTDCLASS.setPubBoolean( a ); }
  public function setPubDate( a:Date ):*  { return FINEXTDCLASS.setPubDate( a ); }
  public function setPubFunction( a:Function ):*  { return FINEXTDCLASS.setPubFunction( a ); }
  public function setPubNumber( a:Number ):*  { return FINEXTDCLASS.setPubNumber( a ); }
  public function setPubString( a:String ):*  { return FINEXTDCLASS.setPubString( a ); }
  public function setPubObject( a:Object ):*  { return FINEXTDCLASS.setPubObject( a ); }

  public function testGetSetBoolean( a:Array ):*  { FINEXTDCLASS.testGetSetBoolean( a ); }
  public function testPubGetSetBoolean( a:Array ):*  { FINEXTDCLASS.testPubGetSetBoolean( a ); }

  public function testGetSubArray( a:Array ):*  { return FINEXTDCLASS.testGetSubArray( a ); }
  public function pubSubSetArray( a:Array ):*  { return FINEXTDCLASS.pubSubSetArray( a ); }
  public function pubSubGetArray():*  { return FINEXTDCLASS.pubSubGetArray(  ); }

  public function testPrivSubArray( a:Array ) : Array  { return FINEXTDCLASS.testPrivSubArray( a ); }

  public function pubSubSetDPArray( a:Array ):* { return FINEXTDCLASS.pubSubSetDPArray(a); }
  public function testSubGetDPArray(a:Array) : Array { return FINEXTDCLASS.testSubGetDPArray(a); }

  public function testPrivSubGetDPArray(a:Array) : Array { return FINEXTDCLASS.testPrivSubGetDPArray(a); }

  public class accFinExtPublicImplDef{
    private var obj:FinExtPublicImplDef = new FinExtPublicImplDef();

    public function acciGetPubBoolean() : Boolean {return obj.iGetPubBoolean();}
  }

}

package {
  import cherry.test.Assert;
  import PublicClass.*;
  import cherry.test.Assert;

  var arr:*;
  var date:*;
  var func:*;
  var num:*;
  var str:*;

  public class Main {
    public function Main() {
      var obj:* = new accFinExtPublicImplDef();
      Assert.eq( "*** public method implemented interface ***", 1, 1 );
      Assert.eq( "iGetPubBoolean(false)", false, obj.acciGetPubBoolean() );
      arr = new Array(1, 2, 3);
      date = new Date(0);
      func = function():* {}
      num = new Number();
      obj = new Object();
      str = new String("test");
      Assert.eq( "*** Default Methods and Default properites of extended class ***", 1, 1 );
      Assert.eq( "testGetSubArray(arr)", arr, testGetSubArray(arr) );
      arr = new Array(1, 2, 3);
      date = new Date(0);
      func = function():* {}
      num = new Number();
      obj = new Object();
      str = new String("test");
      var EXTDCLASS:* = new PublicClass();
      Assert.eq( "*** Access default method from default method of sub class ***", 1, 1 );
      Assert.eq( "testGetSubArray(arr)", arr, testGetSubArray(arr) );
      Assert.eq( "*** Access default method from public method of sub class ***", 1, 1 );
      Assert.eq( "pubSubSetArray(arr), pubSubGetArray()", arr, (pubSubSetArray(arr), pubSubGetArray()) );
      Assert.eq( "*** Access default method from private method of sub class ***", 1, 1 );
      Assert.eq( "testPrivSubArray(arr)", arr, testPrivSubArray(arr) );
      Assert.eq( "*** Access default property from outside the class ***", 1, 1 );
      Assert.eq( "*** Access default property from method in sub class ***", 1, 1 );
      Assert.eq( "testSubGetDPArray(arr)", arr, testSubGetDPArray(arr) );
      Assert.eq( "*** Access default property from private method in sub class ***", 1, 1 );
      Assert.eq( "testPrivSubGetDPArray(arr)", arr, testPrivSubGetDPArray(arr) );
    }
  }
}
