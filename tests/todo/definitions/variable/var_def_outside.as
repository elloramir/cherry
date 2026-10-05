/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Variable/VarDefOutside.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var id:*;
      var idTypeExpr : Boolean;
      var idAssignExpr = true;
      var idTypeExprAssignExpr : Boolean = true;
      var id1, id2, id3;
      var id1TypeExpr:Boolean, id2TypeExpr:Boolean, id3TypeExpr:Boolean;
      var id1AssignExprB, id2AssignExprB, id3AssignExprB = true;
      var id1TypeExprAssignExprB:Boolean, id2TypeExprAssignExprB:Boolean, id3TypeExprAssignExprB:Boolean = true;
      var idA, idB:Boolean;
      var idTypeExprA:Array, idTypeExprB:Boolean;
      var idId, idIdTypeExprA:Array, idIdTypeExprB:Boolean;
      Assert.eq( "Variable Definition <empty> defined inside class", 1, 1);
      Assert.eq( "var Identifier = <empty>", "id", (id = "id", id));
      Assert.eq( "var Identifier : TypeExpression = <empty>", true, (idTypeExpr = true, idTypeExpr ));
      Assert.eq( "var Identifier = AssignmentExpression", true, idAssignExpr);
      Assert.eq( "var Identifier : TypeExpression = AssignmentExpression", true, idTypeExprAssignExpr);
      Assert.eq( "var VariableBindingList, Identifier = <empty> [1]", true, (id1 = true, id1));
      Assert.eq( "var VariableBindingList, Identifier = <empty> [2]", true, (id2 = true, id2));
      Assert.eq( "var VariableBindingList, Identifier = <empty> [3]", true, (id3 = true, id3));
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = <empty> [2]", true, (id2TypeExpr = true,
          id2TypeExpr));
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = <empty> [3]", true, (id3TypeExpr = true,
          id3TypeExpr));
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [4]", undefined, id1AssignExprB);
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [5]", undefined, id2AssignExprB);
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [6]", true, id3AssignExprB);
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = AssignmentExpression [4]", false, id1TypeExprAssignExprB);
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = AssignmentExpression [5]", false, id2TypeExprAssignExprB);
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = AssignmentExpression [6]", true, id3TypeExprAssignExprB);
      Assert.eq( "var Identifier, Identifier : TypeExpression = <empty> [1]", true, (idA = true,
          idA));
      Assert.eq( "var Identifier, Identifier : TypeExpression = <empty> [2]", true, (idB = true,
          idB));
      var arr = new Array(1,2,3);
      Assert.eq( "var Identifier : TypeExpressionA, Identifier : TypeExpressionB = <empty> [1]", arr, (idTypeExprA = arr,
          idTypeExprA ));
      Assert.eq( "var Identifier : TypeExpressionA, Identifier : TypeExpressionB = <empty> [2]", false, (idTypeExprB = false,
          idTypeExprB));
    }
  }
}
