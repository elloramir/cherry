package {
  public interface IFoo { function foo():Number; }
  public class Bar implements IFoo { public function Bar() {} public function foo():Number { return 1; } }
  public class Other { public function Other() {} }
  public class Main {
    public function Main() {
      var b:Object = new Bar();
      trace(b is IFoo);
      trace(b is Other);
    }
  }
}
