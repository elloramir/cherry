package util.math {
  public const LIMIT:int = 7;
  public var calls:int = 0;
  public var label:String = "math";

  public function twice(x:int):int {
    calls += 1;
    return x * 2;
  }

  public function describe():String {
    return label + ":" + twice(LIMIT);
  }
}

package util.text {
  public function twice(s:String):String { return s + s; }
}

package other {
  import util.math.*;

  public class Counter {
    public function run():int { return twice(5) + LIMIT; }
    public function twice(x:int):int { return x * 100; }
  }

  public function useWildcard():int { return calls; }
}

package {
  import util.math.twice;
  import util.math.LIMIT;
  import util.math.calls;
  import util.math.label;
  import util.math.describe;
  import other.Counter;
  import other.useWildcard;

  function check(name:String, got:*, want:*):void {
    if (got != want) { throw new Error(name + ": got " + got + ", wanted " + want); }
  }

  public class Main {
    public function Main() {
      check("twice", twice(21), 42);
      check("const", LIMIT, 7);
      check("var", calls, 1);
      calls += 10;
      check("assigned", calls, 11);
      label = "changed";
      check("string var", describe(), "changed:14");
      check("member shadows import", new Counter().run(), 507);
      check("seen through a wildcard", useWildcard(), 12);
      check("qualified call", util.text.twice("ab"), "abab");
      check("qualified read", util.math.LIMIT, 7);
      util.math.calls = 0;
      check("qualified write", calls, 0);
      shadow();
    }

    private function shadow():void {
      var twice:int = 3;
      check("local shadows import", twice, 3);
    }
  }
}
