/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/UNSInsideFun.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class A{
    namespace Baseball;
    namespace Football;
    namespace Basketball;
    namespace HelloKitty;

    Football var teamName = "Chargers";
    Baseball var teamName = "Giants";

    use namespace Baseball;

    Football function getTeam():*{

      use namespace Football;
      return Football::teamName;
    }

    Baseball function getTeam():* {
      return teamName;
    }

    public function callNSFunction():* {
      return Football::getTeam();
    }

    public function getNSVariable():* {
      return Football::teamName;
    }

    public function a1():*{
      return Football::getTeam()
    }
    public function a2():*{
      return Baseball::getTeam()
    }
    public function a3():*{
      return teamName
    }

    HelloKitty function sayHello(who:*):* {
      return "Hello " + who;
    }

    public function a4():*{
      return HelloKitty::sayHello("Odi")
    }

  }

  public class Main {
    public function Main() {
      var obj:A = new A();
      Assert.eq( "function getTeam called use namespace locally", "Chargers", obj.a1());
      Assert.eq( "function getTeam called from another function", "Chargers", obj.callNSFunction());
      Assert.eq( "function called that returns a namespace variable", "Chargers", obj.getNSVariable());
      Assert.eq( "Make sure outside of function, first ns is used", "Giants", obj.a2());
      Assert.eq( "Make sure outside of function, first ns is used", "Giants", obj.a3());
      Assert.eq("Calling a namespace function from a function", "Hello Odi", obj.a4());
    }
  }
}
