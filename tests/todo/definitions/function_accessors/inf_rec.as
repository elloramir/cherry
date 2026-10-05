/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/InfRec.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class foo{

    private var _inf:*;
    private var _inf2:*;
    public function get inf():*{ return inf2; }
    public function get inf2():*{ return inf; }

  }

  public class Main {
    public function Main() {
      var OBJ = new foo();
      try{
        var res = "not run";
        OBJ.inf;
        res = "no exception";
      } catch (e) {
        res = "exception";
      } finally {
        Assert.eq("Infinite recursion getter calling getter", "exception", res);
      }
    }
  }
}
