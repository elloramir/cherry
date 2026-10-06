/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/e11_9_4.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;
  var x:*;
  var y:*;
  var z:*;

  class AObj {
    function AObj() {}
  }
  class MyObject {
    var value:*;
    function MyObject(value:*) { this.value = value; }
    public function valueOf():* { return value; }
  }
  function getTestCases():* {
    var array = new Array();
    var item = 0;

    array[item++] = Assert.eq(     "void 0 === void 0",        true,   void 0 === void 0 );
    array[item++] = Assert.eq(     "null === null",          true,   null === null );

    array[item++] = Assert.eq(     "NaN === NaN",             false,  Number.NaN === Number.NaN );
    array[item++] = Assert.eq(     "NaN === 0",               false,  Number.NaN === 0 );
    array[item++] = Assert.eq(     "0 === NaN",               false,  0 === Number.NaN );
    array[item++] = Assert.eq(     "NaN === Infinity",        false,  Number.NaN === Number.POSITIVE_INFINITY );
    array[item++] = Assert.eq(     "Infinity === NaN",        false,  Number.POSITIVE_INFINITY === Number.NaN );

    var bn = (12345.6789 === 12345.678900);
    array[item++] = Assert.eq(     "12345.6789 === 12345.678900",   true,   bn);
    array[item++] = Assert.eq(     "Number.MAX_VALUE === Number.MAX_VALUE",   true,   Number.MAX_VALUE === Number.MAX_VALUE );
    array[item++] = Assert.eq(     "Number.MIN_VALUE === Number.MIN_VALUE",   true,   Number.MIN_VALUE === Number.MIN_VALUE );
    array[item++] = Assert.eq(     "Number.POSITIVE_INFINITY === Number.POSITIVE_INFINITY",   true,   Number.POSITIVE_INFINITY === Number.POSITIVE_INFINITY );
    array[item++] = Assert.eq(     "Number.NEGATIVE_INFINITY === Number.NEGATIVE_INFINITY",   true,   Number.NEGATIVE_INFINITY === Number.NEGATIVE_INFINITY );

    array[item++] = Assert.eq(     "0 === 0",                 true,   0 === 0 );
    array[item++] = Assert.eq(     "0 === -0",                true,   0 === -0 );
    array[item++] = Assert.eq(     "-0 === 0",                true,   -0 === 0 );
    var b0 = (-0 === -0);
    array[item++] = Assert.eq(     "-0 === -0",               true,   b0);

    array[item++] = Assert.eq(     "0.9 === 1",               false,  0.9 === 1 );
    array[item++] = Assert.eq(     "0.999999 === 1",          false,  0.999999 === 1 );
    array[item++] = Assert.eq(     "0.9999999999 === 1",      false,  0.9999999999 === 1 );
    array[item++] = Assert.eq(     "0.9999999999999 === 1",   false,  0.9999999999999 === 1 );

    array[item++] = Assert.eq(     "'hello' === 'hello'",         true,   "hello" === "hello" );
    array[item++] = Assert.eq(     "'helloWorld' === 'hello'",    false,   "helloWorld" === "hello" );

    array[item++] = Assert.eq(     "true === true",               true,   true === true );
    array[item++] = Assert.eq(     "false === false",             true,   false === false );
    array[item++] = Assert.eq(     "true === false",              false,  true === false );
    array[item++] = Assert.eq(     "false === true",              false,  false === true );

    var myobj1 = new MyObject(true);
    var myobj2 = myobj1;
    array[item++] = Assert.eq(     "var myobj1 = new MyObject(true); var myobj2 = myobj1; myobj1 === myobj2",  true,  myobj1 === myobj2 );
    array[item++] = Assert.eq(     "new MyObject(true) === new MyObject(true)",   false,  new MyObject(true) === new MyObject(true) );
    array[item++] = Assert.eq(     "new Boolean(true) === new Boolean(true)",     true,  new Boolean(true) === new Boolean(true) );
    array[item++] = Assert.eq(     "new Boolean(false) === new Boolean(false)",   true,  new Boolean(false) === new Boolean(false) );

    x = new MyObject(true); y = x; z = x;
    array[item++] = Assert.eq(     "x = new MyObject(true); y = x; z = x; z === y",   true,   z === y );
    x = new MyObject(false); y = x; z = x;
    array[item++] = Assert.eq(     "x = new MyObject(false); y = x; z = x; z === y",  true,  z === y );
    x = new Boolean(true); y = x; z = x;
    array[item++] = Assert.eq(     "x = new Boolean(true); y = x; z = x; z === y",   true,  z === y );
    x = new Boolean(false); y = x; z = x;
    array[item++] = Assert.eq(    "x = new Boolean(false); y = x; z = x; z === y",   true,  z === y );

    array[item++] = Assert.eq(     "new String(\"string\") === new String(\"string\")",     true,  new String("string") === new String("string") );
    array[item++] = Assert.eq(     "new String(\"string\") === \"string\"",   true,  new String("string") === "string" );

    array[item++] = Assert.eq(     "null === void 0",             false,   null === void 0 );
    array[item++] = Assert.eq(     "void 0 === null",             false,   void 0 === null );
    array[item++] = Assert.eq(     "undefined === 5.44",          false,   undefined === 5.44 );
    array[item++] = Assert.eq(     "null === \"fdsee3f\" ",       false,   null === "fdsee3f" );

    var an_undefined_var:*;
    var obj:Object;
    array[item++] = Assert.eq(     "undefined === an_undefined_var",  true,   undefined === an_undefined_var );
    array[item++] = Assert.eq(     "var obj:Object; obj === an_undefined_var",  false,   obj === an_undefined_var );

    var nullobj:AObj;
    var b = (nullobj === null);

    array[item++] = Assert.eq(     "var nullobj:AObj; nullobj === null ",     true,   b );

    array[item++] = Assert.eq(     "1 === '1'",                   false,   1 === '1' );
    array[item++] = Assert.eq(     "255 === '0xff'",              false,  255 === '0xff' );
    array[item++] = Assert.eq(     "0 === '\r'",                  false,   0 === "\r" );
    array[item++] = Assert.eq(     "1e19 === '1e19'",             false,   1e19 === "1e19" );

    array[item++] = Assert.eq(     "new Boolean(true) === true",  true,   true === new Boolean(true) );
    array[item++] = Assert.eq(     "new MyObject(true) === true", false,   true === new MyObject(true) );

    array[item++] = Assert.eq(     "new Boolean(false) === false",    true,   new Boolean(false) === false );
    array[item++] = Assert.eq(     "new MyObject(false) === false",   false,   new MyObject(false) === false );

    array[item++] = Assert.eq(     "true === new Boolean(true)",      true,   true === new Boolean(true) );
    array[item++] = Assert.eq(     "true === new MyObject(true)",     false,   true === new MyObject(true) );

    array[item++] = Assert.eq(     "false === new Boolean(false)",    true,   false === new Boolean(false) );
    array[item++] = Assert.eq(     "false === new MyObject(false)",   false,   false === new MyObject(false) );

    return ( array );
  }

  public class Main {
    public function Main() {
      var testcases = getTestCases();
    }
  }
}
