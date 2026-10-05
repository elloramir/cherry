/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/deleteOperator/deleteInstantiatedFunction.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var account:Object = new Object();
      account.func = function ():* { return "account.func"; };
      Assert.eq("object's function", "function Function():* {}", account.func.toString());
      Assert.eq("call object's function", "account.func", account.func());
      Assert.eq("delete instantiated object's function", true, delete account.func);
      Assert.eq("account.func", undefined, account.func);
    }
  }
}
