/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/ExtDynamicClassPubStat.as

package DynamicClass {

  dynamic class DynamicClassInner {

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
    var finFunction:Function;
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

    function DynamicClass() {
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

    static function setStatArray(a:Array):* { statArray=a; }
    static function setStatBoolean( b:Boolean ):* { statBoolean = b; }

    static function getStatArray():* { return statArray; }

    final function setFinArray(a:Array):* { finArray=a; }
    final function getFinArray():* { return finArray; }

    public static function setPubStatArray(a:Array):* { pubStatArray=a; }
    public static function setPubStatBoolean( b:Boolean ):* { pubStatBoolean = b; }

    public static function getPubStatArray():* { return pubStatArray; }

    private static function setPrivStatArray(a:Array):* { privStatArray=a; }
    private static function setPrivStatBoolean( b:Boolean ):* { privStatBoolean = b; }

    private static function getPrivStatArray():* { return privStatArray; }
  }
  public class DynamicClass extends DynamicClassInner {}

}

package DynamicClass {

  import DynamicClass.*;

  class ExtDynamicClassPubStatInner extends DynamicClass {

    function subGetArray() : Array { return getPubStatArray(); }
    function subSetArray(a:Array):* { setPubStatArray(a); }

    public function testSubSetArray(a:Array) : Array {
      this.subSetArray(a);
      return this.subGetArray();
    }

    public function pubSubGetArray() : Array { return getPubStatArray(); }
    public function pubSubSetArray(a:Array):* { setPubStatArray(a); }

    private function privSubGetArray() : Array { return getPubStatArray(); }
    private function privSubSetArray(a:Array):* { setPubStatArray(a); }

    public function testPrivSubArray(a:Array) : Array {
      this.privSubSetArray(a);
      return this.privSubGetArray();
    }

    static function statSubGetArray() : Array { return getPubStatArray(); }
    static function statSubSetArray(a:Array):* { setPubStatArray(a); }

    public static function testStatSubSetArray(a:Array) : Array {
      statSubSetArray(a);
      return statSubGetArray();
    }

    public static function pubStatSubGetArray() : Array { return getPubStatArray(); }
    public static function pubStatSubSetArray(a:Array):* { setPubStatArray(a); }

    private static function privStatSubGetArray() : Array { return getPubStatArray(); }
    private static function privStatSubSetArray(a:Array):* { setPubStatArray(a); }

    public function testPrivStatSubArray(a:Array) : Array {
      privStatSubSetArray(a);
      return privStatSubGetArray();
    }

    function subGetDPArray() : Array { return pubStatArray; }
    function subSetDPArray(a:Array):* { pubStatArray = a; }

    public function testSubSetDPArray(a:Array) : Array {
      this.subSetDPArray(a);
      return this.subGetDPArray();
    }

    public function pubSubGetDPArray() : Array { return pubStatArray; }
    public function pubSubSetDPArray(a:Array):* { pubStatArray = a; }

    private function privSubGetDPArray() : Array { return pubStatArray; }
    private function privSubSetDPArray(a:Array):* { pubStatArray = a; }

    public function testPrivSubSetDPArray(a:Array) : Array {
      this.privSubSetDPArray(a);
      return this.privSubGetDPArray();
    }

    static function statSubGetSPArray() : Array { return pubStatArray; }
    static function statSubSetSPArray(a:Array):* { pubStatArray = a; }

    public static function testStatSubSetDPArray(a:Array) : Array {
      statSubSetSPArray(a);
      return statSubGetSPArray();
    }

    public static function pubStatSubGetSPArray() : Array { return pubStatArray; }
    public static function pubStatSubSetSPArray(a:Array):* { pubStatArray = a; }

    private static function privStatSubGetSPArray() : Array { return pubStatArray; }
    private static function privStatSubSetSPArray(a:Array):* { pubStatArray = a; }

    public function testPrivStatSubPArray(a:Array) : Array {
      privStatSubSetSPArray( a );
      return privStatSubGetSPArray();
    }
  }
  public class ExtDynamicClassPubStat extends ExtDynamicClassPubStatInner {
    static function setStatArray(a:Array):* { DynamicClassInner.setStatArray(a); }
    static function setStatBoolean( b:Boolean ):* { DynamicClassInner.setStatBoolean(b); }
    static function getStatArray():* { return DynamicClassInner.getStatArray(); }
    public static function setPubStatArray(a:Array):* { DynamicClassInner.setPubStatArray(a); }
    public static function setPubStatBoolean( b:Boolean ):* { DynamicClassInner.setPubStatBoolean(b); }
    public static function getPubStatArray():* { return DynamicClassInner.getPubStatArray(); }
    public static function testStatSubSetArray(a:Array) : Array { return ExtDynamicClassPubStatInner.testStatSubSetArray(a); }
    public static function pubStatSubGetArray() : Array { return ExtDynamicClassPubStatInner.pubStatSubGetArray(); }
    public static function pubStatSubSetArray(a:Array):* { ExtDynamicClassPubStatInner.pubStatSubSetArray(a); }
    public static function testStatSubSetDPArray(a:Array) : Array { return ExtDynamicClassPubStatInner.testStatSubSetDPArray(a); }
    public static function pubStatSubGetSPArray() : Array { return ExtDynamicClassPubStatInner.pubStatSubGetSPArray(); }
    public static function pubStatSubSetSPArray(a:Array):* { ExtDynamicClassPubStatInner.pubStatSubSetSPArray(a); }
  }

}

package {
  import cherry.test.Assert;
  import DynamicClass.*;
  import cherry.test.Assert;

  var arr:*;
  var EXTDCLASS:*;

  public class Main {
    public function Main() {
      arr = new Array(1, 2, 3);
      Assert.eq( "*** Public Static Methods and Public Static properites ***", 1, 1 );
      Assert.eq( "ExtDynamicClassPubStat.setPubStatArray(arr), ExtDynamicClassPubStat.getPubStatArray()", arr,
        (ExtDynamicClassPubStat.setPubStatArray(arr), ExtDynamicClassPubStat.getPubStatArray()) );
      EXTDCLASS = new ExtDynamicClassPubStat();
      Assert.eq( "*** Access public static method from default method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testSubSetArray(arr)", arr, EXTDCLASS.testSubSetArray(arr) );
      EXTDCLASS = new ExtDynamicClassPubStat();
      Assert.eq( "*** Access public static method from public method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubSubSetArray(arr), EXTDCLASS.pubSubGetArray()", arr, (EXTDCLASS.pubSubSetArray(arr), EXTDCLASS.pubSubGetArray()) );
      EXTDCLASS = new ExtDynamicClassPubStat();
      Assert.eq( "*** Access public static method from private method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivSubArray(arr)", arr, EXTDCLASS.testPrivSubArray(arr) );
      Assert.eq( "*** Access public static method from static method of sub class ***", 1, 1 );
      Assert.eq( "ExtDynamicClassPubStat.testStatSubSetArray(arr)", arr, ExtDynamicClassPubStat.testStatSubSetArray(arr) );
      Assert.eq( "*** Access public static method from public static method of sub class ***", 1, 1 );
      Assert.eq( "ExtDynamicClassPubStat.pubStatSubSetArray(arr), ExtDynamicClassPubStat.pubStatSubGetArray()", arr,
        (ExtDynamicClassPubStat.pubStatSubSetArray(arr), ExtDynamicClassPubStat.pubStatSubGetArray()) );
      var EXTDEFAULTCLASS = new ExtDynamicClassPubStat();
      Assert.eq( "*** Access public static method from private static method of sub class ***", 1, 1 );
      Assert.eq( "EXTDEFAULTCLASS.testPrivStatSubArray(arr)", arr, EXTDEFAULTCLASS.testPrivStatSubArray(arr) );
      EXTDCLASS = new ExtDynamicClassPubStat();
      Assert.eq( "*** Access public static property from default method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testSubSetDPArray(arr)", arr, EXTDCLASS.testSubSetDPArray(arr) );
      EXTDCLASS = new ExtDynamicClassPubStat();
      Assert.eq( "*** Access public static property from public method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubSubSetDPArray(arr), EXTDCLASS.pubSubGetDPArray()", arr, (EXTDCLASS.pubSubSetDPArray(arr), EXTDCLASS.pubSubGetDPArray()) );
      EXTDCLASS = new ExtDynamicClassPubStat();
      Assert.eq( "*** Access public static property from private method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivSubSetDPArray(arr)", arr, EXTDCLASS.testPrivSubSetDPArray(arr) );
      Assert.eq( "*** Access public static property from static method in sub class ***", 1, 1 );
      Assert.eq( "ExtDynamicClassPubStat.testStatSubSetDPArray(arr)", arr, ExtDynamicClassPubStat.testStatSubSetDPArray(arr) );
      Assert.eq( "*** Access public static property from public static method in sub class ***", 1, 1 );
      Assert.eq( "ExtDynamicClassPubStat.pubStatSubSetSPArray(arr), ExtDynamicClassPubStat.pubStatSubGetSPArray()", arr,
        (ExtDynamicClassPubStat.pubStatSubSetSPArray(arr), ExtDynamicClassPubStat.pubStatSubGetSPArray()) );
      EXTDCLASS = new ExtDynamicClassPubStat();
      Assert.eq( "*** Access public static property from private static method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivStatSubPArray(arr)", arr, EXTDCLASS.testPrivStatSubPArray(arr));
    }
  }
}
