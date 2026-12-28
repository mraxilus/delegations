## Hold file of session to what its sources told, whole, cut short or changed.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, unittest]

from ../../capture/sessions_schema as schema import nil
import ../../capture/sessions
import ../../capture/sessions_schema except Between, Lasting, Mark, Samples, Session, Source


type
  Instrument {.pure.} = enum  ## Define two parts that sensor of limb speaks of.
    Pull, Turn
  Older {.pure.} = enum  ## Define parts of same sensor as later program knows them.
    Turn, Heat, Pull
  Hand {.pure.} = enum  ## Define lanes of what hands of lead hold.
    Left, Right


const
  WIDTH = 3  ## Take so many numbers for each part.
  COUNT = 40  ## Tell so many samples of each sensor.
  GAP = 0.1.toSpan  ## Read across no longer gap.
  LINE = "dance_ontology session 1\n"  ## Hold name of format as file has it.
  GRAPHS = 200  ## Try so many ways in which sources are made from one another.


func bytes(text: string): seq[byte] = @(text.toOpenArrayByte(0, text.high))
  ## Get text as bytes that reader takes.


func remainder(message: openArray[byte]): uint32 =
  ## Compute CRC-32C bit by bit, as RFC 3720 defines it, to hold table of reader to.
  result = not 0'u32
  for value in message:
    result = result xor value
    for _ in 0..<8: result = (result shr 1) xor (0x82F6_3B78'u32 * (result and 1))
  result = not result


func framed(message: seq[byte]): seq[byte] =
  ## Put length and checksum before message.
  for number in [uint32(message.len), message.remainder]:
    for i in 0..<4: result.add byte((number shr (8 * i)) and 0xFF)
  result.add message


func sensor(seed: int, between = Between.Curve): Stream[Instrument, WIDTH] =
  ## Record sensor that loses one part or other for quarter of its time.
  var rng = initRand(seed)
  result = initStream[Instrument, WIDTH](COUNT, GAP, between)
  var at = Tick(rng.rand(-1_000_000_000..1_000_000_000))
  for _ in 0..<COUNT:
    at = at + Span(rng.rand(1..9_000_000))
    var sample = Sample[Instrument, WIDTH](at: at)
    for part in Instrument:
      if rng.rand(3) == 0: continue
      var reading = Reading[WIDTH](trust: float32(rng.rand(0.01..2.0)).toTrust)
      for k in 0..<WIDTH: reading.value[k] = float32(rng.rand(-16.0..16.0))
      sample.row[part] = some(reading)
    doAssert result.add(sample) == Adding.Added


func with[W: static int](
  stream: Stream[Instrument, W]; at: Tick
): Stream[Instrument, W] =
  ## Put one sample on end of stream, which saw its first part alone.
  result = stream
  var sample = Sample[Instrument, W](at: at)
  sample.row[Instrument.Pull] = some(Reading[W](trust: 1'f32.toTrust))
  doAssert result.add(sample) == Adding.Added


func held(): array[2, Lasting[string]] =
  ## Say what right hand of lead holds, one after other.
  [Lasting[string](first: Tick(-5), last: Tick(20), what: "L–to–r", chance: 0.75),
   Lasting[string](first: Tick(21), last: Tick(21), what: "", chance: 1.0)]


func written(streams: openArray[Stream[Instrument, WIDTH]]; step: int): seq[seq[byte]] =
  ## Write session of sensors, and of holds made from first of them, so many samples to piece.
  var
    journal: Journal
    text: string
  for i, stream in streams: discard journal.declare(Origin(name: "wrist " & $i), stream)
  let holds = journal.declare(
    Origin(name: "holds", maker: "reader 3", made_from: @[0]), initSpans[Hand, string](2))
  text = journal.take
  result.add text.bytes
  for start in countup(0, COUNT - 1, step):
    for i, stream in streams:
      var part = initStream[Instrument, WIDTH](COUNT, GAP)
      for j in 0..<min(COUNT, start + step): discard part.add(stream[j])
      doAssert journal.tell(i, part, start)
    result.add journal.take.bytes
  for mark in [Mark(device: Tick(0), session: Instant(7)),
               Mark(device: Tick(1_000_000_000), session: Instant(1_000_050_000))]:
    doAssert journal.tell(0, mark)
  for lasting in held(): doAssert journal.tell(holds, Hand.Right, lasting)
  result.add journal.take.bytes


func joined(pieces: seq[seq[byte]]): seq[byte] =
  ## Put pieces one after other, as file has them.
  for piece in pieces: result.add piece


func isPrefix(session: Session; stream: Stream[Instrument, WIDTH]; source: int): bool =
  ## Say whether source holds samples of stream from its start on, each as it was told.
  if session.len <= source: return true
  let read = toStream[Instrument, WIDTH](session, source).get
  for i in 0..<read.len:
    if read[i] != stream[i]: return false
  true


suite "Internal: Sessions":
  test "checksum of reference is one that others publish":
    check bytes("123456789").remainder == 0xE306_9283'u32


  test "session reads back as it was told, however its pieces fall":
    let streams = [sensor(1), sensor(2, Between.Step)]
    for step in [1, 7, COUNT]:
      let opened = written(streams, step).joined.readSession
      check opened.fault == Fault.None
      check opened.kept == written(streams, step).joined.len
      check opened.session.len == 3
      for i, stream in streams:
        let read = toStream[Instrument, WIDTH](opened.session, i).get
        check read.len == COUNT
        check opened.session.isPrefix(stream, i)
        check read.between == stream.between
        check read.gap == stream.gap
        check opened.session[i] == Origin(name: "wrist " & $i)

      # Read clock that marks give, holds, and what they were made from.
      let holds = toSpans[Hand](opened.session, 2).get
      check toStream[Instrument, WIDTH](opened.session, 0).get.clock.drift in 4.9e-5..5.1e-5
      check toStream[Instrument, WIDTH](opened.session, 1).get.clock == Clock()
      check holds.len(Hand.Left) == 0
      check holds.len(Hand.Right) == 2
      for i, lasting in held(): check holds[Hand.Right, i] == lasting
      check opened.session[2] == Origin(name: "holds", maker: "reader 3", made_from: @[0])


  test "live session goes on where its reader stopped":
    # Read half session, open streams with room for rest, and add it as it comes.
    let
      whole = sensor(3)
      pieces = written([whole], 10)
      opened = pieces[0..2].joined.readSession
    var stream = toStream[Instrument, WIDTH](opened.session, 0, room = 20).get
    check stream.len == 20
    for i in 20..<COUNT: check stream.add(whole[i]) == Adding.Added
    check stream.add(whole[0]) == Adding.Full


  test "holds that are open go on where their reader stopped":
    let opened = written([sensor(14)], COUNT).joined.readSession
    for room in 0..2:
      var holds = toSpans[Hand](opened.session, 1, room = room).get
      check holds.len(Hand.Right) == 2
      for i in 0..room:
        let next = Lasting[string](first: Tick(100 + i), last: Tick(100 + i))
        check holds.add(Hand.Right, next) == (if i < room: Adding.Added else: Adding.Full)


  test "writer goes on with file that was cut, and it reads as if nothing had happened":
    let
      stream = sensor(13)
      pieces = written([stream], 10)
      file = pieces.joined
      cut = file[0 ..< file.len - pieces[^1].len - 5].readSession  # Fourth ten are cut.
    check cut.fault == Fault.Cut
    var
      journal = cut.session.toJournal
      text: string
    let read = toStream[Instrument, WIDTH](cut.session, 0).get
    check read.len == 30
    check not journal.tell(0, stream)  # Journal knows what file holds.
    check journal.tell(0, stream, read.len)
    check journal.declare(Origin(name: "later"), stream) == cut.session.len
    text.add journal.take
    let whole = readSession(file[0..<cut.kept] & text.bytes)
    check whole.fault == Fault.None
    check toStream[Instrument, WIDTH](whole.session, 0).get.len == COUNT
    check whole.session.isPrefix(stream, 0)
    check whole.session.len == cut.session.len + 1


  test "file that is cut gives every piece that stands whole, and says that it was cut":
    let
      stream = sensor(4)
      pieces = written([stream], 9)
      file = pieces.joined
    var ends = @[LINE.len]
    for piece in pieces: ends.add (if ends.len == 1: 0 else: ends[^1]) + piece.len
    for length in 0..file.len:
      let opened = file[0..<length].readSession
      if length < LINE.len:
        check opened.fault == Fault.Foreign
        continue
      check opened.fault == (if length in ends: Fault.None else: Fault.Cut)
      check opened.session.isPrefix(stream, 0)
      var kept = 0
      for stop in ends:
        if stop <= length: kept = stop
      check opened.kept == kept


  test "no bit that changed passes as what was told":
    let
      stream = sensor(5)
      file = written([stream], 20).joined
    for at in 0..<file.len:
      for bit in 0..<8:
        var changed = file
        changed[at] = changed[at] xor byte(1 shl bit)
        let opened = changed.readSession
        check opened.fault != Fault.None
        check opened.kept <= at
        check opened.session.isPrefix(stream, 0)


  test "what reader would refuse is refused as it is told, and all after it still reads":
    # One chance of 1.0000001 lost every piece after it, though each was in file (2026-12-28).
    let whole = sensor(9)
    var
      journal: Journal
      text: string
    let
      wrist = journal.declare(Origin(name: "wrist"), whole)
      holds = journal.declare(Origin(name: "holds"), initSpans[Hand, string](1))
    for i in 0..<COUNT:
      var told = initStream[Instrument, WIDTH](COUNT, GAP)
      for j in 0..i: check told.add(whole[j]) == Adding.Added
      check journal.tell(wrist, told, i)
      check not journal.tell(wrist, told)  # Tells all of it again, from its start on.
      check not journal.tell(wrist, initStream[Instrument, 2](1, GAP).with(whole[COUNT-1].at))
      check not journal.tell(holds, told, i)
      let first = Tick(10 * i)
      for (last, what, chance) in [
        (first, "x", 1.0000001'f32), (first, "x", NaN), (first, "x", -1), (first, "\xFF", 1),
        (Tick(10 * i - 1), "x", 1), (Tick(int64.high), "x", 1)]:
        check not journal.tell(
          holds, Hand.Left, Lasting[string](first: first, last: last, what: what, chance: chance))
      check not journal.tell(wrist, Hand.Left, Lasting[string](first: first, last: first))
      check not journal.tell(wrist, Mark(device: Tick(int64.low)))
      check journal.tell(holds, Hand.Left, Lasting[string](first: first, last: first, chance: 1))
      text.add journal.take
    let opened = text.bytes.readSession
    check opened.fault == Fault.None
    check opened.kept == text.len
    check toStream[Instrument, WIDTH](opened.session, wrist).get.len == COUNT
    check toSpans[Hand](opened.session, holds).get.len(Hand.Left) == COUNT


  test "hold that goes on is told again, and reads as one":
    var
      journal: Journal
      text: string
    let holds = journal.declare(Origin(name: "holds"), initSpans[Hand, string](1))
    for last in [3, 8, 12]:
      check journal.tell(
        holds, Hand.Left, Lasting[string](first: Tick(1), last: Tick(last), what: "x"))
      text.add journal.take
    let read = toSpans[Hand](text.bytes.readSession.session, 0).get
    check read.len(Hand.Left) == 1
    check read[Hand.Left, 0].last == Tick(12)


  test "hold that is told again takes its last chance, and never another word":
    # Told as `left` at 0.3 and then as `right` at 0.9, it read as `left` at 0.3 (2026-12-28).
    var
      journal: Journal
      text: string
    let holds = journal.declare(Origin(name: "holds"), initSpans[Hand, string](1))
    template told(end_at: int; word: string; sure: float32): bool =
      journal.tell(holds, Hand.Left, Lasting[string](
        first: Tick(1), last: Tick(end_at), what: word, chance: sure))
    check told(2, "left", 0.3)
    check not told(9, "right", 0.9)
    text.add journal.take
    check told(9, "left", 0.6)
    check told(9, "left", 0.9)
    text.add journal.take
    let read = toSpans[Hand](text.bytes.readSession.session, 0).get
    check read.len(Hand.Left) == 1
    check read[Hand.Left, 0] == Lasting[string](first: Tick(1), last: Tick(9), what: "left",
      chance: 0.9)


  test "source that is hidden takes along all that was made from it, and nothing else":
    var rng = initRand(6)
    for _ in 0..<GRAPHS:
      var
        journal: Journal
        reaches: seq[set[uint8]]  # Sources that each one goes back to, with itself.
      let stream = initStream[Instrument, WIDTH](1, GAP)
      for i in 0..<12:
        var
          origin: Origin
          reach = {uint8(i)}
        for j in 0..<i:
          if rng.rand(5) > 0: continue
          origin.made_from.add j
          reach = reach + reaches[j]
        reaches.add reach
        check journal.declare(origin, stream) == i
      let
        session = journal.take.bytes.readSession.session
        hidden = {uint8(rng.rand(11)), uint8(rng.rand(11))}
        gone = session.hiddenWith(hidden)
      for i, reach in reaches: check (uint8(i) in gone) == (reach * hidden != {})


  test "source that is hidden opens no more, and neither does what was made from it":
    # Set of hidden sources was only told, and each of them still opened (2026-12-28).
    let session = written([sensor(10), sensor(11)], COUNT).joined.readSession.session
    for hidden in [{0'u8}, {1'u8}, {2'u8}, {}]:
      check toStream[Instrument, WIDTH](session, 0, hidden = hidden).isNone == (0 in hidden)
      check toStream[Instrument, WIDTH](session, 1, hidden = hidden).isNone == (1 in hidden)
      check toSpans[Hand](session, 2, hidden = hidden).isNone == (hidden * {0'u8, 2} != {})


  test "source that model made says what it was made from":
    # Without that, it stayed open when its sensor was hidden (2026-12-28).
    var journal: Journal
    expect AssertionDefect:
      discard journal.declare(
        Origin(name: "pose", maker: "settled 1"), initStream[Instrument, WIDTH](1, GAP))


  test "source is given in form that it has, and in no other":
    let session = written([sensor(7)], COUNT).joined.readSession.session
    check toStream[Instrument, 2](session, 0).isNone  # Width is another.
    check toStream[Hand, WIDTH](session, 0).isNone  # Parts are others.
    check toStream[Hand, WIDTH](session, 1).isNone  # Spans hold no samples.
    check toSpans[Instrument](session, 0).isNone

    # Parts go by name, so program that orders them otherwise and knows one more reads same.
    let
      stream = sensor(7)
      older = toStream[Older, WIDTH](session, 0).get
    for i in 0..<COUNT:
      check older[i].row[Older.Pull] == stream[i].row[Instrument.Pull]
      check older[i].row[Older.Turn] == stream[i].row[Instrument.Turn]
      check older[i].row[Older.Heat].isNone


  test "piece that no source can tell is refused whole, and leaves session as it was":
    let
      wrist = schema.Source(
        name: "wrist", parts: @["Pull"], width: 1, gap: 9, between: schema.Between.BETWEEN_CURVE)
      hold = schema.Source(name: "hold", parts: @["Left"], between: schema.Between.BETWEEN_STEP)
      first = schema.Session(
        sources: @[wrist, hold],
        samples: @[schema.Samples(
          source: 0, steps: @[5'i64, 5], trusts: @[1'f32, 0], values: @[2'f32])],
        lasting: @[schema.Lasting(source: 1, first: 3, last: 6)])
      opening = LINE.bytes & Protobuf.encode(first).framed
    check opening.readSession.fault == Fault.None

    # Try each piece after one that stands.
    template told(s, t, v: untyped): untyped =
      schema.Session(samples: @[schema.Samples(source: 0, steps: s, trusts: t, values: v)])
    template lasted(a, z: int64; c = 0'f32; s = 1'u32; l = 0'u32): untyped =
      schema.Session(lasting: @[schema.Lasting(source: s, lane: l, first: a, last: z, chance: c)])
    let ones = [1'f32]
    var
      forms = [wrist, wrist, wrist, wrist, wrist, wrist, hold]
      pieces = @[
        told(@[10'i64], @ones, @ones),  # No later than last one.
        told(@[11'i64, 0], @[1'f32, 1], @[1'f32, 1]),  # Stands still.
        told(@[11'i64, int64.high], @[1'f32, 1], @[1'f32, 1]),  # Runs past last moment there is.
        told(@[11'i64], @[1'f32, 1], @[1'f32, 1]),  # Has part too many.
        told(@[11'i64], @ones, @[1'f32, 1]),  # Has number too many.
        told(@[11'i64], @[0'f32], @ones),  # Has number of part that was not seen.
        told(@[11'i64], @[-1'f32], @ones), told(@[11'i64], @[float32(Inf)], @ones),
        told(@[11'i64], @[float32(NaN)], @ones), told(@[11'i64], @ones, @[float32(NaN)]),
        told(@[11'i64], @ones, @[float32(Inf)]),
        schema.Session(samples: @[
          schema.Samples(source: 1, steps: @[20'i64], trusts: @ones)]),  # Speaks of spans.
        schema.Session(samples: @[schema.Samples(source: 2)]),  # Has no source.
        schema.Session(marks: @[schema.Mark(source: 2)]),
        schema.Session(lasting: @[schema.Lasting(source: 1, first: 3, last: 9, what: "x")]),
        lasted(8, 7), lasted(6, 9), lasted(3, 5), lasted(7, 8, 1.5), lasted(7, 8, float32(NaN)),
        lasted(20, 30, 0, 0), lasted(7, 8, 0, 2), lasted(7, 8, 0, 1, 1),
        schema.Session(sources: @[wrist], samples: @[schema.Samples(source: 9)]),
        schema.Session(sources: @[wrist], samples: @[schema.Samples(
          source: 2, steps: @[-5'i64, int64.low], trusts: @[1'f32, 1], values: @[1'f32, 1])])]
    forms[0].between = schema.Between.BETWEEN_UNSPECIFIED
    forms[1].gap = -1
    forms[2].parts = @[]
    forms[3].made_from = @[2'u32]  # Is made from itself.
    forms[4].maker = "settled 1"  # Hides what it was made from.
    forms[5].name = "\xFF"
    forms[6].parts = @["Left", "Left"]  # Names two lanes alike.
    for form in forms: pieces.add schema.Session(sources: @[form])
    pieces.add schema.Session(sources: newSeqWith(SOURCES_MAX - 1, wrist))  # One more than most.
    for piece in pieces:
      let
        opened = (opening & Protobuf.encode(piece).framed).readSession
        after = Protobuf.encode(told(@[11'i64], @ones, @ones)).framed
      check opened.fault == Fault.Wrong
      check opened.kept == opening.len
      check opened.session.len == 2
      check (opening & after).readSession.fault == Fault.None


  test "source reads on clock that its own marks give, and on none where they contradict":
    # Source with one mark was read on clock of session, however far off it was (2026-12-28).
    let stream = sensor(12)
    for (marks, off) in [
      (newSeq[Mark](), some(0.0)),
      (@[Mark(device: Tick(0), session: Instant(1_000_000_000))], some(1.0)),
      (@[Mark(device: Tick(0), session: Instant(0)),
         Mark(device: Tick(1_000_000_000), session: Instant(9_000_000_000))], none(float))]:
      var journal: Journal
      for _ in 0..1: discard journal.declare(Origin(name: "wrist"), stream)
      check journal.tell(0, Mark(device: Tick(0), session: Instant(77)))
      check journal.tell(1, stream)
      for mark in marks: check journal.tell(1, mark)
      let
        session = journal.take.bytes.readSession.session
        read = toStream[Instrument, WIDTH](session, 1)
      check read.isSome == off.isSome
      check session.clock(1).isSome == off.isSome
      if off.isNone: continue
      check read.get.clock.toSession(Tick(0)) == Instant(0) + off.get.toSpan


  test "piece with field that later version adds still reads":
    let
      stream = sensor(8)
      pieces = written([stream], COUNT)
    var later = pieces[1][8..^1]
    later.add [0x7A'u8, 2, 5, 5]  # Field 15, two bytes long.
    let opened = joined(@[pieces[0], later.framed]).readSession
    check opened.fault == Fault.None
    check toStream[Instrument, WIDTH](opened.session, 0).get.len == COUNT
