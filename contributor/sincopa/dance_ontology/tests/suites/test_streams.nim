## Hold form of each source to what live and recorded dance share.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]

import ../../capture/streams


const
  RATE = 208  ## Sample so often each second, as sensor of limb does.
  SECONDS = 30  ## Record so long, in seconds.
  COUNT = RATE * SECONDS  ## Count samples of one recording.
  GAP = 0.1.toSpan  ## Read across no longer gap.
  LOOKS = 2000  ## Look at so many moments of each recording.
  WIDTH = 6  ## Take so many numbers in each sample: pull and turn of one limb.


func moment(seconds: float): Instant = Instant(0) + seconds.toSpan
  ## Get moment so many seconds after clock starts.


func swing(at: Instant): Row[WIDTH] =
  ## Say what limb that swings does at moment: each number at pace of its own.
  let t = (at - Instant(0)).toSeconds
  for k in 0..<WIDTH: result[k] = float32(sin(t * float(k + 1)) * float(k + 1))


func recorded(count = COUNT, missing: Slice[int] = 1..0): Stream[WIDTH] =
  ## Record limb that swings, but for samples that are missing.
  result = initStream[WIDTH](count, GAP)
  for i in 0..<count:
    if i in missing: continue
    let at = moment(float(i) / RATE)
    discard result.add(Sample[WIDTH](at: at, row: at.swing, spread: 0.5))


suite "Internal: Streams":
  test "live source reads as its recording does, at each moment that both have":
    # Add samples one by one, and ask live source at moments up to its end.
    let whole = recorded()
    var
      live = initStream[WIDTH](COUNT, GAP)
      rng = initRand(1904)
      count = 0
    for i in 0..<whole.len:
      check live.add(whole[i]) == Adding.Added
      if i mod 100 != 99: continue
      for _ in 0..<LOOKS div (COUNT div 100):
        let at = moment(rng.rand(0.0..float(i) / RATE))
        inc count
        check live.read(at) == whole.read(at)
        check live.held(at) == whole.held(at)
    check live == whole
    check count > LOOKS div 2


  test "sample reads back as it was added, and moment between two lies between them":
    let stream = recorded()
    var rng = initRand(1905)
    for i in 0..<stream.len: check stream.read(stream[i].at) == some(stream[i])
    for _ in 0..<LOOKS:
      let
        at = moment(rng.rand(0.0..float(COUNT - 1) / RATE))
        sample = stream.read(at)
        true_row = at.swing
      check sample.isSome and sample.get.at == at
      for k in 0..<WIDTH:
        # Straight line across bend misses it by eighth of its bend at most.
        let bend = float(k + 1)^3 / float(RATE)^2 / 8.0
        check abs(sample.get.row[k] - true_row[k]) <= bend + 1e-5


  test "gap gives no reading, and neither does moment outside samples":
    let
      missing = 1000..1100  # Longer than gap that stream allows.
      stream = recorded(missing = missing)
      (first, last) = (moment(float(missing.a - 1) / RATE), moment(float(missing.b + 1) / RATE))
    check stream.len == COUNT - missing.len
    check stream.read(first).isSome and stream.read(last).isSome
    for i in missing: check stream.read(moment(float(i) / RATE)).isNone
    check stream.read(Instant(-1)).isNone
    check stream.held(Instant(-1)).isNone
    check stream.read(moment(float(COUNT) / RATE)).isNone
    check stream.held(moment(float(COUNT) / RATE)).isSome  # Last one is no older than gap.
    check stream.held(moment(float(COUNT) / RATE) + GAP).isNone
    check initStream[WIDTH](1, GAP).read(Instant(0)).isNone


  test "short gap is read across, as one lost packet is":
    let stream = recorded(missing = 500..503)
    for i in 500..503: check stream.read(moment(float(i) / RATE)).isSome


  test "sample that comes late changes nothing, and full stream says so":
    var stream = recorded(3)
    let before = stream
    check stream.add(stream[1]) == Adding.Full
    var short = initStream[WIDTH](3, GAP)
    for i in 0..1: check short.add(before[i]) == Adding.Added
    check short.add(before[0]) == Adding.Late
    check short.add(before[1]) == Adding.Late  # Same moment twice is late too.
    check short.add(before[2]) == Adding.Added
    check short == before
    expect AssertionDefect: discard short[3]


  test "prediction is judged by source it stands in for, and says how much it read":
    let source = recorded()
    var shifted = initStream[WIDTH](COUNT, GAP)
    for i in 0..<source.len div 2:
      var sample = source[i]
      for k in 0..<WIDTH: sample.row[k] += float32(k)
      check shifted.add(sample) == Adding.Added
    let (same, off) = (source.compared(source), shifted.compared(source))
    check same.share == 1.0 and same.count == COUNT
    check off.share == 0.5 and off.count == COUNT div 2
    for k in 0..<WIDTH:
      check same.error[k] == 0.0
      check abs(off.error[k] - float32(k)) < 1e-4
    check initStream[WIDTH](1, GAP).compared(source).count == 0
