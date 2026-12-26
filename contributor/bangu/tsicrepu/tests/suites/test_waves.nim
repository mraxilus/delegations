## Hold that recorded file becomes wave it was made from, in each form and rate.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, sequtils, unittest]

import ../../src/tsicrepu


const  #  Fix forms, rates and bounds that suite tries.
  FORMS = [(1, 8), (1, 16), (1, 24), (1, 32), (3, 32), (3, 64)]
    ## List each coding of sample with its bits: whole numbers, then floating ones.
  RATES = [8_000, 11_025, 16_000, 22_050, 44_100, 48_000]  ## List rates that recorders use.
  PITCHES = [100.0, 440.0, 1_000.0, 3_000.0]  ## List pitches in Hz that each of `RATES` carries.
  AMPLITUDE = 0.5  ## Fix height of each tone.


func spell(number: uint64, count: int): string =
  ## Spell whole number in `count` bytes, lowest first.
  for i in 0..<count: result.add char((number shr (8 * i)) and 0xFF)


func spellSample(value: float; coding, bits: int): string =
  ## Spell one sample in coding of file.
  if coding == 3:
    return if bits == 32: uint64(cast[uint32](float32(value))).spell(4) else:
      cast[uint64](value).spell(8)
  let whole = int64(round(value * float(1'i64 shl (bits - 1))))
  if bits == 8: uint64(whole + 128).spell(1) else: cast[uint64](whole).spell(bits div 8)


func spellFile(
  channels: openArray[seq[float]]; coding, bits: int; rate: int64; is_extensible = false
): string =
  ## Spell WAV file that holds each channel, with chunk that no reader knows before its samples.
  let width = channels.len * bits div 8
  var
    format = uint64(if is_extensible: 0xFFFE else: coding).spell(2) &
        uint64(channels.len).spell(2) & uint64(rate).spell(4) & uint64(rate * width).spell(4) &
        uint64(width).spell(2) & uint64(bits).spell(2)
    samples = ""
  if is_extensible: format.add 22'u64.spell(2) & 0'u64.spell(6) & uint64(coding).spell(2) &
      0'u64.spell(14)
  for i in 0..channels[0].high:
    for channel in channels: samples.add channel[i].spellSample(coding, bits)
  let body = "WAVE" & "fmt " & uint64(format.len).spell(4) & format & "LIST" & 3'u64.spell(4) &
      "abc\0" & "data" & uint64(samples.len).spell(4) & samples
  "RIFF" & uint64(body.len).spell(4) & body


func tone(pitch: float; rate, count: int; amplitude = AMPLITUDE): seq[float] =
  ## Make wave of one pitch at one rate.
  for i in 0..<count: result.add amplitude * sin(2 * PI * pitch * float(i) / float(rate))



suite "Internal: Waves":
  test "Each form of sample reads back, alone, twice and as extensible file":
    let samples = tone(440, RATE, 500) & @[-1.0, 0.0]
    for (coding, bits) in FORMS:
      let grain = if coding == 1: pow(2.0, 1 - float(bits)) else: 1e-7
      for channels in [@[samples], @[samples, samples]]:
        for is_extensible in [false, true]:
          let wave = channels.spellFile(coding, bits, RATE, is_extensible).toWave
          check wave.samples.len == samples.len
          for i, sample in wave.samples: check abs(sample - samples[i]) <= max(grain, 1e-7)


  test "Wave written as file reads back, and height past full one is cut":
    let
      samples = tone(440, RATE, 501).mapIt(float32(it)) & @[1.5'f32, -1.5]
      read = Wave(samples: samples).toFile.toWave.samples
    check read.len == samples.len
    for i, sample in read: check abs(sample - clamp(samples[i], -1, 1)) <= 1 / 32_768
    check Wave().toFile.toWave.samples.len == 0


  test "Channels are averaged":
    let wave = [@[0.5, -0.5], @[0.25, 0.5]].spellFile(3, 32, RATE).toWave
    check wave.samples == @[0.375'f32, 0.0'f32]


  test "Tone keeps its pitch, height and length at each rate":
    for rate in RATES:
      for pitch in PITCHES:
        let
          wave = [tone(pitch, rate, rate div 4)].spellFile(3, 64, rate).toWave
          expected = tone(pitch, RATE, RATE div 4)
        check abs(wave.samples.len - expected.len) <= 1
        for i in 100 ..< expected.len - 100:  # Ends lack samples that window wants.
          check abs(wave.samples[i] - expected[i]) < 0.002


  test "Pitch above what new rate carries leaves, and never folds back":
    for rate in [44_100, 48_000]:
      let levels = [tone(10_000, rate, rate)].spellFile(3, 32, rate).toWave.levels
      for level in levels[2 .. ^3]: check level < -60  # Tone itself has level of -9.


  test "Audio in pieces of any length changes rate as whole does":
    var state = initRand(0)
    for rate in RATES:
      let samples = tone(440, rate, rate div 4).mapIt(float32(it + state.rand(0.1)))
      var pieces: seq[float32]
      var
        resampler = initResampler(rate)
        at = 0
      while at < samples.len:
        let next = min(samples.len, at + state.rand(0..2_048))
        pieces.add resampler.resample(samples.toOpenArray(at, next - 1))
        at = next
      pieces.add resampler.finish
      checkpoint $rate
      check pieces == samples.resample(rate)
      check pieces.len == (samples.len * RATE + rate - 1) div rate


  test "File that is cut short or no WAV is refused, or gives samples it holds":
    let file = [tone(440, RATE, 20)].spellFile(1, 16, RATE)
    for count in 0..file.len:
      try: check file[0..<count].toWave.samples.len <= 20
      except ValueError: check count < file.len
    expect ValueError: discard "ID3 of some song, which is no wave".toWave
    expect ValueError: discard [@[0.0]].spellFile(2, 16, RATE).toWave  # Coding with no plain form.


  test "Rate that no recorder uses is refused before it costs memory":
    for rate in [1'i64, 3, 7_999, 192_001, 0xFFFFFFFF]:
      expect ValueError: discard [tone(1, RATE, 100)].spellFile(1, 16, rate).toWave
    for rate in [8_000, 192_000]:
      check [tone(1, RATE, 100)].spellFile(1, 16, rate).toWave.samples.len > 0


  test "Sample that is no number, or far above full height, is refused":
    for sample in [NaN, Inf, -Inf, 32_767.0, 1e300]:
      for bits in [32, 64]:
        expect ValueError: discard [@[0.0, sample]].spellFile(3, bits, RATE).toWave
    check [@[1.5, -2.0]].spellFile(3, 32, RATE).toWave.samples == @[1.5'f32, -2.0'f32]


  test "Live samples of 16 bits read as numbers under full height":
    let bytes = ['\0', '\0', '\0', '\x40', '\xFF', '\x7F', '\0', '\x80', '\xFF', '\xFF', '\x01']
    # Odd byte is no sample.
    check bytes.toSamples == [0'f32, 0.5, 32_767 / 32_768, -1, -1 / 32_768]
    check newSeq[char]().toSamples.len == 0


  test "Level follows height of wave, and digital silence has least one":
    for height in [1.0, 0.1, 0.01]:
      let levels = Wave(samples: tone(1_000, RATE, RATE, height).mapIt(float32(it))).levels
      check levels.len == 100
      for level in levels: check abs(level - (20 * log10(height) - 3.01)) < 0.1
    for level in Wave(samples: newSeq[float32](RATE)).levels: check level == LEVEL_LEAST


  test "Lifted wave loses hum and keeps high pitch":
    func level(pitch: float): float =
      ## Read level of lifted tone, half second after it starts.
      Wave(samples: tone(pitch, RATE, RATE).mapIt(float32(it))).lift.levels[50]
    check level(50) < level(3_000) - 25
