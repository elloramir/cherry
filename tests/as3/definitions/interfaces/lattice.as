/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Interfaces/Lattice.as

package Lattice {
  public interface IFuncF {
    function f() : String
  }
}

package Lattice {
  public interface IFuncFG {
    function f() : String
    function g() : String
  }
}

package Lattice {
  public interface IFuncG {
    function g() : String
  }
}

package Lattice {
  public interface IFuncGxF extends IFuncF {
    function g() : String
  }
}

package Lattice {
  public interface IFuncH {
    function h() : String
  }
}

package Lattice {
  public class ImplFG implements IFuncF, IFuncG {
    public function f() : String {
      return "IFuncF::f"
    }
    public function g() : String {
      return "IFuncG::g"
    }
  }
}

package Lattice {
  public class ImplGxF implements IFuncGxF {
    public function f() : String {
      return "IFuncF::f"
    }
    public function g() : String {
      return "IFuncGxF::g"
    }
  }
}

package Lattice {
  public class ImplHxFG extends ImplFG implements IFuncH {
    public function h() : String {
      return "IFuncH::h"
    }
  }
}

package {
  import cherry.test.Assert;
  import Lattice.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var fg1 = new ImplFG;
      Assert.eq("public on unambiguous interface method (f)", "IFuncF::f", fg1.f())
      Assert.eq("public on unambiguous interface method (g)", "IFuncG::g", fg1.g())
      var fxg1 = new ImplGxF;
      Assert.eq("public on unambiguous extended interface method (f)", "IFuncF::f", fxg1.f())
      Assert.eq("public on unambiguous interface method (g)", "IFuncGxF::g", fxg1.g())
      var hxfg1 = new ImplHxFG;
      Assert.eq("extended implementation method (f)", "IFuncF::f", hxfg1.f())
      Assert.eq("extended implementation method (g)", "IFuncG::g", hxfg1.g())
      Assert.eq("public on unambiguous interface method (h)", "IFuncH::h", hxfg1.h())
    }
  }
}
