// error: import nothere.Thing: file nothere/Thing.as not found
package {
  import nothere.Thing;

  public class Main {
    public function Main() {
      trace("x");
    }
  }
}
