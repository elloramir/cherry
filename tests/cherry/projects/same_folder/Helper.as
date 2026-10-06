class Helper {
  public function twice():int {
    var c:Counter = new Counter();
    c.inc();
    c.inc();
    return c.n;
  }
}
