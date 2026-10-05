/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Interfaces/Qualifiers.as

package Qualifiers {

  interface defInt {
    function defFunc():*;
  }
  internal interface intInt {
    function defFunc():*;
  }

  public interface pubInt {
    function defFunc():*;
  }

  class defImplDefIntByInt implements defInt {
    public function defFunc():* {
      return "defFunc()";
    }
  }
  class defImplDefIntByPub implements defInt {
    public function defFunc():* {
      return "defFunc()";
    }
  }
  class defImplIntIntByInt implements intInt {
    public function defFunc():* {
      return "defFunc()";
    }
  }
  class defImplIntIntByPub implements intInt {
    public function defFunc():* {
      return "defFunc()";
    }
  }

  class defImplPubIntByInt implements pubInt {
    public function defFunc():* {
      return "defFunc()";
    }
  }
  class defImplPubIntByPub implements pubInt {
    public function defFunc():* {
      return "defFunc()";
    }
  }

  public class QualifierTest {
    var didibi = new defImplDefIntByInt;
    var didibp = new defImplDefIntByPub;
    var diiibi = new defImplIntIntByInt;
    var diiibp = new defImplIntIntByPub;

    var dipibi = new defImplPubIntByInt;
    var dipibp = new defImplPubIntByPub;
    public function doDefByInt() : String {
      return didibi.defInt::defFunc();
    }
    public function doDefByPub() : String {
      return didibp.defInt::defFunc();
    }
    public function doIntByInt() : String {
      return diiibi.intInt::defFunc();
    }
    public function doIntByPub() : String {
      return diiibp.intInt::defFunc();
    }

    public function doPubByInt() : String {
      return dipibi.pubInt::defFunc();
    }
    public function doPubByPub() : String {
      return dipibp.pubInt::defFunc();
    }
  }
}

package {
  import cherry.test.Assert;
  import Qualifiers.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var eg = new QualifierTest();
      Assert.eq("implements default interface, access via interface name", "defFunc()", eg.doDefByInt());
      Assert.eq("implements default interface, access via public", "defFunc()", eg.doDefByPub());
      Assert.eq("implements internal interface, access via interface name", "defFunc()", eg.doIntByInt());
      Assert.eq("implements internal interface, access via public", "defFunc()", eg.doIntByPub());
      Assert.eq("implements public interface, access via interface name", "defFunc()", eg.doPubByInt());
      Assert.eq("implements public interface, access via public", "defFunc()", eg.doPubByPub());
    }
  }
}
