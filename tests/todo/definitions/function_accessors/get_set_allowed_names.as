/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/GetSetAllowedNames.as

package GetSetAllowedNames{
  public class GetSetAllowedNames {

    var __a1 = "_a1";
    var ___a1 = "__a1";
    var ___a1__ = "__a1__";
    var __a1_ = "_a1_";
    var _$a1 = "$a1";
    var _a$1 = "a$1";
    var _a1$ = "a1$";
    var _A1 = "A1";
    var _cases = "cases";
    var _Cases = "Cases";
    var _all = "all";
    var _get = "get";
    var _set = "set";

    private var _Function = function():* { }
    private var _getSetAllowedNames = "constructor, different case";
    private var _Class = "class";

    public function get _a1 ():* { return __a1; }
    public function get _a1_ ():* { return __a1_; }
    public function get __a1__ ():* { return ___a1__; }
    public function get $a1 ():* { return _$a1; }
    public function get a$1 ():* { return _a$1; }
    public function get a1$ ():* { return _a1$; }
    public function get A1 ():* { return _A1; }
    public function get cases ():* { return _cases; }
    public function get Cases ():* { return _Cases; }
    public function get abcdefghijklmnopqrstuvwxyz0123456789$_ ():* { return _all; }

    public function set _a1 (a:*) { __a1= a;}
    public function set _a1_ (a:*) { __a1_= a;}
    public function set __a1__ (a:*) { ___a1__= a;}
    public function set $a1 (a:*) { _$a1= a;}
    public function set a$1 (a:*) { _a$1= a;}
    public function set a1$ (a:*) { _a1$= a;}
    public function set A1 (a:*) { _A1= a;}
    public function set cases (a:*) { _cases= a;}
    public function set Cases (a:*) { _Cases= a;}
    public function set abcdefghijklmnopqrstuvwxyz0123456789$_ (a:*) { _all= a;}

    public function get get():* { return _get; }
    public function set get(e:*) { _get = e; }
    public function get set():* { return _set; }
    public function set set(e:*) { _set = e;}

    public function get FuncTion():Function { return _Function; }
    public function set FuncTion(f:Function):void { _Function = f; }

    public function get getSetAllowedNames():String { return _getSetAllowedNames; }
    public function set getSetAllowedNames(s:String):void { _getSetAllowedNames = s; }

    public function get Class():String { return _Class; }
    public function set Class(c:String):void { _Class = c; }

  }
}

package {
  import cherry.test.Assert;
  import GetSetAllowedNames.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var TESTOBJ = new GetSetAllowedNames();
      Assert.eq( "getter name _a1", "_a1", TESTOBJ._a1);
      Assert.eq( "getter name _a1_", "_a1_", TESTOBJ._a1_);
      Assert.eq( "getter name __a1__", "__a1__", TESTOBJ.__a1__);
      Assert.eq( "getter name $a1", "$a1", TESTOBJ.$a1);
      Assert.eq( "getter name a$1", "a$1", TESTOBJ.a$1);
      Assert.eq( "getter name a1$", "a1$", TESTOBJ.a1$);
      Assert.eq( "getter name A1", "A1", TESTOBJ.A1);
      Assert.eq( "getter name cases", "cases", TESTOBJ.cases);
      Assert.eq( "getter name Cases", "Cases", TESTOBJ.Cases);
      Assert.eq( "getter name abcdefghijklmnopqrstuvwxyz0123456789$_", "all", TESTOBJ.abcdefghijklmnopqrstuvwxyz0123456789$_);
      Assert.eq( "getter name get", "get", TESTOBJ.get);
      Assert.eq( "setter name _a1", "new _a1", (TESTOBJ._a1 = "new _a1", TESTOBJ._a1));
      Assert.eq( "setter name _a1_", "new _a1_", (TESTOBJ._a1_ = "new _a1_", TESTOBJ._a1_));
      Assert.eq( "setter name __a1__", "new __a1__", (TESTOBJ.__a1__ = "new __a1__", TESTOBJ.__a1__));
      Assert.eq( "setter name $a1", "new $a1", (TESTOBJ.$a1 = "new $a1", TESTOBJ.$a1));
      Assert.eq( "setter name a$1", "new a$1", (TESTOBJ.a$1 = "new a$1", TESTOBJ.a$1));
      Assert.eq( "setter name a1$", "new a1$", (TESTOBJ.a1$ = "new a1$", TESTOBJ.a1$));
      Assert.eq( "setter name A1", "new A1", (TESTOBJ.A1 = "new A1", TESTOBJ.A1));
      Assert.eq( "setter name cases", "new cases", (TESTOBJ.cases = "new cases", TESTOBJ.cases));
      Assert.eq( "setter name Cases", "new Cases", (TESTOBJ.Cases = "new Cases", TESTOBJ.Cases));
      Assert.eq( "setter name abcdefghijklmnopqrstuvwxyz0123456789$_", "new all", (TESTOBJ.abcdefghijklmnopqrstuvwxyz0123456789$_ = "new all", TESTOBJ.abcdefghijklmnopqrstuvwxyz0123456789$_));
      Assert.eq( "setter name set", "new set", (TESTOBJ.set = "new set", TESTOBJ.set));
      var f1 = function ():* {};
      var f2 = function ():* { var i = 5; };
      Assert.eq( "getter function keyword, different capitalization", "function Function():* {}", TESTOBJ.FuncTion.toString());
      Assert.eq( "setter function keyword, different capitalization", f2, (TESTOBJ.FuncTion = f2, TESTOBJ.FuncTion));
      Assert.eq( "getter name same as constructor, different capitalization", "constructor, different case", TESTOBJ.getSetAllowedNames);
      Assert.eq( "setter name same as constructor, different capitalization", "constructor, different case new", (TESTOBJ.getSetAllowedNames = "constructor, different case new", TESTOBJ.getSetAllowedNames));
      Assert.eq( "getter class keyword, different capitalization", "class", TESTOBJ.Class);
      Assert.eq( "setter class keyword, different capitalization", "class new", (TESTOBJ.Class = "class new", TESTOBJ.Class));
    }
  }
}
