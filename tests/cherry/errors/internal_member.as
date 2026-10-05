package {
  import cherry.graphics.gpu.GPU;

  public class Main {
    public function Main() {
      var g:GPU = null;
      g.__destroyTexture(1);
    }
  }
}

// error: '__destroyTexture' is internal to the package of class 'GPU'
