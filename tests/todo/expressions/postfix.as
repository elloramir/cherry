/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/postfix.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class Base
  {
    public var x, y;
    public var intField:int;
  }
  class TestSuper extends Base
  {
    public var intField2:int;
    public function testSuperPostInc():*
    {
      Assert.eq("typeof super.x++", "number", typeof super.x++);
      Assert.eq("super.x", Number.NaN, super.x);
      Assert.eq("super.intField++", 0, super.intField++);
      Assert.eq("typeof super.intField", "number", typeof super.intField);
      Assert.eq("super.intField", 1, super.intField);
      Assert.eq("intField2++", 0, intField2++);
      Assert.eq("intField2", 1, intField2);
    }

    public function testSuperPostDec():*
    {
      Assert.eq("typeof super.x--", "number", typeof super.x--);
      Assert.eq("super.x", Number.NaN, super.x);
      Assert.eq("super.intField--", 0, super.intField--);
      Assert.eq("typeof super.intField", "number", typeof super.intField);
      Assert.eq("super.intField", -1, super.intField);
      Assert.eq("intField2--", 0, intField2--);
      Assert.eq("intField2", -1, intField2);
    }
  }

  public class Main {
    public function Main() {
      new TestSuper().testSuperPostInc();
      new TestSuper().testSuperPostDec();
    }
  }
}
