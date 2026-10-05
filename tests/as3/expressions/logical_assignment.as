/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/logicalAssignment.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var x = true;
      var y = true;
      x &&= y;
      Assert.eq('Logical AND Assignment: x=true; y=true; x &&= y; x=', true, x);
      x=true;
      y=false;
      x &&= y;
      Assert.eq('Logical AND Assignment: x=true; y=false; x &&= y; x=', false, x);
      x=false;
      y=false;
      x &&= y;
      Assert.eq('Logical AND Assignment: x=false; y=false; x &&= y; x=', false, x);
      x=false;
      y=true;
      x &&= y;
      Assert.eq('Logical AND Assignment: x=false; y=true; x &&= y; x=', false, x);
      x = true;
      x &&= true;
      Assert.eq('Logical AND Assignment: x=true; x &&= true; x=', true, x);
      x = true;
      x &&= false;
      Assert.eq('Logical AND Assignment: x=true; x &&= false; x=', false, x);
      x = false;
      x &&= false;
      Assert.eq('Logical AND Assignment: x=false; x &&= false; x=', false, x);
      x = false;
      x &&= true;
      Assert.eq('Logical AND Assignment: x=false; x &&= true; x=', false, x);
      x=true;
      y=true;
      x ||= y;
      Assert.eq('Logical OR Assignment: x=true; y=true; x ||= y; x=', true, x);
      x=true;
      y=false;
      x ||= y;
      Assert.eq('Logical OR Assignment: x=true; y=false; x ||= y; x=', true, x);
      x=false;
      y=false;
      x ||= y;
      Assert.eq('Logical OR Assignment: x=false; y=false; x ||= y; x=', false, x);
      x=false;
      y=true;
      x ||= y;
      Assert.eq('Logical OR Assignment: x=false; y=true; x ||= y; x=', true, x);
      x=true;
      x ||= true;
      Assert.eq('Logical OR Assignment: x=true; x ||= true; x=', true, x);
      x=true;
      x ||= false;
      Assert.eq('Logical OR Assignment: x=true; x ||= false; x=', true, x);
      x=false;
      x ||= false;
      Assert.eq('Logical OR Assignment: x=false; x ||= false; x=', false, x);
      x=false;
      x ||= true;
      Assert.eq('Logical OR Assignment: x=false; x ||= true; x=', true, x);
    }
  }
}
