package {
  class Base { public static const NAME:String = "name"; }
  class Sub extends Base {}

  public class Main {
    public function Main() {
      trace(Sub.NAME);
    }
  }
}

// error: 'NAME' is a static member of 'Base' and is not inherited by 'Sub'
