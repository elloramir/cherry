package {
  import cherry.audio.Wav;
  import cherry.audio.Wave;
  import cherry.test.Assert;

  public class Main {
    private function near(label:String, want:Number, got:Number):void {
      Assert.isTrue(label + " (" + got + ")", Math.abs(want - got) < 0.0001);
    }

    public function Main() {
      var wave:Wave = new Wave(100, 2, 22050);
      Assert.eq("a new wave is silent", 0, wave.sample(10, 1));
      for (var i:int = 0; i < 100; i++) {
        wave.setSample(i, 0, Math.sin(i / 5));
        wave.setSample(i, 1, i / 100 - 0.5);
      }
      wave.setSample(0, 1, 3);
      Assert.eq("a sample is clamped", 1, wave.sample(0, 1));
      Assert.eq("outside it is silence", 0, wave.sample(100, 0));
      near("the duration", 100 / 22050, wave.duration);

      var bytes:ByteArray = Wav.encode(wave);
      Assert.eq("16-bit file", 44 + 100 * 2 * 2, bytes.length);
      var back:Wave = Wav.decode(bytes);
      Assert.eq("frames", 100, back.frames);
      Assert.eq("channels", 2, back.channels);
      Assert.eq("rate", 22050, back.rate);
      near("left comes back", Math.sin(37 / 5), back.sample(37, 0));
      near("right comes back", 0.12, back.sample(62, 1));

      /* 8-bit mono, 3 frames, with an odd chunk before the data */
      var raw:ByteArray = new ByteArray();
      var head:Array = [82, 73, 70, 70, 0, 0, 0, 0, 87, 65, 86, 69,
        102, 109, 116, 32, 16, 0, 0, 0, 1, 0, 1, 0, 0x40, 0x1f, 0, 0, 0x40, 0x1f, 0, 0, 1, 0, 8, 0,
        76, 73, 83, 84, 1, 0, 0, 0, 9, 0,
        100, 97, 116, 97, 3, 0, 0, 0, 128, 255, 0];
      for (i = 0; i < head.length; i++) { raw.writeByte(head[i]); }
      var small:Wave = Wav.decode(raw);
      Assert.eq("8-bit frames", 3, small.frames);
      Assert.eq("mono", 1, small.channels);
      Assert.eq("8000 Hz", 8000, small.rate);
      near("128 is the middle", 0, small.sample(0));
      near("255 is near the top", 127 / 128, small.sample(1));
      near("0 is the bottom", -1, small.sample(2));

      Assert.throws("an empty file is not a wav", "Error: not a WAV file", function():void { Wav.decode(new ByteArray()); });
    }
  }
}
