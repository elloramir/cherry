/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/Attributes/Attributes.as

package Attrs {

  public class Attrs
  {

    var emptyVar    : String;
    public          var pubVar      : String;
    private         var privVar     : String;
    static          var statVar     : String;
    public  static  var pubStatVar  : String;
    private static  var privStatVar : String;
    static  public  var statPubVar  : String;
    static  private var statPrivVar : String;

    function Attrs()
    {
      emptyVar    = "var, empty         ";
      pubVar      = "var, public        ";
      privVar     = "var, private       ";
      statVar     = "var, static        ";
      pubStatVar  = "var, public static ";
      privStatVar = "var, private static";
      statPubVar  = "var, static public ";
      statPrivVar = "var, static private";
    };

    function getStatVar():*     { return statVar;     };
    function getPubStatVar():*  { return pubStatVar;  };
    function getPrivStatVar():* { return privStatVar; };
    function getStatPubVar():*  { return statPubVar;  };
    function getStatPrivVar():* { return statPrivVar; };

    function emptyFunc():*    { return "func, empty         "; };
    public          function pubFunc():*      { return "func, public        "; };
    private         function privFunc():*     { return "func, private       "; };
    static          function statFunc():*     { return "func, static        "; };
    public  static  function pubStatFunc():*  { return "func, public static "; };
    private static  function privStatFunc():* { return "func, private static"; };
    static  public  function statPubFunc():*  { return "func, static public "; };
    static  private function statPrivFunc():* { return "func, static private"; };

    function getStatFunc():*     { return statFunc();     };
    function getPubStatFunc():*  { return pubStatFunc();  };
    function getPrivStatFunc():* { return privStatFunc(); };
    function getStatPubFunc():*  { return statPubFunc();  };
    function getStatPrivFunc():* { return statPrivFunc(); };
  }
}

package Attrs {
  import cherry.test.Assert;

  var ATTRS = new Attrs();

  public function check():void {
    var privateVarErr:String = "no error";
    try { ATTRS.privVar; } catch (e) { privateVarErr = e.toString(); }
    var privFunc:String = "no error";
    try { ATTRS.privFunc(); } catch (e) { privFunc = e.toString(); }
    Assert.eq("var, empty         :", "var, empty         ", ATTRS.emptyVar);
    Assert.eq("var, public        :", "var, public        ", ATTRS.pubVar);
    Assert.eq("var, private       :", "ReferenceError: Error #1069", privateVarErr.substr(0,27));
    Assert.eq("var, static        :", "var, static        ", ATTRS.getStatVar());
    Assert.eq("var, public static :", "var, public static ", ATTRS.getPubStatVar());
    Assert.eq("var, private static:", "var, private static", ATTRS.getPrivStatVar());
    Assert.eq("var, static public :", "var, static public ", ATTRS.getStatPubVar());
    Assert.eq("var, static private:", "var, static private", ATTRS.getStatPrivVar());
    Assert.eq("func, empty         :", "func, empty         ", ATTRS.emptyFunc());
    Assert.eq("func, public        :", "func, public        ", ATTRS.pubFunc());
    Assert.eq("func, private       :", "ReferenceError: Error #1069", privFunc.substr(0,27));
    Assert.eq("func, static        :", "func, static        ", ATTRS.getStatFunc());
    Assert.eq("func, public static :", "func, public static ", ATTRS.getPubStatFunc());
    Assert.eq("func, private static:", "func, private static", ATTRS.getPrivStatFunc());
    Assert.eq("func, static public :", "func, static public ", ATTRS.getStatPubFunc());
    Assert.eq("func, static private:", "func, static private", ATTRS.getStatPrivFunc());
  }
}

package {
  import Attrs.*;

  public class Main {
    public function Main() {
      check();
    }
  }
}
