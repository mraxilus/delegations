## Keep each packet of each band in file, just as it came, and read file back.
##
##   |---------------|-----------------------------------------------------------------|
##   | Code          | Meaning                                                         |
##   |---------------|-----------------------------------------------------------------|
##   | Band          | what band calls itself, and which limb it is strapped to         |
##   | Arrival       | one packet, from which band, and when it came                    |
##   | LINE_FORMAT   | line that file opens with                                        |
##   | toPiece       | bytes that carry one band, or one arrival, on end of file         |
##   | readRecording | bands and arrivals of file, and what stopped reader              |
##   |---------------|-----------------------------------------------------------------|
##
##   Recorder keeps what came and works nothing out, so later reader finds all that there was.
##     Reader that turns it into session can then learn better way, and read old dance anew.
##   Each arrival is piece of its own, so nothing is held back and nothing is lost but last one.
##     Cost: some 20 bytes beside each packet of 200, and 3 MB for four bands and four minutes.
##       Expected, and unmeasured with bands.
##   Packet stays closed here: reader of recording checks its frame, and `packets` opens it.
##   Page compiles this module to JavaScript, so its messages are put together from `wires`.

{.experimental: "strictFuncs".}

import std/unicode

import ./[bands, pieces, wires]


export bands, pieces.Fault


type
  Band* = object  ## Define band as recorder knew it.
    name*: string
    limb*: Limb

  Arrival* = object  ## Define packet as recorder had it.
    band*: int  ## Hold place of band among those of file.
    at*: uint64  ## Hold microseconds on clock of recorder, from start of 1970.
    packet*: seq[byte]

  Recording* = object  ## Define all that file holds.
    bands*: seq[Band]
    arrivals*: seq[Arrival]

  FieldRecording {.pure.} = enum  ## Define numbers of fields of `Recording`, as schema has them.
    None, Bands, Arrivals

  FieldBand {.pure.} = enum  ## Define numbers of fields of `Band`.
    None, Name, Limb

  FieldArrival {.pure.} = enum  ## Define numbers of fields of `Arrival`.
    None, Band, At, Packet


const LINE_FORMAT* = "dance_ontology recording 1\n"  ## Hold name of format, and its version.



#[ Writer ]#

func put(message: var seq[byte]; value: uint64) =
  ## Put number on end.
  for value in value.sevens: message.add value


func put[F: enum](message: var seq[byte]; field: F; value: uint64) =
  ## Put field of one number, which nought leaves out.
  if value == 0: return
  message.put field.head(Wire.Varint)
  message.put value


func put[F: enum](message: var seq[byte]; field: F; bytes: openArray[byte]) =
  ## Put field of bytes, which says how many they are.
  message.put field.head(Wire.Length)
  message.put uint64(bytes.len)
  message.add bytes


func toPiece(field: FieldRecording, inner: seq[byte]): string =
  ## Write one part of recording as piece.
  var message: seq[byte]
  message.put field, inner
  message.toPiece


func toPiece*(band: Band): string =
  ## Write band as piece; its place among bands is how many went before it.
  var inner: seq[byte]
  if band.name.len > 0:
    inner.put FieldBand.Name, band.name.toOpenArrayByte(0, band.name.high)
  inner.put FieldBand.Limb, uint64(ord(band.limb))
  FieldRecording.Bands.toPiece(inner)


func toPiece*(arrival: Arrival): string =
  ## Write packet as piece, with band that sent it and time at which it came.
  ##   Hot path: runs once for each packet, 14 times each second for each band.
  var inner: seq[byte]
  inner.put FieldArrival.Band, uint64(arrival.band)
  inner.put FieldArrival.At, arrival.at
  if arrival.packet.len > 0: inner.put FieldArrival.Packet, arrival.packet
  FieldRecording.Arrivals.toPiece(inner)



#[ Reader ]#

func takeBand(cursor: var Cursor, bytes: openArray[byte]): Band =
  ## Take one band, or say that it is wrong.
  while cursor.isOpen:
    let head = cursor.takeNumber(bytes)
    if head == FieldBand.Name.head(Wire.Length):
      var inner = cursor.takeLength(bytes)
      result.name.setLen 0
      while inner.isOpen: result.name.add char(inner.take(bytes))
      if result.name.validateUtf8 >= 0: cursor.is_wrong = true
    elif head == FieldBand.Limb.head(Wire.Varint):
      let limb = cursor.takeNumber(bytes)
      if limb > uint64(ord(Limb.high)): cursor.is_wrong = true
      else: result.limb = Limb(int(limb))
    else: cursor.skip(bytes, int(head and 7))


func takeArrival(cursor: var Cursor, bytes: openArray[byte]): Arrival =
  ## Take one packet, or say that it is wrong.
  while cursor.isOpen:
    let head = cursor.takeNumber(bytes)
    if head == FieldArrival.Band.head(Wire.Varint):
      let band = cursor.takeNumber(bytes)
      if band > uint64(int32.high): cursor.is_wrong = true
      else: result.band = int(band)
    elif head == FieldArrival.At.head(Wire.Varint): result.at = cursor.takeNumber(bytes)
    elif head == FieldArrival.Packet.head(Wire.Length):
      let inner = cursor.takeLength(bytes)
      if not cursor.is_wrong: result.packet = @(bytes.toOpenArray(inner.at, inner.stop - 1))
    else: cursor.skip(bytes, int(head and 7))


func add(recording: var Recording, message: openArray[byte]): bool =
  ## Put message of piece on end of recording, or say that no recorder writes such one.
  var
    cursor = message.initCursor
    (bands, arrivals) = (recording.bands, newSeq[Arrival]())
  while cursor.isOpen:
    let head = cursor.takeNumber(message)
    if head == FieldRecording.Bands.head(Wire.Length):
      var inner = cursor.takeLength(message)
      bands.add inner.takeBand(message)
      if inner.is_wrong: return false
    elif head == FieldRecording.Arrivals.head(Wire.Length):
      var inner = cursor.takeLength(message)
      arrivals.add inner.takeArrival(message)
      if inner.is_wrong: return false
    else: cursor.skip(message, int(head and 7))
  if cursor.is_wrong: return false
  for arrival in arrivals:
    if arrival.band >= bands.len: return false
  recording.bands = bands
  recording.arrivals.add arrivals
  true


func readRecording*(bytes: openArray[byte]): tuple[recording: Recording, fault: Fault] =
  ## Read recording of file, up to first piece that is cut, changed or wrong.
  if not bytes.isFormat(LINE_FORMAT): return (Recording(), Fault.Foreign)
  var at = LINE_FORMAT.len
  while at < bytes.len:
    let piece = bytes.piece(at)
    if piece.fault != Fault.None: return (result.recording, piece.fault)
    if not result.recording.add(bytes.toOpenArray(piece.message.a, piece.message.b)):
      return (result.recording, Fault.Wrong)
    at = piece.message.b + 1
