## Hold clock of each device to session, by moments that both saw.

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, unittest]

import ../../capture/clocks


const
  DRIFTS = [-1e-4, -5e-5, 0.0, 2e-5, 5e-5, 1e-4]  ## Run devices so much slow or fast.
  CLOCKS = 50  ## Try so many devices at each drift.
  SONG = 240.0  ## Let song last so long, in seconds.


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


  test "one clap leaves rate open, so it gives no clock":
    let mark = Mark(device: tick(1.0), session: moment(2.0))
    check initClock([mark]).isNone
    check initClock([mark, mark]).isNone
    check initClock(newSeq[Mark]()).isNone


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
