/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/AccessClassByFullyQualifiedName.as

package A
{
  public class C
  {
    public function info():*
    {
      return "A.C";
    }
  }
}

package B
{
  public class C
  {
    public function info():*
    {
      return "B.C";
    }
  }
}

package {
  import cherry.test.Assert;
  import A.*;
  import B.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new B.C();
      Assert.eq("Access ambiguious class by fully qualified name", "B.C", obj.info());
    }
  }
}
