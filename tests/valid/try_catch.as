package {
  public class MyError extends Error { public function MyError(m:String) { super(m, 42); this.name = "MyError"; } }
  public class Main {
    private function risky(n:int):int { if (n > 2) { throw new MyError("big"); } return n; }
    public function Main() {
      for (var i:int = 0; i < 5; i++) {
        try { trace(risky(i)); }
        catch (e:MyError) { trace(e.message, e.errorID); }
        catch (e:Error) { trace("other"); }
        finally { trace("done", i); }
      }
    }
  }
}
