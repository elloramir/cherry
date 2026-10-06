/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/deleteOperator/deleteInstantiatedVar.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var account:Object = new Object();
      account.name = "Jon";
      Assert.eq("delete instantiated object's var", true, delete account.name);
      Assert.eq("account.name", undefined, account.name);
    }
  }
}
