/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/NoPackageName.as

package {

  public var a = "boo";

  var b = "hoo";

  public class PublicClass {
    public function sayHi():* {
      return "hi";
    }
    function sayBye():* {
      return "bye";
    }
  }

  class NotAPublicClass {
    public function sayHi():* {
      return "hi";
    }
  }
}

package {
  import cherry.test.Assert;
  import cherry.test.Assert;
  var c1:*;

  public class Main {
    public function Main() {
      var helloWorld = "Hello World";
      Assert.eq( "var helloWorld = 'Hello World'", "Hello World", helloWorld );
      Assert.eq("Access public variable in package with no name", "boo", a);
      var expected = 'error';
      var actual = 'no error';
      try {
        var internalVar = b;
      } catch(e1) {
        actual = 'error';
      }
      Assert.eq("Access internal variable in package with no name", expected, actual);
      Assert.eq("Access public class in package with no name", "hi", (c1 = new PublicClass(), c1.sayHi()));
      expected = 'error';
      actual = 'no error';
      try {
        var c2 = new PublicClass();
        c2.sayBye();
      } catch(e2) {
        actual = 'error';
      }
      Assert.eq("Try to access function not declared as public", expected, actual);
      expected = 'error';
      actual = 'no error';
      expected = 'error';
      actual = 'no error';
      try {
        var c4 = new NotAPublicClass();
        c4.sayHi();
      } catch(e4) {
        actual = 'error';
      }
      Assert.eq("Try to access class not declared as public", expected, actual);
    }
  }
}
