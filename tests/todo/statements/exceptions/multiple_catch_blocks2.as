/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Statements/Exceptions/MultipleCatchBlocks2.as

package MultipleCatchBlocks2{
  public class MyErrors2{

    var a:Number;

    public function MyArgumentError(a:*):String
    {
      var k:String = decodeURI("!@#$%^&*()<>?");
      eval(m);
      var arr:Array=new Array(-10);
      return 6;
    }

  }
}

package {
  import cherry.test.Assert;
  import MultipleCatchBlocks2.*;
  import cherry.test.Assert;
  var m:*;

  var thisError:*;
  var thisError1:*;
  var thisError2:*;
  var thisError3:*;
  var thisError4:*;
  var thisError5:*;
  var thisError6:*;
  var thisError7:*;

  public class Main {
    public function Main() {
      var z = new MyErrors2();
      thisError = "no error";
      thisError1 = "no error";
      thisError2 = "no error";
      thisError3 = "no error";
      thisError4 = "no error";
      thisError5 = "no error";
      thisError6 = "no error";
      thisError7 = "no error";
      try {
        z.MyArgumentError();
      }catch(e:ReferenceError){
        thisError=(e.toString()).substr(0,26);
      }catch(e1:TypeError){
        thisError1=(e1.toString()).substr(0,26);
      }catch(e2:ArgumentError){
        thisError2=(e2.toString()).substr(0,26);
      }catch(e3:URIError){
        thisError3=(e3.toString()).substr(0,26);
      }catch(e4:UninitializedError){
        thisError4=(e4.toString()).substr(0,26);
      }catch(e5:EvalError){
        thisError5=(e5.toString()).substr(0,26);
      }catch(e6:RangeError){
        thisError6=(e6.toString()).substr(0,26);
      }catch(e7:Error){
        thisError7=(e7.toString()).substr(0,26);
      }finally{
        Assert.eq( "Testing catch block with Reference Error", "no error" ,thisError);
        Assert.eq( "Testing catch block with Type Error", "no error" ,thisError1);
        Assert.eq( "Testing catch block with Argument Error", "ArgumentError: Error #1063",thisError2);
        Assert.eq( "Testing catch block with URIError", "no error" ,thisError3);
        Assert.eq( "Testing catch block with Eval Error", "no error" ,thisError5);
        Assert.eq( "Testing catch block with Range Error", "no error" ,thisError6);
        Assert.eq( "Testing catch block with Error", "no error" ,thisError7);
      }
    }
  }
}
