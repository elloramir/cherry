package {
  public class Animal { public function Animal() { } }
  public class Dog extends Animal { public function Dog() { super(); } }
  public class Main {
    public function Main() {
      var a:Animal = new Dog();
      trace(a is Dog);
      trace(a is Animal);
      var d:Dog = a as Dog;
      trace(d is Dog);
    }
  }
}
