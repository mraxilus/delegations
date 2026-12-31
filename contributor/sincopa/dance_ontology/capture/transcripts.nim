## Turn recording into session: each band as two sources, and phone, on clock of recorder.
##
##   |---------------|------------------------------------------------------------------------|
##   | Code          | Meaning                                                                |
##   |---------------|------------------------------------------------------------------------|
##   | Wearing       | one band from when it woke until it slept, with what it read           |
##   | wearings      | each wearing of recording, with packets that never came                |
##   | tie           | clock of both streams of wearing, set by marks                         |
##   | start         | moment of recorder from which session counts                           |
##   | shotByPicture | what camera did for each picture, by moment that both have             |
##   | motion        | what phone itself felt, in form that motion of band has                |
##   | toSession     | file of session that holds each of them                                |
##   |---------------|------------------------------------------------------------------------|
##
##   Motion is one source and loudness other, since they speak at moments of their own.
##     Both have clock of same board, so both get same marks.
##   Band that woke anew counts its packets and its ticks from nought.
##     So it is source of its own from there on, with clock of its own.
##   Band sends its last few packets again after link broke (`boards/gathering.rewind`).
##     First of two copies counts, and one that radio had lost takes its place (`tallies`).
##   Clock comes from arrivals that waited least (`clocks.quickest`).
##     Cost: each reading stands late by least wait, some milliseconds. Sound of film sets that.
##   Count at end of its range says only that limb was faster, so that instrument saw nothing then.
##   Trust is what both chips say of offset and noise, so sensor that was set to rest is better.
##     Limb that rests before dance gives that offset. Nothing here takes it off yet.

{.experimental: "strictFuncs".}

import std/[algorithm, options, strformat]

import ./motions except Limb
import ./packets except Reading
import ./[recordings, sessions, sounds, tallies]
import ../simulation/vector


export recordings, sessions, sounds


type  #  Define what recording tells beside its own things.
  Stand* {.pure.} = enum  ## Define what path of camera says: where it is, and its three ways.
    At, Right, Up, Ahead

  Wearing* = object  ## Define one band, from when it woke until it slept or recording ended.
    band*: int  ## Hold its place among bands of recording.
    lost*: int  ## Count packets that never came.
    motion*: Stream[Instrument, 3]
    sound*: Stream[Sound, 1]
    marks*: seq[Mark]  ## Hold moments that set clock of its board.


const
  NANOS_MICRO = 1_000  ## Count nanoseconds in microsecond.
  GAP_MOTION = 0.05  ## Read motion across so many seconds at most: ten readings.
  GAP_SOUND = 0.05  ## Read loudness across so many seconds at most: five levels.
  STEP_LEVEL = 10_000  ## Take so many microseconds from one level to next.
  SPREAD_TURN = 0.05  ## Take turn as off by so many radians per second: 3 degrees, at rest.
  SPREAD_PULL = 0.4  ## Take pull as off by so much: 40 thousandths of weight, at rest.
  SPREAD_LEVEL = 1.0  ## Take level as off by one step.
  MICROS_APART = 1_000'u64
    ## Take shot and picture within so many microseconds as one: pictures come 8,000 apart or more.



#[ Readings ]#

func toTick(micros: float): Tick = Tick(int64(micros * NANOS_MICRO))
  ## Get tick of so many microseconds.


func toReading(value: Vector; counts: Counts; spread: float32): Option[Reading[3]] =
  ## Get reading of one instrument, or none where any count stands at end of its range.
  for count in counts:
    if count in [int16.low, int16.high]: return none(Reading[3])
  some(Reading[3](
    value: [float32(value.x), float32(value.y), float32(value.z)], trust: spread.toTrust))


func add(wearing: var Wearing, packet: Packet) =
  ## Put readings and levels of packet on end of what band read.
  let step = if packet.count > 1: float(packet.span) / float(packet.count - 1) else: 0.0
  for i in 0..<packet.count:
    let reading = packet.readings[i]
    var sample = Sample[Instrument, 3](at: toTick(float(packet.tick) + step * float(i)))
    sample.row[Instrument.Turn] = reading.turn.toTurn.toReading(reading.turn, SPREAD_TURN)
    sample.row[Instrument.Pull] = reading.pull.toPull.toReading(reading.pull, SPREAD_PULL)
    discard wearing.motion.add(sample)  # Late one says nothing that last one did not.
  for i in 0..<packet.count_levels:
    var sample = Sample[Sound, 1](
      at: toTick(float(packet.tick_levels + uint64(i * STEP_LEVEL))))
    sample.row[Sound.Loudness] =
      some(Reading[1](value: [float32(packet.levels[i])], trust: SPREAD_LEVEL.toTrust))
    discard wearing.sound.add(sample)



#[ Wearings ]#

func tie*(wearing: var Wearing, marks: seq[Mark]) =
  ## Set clock of what band read by moments that recorder knows too.
  let clock = marks.initClock
  doAssert clock.isSome, "Marks of band must tell one clock."
  wearing.marks = marks
  wearing.motion.clock = clock.get
  wearing.sound.clock = clock.get


func start*(recording: Recording): uint64 =
  ## Get moment of recorder from which session counts: first one at which anything came.
  result = uint64.high
  for list in recording.fields:
    for thing in list:
      when compiles(thing.at): result = min(result, thing.at)
  if result == uint64.high: result = 0


func toInstant*(at, start: uint64): Instant = Instant((int64(at) - int64(start)) * NANOS_MICRO)
  ## Get moment of session off moment of recorder, and off one from which session counts.


func shotByPicture*(recording: Recording): seq[Option[int]] =
  ## Find shot of each picture; none where camera told nothing of it.
  ##   Both come in order, and shot that film dropped is passed over.
  ##   Film rounds its moments anew, so those of first real phone lay 1 to 2 µs off their shots.
  var next = 0
  for picture in recording.pictures:
    while next < recording.shots.len and recording.shots[next].at + MICROS_APART < picture.at:
      inc next
    let is_near =
      next < recording.shots.len and recording.shots[next].at <= picture.at + MICROS_APART
    result.add if is_near: some(next) else: none(int)


func wearings*(recording: Recording): seq[Wearing] =
  ## Read each band of recording, from when it woke until it slept.
  ##   Packet that does not unpack counts as lost, since next one shows its gap.
  let start = recording.start
  for band in 0..<recording.bands.len:
    var
      packets: seq[Packet]
      arrivals: seq[Mark]
      tally: Tally
      lost = 0  # Hold how many packets earlier wearings lost.
    template close() =
      ## Put wearing that ends here on list, with storage for just what it read.
      if packets.len > 0:
        var (readings, levels) = (0, 0)
        for packet in packets:
          readings += packet.count
          levels += packet.count_levels
        var wearing = Wearing(
          band: band,
          lost: tally.lost - lost,
          motion: initStream[Instrument, 3](readings, GAP_MOTION.toSpan),
          sound: initStream[Sound, 1](levels, GAP_SOUND.toSpan),
        )
        wearing.tie arrivals.quickest
        for packet in packets: wearing.add packet
        result.add wearing
      lost = tally.lost
      packets.setLen 0
      arrivals.setLen 0
    for arrival in recording.arrivals:
      if arrival.band != band: continue
      let packet = arrival.packet.unpack
      if packet.isNone: continue
      case tally.tell(packet.get.sequence, packet.get.tick)
      of Coming.Next: discard
      of Coming.Copy, Coming.Early: continue
      of Coming.Late:
        # Put it in its place. It waited long, so it says nothing of clock.
        var i = packets.len
        while i > 0 and packets[i-1].sequence > packet.get.sequence: dec i
        packets.insert packet.get, i
        continue
      of Coming.Anew: close()
      # Packet is whole at its last reading, so that is moment which left for recorder.
      arrivals.add Mark(
        device: toTick(float(packet.get.tick + uint64(packet.get.span))),
        session: arrival.at.toInstant(start))
      packets.add packet.get
    close()



#[ Phone ]#

func motion*(recording: Recording): Stream[Instrument, 3] =
  ## Read turn and pull that phone felt, on clock of recorder; empty where it told neither.
  ##   Both chips speak at moments of their own, so sample holds both only where those agree.
  type Told = tuple[at: uint64, instrument: Instrument, value: array[3, float32]]
  var tellings: seq[Told]
  for motions in recording.motions:
    let instrument = case motions.gauge
      of Gauge.Pull: Instrument.Pull
      of Gauge.Turn: Instrument.Turn
      of Gauge.None, Gauge.Pressure: continue
    var at = motions.at
    for i in 0..motions.steps.len:
      if i > 0: at += uint64(motions.steps[i-1])
      let value = [motions.values[3*i], motions.values[3*i+1], motions.values[3*i+2]]
      tellings.add (at: at, instrument: instrument, value: value)
  tellings.sort(func(a, b: Told): int = cmp(a.at, b.at))

  # Join what both told at one moment.
  result = initStream[Instrument, 3](tellings.len, GAP_MOTION.toSpan)
  let start = recording.start
  var i = 0
  while i < tellings.len:
    let at = tellings[i].at
    var sample = Sample[Instrument, 3](at: Tick(int64(at - start) * NANOS_MICRO))
    while i < tellings.len and tellings[i].at == at:
      let
        (_, instrument, value) = tellings[i]
        spread = if instrument == Instrument.Turn: SPREAD_TURN else: SPREAD_PULL
      sample.row[instrument] = some(Reading[3](value: value, trust: toTrust(spread)))
      inc i
    discard result.add(sample)  # Reading that is no number says nothing.



#[ Session ]#

func toSession*(recording: Recording; path = none(Stream[Stand, 3])): string =
  ## Write session that holds motion and loudness of each wearing, motion of phone, and path of its
  ##     camera where somebody found that (`surveys`).
  ##   All stand on clock of recorder.
  var journal: Journal
  for wearing in recording.wearings:
    let
      band = recording.bands[wearing.band]
      motion = journal.declare(Origin(name: &"motion of {band.limb}, {band.name}"), wearing.motion)
      sound = journal.declare(Origin(name: &"loudness at {band.limb}, {band.name}"), wearing.sound)
    for mark in wearing.marks:
      for source in [motion, sound]:
        doAssert journal.tell(source, mark), "Clock of recorder must be one that sessions hold."
    doAssert journal.tell(motion, wearing.motion), "Motion must be told in order."
    doAssert journal.tell(sound, wearing.sound), "Loudness must be told in order."
  let felt = recording.motion
  if felt.len > 0:
    let source = journal.declare(Origin(name: "motion of phone"), felt)
    doAssert journal.tell(source, Mark()), "Clock of recorder must be one that sessions hold."
    doAssert journal.tell(source, felt), "Motion must be told in order."
    if path.isSome:
      let found = journal.declare(
        Origin(name: "path of camera", maker: "rooms 1", made_from: @[source]), path.get)
      doAssert journal.tell(found, path.get), "Path must be told in order."
  journal.take
