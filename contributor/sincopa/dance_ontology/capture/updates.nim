## Lay out new program of band as recorder sends it over radio, and follow how far it came.
##
##   |------------|------------------------------------------------------------------------|
##   | Code       | Meaning                                                                |
##   |------------|------------------------------------------------------------------------|
##   | Head       | which board program is for, its number, its length and its checksum    |
##   | Act        | what recorder writes: head, piece of program, or that all came         |
##   | toBytes    | head as recorder writes it                                             |
##   | toHead     | head of those bytes, or none where no board has such number            |
##   | Standing   | how far band is with it                                                |
##   | Progress   | head that band took, and how many bytes came                           |
##   | begin      | take head or refuse it, and give what to answer                        |
##   | take       | whether piece is next one, which then counts as come                   |
##   | isWhole    | whether each byte came                                                 |
##   | pages      | pages of memory that piece opens, each erased before it                |
##   | isBootable | whether bytes can start board at all                                   |
##   |------------|------------------------------------------------------------------------|
##
##   Recorder writes each piece and waits for its answer, so pieces come in order and none is lost.
##     Cost: some 90 seconds for program of 370 KB, expected; radio could take several at once.
##   Link that breaks costs nothing: same head again goes on where last piece ended.
##   Band takes only program for its own board, and only one with higher number than its own.
##     Cost: older program comes back by cable alone.
##   Checksum guards against flaw, and not against person who means harm (`boards/programs`).

{.experimental: "strictFuncs".}

import std/options

import ./packets


const
  BYTES_HEAD* = 13  ## Count bytes of head.
  BYTES_PIECE* = 232  ## Send so many bytes of program at once: whole words in one message.
  BYTES_WORD = 4  ## Write program by words, as memory of board takes it.
  BYTES_PAGE* = 0x1000'u32  ## Erase memory by so many bytes, as board takes no less.
  BYTES_LEAST = 0x100'u32  ## Take no program that is shorter than its own list of interrupts.
  MS_LAST* = 2_000'u32
    ## Let band start new program so long after it was found right, so recorder can read that.
  MEMORY = 0x2000_0000'u32 .. 0x2004_0000'u32
    ## Hold where working memory of either board lies, whose end stack may start at.


type
  Head* = object  ## Define what recorder tells of program before it sends it.
    model*: Model
    program*: uint32  ## Hold number of program.
    length*: uint32  ## Count bytes of program, whole words of them.
    checksum*: uint32  ## Hold CRC-32C of all of them (`pieces.checksum`).

  Act* {.pure.} = enum  ## Define what recorder writes, by first byte of its message.
    None,
    Begin,  ## Say that head follows.
    Piece,  ## Say that place of piece follows, in four bytes, and then piece itself.
    End  ## Say that all came, so band can check it, and start it next.

  Standing* {.pure.} = enum  ## Define how far band is, by number that it tells.
    None, Taking,
    Refused,  ## Say that band takes no such program, or takes none now.
    Broken,  ## Say that checksum of what came is another one.
    Whole  ## Say that band starts it next.

  Progress* = object  ## Define head that band took, and how much of program came.
    head*: Head
    standing*: Standing
    next*: uint32  ## Count bytes that came.


func toBytes*(head: Head): array[BYTES_HEAD, uint8] =
  ## Lay head out as recorder writes it: board, then three numbers, lowest byte first.
  result[0] = uint8(ord(head.model))
  for i, number in [head.program, head.length, head.checksum]:
    for k in 0..3: result[1+4*i+k] = uint8((number shr (8 * k)) and 0xFF)


func toNumber*(bytes: openArray[uint8], at: int): uint32 =
  ## Read number of four bytes, lowest first.
  for k in countdown(3, 0): result = (result shl 8) or uint32(bytes[at+k])


func toHead*(bytes: openArray[uint8]): Option[Head] =
  ## Read head as recorder wrote it, or none where it is cut or names no board.
  if bytes.len != BYTES_HEAD or int(bytes[0]) notin 1..ord(Model.high): return
  some(Head(
    model: Model(int(bytes[0])),
    program: bytes.toNumber(1),
    length: bytes.toNumber(5),
    checksum: bytes.toNumber(9)))


func begin*(
  progress: var Progress;
  head: Head;
  model: Model;
  program, room: uint32;
  is_open: bool
): Standing =
  ## Take head on band of this board and with this program, which has room for so many bytes.
  ##   Same head again keeps what came already, also once band is open to no other one.
  ##   Refused one changes nothing, so stranger cannot end update that hand let in.
  if progress.standing in {Standing.Taking, Standing.Whole} and progress.head == head:
    return progress.standing
  let is_fit = is_open and head.model == model and head.program > program and
    head.length >= BYTES_LEAST and head.length mod BYTES_WORD == 0 and head.length <= room
  if not is_fit: return Standing.Refused
  progress = Progress(head: head, standing: Standing.Taking)
  progress.standing


func take*(progress: var Progress; place, count: uint32): bool =
  ## Say whether piece at this place is next one, and count it as come.
  ##   Piece that came before changes nothing, since recorder can miss answer to it.
  let is_next = progress.standing == Standing.Taking and place == progress.next and
    count > 0 and count mod BYTES_WORD == 0 and count <= progress.head.length - place
  if is_next: progress.next += count
  is_next


func isWhole*(progress: Progress): bool =
  ## Say whether each byte of program came.
  progress.standing == Standing.Taking and progress.next == progress.head.length


iterator pages*(place, count: uint32): uint32 =
  ## Walk pages of memory whose first byte this piece writes.
  ##   Pieces come in order, so each page is erased once, just before anything goes there.
  for page in (place + BYTES_PAGE - 1) div BYTES_PAGE .. (place + count - 1) div BYTES_PAGE:
    yield page


func isBootable*(stack, entry, start, length: uint32): bool =
  ## Say whether first two words of program can start board, where program lies at this place.
  ##   Processor takes its stack from first one, and jumps to second one, whose lowest bit is set.
  ##   So file of other board, text, and file with bootloader before it are refused.
  stack in MEMORY and stack mod 8 == 0 and entry mod 2 == 1 and entry in start ..< start + length
