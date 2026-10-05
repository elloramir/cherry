/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/DynExtDynamicClassStat.as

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

  dynamic class DynExtDynamicClassStatInner extends DynamicClass {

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

    final function finSubGetArray() : Array { return getStatArray(); }
    final function finSubSetArray(a:Array):* { setStatArray(a); }

    public function testFinSubArray(a:Array) : Array {
      this.finSubSetArray(a);
      return this.finSubGetArray();
    }

    private final function privFinSubGetArray() : Array { return getStatArray(); }
    private final function privFinSubSetArray(a:Array):* { setStatArray(a); }

    public function testPrivFinSubArray(a:Array) : Array {
      this.privFinSubSetArray(a);
      return this.privFinSubGetArray();
    }

    virtual function virSubGetArray() : Array { return getStatArray(); }
    virtual function virSubSetArray(a:Array):* { setStatArray(a); }

    public function testVirSubArray(a:Array) : Array {
      this.virSubSetArray(a);
      return this.virSubGetArray();
    }

    static function statSubGetArray() : Array { return getStatArray(); }
    static function statSubSetArray(a:Array):* { setStatArray(a); }

    public function testStatSubArray(a:Array) : Array {
      this.statSubSetArray(a);
      return this.statSubGetArray();
    }

    public static function pubStatSubGetArray() : Array { return getStatArray(); }
    public static function pubStatSubSetArray(a:Array):* { setStatArray(a); }

    public function testPubStatSubArray(a:Array) : Array {
      this.pubStatSubSetArray(a);
      return this.pubStatSubGetArray();
    }

    private static function privStatSubGetArray() : Array { return getStatArray(); }
    private static function privStatSubSetArray(a:Array):* { setStatArray(a); }

    public function testPrivStatSubArray(a:Array) : Array {
      this.privStatSubSetArray(a);
      return privStatSubGetArray();
    }

    function subGetDPArray() : Array { return statArray; }
    function subSetDPArray(a:Array):* { statArray = a; }

    public function testSubDPArray(a:Array) : Array {
      this.subSetDPArray(a);
      return subGetDPArray();
    }

    public function pubSubGetDPArray() : Array { return statArray; }
    public function pubSubSetDPArray(a:Array):* { statArray = a; }

    private function privSubGetDPArray() : Array { return statArray; }
    private function privSubSetDPArray(a:Array):* { statArray = a; }

    public function testPrivSubDPArray(a:Array) : Array {
      this.privSubSetDPArray(a);
      return privSubGetDPArray();
    }

    static function statSubGetSPArray() : Array { return statArray; }
    static function statSubSetSPArray(a:Array):* { statArray = a; }

    public function testStatSubDPArray(a:Array) : Array {
      this.statSubSetSPArray(a);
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

    final function finSubGetDPArray() : Array { return statArray; }
    final function finSubSetDPArray(a:Array):* { statArray = a; }

    public function testFinSubDPArray(a:Array) : Array {
      this.finSubSetDPArray( a );
      return finSubGetDPArray();
    }

    public virtual function pubVirSubGetDPArray() : Array { return statArray; }
    public virtual function pubVirSubSetDPArray(a:Array):* { statArray = a; }

    public function testPubVirSubDPArray(a:Array) : Array {
      this.pubVirSubSetDPArray( a );
      return pubVirSubGetDPArray();
    }

  }
  public class DynExtDynamicClassStat extends DynExtDynamicClassStatInner {}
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
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static method from default method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testSubArray(arr)", arr, (EXTDCLASS.testSubArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static method from public method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubSubSetArray(arr), EXTDCLASS.pubSubGetArray()", arr, (EXTDCLASS.pubSubSetArray(arr), EXTDCLASS.pubSubGetArray()) );
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static method from private method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivSubArray(arr)", arr, EXTDCLASS.testPrivSubArray(arr) );
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static method from final method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testFinSubArray(arr)", arr, (EXTDCLASS.testFinSubArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static method from private final method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivFinSubArray(arr)", arr, (EXTDCLASS.testPrivFinSubArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static method from virtual method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testVirSubArray(arr)", arr, (EXTDCLASS.testVirSubArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static property from default method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testSubDPArray(arr)", arr, (EXTDCLASS.testSubDPArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static property from public method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubSubSetDPArray(arr), EXTDCLASS.pubSubGetDPArray()", arr, (EXTDCLASS.pubSubSetDPArray(arr), EXTDCLASS.pubSubGetDPArray()) );
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static property from private method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivSubDPArray(arr)", arr, (EXTDCLASS.testSubDPArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static property from final method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testFinSubDPArray(arr)", arr, (EXTDCLASS.testFinSubDPArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassStat();
      Assert.eq( "*** Access static property from public virtual method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPubVirSubDPArray(arr)", arr, (EXTDCLASS.testPubVirSubDPArray(arr)) );
    }
  }
}
