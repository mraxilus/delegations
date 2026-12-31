## Hold whole take to dance that is known, through packets, radio that waits, and late films.
##   Limb swings, and song plays. Bands read both, and films hear song and see limb.
##   Not covered: strap that slides, and way that film gets wrong for some moments on end.
##     Probe outside tree fitted bands to ways that real reader got wrong so (`PROVENANCE.md`).

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, unittest]

import ../[songs, swings]
from ../../boards/gathering import add, Gathering
import ../../capture/takes
import ../../capture/motions except Limb
import ../../simulation/vector
from ../../capture/packets as packed import nil


const
  SECONDS = 44.0  ## Let song last so long, where law asks for no longer one.
  STEP = 0.005  ## Read motion each so many seconds.
  NOW = 1.8e9  ## Hold seconds of recorder as song begins: some moment of 2027.
  BEGAN = [0.0, 6.5]  ## Begin films so many seconds into song.
  MISS_FILM = 0.3  ## Let film see limb so far off its way, in lengths of limb.


type
  Board = object  ## Define band from when it woke until it slept, whatever recorder learns of it.
    band: int  ## Hold its place among bands; boards of one band stand next to each other.
    woke, slept: float  ## Hold seconds into song at which it woke, and at which it slept.
    drift: float  ## Hold how much its clock gains.
    wait: float  ## Hold seconds that radio takes at least.
    strays: Vector  ## Hold how far its chip reads each turn wrong, in radians per second.
    losses: seq[Slice[float]]  ## Hold seconds of song whose packets never come.
    swing: Swing

  Dance = object  ## Define what was danced, and what was kept of it.
    song: Song
    boards: seq[Board]
    recording: Recording


func tick(board: Board, t: float): float = (t - board.woke) / (1.0 + board.drift)
  ## Read moment of song on clock of board.


func toSong(board: Board, tick: float): float = board.woke + tick * (1.0 + board.drift)
  ## Read moment of board on clock of song.


func toCounts(v: Vector, reach: float): packed.Counts =
  ## Count reading as chip does, so far either way.
  for k, value in [v.x, v.y, v.z]: result[k] = int16(round(value / reach * 32768.0))


func board(rng: var Rand; band: int; wait: float; woke = 1.0; slept = SECONDS): Board =
  ## Draw band whose radio takes so long, on limb that swings some way of its own.
  Board(
    band: band, drift: rng.rand(-6e-5..6e-5), slept: slept, swing: rng.swung, wait: wait,
    woke: woke + rng.rand(0.0..0.5))


proc danced(rng: var Rand; boards: seq[Board]; seconds = SECONDS): Dance =
  ## Let each board read song while it is awake, and radio bring its packets to recorder.
  result.song = rng.drawn(seconds)
  result.boards = boards
  for board in boards:
    if board.band == result.recording.bands.len:
      result.recording.bands.add Band(name: "Dance band", limb: Limb(board.band + 1))

    # Read limb and room by clock of board, and send each packet once it is whole.
    let levels = result.song[0 ..< int(board.slept * RATE)]
      .levels(rng, board.woke, board.drift, rubs = 1.0)
    let begins = rng.rand(0.0..STEP)  # Chip reads by clock of its own, so no two wakes tick alike.
    var
      gathering: Gathering
      heard = 0
      free = 0.0
    for i in 0 ..< int(float(levels.len) * 0.01 / STEP):
      let
        tick = begins + float(i) * STEP
        limbs = [tick - STEP, tick, tick + STEP].mapIt(board.swing.at(board.toSong(it)))
        read = read(limbs[0], limbs[1], limbs[2], STEP)
        reading = packed.Reading(
          pull: read[Instrument.Pull].toCounts(packed.RANGE_PULL * 9.80665),
          turn: (read[Instrument.Turn] + board.strays).toCounts(degToRad(packed.RANGE_TURN)))
      if float(heard + 1) * 0.01 <= tick:
        inc heard
        gathering.add(levels[heard-1], uint32(heard * 10_000))
      let packet = gathering.add(reading, uint32(round(tick * 1e6)))
      if packet.len == 0 or board.losses.anyIt(board.toSong(tick) in it): continue
      free = max(free, board.toSong(tick - STEP) + board.wait + rng.rand(0.0..0.02))
      result.recording.arrivals.add Arrival(
        band: board.band, at: uint64((NOW + free) * 1e6),
        packet: @(packet.data.toOpenArray(0, packet.len - 1)))


func ways(board: Board; rng: var Rand; moments: seq[float]): seq[Option[Vector]] =
  ## Say which way film saw limb run at each moment of song, one in five of them wrong.
  for t in moments:
    let along = board.swing.at(t).axes[0]
    result.add if rng.rand(4) == 0: some(rng.way) else: (along + rng.way * MISS_FILM).unit


func toSession(dance: Dance, t: float): float =
  ## Read moment of song on clock of session, which starts as first packet came.
  t + NOW - float(dance.recording.arrivals.mapIt(it.at).min) * 1e-6  # They stand band by band.


func session(clock: Clock, t: float): float =
  ## Read on clock of session what clock of device says after so many seconds.
  (clock.toSession(Tick(0) + toSpan(t)) - Instant(0)).toSeconds


func every(tenths: Slice[int]): seq[float] =
  ## Count moments of song, one each tenth of second.
  for i in tenths: result.add 0.1 * float(i)


func instants(film: Clock, moments: seq[float]): seq[Instant] =
  ## Read moments of film that began with song on clock of session.
  for t in moments: result.add film.toSession(Tick(0) + toSpan(t))


func miss(tellings: seq[Option[Telling]]; board: Board; moments: seq[float]): float =
  ## Measure how far band says limb off its way, on mean, in degrees.
  for i, t in moments:
    result += radToDeg(float(angleBetween(tellings[i].get.way, board.swing.at(t).axes[0]))) /
      float(moments.len)


suite "Internal: Takes":
  test "films and bands come on one clock, though radio held packets of each band another time":
    var rng = initRand(2201)
    let
      boards = @[rng.board(0, 0.004), rng.board(1, 0.017), rng.board(2, 0.009)]
      dance = rng.danced(boards)
      hearings = [
        dance.song.film(rng).heard(RATE),
        dance.song[int(BEGAN[1] * RATE) .. ^1].film(rng).heard(RATE)]
      take = dance.recording.taken(hearings)
    require take.wearings.len == boards.len
    require take.films.len == 2 and take.films[0].isSome and take.films[1].isSome
    check take.is_tied == @[true, true, true]
    for t in [3.0, 20.0, 40.0]:  # All tell same moment of session, late by least wait of all.
      let truth = dance.toSession(t) + boards[0].wait
      for i, began in BEGAN: check abs(take.films[i].get.session(t - began) - truth) < 0.002
      for i, wearing in take.wearings:
        check wearing.motion.clock == wearing.sound.clock
        check abs(wearing.motion.clock.session(boards[i].tick(t)) - truth) < 0.002


  test "films that know other bands agree, though one band slept early and one woke anew":
    const
      seconds = 150.0
      films = [0.0..56.0, 48.0..104.0, 96.0..150.0]  # First and last know no band together.
    var rng = initRand(2205)
    let
      boards = @[
        rng.board(0, 0.022, slept = 62.0),
        rng.board(1, 0.013, slept = 58.0), rng.board(1, 0.030, woke = 64.0, slept = seconds),
        rng.board(2, 0.004, woke = 86.0, slept = seconds)]
      dance = rng.danced(boards, seconds)
      talk = rng.drawn(seconds)
    var hearings: seq[Hearing]
    for i, film in films:
      var heard = dance.song[int(film.a * RATE) ..< int(film.b * RATE)]
      if i == 1:  # Film between hears talk over song, so it is least clear of all.
        for k, value in heard.mpairs: value += 0.3 * talk[k]
      hearings.add heard.film(rng).heard(RATE)
    for order in [[0, 1, 2], [2, 0, 1], [1, 2, 0]]:
      let take = dance.recording.taken(order.mapIt(hearings[it]))
      require take.wearings.len == boards.len and take.is_tied == @[true, true, true, true]
      require take.films.allIt(it.isSome)
      let late = take.films[0].get.session(10.0) - dance.toSession(films[order[0]].a + 10.0)
      check late in 0.0..0.034  # Some wait of radio stays, and is same for all.
      for i, film in order:
        for t in [2.0, 50.0]:
          let truth = dance.toSession(films[film].a + t) + late
          check abs(take.films[i].get.session(t) - truth) < 0.003
      for i, wearing in take.wearings:
        for t in [boards[i].woke + 2.0, boards[i].slept - 3.0]:
          let truth = dance.toSession(t) + late
          check abs(wearing.motion.clock.session(boards[i].tick(t)) - truth) < 0.003


  test "film that heard other song has no clock, and changes nothing for bands and other film":
    var rng = initRand(2202)
    let
      boards = @[rng.board(0, 0.004), rng.board(1, 0.012)]
      dance = rng.danced(boards)
      own = dance.song.film(rng).heard(RATE)
      other = rng.drawn(SECONDS).film(rng).heard(RATE)
      (alone, both) = (dance.recording.taken([own]), dance.recording.taken([other, own]))
      deaf = dance.recording.taken([other])
    check both.films[0].isNone and deaf.films == @[none(Clock)]
    check both.films[1] == alone.films[0] and alone.films[0].isSome
    check alone.is_tied == @[true, true] and deaf.is_tied == @[false, false]
    for i, wearing in dance.recording.wearings:
      check both.wearings[i].marks == alone.wearings[i].marks
      check deaf.wearings[i].marks == wearing.marks  # Recorder's own clock stays.


  test "band tells way of limb and how it bends, though film gets fifth of ways wrong":
    let moments = every(30..400)
    var
      rng = initRand(2203)
      (way, film, bend, whole) = (0.0, 0.0, 0.0, 0.0)
    let
      boards = @[rng.board(0, 0.004), rng.board(1, 0.012)]
      dance = rng.danced(boards)
      take = dance.recording.taken([dance.song.film(rng).heard(RATE)])
    require take.films[0].isSome
    for i, wearing in take.wearings:
      let
        seen = boards[i].ways(rng, moments)
        tellings = wearing.told(take.films[0].get.instants(moments), seen)
      way += tellings.miss(boards[i], moments) / float(boards.len)
      for k, t in moments:
        require tellings[k].isSome and tellings[k].get.bend.isSome
        let
          swing = boards[i].swing
          truth = swing.at(t - 0.1).at + swing.at(t + 0.1).at - swing.at(t).at * 2.0
        film += radToDeg(float(angleBetween(seen[k].get, swing.at(t).axes[0]))) /
          float(boards.len * moments.len)
        bend += distance(tellings[k].get.bend.get, truth)
        whole += norm(truth)
    checkpoint $(way, film, bend, whole)
    check way < 2.5 and way < 0.15 * film
    check bend < 0.06 * whole  # Bend that nobody turned to room is 0.15 off here.


  test "heading that drifts is followed, through packets that are lost and band that woke anew":
    const seconds = 150.0
    let moments = every(20..1480)
    var
      rng = initRand(2206)
      boards = @[
        rng.board(0, 0.004, slept = seconds),
        rng.board(1, 0.004, slept = 60.0), rng.board(1, 0.004, woke = 70.0, slept = seconds)]
    for board in boards.mitems:
      board.strays = (degToRad(0.5), 0.0, 0.0)  # Chip turns half degree each second by itself.
      let woke = board.woke
      board.losses = @[woke + 25.0 .. woke + 25.1, woke + 40.0 .. woke + 42.0]
    let dance = rng.danced(boards, seconds)
    var instants: seq[Instant]
    for t in moments: instants.add Instant(0) + toSpan(dance.toSession(t) + 0.004)
    for i, wearing in dance.recording.wearings:
      let tellings = wearing.told(instants, boards[i].ways(rng, moments))
      var
        kept: seq[Option[Telling]]
        awake: seq[float]
      for k, t in moments:
        if t < boards[i].woke or t > boards[i].slept: check tellings[k].isNone
        if t notin boards[i].woke + 0.1 .. boards[i].slept - 1.1: continue
        if boards[i].losses.anyIt(t in it.a - 0.1 .. it.b + 0.1): continue
        require tellings[k].isSome
        kept.add tellings[k]
        awake.add t
      let miss = kept.miss(boards[i], awake)
      checkpoint $(i, miss)
      check miss < (if i == 0: 2.0 else: 3.0)  # One fit off whole dance is 3.9 off for first band.


  test "band tells nothing past what it read, nor off sight that is short, all noise or none":
    var rng = initRand(2204)
    let
      boards = @[rng.board(0, 0.004)]
      dance = rng.danced(boards)
      take = dance.recording.taken([dance.song.film(rng).heard(RATE)])
      moments = every(-50..500)
      instants = take.films[0].get.instants(moments)
      ways = boards[0].ways(rng, moments)
      wearing = take.wearings[0]
      tellings = wearing.told(instants, ways)
    var short, noise = newSeq[Option[Vector]](moments.len)
    for i, t in moments:
      if t in 20.0..22.5: short[i] = ways[i]
      noise[i] = some(rng.way)
      if t < boards[0].woke - 0.01 or t > SECONDS - 0.9: check tellings[i].isNone
      elif t in 3.0..42.0: check tellings[i].isSome
    for sight in [short, noise, newSeq[Option[Vector]](moments.len)]:
      for telling in wearing.told(instants, sight): check telling.isNone
    expect AssertionDefect: discard wearing.told([instants[1], instants[0]], ways[0..1])
    expect AssertionDefect: discard wearing.told(instants, ways[0..1])
