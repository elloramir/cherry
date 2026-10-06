/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/e11_4_3.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;
  var Assert:*;
  var Math:*;
  var Number:*;
  var String:*;

  function getTestCases():* {
    var array = new Array();
    var item = 0;

    array[item++] = Assert.eq(      "typeof(void(0))",              "undefined",        typeof(void(0)) );
    array[item++] = Assert.eq(      "typeof(null)",                 "object",           typeof(null) );
    array[item++] = Assert.eq(      "typeof(true)",                 "boolean",          typeof(true) );
    array[item++] = Assert.eq(      "typeof(false)",                "boolean",          typeof(false) );
    array[item++] = Assert.eq(      "typeof(new Boolean())",        "boolean",           typeof(new Boolean()) );
    array[item++] = Assert.eq(      "typeof(new Boolean(true))",    "boolean",           typeof(new Boolean(true)) );
    array[item++] = Assert.eq(      "typeof(Boolean())",            "boolean",          typeof(Boolean()) );
    array[item++] = Assert.eq(      "typeof(Boolean(false))",       "boolean",          typeof(Boolean(false)) );
    array[item++] = Assert.eq(      "typeof(Boolean(true))",        "boolean",          typeof(Boolean(true)) );
    array[item++] = Assert.eq(      "typeof(NaN)",                  "number",           typeof(Number.NaN) );
    array[item++] = Assert.eq(      "typeof(Infinity)",             "number",           typeof(Number.POSITIVE_INFINITY) );
    array[item++] = Assert.eq(      "typeof(-Infinity)",            "number",           typeof(Number.NEGATIVE_INFINITY) );
    array[item++] = Assert.eq(      "typeof(Math.PI)",              "number",           typeof(Math.PI) );
    array[item++] = Assert.eq(      "typeof(0)",                    "number",           typeof(0) );
    array[item++] = Assert.eq(      "typeof(1)",                    "number",           typeof(1) );
    array[item++] = Assert.eq(      "typeof(-1)",                   "number",           typeof(-1) );
    array[item++] = Assert.eq(      "typeof('0')",                  "string",           typeof("0") );
    array[item++] = Assert.eq(      "typeof(Number())",             "number",           typeof(Number()) );
    array[item++] = Assert.eq(      "typeof(Number(0))",            "number",           typeof(Number(0)) );
    array[item++] = Assert.eq(      "typeof(Number(1))",            "number",           typeof(Number(1)) );
    array[item++] = Assert.eq(      "typeof(Nubmer(-1))",           "number",           typeof(Number(-1)) );
    array[item++] = Assert.eq(      "typeof(new Number())",         "number",           typeof(new Number()) );
    array[item++] = Assert.eq(      "typeof(new Number(0))",        "number",           typeof(new Number(0)) );
    array[item++] = Assert.eq(      "typeof(new Number(1))",        "number",           typeof(new Number(1)) );

    array[item++] = Assert.eq(      "typeof(Math)",                 "object",         typeof(Math) );

    array[item++] = Assert.eq(      "typeof(Number.prototype.toString)", "function",    typeof(Number.prototype.toString) );

    array[item++] = Assert.eq(      "typeof('a string')",           "string",           typeof("a string") );
    array[item++] = Assert.eq(      "typeof('')",                   "string",           typeof("") );
    array[item++] = Assert.eq(      "typeof(new Date())",           "object",           typeof(new Date()) );
    array[item++] = Assert.eq(      "typeof(new Array(1,2,3))",     "object",           typeof(new Array(1,2,3)) );
    array[item++] = Assert.eq(      "typeof(new String('string object'))",  "string",   typeof(new String("string object")) );
    array[item++] = Assert.eq(      "typeof(String('string primitive'))",    "string",  typeof(String("string primitive")) );
    array[item++] = Assert.eq(      "typeof(['array', 'of', 'strings'])",   "object",   typeof(["array", "of", "strings"]) );
    array[item++] = Assert.eq(      "typeof(new Function())",                "function",     typeof( new Function() ) );
    array[item++] = Assert.eq(      "typeof(parseInt)",                      "function",     typeof( parseInt ) );
    array[item++] = Assert.eq(      "typeof(test)",                          "function",     typeof( Assert.expectEq ) );
    array[item++] = Assert.eq(      "typeof(String.fromCharCode)",           "function",     typeof( String.fromCharCode )  );

    var notype:*;
    array[item++] = Assert.eq(      "typeof var notype:*; ",              "undefined",        typeof notype );
    var hnumber = 0x464d34;
    array[item++] = Assert.eq(      "typeof hnumber = 0x464d34; ",              "number",        typeof hnumber );
    var obj:Object;
    array[item++] = Assert.eq(      "typeof var obj:Object; ",              "object",        typeof obj );
    obj = new Object();
    array[item++] = Assert.eq(      "typeof obj = new Object()",              "object",        typeof obj );
    var dt:Date;
    array[item++] = Assert.eq(      "typeof var dt:Date; ",              "object",        typeof dt );
    dt = new Date();
    array[item++] = Assert.eq(      "typeof dt = new Date()",              "object",        typeof dt );
    var localClass:LocalClass;
    array[item++] = Assert.eq(      "typeof localClass:LocalClass; ",              "object",        typeof localClass );
    localClass = new LocalClass();
    array[item++] = Assert.eq(      "typeof localClass = new LocalClass(); ",              "object",        typeof localClass );
    array[item++] = Assert.eq(      "typeof undefined",              "undefined",        typeof undefined );
    array[item++] = Assert.eq(      "typeof void(0)",              "undefined",        typeof void(0) );
    array[item++] = Assert.eq(      "typeof null",                 "object",           typeof null );
    array[item++] = Assert.eq(      "typeof true",                 "boolean",          typeof true );
    array[item++] = Assert.eq(      "typeof false",                "boolean",          typeof false );
    array[item++] = Assert.eq(      "typeof new Boolean()",        "boolean",           typeof new Boolean() );
    array[item++] = Assert.eq(      "typeof new Boolean(true)",    "boolean",           typeof new Boolean(true) );
    array[item++] = Assert.eq(      "typeof Boolean()",            "boolean",          typeof Boolean() );
    array[item++] = Assert.eq(      "typeof Boolean(false)",       "boolean",          typeof Boolean(false) );
    array[item++] = Assert.eq(      "typeof Boolean(true)",        "boolean",          typeof Boolean(true) );
    array[item++] = Assert.eq(      "typeof Number.NaN",                             "number",           typeof Number.NaN );
    array[item++] = Assert.eq(      "typeof Number.POSITIVE_INFINITY",             "number",           typeof Number.POSITIVE_INFINITY );
    array[item++] = Assert.eq(      "typeof Number.NEGATIVE_INFINITY",               "number",           typeof Number.NEGATIVE_INFINITY );
    array[item++] = Assert.eq(      "typeof Math.PI",              "number",           typeof Math.PI );
    array[item++] = Assert.eq(      "typeof 0",                    "number",           typeof 0 );
    array[item++] = Assert.eq(      "typeof 1",                    "number",           typeof 1 );
    array[item++] = Assert.eq(      "typeof -1",                   "number",           typeof -1 );
    array[item++] = Assert.eq(      "typeof ''",                  "string",           typeof '' );
    array[item++] = Assert.eq(      "typeof '0'",                  "string",           typeof '0' );
    array[item++] = Assert.eq(      "typeof Number()",             "number",           typeof Number() );
    array[item++] = Assert.eq(      "typeof Number(0)",            "number",           typeof Number(0) );
    array[item++] = Assert.eq(      "typeof Number(1)",            "number",           typeof Number(1) );
    array[item++] = Assert.eq(      "typeof Nubmer(-1)",           "number",           typeof Number(-1) );
    array[item++] = Assert.eq(      "typeof new Number()",         "number",           typeof new Number() );
    array[item++] = Assert.eq(      "typeof new Number(0)",        "number",           typeof new Number(0) );
    array[item++] = Assert.eq(      "typeof new Number(1)",        "number",           typeof new Number(1) );
    array[item++] = Assert.eq(      "typeof Math",                 "object",           typeof Math );
    array[item++] = Assert.eq(      "typeof Number.prototype.toString", "function",    typeof Number.prototype.toString );
    array[item++] = Assert.eq(      "typeof String(\"a string\")",           "string",           typeof String("a string") );
    array[item++] = Assert.eq(      "typeof String(\"\")",                   "string",           typeof String("") );
    array[item++] = Assert.eq(      "typeof String(\"  \")",                   "string",           typeof String("  ") );
    array[item++] = Assert.eq(      "typeof new Date()",           "object",           typeof new Date() );
    array[item++] = Assert.eq(      "typeof new Array(1,2,3)",     "object",           typeof new Array(1,2,3) );
    array[item++] = Assert.eq(      "typeof new String('string object')",  "string",   typeof new String("string object") );
    array[item++] = Assert.eq(      "typeof String('string primitive')",    "string",  typeof String("string primitive") );
    array[item++] = Assert.eq(      "typeof ['array', 'of', 'strings']",   "object",   typeof ["array", "of", "strings"] );
    array[item++] = Assert.eq(      "typeof new Function()",                "function",     typeof new Function() );
    array[item++] = Assert.eq(      "typeof parseInt",                      "function",     typeof parseInt  );
    array[item++] = Assert.eq(      "typeof test",                          "function",     typeof Assert.expectEq );
    array[item++] = Assert.eq(      "typeof String.fromCharCode",           "function",     typeof String.fromCharCode  );

    return array;
  }
  class LocalClass {
    function LocalClass() {
      trace("Constructor of LocalClass");
    }
  }

  public class Main {
    public function Main() {
      var testcases = getTestCases();
    }
  }
}
