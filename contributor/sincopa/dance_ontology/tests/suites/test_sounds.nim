## Hold clock of film to bands that heard same made-up song, each through its own ear.
##   Songs are strokes near beats of one tempo, so few places look alike by chance.
##   Not covered: echo of room, voices, real music, and song played twice with cloth on one alone.
##     Probe outside tree tried echo and two real songs, and record gives its figures.

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, unittest]

from ../../capture/packets import loudness
import ../../capture/sounds


const
  RATE = 8_000  ## Take so many samples of film each second.
  SECONDS = 48.0  ## Let song last so long.
  GAP = toSpan(0.05)  ## Read across so long at most, as recording of band does.
  OFF_MOST = 1.2  ## Let clock of film stand so many milliseconds off truth.
  HUSH = 1e-9  ## Take song through so little that band hears its own noise alone.


type Song = seq[float]  ## Define sound as numbers, before any ear took it.


func drawn(rng: var Rand; seconds: float): Song =
  ## Draw song: strokes that begin at once and fade, near beats of one tempo.
  result = newSeq[float](int(seconds * RATE))
  let beat = rng.rand(0.28..0.40)
  var at = 0.0
  while at < seconds:
    let
      first = int((at + rng.gauss(0.0, 0.008)) * RATE)
      loud = pow(10.0, rng.rand(2.2..3.6))
      fades = rng.rand(0.02..0.15) * RATE
    for i in 0 ..< int(4.0 * fades):
      if first + i in 0..result.high:
        result[first+i] += loud * exp(-float(i) / fades) * rng.gauss(0.0, 1.0)
    at += beat * float(rng.rand(1..4)) / 4.0


func film(song: Song, rng: var Rand): seq[int16] =
  ## Take song through ear of phone.
  song.mapIt(int16(clamp(it + rng.gauss(0.0, 5.0), -32768.0, 32767.0)))


func band(
  song: Song; rng: var Rand; starts, drift, rubs: float; late = 0.0; most = 0.6
): Stream[Sound, 1] =
  ## Take song through band that woke so many seconds after film began, and runs slow by drift.
  ##   With `rubs`, cloth rubs on it so often each second.
  ##   With `late`, session takes what it heard as so many seconds later than it was.
  ##   With `most`, band hears no more than this share of song.
  let
    count = int((float(song.len) / RATE - starts - 1.0) * 100.0)
    gain = rng.rand(most / 6.0 .. most)
  result = initStream[Sound, 1](count, GAP)
  var rubbed = newSeq[float](count)
  for _ in 0 ..< int(rubs * float(count) / 100.0):
    let (first, lasts, loud) = (rng.rand(count - 1), rng.rand(5..40), rng.rand(200.0..2000.0))
    for i in first ..< min(count, first + lasts): rubbed[i] = loud
  for i in 0..<count:
    var samples: array[RATE div 100, int16]
    let first = (starts + float(i) * 0.01 * (1.0 + drift)) * RATE
    for k in 0..samples.high:
      let heard = song[int(first)+k] * gain + rubbed[i] * rng.gauss(0.0, 1.0)
      samples[k] = int16(clamp(heard + rng.gauss(0.0, 5.0), -32768.0, 32767.0))
    var sample = Sample[Sound, 1](at: Tick(0) + toSpan(float(i + 1) * 0.01 + late))
    sample.row[Sound.Loudness] =
      some(Reading[1](value: [float32(samples.loudness)], trust: toTrust(1.0)))
    doAssert result.add(sample) == Adding.Added


func millisOff(matching: Matching; starts, drift: float): float =
  ## Measure how far clock of film stands off truth, at worse end.
  for mark in matching.marks:
    let
      at = (mark.session - Instant(0)).toSeconds
      truth = starts + at * (1.0 + drift)
    result = max(result, abs((mark.device - Tick(0)).toSeconds - truth) * 1000.0)


func millis(matching: Matching): seq[float] =
  ## Read how late each band stands, in milliseconds; band that tells nothing stands at infinity.
  matching.lates.mapIt(if it.isSome: it.get.toSeconds * 1000.0 else: Inf)


suite "Internal: Sounds":
  test "film is as loud as band says of same hundredth of second, whatever its rate":
    var rng = initRand(2101)
    for rate in [16_000, 44_100, 48_000]:
      let
        samples = newSeqWith(rate, int16(rng.gauss(0.0, 900.0)))
        hearing = samples.heard(rate)
      check hearing.len == 1000 - LEVEL + 1
      for i in countup(0, hearing.len - 1, 97):
        let (first, last) = (i * rate div 1000, (i + LEVEL) * rate div 1000)
        check abs(hearing[i] - float32(samples[first..<last].loudness)) <= 0.51
    check newSeq[int16](RATE div 200).heard(RATE).len == 0  # Less than hundredth of second.
    check newSeq[int16](RATE).heard(RATE)[0] == 0.0


  test "four bands set clock of film at both ends, though cloth rubs on each":
    var rng = initRand(2102)
    for (rubs, drift) in [(0.0, -2e-4), (2.0, 1.5e-4)]:  # Two crystals drift apart by 7 to 10 ms.
      let
        song = rng.drawn(SECONDS)
        starts = rng.rand(1.0..12.0)
        bands = newSeqWith(4, song.band(rng, starts, drift, rubs))
        found = song.film(rng).heard(RATE).matched(bands)
      require found.isSome
      check found.get.millisOff(starts, drift) < OFF_MOST
      check found.get.millis.allIt(it in 0.0..1.5) and found.get.millis.min == 0.0
      check found.get.lead > 0.3


  test "film and band may count from any moment, and each at rate of its own":
    const fast = 1.0009
    var rng = initRand(2106)
    let
      song = rng.drawn(SECONDS)
      (began, woke) = (Tick(0) + toSpan(7_000.0), toSpan(3_000.0))
      heard = song.band(rng, 4.0, 0.0, 0.0)
    var band = initStream[Sound, 1](heard.len, GAP)
    for i in 0..<heard.len:  # Its crystal runs fast.
      let at = (heard[i].at - Tick(0)).toSeconds
      discard band.add Sample[Sound, 1](
        at: Tick(0) + woke + toSpan(fast * at), row: heard[i].row)
    band.clock = initClock([
      Mark(device: Tick(0) + woke, session: Instant(0)),
      Mark(device: Tick(0) + woke + toSpan(fast * 1000.0), session: Instant(0) + toSpan(1000.0)),
    ]).get
    let found = song.film(rng).heard(RATE, start = began).matched([band])
    require found.isSome
    check found.get.millisOff(7_000.0 + 4.0, 0.0) < OFF_MOST


  test "film that heard other song sets no clock, and nor does silence or nothing":
    var rng = initRand(2103)
    let
      song = rng.drawn(SECONDS)
      bands = newSeqWith(2, song.band(rng, 3.0, 0.0, 0.0))
    for seconds in [31, 38, 45]:  # Short film looks more alike by chance.
      let other = rng.drawn(float(seconds))
      check other.film(rng).heard(RATE).matched(bands).isNone
    check newSeq[int16](48 * RATE).heard(RATE).matched(bands).isNone
    check newSeq[int16](0).heard(RATE).matched(bands).isNone
    check song.film(rng).heard(RATE).matched([]).isNone
    check song.film(rng).heard(RATE).matched([initStream[Sound, 1](4, GAP)]).isNone


  test "film of half minute sets clock, and shorter one sets none":
    var rng = initRand(2107)
    let
      song = rng.drawn(SECONDS)
      bands = newSeqWith(2, song.band(rng, 0.0, 0.0, 0.0))
      found = song[8 * RATE ..< 40 * RATE].film(rng).heard(RATE).matched(bands)
    require found.isSome
    check found.get.millisOff(-8.0, 0.0) < OFF_MOST
    check song[8 * RATE ..< 37 * RATE].film(rng).heard(RATE).matched(bands).isNone


  test "song that fits at two places sets no clock, though cloth rubs on one of them alone":
    var rng = initRand(2108)
    let
      song = rng.drawn(35.0)
      twice = concat(song, rng.drawn(5.0), song)
      bar = rng.drawn(8.0)
      loop = concat(newSeqWith(8, bar))
      rubbed = twice.band(rng, 0.0, 0.0, 1.0)
      clean = twice.band(rng, 0.0, 0.0, 0.0)
    var uneven = initStream[Sound, 1](clean.len, GAP)
    for i in 0..<clean.len: discard uneven.add(if i < 3_800: rubbed[i] else: clean[i])
    for (whole, band) in [(twice, clean), (twice, uneven), (loop, loop.band(rng, 0.0, 0.0, 0.0))]:
      check whole[0 ..< 34 * RATE].film(rng).heard(RATE).matched([band]).isNone


  test "band whose packets radio held longer is told by how much, and leaves clock alone":
    var rng = initRand(2104)
    let song = rng.drawn(SECONDS)
    for lates in [[0.0, 0.012, 0.004], [0.040, 0.0, 0.013]]:
      let
        bands = lates.mapIt(song.band(rng, 5.0, 2e-5, 1.0, late = it))
        found = song.film(rng).heard(RATE).matched(bands)
      require found.isSome
      check found.get.millisOff(5.0, 2e-5) < OFF_MOST
      for k, late in found.get.millis: check abs(late - lates[k] * 1000.0) < 1.5


  test "band that heard nothing of song tells nothing, and other one sets clock":
    var rng = initRand(2109)
    let
      song = rng.drawn(SECONDS)
      bands = [HUSH, 0.6, HUSH].mapIt(song.band(rng, 5.0, 0.0, 0.5, most = it))
      found = song.film(rng).heard(RATE).matched(bands)
    require found.isSome
    check found.get.millisOff(5.0, 0.0) < OFF_MOST
    check found.get.lates.mapIt(it.isSome) == @[false, true, false]


  test "band whose clock stands days off sets no clock":
    var rng = initRand(2110)
    let song = rng.drawn(SECONDS)
    var bands = newSeqWith(2, song.band(rng, 5.0, 0.0, 0.0))
    let month = toSpan(30.0 * 24.0 * 3600.0)
    bands[1].clock = initClock([
      Mark(device: Tick(0), session: Instant(0) + month),
      Mark(device: Tick(0) + toSpan(1.0), session: Instant(0) + month + toSpan(1.0)),
    ]).get
    check song.film(rng).heard(RATE).matched(bands).isNone


  test "band that came in pieces, and film that began after it, are laid as well":
    const late = 10 * RATE  # Film misses first ten seconds, which band heard.
    var rng = initRand(2105)
    let
      song = rng.drawn(SECONDS)
      whole = song.band(rng, 2.0, 0.0, 0.0)
    var cut = initStream[Sound, 1](whole.len, GAP)
    for i in 0..<whole.len:
      if i notin 1500..<2100 and i mod 400 > 20: discard cut.add whole[i]
    let found = song[late..^1].film(rng).heard(RATE).matched([cut])
    require found.isSome
    check found.get.millisOff(2.0 - 10.0, 0.0) < OFF_MOST
