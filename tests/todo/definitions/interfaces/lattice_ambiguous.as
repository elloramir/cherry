/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Interfaces/LatticeAmbiguous.as

package LatticeAmbiguous {
  public interface IFuncF {
    function f() : String
  }
}

package LatticeAmbiguous {
  public interface IFuncFG {
    function f() : String
    function g() : String
  }
}

package LatticeAmbiguous {
  public interface IFuncG {
    function g() : String
  }
}

package LatticeAmbiguous {
  public interface IFuncGxF extends IFuncF {
    function g() : String
  }
}

package LatticeAmbiguous {
  public interface IFuncH {
    function h() : String
  }
}

package LatticeAmbiguous {
  public class ImplFFG implements IFuncF, IFuncFG {
    public function f() : String {
      return "{IFuncF,IFuncFG}::f"
    }
    public function g() : String {
      return "IFuncFG::g"
    }
  }
}

package LatticeAmbiguous {
  public class ImplFG implements IFuncF, IFuncG {
    public function f() : String {
      return "IFuncF::f"
    }
    public function g() : String {
      return "IFuncG::g"
    }
  }
}

package LatticeAmbiguous {
  public class ImplGxF implements IFuncGxF {
    public function f() : String {
      return "IFuncF::f"
    }
    public function g() : String {
      return "IFuncGxF::g"
    }
  }
}

package LatticeAmbiguous {
  public class ImplHxFG extends ImplFG implements IFuncH {
    public function h() : String {
      return "IFuncH::h"
    }
  }
}

package {
  import cherry.test.Assert;
  import LatticeAmbiguous.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var fg1 = new ImplFG;
      Assert.eq("public on unambiguous interface method (f)", "IFuncF::f", fg1.f())
      Assert.eq("public on unambiguous interface method (g)", "IFuncG::g", fg1.g())
      var ffg1 = new ImplFFG;
      Assert.eq("namespace attribute on ambiguous interface method (F/f)", "{IFuncF,IFuncFG}::f", ffg1.IFuncF::f())
      Assert.eq("namespace attribute on ambiguous interface method (FG/f)", "{IFuncF,IFuncFG}::f", ffg1.IFuncFG::f())
      Assert.eq("public on unambiguous interface method (FG/g)", "IFuncFG::g", ffg1.g())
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
