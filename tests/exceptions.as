package {
  public function throwText():Number {
    throw "text";
  }

  public function throwNumber():Number {
    throw 42;
  }

  public function returnWithFinally():Number {
    try {
      return 7;
    } finally {
      trace("finally:return");
    }
  }

  public class Main {
    public function Main() {
      trace(returnWithFinally());

      try {
        trace("value=" + throwText());
        trace("unreachable");
      } catch (e:Number) {
        trace("wrong:number");
      } catch (e:String) {
        trace("catch:string");
      } finally {
        trace("finally:caught");
      }

      try {
        throwNumber();
      } catch (e:String) {
        trace("wrong:string");
      } catch (e:Number) {
        trace("catch:number");
      }
    }
  }
}
