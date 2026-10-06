/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Variable/VarDefPrivateStatic.as

package VarDefPrivateStatic{

  public class VarDefPrivateStaticClass {

    private static var id:*;

    private static var idTypeExpr : Boolean;

    private static var idAssignExpr = true;

    private static var idTypeExprAssignExpr : Boolean = true;

    private static var id1, id2, id3;

    private static var id1TypeExpr:Boolean, id2TypeExpr:Boolean, id3TypeExpr:Boolean;

    private static var id1AssignExpr = true, id2AssignExpr = false, id3AssignExpr = true;
    private static var id1AssignExprB, id2AssignExprB, id3AssignExprB = true;

    private static var id1TypeExprAssignExpr:Boolean = true, id2TypeExprAssignExpr:Boolean = false, id3TypeExprAssignExpr:Boolean = true;
    private static var id1TypeExprAssignExprB:Boolean, id2TypeExprAssignExprB:Boolean, id3TypeExprAssignExprB:Boolean = true;

    private static var idA, idB:Boolean;

    private static var idAAssign = false, idBAssign:Boolean = true;
    private static var idAAssignB, idBAssignB:Boolean = true;

    private static var idTypeExprA:Array, idTypeExprB:Boolean;

    private static var idTypeExprAAssign : Array = new Array(1,2,3), idTypeExprBAssign : Boolean = true;
    private static var idTypeExprAAssignB : Array, idTypeExprBAssignB : Boolean = true;

    private static var idId, idIdTypeExprA:Array, idIdTypeExprB:Boolean;

    private static var idIdAssign = false, idIdTypeExprAAssign:Array = new Array(1,2,3), idIdTypeExprBAssign:Boolean = true;
    private static var idIdAssignB, idIdTypeExprAAssignB:Array, idIdTypeExprBAssignB:Boolean = true;

    public function getid():* { return id; }
    public function setid(x:*):* { id = x; }
    public function getidTypeExpr():Boolean { return idTypeExpr; }
    public function setidTypeExpr(x:Boolean):* { idTypeExpr = x; }
    public function getidAssignExpr():* { return idAssignExpr; }
    public function setidAssignExpr(x:*):* { idAssignExpr = x; }
    public function getidTypeExprAssignExpr():Boolean { return idTypeExprAssignExpr; }
    public function setidTypeExprAssignExpr(x:Boolean):* { idTypeExprAssignExpr = x; }
    public function getid1():* { return id1; }
    public function setid1(x:*):* { id1 = x; }
    public function getid2():* { return id2; }
    public function setid2(x:*):* { id2 = x; }
    public function getid3():* { return id3; }
    public function setid3(x:*):* { id3 = x; }
    public function getid1TypeExpr():Boolean { return id1TypeExpr; }
    public function setid1TypeExpr(x:Boolean):* { id1TypeExpr = x; }
    public function getid2TypeExpr():Boolean { return id2TypeExpr; }
    public function setid2TypeExpr(x:Boolean):* { id2TypeExpr = x; }
    public function getid3TypeExpr():Boolean { return id3TypeExpr; }
    public function setid3TypeExpr(x:Boolean):* { id3TypeExpr = x; }
    public function getid1AssignExpr():* { return id1AssignExpr; }
    public function getid2AssignExpr():* { return id2AssignExpr; }
    public function getid3AssignExpr():* { return id3AssignExpr; }
    public function getid1AssignExprB():* { return id1AssignExprB; }
    public function getid2AssignExprB():* { return id2AssignExprB; }
    public function getid3AssignExprB():* { return id3AssignExprB; }
    public function getid1TypeExprAssignExpr():Boolean { return id1TypeExprAssignExpr; }
    public function getid2TypeExprAssignExpr():Boolean { return id2TypeExprAssignExpr; }
    public function getid3TypeExprAssignExpr():Boolean { return id3TypeExprAssignExpr; }
    public function getid1TypeExprAssignExprB():Boolean { return id1TypeExprAssignExprB; }
    public function getid2TypeExprAssignExprB():Boolean { return id2TypeExprAssignExprB; }
    public function getid3TypeExprAssignExprB():Boolean { return id3TypeExprAssignExprB; }
    public function getidA():* { return idA; }
    public function setidA(x:*):* { idA = x; }
    public function getidB():Boolean { return idB; }
    public function setidB(x:Boolean):* { idB = x; }
    public function getidAAssign():* { return idAAssign; }
    public function getidBAssign():Boolean { return idBAssign; }
    public function getidAAssignB():* { return idAAssignB; }
    public function getidBAssignB():Boolean { return idBAssignB; }
    public function getidTypeExprA() : Array { return idTypeExprA; }
    public function setidTypeExprA(x:Array):* { idTypeExprA = x; }
    public function getidTypeExprB() : Boolean { return idTypeExprB; }
    public function setidTypeExprB(x:Boolean):* { idTypeExprB = x; }
    public function getidTypeExprAAssign() : Array { return idTypeExprAAssign; }
    public function getidTypeExprBAssign() : Boolean { return idTypeExprBAssign; }
    public function getidTypeExprAAssignB() : Array { return idTypeExprAAssignB; }
    public function getidTypeExprBAssignB() : Boolean { return idTypeExprBAssignB; }
    public function getidId():* { return idId; }
    public function setidId(x:*):* { idId = x; }
    public function getidIdTypeExprA() : Array { return idIdTypeExprA; }
    public function setidIdTypeExprA(x:Array):* { idIdTypeExprA = x; }
    public function getidIdTypeExprB() : Boolean{ return idIdTypeExprB; }
    public function setidIdTypeExprB(x:Boolean):* { idIdTypeExprB = x; }
    public function getidIdAssign():* { return idIdAssign; }
    public function getidIdTypeExprAAssign() : Array { return idIdTypeExprAAssign; }
    public function getidIdTypeExprBAssign() : Boolean{ return idIdTypeExprBAssign; }
    public function getidIdAssignB():* { return idIdAssignB; }
    public function getidIdTypeExprAAssignB() : Array { return idIdTypeExprAAssignB; }
    public function getidIdTypeExprBAssignB() : Boolean{ return idIdTypeExprBAssignB; }
  }
}

package {
  import cherry.test.Assert;
  import VarDefPrivateStatic.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var VARDEFEMPTY = new VarDefPrivateStaticClass();
      Assert.eq( "Private Static Variable Definition defined inside class", 1, 1);
      Assert.eq( "var Identifier = <empty>", "id", (VARDEFEMPTY.setid("id"), VARDEFEMPTY.getid()));
      Assert.eq( "var Identifier : TypeExpression = <empty>", true, (VARDEFEMPTY.setidTypeExpr(true),
          VARDEFEMPTY.getidTypeExpr()));
      Assert.eq( "var Identifier = AssignmentExpression", true, VARDEFEMPTY.getidAssignExpr());
      Assert.eq( "var Identifier : TypeExpression = AssignmentExpression", true, VARDEFEMPTY.getidTypeExprAssignExpr());
      Assert.eq( "var VariableBindingList, Identifier = <empty> [1]", true, (VARDEFEMPTY.setid1(true),
          VARDEFEMPTY.getid1()));
      Assert.eq( "var VariableBindingList, Identifier = <empty> [2]", true, (VARDEFEMPTY.setid2(true),
          VARDEFEMPTY.getid2()));
      Assert.eq( "var VariableBindingList, Identifier = <empty> [3]", true, (VARDEFEMPTY.setid3(true),
          VARDEFEMPTY.getid3()));
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = <empty> [1]", true, (VARDEFEMPTY.setid1TypeExpr(true),
          VARDEFEMPTY.getid1TypeExpr()));
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = <empty> [2]", true, (VARDEFEMPTY.setid2TypeExpr(true),
          VARDEFEMPTY.getid2TypeExpr()));
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = <empty> [3]", true, (VARDEFEMPTY.setid3TypeExpr(true),
          VARDEFEMPTY.getid3TypeExpr()));
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [1]", true, VARDEFEMPTY.getid1AssignExpr());
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [2]", false, VARDEFEMPTY.getid2AssignExpr());
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [3]", true, VARDEFEMPTY.getid3AssignExpr());
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [4]", undefined, VARDEFEMPTY.getid1AssignExprB());
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [5]", undefined, VARDEFEMPTY.getid2AssignExprB());
      Assert.eq( "var VariableBindingList, Identifier = AssignmentExpression [6]", true, VARDEFEMPTY.getid3AssignExprB());
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = AssignmentExpression [1]", true, VARDEFEMPTY.getid1TypeExprAssignExpr());
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = AssignmentExpression [2]", false, VARDEFEMPTY.getid2TypeExprAssignExpr());
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = AssignmentExpression [3]", true, VARDEFEMPTY.getid3TypeExprAssignExpr());
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = AssignmentExpression [4]", false, VARDEFEMPTY.getid1TypeExprAssignExprB());
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = AssignmentExpression [5]", false, VARDEFEMPTY.getid2TypeExprAssignExprB());
      Assert.eq( "var VariableBindingList, Identifier : TypeExpression = AssignmentExpression [6]", true, VARDEFEMPTY.getid3TypeExprAssignExprB());
      Assert.eq( "var Identifier, Identifier : TypeExpression = <empty> [1]", true, (VARDEFEMPTY.setidA(true),
          VARDEFEMPTY.getidA()));
      Assert.eq( "var Identifier, Identifier : TypeExpression = <empty> [2]", true, (VARDEFEMPTY.setidB(true),
          VARDEFEMPTY.getidB()));
      Assert.eq( "var Identifier, Identifier : TypeExpression = AssignmentExpression [1]", false, VARDEFEMPTY.getidAAssign() )
      Assert.eq( "var Identifier, Identifier : TypeExpression = AssignmentExpression [2]", true, VARDEFEMPTY.getidBAssign() )
      Assert.eq( "var Identifier, Identifier : TypeExpression = AssignmentExpression [3]", undefined, VARDEFEMPTY.getidAAssignB() )
      Assert.eq( "var Identifier, Identifier : TypeExpression = AssignmentExpression [4]", true, VARDEFEMPTY.getidBAssignB() )
      var arr = new Array(1,2,3);
      Assert.eq( "var Identifier : TypeExpressionA, Identifier : TypeExpressionB = <empty> [1]", arr, (VARDEFEMPTY.setidTypeExprA(arr),
          VARDEFEMPTY.getidTypeExprA()) );
      Assert.eq( "var Identifier : TypeExpressionA, Identifier : TypeExpressionB = <empty> [2]", false, (VARDEFEMPTY.setidTypeExprB(false),
          VARDEFEMPTY.getidTypeExprB()) );
      Assert.eq( "var Identifier : TypeExpressionA, Identifier : TypeExpressionB = AssignmentExpression [1]", arr.toString(), VARDEFEMPTY.getidTypeExprAAssign().toString())
      Assert.eq( "var Identifier : TypeExpressionA, Identifier : TypeExpressionB = AssignmentExpression [2]", true, VARDEFEMPTY.getidTypeExprBAssign() )
      Assert.eq( "var Identifier : TypeExpressionA, Identifier : TypeExpressionB = AssignmentExpression [3]", null, VARDEFEMPTY.getidTypeExprAAssignB())
      Assert.eq( "var Identifier : TypeExpressionA, Identifier : TypeExpressionB = AssignmentExpression [4]", true, VARDEFEMPTY.getidTypeExprBAssignB() )
      Assert.eq( "var Identifier, Identifier : TypeExpressionA, Identifier : TypeExpressionB = <empty> [1]", true, (VARDEFEMPTY.setidId(true),
          VARDEFEMPTY.getidId()) );
      Assert.eq( "var Identifier, Identifier : TypeExpressionA, Identifier : TypeExpressionB = <empty> [2]", arr, (VARDEFEMPTY.setidIdTypeExprA(arr),
          VARDEFEMPTY.getidIdTypeExprA()) );
      Assert.eq( "var Identifier, Identifier : TypeExpressionA, Identifier : TypeExpressionB = <empty> [3]", false, (VARDEFEMPTY.setidIdTypeExprB(false),
          VARDEFEMPTY.getidIdTypeExprB()) );
      Assert.eq( "var Identififer, Identifier : TypeExpressionA, Identifier : TypeExpressionB = AssignmentExpression [1]", false, VARDEFEMPTY.getidIdAssign());
      Assert.eq( "var Identififer, Identifier : TypeExpressionA, Identifier : TypeExpressionB = AssignmentExpression [2]", arr.toString(), VARDEFEMPTY.getidIdTypeExprAAssign().toString());
      Assert.eq( "var Identififer, Identifier : TypeExpressionA, Identifier : TypeExpressionB = AssignmentExpression [3]", true, VARDEFEMPTY.getidIdTypeExprBAssign());
      Assert.eq( "var Identififer, Identifier : TypeExpressionA, Identifier : TypeExpressionB = AssignmentExpression [4]", undefined, VARDEFEMPTY.getidIdAssignB());
      Assert.eq( "var Identififer, Identifier : TypeExpressionA, Identifier : TypeExpressionB = AssignmentExpression [5]", null, VARDEFEMPTY.getidIdTypeExprAAssignB());
      Assert.eq( "var Identififer, Identifier : TypeExpressionA, Identifier : TypeExpressionB = AssignmentExpression [6]", true, VARDEFEMPTY.getidIdTypeExprBAssignB());
    }
  }
}
