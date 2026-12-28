## Hold form of each source that speaks at moments to what live and recorded dance share.

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, unittest]

import ../../capture/streams


type Instrument {.pure.} = enum  ## Define two parts that sensor of limb speaks of.
  Pull, Turn


const
  RATE = 208  ## Sample so often each second, as sensor of limb does.
  SECONDS = 30  ## Record so long, in seconds.
  COUNT = RATE * SECONDS  ## Count samples of one recording.
  GAP = 0.1.toSpan  ## Read across no longer gap.
  LOOKS = 2000  ## Look at so many moments of each recording.
  WIDTH = 3  ## Take so many numbers for each part.
  CLOCKS = 50  ## Try so many clocks that drift.
  SPREAD = 0.5'f32  ## Let each number be so far off.


type
  Told = Sample[Instrument, WIDTH]  ## Define one sample of sensor.
  Sensor = Stream[Instrument, WIDTH]  ## Define one sensor over time.


func tick(seconds: float): Tick = Tick(0) + seconds.toSpan
  ## Get moment of device so many seconds after its clock starts.


func moment(seconds: float): Instant = Instant(0) + seconds.toSpan
  ## Get moment of session so many seconds after its clock starts.


func pace(part: Instrument, k: int): float = float(ord(part) * WIDTH + k + 1)
  ## Say how fast each number of swinging limb goes round.


func swing(t: float): Row[Instrument, WIDTH] =
  ## Say what limb that swings does at moment: each number at pace of its own.
  for part in Instrument:
    var reading = Reading[WIDTH](trust: SPREAD.toTrust)
    for k in 0..<WIDTH: reading.value[k] = float32(sin(t * pace(part, k)) * pace(part, k))
    result[part] = some(reading)


func recorded(count = COUNT; missing: Slice[int] = 1..0; blind: set[Instrument] = {}): Sensor =
  ## Record limb that swings, but for samples that are missing, or parts that are blind in them.
  result = initStream[Instrument, WIDTH](count, GAP)
  for i in 0..<count:
    var told = Told(at: tick(i / RATE), row: swing(i / RATE))
    if i in missing:
      if blind == {}: continue
      for part in blind: told.row[part] = none(Reading[WIDTH])
    discard result.add(told)


func miss(row: Row[Instrument, WIDTH], t: float): float =
  ## Say how far reading stands off limb that swings, at its worst number.
  let truth = t.swing
  for part in Instrument:
    for k in 0..<WIDTH:
      result = max(result, abs(row[part].get.value[k] - truth[part].get.value[k]))


suite "Internal: Streams":
  test "live source reads as its recording does, at each moment that both have settled":
    # Add samples one by one, and ask live source at moments up to its last sample but one.
    let whole = recorded()
    var
      live = initStream[Instrument, WIDTH](COUNT, GAP)
      rng = initRand(1904)
      count = 0
    for i in 0..<whole.len:
      check live.add(whole[i]) == Adding.Added
      if i mod 100 != 99: continue
      for _ in 0..<LOOKS div (COUNT div 100):
        let at = moment(rng.rand(0.0..float(i - 1) / RATE))
        inc count
        check live.read(at) == whole.read(at)
    check live == whole
    check count > LOOKS div 2


  test "sample reads back as it was added, and curve between two follows limb":
    let stream = recorded()
    var rng = initRand(1905)
    for i in 0..<stream.len: check stream.read(moment(i / RATE)) == stream[i].row
    for _ in 0..<LOOKS:
      # Curve misses by fourth power of step, where straight line misses by its square.
      let t = rng.rand(1.0 / RATE .. float(COUNT - 2) / RATE)
      check stream.read(moment(t)).miss(t) < 2e-5


  test "curve follows bend of samples that come unevenly":
    # Parabola through three samples has one slope at middle one, however far apart they are.
    func bend(t: float): float = 3.0 * t * t - 2.0 * t + 1.0
      ## Say how high parabola is at moment.
    var stream = initStream[Instrument, 1](6, FOREVER)
    for t in [0.0, 0.1, 0.4, 0.5, 1.2, 1.3]:
      let reading = some(Reading[1](trust: SPREAD.toTrust, value: [float32(bend(t))]))
      check stream.add(Sample[Instrument, 1](at: tick(t), row: [reading, reading])) == Adding.Added
    for i in 0..100:
      let t = 0.1 + 1.1 * float(i) / 100.0  # Between second sample and last but one.
      check abs(stream.read(moment(t))[Instrument.Pull].get.value[0] - bend(t)) < 1e-5


  test "part is read between samples that saw it, by neighbours that saw it, at lesser trust":
    # Lose part in sample next to pair that is read, and in one of pair itself.
    var
      rng = initRand(1913)
      full, holed = initStream[Instrument, WIDTH](8, FOREVER)
    let lost = [2, 5]
    for i in 0..<8:
      var told = Told(at: tick(float(i)), row: swing(float(i)))
      for part in Instrument: told.row[part].get.trust = Trust(rng.rand(1.0..9.0))
      check holed.add(
        if i in lost: Told(at: told.at, row: [none(Reading[WIDTH]), told.row[Instrument.Turn]])
        else: told) == Adding.Added
      if i notin lost: check full.add(told) == Adding.Added
    for i in 0..<100:
      let at = moment(rng.rand(0.0..7.0))
      check holed.read(at)[Instrument.Pull] == full.read(at)[Instrument.Pull]
    for i in 0..<7:
      let read = holed.read(moment(float(i) + 0.5))[Instrument.Turn].get.trust
      check float32(read) == min(
        float32(holed[i].row[Instrument.Turn].get.trust),
        float32(holed[i+1].row[Instrument.Turn].get.trust))


  test "samples exactly one gap apart are read across, and any further ones are not":
    for (apart, is_read) in [(int64(GAP), true), (int64(GAP) + 1, false)]:
      var stream = initStream[Instrument, WIDTH](2, GAP)
      for at in [0'i64, apart]:
        check stream.add(Told(at: Tick(at), row: swing(0.0))) == Adding.Added
      # Moment near second sample is nearer to it than gap, yet first one is too far behind it.
      for at in [1'i64, apart div 2, apart - 1]:
        check stream.read(Instant(at))[Instrument.Pull].isSome == is_read


  test "curve needs neighbours, and falls back on what stands about moment without them":
    let two = recorded(2)
    check two.read(moment(0.5 / RATE)).miss(0.5 / RATE) < 3e-3  # Straight line between two.
    check two.read(moment(1.5 / RATE))[Instrument.Pull].isNone
    check recorded(3).read(moment(0.5 / RATE)).miss(0.5 / RATE) < 1.5e-3


  test "gap gives no reading, and neither does moment outside samples":
    let
      missing = 1000..1100  # Longer than gap that stream allows.
      stream = recorded(missing = missing)
    check stream.len == COUNT - missing.len
    for part in Instrument:
      check stream.read(moment(float(missing.a - 1) / RATE))[part].isSome
      check stream.read(moment(float(missing.b + 1) / RATE))[part].isSome
      for i in missing: check stream.read(moment(i / RATE))[part].isNone
      check stream.read(Instant(-1))[part].isNone
      check stream.read(moment(COUNT / RATE))[part].isNone
      check initStream[Instrument, WIDTH](1, GAP).read(Instant(0))[part].isNone


  test "part that nobody saw is lost alone, and short loss of it is read across":
    let
      long = recorded(missing = 1000..1100, blind = {Instrument.Pull})
      short = recorded(missing = 500..503, blind = {Instrument.Pull})
      whole = recorded()
    check long.len == COUNT
    for i in 1000..1100:
      let row = long.read(moment(i / RATE))
      check row[Instrument.Pull].isNone
      check row[Instrument.Turn] == whole.read(moment(i / RATE))[Instrument.Turn]
    for i in 500..503:
      check short[i].row[Instrument.Pull].isNone
      check short.read(moment(i / RATE)).miss(i / RATE) < 5e-3


  test "hidden part reads as if it was never seen, and no sample changes":
    let (stream, before) = (recorded(), recorded())
    for i in countup(0, COUNT - 1, 97):
      let row = stream.read(moment(i / RATE), {Instrument.Turn})
      check row[Instrument.Turn].isNone
      check row[Instrument.Pull] == before.read(moment(i / RATE))[Instrument.Pull]
    check stream == before


  test "sample that stands is read as it was until next one, or until gap is over":
    var
      film = initStream[Instrument, WIDTH](3, GAP, Between.Step)
      tripod = initStream[Instrument, WIDTH](3, FOREVER, Between.Step)
    let told = Told(at: tick(1.0), row: swing(1.0))
    check film.add(told) == Adding.Added and tripod.add(told) == Adding.Added
    check film.read(moment(1.09)) == told.row
    check film.read(moment(1.11))[Instrument.Pull].isNone
    check tripod.read(moment(86_400.0)) == told.row
    check tripod.read(moment(0.99))[Instrument.Pull].isNone


  test "finer clock moves every sample at once, and rewrites none":
    var stream = recorded()
    let
      before = stream.read(moment(10.0))
      marks = [Mark(device: tick(0.0), session: moment(5.0)),
               Mark(device: tick(20.0), session: moment(25.002))]
    stream.clock = marks.initClock.get
    let after = stream.read(moment(15.001))
    for part in Instrument:
      for k in 0..<WIDTH: check abs(before[part].get.value[k] - after[part].get.value[k]) < 1e-5
    check stream[0] == recorded(1)[0]


  test "sample that comes late changes nothing, and full stream says so":
    var stream = recorded(3)
    let before = stream
    check stream.add(stream[1]) == Adding.Full
    var short = initStream[Instrument, WIDTH](3, GAP)
    for i in 0..1: check short.add(before[i]) == Adding.Added
    check short.add(before[0]) == Adding.Late
    check short.add(before[1]) == Adding.Late  # Same moment twice is late too.
    check short.add(before[2]) == Adding.Added
    check short == before
    expect AssertionDefect: discard short[3]


  test "sample that holds no number is refused whole, and next good one goes on":
    # One such number made all of session file after it unreadable (2026-12-28).
    var stream = recorded(3)
    let good = stream[2]
    stream = recorded(3, missing = 2..2)
    let before = stream
    for part in Instrument:
      for wrong in [float32(NaN), float32(Inf), float32(-Inf)]:
        var told = good
        told.row[part].get.value[WIDTH-1] = wrong
        check stream.add(told) == Adding.Wrong
        told = good
        told.row[part].get.trust = Trust(wrong)
        check stream.add(told) == Adding.Wrong
      var told = good
      told.row[part].get.trust = Trust(-1)
      check stream.add(told) == Adding.Wrong
    var far = good
    far.at = Tick(int64.high)
    check stream.add(far) == Adding.Wrong
    check stream == before
    check stream.add(good) == Adding.Added
    expect AssertionDefect: discard toTrust(1e-20)


  test "each count of 16-bit sensor comes back exactly":
    const scale = 0.000488'f32  # Pull of one count, in g, where sensor reads up to 16 g.
    for count in int16.low..int16.high:
      check int(round(float32(count) * scale / scale)) == int(count)


  test "prediction is judged by part, and perfect one of noisy source has no excess":
    # Let source miss limb by its own spread, and hold prediction against it.
    var
      rng = initRand(1908)
      (noisy, off) = (initStream[Instrument, WIDTH](COUNT, GAP),
                      initStream[Instrument, WIDTH](COUNT, GAP))
    let truth = recorded()
    for i in 0..<COUNT:
      var (heard, guess) = (truth[i], truth[i])
      for part in Instrument:
        for k in 0..<WIDTH: heard.row[part].get.value[k] += float32(rng.gauss(0.0, SPREAD))
      for k in 0..<WIDTH: guess.row[Instrument.Turn].get.value[k] += 2.0
      check noisy.add(heard) == Adding.Added
      if i < COUNT div 2: check off.add(guess) == Adding.Added
    let (good, poor) = (truth.compared(noisy), off.compared(noisy))
    for part in Instrument:
      check good.share[part] == 1.0 and poor.share[part] == 0.5
      let miss = good.miss[part].get
      check abs(miss.error - SPREAD) < 0.02
      check miss.excess < 0.08
      check abs(miss.surprise - 0.5) < 0.02  # Prediction owns to spread that it lacks.
    check poor.miss[Instrument.Pull].get.excess < 0.1
    check abs(poor.miss[Instrument.Turn].get.excess - 2.0) < 0.05
    check poor.miss[Instrument.Turn].get.surprise > 5.0


  test "prediction is read where session has moment of source, whatever clock each has":
    let (source, truth) = (recorded(), recorded())
    var late = truth
    late.clock = initClock([
      Mark(device: tick(0.0), session: moment(2.0)),
      Mark(device: tick(20.0), session: moment(22.0))]).get
    for judged in [late.compared(source), source.compared(late)]:
      for part in Instrument:
        # Each has thirty seconds, and one of them starts two later.
        check abs(judged.share[part] - 28.0 / 30.0) < 1e-3
        check judged.miss[part].get.error > 0.5


  test "prediction that read nothing has no miss, rather than one of nought":
    # It had error, excess and surprise of nought, as perfect one has (2026-12-28).
    let nothing = initStream[Instrument, WIDTH](1, GAP).compared(recorded())
    for part in Instrument:
      check nothing.miss[part].isNone
      check nothing.share[part] == 0.0


  test "stream equals itself at each sample, however its clock drifts":
    # Way to session and back came out nanosecond early, and read sample before (2026-12-28).
    var rng = initRand(1912)
    for _ in 0..<CLOCKS:
      var stream = initStream[Instrument, WIDTH](RATE, FOREVER, Between.Step)
      for i in 0..<RATE:
        check stream.add(Told(at: tick(i / RATE), row: swing(i / RATE))) == Adding.Added
      stream.clock = initClock([0.0, SECONDS].mapIt(Mark(
        device: tick(it), session: moment(it * (1.0 + rng.rand(-1e-4..1e-4)))))).get
      let same = stream.compared(stream)
      for part in Instrument:
        check same.share[part] == 1.0
        check same.miss[part].get.error == 0.0
