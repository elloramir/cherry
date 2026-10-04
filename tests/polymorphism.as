package {
  public class Animal {
    public function Animal() { }
    public function speak():String { return "?"; }
  }
  public class Dog extends Animal {
    public function Dog() { super(); }
    public function speak():String { return "woof"; }
  }
  public class Main {
    public function Main() {
      var a:Animal = new Dog();
      trace(a.speak());
    }
  }
}
