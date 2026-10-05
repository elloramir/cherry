/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/PubFinExtDefaultClass.as

package DefaultClass {

  class DefaultClassInner {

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

    var overLoadVar:*;
    public var pubOverLoadVar:*;
    private var privOverLoadVar:*;
    static var statOverLoadVar:*;
    public static var pubStatOverLoadVar:*;
    private static var privStatOverLoadVar:*;

    function DefaultClass() {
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
      s:String
      ):* {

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

    function overLoad():* { return "This is the parent class"; }
    public function pubOverLoad():* { return "This is the parent class"; }
    private function privOverLoad():* { return "This is the parent class"; }
    static function statOverLoad():* { return "This is the parent class"; }
    public static function pubStatOverLoad():* { return "This is the parent class"; }
    private static function privStatOverLoad():* { return "This is the parent class"; }
  }

  public class DefaultClass extends DefaultClassInner {}

}

package DefaultClass {

  import DefaultClass.*

  public final class PubFinExtDefaultClass extends DefaultClass {

    function subGetArray() : Array { return this.getArray(); }
    function subSetArray(a:Array):* { this.setArray(a); }

    public function pubSubGetArray() : Array { return this.getArray(); }
    public function pubSubSetArray(a:Array):* { this.setArray(a); }

    public function testSubGetSetArray(a:Array) : Array {
      this.subSetArray(a);
      return this.subGetArray();
    }

    private function privSubGetArray() : Array { return this.getArray(); }
    private function privSubSetArray(a:Array):* { this.setArray(a); }

    public function testPrivSubArray(a:Array) : Array {
      this.privSubSetArray(a);
      return this.privSubGetArray();
    }

    final function finGetArray() : Array { return this.getArray(); }
    final function finSetArray(a:Array):* { this.setArray(a); }

    public function testFinSubArray(a:Array) : Array {
      this.subSetArray(a);
      return this.subGetArray();
    }

    static function statGetArray() : Array { return getArray(); }
    static function statSetArray(a:Array):* { setArray(a); }

    public function testStatSubArray(a:Array) : Array {
      this.statSetArray(a);
      return this.statGetArray();
    }

    public final function pubFinSubGetArray() : Array { return this.getArray(); }
    final public function pubFinSubSetArray(a:Array):* { this.setArray(a); }

    private final function privFinSubGetArray() : Array { return this.getArray(); }
    final private function privFinSubSetArray(a:Array):* { this.setArray(a); }

    public function testPrivFinSubArray(a:Array):Array {
      this.privFinSubSetArray(a);
      return this.privFinSubGetArray();
    }

    virtual function virtSubGetArray() : Array { return this.getArray(); }
    virtual function virtSubSetArray(a:Array):* { this.setArray(a); }

    public function testVirtSubArray(a:Array) : Array {
      this.virtSubSetArray(a);
      return this.virtSubGetArray();
    }

    virtual public function pubVirtSubGetArray() : Array { return this.getArray(); }
    public virtual function pubVirtSubSetArray(a:Array):* { this.setArray(a); }

    virtual private function privVirtSubGetArray() : Array { return this.getArray(); }
    private virtual function privVirtSubSetArray(a:Array):* { this.setArray(a); }

    public function testPrivVirtSubArray(a:Array) : Array {
      this.privVirtSubSetArray(a);
      return this.privVirtSubGetArray();
    }

    function subGetDPArray() : Array { return array; }
    function subSetDPArray(a:Array):* { array = a; }

    public function testSubGetSetDPArray(a:Array) : Array {
      this.subSetDPArray(a);
      return this.subGetDPArray();
    }

    public function pubSubGetDPArray() : Array { return array; }
    public function pubSubSetDPArray(a:Array):* { array = a; }

    private function privSubGetDPArray() : Array { return array; }
    private function privSubSetDPArray(a:Array):* { array = a; }

    public function testPrivSubDPArray(a:Array) : Array {
      this.privSubSetDPArray(a);
      return this.privSubGetDPArray();
    }

    final function finSubGetDPArray() : Array { return array; }
    final function finSubSetDPArray(a:Array):* { array = a; }

    public function testFinSubDPArray(a:Array) : Array {
      this.finSubSetDPArray(a);
      return this.finSubGetDPArray();
    }

    virtual function virtSubGetDPArray() : Array { return array; }
    virtual function virtSubSetDPArray(a:Array):* { array = a; }

    public function testVirtSubDPArray(a:Array) : Array {
      this.virtSubSetDPArray(a);
      return this.virtSubGetDPArray();
    }

    public virtual function pubVirtSubGetDPArray() : Array { return array; }
    virtual public function pubVirtSubSetDPArray(a:Array):* { array = a; }

    private final function privFinSubGetDPArray() : Array { return array; }
    final private function privFinSubSetDPArray(a:Array):* { array = a; }

    public function testPrivFinSubDPArray(a:Array):Array {
      this.privFinSubSetDPArray(a);
      return this.privFinSubGetDPArray();
    }

    private virtual function privVirtSubGetDPArray() : Array { return array; }
    virtual private function privVirtSubSetDPArray(a:Array):* { array = a; }

    public function testPrivVirtSubDPArray(a:Array):Array {
      this.privVirtSubSetDPArray(a);
      return this.privVirtSubGetDPArray();
    }

    public final function pubFinSubGetDPArray() : Array { return array; }
    final public function pubFinSubSetDPArray(a:Array):* { array = a; }

  }

}

package {
  import cherry.test.Assert;
  import DefaultClass.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var DYNEXTDCLASS = new PubFinExtDefaultClass();
      var arr = new Array(10, 15, 20, 25, 30);
      Assert.eq( "*** Access Default Method from Default method of sub class  ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testSubGetSetArray(arr)", arr, (DYNEXTDCLASS.testSubGetSetArray(arr)) );
      arr = new Array(1, 5);
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "*** Access default method from public method of sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.pubSubSetArray(arr), DYNEXTDCLASS.pubSubGetArray()", arr, (DYNEXTDCLASS.pubSubSetArray(arr), DYNEXTDCLASS.pubSubGetArray()) );
      arr = new Array(2, 4, 6);
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "*** Access default method from private method of sub class ***", 1, 1 );
      Assert.eq( "DYNEXTDCLASS.testPrivSubArray(arr)", arr, DYNEXTDCLASS.testPrivSubArray(arr) );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' method from 'final' method of sub class", arr, (DYNEXTDCLASS.testFinSubArray(arr)) );
      arr = new Array( 1, 2, 3 );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' method from 'public final' method of sub class", arr,
        (DYNEXTDCLASS.pubFinSubSetArray(arr), DYNEXTDCLASS.pubFinSubGetArray()) );
      arr = new Array( 4, 5 );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' method from 'private final' method of sub class", arr, (DYNEXTDCLASS.testPrivFinSubArray(arr)) );
      arr = new Array( 6, 7 );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' method from 'private' method of sub class", arr, DYNEXTDCLASS.testPrivSubArray(arr) );
      Assert.eq( "access 'default' method from 'virtual' method of sub class", arr,
        DYNEXTDCLASS.testVirtSubArray(arr) );
      Assert.eq( "access 'default' method from 'public virtual' method of sub class", arr,
        (DYNEXTDCLASS.pubVirtSubSetArray(arr), DYNEXTDCLASS.pubVirtSubGetArray()) );
      Assert.eq( "access 'default' method from 'private virtual' method of sub class", arr,
        DYNEXTDCLASS.testPrivVirtSubArray(arr) );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' property from 'default' method of sub class", arr,
        (DYNEXTDCLASS.testSubGetSetDPArray(arr)) );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' property from 'final' method of sub class", arr,
        (DYNEXTDCLASS.testFinSubDPArray(arr)) );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' property from 'virtual' method of sub class", arr,
        (DYNEXTDCLASS.testVirtSubDPArray(arr)) );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' property from 'public' method of sub class", arr,
        (DYNEXTDCLASS.pubSubSetDPArray(arr), DYNEXTDCLASS.pubSubGetDPArray()) );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' property from 'private' method of sub class", arr,
        (DYNEXTDCLASS.testPrivSubDPArray(arr)) );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' property from 'public final' method of sub class", arr,
        (DYNEXTDCLASS.pubFinSubSetDPArray(arr), DYNEXTDCLASS.pubFinSubGetDPArray()) );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' property from 'public virtual' method of sub class", arr,
        (DYNEXTDCLASS.pubVirtSubSetDPArray(arr), DYNEXTDCLASS.pubVirtSubGetDPArray()) );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' property from 'private final' method of sub class", arr,
        (DYNEXTDCLASS.testPrivFinSubDPArray(arr)) );
      DYNEXTDCLASS = new PubFinExtDefaultClass();
      Assert.eq( "access 'default' property from 'private virtual' method of sub class", arr,
        (DYNEXTDCLASS.testPrivVirtSubDPArray(arr)) );
    }
  }
}
