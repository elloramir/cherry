/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/ArgumentsOptimization.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class C {
    function push():void {
      y = arguments.length;
      x = arguments[0];
    }
    function get length(): uint { return 0 }
    function set length(n: uint): void { }
    var x:*;
    var y:*;
  }
  function pushloopC():uint {
    var a:C = new C;
    for ( var i:int=0 ; i < 100000 ; i+=10 ) {
      a.length = 0;
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
    }
    return a.length;
  }
  class D {
    function push():void {
      w = arguments;
      x = w[0];
    }
    function get length(): uint { return 0 }
    function set length(n: uint): void { }
    var x:*;
    var w:*;
  }
  function pushloopD():uint {
    var a:D = new D;
    for ( var i:int=0 ; i < 100000 ; i+=10 ) {
      a.length = 0;
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
      a.push(i);
    }
    return a.length;
  }
  function TEST(run:Function): Number {
    var then:Date = new Date();
    var iterations:int = 0;
    for (;;) {
      var now:Date = new Date();
      if (now.getTime() - then.getTime() > 1000.0)
      break;
      iterations++;
      run();
    }
    return iterations*(now.getTime()-then.getTime());
  }

  public class Main {
    public function Main() {
      var m1 = TEST(pushloopC);
      var m2 = TEST(pushloopD);
      Assert.eq( "Arguments array optimization (not enabled with the debugger!)", true, (m1/m2 > 5.0));
    }
  }
}
