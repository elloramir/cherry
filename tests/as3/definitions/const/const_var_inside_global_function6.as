/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstVarInsideGlobalFunction6.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function constTypedFormal(arg0 : uint) : uint
  {
    const c0 : uint = g(arg0);

    function g(x:uint) : uint
    {
      return x;
    }

    return c0;
  }
  function constUnTypedFormal(arg0:*):*
  {
    const c0 = g(arg0);

    function g(x:*):*
    {
      return x;
    }

    return c0;
  }
  function constTypedConst():*
  {
    const c0 : uint = 13;

    function g(x:uint) : uint
    {
      return x;
    }

    return c0;
  }
  function constUnTypedConst():*
  {
    const c0 = 14;

    function g(x:*):*
    {
      return x;
    }

    return c0;
  }

  public class Main {
    public function Main() {
      Assert.eq("Initialize global typed function local const with formal", 11, constTypedFormal(11));
      Assert.eq("Initialize global untyped function local const with formal", 12, constUnTypedFormal(12));
      Assert.eq("Initialize global typed function local const with a const", 13, constTypedConst());
      Assert.eq("Initialize global untyped function local const with a const", 14, constUnTypedConst());
    }
  }
}
