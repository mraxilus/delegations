## Hold whole take to dance that is known, through packets, radio that waits, and late films.
##   Limb swings, and song plays. Two bands read both, and two films hear song and see limb.
##   Not covered: strap that slides, and way that film gets wrong for some moments on end.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]

import ../[songs, swings]
from ../../boards/gathering import add, Gathering
import ../../capture/takes
import ../../capture/motions except Limb
import ../../simulation/vector
from ../../capture/packets as packed import nil


const
  SECONDS = 44.0  ## Let song last so long.
  STEP = 0.005  ## Read motion each so many seconds.
  NOW = 1.8e9  ## Hold seconds of recorder as song begins: some moment of 2027.
  BEGAN = [0.0, 6.5]  ## Begin films so many seconds into song.
  MISS_FILM = 0.3  ## Let film see limb so far off its way, in lengths of limb.


type
  Board = object  ## Define band as it is, whatever recorder learns of it.
    woke, drift: float  ## Hold seconds into song at which it woke, and how much it gains.
    wait: float  ## Hold seconds that radio takes at least.
    swing: Swing

  Dance = object  ## Define what was danced, and what was kept of it.
    song: Song
    boards: seq[Board]
    recording: Recording


func toCounts(v: Vector, reach: float): packed.Counts =
  ## Count reading as chip does, so far either way.
  for k, value in [v.x, v.y, v.z]: result[k] = int16(round(value / reach * 32768.0))


proc danced(rng: var Rand; waits: openArray[float]): Dance =
  ## Let one band for each wait read whole song, and radio bring its packets to recorder.
  result.song = rng.drawn(SECONDS)
  for band, wait in waits:
    let board = Board(
      woke: rng.rand(0.5..2.0), drift: rng.rand(-6e-5..6e-5), wait: wait, swing: rng.swung)
    result.boards.add board
    result.recording.bands.add Band(name: "Dance band", limb: Limb(band + 1))
    func toSong(tick: float): float = board.woke + tick * (1.0 + board.drift)

    # Read limb and room by clock of board, and send each packet once it is whole.
    let levels = result.song.levels(rng, board.woke, board.drift, rubs = 1.0)
    var
      gathering: Gathering
      heard = 0
      free = 0.0
    for i in 0 ..< int(float(levels.len) * 0.01 / STEP):
      let
        tick = float(i) * STEP
        read = read(board.swing.at(toSong(tick - STEP)), board.swing.at(toSong(tick)),
          board.swing.at(toSong(tick + STEP)), STEP)
        reading = packed.Reading(
          pull: read[Instrument.Pull].toCounts(packed.RANGE_PULL * 9.80665),
          turn: read[Instrument.Turn].toCounts(degToRad(packed.RANGE_TURN)))
      if float(heard + 1) * 0.01 <= tick:
        inc heard
        gathering.add(levels[heard-1], uint32(heard * 10_000))
      let packet = gathering.add(reading, uint32(round(tick * 1e6)))
      if packet.len == 0: continue
      free = max(free, toSong(tick - STEP) + board.wait + rng.rand(0.0..0.02))
      result.recording.arrivals.add Arrival(
        band: band, at: uint64((NOW + free) * 1e6),
        packet: @(packet.data.toOpenArray(0, packet.len - 1)))


func ways(dance: Dance; rng: var Rand; band: int; moments: seq[float]): seq[Option[Vector]] =
  ## Say which way film saw limb run at each moment of song, one in five of them wrong.
  for t in moments:
    let along = dance.boards[band].swing.at(t).axes[0]
    result.add if rng.rand(4) == 0: some(rng.way) else: (along + rng.way * MISS_FILM).unit


func toSession(dance: Dance, t: float): float =
  ## Read moment of song on clock of session, which starts as first packet came.
  t + NOW - float(dance.recording.arrivals[0].at) * 1e-6


suite "Internal: Takes":
  test "films and bands come on one clock, though radio held packets of each band another time":
    var rng = initRand(2201)
    let
      waits = [0.004, 0.017, 0.009]
      dance = rng.danced(waits)
      hearings = [
        dance.song.film(rng).heard(RATE),
        dance.song[int(BEGAN[1] * RATE) .. ^1].film(rng).heard(RATE)]
      take = dance.recording.taken(hearings)
    require take.wearings.len == waits.len
    require take.films.len == 2 and take.films[0].isSome and take.films[1].isSome
    for t in [3.0, 20.0, 40.0]:  # All tell same moment of session, late by least wait of all.
      let truth = dance.toSession(t) + waits[0]
      for i, began in BEGAN:
        let film = take.films[i].get.toSession(Tick(0) + toSpan(t - began))
        check abs((film - Instant(0)).toSeconds - truth) < 0.002
      for wearing in take.wearings:
        let
          board = dance.boards[wearing.band]
          tick = Tick(0) + toSpan((t - board.woke) / (1.0 + board.drift))
        check wearing.motion.clock == wearing.sound.clock
        check abs((wearing.motion.clock.toSession(tick) - Instant(0)).toSeconds - truth) < 0.002


  test "film that heard other song has no clock, and changes nothing for bands and other film":
    var rng = initRand(2202)
    let
      dance = rng.danced([0.004, 0.012])
      own = dance.song.film(rng).heard(RATE)
      other = rng.drawn(SECONDS).film(rng).heard(RATE)
      (alone, both) = (dance.recording.taken([own]), dance.recording.taken([other, own]))
      deaf = dance.recording.taken([other])
    check both.films[0].isNone and deaf.films == @[none(Clock)]
    check both.films[1] == alone.films[0] and alone.films[0].isSome
    for i, wearing in dance.recording.wearings:
      check both.wearings[i].marks == alone.wearings[i].marks
      check deaf.wearings[i].marks == wearing.marks  # Recorder's own clock stays.


  test "band tells way of limb and how it bends, though film gets fifth of ways wrong":
    var
      rng = initRand(2203)
      (way, film, bend, whole) = (0.0, 0.0, 0.0, 0.0)
      count = 0
    let
      dance = rng.danced([0.004, 0.012])
      take = dance.recording.taken([dance.song.film(rng).heard(RATE)])
    require take.films[0].isSome
    var moments: seq[float]
    for i in 30..400: moments.add 0.1 * float(i)
    var instants: seq[Instant]
    for t in moments: instants.add take.films[0].get.toSession(Tick(0) + toSpan(t))
    for wearing in take.wearings:
      let
        swing = dance.boards[wearing.band].swing
        seen = dance.ways(rng, wearing.band, moments)
        tellings = wearing.told(instants, seen)
      for i, t in moments:
        require tellings[i].isSome and tellings[i].get.bend.isSome
        let truth = swing.at(t - 0.1).at + swing.at(t + 0.1).at - swing.at(t).at * 2.0
        way += radToDeg(float(angleBetween(tellings[i].get.way, swing.at(t).axes[0])))
        film += radToDeg(float(angleBetween(seen[i].get, swing.at(t).axes[0])))
        bend += distance(tellings[i].get.bend.get, truth)
        whole += norm(truth)
        inc count
    checkpoint $(way / float(count), film / float(count), bend / float(count), whole / float(count))
    check way / float(count) < 2.5 and way < 0.15 * film
    check bend < 0.15 * whole


  test "band tells nothing past what it read, nor where film never saw its limb":
    var rng = initRand(2204)
    let
      dance = rng.danced([0.004])
      take = dance.recording.taken([dance.song.film(rng).heard(RATE)])
    var
      moments: seq[float]
      instants: seq[Instant]
    for i in -50..500: moments.add 0.1 * float(i)
    for t in moments: instants.add take.films[0].get.toSession(Tick(0) + toSpan(t))
    let
      tellings = take.wearings[0].told(instants, dance.ways(rng, 0, moments))
      unseen = take.wearings[0].told(instants, newSeq[Option[Vector]](moments.len))
    for i, t in moments:
      check unseen[i].isNone
      if t < dance.boards[0].woke - 0.01 or t > SECONDS - 0.9: check tellings[i].isNone
      elif t in 3.0..42.0: check tellings[i].isSome
