package {
  public class Main {
    public function Main() {
      var i:int = 0;
      var ptr:int = 0;
      while (i < 320) {
        ptr = mem_alloc(65536);
        if (ptr == 0) { throw "allocation failed"; }
        i += 1;
      }
      if (ptr < 16777216) { throw "linear memory did not grow"; }
      trace("memory grew");
    }
  }
}
