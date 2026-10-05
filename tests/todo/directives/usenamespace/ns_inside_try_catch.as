/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/NSInsideTryCatch.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      try{

        class A{
          namespace N2;
          namespace N3;
          namespace N4;

          N2 function func():* {
            return "Called N2::func1";
          }

          N3 function func():* {
            return "Called N3::func1";
          }
          public function accfunc1():*{
            return N2::func()
          }
          public function accfunc2():*{
            return N3::func()
          }
        }

        var obj:A = new A();

        Assert.eq( "Calling N2::func1()", "Called N2::func1", obj.accfunc1());
        Assert.eq( "Calling N3::func1()", "Called N3::func1", obj.accfunc2());

      } catch (e) {
        Assert.eq( "Make sure there is no error", false, true);
      }
    }
  }
}
