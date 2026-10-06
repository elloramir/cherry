package {
  import shapes.*;
  import shapes.extra.Deep;

  public class Main {
    public function Main() {
      if (new Circle(2).area() != 12) { throw new Error("circle"); }
      if (new Square(3).area() != 9) { throw new Error("square"); }
      if (new Deep(5).value() != 25) { throw new Error("deep"); }
    }
  }
}
