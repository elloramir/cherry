/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/MatchingNames.as

package A {
  public class A {
    public function whoAmI():String {
      return "A.A";
    }

  }

  public class B  {
    var sB:*;
    public function createB():* {
      sB = new A();
    }
    public function createB2():* {
      sB = new A.A();

    }
    public function whoAmI():String {
      return "A.B";
    }
  }
}

package D {
  public var D:String = "hello";
}

package E {
  public var E:String = "E";

}

package F {
  public function F(n:Number):String {
    return "You passed " + n;
  }
}

package IG {
  interface IG {
    function whoAmI():String;
  }
  public class G implements IG {
    public function whoAmI():String {
      return "G";
    }
  }
}

package {
  import cherry.test.Assert;
  import A.*;
  import D.*;
  import E.*;
  import F.*;
  import IG.*;
  import cherry.test.Assert;

  var result:*;
  var e:*;

  public class Main {
    public function Main() {
      var a = new A();
      var b = new B();
      var g = new G();
      Assert.eq("Class A in package A", "A.A", a.whoAmI());
      Assert.eq("Class B in package A", "A.B", b.whoAmI());
      result = "";
      try {
        b.createB();
        result = "no exception";
      } catch (e2) {
        result = "exception";
      }
      Assert.eq("Access A in A as new A()", "no exception", result);
      result = "";
      try {
        b.createB2();
        result = "no exception";
      } catch (e3) {
        result = "exception";
      }
      Assert.eq("Access A in A as new A.A()", "no exception", result);
      Assert.eq("Variable D in package D", "hello", D);
      try {
        e=E.E;
        result = "no exception";
      } catch(e) {
        result = "exception";
      }
      Assert.eq("Public variable E inside package E", "no exception", result);
      Assert.eq("Public variable E inside package E", "E", E.E);
      Assert.eq("Function F inside package F", "You passed 5", F(5));
      Assert.eq("Interface IG defined in package IG", "G", g.whoAmI());
    }
  }
}
