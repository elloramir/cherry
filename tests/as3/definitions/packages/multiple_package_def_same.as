/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/MultiplePackageDefSame.as

package foo{
  public var a = "This is var a";

  public function func1():*{ return "This is func1"; }

  interface IntA{
    function testInt():*;
  }

  public class ClassA implements IntA {

    v1 var ns = "This is namespace v1";
    v2 var ns = "This is namespace v2";
    public function test():*{ return "This is test in ClassA"; }
    public function testInt():* { return "This is testInt in ClassA"; }
    public function testNS():* {return v1::ns; }
    public function testNS2():* {return v2::ns; }
  }

  public namespace v1;
  public namespace v2;

}

package foo{
  public var b = "This is var b";

  public function func2():*{ return "This is func2"; }

  interface IntB{
    function testInt():*;
  }

  public class ClassB implements IntB {
    public function test():*{ return "This is test in ClassB"; }
    public function testInt():* { return "This is testInt in ClassB"; }
  }

  public var c = a;
  public function func3():*{ return func1(); }

  public var classC = new ClassA();

  public class ClassD implements IntA {
    public function testInt():* { return "This is testInt from ClassD"; }
  }

  public class ClassN {
    use namespace v1;
    v1 var ns2 = "This is namespace v1";
    public function getNSVar():* {
      return v1::ns2;
    }
  }
}

package {
  import cherry.test.Assert;
  import foo.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var classA = new ClassA();
      var classB = new ClassB();
      var classD = new ClassD();
      var classN = new ClassN();
      Assert.eq( "variable a in first definition of foo", "This is var a", a );
      Assert.eq( "variable b in second definition of foo", "This is var b", b );
      Assert.eq( "function func1 in first definition of foo", "This is func1", func1() );
      Assert.eq( "function func2 in second definition of foo", "This is func2", func2() );
      Assert.eq( "ClassA in first definition of foo", "This is test in ClassA", classA.test() );
      Assert.eq( "ClassB in second definition of foo", "This is test in ClassB", classB.test() );
      Assert.eq( "IntA in first definition of foo", "This is testInt in ClassA", classA.testInt() );
      Assert.eq( "IntB in second definition of foo", "This is testInt in ClassB", classB.testInt() );
      Assert.eq( "namespace v1 in first definition of foo", "This is namespace v1", classA.testNS() );
      Assert.eq( "namespace v2 in second definition of foo", "This is namespace v2", classA.testNS2() );
      Assert.eq( "access variable a from first package in second", "This is var a", c );
      Assert.eq( "access function a from first package in second", "This is func1", func3() );
      Assert.eq( "access classA from first package in second", "This is test in ClassA", classC.test() );
      Assert.eq( "access IntA from first package in second", "This is testInt from ClassD", classD.testInt() );
      Assert.eq( "access namespace from first package in second", "This is namespace v1", classN.getNSVar() );
    }
  }
}
