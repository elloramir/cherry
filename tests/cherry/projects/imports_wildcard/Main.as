package {
  import shapes.*;

  public class Main {
    public function Main() {
      if (new Square(3).area() != 9) { throw new Error("square"); }
      if (new Rect(2, 5).area() != 10) { throw new Error("rect"); }
    }
  }
}
