/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/deleteOperator/deleteNoninstantiatedFunction.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class Account {
    var name = "Jon";
    function func():* { return "Account.func"; }
  }

  public class Main {
    public function Main() {
      Assert.eq("delete non-instantiated function", true, delete Account.func);
      Assert.eq("Account.func", undefined, Account.func);
    }
  }
}
