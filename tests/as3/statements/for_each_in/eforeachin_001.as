/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Statements/for-each-in/eforeachin_001.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  var PropertyArray:*;
  var ValueArray:*;
  var tcCompany:*;
  var tcLength:*;
  var tcZero:*;
  var tcYear:*;

  function ForIn_1( object:*):* {
    PropertyArray = new Array();
    ValueArray = new Array();

    for each ( PropertyArray[PropertyArray.length] in object ) {
      ValueArray[ValueArray.length] =
      object[PropertyArray[PropertyArray.length-1]];
    }

    tcCompany = tc+0;
    tcLength = tc+1;
    tcZero = tc+2;
    tcYear = tc+3;

    for ( var i = 0; i < PropertyArray.length; i++ ) {
      switch( PropertyArray[i] ) {
        case "company":
        testcases[tcCompany] = Assert.eq(

          "object[" + PropertyArray[i] +"]",
          object[PropertyArray[i]],
          ValueArray[i]
          );
        tc++
        break;

        case "length":
        testcases[tcLength] = Assert.eq(

          "object[" + PropertyArray[i] +"]",
          object[PropertyArray[i]],
          ValueArray[i]
          );
        tc++
        break;

        case "year":
        testcases[tcYear] = Assert.eq(

          "object[" + PropertyArray[i] +"]",
          object[PropertyArray[i]],
          ValueArray[i]
          );
        tc++
        break;

        case "0":
        testcases[tcZero] = Assert.eq(

          "object[" + PropertyArray[i] +"]",
          object[PropertyArray[i]],
          ValueArray[i]
          );
        tc++
        break;

      }
    }

    testcases[tc++] = Assert.eq(

      "object.length",
      PropertyArray.length,
      object.length );
  }
  function ForIn_2( object:*):* {
    PropertyArray = new Array();
    ValueArray = new Array();
    var i = 0;

    for each ( PropertyArray[i++] in object ) {
      ValueArray[ValueArray.length] =
      object[PropertyArray[PropertyArray.length-1]];
    }

    tcCompany = tc+0;
    tcLength = tc+1;
    tcZero = tc+2;
    tcYear = tc+3;

    for ( var i = 0; i < PropertyArray.length; i++ ) {
      switch( PropertyArray[i] ) {
        case "company":
        testcases[tcCompany] = Assert.eq(

          "object[" + PropertyArray[i] +"]",
          object[PropertyArray[i]],
          ValueArray[i]
          );
        tc++
        break;

        case "length":
        testcases[tcLength] = Assert.eq(

          "object[" + PropertyArray[i] +"]",
          object[PropertyArray[i]],
          ValueArray[i]
          );
        tc++
        break;

        case "year":
        testcases[tcYear] = Assert.eq(

          "object[" + PropertyArray[i] +"]",
          object[PropertyArray[i]],
          ValueArray[i]
          );
        tc++
        break;

        case "0":
        testcases[tcZero] = Assert.eq(

          "object[" + PropertyArray[i] +"]",
          object[PropertyArray[i]],
          ValueArray[i]
          );
        tc++
        break;

      }
    }

    testcases[tc++] = Assert.eq(

      "object.length",
      PropertyArray.length,
      object.length );
  }
  function ForIn_3( object:*):* {
    var checkBreak = "pass";
    var properties = new Array();
    var values = new Array();

    for each ( properties[properties.length] in object ) {
      values[values.length] = object[properties[properties.length-1]];
      break;
      checkBreak = "fail";
    }

    testcases[tc++] = Assert.eq(

      "check break out of for...in",
      "pass",
      checkBreak );

    testcases[tc++] = Assert.eq(

      "properties.length",
      1,
      properties.length );

    var myTest = "PASSED";
    if( values[0] != object[properties[0]] )
    myTest = "FAILED";

    testcases[tc++] = Assert.eq(

      "object[properties[0]] == values[0]",
      "PASSED",
      myTest );
  }
  function ForIn_4( object:*):* {
    var result1 = 0;
    var result2 = 0;
    var result3 = 0;
    var result4 = 0;
    var i = 0;
    var property = new Array();

    butterbean: {
      result1++;

      for each ( property[i++] in object ) {
        result2++;
        break;
        result4++;
      }
      result3++;
    }

    testcases[tc++] = Assert.eq(

      "verify labeled statement is only executed once",
      true,
      result1 == 1 );

    testcases[tc++] = Assert.eq(

      "verify statements in for loop are evaluated",
      true,
      result2 == i );

    testcases[tc++] = Assert.eq(

      "verify break out of labeled for each in loop",
      true,
      result4 == 0 );

    testcases[tc++] = Assert.eq(

      "verify break out of labeled block",
      true,
      result3 == 0 );
  }
  function ForIn_5 (object:*):* {
    var result1 = 0;
    var result2 = 0;
    var result3 = 0;
    var result4 = 0;
    var i = 0;
    var property = new Array();

    bigredbird: {
      result1++;
      for ( property[i++] in object ) {
        result2++;
        break bigredbird;
        result4++;
      }
      result3++;
    }

    testcases[tc++] = Assert.eq(

      "verify labeled statement is only executed once",
      true,
      result1 == 1 );

    testcases[tc++] = Assert.eq(

      "verify statements in for loop are evaluated",
      true,
      result2 == i );

    testcases[tc++] = Assert.eq(

      "verify break out of labeled for each in loop",
      true,
      result4 == 0 );

    testcases[tc++] = Assert.eq(

      "verify break out of labeled block",
      true,
      result3 == 0 );
  }
  function ForIn_8( object:*):* {
    var checkBreak = "pass";
    var properties = new Array();
    var values = new Array();

    for each ( properties[properties.length] in object ) {
      values[values.length] = object[properties[properties.length-1]];
      break;
      checkBreak = "fail";
    }

    testcases[tc++] = Assert.eq(

      "check break out of for each in",
      "pass",
      checkBreak );

    testcases[tc++] = Assert.eq(

      "properties.length",
      1,
      properties.length );

    var myTest = "PASSED";
    if( values[0] != object[properties[0]] )
    myTest = "FAILED";

    testcases[tc++] = Assert.eq(

      "object[properties[0]] == object[properties[0]]",
      "PASSED",
      myTest );
  }

  var tc:*;
  var testcases:Array;

  public class Main {
    public function Main() {
      tc = 0;
      testcases = new Array();
      ForIn_1( { length:4, company:"netscape", year:2000, 0:"zero" } );
      ForIn_2( { length:4, company:"netscape", year:2000, 0:"zero" } );
      ForIn_3( { length:4, company:"netscape", year:2000, 0:"zero" } );
      ForIn_8({ length:4, company:"netscape", year:2000, 0:"zero" });
    }
  }
}
