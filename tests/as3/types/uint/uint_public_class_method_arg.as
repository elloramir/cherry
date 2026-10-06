/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Types/Uint/UintPublicClassMethodArg.as

package UintPublicClassMethodArg {

  public class UintPublicClass{

    public var pubProp:uint;
    public static var pubStatProp:uint;

    public function oneArg(arg:uint):uint {
      return arg;
    }

    public function twoArg(arg1:uint, arg2:uint):uint {
      return arg1+arg2;
    }

    public function threeArg(arg1:uint, arg2:uint, arg3:uint):uint {
      return arg1+arg2+arg3;
    }

    public function diffArg(arg1:uint, arg2:int, arg3:Number):uint{
      return arg1+arg2+arg3;
    }

    public function diffArg2(arg1:int, arg2:uint, arg3:Number):uint{
      return arg1+arg2+arg3;
    }

    public function diffArg3(arg1:Number, arg2:int, arg3:uint):uint{
      return arg1+arg2+arg3;
    }

    public function useProp(arg1:uint):uint {
      pubProp = 10;
      return pubProp+arg1;
    }

  }
}

package {
  import cherry.test.Assert;
  import UintPublicClassMethodArg.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new UintPublicClass();
      Assert.eq( "Calling function with 1 uint argument", 1 , obj.oneArg(1) );
      Assert.eq( "Calling function with 2 uint arguments", 3 , obj.twoArg(1,2) );
      Assert.eq( "Calling function with 3 uint arguments", 6 , obj.threeArg(1,2,3) );
      Assert.eq( "diffArg(uint, int, Number)", 6 , obj.diffArg(1,2,3) );
      Assert.eq( "diffArg(int, uint, Number)", 6 , obj.diffArg2(1,2,3) );
      Assert.eq( "diffArg(Number, int, uint)", 6 , obj.diffArg3(1,2,3) );
      Assert.eq( "useProp(4)", 14 , obj.useProp(4) );
      Assert.eq( "obj.pubProp = 10", 10 , obj.pubProp = 10 );
      Assert.eq( "UintPublicClass.pubStatProp = 11", 11 , UintPublicClass.pubStatProp = 11 );
      var pResult = null;
      try{
        obj.oneArg(-1);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "Precision runtime error one arg", "exception NOT caught", pResult );
      pResult = null;
      try{
        obj.twoArg(1,-2);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "Precision runtime error two args", "exception NOT caught", pResult );
      pResult = null;
      try{
        obj.threeArg(1,-2);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "Precision runtime error three args", "exception caught", pResult );
      pResult = null;
      try{
        obj.diffArg(-1,-2,-3);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "Precision runtime error diffArg", "exception NOT caught", pResult );
      pResult = null;
      try{
        obj.diffArg2(-1,-2,-3);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "Precision runtime error diffArg2", "exception NOT caught", pResult );
      pResult = null;
      try{
        obj.diffArg3(-1,-2,-3);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "Precision runtime error diffArg3", "exception NOT caught", pResult );
      var n:Number = -20;
      pResult = null;
      try{
        obj.oneArg(n);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "var n:Number = -20; obj.oneArg(n);", "exception NOT caught", pResult );
      pResult = null;
      try{
        obj.twoArg(n);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "var n:Number = -20; obj.twoArg(n);", "exception caught", pResult );
      pResult = null;
      try{
        obj.twoArg(n,n);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "var n:Number = -20; obj.twoArg(n,n);", "exception NOT caught", pResult );
      pResult = null;
      try{
        obj.threeArg(n,n,n);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "var n:Number = -20; obj.threeArg(n,n,n);", "exception NOT caught", pResult );
      pResult = null;
      try{
        obj.diffArg(n,n,n);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "var n:Number = -20; obj.diffArg(n,n,n)", "exception NOT caught", pResult );
      pResult = null;
      try{
        obj.diffArg2(n,n,n);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "var n:Number = -20; obj.diffArg2(n,n,n)", "exception NOT caught", pResult );
      pResult = null;
      try{
        obj.diffArg3(n,n,n);
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "var n:Number = -20; obj.diffArg3(n,n,n)", "exception NOT caught", pResult );
      pResult = null;
      try{
        obj.pubProp = -1;
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "obj.pubProp = -1", "exception NOT caught", pResult );
      pResult = null;
      try{
        UintPublicClass.pubStatProp = -1;
        pResult = "exception NOT caught";
      } catch (e) {
        pResult = "exception caught";
      }
      Assert.eq( "UintPublicClass.pubStatProp = -1", "exception NOT caught", pResult );
    }
  }
}
