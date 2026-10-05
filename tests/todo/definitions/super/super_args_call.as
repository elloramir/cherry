/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Super/SuperArgsCall.as

package SuperArgsCall {
  class SuperArgsCallBase {
    private var x : String
    function SuperArgsCallBase( a : String ) {
      x = a
    }
    function f() : String {
      return "base f(" + x + ")"
    }
  }
  public class SuperArgsCall extends SuperArgsCallBase {
    function SuperArgsCall( s : String ) {
      super( s )
    }
    override function f() : String {
      return "derived f()"
    }
    public function test0():* {
      return super(this).f()
    }
    public function test1( o : SuperArgsCall ):* {
      return super(o).f()
    }
  }
}

package {
  import cherry.test.Assert;
  import SuperArgsCall.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var sac1 = new SuperArgsCall("one");
      var sac2 = new SuperArgsCall("two");
      Assert.eq( "test super(object).method(args), one self", "base f(one)", sac1.test0() );
      Assert.eq( "test super(object).method(args), two self", "base f(two)", sac2.test0() );
      Assert.eq( "test super(object).method(args), one other", "base f(two)", sac1.test1(sac2) );
      Assert.eq( "test super(object).method(args), two other", "base f(one)", sac2.test1(sac1) );
    }
  }
}
