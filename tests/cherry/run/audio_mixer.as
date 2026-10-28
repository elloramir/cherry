package {
  import cherry.audio.Audio;
  import cherry.audio.Sound;
  import cherry.audio.Voice;
  import cherry.audio.Wave;
  import cherry.test.Assert;

  // The bookkeeping of the mixer, which works with or without a device to play to.
  public class Main {
    public function Main() {
      var wave:Wave = new Wave(44100, 1, 44100);
      var beep:Sound = Sound.fromWave(wave);
      Assert.isTrue("a sound has a number", beep.id > 0);
      Assert.eq("and lasts", 1, beep.duration);
      Assert.isTrue("the device plays some rate", Audio.rate >= 8000);

      var loop:Voice = beep.play(0.5, -2, 1, true);
      Assert.isTrue("a voice plays", loop.isPlaying);
      Assert.eq("the pan is clamped", -1, loop.pan);
      loop.volume = 0.25;
      loop.pitch = 100;
      Assert.eq("the pitch is clamped", 16, loop.pitch);
      loop.paused = true;
      Assert.isTrue("a paused voice still plays", loop.isPlaying);
      Assert.isTrue("the mixer counts it", Audio.voiceCount >= 1);
      loop.stop();
      Assert.isFalse("a stopped voice does not", loop.isPlaying);
      Assert.eq("and has no number", 0, loop.id);

      var many:Array = [];
      for (var i:int = 0; i < Audio.VOICES + 8; i++) { many.push(beep.play()); }
      Assert.eq("no more voices than the mixer has", Audio.VOICES, Audio.voiceCount);
      Assert.isFalse("the oldest was taken by a newer one", Voice(many[0]).isPlaying);
      Assert.isTrue("the newest plays", Voice(many[many.length - 1]).isPlaying);
      Audio.stopAll();
      Assert.eq("all stopped", 0, Audio.voiceCount);

      var held:Voice = beep.play(1, 0, 1, true);
      beep.dispose();
      Assert.isFalse("freeing a sound stops its voices", held.isPlaying);
      Assert.throws("a freed sound does not play", "Error: the sound was disposed", function():void { beep.play(); });

      Audio.volume = -1;
      Assert.eq("the volume is never below 0", 0, Audio.volume);
      Audio.paused = true;
      Assert.isTrue("paused", Audio.paused);
      Audio.paused = false;
    }
  }
}
