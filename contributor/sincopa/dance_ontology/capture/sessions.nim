## Keep session in file, and read it back: each source of dance, and what each of them told.
##
##   |--------------|----------------------------------------------------------------------|
##   | Code         | Meaning                                                              |
##   |--------------|----------------------------------------------------------------------|
##   | Origin       | what source is called, and what it was worked out from               |
##   | Journal      | session as it is written, piece after piece on end of file           |
##   | declare      | name source and form of its numbers; gives its place among sources   |
##   | tell         | put samples, mark of clock, or what lasted, into next piece, if right |
##   | take         | bytes that go on end of file next                                    |
##   | readSession  | session of file, and what stopped reader before its end              |
##   | toJournal    | journal that goes on with session, on end of what reader kept        |
##   | toStream     | source of session as stream, where its form is one that was asked    |
##   | toSpans      | source of session as spans, likewise                                 |
##   | hiddenWith   | sources that must go too, once some are hidden                       |
##   |--------------|----------------------------------------------------------------------|
##
##   File is pieces, and each of them has length and checksum of its own (`sessions.proto`).
##     So live session is written as recorded one is, and phone that dies loses last piece alone.
##     Cost: eight bytes for each piece.
##   Reader stops at first piece that is cut, changed or wrong, and keeps all before it.
##     It says which, so nobody takes half dance for whole one.
##     Piece that passes holds what `Stream` and `Spans` ask, so nothing after it checks again.
##   Journal holds each thing that it is told to rules of reader, and says no at once.
##     So one number that sensor got wrong never costs what comes after it.
##     Cost: journal keeps end of each lane, as reader does.
##   Parts go by name, and never by number, so part that joins enum later moves no other one.
##     Part that file lacks reads as unseen, and part that reader does not know refuses source.
##   What is hidden must be hidden whole, when model learns to give source back.
##     Pose that was worked out with sensor on wrist tells what that sensor read.
##     So each source names those that it was made from, and none of them opens once one is hidden.
##       Source that model made names one at least.
##     Cost: it hides whole source, though one part of it alone may have come from hidden one.
##     Cost: source names what it was made from once, as it is declared.
##       Model that takes in sensor later has to declare source anew.
##     Cost: mark says not which other source heard its clap.
##       Clock of camera that sensor set still tells of that sensor once it is hidden.
##   Four minutes of 52 places, 30 times each second, take 6.0 MB.
##     They were written in 65 ms, and read as stream in 48 ms, each check with it.
##     Second of them as live session tells it took 0.2 ms.
##     Measured 2026-12-27 on Linux container beside other work, release build.

{.experimental: "strictFuncs".}

import std/[options, strformat, unicode]

from ./sessions_schema import nil
import ./sessions_schema except Between, Lasting, Mark, Samples, Session, Source
import ./spans


export spans


type  #  Define session as it is written, and as it is read.
  Origin* = object  ## Define where source comes from.
    name*: string  ## Hold what person calls it, as `phone by door`.
    maker*: string  ## Hold model that worked it out, with its version; empty where measured.
    made_from*: seq[int]  ## Hold sources that it was worked out from, by their places.

  Journal* = object  ## Define session as it is written: what still has to go on end of file.
    sources: seq[sessions_schema.Source]  ## Hold those declared so far.
    ends: Ends
    is_open: bool  ## Say that format line is written already.
    piece: sessions_schema.Session

  Session* = object  ## Define session as it is read, each piece of it checked.
    whole: sessions_schema.Session
    ends: Ends

  End = object  ## Define what lane told last: its first and last moment, and its word.
    at: Slice[Tick]
    what: string

  Ends = seq[seq[Option[End]]]
    ## Define what each lane of each source told last, by their places.
    ##   Source that speaks at moments has one lane, and moment that is first and last.

  Fault* {.pure.} = enum  ## Define what stopped reader before end of file.
    None,
    Foreign,  ## Say that file opens with no format line that reader knows.
    Cut,  ## Say that last piece is not all there.
    Changed,  ## Say that checksum of piece is not one it was written with.
    Wrong  ## Say that piece holds what no source can tell, as sample before one it follows.

  Opened* = object  ## Define what reader got of file.
    session*: Session  ## Hold every piece before fault.
    fault*: Fault
    kept*: int  ## Count bytes that hold those pieces, where `toJournal` lets writer go on.


const
  LINE_FORMAT = "dance_ontology session 1\n"  ## Hold name of format, and its version.
  FRAME = 8  ## Count bytes of length and checksum before message.
  SOURCES_MAX* = 256  ## Hold so many sources at most, as set of them asks.
  POLYNOMIAL = 0x82F6_3B78'u32  ## Hold Castagnoli polynomial, lowest bit first (RFC 3720, 12.1).


func constructRemainders(): array[byte, uint32] {.compileTime.} =
  ## Compute remainder of each byte, eight steps of one bit each.
  for value in byte.low..byte.high:
    var register = uint32(value)
    for _ in 0..<8: register = (register shr 1) xor (POLYNOMIAL * (register and 1))
    result[value] = register


const LUT_REMAINDER_BY_BYTE = constructRemainders()  ## Hold remainder of each byte.



#[ Frames ]#

func checksum(message: openArray[byte]): uint32 =
  ## Compute CRC-32C of message.
  result = not 0'u32
  for value in message:
    result = LUT_REMAINDER_BY_BYTE[byte(result and 0xFF) xor value] xor (result shr 8)
  result = not result


func toFixed(number: uint32): string =
  ## Lay number out as four bytes, lowest first.
  for i in 0..<4: result.add char((number shr (8 * i)) and 0xFF)


func readFixed(bytes: openArray[byte], at: int): uint32 =
  ## Read four bytes, lowest first.
  for i in countdown(3, 0): result = (result shl 8) or uint32(bytes[at+i])



#[ Checks ]#

func isText(text: string): bool = text.validateUtf8 < 0
  ## Say whether file can hold text, which reader takes as UTF-8 alone.


func isDeclared(source: sessions_schema.Source; count: int): bool =
  ## Say whether form of source is one that streams or spans take, after so many others.
  for text in [source.name, source.maker]:
    if not text.isText: return false
  for part in source.parts:
    if not part.isText: return false
  if count >= SOURCES_MAX or source.gap < 0 or source.parts.len == 0: return false
  if source.between == sessions_schema.Between.BETWEEN_UNSPECIFIED: return false
  if source.maker.len > 0 and source.made_from.len == 0: return false
  for i, part in source.parts:
    if part in source.parts.toOpenArray(0, i - 1): return false
  for made in source.made_from:
    if made >= uint32(count): return false
  true


func initEnds(source: sessions_schema.Source): seq[Option[End]] =
  ## Open lanes of source that told nothing yet: one lane where it speaks at moments.
  newSeq[Option[End]](if source.width == 0: source.parts.len else: 1)


func isTold(mark: sessions_schema.Mark): bool =
  ## Say whether clocks can count with both moments of mark.
  Tick(mark.device).isWithin and Instant(mark.session).isWithin


func isTold(
  samples: sessions_schema.Samples; source: sessions_schema.Source; ends: var Ends
): bool =
  ## Say whether samples fit form of their source and follow what it told.
  ##   Moves end of source to last of them.
  if source.width == 0 or samples.trusts.len != samples.steps.len * source.parts.len: return false

  # Read each step on from sample before, which it has to follow.
  template last: untyped = ends[samples.source][0]
    ## Alias end of source, which each sample moves.
  var at = 0'i64
  for i, step in samples.steps:
    if step notin -2 * REACH_MOST .. 2 * REACH_MOST or (i > 0 and step <= 0): return false
    at += step
    if not Tick(at).isWithin: return false
    if last.isSome and Tick(at) <= last.get.at.b: return false
    last = some(End(at: Tick(at)..Tick(at)))

  # Count numbers against parts that were seen.
  var seen = 0
  for trust in samples.trusts:
    if not (trust >= 0 and trust < Inf): return false
    if trust > 0: inc seen
  for value in samples.values:
    if not (abs(value) < Inf): return false  # Refuses what is no number too.
  samples.values.len == seen * int(source.width)


func isTold(
  lasting: sessions_schema.Lasting; source: sessions_schema.Source; ends: var Ends
): bool =
  ## Say whether what lasted fits form of its source, and follows its lane or goes on in it.
  ##   What goes on keeps its first moment and its word, and may change its chance.
  if source.width != 0 or lasting.lane >= uint32(source.parts.len): return false
  if lasting.first > lasting.last or not (lasting.chance in 0'f32..1'f32): return false
  if not (Tick(lasting.first).isWithin and Tick(lasting.last).isWithin): return false
  if not lasting.what.isText: return false
  let
    now = Tick(lasting.first)..Tick(lasting.last)
    last = ends[lasting.source][lasting.lane]
  if last.isSome and now.a <= last.get.at.b:
    if now.a != last.get.at.a or now.b < last.get.at.b or lasting.what != last.get.what:
      return false
  ends[lasting.source][lasting.lane] = some(End(at: now, what: lasting.what))
  true


#[ Journal ]#

func declareForm(
  journal: var Journal; origin: Origin; parts: seq[string]; width: int; between: Between;
  gap: Span
): int =
  ## Put source of such form into next piece, and give its place among sources.
  for made in origin.made_from:
    doAssert made in 0..<journal.sources.len,
      &"Source must be made from one declared before it; got `{made}` of `{journal.sources.len}`."
  var source = sessions_schema.Source(
    name: origin.name, parts: parts, width: uint32(width), gap: int64(gap), maker: origin.maker)
  source.between = case between
    of Between.Curve: sessions_schema.Between.BETWEEN_CURVE
    of Between.Step: sessions_schema.Between.BETWEEN_STEP
  for made in origin.made_from: source.made_from.add uint32(made)
  doAssert source.isDeclared(journal.sources.len),
    &"Source must have form that file holds; got `{origin.name}`, `{journal.sources.len}` before."
  journal.piece.sources.add source
  journal.sources.add source
  journal.ends.add source.initEnds
  journal.sources.high


func names[E: enum](): seq[string] =
  ## List names of parts, in order.
  for part in E: result.add $part


func declare*[P, W](journal: var Journal; origin: Origin; stream: Stream[P, W]): int =
  ## Name source that speaks at moments, and give its place among sources.
  ##   Samples that stream holds already are told on their own.
  journal.declareForm(origin, names[P](), W, stream.between, stream.gap)


func declare*[L, V](journal: var Journal; origin: Origin; spans: Spans[L, V]): int =
  ## Name source of what lasts, and give its place among sources.
  journal.declareForm(origin, names[L](), 0, Between.Step, FOREVER)


func check(journal: Journal, source: int) =
  ## Hold caller to sources that it declared.
  doAssert source in 0..<journal.sources.len, &"Source must be declared; got `{source}`."


func tell*[P, W](
  journal: var Journal; source: int; stream: Stream[P, W]; since = 0
): bool =
  ## Put samples of stream into next piece, from one at `since` to its end.
  ##   Live session tells each time what came after `len` that stream had last time.
  ##   Say no, and put none, where source has another form or told as late a sample already.
  journal.check(source)
  if since >= stream.len: return true
  var
    samples = sessions_schema.Samples(source: uint32(source))
    before = 0'i64
  for i in since..<stream.len:
    let sample = stream[i]
    samples.steps.add int64(sample.at) - before
    before = int64(sample.at)
    for part in P:
      if sample.row[part].isNone: samples.trusts.add 0
      else:
        samples.trusts.add float32(sample.row[part].get.trust)
        samples.values.add sample.row[part].get.value
  var ends = journal.ends
  result = samples.isTold(journal.sources[source], ends)
  if not result: return
  journal.ends = ends
  journal.piece.samples.add samples


func tell*(journal: var Journal; source: int; mark: Mark): bool =
  ## Put moment that source and session both saw into next piece.
  ##   Say no, and put none, where no clock counts so far.
  journal.check(source)
  let told = sessions_schema.Mark(
    source: uint32(source), device: int64(mark.device), session: int64(mark.session))
  result = told.isTold
  if result: journal.piece.marks.add told


func tell*[L: enum, V](
  journal: var Journal; source: int; lane: L; lasting: Lasting[V]
): bool =
  ## Put what lasted into next piece; one that goes on is told again, with its later end.
  ##   Say no, and put none, where it overlaps last one, or holds what is no chance.
  journal.check(source)
  let told = sessions_schema.Lasting(
    source: uint32(source), lane: uint32(ord(lane) - ord(L.low)), first: int64(lasting.first),
    last: int64(lasting.last), what: $lasting.what, chance: lasting.chance)
  var ends = journal.ends
  result = told.isTold(journal.sources[source], ends)
  if not result: return
  journal.ends = ends
  journal.piece.lasting.add told


func take*(journal: var Journal): string =
  ## Render what was told since last time as bytes that go on end of file.
  ##   Format line goes before first piece.
  ##   Reader takes each piece, since each thing in it was held to rules of reader.
  let message = Protobuf.encode(journal.piece)
  if not journal.is_open: result = LINE_FORMAT
  result.add uint32(message.len).toFixed & message.checksum.toFixed
  for value in message: result.add char(value)
  journal.piece = sessions_schema.Session()
  journal.is_open = true



#[ Session ]#

func add(session: var Session; piece: sessions_schema.Session): bool =
  ## Put piece on end of session, where each part of it can be so.
  ##   Session stays as it was otherwise.
  var
    sources = session.whole.sources
    ends = session.ends
  for source in piece.sources:
    if not source.isDeclared(sources.len): return false
    sources.add source
    ends.add source.initEnds
  for mark in piece.marks:
    if mark.source >= uint32(sources.len) or not mark.isTold: return false
  for samples in piece.samples:
    if samples.source >= uint32(sources.len): return false
    if not samples.isTold(sources[samples.source], ends): return false
  for lasting in piece.lasting:
    if lasting.source >= uint32(sources.len): return false
    if not lasting.isTold(sources[lasting.source], ends): return false

  # Take piece, now that no part of it can be refused.
  session.ends = ends
  session.whole.sources = sources
  session.whole.marks.add piece.marks
  session.whole.samples.add piece.samples
  session.whole.lasting.add piece.lasting
  true


func stopped(opened: sink Opened; fault: Fault): Opened =
  ## Say why reader goes no further.
  result = opened
  result.fault = fault


func readSession*(bytes: openArray[byte]): Opened =
  ## Read session of file, up to first piece that is cut, changed or wrong.
  for i, letter in LINE_FORMAT:
    if i >= bytes.len or bytes[i] != byte(letter): return Opened(fault: Fault.Foreign)
  result.kept = LINE_FORMAT.len
  while result.kept < bytes.len:
    let start = result.kept + FRAME
    if start > bytes.len: return result.stopped(Fault.Cut)
    let length = int(bytes.readFixed(result.kept))
    if length > bytes.len - start: return result.stopped(Fault.Cut)
    template message: untyped = bytes.toOpenArray(start, start + length - 1)
      ## Alias message of piece, since open array cannot be bound.
    if message.checksum != bytes.readFixed(result.kept + 4): return result.stopped(Fault.Changed)
    try:
      if not result.session.add(Protobuf.decode(message, sessions_schema.Session)):
        return result.stopped(Fault.Wrong)
    except SerializationError: return result.stopped(Fault.Wrong)
    result.kept = start + length


func len*(session: Session): int = session.whole.sources.len
  ## Count sources of session.


func `[]`*(session: Session, source: int): Origin =
  ## Get where source comes from, by its place.
  template held: untyped = session.whole.sources[source]
    ## Alias source, since `let` of object copies it.
  result = Origin(name: held.name, maker: held.maker)
  for made in held.made_from: result.made_from.add int(made)


func clock*(session: Session, source: int): Option[Clock] =
  ## Read clock of source off its marks; session's own where it has none.
  ##   None where its marks contradict each other, so that nobody reads source at wrong moments.
  var marks: seq[Mark]
  for mark in session.whole.marks:
    if mark.source == uint32(source):
      marks.add Mark(device: Tick(mark.device), session: Instant(mark.session))
  if marks.len == 0: some(Clock()) else: marks.initClock


func places[E: enum](session: Session, source: int): Option[seq[E]] =
  ## Find part of enum for each part that file names; none where it names one that enum lacks.
  var places: seq[E]
  for name in session.whole.sources[source].parts:
    for part in E:
      if $part == name: places.add part
  if places.len == session.whole.sources[source].parts.len: some(places) else: none(seq[E])


func toJournal*(session: Session): Journal =
  ## Go on with session that was read, as after phone that died.
  ##   Caller cuts file to bytes that reader `kept`, and puts next pieces on its end.
  Journal(sources: session.whole.sources, ends: session.ends, is_open: true)


func hiddenWith*(session: Session; hidden: set[uint8]): set[uint8] =
  ## Find every source that tells what hidden ones read: those, and each that was made from one.
  ##   One pass in order is enough, since source is made from ones declared before it.
  result = hidden
  for source in 0..<session.len:
    for made in session.whole.sources[source].made_from:
      if uint8(made) in result: result.incl uint8(source)


func toStream*[P: enum; W: static int](
  session: Session; source: int; room = 0; hidden: set[uint8] = {}
): Option[Stream[P, W]] =
  ## Get source as stream, with room for so many samples more; none where it has another form.
  ##   None too where it is hidden, or was made from source in `hidden`, or has no `clock`.
  template held: untyped = session.whole.sources[source]
    ## Alias source, since `let` of object copies it.
  if uint8(source) in session.hiddenWith(hidden): return none(Stream[P, W])
  let (places, clock) = (session.places[:P](source), session.clock(source))
  if places.isNone or clock.isNone or held.width != uint32(W): return none(Stream[P, W])

  # Open stream that holds all of it.
  var count = room
  for samples in session.whole.samples:
    if samples.source == uint32(source): count += samples.steps.len
  let between = case held.between
    of sessions_schema.Between.BETWEEN_CURVE: Between.Curve
    else: Between.Step
  var stream = initStream[P, W](count, Span(held.gap), between, clock.get)

  # Lay numbers out by part again, since file holds those of seen parts alone.
  for samples in session.whole.samples:
    if samples.source != uint32(source): continue
    var
      at = 0'i64
      next = 0
    for i, step in samples.steps:
      at += step
      var sample = Sample[P, W](at: Tick(at))
      for j, part in places.get:
        let trust = samples.trusts[i * places.get.len + j]
        if trust == 0: continue
        var reading = Reading[W](trust: Trust(trust))
        for k in 0..<W: reading.value[k] = samples.values[next+k]
        sample.row[part] = some(reading)
        next += W
      doAssert stream.add(sample) == Adding.Added, "Reader let through sample that comes late."
  some(stream)


func toSpans*[L: enum](
  session: Session; source: int; room = 0; hidden: set[uint8] = {}
): Option[Spans[L, string]] =
  ## Get source as spans, with room for so many more in each lane; none where it has another form.
  ##   None too where it is hidden, or was made from source in `hidden`, or has no `clock`.
  ##   What lasted stays in words of file, since only reader of them knows what they may be.
  if uint8(source) in session.hiddenWith(hidden): return none(Spans[L, string])
  let (places, clock) = (session.places[:L](source), session.clock(source))
  if places.isNone or clock.isNone or session.whole.sources[source].width != 0:
    return none(Spans[L, string])
  var counts: array[L, int]
  for lasting in session.whole.lasting:
    if lasting.source == uint32(source): inc counts[places.get[lasting.lane]]
  var spans = initSpans[L, string](counts.max + room, clock.get)

  # Put each span on end of its lane, or let last one go on where it starts at same moment.
  for lasting in session.whole.lasting:
    if lasting.source != uint32(source): continue
    let
      lane = places.get[lasting.lane]
      now = Lasting[string](
        first: Tick(lasting.first), last: Tick(lasting.last), what: lasting.what,
        chance: lasting.chance)
    if spans.len(lane) > 0 and spans[lane, spans.len(lane)-1].first == now.first:
      doAssert spans.keep(lane, now.last, some(now.chance)) == Adding.Added,
        "Reader let through span that goes back."
    else: doAssert spans.add(lane, now) == Adding.Added, "Reader let through span that overlaps."
  some(spans)
