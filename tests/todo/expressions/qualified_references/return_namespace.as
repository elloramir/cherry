/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/QualifiedReferences/ReturnNamespace.as

package ns {

  public class A {
    private namespace Key
    private var friends = [ B ]
    function beMyFriend( suitor:*):* {
      for each( friend in friends )
      {
        if( suitor is friend ) return Key
      }
      return null
    }
    Key function makeMyDay():*
    {
      return "making my day";
    }
  }

}

package ns {

  public class B {
    public function befriendAnA(a:A):* {
      var key:Namespace = a.beMyFriend(this)
      return a.key::makeMyDay();

    }
  }

}

package {
  import cherry.test.Assert;
  import ns.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var b:B = new B();
      var a:A = new A();
      Assert.eq("Ref to NS returned from another class", "making my day", b.befriendAnA(a));
    }
  }
}
