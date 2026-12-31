## Keep all that came to recorder in file, just as it came, and read file back.
##
##   |---------------|-----------------------------------------------------------------|
##   | Code          | Meaning                                                         |
##   |---------------|-----------------------------------------------------------------|
##   | Band          | what band calls itself, and which limb it is strapped to         |
##   | Arrival       | one packet, from which band, and when it came                    |
##   | Fact          | what recorder says in words                                      |
##   | Motions       | some readings on end of one instrument of phone                  |
##   | Track         | file of sound, and its place among samples of recording          |
##   | Sampling      | moment by which microphone had given so many samples             |
##   | Film          | file of film                                                     |
##   | Picture       | picture of film, and when it was taken                           |
##   | Shot          | what camera did for picture                                      |
##   | Location      | place on Earth                                                   |
##   | LINE_FORMAT   | line that file opens with                                        |
##   | toPiece       | bytes that carry one of these, on end of file                    |
##   | readRecording | recording of file, and what stopped reader                       |
##   |---------------|-----------------------------------------------------------------|
##
##   Recorder keeps what came and works nothing out, so later reader finds all that there was.
##     Reader that turns it into session can then learn better way, and read old dance anew.
##   Each thing is piece of its own, so nothing is held back and nothing is lost but last one.
##     Cost: 20 bytes beside each packet. Band took 2.4 kB each second, and phone's motion 6.0.
##       Measured 2026-12-28 on minute of real band and phone.
##   Type of each thing is its form on wire too (`forms`), and suite holds each to its schema.
##   Packet stays closed here: reader of recording checks its frame, and `packets` opens it.
##   Reader steps over piece that no recorder writes, and counts it, so rest of night still reads.
##     Band or film that is wrong stops it, since packets and pictures count on places of those.
##   Page compiles this module to JavaScript, so its messages are put together by `forms`.

{.experimental: "strictFuncs".}

import std/unicode

import ./[bands, clocks, forms, pieces, wires]


export bands, pieces.Fault


type
  Band* = object  ## Define band as recorder knew it.
    name*: string
    limb*: Limb

  Arrival* = object  ## Define packet as recorder had it.
    band*: int  ## Hold place of band among those of file.
    at*: uint64  ## Hold microseconds on clock of recorder, from start of 1970, as each `at` does.
    packet*: seq[byte]

  Fact* = object  ## Define what recorder says in words, of itself or of what it uses.
    at*: uint64
    name*, value*: string

  Gauge* {.pure.} = enum  ## Define instruments of phone, by number that schema gives them.
    None, Pull, Turn, Pressure

  Motions* = object  ## Define some readings on end of one instrument of phone.
    gauge*: Gauge
    at*: uint64
    steps*: seq[uint32]  ## Hold microseconds from each reading to next one.
    values*: seq[float32]  ## Hold numbers of each reading, `width` of gauge to each.

  Track* = object  ## Define file of sound.
    file*: string
    first*: uint64  ## Count samples that microphone gave before this file.
    rate*: uint32

  Sampling* = object  ## Define moment by which microphone had given so many samples.
    at*, samples*: uint64

  Film* = object  ## Define file of film.
    file*: string
    turn*: uint32  ## Hold degrees, clockwise, that make its pictures stand upright.
    held*: uint32  ## Hold degrees, clockwise, that phone was turned by as film began.

  Picture* = object  ## Define one picture of film.
    film*: int  ## Hold place of film among those of file.
    at*: uint64  ## Hold moment at which its first row began to see.
    along*: uint64  ## Hold microseconds in film after its first picture.

  Shot* = object  ## Define what camera did for one picture, which film may have dropped.
    at*, exposure*, skew*: uint64  ## Hold moment in microseconds, and other two in nanoseconds.
    focal*, focus*, zoom*: float32
    lens*: seq[float32]

  Location* = object  ## Define place on Earth.
    at*: uint64
    latitude*, longitude*: float
    within*: float32
    teller*: string

  Recording* = object  ## Define all that file holds.
    bands*: seq[Band]
    arrivals*: seq[Arrival]
    facts*: seq[Fact]
    motions*: seq[Motions]
    tracks*: seq[Track]
    samplings*: seq[Sampling]
    films*: seq[Film]
    pictures*: seq[Picture]
    shots*: seq[Shot]
    locations*: seq[Location]

  Answer {.pure.} = enum  ## Define what reader did with piece.
    Taken, Refused,
    Lost  ## Say that later pieces count on place of this one, so none of them can be read.


const
  LINE_FORMAT* = "dance_ontology recording 1\n"  ## Hold name of format, and its version.
  AT_MOST* = uint64(REACH_MOST) div 1_000
    ## Hold latest moment, in microseconds: session counts nanoseconds, and holds no later one.


func width*(gauge: Gauge): int =
  ## Count numbers of one reading.
  case gauge
  of Gauge.None: 0
  of Gauge.Pull, Gauge.Turn: 3
  of Gauge.Pressure: 1


func isWhole[T: object](thing: T): bool =
  ## Say whether recorder can write such thing: with its moment, with text that is text, and with
  ##     all numbers of each reading.
  for name, field in thing.fieldPairs:
    when name == "at":
      if field notin 1'u64..AT_MOST: return false
    elif field is string:
      if field.validateUtf8 >= 0: return false
  when T is Motions:
    let width = thing.gauge.width
    width > 0 and thing.values.len == (thing.steps.len + 1) * width
  else: true



#[ Writer ]#

func constructNumber[T: object](): int {.compileTime.} =
  ## Find number of list of recording that holds such things; nought where none does.
  var number = 0
  for list in default(Recording).fields:
    inc number
    when typeof(list) is seq[T]: result = number


func toPiece*[T: object](thing: T): string =
  ## Write one thing as piece that goes on end of file.
  ##   Its place among its own kind is how many went before it.
  ##   Hot path: runs once for each packet, 14 times each second for each band.
  const number = constructNumber[T]()
  static: doAssert number > 0, "Recording should hold list of such things; got `" & $T & "`."
  doAssert thing.isWhole, "Recorder should write what reader takes; got other `" & $T & "`."
  var message: seq[byte]
  message.putInner number, thing.toForm
  message.toPiece



#[ Reader ]#

func takeWhole[T: object](cursor: var Cursor; bytes: openArray[byte]; list: var seq[T]) =
  ## Take one thing, and put it on end of its kind, or say that no recorder writes such one.
  var thing: T
  cursor.take bytes, thing
  if thing.isWhole: list.add thing else: cursor.is_wrong = true


func add(recording: var Recording, message: openArray[byte]): Answer =
  ## Put message of piece on end of recording, or say that no recorder writes such one.
  var
    cursor = message.initCursor
    told: Recording
    refusal = Answer.Refused
  while cursor.isOpen:
    let head = cursor.takeNumber(message)
    var
      number = 0'u64
      is_known = false
    for list in told.fields:
      inc number
      if head == (number shl 3 or uint64(ord(Wire.Length))):
        is_known = true
        when typeof(list) is seq[Band] or typeof(list) is seq[Film]: refusal = Answer.Lost
        cursor.takeWhole message, list
    if not is_known: cursor.skip(message, int(head and 7))
  if cursor.is_wrong: return refusal

  # Refuse what speaks of source that nobody told of.
  for arrival in told.arrivals:
    if arrival.band >= recording.bands.len + told.bands.len: return refusal
  for picture in told.pictures:
    if picture.film >= recording.films.len + told.films.len: return refusal
  for all, new in fields(recording, told): all.add new
  Answer.Taken


func readRecording*(
  bytes: openArray[byte]
): tuple[recording: Recording, fault: Fault, refused: int] =
  ## Read recording of file, up to first piece that is cut or changed, or that costs later ones
  ##     their place.
  ##   Any other piece that no recorder writes is stepped over, and counts as refused.
  if not bytes.isFormat(LINE_FORMAT): return (Recording(), Fault.Foreign, 0)
  var at = LINE_FORMAT.len
  while at < bytes.len:
    let piece = bytes.piece(at)
    result.fault = piece.fault
    if result.fault != Fault.None: return
    case result.recording.add(bytes.toOpenArray(piece.message.a, piece.message.b))
    of Answer.Taken: discard
    of Answer.Refused: inc result.refused
    of Answer.Lost:
      result.fault = Fault.Wrong
      return
    at = piece.message.b + 1
