/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/ExtDefImplDefDefPrivStatErr1.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class DefaultClass {
    private static function baseClass():* {
    }
  }

  public class Main {
    public function Main() {
      var out:* = new DefaultClass();
      var error = "no error thrown";
      try {
        out.baseClass();
      } catch (e) {
        error = e.toString();
      }
      Assert.eq("accessing private static method outside of the class, RTE #1069",
        "ReferenceError: Error #1069",
        error.substr(0,27));
    }
  }
}
