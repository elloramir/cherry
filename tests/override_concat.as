package {
  public class Animal {
    public var name:String;
    public function Animal(n:String) { name = n; }
    public function speak():String { return name; }
  }
  public class Dog extends Animal {
    public function Dog(n:String) { super(n); }
    public function speak():String { return "woof " + name; }
  }
  public class Main {
    public function Main() {
      var d:Dog = new Dog("rex");
      trace(d.speak());
    }
  }
}
