/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/deleteOperator/deleteNoninstantiatedVar.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class Account {
    var name = "Jon";
    function func():* { return "Account.func"; }
  }

  public class Main {
    public function Main() {
      Assert.eq("delete non-instantiated variable", true, delete Account.name);
      Assert.eq("Account.name", undefined, Account.name);
    }
  }
}
