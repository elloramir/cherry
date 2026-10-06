/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Variable/VarDefOutsideNoVar.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;
  var id:*;
  var id1:*;
  var id2:*;
  var id2AssignExpr:*;
  var id3:*;
  var id3AssignExpr:*;

  var idAssignExpr:*;
  var id1AssignExpr:*;

  public class Main {
    public function Main() {
      idAssignExpr = true;
      id1AssignExpr = true, id2AssignExpr = false, id3AssignExpr = true;
      Assert.eq( "Variable Definition <empty> defined inside class", 1, 1);
      Assert.eq( "var Identifier = <empty>", "id", (id = "id", id));
      Assert.eq( "var Identifier = AssignmentExpression", true, idAssignExpr);
      Assert.eq( "var VariableBindingList, Identifier = <empty> [1]", true, (id1 = true, id1));
      Assert.eq( "var VariableBindingList, Identifier = <empty> [2]", true, (id2 = true, id2));
      Assert.eq( "var VariableBindingList, Identifier = <empty> [3]", true, (id3 = true, id3));
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [1]", true, id1AssignExpr);
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [2]", false, id2AssignExpr);
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [3]", true, id3AssignExpr);
    }
  }
}
