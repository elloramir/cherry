/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Conversions/ExplicitConversions.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq("String('string')", "string", String("string"));
      Assert.eq("String('')", "", String(""));
      Assert.eq("Number('string')", NaN, Number("string"));
      Assert.eq("Number('')", 0, Number(""));
      Assert.eq("int('string')", 0, int("string"));
      Assert.eq("int('')", 0, int(""));
      Assert.eq("uint('string')", 0, uint("string"));
      Assert.eq("uint('')", 0, uint(""));
      Assert.eq("Boolean('string')", true, Boolean("string"));
      Assert.eq("Boolean('')", false, Boolean(""));
      Assert.eq("Object('string')", "string", Object("string"));
      Assert.eq("Object('')", "", Object(""));
      Assert.eq( "String(null)", "null", String(null));
      Assert.eq( "Number(null)", +0, Number(null));
      Assert.eq( "int(null)", +0, int(null));
      Assert.eq( "uint(null)", +0, uint(null));
      Assert.eq( "Boolean(null)", false, Boolean(null));
      Assert.eq( "Object(null)", "[object Object]", Object(null)+"");
      Assert.eq( "String(undefined)", "undefined", String(undefined));
      Assert.eq( "Number(undefined)", NaN, Number(undefined));
      Assert.eq( "int(undefined)", +0, int(undefined));
      Assert.eq( "uint(undefined)", +0, uint(undefined));
      Assert.eq( "Boolean(undefined)", false, Boolean(undefined));
      Assert.eq( "Object(undefined)", "[object Object]", Object(undefined)+"");
      Assert.eq( "String(true)", "true", String(true));
      Assert.eq( "Number(true)", 1, Number(true));
      Assert.eq( "int(true)", 1, int(true));
      Assert.eq( "uint(true)", 1, uint(true));
      Assert.eq( "Boolean(true)", true, Boolean(true));
      Assert.eq( "Object(true)", true, Object(true));
      Assert.eq( "String(false)", "false", String(false));
      Assert.eq( "Number(false)", +0, Number(false));
      Assert.eq( "int(false)", +0, int(false));
      Assert.eq( "uint(false)", +0, uint(false));
      Assert.eq( "Boolean(false)", false, Boolean(false));
      Assert.eq( "Object(false)", false, Object(false));
      Assert.eq( "String(1.23)", "1.23", String(1.23));
      Assert.eq( "Number(1.23)", 1.23, Number(1.23));
      Assert.eq( "int(1.23)", 1, int(1.23));
      Assert.eq( "uint(1.23)", 1, uint(1.23));
      Assert.eq( "Boolean(1.23)", true, Boolean(1.23));
      Assert.eq( "Object(1.23)", 1.23, Object(1.23));
      Assert.eq( "String(-1.23)", "-1.23", String(-1.23));
      Assert.eq( "Number(-1.23)", -1.23, Number(-1.23));
      Assert.eq( "int(-1.23)", -1, int(-1.23));
      Assert.eq( "uint(-1.23)", 4294967295, uint(-1.23));
      Assert.eq( "Boolean(-1.23)", true, Boolean(-1.23));
      Assert.eq( "Object(-1.23)", -1.23, Object(-1.23));
      Assert.eq( "String(NaN)", "NaN", String(NaN));
      Assert.eq( "Number(NaN)", NaN, Number(NaN));
      Assert.eq( "int(NaN)", +0, int(NaN));
      Assert.eq( "uint(NaN)", +0, uint(NaN));
      Assert.eq( "Boolean(NaN)", false, Boolean(NaN));
      Assert.eq( "Object(NaN)", NaN, Object(NaN));
    }
  }
}
