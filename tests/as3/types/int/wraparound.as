/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Int/wraparound.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var intNum:int;
      var intMaxWrapAdd:int = int.MAX_VALUE + 1;
      Assert.eq( "int.MAX_VALUE + 1 = -2147483648", -2147483648, intMaxWrapAdd );
      intNum = int.MAX_VALUE;
      intNum = intNum + 1;
      Assert.eq( "int.MAX_VALUE + 1 = -2147483648", -2147483648, intNum );
      intNum = int.MAX_VALUE;
      intNum++;
      Assert.eq( "increment int at int.MAX_VALUE", -2147483648, intNum );
      var intMinWrapAdd:int = int.MIN_VALUE - 1;
      Assert.eq( "int.MIN_VALUE - 1 = 2147483647", 2147483647, intMinWrapAdd );
      intNum = int.MIN_VALUE;
      intNum = intNum - 1;
      Assert.eq( "int.MIN_VALUE - 1 = 2147483647", 2147483647, intNum );
      intNum = int.MIN_VALUE;
      intNum--;
      Assert.eq( "decrement int at int.MIN_VALUE", 2147483647, intNum );
      var intMaxWrapMult:int = int.MAX_VALUE * 2;
      Assert.eq( "int.MAX_VALUE * 2 = -2", -2, intMaxWrapMult );
      var uintNum:uint;
      var uintMaxWrapAdd:uint = uint.MAX_VALUE + 1;
      Assert.eq( "uint.MAX_VALUE + 1 = 0", 0, uintMaxWrapAdd );
      uintNum = uint.MAX_VALUE;
      uintNum = uintNum + 1;
      Assert.eq( "uint.MAX_VALUE + 1 = 0", 0, uintNum );
      uintNum = uint.MAX_VALUE;
      uintNum++;
      Assert.eq( "increment uint at uint.MAX_VALUE", 0, uintNum );
      var uintMinWrapAdd:uint = uint.MIN_VALUE - 1;
      Assert.eq( "uint.MIN_VALUE - 1 = 4294967295", 4294967295, uintMinWrapAdd );
      uintNum = uint.MIN_VALUE;
      uintNum = uintNum - 1;
      Assert.eq( "uint.MIN_VALUE - 1 = 4294967295", 4294967295, uintNum );
      uintNum = uint.MIN_VALUE;
      uintNum--;
      Assert.eq( "decrement uint at uint.MIN_VALUE", 4294967295, uintNum );
      var uintMaxWrapMult:uint = uint.MAX_VALUE * 2;
      Assert.eq( "uint.MAX_VALUE * 2 = 4294967294", 4294967294, uintMaxWrapMult );
      intNum = int.MAX_VALUE;
      intNum = intNum << 1;
      Assert.eq( "int.MAX_VALUE << 1", -2, intNum );
      uintNum = uint.MAX_VALUE;
      uintNum = uintNum << 1;
      Assert.eq( "uint.MAX_VALUE << 1", 4294967294, uintNum );
    }
  }
}
