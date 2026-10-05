/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/deleteOperator/deleteArray.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var arr:Array = new Array();
      arr[0] = "abc";
      arr[1] = "def";
      arr[2] = "ghi";
      Assert.eq("arr[2]", "ghi", arr[2]);
      Assert.eq("delete arr[2] successful", true, delete arr[2]);
      Assert.eq("arr[2]", undefined, arr[2]);
      Assert.eq("array length after delete arr[2]", 3, arr.length);
      Assert.eq("array contents after delete arr[2]", "abc,def,", arr.toString());
      Assert.eq("delete arr[2] again", true, delete arr[2]);
      Assert.eq("arr[2]", undefined, arr[2]);
      Assert.eq("delete non-existent arr[3]", true, delete arr[3]);
      Assert.eq("arr[3]", undefined, arr[3]);
    }
  }
}
