## Hold writer of pictures to Portable Network Graphics Specification, Third Edition.
##   Suites are named after its chapters, and each check cites its section.
##   Reader in `fixtures.nim` takes file apart by that text.
##   Not covered: write that disk refuses later than close, as after loss of power.

{.experimental: "strictFuncs".}

import std/[math, options, os, random, sequtils, unittest]

when defined(linux):
  import std/oserrors

import ../../src/glazier/pictures
import ./fixtures


{.passL: "-lz".}
proc compress(into: ptr uint8; room: ptr culong; bytes: ptr uint8; count: culong): cint
  {.importc, header: "<zlib.h>".}
  ## Pack bytes in one call at level that zlib takes by itself, and give 0 where they fit.


const  #  Fix samples.
  SAMPLES = 300  ## Count random pictures; each is written four ways and read back.
  SIDE_DRAWN = 40  ## Bound sides of random pictures.
  TURNS_KEPT = 8  ## Count pictures written in row; zlib takes about 268,000 bytes for each.
  BYTES_KEPT_MOST = 65536  ## Bound what they may leave in use, far below memory of one.
  CUTS = 60  ## Count places that disk refuses file at, beside each of its first and last bytes.


randomize(0)



suite "5 Datastream structure":
  test "5.6 a file holds its header, its data in a row, and its end":
    withFolder folder:
      let path = folder / "picture.png"
      for look in Look:
        for side in [1, 2, 40, 300]:
          check writePng(path, side, side, look.sample(side, side).bytes).isNone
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
        check writePng(path, width, height, pixels.bytes).isNone
        let
          file = path.readFile
          picture = path.readPicture
        check (picture.width, picture.height) == (width, height)  # 11.2.1
        check picture.pixels == pixels  # 7.2

        # Each other way to hold same picture gives same file.
        check writePng(path, width, height, pixels.flipped(width).bytes, RowFirst.Bottom).isNone
        check path.readFile == file
        check writePng(path, width, height, pixels.numbers).isNone
        check path.readFile == file
        check writePng(
          path, width, height, pixels.flipped(width).numbers, RowFirst.Bottom
        ).isNone
        check path.readFile == file


  test "7.2 a row wider than one piece keeps each pixel":
    withFolder folder:
      let path = folder / "picture.png"
      for width in [1023, 1024, 1025, 2048, 5120]:
        let pixels = Look.Noise.sample(width, 3)
        check writePng(path, width, 3, pixels.numbers).isNone
        check path.readPicture.pixels == pixels  # 7.2



suite "11 Chunk specifications":
  test "11.2.1 the header names the size and the form":
    withFolder folder:
      let path = folder / "picture.png"
      check writePng(path, 259, 2, Look.Flat.sample(259, 2).bytes).isNone
      check path.readPicture.parts[0].data ==
        @[0'u8, 0, 1, 3, 0, 0, 0, 2, 8, 2, 0, 0, 0]  # 11.2.1


  test "11.2.3 data that fills several chunks holds each byte once":
    withFolder folder:
      let
        path = folder / "picture.png"
        pixels = Look.Noise.sample(257, 211)
      check writePng(path, 257, 211, pixels.bytes).isNone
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
        check writePng(path, 300, 200, look.sample(300, 200).bytes).isNone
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
          pixels = Look.Noise.sample(150, 100).bytes
        for path_tried in [path, "/dev/full", folder / "none" / "picture.png"]:
          discard writePng(path_tried, 150, 100, pixels)
          let (bytes_before, files_before) = (bytesInUse(), filesOpen())
          for _ in 1..TURNS_KEPT: discard writePng(path_tried, 150, 100, pixels)
          check bytesInUse() - bytes_before < BYTES_KEPT_MOST
          check filesOpen() == files_before



suite "Internal: Refusal":
  test "a call that drops the outcome does not build":
    # Statement after call makes it one whose value nobody takes, rather than value of block.
    check compiles(block: (discard writePng("picture.png", 1, 1, [0'u32]); echo 1))
    check not compiles(block: (writePng("picture.png", 1, 1, [0'u32]); echo 1))


  test "a disk that is full is named, however small the picture is":
    # Writer that `pga_visualiser` had passed flat picture of 700 pixels to side for whole:
    #   its file fits buffer of C library, whose last write nobody read.
    when not defined(linux): skip()  # Only Linux has device that is always full.
    else:
      for look in Look:
        for side in [1, 8, 64, 256, 700, 1024]:
          let failure = writePng("/dev/full", side, side, look.sample(side, side).bytes)
          check failure == some(OSErrorCode(ENOSPC))


  test "a disk that refuses at any byte leaves the old file":
    when not defined(linux): skip()  # Limit on size of file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "picture.png"
        for look in Look:
          let pixels = look.sample(150, 100).bytes
          check writePng(path, 150, 100, pixels).isNone
          let whole = int(path.getFileSize)
          var cuts = toSeq(0..7) & toSeq(whole-8 ..< whole)
          for _ in 1..CUTS: cuts.add rand(0 ..< whole)
          for cut in cuts:
            path.writeFile "old file"
            bounded(cut, is_lifted = false):
              check writePng(path, 150, 100, pixels) == some(OSErrorCode(EFBIG))
            check path.readFile == "old file"
            check toSeq(walkDir(folder)).len == 1
          bounded(whole, is_lifted = false):
            check writePng(path, 150, 100, pixels).isNone


  test "a file with a hole takes no place, though the system took each later byte":
    when not defined(linux): skip()  # Limit on size of file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "picture.png"
        for look in Look:
          let pixels = look.sample(150, 100).bytes
          for cut in [0, 1, 8, 100]:
            bounded(cut, is_lifted = true):
              check writePng(path, 150, 100, pixels) == some(OSErrorCode(EFBIG))
            check toSeq(walkDir(folder)).len == 0


  test "a path that cannot be written is named, and nothing is made":
    when not defined(linux): skip()  # Numbers of errors are those of Linux here.
    else:
      withFolder folder:
        check writePng(folder / "none" / "picture.png", 1, 1, [0'u32]) == some(OSErrorCode(ENOENT))
        check not dirExists(folder / "none")
        check writePng(folder, 1, 1, [0'u32]) == some(OSErrorCode(EISDIR))


  test "pixels that do not fill the picture stop the program, and nothing is made":
    withFolder folder:
      let path = folder / "picture.png"
      for (width, height) in [(0, 1), (1, 0), (-1, 1), (-1, -1)]:
        for pixels in [newSeq[uint32](), @[0'u32]]:
          expectStop "got `" & $width & "` by `" & $height & "`":
            discard writePng(path, width, height, pixels)

      # Name more pixels than any stand there: writer refuses them before it reads one.
      var pixel: uint32
      let pixels = cast[ptr UncheckedArray[uint32]](addr pixel)
      for (width, height) in [(1, SIDE_MOST + 1), (SIDE_MOST + 1, 1)]:
        expectStop "got `" & $width & "` by `" & $height & "`":
          discard writePng(path, width, height, pixels.toOpenArray(0, SIDE_MOST))

      # Offer wrong counts, and that of picture whose alpha stands in byte of its own.
      for count in [0, 1, 11, 13, 16, 24]:
        expectStop "`12` of `uint8`; got `" & $count & "`":
          discard writePng(path, 2, 2, newSeq[uint8](count))
      for count in [0, 1, 3, 5, 12]:
        expectStop "`4` of `uint32`; got `" & $count & "`":
          discard writePng(path, 2, 2, newSeq[uint32](count))

      # Offer none for picture whose count is 2^32, which number of 32 bits holds as 0.
      expectStop "`4294967296` of `uint32`; got `0`":
        discard writePng(path, 65536, 65536, newSeq[uint32]())
      check not fileExists(path)


  test "a path with a zero byte stops the program, where the system would cut it there":
    withFolder folder:
      expectStop "no zero byte":
        discard writePng(folder / "cut.png\0tail", 1, 1, [0'u32])
      check not fileExists(folder / "cut.png")
