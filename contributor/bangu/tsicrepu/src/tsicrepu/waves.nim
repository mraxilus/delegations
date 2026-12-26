## Read recorded audio as wave, i.e. one channel of samples at one rate.
##   File is WAV: RIFF file whose `fmt ` chunk gives form of samples, and whose `data` holds them.
##     Every other format is turned into WAV before it comes here (`PROVENANCE.md`, Waves).
##   Channels are averaged, and rate becomes `RATE`, since recogniser hears one channel at it.
##     Cost: channel that holds noise alone spoils voice of other.
##   Rate changes through sinc under Hann window, one row of weights for each phase.
##     Audio of page comes in pieces, and pieces give same samples as whole (`Resampler`).
##     Rate shares few factors with `RATE` seldom, so table stays small.
##     Cost: rate such as 22051 takes 16000 rows.
##     File outside `RATES` is refused, since its header alone could ask for all memory there is.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/math


type  #  Define wave, change of its rate, and form of file that holds it.
  Wave* = object  ## Define one channel of sound at `RATE`, whose full height is 1.
    samples*: seq[float32]

  Resampler* = object  ## Define change of audio to `RATE`, open until `finish` closes it.
    up, down: int  ## Give rate of new samples and of old ones, with no factor in common.
    reach: int  ## Give how many old samples new one takes on each side.
    weights: seq[float]  ## Hold one row for each phase; empty where rate stays.
    samples: seq[float32]  ## Hold old samples that next one still reaches.
    place, phase: int  ## Give where next new sample stands between two old ones.

  Coding = enum  ## Define form of one sample in file, by number `fmt ` chunk gives it.
    Integer = 1
    Floating = 3

  Format = object  ## Define form of samples in file.
    coding: Coding
    channels, rate, bytes: int  ## Count channels, samples each second, and bytes of one sample.

const  #  Fix measures of wave that every later stage shares.
  RATE* = 16_000  ## Fix samples each second, as recogniser hears them.
  RATES = 8_000..192_000  ## Bound rates of files, from telephone to studio.
  HEIGHT_MOST = 100.0  ## Fix highest sample taken; floating file may pass full height.
  STEP* = RATE div 100  ## Fix samples of one step of levels and spectra, i.e. 10 ms.
  WINDOW* = STEP * 5 div 2  ## Fix samples one step hears, i.e. 25 ms.
  LIFT* = 0.97'f32  ## Fix share of sample before that each sample loses, which lifts high pitch.
  CROSSINGS = 16  ## Fix zero crossings of sinc on each side; more give sharper edge of band.
  LEVEL_LEAST* = -120.0  ## Fix level of digital silence, which has none, in dB.
  CODE_EXTENSIBLE = 0xFFFE  ## Name coding whose own number stands later in chunk.



#[ Samples ]#

func readLittle(bytes: string; at, count: int): uint64 =
  ## Read whole number of `count` bytes, lowest byte first.
  if at + count > bytes.len:
    raise newException(ValueError,
      "WAV should hold `" & $(at + count) & "` bytes; got `" & $bytes.len & "`.")
  for i in countdown(count - 1, 0): result = result shl 8 or uint64(bytes[at+i].ord)


func readFormat(bytes: string, at: int): Format =
  ## Read form of samples from body of `fmt ` chunk.
  let
    code_plain = int(bytes.readLittle(at, 2))
    code = if code_plain == CODE_EXTENSIBLE: int(bytes.readLittle(at + 24, 2)) else: code_plain
    bits = int(bytes.readLittle(at + 14, 2))
  if code notin [Integer.ord, Floating.ord] or bits notin [8, 16, 24, 32, 64] or
      (code == Floating.ord and bits < 32) or (code == Integer.ord and bits > 32):
    raise newException(ValueError,
      "WAV should hold plain samples; got coding `" & $code & "` of `" & $bits & "` bits.")
  result = Format(
    coding: if code == Integer.ord: Integer else: Floating,
    channels: int(bytes.readLittle(at + 2, 2)),
    rate: int(min(bytes.readLittle(at + 4, 4), uint64(int32.high))),  # `int` of page holds 32 bits.
    bytes: bits div 8,
  )
  if result.channels == 0 or result.rate notin RATES:
    raise newException(ValueError, "WAV should have channel, and rate in `" & $RATES & "`; got `" &
      $result.channels & "` channels at `" & $result.rate & "`.")


func readSample(bytes: string, at: int, format: Format): float =
  ## Read one sample as number whose full height is 1.
  let raw = bytes.readLittle(at, format.bytes)
  case format.coding
  of Floating:
    result = if format.bytes == 4: float(cast[float32](uint32(raw))) else: cast[float64](raw)
    if not (abs(result) <= HEIGHT_MOST):  # No number compares with none, so it fails here too.
      raise newException(ValueError, "Sample should be number up to `" & $HEIGHT_MOST &
        "`, where 1 is full height; got `" & $result & "`.")
  of Integer:
    let
      half = 1'i64 shl (8 * format.bytes - 1)
      height =
        if format.bytes == 1: int64(raw) - half  # Single byte has no sign (8 bits alone).
        elif int64(raw) >= half: int64(raw) - 2 * half
        else: int64(raw)
    result = float(height) / float(half)



#[ Rate ]#

func initResampler*(rate: int): Resampler =
  ## Open change of audio at one rate to `RATE`.
  let
    common = gcd(rate, RATE)
    (up, down) = (RATE div common, rate div common)
    band = min(1.0, up / down)  # Lower rate of two holds band that both can carry.
    reach = int(ceil(float(CROSSINGS) / band))
  result = Resampler(up: up, down: down, reach: reach)
  if rate == RATE: return

  # Weigh samples around each place that new sample can take between two old ones.
  result.weights = newSeq[float](up * (2 * reach))
  for phase in 0..<up:
    for i in 0 ..< 2 * reach:
      let
        distance = float(i - reach + 1) - phase / up
        window = 0.5 + 0.5 * cos(PI * distance / float(reach))
        x = PI * band * distance
      if abs(distance) < float(reach):
        result.weights[phase*2*reach+i] = band * window * (if x == 0: 1.0 else: sin(x) / x)
  result.samples = newSeq[float32](reach - 1)  # Samples before first one are silent.


func resample*(resampler: var Resampler, samples: openArray[float32]): seq[float32] =
  ## Take next samples, and give each new one whose reach they complete.
  ##   Work is `2 * reach` products for each new sample, i.e. 32, or more from higher rate.
  ##   Place of new sample is carried as whole and part, since `int` of page holds 32 bits.
  if resampler.weights.len == 0: return @samples
  resampler.samples.add samples
  let width = 2 * resampler.reach
  while resampler.place + width <= resampler.samples.len:
    var sum = 0.0
    for i in 0..<width:
      sum += float(resampler.samples[resampler.place+i]) *
          resampler.weights[resampler.phase*width+i]
    result.add float32(sum)
    let phase = resampler.phase + resampler.down
    resampler.place += phase div resampler.up
    resampler.phase = phase mod resampler.up

  # Drop samples that no later one reaches.
  let dropped = min(resampler.place, resampler.samples.len)
  resampler.samples = resampler.samples[dropped..^1]
  resampler.place -= dropped


func finish*(resampler: var Resampler): seq[float32] =
  ## Give each new sample that audio still holds, as it ends here; samples past end are silent.
  if resampler.weights.len > 0: result = resampler.resample(newSeq[float32](resampler.reach))


func resample*(samples: openArray[float32], rate: int): seq[float32] =
  ## Change rate of samples to `RATE`.
  var resampler = initResampler(rate)
  resampler.resample(samples) & resampler.finish



#[ File ]#

func toWave*(bytes: string): Wave =
  ## Convert content of WAV file to wave; raise `ValueError` where it is none.
  if bytes.len < 12 or bytes[0..3] != "RIFF" or bytes[8..11] != "WAVE":
    raise newException(ValueError, "File should be WAV, i.e. open with `RIFF` and `WAVE`.")
  var
    at = 12
    format = Format()
  while at + 8 <= bytes.len:
    let
      name = bytes[at..<at+4]
      body = at + 8
      size = min(int(bytes.readLittle(at + 4, 4)), bytes.len - body)  # Stream gives no true size.
    if name == "fmt ": format = bytes.readFormat(body)
    elif name == "data":
      if format.channels == 0: raise newException(ValueError, "WAV should give `fmt ` first.")
      let width = format.bytes * format.channels
      var samples = newSeq[float32](size div width)
      for i in 0..<samples.len:
        var sum = 0.0
        for channel in 0..<format.channels:
          sum += bytes.readSample(body + i * width + channel * format.bytes, format)
        samples[i] = float32(sum / float(format.channels))
      return Wave(samples: samples.resample(format.rate))
    at = body + size + (size and 1)  # Chunk of odd size carries one byte more.
  raise newException(ValueError, "WAV should hold `data` chunk.")


func spellLittle(number: uint64, count: int): string =
  ## Spell whole number in `count` bytes, lowest byte first.
  for i in 0..<count: result.add char(number shr (8 * i) and 0xFF)


func toFile*(wave: Wave): string =
  ## Convert wave to content of WAV file, whose samples are whole numbers of 16 bits.
  ##   Sample past full height is cut there.
  const bytes = 2  # Counts bytes of one sample.
  let size = uint64(bytes * wave.samples.len)
  result = "RIFF" & spellLittle(36 + size, 4) & "WAVEfmt " & 16'u64.spellLittle(4) &
      uint64(Integer.ord).spellLittle(2) & 1'u64.spellLittle(2) &
      uint64(RATE).spellLittle(4) & uint64(bytes * RATE).spellLittle(4) &
      uint64(bytes).spellLittle(2) & uint64(8 * bytes).spellLittle(2) &
      "data" & size.spellLittle(4)
  for sample in wave.samples:
    let whole = int16(clamp(round(float(sample) * 32_768), -32_768, 32_767))
    result.add uint64(cast[uint16](whole)).spellLittle(bytes)


func toSamples*(bytes: openArray[char]): seq[float32] =
  ## Convert bytes of plain samples, each of 16 bits with lowest byte first, whose full height is 1.
  ##   Live audio comes so, with no header; byte after last whole sample is left out.
  for i in countup(0, bytes.len - 2, 2):
    result.add float32(cast[int16](uint16(bytes[i]) or uint16(bytes[i+1]) shl 8)) / 32_768


func lift*(wave: Wave): Wave =
  ## Lift high pitch, i.e. take from each sample most of one before it.
  ##   Hum then counts little, as it does to recogniser.
  result.samples = newSeq[float32](wave.samples.len)
  for i, sample in wave.samples:
    result.samples[i] = sample - LIFT * (if i == 0: sample else: wave.samples[i-1])


func levels*(wave: Wave): seq[float] =
  ## Measure loudness of each step in dB, over `WINDOW` around its centre.
  ##   Loudest wave there is has level of about 0, and digital silence has `LEVEL_LEAST`.
  result = newSeq[float](wave.samples.len div STEP)
  for i in 0..<result.len:
    let
      centre = i * STEP + STEP div 2
      span = max(0, centre - WINDOW div 2)..<min(wave.samples.len, centre + WINDOW div 2)
    var sum = 0.0
    for j in span: sum += float(wave.samples[j])^2
    result[i] = max(LEVEL_LEAST, 10 * log10(sum / float(span.len) + 1e-12))
