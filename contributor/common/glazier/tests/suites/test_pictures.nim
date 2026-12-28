## Hold writer of pictures to Portable Network Graphics Specification, Third Edition.
##   Suites are named after its chapters, and each check cites its section.
##   Reader below takes file apart by that text, and shares only zlib with writer.
##     Checksum is worked out bit by bit, as 5.5 states it, where writer asks zlib.
##   Not covered: write that disk refuses later than close, as after loss of power.

{.experimental: "strictFuncs".}

import std/[math, options, os, oserrors, random, sequtils, tempfiles, unittest]

import ../../src/glazier


{.passL: "-lz".}
proc uncompress2(into: ptr uint8; room: ptr culong; packed: ptr uint8; count: ptr culong): cint
  {.importc, header: "<zlib.h>".}
  ## Unpack whole stream of zlib, give 0 where it ends well, and count bytes that it took (10.1).

proc compress(into: ptr uint8; room: ptr culong; bytes: ptr uint8; count: culong): cint
  {.importc, header: "<zlib.h>".}
  ## Pack bytes in one call at level that zlib takes by itself, and give 0 where they fit.


type  #  Define what file is taken apart into.
  Part = tuple[kind: string, data: seq[uint8]]  ## Define one chunk whose checksum holds.

  Picture = object  ## Define picture as reader finds it, first row at top.
    width, height: int
    pixels: seq[Rgb]
    parts: seq[Part]
    packed, rows: seq[uint8]  ## Hold image data as file packs it, and as it unpacks.

  Look {.pure.} = enum  ## Define what sample shows, from best packed to worst.
    Flat, Shaded, Noise

const  #  Fix samples.
  SAMPLES = 300  ## Count random pictures; each is written four ways and read back.
  SIDE_DRAWN = 40  ## Bound sides of random pictures.
  SIDE_MOST = 1_431_655_765  ## Bound sides that writer takes: row past it holds 2^32 bytes or more.
  SIGNATURE = @[0x89'u8, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
  BYTES_CHUNK_MOST = 32768  ## Bound data of one chunk, as header of writer says.
  TURNS_KEPT = 8  ## Count pictures written in row; zlib takes about 268,000 bytes for each.
  BYTES_KEPT_MOST = 65536  ## Bound what they may leave in use, far below memory of one.
  CUTS = 60  ## Count places that disk refuses file at, beside each of its first and last bytes.



#[ Reader ]#

func number(bytes: openArray[uint8], at: int): uint32 =
  ## Read number of four bytes, greatest first (7.1).
  for i in 0..3: result = result shl 8 or uint32(bytes[at+i])


func checksum(bytes: openArray[uint8]): uint32 =
  ## Compute checksum bit by bit (5.5).
  result = 0xffffffff'u32
  for one in bytes:
    result = result xor uint32(one)
    for _ in 1..8:
      result = if (result and 1) == 1: 0xedb88320'u32 xor (result shr 1) else: result shr 1
  result = not result


func takeApart(file: seq[uint8]): seq[Part] =
  ## Split file into chunks, and stop where one breaks layout of 5.3.
  doAssert file[0..<8] == SIGNATURE  # 5.2
  var at = 8
  while at < file.len:
    let
      count = int(file.number(at))
      named = file[at + 4 ..< at + 8 + count]
    doAssert file.number(at + 8 + count) == named.checksum  # 5.3, 5.5
    result.add (named[0..3].mapIt(char(it)).foldl(a & b, ""), named[4..^1])
    at += 12 + count
  doAssert at == file.len  # 5.3


proc readPicture(path: string): Picture =
  ## Read picture back by text of authority.
  result.parts = cast[seq[uint8]](readFile(path)).takeApart
  let header = result.parts[0].data
  result.width = int(header.number(0))
  result.height = int(header.number(4))
  for (kind, data) in result.parts:
    if kind == "IDAT": result.packed.add data  # 10.2

  # Unpack rows, and take filter off each.
  let stride = 3 * result.width + 1
  result.rows = newSeq[uint8](stride * result.height)
  var (room, count) = (culong(result.rows.len), culong(result.packed.len))
  let status = uncompress2(addr result.rows[0], addr room, addr result.packed[0], addr count)
  doAssert status == 0  # 10.1
  doAssert int(count) == result.packed.len  # 11.2.3: no byte trails stream.
  doAssert int(room) == result.rows.len  # 7.2
  for y in 0..<result.height:
    doAssert result.rows[y*stride] == 0  # 9.2, type 0: each byte stands as it is.
    for x in 0..<result.width:
      let at = y * stride + 1 + 3 * x
      result.pixels.add Rgb(
        red: result.rows[at], green: result.rows[at+1], blue: result.rows[at+2]
      )



#[ Samples ]#

proc sample(look: Look; width, height: int): seq[Rgb] =
  ## Draw picture of so many pixels.
  let tone = rand(255)
  for y in 0..<height:
    for x in 0..<width:
      result.add case look
        of Look.Flat: Rgb(red: uint8(tone), green: 7, blue: 200)
        of Look.Shaded: Rgb(red: uint8((x * 3 + tone) and 255), green: uint8(y and 255), blue: 9)
        of Look.Noise: Rgb(red: uint8(rand(255)), green: uint8(rand(255)), blue: uint8(rand(255)))


func flipped(pixels: seq[Rgb], width: int): seq[Rgb] =
  ## Turn order of rows round, as OpenGL reads window back.
  for row in countdown(pixels.len div width - 1, 0):
    result.add pixels[row*width ..< (row+1)*width]


proc packed(pixels: seq[Rgb]): seq[uint32] =
  ## Put each pixel in one number, as canvas of page holds it, under any alpha.
  pixels.mapIt(
    uint32(it.red) or uint32(it.green) shl 8 or uint32(it.blue) shl 16 or uint32(rand(255)) shl 24
  )


template withFolder(folder, body: untyped) =
  ## Run body with folder of its own, which goes afterwards.
  block:
    let folder = createTempDir("glazier_", "")
    defer: removeDir folder
    body


when defined(linux):
  import std/posix

  type Usage {.header: "<malloc.h>", importc: "struct mallinfo2".} = object
    ## Define what C library says of its memory.
    uordblks, hblkhd: csize_t

  proc mallinfo2(): Usage {.importc, header: "<malloc.h>".}
    ## Read what C library has in use, in blocks of its own and in blocks of system.

  proc bytesInUse(): int =
    ## Count bytes that C library has given out, which is where zlib takes its own.
    let usage = mallinfo2()
    int(usage.uordblks) + int(usage.hblkhd)

  proc filesOpen(): int = toSeq(walkDir("/proc/self/fd")).len
    ## Count files that program holds open.

  let  #  Name bound on size of file, and signal that system sends past it.
    RLIMIT_FSIZE {.importc, header: "<sys/resource.h>".}: cint
    SIGXFSZ {.importc, header: "<signal.h>".}: cint

  var LIMIT_BEFORE: RLimit  ## Hold bound of run; mutable, for handler of signal.

  proc lift(signal: cint) {.noconv.} = discard setrlimit(RLIMIT_FSIZE, LIMIT_BEFORE)
    ## Take bound away as system refuses first bytes, as disk that somebody frees meanwhile.

  template bounded(bytes: int; is_lifted: bool; body: untyped) =
    ## Run body while system refuses each byte of file past so many, or first ones alone.
    block:
      doAssert getrlimit(RLIMIT_FSIZE, LIMIT_BEFORE) == 0
      var during = LIMIT_BEFORE
      during.rlim_cur = bytes
      signal(SIGXFSZ, if is_lifted: lift else: SIG_IGN)
      doAssert setrlimit(RLIMIT_FSIZE, during) == 0
      body
      doAssert setrlimit(RLIMIT_FSIZE, LIMIT_BEFORE) == 0


randomize(0)



suite "5 Datastream structure":
  test "5.6 a file holds its header, its data in a row, and its end":
    withFolder folder:
      let path = folder / "picture.png"
      for look in Look:
        for side in [1, 2, 40, 300]:
          check writePng(path, side, look.sample(side, side)).isNone
          let kinds = path.readPicture.parts.mapIt(it.kind)
          check kinds[0] == "IHDR"  # 5.6, table 7
          check kinds[^1] == "IEND"  # 5.6, table 7
          check kinds.len >= 3 and kinds[1..^2].allIt(it == "IDAT")  # 5.6, table 7


suite "7 Encoding the PNG image as a PNG datastream":
  test "7.2 a picture reads back pixel by pixel, whichever row stands first":
    withFolder folder:
      let path = folder / "picture.png"
      for _ in 1..SAMPLES:
        let
          (width, height) = (rand(1..SIDE_DRAWN), rand(1..SIDE_DRAWN))
          pixels = Look(rand(ord(Look.high))).sample(width, height)
        check writePng(path, width, pixels).isNone
        let
          file = path.readFile
          picture = path.readPicture
        check (picture.width, picture.height) == (width, height)  # 11.2.1
        check picture.pixels == pixels  # 7.2

        # Each other way to hold same picture gives same file.
        check writePng(path, width, pixels.flipped(width), RowFirst.Bottom).isNone
        check path.readFile == file
        check writePng(path, width, pixels.packed).isNone
        check path.readFile == file
        check writePng(path, width, pixels.flipped(width).packed, RowFirst.Bottom).isNone
        check path.readFile == file


  test "7.2 a row wider than one piece keeps each pixel":
    withFolder folder:
      let path = folder / "picture.png"
      for width in [1023, 1024, 1025, 2048, 5120]:
        let pixels = Look.Noise.sample(width, 3)
        check writePng(path, width, pixels.packed).isNone
        check path.readPicture.pixels == pixels  # 7.2



suite "11 Chunk specifications":
  test "11.2.1 the header names the size and the form":
    withFolder folder:
      let path = folder / "picture.png"
      check writePng(path, 259, Look.Flat.sample(259, 2)).isNone
      check path.readPicture.parts[0].data ==
        @[0'u8, 0, 1, 3, 0, 0, 0, 2, 8, 2, 0, 0, 0]  # 11.2.1


  test "11.2.3 data that fills several chunks holds each byte once":
    withFolder folder:
      let
        path = folder / "picture.png"
        pixels = Look.Noise.sample(257, 211)
      check writePng(path, 257, pixels).isNone
      let
        picture = path.readPicture
        counts = picture.parts.filterIt(it.kind == "IDAT").mapIt(it.data.len)
      check picture.pixels == pixels  # 11.2.3
      check counts.len == ceilDiv(counts.sum, BYTES_CHUNK_MOST) and counts.len > 3
      check counts[0..^2].allIt(it == BYTES_CHUNK_MOST) and counts[^1] in 1..BYTES_CHUNK_MOST



suite "Internal: Packing":
  test "rows pack as well in pieces as in one call of zlib":
    withFolder folder:
      let path = folder / "picture.png"
      for look in Look:
        check writePng(path, 300, look.sample(300, 200)).isNone
        let picture = path.readPicture
        var
          whole = newSeq[uint8](2 * picture.rows.len)
          room = culong(whole.len)
        check compress(
          addr whole[0], addr room, addr picture.rows[0], culong(picture.rows.len)
        ) == 0
        check picture.packed.len <= int(room) + int(room) div 100



suite "Internal: Memory":
  test "a writer gives back what it took, from a whole file and from a refused one":
    when not defined(linux): skip()  # Count of bytes in use is that of glibc.
    else:
      withFolder folder:
        let
          path = folder / "picture.png"
          pixels = Look.Noise.sample(150, 100)
        for path_tried in [path, "/dev/full", folder / "none" / "picture.png"]:
          discard writePng(path_tried, 150, pixels)
          let (bytes_before, files_before) = (bytesInUse(), filesOpen())
          for _ in 1..TURNS_KEPT: discard writePng(path_tried, 150, pixels)
          check bytesInUse() - bytes_before < BYTES_KEPT_MOST
          check filesOpen() == files_before



suite "Internal: Refusal":
  test "a call that drops the outcome does not build":
    # Statement after call makes it one whose value nobody takes, rather than value of block.
    check compiles(block: (discard writePng("picture.png", 1, [Rgb()]); echo 1))
    check not compiles(block: (writePng("picture.png", 1, [Rgb()]); echo 1))


  test "a disk that is full is named, however small the picture is":
    # Writer that `pga_visualiser` had passed flat picture of 700 pixels to side for whole:
    #   its file fits buffer of C library, whose last write nobody read.
    when not defined(linux): skip()  # Only Linux has device that is always full.
    else:
      for look in Look:
        for side in [1, 8, 64, 256, 700, 1024]:
          let failure = writePng("/dev/full", side, look.sample(side, side))
          check failure == some(OSErrorCode(ENOSPC))


  test "a file that the system cuts at any byte is no whole file":
    when not defined(linux): skip()  # Limit on size of file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "picture.png"
        for look in Look:
          let pixels = look.sample(150, 100)
          check writePng(path, 150, pixels).isNone
          let whole = int(path.getFileSize)
          var cuts = toSeq(0..7) & toSeq(whole-8 ..< whole)
          for _ in 1..CUTS: cuts.add rand(0 ..< whole)
          for cut in cuts:
            bounded(cut, is_lifted = false):
              check writePng(path, 150, pixels) == some(OSErrorCode(EFBIG))
            check path.getFileSize <= cut
          bounded(whole, is_lifted = false):
            check writePng(path, 150, pixels).isNone


  test "a file with a hole is no whole file, though the system took each later byte":
    when not defined(linux): skip()  # Limit on size of file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "picture.png"
        for look in Look:
          let pixels = look.sample(150, 100)
          for cut in [0, 1, 8, 100]:
            bounded(cut, is_lifted = true):
              check writePng(path, 150, pixels) == some(OSErrorCode(EFBIG))


  test "a path that cannot be written is named, and nothing is made":
    when not defined(linux): skip()  # Numbers of errors are those of Linux here.
    else:
      withFolder folder:
        check writePng(folder / "none" / "picture.png", 1, [Rgb()]) == some(OSErrorCode(ENOENT))
        check not dirExists(folder / "none")
        check writePng(folder, 1, [Rgb()]) == some(OSErrorCode(EISDIR))


  test "pixels that make no whole rows stop the program":
    withFolder folder:
      let path = folder / "picture.png"
      for width in [-1, 0, 2, 4]:
        expect AssertionDefect: discard writePng(path, width, Look.Flat.sample(3, 1))
      expect AssertionDefect: discard writePng(path, 1, newSeq[Rgb]())

      # Name more pixels than any stand there: writer refuses them before it reads one.
      var pixel: Rgb
      let pixels = cast[ptr UncheckedArray[Rgb]](addr pixel)
      for width in [1, SIDE_MOST + 1]:
        expect AssertionDefect: discard writePng(path, width, pixels.toOpenArray(0, SIDE_MOST))
      check not fileExists(path)


  test "a path with a zero byte stops the program, where the system would cut it there":
    withFolder folder:
      expect AssertionDefect: discard writePng(folder / "cut.png\0tail", 1, [Rgb()])
      check not fileExists(folder / "cut.png")
