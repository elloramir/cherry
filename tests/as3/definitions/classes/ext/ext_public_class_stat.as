/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/ExtPublicClassStat.as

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

    var finArray:Array;
    var finBoolean:Boolean;
    var finDate:Date;
    var finMyFunction:Function;
    var finMath:Math;
    var finNumber:Number;
    var finObject:Object;
    var finString:String;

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

  import PublicClass.*;

  class ExtPublicClassStatInner extends PublicClass {

    function subGetArray() : Array { return getStatArray(); }
    function subSetArray(a:Array):* { setStatArray(a); }

    public function testSubArray(a:Array) : Array {
      this.subSetArray(a);
      return this.subGetArray();
    }

    public function pubSubGetArray() : Array { return getStatArray(); }
    public function pubSubSetArray(a:Array):* { setStatArray(a); }

    private function privSubGetArray() : Array { return getStatArray(); }
    private function privSubSetArray(a:Array):* { setStatArray(a); }

    public function testPrivSubArray(a:Array) : Array {
      this.privSubSetArray(a);
      return this.privSubGetArray();
    }

    static function statSubGetArray() : Array { return getStatArray(); }
    static function statSubSetArray(a:Array):* { setStatArray(a); }

    public static function testStatSubArray(a:Array) : Array {
      statSubSetArray(a);
      return statSubGetArray();
    }

    public static function pubStatSubGetArray() : Array { return getStatArray(); }
    public static function pubStatSubSetArray(a:Array):* { setStatArray(a); }

    private static function privStatSubGetArray() : Array { return getStatArray(); }
    private static function privStatSubSetArray(a:Array):* { setStatArray(a); }

    public function testPrivStatSubArray(a:Array) : Array {
      privStatSubSetArray(a);
      return privStatSubGetArray();
    }

    final function finStatSubGetArray() : Array { return getStatArray(); }
    final function finStatSubSetArray(a:Array):* { setStatArray(a); }

    public function testFinalSubArray(a:Array) : Array {
      finStatSubSetArray(a);
      return finStatSubGetArray();
    }

    function subGetDPArray() : Array { return statArray; }
    function subSetDPArray(a:Array):* { statArray = a; }

    public function testSubDPArray(a:Array) : Array {
      subSetDPArray( a );
      return subGetDPArray();
    }

    public function pubSubGetDPArray() : Array { return statArray; }
    public function pubSubSetDPArray(a:Array):* { statArray = a; }

    private function privSubGetDPArray() : Array { return statArray; }
    private function privSubSetDPArray(a:Array):* { statArray = a; }

    public function testPrivSubDPArray(a:Array) : Array {
      privSubSetDPArray( a );
      return privSubGetDPArray();
    }

    static function statSubGetSPArray() : Array { return statArray; }
    static function statSubSetSPArray(a:Array):* { statArray = a; }

    public static function testStatSubPArray(a:Array) : Array {
      statSubSetSPArray( a );
      return statSubGetSPArray();
    }

    public static function pubStatSubGetSPArray() : Array { return statArray; }
    public static function pubStatSubSetSPArray(a:Array):* { statArray = a; }

    private static function privStatSubGetSPArray() : Array { return statArray; }
    private static function privStatSubSetSPArray(a:Array):* { statArray = a; }

    public function testPrivStatSubPArray(a:Array) : Array {
      privStatSubSetSPArray( a );
      return privStatSubGetSPArray();
    }

    final function finStatSubGetSPArray() : Array { return statArray; }
    final function finStatSubSetSPArray(a:Array):* { statArray = a; }

    public function testFinStatSubPArray(a:Array) : Array {
      finStatSubSetSPArray( a );
      return finStatSubGetSPArray();
    }

  }

  public class ExtPublicClassStat extends ExtPublicClassStatInner {
    public static function testStatSubArray(a:Array) : Array { return ExtPublicClassStatInner.testStatSubArray(a); }
    public static function pubStatSubGetArray() : Array { return ExtPublicClassStatInner.pubStatSubGetArray(); }
    public static function pubStatSubSetArray(a:Array):* { ExtPublicClassStatInner.pubStatSubSetArray(a); }
    public static function testStatSubPArray(a:Array) : Array { return ExtPublicClassStatInner.testStatSubPArray(a); }
    public static function pubStatSubGetSPArray() : Array { return ExtPublicClassStatInner.pubStatSubGetSPArray(); }
    public static function pubStatSubSetSPArray(a:Array):* { ExtPublicClassStatInner.pubStatSubSetSPArray(a); }
  }
}

package {
  import cherry.test.Assert;
  import PublicClass.*;
  import cherry.test.Assert;

  var arr:*;
  var EXTDCLASS:*;

  public class Main {
    public function Main() {
      arr = new Array(1, 2, 3);
      EXTDCLASS = new ExtPublicClassStat();
      Assert.eq( "*** Access static method from default method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testSubArray(arr)", arr, EXTDCLASS.testSubArray(arr) );
      EXTDCLASS = new ExtPublicClassStat();
      Assert.eq( "*** Access static method from public method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubSubSetArray(arr), EXTDCLASS.pubSubGetArray()", arr, (EXTDCLASS.pubSubSetArray(arr), EXTDCLASS.pubSubGetArray()) );
      EXTDCLASS = new ExtPublicClassStat();
      Assert.eq( "*** Access static method from private method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivSubArray(arr)", arr, EXTDCLASS.testPrivSubArray(arr) );
      Assert.eq( "*** Access static method from static method of sub class ***", 1, 1 );
      Assert.eq( "ExtPublicClassStat.testStatSubArray(arr)", arr, ExtPublicClassStat.testStatSubArray(arr) );
      Assert.eq( "*** Access static method from public static method of sub class ***", 1, 1 );
      Assert.eq( "ExtPublicClassStat.pubStatSubSetArray(arr), ExtPublicClassStat.pubStatSubGetArray()", arr,
        (ExtPublicClassStat.pubStatSubSetArray(arr), ExtPublicClassStat.pubStatSubGetArray()) );
      var EXTDEFAULTCLASS = new ExtPublicClassStat();
      Assert.eq( "*** Access static method from private static method of sub class ***", 1, 1 );
      Assert.eq( "EXTDEFAULTCLASS.testPrivStatSubArray(arr)", arr, EXTDEFAULTCLASS.testPrivStatSubArray(arr) );
      EXTDCLASS = new ExtPublicClassStat();
      Assert.eq( "*** Access static method from final method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testFinalSubArray(arr)", arr, EXTDCLASS.testFinalSubArray(arr) );
      EXTDCLASS = new ExtPublicClassStat();
      Assert.eq( "*** Access static property from default method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testSubDPArray(arr)", arr, EXTDCLASS.testSubDPArray(arr) );
      EXTDCLASS = new ExtPublicClassStat();
      Assert.eq( "*** Access static property from public method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubSubSetDPArray(arr), EXTDCLASS.pubSubGetDPArray()", arr, (EXTDCLASS.pubSubSetDPArray(arr), EXTDCLASS.pubSubGetDPArray()) );
      EXTDCLASS = new ExtPublicClassStat();
      Assert.eq( "*** Access static property from private method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivSubDPArray(arr)", arr, EXTDCLASS.testPrivSubDPArray(arr) );
      Assert.eq( "*** Access static property from static method in sub class ***", 1, 1 );
      Assert.eq( "ExtPublicClassStat.testStatSubPArray(arr)", arr, ExtPublicClassStat.testStatSubPArray(arr) );
      Assert.eq( "*** Access static property from public static method in sub class ***", 1, 1 );
      Assert.eq( "ExtPublicClassStat.pubStatSubSetSPArray(arr), ExtPublicClassStat.pubStatSubGetSPArray()", arr,
        (ExtPublicClassStat.pubStatSubSetSPArray(arr), ExtPublicClassStat.pubStatSubGetSPArray()) );
      EXTDCLASS = new ExtPublicClassStat();
      Assert.eq( "*** Access static property from private static method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivStatSubPArray(arr)", arr, EXTDCLASS.testPrivStatSubPArray(arr));
      EXTDCLASS = new ExtPublicClassStat();
      Assert.eq( "*** Access static property from final method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testFinStatSubPArray(arr)", arr, EXTDCLASS.testFinStatSubPArray(arr) );
    }
  }
}
