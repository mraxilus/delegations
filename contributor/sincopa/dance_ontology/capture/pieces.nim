## Lay file out as pieces, each with length and checksum of its own, and find them again.
##
##   |-----------|---------------------------------------------------------------------|
##   | Code      | Meaning                                                             |
##   |-----------|---------------------------------------------------------------------|
##   | toPiece   | bytes that carry one message on end of file                          |
##   | isFormat  | whether file opens with this format line                            |
##   | piece     | where next message stands, or what is wrong with it                  |
##   |-----------|---------------------------------------------------------------------|
##
##   File opens with line that names its format, and each piece after it holds one message.
##     Piece is length and CRC-32C of message, four bytes each, lowest first, then message.
##     So file that is still written is read as whole one is, and writer that dies loses last
##       piece alone.
##     Cost: eight bytes for each piece.
##   Session and recording both stand in this form, and neither knows messages of other.
##   Module compiles to JavaScript too, since page writes recording.

{.experimental: "strictFuncs".}


type
  Fault* {.pure.} = enum  ## Define what stopped reader before end of file.
    None,
    Foreign,  ## Say that file opens with no format line that reader knows.
    Cut,  ## Say that last piece is not all there.
    Changed,  ## Say that checksum of piece is not one it was written with.
    Wrong  ## Say that piece holds what no writer can tell, as sample before one it follows.

  Piece* = object  ## Define where message of piece stands in file, or what is wrong with it.
    fault*: Fault
    message*: Slice[int]  ## Hold places of first and last byte; empty where message is.


const
  FRAME = 8  ## Count bytes of length and checksum before message.
  POLYNOMIAL = 0x82F6_3B78'u32  ## Hold Castagnoli polynomial, lowest bit first (RFC 3720, 12.1).


func constructRemainders(): array[byte, uint32] {.compileTime.} =
  ## Compute remainder of each byte, eight steps of one bit each.
  for value in byte.low..byte.high:
    var register = uint32(value)
    for _ in 0..<8: register = (register shr 1) xor (POLYNOMIAL * (register and 1))
    result[value] = register


const LUT_REMAINDER_BY_BYTE = constructRemainders()  ## Hold remainder of each byte.


func checksum*(message: openArray[byte]): uint32 =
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


func toPiece*(message: openArray[byte]): string =
  ## Write message as piece that goes on end of file.
  result = uint32(message.len).toFixed & message.checksum.toFixed
  for value in message: result.add char(value)


func isFormat*(bytes: openArray[byte], line: string): bool =
  ## Say whether file opens with this format line.
  if bytes.len < line.len: return false
  for i, letter in line:
    if bytes[i] != byte(letter): return false
  true


func piece*(bytes: openArray[byte], at: int): Piece =
  ## Find message of piece that starts there, once its length and checksum hold.
  let start = at + FRAME
  if start > bytes.len: return Piece(fault: Fault.Cut)
  let length = bytes.readFixed(at)
  if uint64(length) > uint64(bytes.len - start): return Piece(fault: Fault.Cut)
  result.message = start..start+int(length)-1
  if bytes.toOpenArray(result.message.a, result.message.b).checksum != bytes.readFixed(at + 4):
    result.fault = Fault.Changed
