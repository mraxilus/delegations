## Hold clock of each device to session, by moments that both saw.

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, unittest]

import ../../capture/clocks


const
  DRIFTS = [-1e-4, -5e-5, 0.0, 2e-5, 5e-5, 1e-4]  ## Run devices so much slow or fast.
  CLOCKS = 50  ## Try so many devices at each drift.
  SONG = 240.0  ## Let song last so long, in seconds.
  WAIT_LEAST = 0.006  ## Let radio take so many seconds at least.


func moment(seconds: float): Instant = Instant(0) + seconds.toSpan
  ## Get moment so many seconds after clock starts.


func tick(seconds: float): Tick = Tick(0) + seconds.toSpan
  ## Get moment of device so many seconds after its clock starts.


func onDevice(session: Instant; start: Tick; excess: float): Tick =
  ## Say what device counts at moment of session, that began to count somewhere of its own.
  start + ((session - Instant(0)).toSeconds / (1.0 + excess)).toSpan



suite "Internal: Clocks":
  test "two claps set clock of each device to within microsecond, however far off it runs":
    var rng = initRand(1906)
    for excess in DRIFTS:
      for _ in 0..<CLOCKS:
        let
          start = Tick(rng.rand(0..int.high shr 12))
          clock = initClock([
            Mark(device: moment(1.0).onDevice(start, excess), session: moment(1.0)),
            Mark(device: moment(SONG).onDevice(start, excess), session: moment(SONG)),
          ]).get
        check abs(clock.drift - excess) < 1e-9
        for _ in 0..<20:
          let at = moment(rng.rand(0.0..SONG))
          check abs((clock.toSession(at.onDevice(start, excess)) - at).toSeconds) < 1e-6
          check abs((clock.toSession(clock.toDevice(at)) - at).toSeconds) < 5e-9


  test "marks that miss by frame of film leave clock off by less than frame":
    # Clap is seen in film to nearest frame, and heard and felt far finer.
    var
      rng = initRand(1907)
      worst = 0.0
    const frame = 1.0 / 60.0
    for excess in DRIFTS:
      for _ in 0..<CLOCKS:
        var marks: seq[Mark]
        for at in [1.0, 2.0, SONG - 1.0, SONG]:
          marks.add Mark(
            device: tick(at / (1.0 + excess)),
            session: moment(at + rng.rand(-0.5..0.5) * frame))
        let clock = marks.initClock.get
        for at in [1.0, SONG / 2.0, SONG]:
          let found = clock.toSession(tick(at / (1.0 + excess)))
          worst = max(worst, abs((found - moment(at)).toSeconds))
    check worst < 0.6 * frame


  test "one clap sets start of device, and takes its rate as that of session":
    # Session read device with one clap on clock that nobody set, 998 s off (2026-12-28).
    let
      mark = Mark(device: tick(1_000.0), session: moment(2.0))
      clock = initClock([mark]).get
    check clock.toSession(tick(1_000.0)) == moment(2.0)
    check clock.toDevice(moment(SONG)) == tick(998.0 + SONG)
    check clock.drift == 0.0
    check initClock([mark, mark]).get == clock
    check initClock(newSeq[Mark]()).isNone


  test "claps too close to pin rate set start alone, and marks that contradict set nothing":
    # Two claps second apart, frame of film off, left clock 4.08 s off at 240 s (2026-12-28).
    for late in [-1.0, 0.0, 1.0]:
      let clock = initClock([
        Mark(device: tick(10.0), session: moment(5.0)),
        Mark(device: tick(11.0), session: moment(6.0 + late / 60.0))]).get
      check abs((clock.toSession(tick(10.0 + SONG)) - moment(5.0 + SONG)).toSeconds) < 1.0 / 60.0
    for (device, session) in [(11.0, 5.0), (11.0, 7.0), (250.0, 243.0), (10.0, 6.0)]:
      check initClock([
        Mark(device: tick(10.0), session: moment(5.0)),
        Mark(device: tick(device), session: moment(session))]).isNone


  test "song that is played faster takes rate that its caller lets it have":
    let marks = [0.0, 60.0, 120.0].mapIt(Mark(device: tick(it * 1.06), session: moment(it)))
    check marks.initClock.isNone
    check abs(marks.initClock(excess_most = 0.1).get.drift + 0.06 / 1.06) < 1e-9


  test "times between moments that lie within reach never run past what 64 bits count":
    for at in [REACH_MOST, -REACH_MOST]:
      check Tick(at).isWithin and Instant(at).isWithin
      check (not Tick(at + int64(sgn(at))).isWithin)
      let clock = initClock([Mark(device: Tick(at), session: Instant(-at))]).get
      check clock.toSession(Tick(at)) == Instant(-at)
    check not Tick(int64.low).isWithin


  test "device that is not set drifts further in one song than frame of film lasts":
    # Say why second clap is asked for: 100 millionths over song.
    let
      naive = initClock([0.0, 1.0].mapIt(Mark(device: tick(it), session: moment(it)))).get
      off = abs((naive.toSession(tick(SONG)) - moment(SONG * (1.0 + 1e-4))).toSeconds)
    check off > 1.0 / 60.0


  test "clock that nobody set is that of session itself":
    for at in [Instant(0), Instant(-5), moment(SONG)]:
      check Clock().toDevice(at) == Tick(int64(at))
      check Clock().toSession(Tick(int64(at))) == at


  test "clock of device that sends by radio comes from arrivals that waited least":
    # Radio waits some milliseconds at best, tens of them mostly, and seconds at times.
    var rng = initRand(77)
    for drift in DRIFTS:
      for _ in 0..<CLOCKS div 5:
        var
          arrivals: seq[Mark]
          free = 0.0
        for i in 0..<int(SONG / 0.075):
          let at = float(i) * 0.075
          free = max(free, at + WAIT_LEAST + rng.rand(0.0..0.03))
          if rng.rand(1.0) < 0.002: free += rng.rand(0.0..4.0)
          arrivals.add Mark(device: tick(at * (1.0 + drift)), session: moment(free))
        let
          marks = arrivals.quickest
          clock = marks.initClock.get
        check marks.len == 2
        for mark in arrivals: check mark.session >= clock.toSession(mark.device) + Span(-10)
        for at in [0.0, SONG / 2.0, SONG]:
          let late = (clock.toSession(tick(at * (1.0 + drift))) - moment(at)).toSeconds
          check late > WAIT_LEAST - 1e-3 and late < WAIT_LEAST + 3e-3


  test "one arrival is its own answer, and none gives none":
    let mark = Mark(device: tick(3.0), session: moment(4.0))
    check newSeq[Mark]().quickest.len == 0
    check [mark].quickest == @[mark]
    check [mark, mark].quickest == @[mark]


  test "device that was away sends its heap at once, and clock still comes from what waited least":
    # Case that review of recorder found: heap of 30 s, then 20 s live, and shorter ones like it.
    var rng = initRand(78)
    for (heap, live) in [(30.0, 20.0), (10.0, 8.0), (2.0, 1.5), (30.0, 200.0), (30.0, 0.0)]:
      for drift in DRIFTS:
        var arrivals: seq[Mark]
        for i in 0..<int((heap + live) / 0.075):
          let
            at = float(i) * 0.075
            free = max(at, heap + 0.02 * at / heap) + WAIT_LEAST + rng.rand(0.0..0.03)
            last = if arrivals.len > 0: arrivals[^1].session else: Instant(int64.low)
          arrivals.add Mark(device: tick(at * (1.0 + drift)), session: max(last, moment(free)))
        let
          clock = arrivals.quickest.initClock
          at_end = heap + live
          late = (clock.get.toSession(tick(at_end * (1.0 + drift))) - moment(at_end)).toSeconds
          late_most = if live > 0.0: 10e-3 else: 0.15  # Heap alone tells no better than its end.
        checkpoint $heap & " s of heap and " & $live & " s live, " & $drift & ": late by " & $late
        check late > 0.0 and late < WAIT_LEAST + late_most
