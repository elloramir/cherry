/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/FinExtDefaultClassPub.as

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

package DefaultClass{

  import DefaultClass.*;

  final class FinExtDefaultClassPub extends DefaultClass {

    function subSetArray( a:Array ):*  { setPubArray( a ); }
    function subGetArray() : Array { return getPubArray(); }

    function dynSubSetArray( a:Array ):*  { setPubArray( a ); }
    function dynSubGetArray() : Array { return getPubArray(); }

    public function pubSubSetArray( a:Array ):* { setPubArray( a ); }
    public function pubSubGetArray() : Array { return getPubArray(); }

    final function finSubSetArray( a:Array ):*  { setPubArray( a ); }
    final function finSubGetArray() : Array { return getPubArray(); }

    virtual function virSubSetArray( a:Array ):* { setPubArray( a ); }
    virtual function virSubGetArray() : Array { return getPubArray(); }

    private function privSubSetArray( a:Array ):* { setPubArray( a ); }
    private function privSubGetArray() : Array { return getPubArray(); }

    public function testPrivSubArray( a:Array ) : Array {
      this.privSubSetArray( a );
      return this.privSubGetArray();
    }

    public function pubDynSubSetArray( a:Array ):* { setPubArray( a ); }
    public function pubDynSubGetArray() : Array { return getPubArray(); }

    public final function pubFinSubSetArray( a:Array ):*  { setPubArray( a ); }
    final public function pubFinSubGetArray() : Array { return getPubArray(); }

    public virtual function pubVirSubSetArray( a:Array ):* { setPubArray( a ); }
    virtual public function pubVirSubGetArray() : Array { return getPubArray(); }

    final function dynFinSubSetArray( a:Array ):*  { setPubArray( a ); }
    final function dynFinSubGetArray() : Array { return getPubArray(); }

    virtual function dynVirSubSetArray( a:Array ):* { setPubArray( a ); }
    virtual function dynVirSubGetArray() : Array { return getPubArray(); }

    private function dynPrivSubSetArray( a:Array ):* { setPubArray( a ); }
    private function dynPrivSubGetArray() : Array { return getPubArray(); }

    public function testPrivDynSubArray( a:Array ) : Array {
      this.dynPrivSubSetArray( a );
      return this.dynPrivSubGetArray();
    }

    final private function finPrivSubSetArray( a:Array ):* { setPubArray( a ); }
    private final function finPrivSubGetArray() : Array { return getPubArray(); }

    public function testPrivFinSubArray( a:Array ) : Array {
      this.finPrivSubSetArray( a );
      return this.finPrivSubGetArray();
    }

    private static function privStatSubSetArray( a:Array ):* { setPubArray( a ); }
    static private function privStatSubGetArray() : Array { return getPubArray(); }

    public function testPrivStatSubArray( a:Array ) : Array {
      this.privStatSubSetArray( a );
      return this.privStatSubGetArray();
    }

    private virtual function privVirSubSetArray( a:Array ):* { setPubArray( a ); }
    virtual private function privVirSubGetArray() : Array { return getPubArray(); }

    public function testPrivVirSubArray( a:Array ) : Array {
      this.privVirSubSetArray( a );
      return this.privVirSubGetArray();
    }

    function subSetDPArray( a:Array ):* { pubArray = a; }
    function subGetDPArray() : Array { return pubArray; }

    function dynSubSetDPArray( a:Array ):* { pubArray = a; }
    function dynSubGetDPArray() : Array { return pubArray; }

    public function pubSubSetDPArray( a:Array ):* { pubArray = a; }
    public function pubSubGetDPArray() : Array { return pubArray; }

    private function privSubSetDPArray( a:Array ):* { pubArray = a; }
    private function privSubGetDPArray() : Array { return pubArray; }

    public function testPrivSubDPArray( a:Array ) : Array {
      privSubSetDPArray( a );
      return privSubGetDPArray();
    }

    static function statSubSetDPArray( a:Array ):* { pubArray = a; }
    static function statSubGetDPArray() : Array { return pubArray; }

    final function finSubSetDPArray( a:Array ):* { pubArray = a; }
    final function finSubGetDPArray() : Array { return pubArray; }

    virtual function virSubSetDPArray( a:Array ):* { pubArray = a; }
    virtual function virSubGetDPArray() : Array { return pubArray; }

    public static function pubStatSubSetDPArray( a:Array ):* { pubArray = a; }
    public static function pubStatSubGetDPArray() : Array { return pubArray; }

    private static function privStatSubSetDPArray( a:Array ):* { pubArray = a; }
    private static function privStatSubGetDPArray() : Array { return pubArray; }

    public function testPrivStatSubDPArray( a:Array ) : Array {
      privStatSubSetDPArray( a );
      return privStatSubGetDPArray();
    }

  }

  var EXTDCLASS = new FinExtDefaultClassPub();

  public function subSetArray( a:Array ):*  { EXTDCLASS.subSetArray( a ); }
  public function subGetArray() : Array  { return EXTDCLASS.subGetArray(); }

  public function dynSubSetArray( a:Array ):*  { EXTDCLASS.dynSubSetArray( a ); }
  public function dynSubGetArray() : Array  { return EXTDCLASS.dynSubGetArray(); }

  public function pubSubSetArray( a:Array ):*  { EXTDCLASS.pubSubSetArray( a ); }
  public function pubSubGetArray() : Array  { return EXTDCLASS.pubSubGetArray(); }

  public function testPrivSubArray( a:Array ) : Array  { return EXTDCLASS.testPrivSubArray( a ); }

  public function finSubSetArray( a : Array ):*  { EXTDCLASS.finSubSetArray( a ); }
  public function finSubGetArray() : Array  { return EXTDCLASS.finSubGetArray(); }

  public function virSubSetArray( a : Array ):*  { EXTDCLASS.virSubSetArray( a ); }
  public function virSubGetArray() : Array  { return EXTDCLASS.virSubGetArray(); }

  public function pubDynSubSetArray( a:Array ):*  { EXTDCLASS.dynSubSetArray( a ); }
  public function pubDynSubGetArray() : Array  { return EXTDCLASS.pubDynSubGetArray(); }

  public function pubFinSubSetArray( a : Array ):*  { EXTDCLASS.pubFinSubSetArray( a ); }
  public function pubFinSubGetArray() : Array  { return EXTDCLASS.pubFinSubGetArray(); }

  public function pubVirSubSetArray( a : Array ):*  { EXTDCLASS.pubVirSubSetArray( a ); }
  public function pubVirSubGetArray() : Array  { return EXTDCLASS.pubVirSubGetArray(); }

  public function testPrivDynSubArray( a:Array ) : Array  { return EXTDCLASS.testPrivDynSubArray( a ); }

  public function dynFinSubSetArray( a : Array ):*  { EXTDCLASS.dynFinSubSetArray( a ); }
  public function dynFinSubGetArray() : Array  { return EXTDCLASS.dynFinSubGetArray(); }

  public function dynVirSubSetArray( a : Array ):*  { EXTDCLASS.dynVirSubSetArray( a ); }
  public function dynVirSubGetArray() : Array  { return EXTDCLASS.dynVirSubGetArray(); }

  public function testPrivFinSubArray( a:Array ) : Array  { return EXTDCLASS.testPrivFinSubArray( a ); }

  public function testPrivStatSubArray( a:Array ) : Array  { return EXTDCLASS.testPrivStatSubArray( a ); }

  public function testPrivVirSubArray( a:Array ) : Array  { return EXTDCLASS.testPrivVirSubArray( a ); }

  public function subSetDPArray( a:Array ):* { EXTDCLASS.subSetDPArray(a); }
  public function subGetDPArray() : Array { return EXTDCLASS.subGetDPArray(); }

  public function dynSubSetDPArray( a:Array ):* { EXTDCLASS.dynSubSetDPArray(a); }
  public function dynSubGetDPArray() : Array { return EXTDCLASS.dynSubGetDPArray(); }

  public function pubSubSetDPArray( a:Array ):* { EXTDCLASS.pubSubSetDPArray(a); }
  public function pubSubGetDPArray() : Array { return EXTDCLASS.pubSubGetDPArray(); }

  public function testPrivSubDPArray( a:Array ):Array { return EXTDCLASS.testPrivSubDPArray(a) }

  public function statSubSetDPArray( a:Array ):* { FinExtDefaultClassPub.statSubSetDPArray(a); }
  public function statSubGetDPArray() : Array { return FinExtDefaultClassPub.statSubGetDPArray(); }

  public function finSubSetDPArray( a:Array ):* { EXTDCLASS.finSubSetDPArray(a); }
  public function finSubGetDPArray() : Array { return EXTDCLASS.finSubGetDPArray(); }

  public function virSubSetDPArray( a:Array ):* { EXTDCLASS.virSubSetDPArray(a); }
  public function virSubGetDPArray() : Array { return EXTDCLASS.virSubGetDPArray(); }

  public function pubStatSubSetDPArray( a:Array ):* { FinExtDefaultClassPub.pubStatSubSetDPArray(a); }
  public function pubStatSubGetDPArray() : Array { return FinExtDefaultClassPub.pubStatSubGetDPArray(); }

  public function testPrivStatSubDPArray( a:Array ) : Array { return EXTDCLASS.testPrivStatSubDPArray(a); }

}

package {
  import cherry.test.Assert;
  import DefaultClass.*;
  import cherry.test.Assert;
  var array:*;
  var pubArray:*;

  public class Main {
    public function Main() {
      var arr = new Array(1, 2, 3);
      Assert.eq( "*** Access default method from default method of sub class ***", 1, 1 );
      Assert.eq( "subSetArray( arr ), subGetArray()", arr, ( subSetArray( arr ), subGetArray() ) );
      Assert.eq( "*** Acess default method from dynamic method of sub class ***", 1, 1 );
      Assert.eq( "dynSubSetArray( arr ), dynSubGetArray()", arr, ( dynSubSetArray( arr ), dynSubGetArray()) );
      Assert.eq( "*** Access default method from public method of sub class ***", 1, 1 );
      Assert.eq( "pubSubSetArray( arr ), pubSubGetArray()", arr, ( pubSubSetArray( arr ), pubSubGetArray()) );
      Assert.eq( "*** Access default method from private method of sub class ***", 1, 1 );
      Assert.eq( "testPrivSubArray( arr )", arr, testPrivSubArray( arr ) );
      Assert.eq( "*** Access default method from static method of sub class ***", 1, 1 );
      Assert.eq( "*** Static Method cannot access any other methods except static methods of the parent class ***", 1, 1 );
      Assert.eq( "*** Access default method from final method of sub class ***", 1, 1 );
      Assert.eq( "finSubSetArray( arr ), finSubGetArray()", arr, ( finSubSetArray( arr ), finSubGetArray() ) );
      Assert.eq( "*** Access default method from virtual method of sub class ***", 1, 1 );
      Assert.eq( "virSubSetArray( arr ), virSubSetArray()", arr, ( virSubSetArray( arr ), virSubGetArray() ) );
      Assert.eq( "*** Acess default method from public dynamic method of sub class ***", 1, 1 );
      Assert.eq( "pubDynSubSetArray( arr ), pubDynSubGetArray()", arr, ( pubDynSubSetArray( arr ), pubDynSubGetArray()) );
      Assert.eq( "*** Access default method from public static method of sub class ***", 1, 1 );
      Assert.eq( "*** Static Method cannot access any other methods except static methods of the parent class ***", 1, 1 );
      Assert.eq( "*** Access default method from public final method of sub class ***", 1, 1 );
      Assert.eq( "pubFinSubSetArray( arr ), pubFinSubGetArray()", arr, ( pubFinSubSetArray( arr ), pubFinSubGetArray() ) );
      Assert.eq( "*** Access default method from public virtual method of sub class ***", 1, 1 );
      Assert.eq( "pubVirSubSetArray( arr ), pubVirSubSetArray()", arr, ( pubVirSubSetArray( arr ), pubVirSubGetArray() ) );
      Assert.eq( "*** Access default method from final private method of sub class ***", 1, 1 );
      Assert.eq( "testPrivFinSubArray( arr )", arr, testPrivFinSubArray( arr ) );
      Assert.eq( "*** Access default method from final static method of sub class ***", 1, 1 );
      Assert.eq( "*** Static Method cannot access any other methods except static methods of the parent class ***", 1, 1 );
      Assert.eq( "*** Access default method from private static method of sub class ***", 1, 1 );
      Assert.eq( "*** Static Method cannot access any other methods except static methods of the parent class ***", 1, 1 );
      Assert.eq( "*** Access default method from private virtual method of sub class ***", 1, 1 );
      Assert.eq( "testPrivVirSubArray( arr )", arr, testPrivVirSubArray( arr ) );
      Assert.eq( "*** Access public property from outside the class ***", 1, 1 );
      Assert.eq( "pubArray = arr", arr, (pubArray = arr, pubArray) );
      Assert.eq( "*** Access default property from outside the class ***", 1, 1 );
      Assert.eq( "array = arr", arr, (array = arr, array) );
      Assert.eq( "*** Access default property from default method of sub class ***", 1, 1 );
      Assert.eq( "subSetDPArray( arr ), subGetDPArray()", arr, ( subSetDPArray( arr ), subGetDPArray() ) );
      Assert.eq( "*** Access default property from dynamic method of sub class ***", 1, 1 );
      Assert.eq( "dynSubSetDPArray( arr ), dynSubGetDPArray()", arr, ( dynSubSetDPArray( arr ), dynSubGetDPArray() ) );
      Assert.eq( "*** Access default property from public method of sub class ***", 1, 1 );
      Assert.eq( "pubSubSetDPArray( arr ), pubSubGetDPArray()", arr, ( pubSubSetDPArray( arr ), pubSubGetDPArray() ) );
      Assert.eq( "*** Access default property from private method of sub class ***", 1, 1 );
      Assert.eq( "testPrivSubDPArray( arr )", arr, testPrivSubDPArray( arr ) );
      Assert.eq( "*** Access default property from static method of sub class ***", 1, 1 );
      Assert.eq( "statSubSetDPArray( arr ), statSubGetDPArray()", arr, ( statSubSetDPArray( arr ), statSubGetDPArray() ) );
      Assert.eq( "*** Access default property from final method of sub class ***", 1, 1 );
      Assert.eq( "finSubSetDPArray( arr ), finSubGetDPArray()", arr, ( finSubSetDPArray( arr ), finSubGetDPArray() ) );
      Assert.eq( "*** Access default property from private virtual method of sub class ***", 1, 1 );
      Assert.eq( "virSubSetDPArray( arr ), virSubGetDPArray()", arr, ( virSubSetDPArray( arr ), virSubGetDPArray() ) );
      Assert.eq( "*** Access default property from public static method of sub class ***", 1, 1 );
      Assert.eq( "pubStatSubSetDPArray( arr ), pubStatSubGetDPArray()", arr, ( pubStatSubSetDPArray( arr ), pubStatSubGetDPArray() ) );
      Assert.eq( "*** Access default property from private static method of sub class ***", 1, 1 );
      Assert.eq( "testPrivStatSubDPArray( arr )", arr, testPrivStatSubDPArray( arr ) );
    }
  }
}
