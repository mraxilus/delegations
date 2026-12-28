## Write chunks that PNG file is made of, and pack rows of picture into them.
##   Internal of glazier: `pictures.nim` and `films.nim` write through it, and no user imports it.
##     So umbrella leaves it out, and its names can change with any version.
##   Authority is Portable Network Graphics Specification, Third Edition (W3C, 24 June 2025).
##   |--------------------------|---------------------------|---------------------------|----------|
##   | Name here                | Name there                | Value                     | Section  |
##   |--------------------------|---------------------------|---------------------------|----------|
##   | `SIGNATURE`              | PNG signature             | eight bytes               | 5.2      |
##   | `Chunk.Header`           | `IHDR`, image header      | size of picture, and form | 11.2.1   |
##   | `Chunk.Data`             | `IDAT`, image data        | `BYTES_PACKED` or less    | 11.2.3   |
##   | `Chunk.End`              | `IEND`, image trailer     | nothing                   | 11.2.4   |
##   | `Chunk.ControlAnimation` | `acTL`, animation control | how many frames and plays | 11.3.6.1 |
##   | `Chunk.ControlFrame`     | `fcTL`, frame control     | place of frame, and time  | 11.3.6.2 |
##   | `Chunk.DataFrame`        | `fdAT`, frame data        | `BYTES_PACKED` or less    | 11.3.6.3 |
##   | `Writer.sequence`        | sequence number           | count from 0              | 4.9.2    |
##   | `DEPTH`                  | bit depth                 | 8 bits for each light     | 11.2.1   |
##   | `KIND_COLOUR`            | color type                | 2, i.e. red, green, blue  | 11.2.1   |
##   | `FILTER`                 | filter type               | 0, i.e. bytes as they are | 9.2      |
##   |--------------------------|---------------------------|---------------------------|----------|
##
##   Rows go through zlib in stream, so writer holds no copy of picture.
##     Rejected: whole picture filtered and packed in memory of caller.
##       Window of 5120 by 2880 takes 84 MiB so, and quarter more time (PROVENANCE.md, Pictures).
##     Cost: file holds 12 bytes more for each chunk of `BYTES_PACKED`.
##   Zlib is depended on rather than derived (Article II.8).
##     Deflate is codec that no part here exists to understand, and stands wherever OpenGL does.

{.experimental: "strictFuncs".}

import std/[options, oserrors]



#[ Binding of C Library ]#

const HEADER_ZLIB = "<zlib.h>"  ## Name header that names below come from.

# Link zlib here rather than in config of project, so each program that imports this links it.
{.passL: "-lz".}

{.push header: HEADER_ZLIB.}
type Stream {.importc: "z_stream".} = object  ## Define state of zlib between two calls.
  ##   Zlib keeps its address from first call on, so stream never moves.
  bytes_in {.importc: "next_in".}, bytes_out {.importc: "next_out".}: ptr uint8
  count_in {.importc: "avail_in".}, count_out {.importc: "avail_out".}: cuint

let  #  Name ways to pack, and answers of zlib.
  NO_FLUSH {.importc: "Z_NO_FLUSH".}: cint
  FINISH {.importc: "Z_FINISH".}: cint
  STATUS_GOING {.importc: "Z_OK".}: cint
  STATUS_ENDED {.importc: "Z_STREAM_END".}: cint
  STATUS_MEMORY {.importc: "Z_MEM_ERROR".}: cint

proc deflateInit(stream: ptr Stream, level: cint): cint {.importc, sideEffect.}
  ## Take memory of zlib for one stream.

proc deflate(stream: ptr Stream, flush: cint): cint {.importc, sideEffect.}
  ## Pack bytes at `bytes_in` into room at `bytes_out`, and move both on.

proc deflateEnd(stream: ptr Stream): cint {.discardable, importc, sideEffect.}
  ## Give memory of zlib back; answer only says whether stream had ended.

proc crc32(crc: culong, bytes: ptr uint8, count: cuint): culong {.importc, sideEffect.}
  ## Carry checksum on over bytes; start is 0 (5.5).
{.pop.}

{.push header: "<stdio.h>".}
let SEEK_SET {.importc.}: cint  ## Name start of file, as place that `fseek` counts from.

proc fwrite(bytes: ptr uint8; size, count: csize_t; file: File): csize_t {.importc, sideEffect.}
  ## Give bytes to C library, and count those that it took.

proc fflush(file: File): cint {.importc, sideEffect.}
  ## Give bytes so far to system, with answer 0 where it took them all.

proc fseek(file: File; at: clong; origin: cint): cint {.importc, sideEffect.}
  ## Go to place in file, with answer 0 where file has such place.

proc fclose(file: File): cint {.importc, sideEffect.}
  ## Close file, with answer 0 where system had no complaint.
  ##   `close` of standard library drops that answer.
{.pop.}



# Name error of system for want of memory, since zlib and `calloc` tell it by answer of their own.
when defined(windows):
  from std/winlean import setLastError

  const  #  Spell errors, two of which library of Windows leaves unnamed.
    MEMORY_ABSENT* = cint(8)  ## Spell `ERROR_NOT_ENOUGH_MEMORY`.
    ERRORS_NONE = [0'i32, 183]
      ## List errors that name no refusal: none, and `ERROR_ALREADY_EXISTS`.
      ##   System sets second one where it opens file over old one, and does so with success.
    FILES_MOST = 4  ## Spell `ERROR_TOO_MANY_OPEN_FILES`.
    DISK_FULL = 112  ## Spell `ERROR_DISK_FULL`.
else:
  let MEMORY_ABSENT* {.header: "<errno.h>", importc: "ENOMEM".}: cint  ## Name it on others.



#[ Form of File ]#

type Chunk* {.pure.} = enum  ## Define chunks of file, each by its type; last three are of films.
  Header = "IHDR"
  Data = "IDAT"
  End = "IEND"
  ControlAnimation = "acTL"
  ControlFrame = "fcTL"
  DataFrame = "fdAT"

const  #  Fix form of file, and pieces that picture goes through.
  CHUNKS_NUMBERED = {Chunk.ControlFrame, Chunk.DataFrame}
    ## List chunks that open with number of their own, in one sequence (4.9.2).
  SIGNATURE = [0x89'u8, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]  ## Open each file (5.2).
  DEPTH = 8'u8
  KIND_COLOUR = 2'u8
  FILTER* = [0'u8]
    ## Leave each row as it stands.
    ##   Row less one above it packs better for one of three posters that teacher draws, and each
    ##       other pair packs worse, by up to three quarters (PROVENANCE.md, Pictures).
  LEVEL_PACKING = 6
    ## Set effort of zlib to its own default.
    ##   Level 9 saves up to 16% of file, and takes up to ten times as long.
  BYTES_PACKED = 32768
    ## Bound data of one chunk, as wide as window that deflate looks back through.
  AT_HEADED = 33
    ## Name place in file where header ends: signature, then 12 bytes of chunk and its 13 of data.
  BYTES_PIXEL* = 3  ## Count bytes of one pixel, i.e. red, green and blue.
  SIDE_MOST = int(high(uint32) div BYTES_PIXEL)
    ## Bound sides of picture, so zlib can count bytes of one row; PNG allows sides past it (7.1).



#[ File ]#

type Writer* = object  ## Define file under way.
  file: File
  sequence: uint32  ## Hold number that next chunk of film takes.
  failure*: Option[OSErrorCode]  ## Hold first error of system, which ends writing.


func toBytes*[N: uint16 | uint32](number: N): array[sizeof(N), uint8] =
  ## Split number as file holds it, greatest byte first (7.1).
  for i in 0..<sizeof(N): result[i] = uint8(number shr (8 * (sizeof(N) - 1 - i)) and 0xff)


template heed(writer: var Writer; is_done: untyped; unnamed: untyped = DISK_FULL) =
  ## Make call of C library, and keep first error of system where it is refused.
  ##   Library of Windows can refuse with no error: under Wine 9.0 where disk takes part of bytes,
  ##       and where 509 files are open; `unnamed` says there what refusal means.
  ##     So last error goes first, since it is that of some call before.
  when defined(windows): setLastError(0)
  if not is_done and writer.failure.isNone:
    var error = osLastError()
    when defined(windows):
      if int32(error) in ERRORS_NONE: error = OSErrorCode(unnamed)
    writer.failure = some(error)


proc put(writer: var Writer, bytes: openArray[uint8]) =
  ## Write bytes, unless system refused some before them.
  if writer.failure.isSome or bytes.len == 0: return
  let count = csize_t(bytes.len)
  writer.heed fwrite(addr bytes[0], 1, count, writer.file) == count


proc carry(checksum: var culong, bytes: openArray[uint8]) =
  ## Carry checksum on over bytes, unless there are none, whose address would start it afresh.
  if bytes.len > 0: checksum = crc32(checksum, addr bytes[0], cuint(bytes.len))


proc putChunk*(writer: var Writer, chunk: Chunk, data: openArray[uint8]) =
  ## Write chunk: length, type, data and checksum of last two (5.3).
  ##   Chunk of frame gets next number of sequence before its data (4.9.2).
  let
    kind = $chunk
    number = writer.sequence.toBytes
    count_number = if chunk in CHUNKS_NUMBERED: number.len else: 0
  var checksum: culong
  checksum.carry kind.toOpenArrayByte(0, kind.high)
  checksum.carry number.toOpenArray(0, count_number - 1)
  checksum.carry data
  writer.put uint32(count_number + data.len).toBytes
  writer.put kind.toOpenArrayByte(0, kind.high)
  writer.put number.toOpenArray(0, count_number - 1)
  writer.put data
  writer.put uint32(checksum).toBytes
  if count_number > 0: inc writer.sequence


proc open*(writer: var Writer; path: string; width, height: int) =
  ## Make file at path, and say what it is before its first row.
  writer.heed(writer.file.open(path, fmWrite), unnamed = FILES_MOST)
  if writer.failure.isSome: return
  var header: array[13, uint8]  # Last three stay 0: packing, filter and interlace (11.2.1).
  header[0..3] = uint32(width).toBytes
  header[4..7] = uint32(height).toBytes
  header[8] = DEPTH
  header[9] = KIND_COLOUR
  writer.put SIGNATURE
  writer.putChunk(Chunk.Header, header)


proc rewind*(writer: var Writer) =
  ## Go back to first chunk after header, whose room next one of its size then takes.
  if writer.failure.isSome: return
  writer.heed fflush(writer.file) == 0  # `fseek` of some library can drop refusal of last bytes.
  writer.heed fseek(writer.file, AT_HEADED, SEEK_SET) == 0


proc close*(writer: var Writer) =
  ## Close file, and ask system for last bytes too, which it can still refuse.
  ##   `fclose` of Wine 9.0 drops that refusal, and answers 0 on full disk, so `fflush` goes first.
  if writer.file.isNil: return
  writer.heed fflush(writer.file) == 0
  writer.heed fclose(writer.file) == 0
  writer.file = nil


proc checkPlace*(path: string; width, height: int) =
  ## Stop program where no file can hold picture of that size, or path would be cut.
  doAssert width > 0 and height > 0,
    "Picture must have size; got `" & $width & "` by `" & $height & "`."
  doAssert '\0' notin path, "Path must hold no zero byte; got `" & path & "`."
  doAssert max(width, height) <= SIDE_MOST,
    "Sides must be at most `" & $SIDE_MOST & "`; got `" & $width & "` by `" & $height & "`."



#[ Rows ]#

type Packer* = object  ## Define picture under way through zlib.
  chunk: Chunk  ## Hold kind of chunk that rows go into.
  stream: Stream
  packed: array[BYTES_PACKED, uint8]  ## Hold data of chunk until it is full.


proc clear(packer: var Packer) =
  ## Give zlib whole room for data of next chunk.
  packer.stream.bytes_out = addr packer.packed[0]
  packer.stream.count_out = cuint(packer.packed.len)


proc begin*(packer: var Packer, chunk: Chunk): Option[OSErrorCode] =
  ## Take memory of zlib for one picture; packer stays where it is until `drop`.
  let status = deflateInit(addr packer.stream, LEVEL_PACKING)
  if status == STATUS_MEMORY: return some(OSErrorCode(MEMORY_ABSENT))
  doAssert status == STATUS_GOING, "Zlib must begin picture; got `" & $status & "`."
  packer.chunk = chunk
  packer.clear


proc drop*(packer: var Packer) = deflateEnd(addr packer.stream)
  ## Give memory of zlib back; packer that took none is left as it is.


proc putPacked(writer: var Writer, packer: var Packer) =
  ## Write what zlib packed since last chunk as next one, if anything.
  let count = packer.packed.len - int(packer.stream.count_out)
  if count > 0: writer.putChunk(packer.chunk, packer.packed.toOpenArray(0, count - 1))
  packer.clear


proc pack*(writer: var Writer, packer: var Packer, bytes: openArray[uint8]) =
  ## Take more bytes of picture, and write each chunk that they fill.
  packer.stream.bytes_in = addr bytes[0]
  packer.stream.count_in = cuint(bytes.len)
  while packer.stream.count_in > 0:
    let status = deflate(addr packer.stream, NO_FLUSH)
    doAssert status == STATUS_GOING, "Zlib must take bytes of picture; got `" & $status & "`."
    if packer.stream.count_out == 0: writer.putPacked(packer)


proc finish*(writer: var Writer, packer: var Packer) =
  ## Write what zlib still holds, once each row is in.
  while true:
    let status = deflate(addr packer.stream, FINISH)
    writer.putPacked(packer)
    if status == STATUS_ENDED: break
    doAssert status == STATUS_GOING, "Zlib must end picture; got `" & $status & "`."
