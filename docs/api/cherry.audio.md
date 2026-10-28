---
title: cherry.audio
parent: API Reference
nav_order: 2
---

# package `cherry.audio`

| Name | Kind | Summary |
|---|---|---|
| [Audio](#audio) | class | The mixer as a whole: one stereo output that every `Voice` plays into. |
| [Sound](#sound) | class | Samples handed to the mixer, ready to be played any number of times at once. |
| [Voice](#voice) | class | A sound being played, returned by `Sound.play`. |
| [Wav](#wav) | class | WAV (RIFF WAVE) decoder and encoder: PCM of 8, 16, 24 or 32 bits and 32-bit float, mono or stereo. |
| [Wave](#wave) | class | Sound in memory: `frames` sample frames of `channels` samples each (1 mono, 2 stereo, left first), played `rate` frames a second, as 32-bit floats from -1 to 1 (`data`). |

## Audio

```as
public class Audio
```

The mixer as a whole: one stereo output that every `Voice` plays into. Nothing to construct, it is all static. It starts with
the first `Sound`.

<pre>
Audio.volume = 0.7;
Audio.paused = true;   // the game is paused: every voice holds its place
</pre>

### Properties

| Member | Description |
|---|---|
| `public static const VOICES:int = 64` | How many voices can play at once. |

### Methods

#### Audio.isAvailable

```as
public static function get isAvailable():Boolean
```

True when there is a device to play to (it is false, and everything plays silently, on a machine with no sound).

#### Audio.rate

```as
public static function get rate():int
```

Frames a second the device plays.

#### Audio.volume

```as
public static function get volume():Number
```

Loudness of everything, from 0; 1 leaves each voice as it is.

#### Audio.volume

```as
public static function set volume(value:Number):void
```

#### Audio.paused

```as
public static function get paused():Boolean
```

While paused nothing is heard and every voice holds its place.

#### Audio.paused

```as
public static function set paused(value:Boolean):void
```

#### Audio.voiceCount

```as
public static function get voiceCount():int
```

How many voices are playing now.

#### Audio.stopAll

```as
public static function stopAll():void
```

Stops every voice.

#### constructor Audio

```as
public function Audio()
```

## Sound

```as
public class Sound
```

Samples handed to the mixer, ready to be played any number of times at once. It does not need the window. Where there is no audio
device it is still made, and plays nothing. Like every object it is freed once nothing refers to it, and that stops its voices:
keep it in a field, not in a local of the function that plays it.

<pre>
var shot:Sound = Sound.load("shot.wav");
shot.play(0.8, -0.3, 1.1);
</pre>

### Properties

| Member | Description |
|---|---|
| `public var id:int` | The number of the sound in the mixer, 0 once disposed. |
| `public var frames:int` | Sample frames. |
| `public var channels:int` | 1 (mono) or 2 (stereo). |
| `public var rate:int` | Frames a second. |

### Methods

#### constructor Sound

```as
public function Sound(samples:int, frames:int, channels:int = 1, rate:int = 44100)
```

Copies `frames` frames of 32-bit float samples (`samples` is a pointer into linear memory, `frames * channels * 4` bytes, the
channels of a frame side by side) to the mixer, which plays them `rate` frames a second.

#### Sound.load

```as
public static function load(path:String):Sound
```

Reads a WAV file into a new Sound; the samples in memory are freed once the mixer has them.

#### Sound.fromWave

```as
public static function fromWave(wave:Wave):Sound
```

A sound made of a Wave.

#### Sound.duration

```as
public function get duration():Number
```

Seconds it lasts at its own pitch.

#### Sound.play

```as
public function play(volume:Number = 1, pan:Number = 0, pitch:Number = 1, loop:Boolean = false):Voice
```

Plays it from the start and returns the voice that plays it. `volume` from 0, `pan` from -1 (left) to 1 (right), `pitch` the
speed (2 is an octave up), `loop` plays it again and again until the voice stops. When every voice is busy the oldest one that
does not loop is taken; when they all loop the voice returned plays nothing.

#### Sound.dispose

```as
public function dispose():void
```

Stops the voices that play it and frees it.

## Voice

```as
public class Voice
```

A sound being played, returned by `Sound.play`. What is set on it changes the sound as it plays; once the sound ended or was
stopped, `isPlaying` is false and the rest does nothing.

<pre>
var engine:Voice = engineSound.play(0.5, 0, 1, true);
engine.pitch = 1 + speed / 10;
engine.stop();
</pre>

### Properties

| Member | Description |
|---|---|
| `public var id:int` | The number of the voice in the mixer; 0 is a voice that plays nothing. |

### Methods

#### constructor Voice

```as
public function Voice(id:int, volume:Number = 1, pan:Number = 0, pitch:Number = 1)
```

Made by `Sound.play`.

#### Voice.isPlaying

```as
public function get isPlaying():Boolean
```

True until it ends or is stopped, paused or not.

#### Voice.position

```as
public function get position():Number
```

Seconds played from the start of the sound (it starts over each time a loop does).

#### Voice.volume

```as
public function get volume():Number
```

Loudness from 0, 1 as recorded. Changes are smoothed over a few milliseconds.

#### Voice.volume

```as
public function set volume(value:Number):void
```

#### Voice.pan

```as
public function get pan():Number
```

From -1 (left) to 1 (right).

#### Voice.pan

```as
public function set pan(value:Number):void
```

#### Voice.pitch

```as
public function get pitch():Number
```

Speed of playback: 1 as recorded, 2 an octave up and twice as fast.

#### Voice.pitch

```as
public function set pitch(value:Number):void
```

#### Voice.paused

```as
public function get paused():Boolean
```

A paused voice keeps its place and stays silent until it is not.

#### Voice.paused

```as
public function set paused(value:Boolean):void
```

#### Voice.stop

```as
public function stop():void
```

Stops it for good.

## Wav

```as
public class Wav
```

WAV (RIFF WAVE) decoder and encoder: PCM of 8, 16, 24 or 32 bits and 32-bit float, mono or stereo. More channels are mixed down
to stereo.

### Methods

#### Wav.decode

```as
public static function decode(src:ByteArray):Wave
```

Decodes a WAV file into a Wave. Throws an Error that says what is wrong.

#### Wav.encode

```as
public static function encode(wave:Wave):ByteArray
```

Encodes a Wave as a 16-bit PCM WAV file.

#### constructor Wav

```as
public function Wav()
```

## Wave

```as
public class Wave
```

Sound in memory: `frames` sample frames of `channels` samples each (1 mono, 2 stereo, left first), played `rate` frames a second,
as 32-bit floats from -1 to 1 (`data`). Nothing here plays; make a `Sound` from it to hear it.

<pre>
var wave:Wave = Wave.load("shot.wav");
var shot:Sound = new Sound(wave.data.pointer, wave.frames, wave.channels, wave.rate);
</pre>

### Properties

| Member | Description |
|---|---|
| `public var frames:int` | Sample frames: one sample for each channel. |
| `public var channels:int` | 1 (mono) or 2 (stereo). |
| `public var rate:int` | Frames a second. |
| `public var data:ByteArray` | 4 bytes per sample, the channels of a frame side by side, frame after frame. |

### Methods

#### constructor Wave

```as
public function Wave(frames:int, channels:int = 1, rate:int = 44100)
```

Silence of `frames` frames.

#### Wave.load

```as
public static function load(path:String):Wave
```

Reads a WAV file, see `Wav.decode`.

#### Wave.save

```as
public function save(path:String):void
```

Writes it to `path` as a 16-bit WAV file.

#### Wave.duration

```as
public function get duration():Number
```

Seconds it lasts.

#### Wave.sample

```as
public function sample(frame:int, channel:int = 0):Number
```

The sample of `channel` in `frame`.

#### Wave.setSample

```as
public function setSample(frame:int, channel:int, value:Number):void
```

Sets the sample of `channel` in `frame`, clamped to -1..1.

