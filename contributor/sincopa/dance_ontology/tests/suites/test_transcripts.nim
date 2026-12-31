## Hold session of bands to what their boards read, through packets, radio that waits, and file.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ../../boards/gathering except Reading
import ../../capture/transcripts
import ../../capture/motions except Limb
from ../../capture/packets as packed import nil


const
  SEED = 2064
  SECONDS = 60  ## Record so long.
  STEP_READING = 5_000.0  ## Read motion each so many microseconds of board.
  NOW = 1_798_437_600_000_000.0  ## Hold microseconds at some moment of 2026.
  WAIT_LEAST = 6_000.0  ## Let radio take so many microseconds at least.


type Board = object  #  Define board as it is, whatever recorder learns of it.
  woke: float  ## Hold microseconds on clock of recorder at which it woke.
  excess: float  ## Hold how much faster its crystal runs than clock of recorder.


func countsAt(tick: float, k: int): int16 =
  ## Say what instrument counts along one axis at tick: slow way that anybody can work out again.
  let phase = int64(tick / 1000.0) * int64(k + 2)
  int16(abs(phase mod 12_000 - 6_000) * 3 - 9_000)


func levelAt(tick: float): byte = byte(40 + int64(tick / 10_000.0) mod 100)
  ## Say how loud room is at tick.


proc record(
  rng: var Rand; recording: var Recording; band: int; board: Board; start, stop: float
) =
  ## Let board read from one moment of recorder to other, and radio bring its packets late.
  var
    gathering: Gathering
    tick = start
    free = 0.0
    next_level = start + 3_000.0
  func toRecorder(tick: float): float = board.woke + tick / (1.0 + board.excess)
  while tick < stop:
    if tick >= next_level:
      gathering.add(levelAt(next_level), uint32(int64(next_level)))
      next_level += 10_000.0
    let reading = packed.Reading(
      turn: [countsAt(tick, 0), countsAt(tick, 1), countsAt(tick, 2)],
      pull: [countsAt(tick, 3), countsAt(tick, 4), countsAt(tick, 5)])
    let packet = gathering.add(reading, uint32(int64(tick)))
    if packet.len > 0:
      # Radio takes packet once it is free: mostly soon, and at times seconds late.
      let ready = toRecorder(tick - STEP_READING)
      free = max(free, ready + WAIT_LEAST + rng.rand(0.0..25_000.0))
      if rng.rand(1.0) < 0.004: free += rng.rand(0.0..3_000_000.0)
      recording.arrivals.add Arrival(
        band: band, at: uint64(free), packet: @(packet.data.toOpenArray(0, packet.len - 1)))
    tick += STEP_READING


func bytes(text: string): seq[byte] = @(text.toOpenArrayByte(0, text.high))
  ## Get text as bytes that reader takes.


proc recorded(rng: var Rand): tuple[recording: Recording, boards: seq[Board]] =
  ## Record two bands, whose clocks run apart.
  result.boards = @[
    Board(woke: NOW - 5e6, excess: 60e-6), Board(woke: NOW - 2_700e6, excess: -45e-6)]
  result.recording.bands = @[
    Band(name: "Dance band 00A1", limb: Limb.LeadWristLeft),
    Band(name: "Dance band 00B2", limb: Limb.FollowWristRight)]
  for band, board in result.boards:
    let start = NOW - board.woke
    rng.record(result.recording, band, board, start, start + float(SECONDS) * 1e6)


suite "Internal: Transcripts":
  test "session gives each reading of board, at its moment, however radio waited":
    var rng = initRand(SEED)
    let
      (recording, boards) = rng.recorded
      opened = recording.toSession.bytes.readSession
      nought = float(recording.arrivals.mapIt(it.at).min)  # They stand band by band.
    check opened.fault == Fault.None
    check opened.session.len == 4
    for band, board in boards:
      let motion = toStream[Instrument, 3](opened.session, 2 * band)
      check motion.isSome
      check motion.get.len > SECONDS * 200 - 2 * READINGS_MOST
      var worst = 0.0
      for i in 0..<motion.get.len:
        let
          sample = motion.get[i]
          tick = float(int64(sample.at)) / 1000.0
          turn = packed.toTurn([countsAt(tick, 0), countsAt(tick, 1), countsAt(tick, 2)])
          pull = packed.toPull([countsAt(tick, 3), countsAt(tick, 4), countsAt(tick, 5)])
        check sample.row[Instrument.Turn].get.value == [
          float32(turn.x), float32(turn.y), float32(turn.z)]
        check sample.row[Instrument.Pull].get.value == [
          float32(pull.x), float32(pull.y), float32(pull.z)]
        let
          truth = board.woke + tick / (1.0 + board.excess) - nought
          got = float(int64(motion.get.clock.toSession(sample.at))) / 1000.0
        worst = max(worst, abs(got - truth - WAIT_LEAST))
      checkpoint "clock off by " & $worst & " microseconds at most, past least wait"
      check worst < 1_500.0
      let sound = toStream[Sound, 1](opened.session, 2 * band + 1)
      check sound.isSome and sound.get.len > SECONDS * 100 - 20
      for i in 0..<sound.get.len:
        let sample = sound.get[i]
        check sample.row[Sound.Loudness].get.value[0] ==
          float32(levelAt(float(int64(sample.at)) / 1000.0))


  test "session names each source by limb and by band":
    var rng = initRand(SEED + 1)
    let session = rng.recorded.recording.toSession.bytes.readSession.session
    check "LeadWristLeft" in session[0].name and "00A1" in session[0].name
    check "FollowWristRight" in session[3].name and "00B2" in session[3].name


  test "band that woke anew is source of its own, and packets that never came are counted":
    var
      rng = initRand(SEED + 2)
      recording = Recording(bands: @[Band(name: "Dance band 00C3", limb: Limb.LeadWristRight)])
    rng.record(recording, 0, Board(woke: NOW), 1e6, 11e6)
    let whole = recording.arrivals.len
    for _ in 0..<5: recording.arrivals.delete 20  # Store of board ran over.
    recording.arrivals[40].packet.setLen 9  # Packet that says nothing is lost too.
    let heard = recording.arrivals.len
    rng.record(recording, 0, Board(woke: NOW + 15e6), 1.0007e6, 11e6)  # Ticks never come twice.
    let wearings = recording.wearings
    check wearings.len == 2
    check wearings[0].lost == 6 and wearings[1].lost == 0
    check wearings[0].motion.len == (whole - 6) * READINGS_MOST
    check wearings[1].motion.len == (recording.arrivals.len - heard) * READINGS_MOST
    check wearings[1].marks.len == 2
    check recording.toSession.bytes.readSession.fault == Fault.None


  test "packets that band sends again after its link broke count once":
    var
      rng = initRand(SEED + 3)
      recording = Recording(bands: @[Band(name: "Dance band 00D4", limb: Limb.LeadWristLeft)])
    rng.record(recording, 0, Board(woke: NOW), 1e6, 21e6)
    let whole = recording.wearings
    for spot in [(200, 8), (90, 5), (30, 8), (12, 12)]:
      let (at, count) = spot
      # Put copies after break, each of them somewhat later than one that they follow.
      var copies = recording.arrivals[at-count..<at]
      for copy in copies.mitems: copy.at = recording.arrivals[at-1].at + 1_000_000
      recording.arrivals = recording.arrivals[0..<at] & copies & recording.arrivals[at..^1]
    let wearings = recording.wearings
    check wearings.len == 1 and wearings[0].lost == 0
    check wearings[0].motion.len == whole[0].motion.len
    check wearings[0].marks == whole[0].marks


  test "packet that radio lost as link broke takes its place once band sends it again":
    var
      rng = initRand(SEED + 4)
      recording = Recording(bands: @[Band(name: "Dance band 00E5", limb: Limb.LeadWristLeft)])
    rng.record(recording, 0, Board(woke: NOW), 1e6, 9e6)
    let
      whole = recording.wearings[0]
      at = recording.arrivals.len div 2
    for missing in 0 ..< 1 shl REWIND:  # Let each choice of last few be what radio lost.
      var (heard, copies) = (recording, recording.arrivals[at-REWIND..<at])
      heard.arrivals.setLen 0
      for i, arrival in recording.arrivals:
        if i == at: heard.arrivals.add copies.mapIt(
          Arrival(band: it.band, at: arrival.at, packet: it.packet))
        let back = at - 1 - i
        if back in 0..<REWIND and (missing shr back and 1) == 1: continue
        heard.arrivals.add arrival
      let wearings = heard.wearings
      check wearings.len == 1 and wearings[0].lost == 0
      check wearings[0].motion.len == whole.motion.len
      check wearings[0].sound.len == whole.sound.len
      if wearings[0].motion.len != whole.motion.len: break  # One choice that fails says enough.
      check toSeq(0..<whole.motion.len).allIt(wearings[0].motion[it] == whole.motion[it])
      for i in [0, whole.motion.len - 1]:
        let (tick, clocks) = (whole.motion[i].at, [wearings[0].motion.clock, whole.motion.clock])
        check abs((clocks[0].toSession(tick) - clocks[1].toSession(tick)).toSeconds) < 0.03


  test "count at either end of its range is no reading":
    for ends in [int16.high, int16.low]:
      var
        gathering: Gathering
        recording = Recording(bands: @[Band()])
      for i in 0..READINGS_MOST:
        let packet = gathering.add(
          packed.Reading(turn: [0'i16, ends, 0], pull: [0'i16, 0, 2048]), uint32(5_000 * i + 1))
        if packet.len == 0: continue
        recording.arrivals.add Arrival(
          at: 1, packet: @(packet.data.toOpenArray(0, packet.len - 1)))
      let motion = recording.wearings[0].motion
      check motion.len > 0
      check motion[0].row[Instrument.Turn].isNone and motion[0].row[Instrument.Pull].isSome


  test "recording of nothing gives session of nothing":
    check Recording().toSession.bytes.readSession.session.len == 0
    check Recording(bands: @[Band()]).toSession.bytes.readSession.session.len == 0


  test "session holds what phone felt, each reading once and at its moment":
    # Turn stands at each moment, and pull at every third one of those and half way past it.
    #   It begins before anything else came, so it sets start of session.
    var recording = Recording(facts: @[Fact(at: uint64(NOW) + 50_000, name: "phone")])
    func value(at: uint64, k: int): float32 = float32(int64(at - uint64(NOW)) mod 977 + k)
    for batch in 0..<30:
      var turn, pull: Motions
      for i in 0..<20:
        let at = uint64(NOW) + uint64(1_000 + (20 * batch + i) * 5_005)
        if i == 0: turn = Motions(gauge: Gauge.Turn, at: at)
        else: turn.steps.add 5_005
        for k in 0..2: turn.values.add value(at, k)
        if i mod 3 == 0:
          for (late, step) in [(0'u64, 12_513'u32), (2_502'u64, 2_502'u32)]:
            if pull.values.len == 0: pull = Motions(gauge: Gauge.Pull, at: at)
            else: pull.steps.add step
            for k in 0..2: pull.values.add value(at + late, k)
      let pressure = Motions(gauge: Gauge.Pressure, at: turn.at, values: @[1'f32])
      recording.motions.add [pull, turn, pressure]
    let
      opened = recording.toSession.bytes.readSession
      motion = toStream[Instrument, 3](opened.session, 0).get
    check opened.fault == Fault.None and opened.session[0].name == "motion of phone"
    var counts: array[Instrument, int]
    for i in 0..<motion.len:
      let
        sample = motion[i]
        at = uint64(NOW) + 1_000 + uint64(int64(motion.clock.toSession(sample.at)) div 1_000)
      for instrument in Instrument:
        if sample.row[instrument].isNone: continue
        inc counts[instrument]
        check sample.row[instrument].get.value == [value(at, 0), value(at, 1), value(at, 2)]
        # Turn is off by twentieth of radian per second, and pull by 0.4.
        check sample.row[instrument].get.trust ==
          toTrust(if instrument == Instrument.Turn: 0.05 else: 0.4)
    check counts == [Instrument.Pull: 30 * 14, Instrument.Turn: 30 * 20]
