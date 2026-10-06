/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Statements/for-each-in/eforeachin_002.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  var obj1:*;
  var obj2:*;
  var obj3:*;
  var x1:*;

  public class Main {
    public function Main() {
      var i, s="";
      obj1 = {};
      obj1.A = 1;
      obj2 = {};
      obj2.A = 2;
      obj3 = {};
      obj3.A = 3;
      x1 = {};
      x1.z = [obj1,obj2,obj3];
      for each(var i in x1.z) {
        s += i.A;
      }
      Assert.eq( "for-each-in (var) :", true, (s=="123") );
      s = 0;
      for each ( i in x1.z )
      s += i.A;
      Assert.eq( "for-each-in       :", true, (s==6) );
    }
  }
}
