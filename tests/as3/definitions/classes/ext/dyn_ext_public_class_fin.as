/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/DynExtPublicClassFin.as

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

  dynamic class DynExtPublicClassFinInner extends PublicClass {

    function subGetArray() : Array { return this.getFinArray(); }
    function subSetArray(a:Array):*  { this.setFinArray(a); }

    public function testSubArray(a:Array) : Array {
      this.subSetArray(a);
      return this.subGetArray();
    }

    public function pubSubGetArray() : Array { return this.getFinArray(); }
    public function pubSubSetArray(a:Array):* { this.setFinArray(a); }

    private function privSubGetArray() : Array { return this.getFinArray(); }
    private function privSubSetArray(a:Array):* { this.setFinArray(a); }

    public function testPrivSubArray(a:Array) : Array {
      this.privSubSetArray(a);
      return this.privSubGetArray();
    }

    static function statSubGetArray() : Array { return getStatArray(); }
    static function statSubSetArray(a:Array):* { setStatArray(a); }

    public static function pubStatSubGetArray() : Array { return getStatArray(); }
    public static function pubStatSubSetArray(a:Array):* { setStatArray(a); }

    private static function privStatSubGetArray() : Array { return getStatArray(); }
    private static function privStatSubSetArray(a:Array):* { setStatArray(a); }

    public function testPrivStatSubArray(a:Array) : Array {
      privStatSubSetArray(a);
      return privStatSubGetArray();
    }

    final function finSubGetArray() : Array { return this.getFinArray(); }
    final function finSubSetArray(a:Array):*  { this.setFinArray(a); }

    public function testFinSubArray(a:Array) : Array {
      this.finSubSetArray(a);
      return finSubGetArray();
    }

    public final function pubFinSubGetArray() : Array { return this.getFinArray(); }
    public final function pubFinSubSetArray(a:Array):*  { this.setFinArray(a); }

    private final function privFinSubGetArray() : Array { return this.getFinArray(); }
    private final function privFinSubSetArray(a:Array):*  { this.setFinArray(a); }

    public function testPrivFinSubArray(a:Array) : Array {
      this.privFinSubSetArray(a);
      return privFinSubGetArray();
    }

    function subGetDPArray() : Array { return finArray; }
    function subSetDPArray(a:Array):* { finArray = a; }

    public function testSubDPArray(a:Array) : Array {
      this.subSetDPArray(a);
      return subGetDPArray();
    }

    public function pubSubGetDPArray() : Array { return this.finArray; }
    public function pubSubSetDPArray(a:Array):* { this.finArray = a; }

    private function privSubGetDPArray() : Array { return this.finArray; }
    private function privSubSetDPArray(a:Array):* { this.finArray = a; }

    public function testPrivSubDPArray(a:Array) : Array {
      this.privSubSetDPArray(a);
      return privSubGetDPArray();
    }

    static function statSubGetSPArray() : Array { return statArray; }
    static function statSubSetSPArray(a:Array):* { statArray = a; }

    public static function pubStatSubGetSPArray() : Array { return statArray; }
    public static function pubStatSubSetSPArray(a:Array):* { statArray = a; }

    private static function privStatSubGetSPArray() : Array { return statArray; }
    private static function privStatSubSetSPArray(a:Array):* { statArray = a; }

    public function testPrivStatSubPArray(a:Array) : Array {
      privStatSubSetSPArray( a );
      return privStatSubGetSPArray();
    }

    final function finSubGetDPArray() : Array { return this.finArray; }
    final function finSubSetDPArray(a:Array):* { this.finArray = a; }

    public function testFinSubDPArray(a:Array) : Array {
      this.finSubSetDPArray(a);
      return finSubGetDPArray();
    }

    virtual function virSubGetDPArray() : Array { return this.finArray; }
    virtual function virSubSetDPArray(a:Array):* { this.finArray = a; }

    public function testVirSubDPArray(a:Array) : Array {
      this.virSubSetDPArray(a);
      return virSubGetDPArray();
    }

    private virtual function virPrivSubGetDPArray() : Array { return this.finArray; }
    private virtual function virPrivSubSetDPArray(a:Array):* { this.finArray = a; }

    public function testPrivVirSubDPArray(a:Array) : Array {
      this.virPrivSubSetDPArray(a);
      return virPrivSubGetDPArray();
    }

  }
  public class DynExtPublicClassFin extends DynExtPublicClassFinInner {}
}

package {
  import cherry.test.Assert;
  import PublicClass.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var DYNEXTDCLASS = new DynExtPublicClassFin();
      var arr = new Array(1, 2, 3);
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final method from default method of sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testSubArray(arr)", arr, (DYNEXTDCLASS.testSubArray(arr)) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final method from public method of sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.pubSubSetArray(arr), DYNEXTDCLASS.pubSubGetArray()", arr, (DYNEXTDCLASS.pubSubSetArray(arr), DYNEXTDCLASS.pubSubGetArray()) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final method from private method of sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testPrivSubArray(arr)", arr, DYNEXTDCLASS.testPrivSubArray(arr) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final method from final method of sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testFinSubArray(arr)", arr, (DYNEXTDCLASS.testFinSubArray(arr)) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final method from public final method of sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.pubFinSubSetArray(arr), DYNEXTDCLASS.pubFinSubGetArray()", arr, (DYNEXTDCLASS.pubFinSubSetArray(arr), DYNEXTDCLASS.pubFinSubGetArray()) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final method from private final method of sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testPrivFinSubArray(arr)", arr, (DYNEXTDCLASS.testPrivFinSubArray(arr)) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final property from method in sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testSubDPArray(arr)", arr, (DYNEXTDCLASS.testSubDPArray(arr)) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final property from public method in sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.pubSubSetDPArray(arr), DYNEXTDCLASS.pubSubGetDPArray()", arr, (DYNEXTDCLASS.pubSubSetDPArray(arr), DYNEXTDCLASS.pubSubGetDPArray()) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final property from private method in sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testPrivSubDPArray(arr)", arr, (DYNEXTDCLASS.testPrivSubDPArray(arr)) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final property from final method in sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testFinSubDPArray(arr)", arr, (DYNEXTDCLASS.testFinSubDPArray(arr)) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final property from virtual method in sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testVirSubDPArray(arr)", arr, (DYNEXTDCLASS.testVirSubDPArray(arr)) );
      DYNEXTDCLASS = new DynExtPublicClassFin();
      Assert.eq( "*** Access final property from private virtual method in sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testPrivVirSubDPArray(arr)", arr, (DYNEXTDCLASS.testVirSubDPArray(arr)) );
    }
  }
}
