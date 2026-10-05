/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/AccessFunctionByFullyQualifiedName.as

package A
{
  public function info():*
  {
    return "A.info";
  }
}

package B
{
  public function info():*
  {
    return "B.info";
  }
}

package {
  import cherry.test.Assert;
  import A.*;
  import B.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq("Access ambiguious function by fully qualified name", "A.info", A.info());
    }
  }
}
