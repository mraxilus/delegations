## Write picture as file that each viewer opens, i.e. as PNG.
##   Authority is Portable Network Graphics Specification, Third Edition (W3C, 24 June 2025).
##     Suite is named after its chapters.
##   Writer makes one form of those that authority allows, which each picture here fits:
##   |---------------------|------------------------|---------------------------------|----------|
##   | Name here           | Name there             | Value                           | Section  |
##   |---------------------|------------------------|---------------------------------|----------|
##   | `SIGNATURE`         | PNG signature          | eight bytes                     | 5.2      |
##   | `Chunk.Header`      | `IHDR`, image header   | size of picture and form below  | 11.2.1   |
##   | `Chunk.Data`        | `IDAT`, image data     | `BYTES_PACKED` or less, in row  | 11.2.3   |
##   | `Chunk.End`         | `IEND`, image trailer  | nothing                         | 11.2.4   |
##   | `DEPTH`             | bit depth              | 8 bits for each light           | 11.2.1   |
##   | `KIND_COLOUR`       | color type             | 2, i.e. red, green and blue     | 11.2.1   |
##   | `FILTER`            | filter type            | 0, i.e. bytes as they stand     | 9.2      |
##   |---------------------|------------------------|---------------------------------|----------|
##
##   Pixels go through zlib in stream, so writer holds no copy of picture.
##     Rejected: whole picture filtered and packed in memory of caller.
##       Window of 5120 by 2880 takes 84 MiB so, and quarter more time (PROVENANCE.md, Pictures).
##     Cost: file holds 12 bytes more for each chunk of `BYTES_PACKED`.
##   Zlib is depended on rather than derived (Article II.8).
##     Deflate is codec that no part here exists to understand, and stands wherever OpenGL does.
##   Picture is opaque, as window is: alpha of pixel is left out.
##   Picture names no colour space, as that of Chromium's canvas names none.
##     Cost: viewer that manages colours takes it for its own, where browser takes sRGB.
##
##   Page has encoder in its browser, so `writePng` fails its build there, and names that one.
##     Both files hold same pixels, and other bytes.

{.experimental: "strictFuncs".}

import std/[options, oserrors]


type  #  Define what picture is made of.
  Rgb* = object  ## Define pixel of three bytes, as OpenGL reads window back.
    red*, green*, blue*: uint8

  RowFirst* {.pure.} = enum  ## Define which row of picture stands first in memory.
    Top,  ## Mark picture as canvas of page holds it.
    Bottom,  ## Mark picture as OpenGL reads window back.



#[ Binding of Zlib ]#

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

proc fwrite(bytes: ptr uint8; size, count: csize_t; file: File): csize_t
  {.header: "<stdio.h>", importc, sideEffect.}
  ## Give bytes to C library, and count those that it took.

proc fclose(file: File): cint {.header: "<stdio.h>", importc, sideEffect.}
  ## Give last bytes to system, with answer 0 where it took them all.
  ##   `close` of standard library drops that answer, so file cut at its end passes for whole.



# Name error of system for want of memory, since zlib tells it by answer of its own.
when defined(windows):
  const MEMORY_ABSENT = 8.cint  ## Spell `ERROR_NOT_ENOUGH_MEMORY`.
else:
  let MEMORY_ABSENT {.header: "<errno.h>", importc: "ENOMEM".}: cint  ## Name it on others.



#[ Form of File ]#

type Chunk {.pure.} = enum  ## Define chunks of file, each by its type.
  Header = "IHDR"
  Data = "IDAT"
  End = "IEND"

const  #  Fix form of file, and pieces that picture goes through.
  SIGNATURE = [0x89'u8, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]  ## Open each file (5.2).
  DEPTH = 8'u8
  KIND_COLOUR = 2'u8
  FILTER = [0'u8]
    ## Leave each row as it stands.
    ##   Rows less pixel before or above them pack no better: two of three posters that teacher
    ##       draws grow by up to three quarters (PROVENANCE.md, Pictures).
  LEVEL_PACKING = 6
    ## Set effort of zlib to its own default.
    ##   Level 9 saves up to 16% of file, and takes up to ten times as long.
  BYTES_PACKED = 32768
    ## Bound data of one chunk, as wide as window that deflate looks back through.
  SIDE_MOST = int(high(uint32) div uint32(sizeof(Rgb)))
    ## Bound sides of picture, so zlib can count bytes of one row; PNG allows sides past it (7.1).
    ##   No suite reads it, since such row takes 4 GiB.
  PIXELS_PIECE = 1024
    ## Bound pixels whose alpha is taken out at once, so piece stays on stack.

static:
  doAssert sizeof(Rgb) == 3, "Pixel must take 3 bytes; got `" & $sizeof(Rgb) & "`."



#[ Writing ]#

type
  Writer = object  ## Define file under way.
    file: File
    failure: Option[OSErrorCode]  ## Hold first error of system, which ends writing.

  Packer = object  ## Define picture under way through zlib.
    stream: Stream
    packed: array[BYTES_PACKED, uint8]  ## Hold data of chunk until it is full.


func toBytes(number: uint32): array[4, uint8] =
  ## Split number as file holds it, greatest byte first (7.1).
  [uint8(number shr 24), uint8(number shr 16 and 0xff), uint8(number shr 8 and 0xff),
    uint8(number and 0xff)]


proc put(writer: var Writer, bytes: openArray[uint8]) =
  ## Write bytes, unless system refused some before them.
  if writer.failure.isSome or bytes.len == 0: return
  let count = csize_t(bytes.len)
  if fwrite(addr bytes[0], 1, count, writer.file) != count: writer.failure = some(osLastError())


proc putChunk(writer: var Writer, chunk: Chunk, data: openArray[uint8]) =
  ## Write chunk: length, type, data and checksum of last two (5.3).
  let kind = $chunk
  var checksum = crc32(0, cast[ptr uint8](addr kind[0]), cuint(kind.len))
  if data.len > 0: checksum = crc32(checksum, addr data[0], cuint(data.len))
  writer.put uint32(data.len).toBytes
  writer.put kind.toOpenArrayByte(0, kind.high)
  writer.put data
  writer.put uint32(checksum).toBytes


proc clear(packer: var Packer) =
  ## Give zlib whole room for data of next chunk.
  packer.stream.bytes_out = addr packer.packed[0]
  packer.stream.count_out = cuint(packer.packed.len)


proc putPacked(writer: var Writer, packer: var Packer) =
  ## Write what zlib packed since last chunk as next one, if anything.
  let count = packer.packed.len - int(packer.stream.count_out)
  if count > 0: writer.putChunk(Chunk.Data, packer.packed.toOpenArray(0, count - 1))
  packer.clear


proc pack(writer: var Writer, packer: var Packer, bytes: openArray[uint8]) =
  ## Take more bytes of picture, and write each chunk that they fill.
  packer.stream.bytes_in = addr bytes[0]
  packer.stream.count_in = cuint(bytes.len)
  while packer.stream.count_in > 0:
    let status = deflate(addr packer.stream, NO_FLUSH)
    doAssert status == STATUS_GOING, "Zlib must take bytes of picture; got `" & $status & "`."
    if packer.stream.count_out == 0: writer.putPacked(packer)


proc finish(writer: var Writer, packer: var Packer) =
  ## Write what zlib still holds, once each row is in.
  while true:
    let status = deflate(addr packer.stream, FINISH)
    writer.putPacked(packer)
    if status == STATUS_ENDED: break
    doAssert status == STATUS_GOING, "Zlib must end picture; got `" & $status & "`."


proc packRow[P: Rgb | uint32](writer: var Writer, packer: var Packer, row: openArray[P]) =
  ## Pack one row: its filter, then red, green and blue of each pixel (7.2).
  writer.pack(packer, FILTER)
  when P is Rgb:
    let bytes = cast[ptr UncheckedArray[uint8]](addr row[0])
    writer.pack(packer, bytes.toOpenArray(0, row.len * sizeof(Rgb) - 1))
  else:
    # Leave alpha out piece by piece, so row of any width needs no memory of its own.
    var
      piece {.noinit.}: array[PIXELS_PIECE, Rgb]
      count = 0
    let bytes = cast[ptr UncheckedArray[uint8]](addr piece[0])
    for index, pixel in row:
      piece[count] = Rgb(
        red: uint8(pixel and 0xff), green: uint8(pixel shr 8 and 0xff),
        blue: uint8(pixel shr 16 and 0xff),
      )
      inc count
      if count < piece.len and index < row.high: continue
      writer.pack(packer, bytes.toOpenArray(0, count * sizeof(Rgb) - 1))
      count = 0


when not defined(js):
  proc writePng*[P: Rgb | uint32](
    path: string; width: int; pixels: openArray[P]; row_first = RowFirst.Top
  ): Option[OSErrorCode] {.raises: [].} =
    ## Write picture as PNG file at path, and give error of system where file is not whole.
    ##   Height is count of pixels over width.
    ##   Want of memory is such error too, and file that stood at path then stays.
    ##   Pixel of `uint32` holds red in its lowest byte, then green, blue and alpha.
    ##     Canvas of page holds it so on each machine that browser runs on today.
    ##   File that stood at path is gone from first byte on, also where new one is cut short.
    ##     Cut file stays, since path can name what is not writer's to remove, as device.
    doAssert width > 0 and pixels.len > 0 and pixels.len mod width == 0,
      "Picture must hold whole rows; got `" & $pixels.len & "` pixels for width `" & $width & "`."
    doAssert '\0' notin path, "Path must hold no zero byte; got `" & path & "`."
    let height = pixels.len div width
    doAssert max(width, height) <= SIDE_MOST,
      "Sides must be at most `" & $SIDE_MOST & "`; got `" & $width & "` by `" & $height & "`."

    # Take memory of zlib first, so file that stood at path outlives want of it.
    var packer: Packer
    let status = deflateInit(addr packer.stream, LEVEL_PACKING)
    if status == STATUS_MEMORY: return some(OSErrorCode(MEMORY_ABSENT))
    doAssert status == STATUS_GOING, "Zlib must begin picture; got `" & $status & "`."
    var writer: Writer
    if not writer.file.open(path, fmWrite):
      result = some(osLastError())
      deflateEnd(addr packer.stream)
      return

    # Say what file is, before its first row.
    var header: array[13, uint8]  # Last three stay 0: packing, filter and interlace (11.2.1).
    header[0..3] = uint32(width).toBytes
    header[4..7] = uint32(height).toBytes
    header[8] = DEPTH
    header[9] = KIND_COLOUR
    writer.put SIGNATURE
    writer.putChunk(Chunk.Header, header)

    # Pack rows from top to foot, whichever stands first in memory.
    packer.clear
    for row in 0..<height:
      if writer.failure.isSome: break
      let first = width * (if row_first == RowFirst.Top: row else: height - 1 - row)
      writer.packRow(packer, pixels.toOpenArray(first, first + width - 1))
    if writer.failure.isNone: writer.finish(packer)
    deflateEnd(addr packer.stream)
    writer.putChunk(Chunk.End, [])

    # Ask system for last bytes too, which it can still refuse.
    if fclose(writer.file) != 0 and writer.failure.isNone: writer.failure = some(osLastError())
    writer.failure

else:
  proc writePng*[P: Rgb | uint32](
    path: string; width: int; pixels: openArray[P]; row_first = RowFirst.Top
  ): Option[OSErrorCode] {.error:
    "Page has no file to write; ask its browser: `canvas.toBlob(take, \"image/png\")`."
  .}
    ## Refuse on page, whose browser packs picture itself.
