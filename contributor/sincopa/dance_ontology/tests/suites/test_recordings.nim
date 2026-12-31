## Hold file of recording to all that came, whole, cut short or changed, and to its schema.

{.experimental: "strictFuncs".}

import std/[random, sequtils, unittest]

import protobuf_serialization except Recording
import protobuf_serialization/std/enums

import ../../capture/[pieces, recordings]
from ../../capture/recordings_schema as schema import nil


const
  SEED = 2063
  ARRIVALS = 300  ## Take so many packets.
  OTHERS = 40  ## Take so many things of each other kind.
  NOW = 1_798_437_600_000_000'u64  ## Hold microseconds at some moment of 2026.
  FRAME = 8  ## Count bytes that piece takes before its message.


func bytes(text: string): seq[byte] = @(text.toOpenArrayByte(0, text.high))
  ## Get text as bytes that reader takes.


func drawn(rng: var Rand; T: typedesc): T =
  ## Draw value of any type that recording holds; nought at times, and ends of its range.
  let part = rng.rand(9)
  when T is string: result = ["", "gps", "Tänzer ä.flac", "\n"][rng.rand(3)]
  elif T is seq:
    if part > 0:
      for _ in 0..rng.rand(30): result.add rng.drawn(typeof(result[0]))
  elif T is enum: result = T(rng.rand(1..ord(T.high)))
  elif T is SomeFloat: result = (if part == 0: T(0) else: T(rng.rand(-180.0..180.0)))
  elif T is int: result = rng.rand(0..3)  # Place of band or film, of which there are four.
  else: result = (if part == 0: T(0) elif part == 1: T.high else: T(rng.next and uint64(T.high)))


func drawn[T: object](rng: var Rand; list: var seq[T]; count: int) =
  ## Draw so many things of one kind.
  for _ in 0..<count:
    var thing: T
    for name, field in thing.fieldPairs:
      field = rng.drawn(typeof(field))
      when name == "at": field = field mod AT_MOST + 1  # Moment is never nought.
    when T is Motions:
      thing.values.setLen 0
      for _ in 0 ..< (thing.steps.len + 1) * thing.gauge.width:
        thing.values.add float32(rng.rand(-40.0..40.0))
    list.add thing


func drawn(rng: var Rand): Recording =
  ## Draw four bands and what came from them, and all that phone tells beside them.
  for list in result.fields:
    type T = typeof(list[0])
    when T is Band:
      for limb in [Limb.FollowWristRight, Limb.LeadWristLeft, Limb.None, Limb.FollowWristLeft]:
        list.add Band(name: "Dance band Ä" & $ord(limb), limb: limb)
    elif T is Film: rng.drawn list, 4
    elif T is Arrival: rng.drawn list, ARRIVALS
    else: rng.drawn list, OTHERS


func written(recording: Recording): tuple[file: string, ends: seq[int]] =
  ## Write recording as recorder does, and say where each piece ends.
  ##   Bands and films go first, since things that came speak of them.
  result.file = LINE_FORMAT
  for is_told_of in [true, false]:
    for list in recording.fields:
      if (list is seq[Band] or list is seq[Film]) == is_told_of:
        for thing in list:
          result.file.add thing.toPiece
          result.ends.add result.file.len


func count(recording: Recording): int =
  ## Count all things of recording.
  for list in recording.fields: result += list.len


proc checkSame[A, B](ours: A, schemas: B) =
  ## Check that type of module and type of schema hold same names, in same order, and same values.
  when A is seq:
    check ours.len == schemas.len
    for i in 0 ..< min(ours.len, schemas.len): checkSame ours[i], schemas[i]
  elif A is object:
    var names, others: seq[string]
    for name, _ in ours.fieldPairs: names.add name
    for name, _ in schemas.fieldPairs: others.add name
    check names == others
    for name, value in ours.fieldPairs:
      for other, told in schemas.fieldPairs:
        when name == other: checkSame value, told
  elif A is SomeFloat: check cast[uint64](float(ours)) == cast[uint64](float(schemas))
  elif A is string: check ours == schemas
  else: check uint64(ord(ours)) == uint64(ord(schemas))


suite "Internal: Recordings":
  test "recording reads back as it came":
    var rng = initRand(SEED)
    let recording = rng.drawn
    check recording.written.file.bytes.readRecording == (recording, Fault.None, 0)
    check LINE_FORMAT.bytes.readRecording == (Recording(), Fault.None, 0)
    check Recording(bands: @[Band()]).written.file.bytes.readRecording.recording.bands.len == 1


  test "schema reads what recorder writes, and reader takes what schema writes":
    var rng = initRand(SEED + 1)
    let
      recording = rng.drawn
      (file, ends) = recording.written
    var
      told: schema.Recording
      at = LINE_FORMAT.len
    for stop in ends:
      let piece = Protobuf.decode(file.bytes[at+FRAME..<stop], schema.Recording)
      for all, new in fields(told, piece): all.add new
      at = stop
    checkSame recording, told
    check (LINE_FORMAT & Protobuf.encode(told).toPiece).bytes.readRecording ==
      (recording, Fault.None, 0)


  test "file that is cut gives every piece that stands whole":
    var rng = initRand(SEED + 2)
    let
      recording = rng.drawn
      (file, ends) = recording.written
    var whole = 0
    for long in countup(LINE_FORMAT.len, file.len, 23):
      while whole < ends.len and ends[whole] <= long: inc whole
      let
        (got, fault, _) = file.bytes[0..<long].readRecording
        is_whole = long == LINE_FORMAT.len or (whole > 0 and ends[whole-1] == long)
      check fault == (if is_whole: Fault.None else: Fault.Cut)
      check got.count == whole
    check "dance_ontology session 1\n".bytes.readRecording.fault == Fault.Foreign


  test "no bit that changed passes as what came":
    var rng = initRand(SEED + 3)
    let
      recording = rng.drawn
      file = recording.written.file.bytes
    for _ in 0..<400:
      var changed = file
      let at = rng.rand(0..file.high)
      changed[at] = changed[at] xor (1'u8 shl rng.rand(0..7))
      let (got, fault, _) = changed.readRecording
      check fault != Fault.None
      check got.count < recording.count
      for some, all in fields(got, recording):
        for i, thing in some: check thing == all[i]


  test "field and kind that later recorder adds are stepped over, and rest reads":
    var rng = initRand(SEED + 4)
    let
      thing = Arrival(band: 0, at: NOW, packet: @[1'u8, 2, 3])
      later = [0x78'u8, 0x96, 0x01, 0x82, 0x01, 0x02, 0xAA, 0xBB]  # Fields 15 and 16.
      whole = LINE_FORMAT & Band(name: "band").toPiece & thing.toPiece
      message = thing.toPiece.bytes[FRAME..^1]
      longer = @[message[0], message[1] + uint8(later.len)] & message[2..^1] & @later
    check (LINE_FORMAT & Band(name: "band").toPiece & (@later).toPiece & longer.toPiece)
      .bytes.readRecording == whole.bytes.readRecording


  test "piece that no recorder writes costs itself alone, and is counted":
    let
      band = Band(name: "band").toPiece
      later = Fact(at: NOW, name: "phone").toPiece
    for piece in [
      schema.Recording(arrivals: @[schema.Arrival(band: 1, at: NOW)]),  # Band nobody told of.
      schema.Recording(arrivals: @[schema.Arrival(band: 0)]),  # No moment.
      schema.Recording(facts: @[schema.Fact(at: uint64.high, name: "phone")]),  # Past reach.
      schema.Recording(facts: @[schema.Fact(at: NOW, value: "caf\xC3")]),  # Text that is cut.
      schema.Recording(pictures: @[schema.Picture(film: 0, at: NOW)]),  # Film nobody told of.
      schema.Recording(motions: @[
        schema.Motions(gauge: schema.Gauge.GAUGE_TURN, at: NOW, values: @[1'f32, 2])]),
      schema.Recording(motions: @[
        schema.Motions(gauge: schema.Gauge.GAUGE_PRESSURE, at: NOW, steps: @[5'u32],
          values: @[1'f32])]),
      schema.Recording(motions: @[schema.Motions(at: NOW)]),  # No gauge.
    ].mapIt(Protobuf.encode(it).toPiece) & @[
      @[0x22'u8, 2, 0x08, 4].toPiece,  # Gauge that later recorder adds.
      @[0x12'u8, 9, 0x10].toPiece,  # Packet that ends early.
      @[0x12'u8, 2, 0x12, 0].toPiece,  # Moment in form of text.
    ]:
      let (got, fault, refused) = (LINE_FORMAT & band & piece & later).bytes.readRecording
      check fault == Fault.None and refused == 1
      check got.count == 2 and got.facts == @[Fact(at: NOW, name: "phone")]


  test "band or film that is wrong stops reader, since what comes after counts on its place":
    for piece in [
      Protobuf.encode(schema.Recording(bands: @[schema.Band(name: "\xFF\xFE")])).toPiece,
      Protobuf.encode(schema.Recording(films: @[schema.Film(file: "\xFF")])).toPiece,
      @[0x0A'u8, 3, 0x10, 0xFA, 0x01].toPiece,  # Limb 250.
      @[0x0A'u8, 9, 0x10].toPiece,  # Band that ends early.
      @[0x0A'u8, 2, 0x12, 0].toPiece,  # Limb in form of text.
    ]:
      let (got, fault, refused) =
        (LINE_FORMAT & Band().toPiece & piece & Band().toPiece).bytes.readRecording
      check fault == Fault.Wrong and got.bands.len == 1 and refused == 0


  test "recorder cannot write what reader refuses":
    expect AssertionDefect: discard Motions(gauge: Gauge.Turn, at: NOW, values: @[1'f32]).toPiece
    expect AssertionDefect: discard Fact(at: NOW, value: "caf\xC3").toPiece
    expect AssertionDefect: discard Fact(name: "phone").toPiece
