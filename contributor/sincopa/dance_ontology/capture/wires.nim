## Read and write numbers as Protocol Buffers have them on wire, on board and in page too.
##
##   |-------------|-------------------------------------------------------------------|
##   | Code        | Meaning                                                           |
##   |-------------|-------------------------------------------------------------------|
##   | sevens      | bytes of number, seven bits to byte, lowest first                  |
##   | size        | how many bytes that takes                                          |
##   | head        | number that opens field: which field it is, and in what form       |
##   | Cursor      | how far bytes are read, and whether they went wrong                |
##   | takeNumber  | next number                                                        |
##   | takeLength  | next field that says its own length, and step over it              |
##   | skip        | step over field in form that needs no reading                      |
##   |-------------|-------------------------------------------------------------------|
##
##   `protobuf_serialization` writes and reads files of sessions, and serves neither of two here.
##     Board has 256 KB for radio and all else, and that one allocates and raises.
##     Page runs JavaScript, and that one does not compile to it.
##   So `packets` and `recordings` put their messages together from numbers of this module.
##     Cost: form of each stands twice, there and in its schema; suites hold each to other.
##   Nothing here allocates.

{.experimental: "strictFuncs".}


type
  Wire* {.pure.} = enum  ## Define forms in which field stands on wire.
    Varint, Fixed64, Length, Start, Stop, Fixed32

  Cursor* = object  ## Define how far bytes are read.
    at*, stop*: int
    is_wrong*: bool  ## Say whether bytes ended early, or number ran past 64 bits.



#[ Numbers Written ]#

iterator sevens*(value: uint64): byte =
  ## Walk bytes of number, seven bits to each, lowest first.
  ##   Top bit of byte says that one more comes.
  var rest = value
  while rest > 0x7F'u64:
    yield byte(rest and 0x7F'u64) or 0x80'u8
    rest = rest shr 7
  yield byte(rest)


func size*(value: uint64): int =
  ## Count bytes that number takes on wire.
  result = 1
  var rest = value shr 7
  while rest > 0:
    inc result
    rest = rest shr 7


func head*[F: enum](field: F, wire: Wire): uint64 = uint64(ord(field) shl 3 or ord(wire))
  ## Get number that opens field, of enum that gives each field its number.



#[ Numbers Read ]#

func initCursor*(bytes: openArray[byte]): Cursor = Cursor(at: 0, stop: bytes.len)
  ## Open reading of bytes, from first one.


func isOpen*(cursor: Cursor): bool = cursor.at < cursor.stop and not cursor.is_wrong
  ## Say whether more is there to read.


func take*(cursor: var Cursor, bytes: openArray[byte]): byte =
  ## Take next byte, or say that there is none.
  if cursor.at >= cursor.stop: cursor.is_wrong = true
  else:
    result = bytes[cursor.at]
    inc cursor.at


func takeNumber*(cursor: var Cursor, bytes: openArray[byte]): uint64 =
  ## Take number that `sevens` gave.
  for shift in countup(0, 63, 7):
    let value = cursor.take(bytes)
    result = result or (uint64(value and 0x7F) shl shift)
    if value < 0x80: return
  cursor.is_wrong = true


func takeLength*(cursor: var Cursor, bytes: openArray[byte]): Cursor =
  ## Take field that says its own length, and step over it.
  let long = cursor.takeNumber(bytes)
  if cursor.is_wrong or long > uint64(cursor.stop - cursor.at):
    cursor.is_wrong = true
    return
  result = Cursor(at: cursor.at, stop: cursor.at + int(long))
  cursor.at = result.stop


func skip*(cursor: var Cursor; bytes: openArray[byte]; wire: int) =
  ## Step over field in this form, since later writer may send more than reader knows.
  case wire
  of ord(Wire.Varint): discard cursor.takeNumber(bytes)
  of ord(Wire.Length): discard cursor.takeLength(bytes)
  of ord(Wire.Fixed64): cursor.at += 8
  of ord(Wire.Fixed32): cursor.at += 4
  else: cursor.is_wrong = true
  if cursor.at > cursor.stop: cursor.is_wrong = true
