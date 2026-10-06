/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/DynExtDefaultClassPub.as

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

  dynamic class DynExtDefaultClassPubInner extends DefaultClass {

    function subGetArray() : Array { return this.getPubArray(); }
    function subSetArray(a:Array):* { this.setPubArray(a); }

    public function testSubArray(a:Array) : Array {
      this.subSetArray(a);
      return this.subGetArray();
    }

    public function pubSubGetArray() : Array { return this.getPubArray(); }
    public function pubSubSetArray(a:Array):* { this.setPubArray(a); }

    private function privSubGetArray() : Array { return this.getPubArray(); }
    private function privSubSetArray(a:Array):* { this.setPubArray(a); }

    public function testPrivSubArray(a:Array) : Array {
      this.privSubSetArray(a);
      return this.privSubGetArray();
    }

    final function finSubGetArray() : Array { return this.getPubArray(); }
    final function finSubSetArray(a:Array):* { this.setPubArray(a); }

    public function testFinSubArray(a:Array) : Array {
      this.finSubSetArray(a);
      return this.finSubGetArray();
    }

    public final function pubFinSubGetArray() : Array { return this.getPubArray(); }
    public final function pubFinSubSetArray(a:Array):* { this.setPubArray(a); }

    public function testPubFinSubArray(a:Array) : Array {
      this.pubFinSubSetArray(a);
      return this.pubFinSubGetArray();
    }

    private final function privFinSubGetArray() : Array { return this.getPubArray(); }
    private final function privFinSubSetArray(a:Array):* { this.setPubArray(a); }

    public function testPrivFinSubArray(a:Array) : Array {
      this.privFinSubSetArray(a);
      return this.privFinSubGetArray();
    }

    virtual function virSubGetArray() : Array { return this.getPubArray(); }
    virtual function virSubSetArray(a:Array):* { this.setPubArray(a); }

    public function testVirSubArray(a:Array) : Array {
      this.virSubSetArray(a);
      return this.virSubGetArray();
    }

    public virtual function pubVirSubGetArray() : Array { return this.getPubArray(); }
    public virtual function pubVirSubSetArray(a:Array):* { this.setPubArray(a); }

    public function testPubVirSubArray(a:Array) : Array {
      this.pubVirSubSetArray(a);
      return this.pubVirSubGetArray();
    }

    private virtual function privVirSubGetArray() : Array { return this.getPubArray(); }
    private virtual function privVirSubSetArray(a:Array):* { this.setPubArray(a); }

    public function testPrivVirSubArray(a:Array) : Array {
      this.pubVirSubSetArray(a);
      return this.pubVirSubGetArray();
    }

    function subGetDPArray() : Array { return this.pubArray; }
    function subSetDPArray(a:Array):* { this.pubArray = a; }

    public function testSubDPArray(a:Array) : Array {
      this.subSetDPArray(a);
      return this.subGetDPArray();
    }

    public function pubSubGetDPArray() : Array { return this.pubArray; }
    public function pubSubSetDPArray(a:Array):* { this.pubArray = a; }

    private function privSubGetDPArray() : Array { return this.pubArray; }
    private function privSubSetDPArray(a:Array):* { this.pubArray = a; }

    public function testPrivDPArray(a:Array) : Array {
      this.privSubSetDPArray(a);
      return this.privSubGetDPArray();
    }

    final function finSubGetDPArray() : Array { return this.pubArray; }
    final function finSubSetDPArray(a:Array):* { this.pubArray = a; }

    public function testFinDPArray(a:Array) : Array {
      this.finSubSetDPArray(a);
      return this.finSubGetDPArray();
    }

    public final function pubFinSubGetDPArray() : Array { return this.pubArray; }
    public final function pubFinSubSetDPArray(a:Array):* { this.pubArray = a; }

    public function testPubFinDPArray(a:Array) : Array {
      this.pubFinSubSetDPArray(a);
      return this.pubFinSubGetDPArray();
    }

    private final function privFinSubGetDPArray() : Array { return this.pubArray; }
    private final function privFinSubSetDPArray(a:Array):* { this.pubArray = a; }

    public function testPrivFinDPArray(a:Array) : Array {
      this.privFinSubSetDPArray(a);
      return this.pubFinSubGetDPArray();
    }

    virtual function virSubGetDPArray() : Array { return this.pubArray; }
    virtual function virSubSetDPArray(a:Array):* { this.pubArray = a; }

    public function testVirDPArray(a:Array) : Array {
      this.virSubSetDPArray(a);
      return this.virSubGetDPArray();
    }

    public virtual function pubVirSubGetDPArray() : Array { return this.pubArray; }
    public virtual function pubVirSubSetDPArray(a:Array):* { this.pubArray = a; }

    public function testPubVirDPArray(a:Array) : Array {
      this.pubFinSubSetDPArray(a);
      return this.pubFinSubGetDPArray();
    }

    private virtual function privVirSubGetDPArray() : Array { return this.pubArray; }
    private virtual function privVirSubSetDPArray(a:Array):* { this.pubArray = a; }

    public function testPrivVirDPArray(a:Array) : Array {
      this.privFinSubSetDPArray(a);
      return this.pubFinSubGetDPArray();
    }

  }

  public class DynExtDefaultClassPub extends DynExtDefaultClassPubInner  {}

}

package {
  import cherry.test.Assert;
  import DefaultClass.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var EXTDCLASS = new DynExtDefaultClassPub();
      var arr = new Array(10, 15, 20, 25, 30);
      Assert.eq( "*** Access from outside of class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.setPubArray(arr), EXTDCLASS.getPubArray", arr, (EXTDCLASS.setPubArray(arr), EXTDCLASS.getPubArray()) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public method from default method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testSubArray(arr)", arr, (EXTDCLASS.testSubArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public method from public method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubSubSetArray(arr), EXTDCLASS.pubSubGetArray()", arr, (EXTDCLASS.pubSubSetArray(arr), EXTDCLASS.pubSubGetArray()) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public method from private method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivSubArray(arr)", arr, EXTDCLASS.testPrivSubArray(arr) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public method from final method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testFinSubArray(arr)", arr, (EXTDCLASS.testFinSubArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public method from final method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPubFinSubArray(arr)", arr, (EXTDCLASS.testPubFinSubArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public method from final method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivFinSubArray(arr)", arr, (EXTDCLASS.testPrivFinSubArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public method from virtual method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testVirSubArray(arr)", arr, (EXTDCLASS.testVirSubArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public method from public virtual method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPubVirSubArray(arr)", arr, (EXTDCLASS.testPubVirSubArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public method from private virtual method of sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivVirSubArray(arr)", arr, (EXTDCLASS.testPrivVirSubArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public property from outside the class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubArray = arr", arr, (EXTDCLASS.pubArray = arr, EXTDCLASS.pubArray) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public property from default method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testSubDPArray(arr)", arr, (EXTDCLASS.testSubDPArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public property from public method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.pubSubSetDPArray(arr), EXTDCLASS.pubSubGetDPArray()", arr, (EXTDCLASS.pubSubSetDPArray(arr), EXTDCLASS.pubSubGetDPArray()) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public property from private method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivDPArray(arr)", arr, (EXTDCLASS.testPrivDPArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public property from final method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testFinDPArray(arr)", arr, (EXTDCLASS.testFinDPArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public property from public final method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPubFinDPArray(arr)", arr, (EXTDCLASS.testPubFinDPArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public property from private final method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivFinDPArray(arr)", arr, (EXTDCLASS.testPrivFinDPArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public property from final method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testVirDPArray(arr)", arr, (EXTDCLASS.testVirDPArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public property from public final method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPubVirDPArray(arr)", arr, (EXTDCLASS.testPubVirDPArray(arr)) );
      EXTDCLASS = new DynExtDefaultClassPub();
      Assert.eq( "*** Access public property from private final method in sub class ***", 1, 1 );
      Assert.eq( "EXTDCLASS.testPrivVirDPArray(arr)", arr, (EXTDCLASS.testPrivVirDPArray(arr)) );
    }
  }
}
