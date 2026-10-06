/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/DynExtDynamicClassFin.as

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

  dynamic class DynExtDynamicClassFinInner extends DynamicClass {

    function subGetArray() : Array { return this.getFinArray(); }
    function subSetArray(a:Array):* { this.setFinArray(a); }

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

    final function finSubGetArray() : Array { return this.getFinArray(); }
    final function finSubSetArray(a:Array):* { this.setFinArray(a); }

    public function testFinSubArray(a:Array) : Array {
      this.finSubSetArray(a);
      return this.finSubGetArray();
    }

    private final function finPrivSubGetArray() : Array { return this.getFinArray(); }
    private final function finPrivSubSetArray(a:Array):* { this.setFinArray(a); }

    public function testPrivFinSubArray(a:Array) : Array {
      this.finPrivSubSetArray(a);
      return this.finPrivSubGetArray();
    }

    virtual function virSubGetArray() : Array { return this.getFinArray(); }
    virtual function virSubSetArray(a:Array):* { this.setFinArray(a); }

    public function testVirSubArray(a:Array) : Array {
      this.virSubSetArray(a);
      return this.virSubGetArray();
    }

    function subGetDPArray() : Array { return finArray; }
    function subSetDPArray(a:Array):* { finArray = a; }

    public function testSubGetDPArray(a:Array) : Array {
      this.subSetDPArray(a);
      return this.subGetDPArray();
    }

    public function pubSubGetDPArray() : Array { return this.finArray; }
    public function pubSubSetDPArray(a:Array):* { this.finArray = a; }

    private function privSubGetDPArray() : Array { return this.finArray; }
    private function privSubSetDPArray(a:Array):* { this.finArray = a; }

    public function testPrivSubGetDPArray(a:Array) : Array {
      this.finSubSetDPArray(a);
      return this.finSubGetDPArray();
    }

    final function finSubGetDPArray() : Array { return finArray; }
    final function finSubSetDPArray(a:Array):* { finArray = a; }

    public function testFinSubGetDPArray(a:Array) : Array {
      this.finSubSetDPArray(a);
      return this.finSubGetDPArray();
    }

    public virtual function privVirSubGetDPArray() : Array { return finArray; }
    public virtual function privVirSubSetDPArray(a:Array):* { finArray = a; }

    public function testPrivVirSubGetDPArray(a:Array) : Array {
      this.privVirSubSetDPArray(a);
      return this.privVirSubGetDPArray();
    }

  }
  public class DynExtDynamicClassFin extends DynExtDynamicClassFinInner  {}
}

package {
  import cherry.test.Assert;
  import DynamicClass.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var EXTDCLASS = new DynExtDynamicClassFin();
      var arr = new Array(1, 2, 3);
      EXTDCLASS = new DynExtDynamicClassFin();
      Assert.eq( "*** Access final method from default method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testSubArray(arr)", arr, (EXTDCLASS.testSubArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassFin();
      Assert.eq( "*** Access final method from public method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubSubSetArray(arr), EXTDCLASS.pubSubGetArray()", arr, (EXTDCLASS.pubSubSetArray(arr), EXTDCLASS.pubSubGetArray()) );
      EXTDCLASS = new DynExtDynamicClassFin();
      Assert.eq( "*** Access final method from private method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivSubArray(arr)", arr, EXTDCLASS.testPrivSubArray(arr) );
      EXTDCLASS = new DynExtDynamicClassFin();
      Assert.eq( "*** Access final method from final method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testFinSubArray(arr)", arr, (EXTDCLASS.testFinSubArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassFin();
      Assert.eq( "*** Access final method from private final method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivFinSubArray(arr)", arr, (EXTDCLASS.testPrivFinSubArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassFin();
      Assert.eq( "*** Access final method from virtual method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testVirSubArray(arr)", arr, (EXTDCLASS.testVirSubArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassFin();
      Assert.eq( "*** Access final property from method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testSubGetDPArray(arr)", arr, (EXTDCLASS.testSubGetDPArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassFin();
      Assert.eq( "*** Access final property from public method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubSubSetDPArray(arr), EXTDCLASS.pubSubGetDPArray()", arr, (EXTDCLASS.pubSubSetDPArray(arr), EXTDCLASS.pubSubGetDPArray()) );
      EXTDCLASS = new DynExtDynamicClassFin();
      Assert.eq( "*** Access final property from private method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivSubGetDPArray(arr)", arr, (EXTDCLASS.testPrivSubGetDPArray(arr)) );
      EXTDCLASS = new DynExtDynamicClassFin();
      Assert.eq( "*** Access final property from private virtual method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivVirSubGetDPArray(arr)", arr, (EXTDCLASS.testPrivVirSubGetDPArray(arr)) );
    }
  }
}
