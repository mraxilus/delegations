## Hold writer of films to Portable Network Graphics Specification, Third Edition.
##   Suites are named after its chapters, and each check cites its section.
##   Player below puts frames together by that text, and shares no code with writer.
##   Not covered: film of more frames than sequence counts, i.e. of 2^31 chunks.

{.experimental: "strictFuncs".}

import std/[options, os, oserrors, random, sequtils, times, unittest]

import ../../src/glazier/films
from ../../src/glazier/pictures import writePng
import ./fixtures


type  #  Define film as player reads it, and what changes between two frames.
  Frame = object  ## Define frame as player shows it, first row at top.
    pixels: seq[Rgb]
    top, height: int  ## Name rows that frame brings; others stay from frame before.
    hold: (int, int)  ## Hold time in seconds, as numerator and denominator.

  Change {.pure.} = enum  ## Define what differs from frame before, from least to most.
    None, Pixel, Rows, All

const  #  Fix samples.
  SAMPLES = 200  ## Count random films; each is written four ways and played back.
  SIDE_DRAWN = 30  ## Bound sides of random films.
  FRAMES_MOST = 6  ## Bound frames of random films.
  WIDTH_WINDOW = 1100  ## Set size of film as large as window, past bytes and pieces of writer.
  HEIGHT_WINDOW = 600
  TURNS_KEPT = 8  ## Count films written in row.
  BYTES_KEPT_MOST = 65536  ## Bound what they may leave in use, far below memory of one frame.
  CUTS = 60  ## Count places that disk refuses file at, beside each of its first and last bytes.
  HOLD = initDuration(milliseconds = 80)  ## Let frame stand as long as one of storyboard.
  KINDS_FILM = ["acTL", "fcTL", "fdAT"]  ## List chunks that viewer of pictures leaves out.



#[ Player ]#

proc play(path: string): seq[Frame] =
  ## Put frames of film together, as 4.9 and 11.3.6 tell player to.
  let parts = path.readPicture.parts
  doAssert parts[1].kind == "acTL"  # 5.6, table 7
  let (width, height) = (int(parts[0].data.number(0)), int(parts[0].data.number(4)))
  var
    pixels = newSeq[Rgb](width * height)
    sequence = 0'u32
    at = 2
  while parts[at].kind != "IEND":
    # Read where frame stands, and for how long.
    let control = parts[at].data
    doAssert parts[at].kind == "fcTL" and control.len == 26  # 11.3.6.2
    doAssert control.number(0) == sequence  # 4.9.2
    inc sequence
    doAssert int(control.number(4)) == width and control.number(12) == 0  # 11.3.6.2
    var frame = Frame(height: int(control.number(8)), top: int(control.number(16)))
    frame.hold = (
      int(control[20]) * 256 + int(control[21]), int(control[22]) * 256 + int(control[23])
    )
    doAssert frame.height > 0 and frame.top + frame.height <= height  # 11.3.6.2
    doAssert control[24..25] == [0'u8, 0]  # 11.3.6.2: frame stays, and replaces what it covers.
    inc at

    # Join its data, which only first frame shares with viewer of pictures.
    var packed: seq[uint8]
    while parts[at].kind in ["IDAT", "fdAT"]:
      doAssert (parts[at].kind == "IDAT") == (result.len == 0)  # 4.9.1
      if parts[at].kind == "IDAT": packed.add parts[at].data
      else:
        doAssert parts[at].data.number(0) == sequence  # 4.9.2
        inc sequence
        packed.add parts[at].data[4..^1]  # 11.3.6.3
      inc at
    pixels[frame.top*width..<(frame.top+frame.height)*width] =
      packed.unpack(width, frame.height).unfilter(width, frame.height)
    frame.pixels = pixels
    result.add frame
  doAssert at == parts.high
  doAssert parts[1].data.number(0) == uint32(result.len)  # 11.3.6.1



#[ Films ]#

proc changed(pixels: seq[Rgb], width: int, change: Change): seq[Rgb] =
  ## Draw frame that follows, which differs so much.
  result = pixels
  let height = pixels.len div width

  func other(pixel: Rgb): Rgb = Rgb(red: pixel.red + 1, green: pixel.green, blue: pixel.blue)
    ## Move one light by least step.

  case change
  of Change.None: discard
  of Change.Pixel:
    let at = rand(pixels.high)
    result[at] = result[at].other
  of Change.Rows:
    let (one, two) = (rand(height - 1), rand(height - 1))
    for row in [one, two]:
      let at = row * width + rand(width - 1)
      result[at] = Rgb(red: not result[at].red, green: 1, blue: 2)
  of Change.All:
    for pixel in result.mitems: pixel = pixel.other


func spanChanged(before, after: seq[Rgb]; width: int): (int, int) =
  ## Name first row that differs, and count rows down to last one; one row where none does.
  let rows = toSeq(0 ..< before.len div width).filterIt(
    before[it*width..<(it+1)*width] != after[it*width..<(it+1)*width]
  )
  if rows.len == 0: (0, 1) else: (rows[0], rows[^1] - rows[0] + 1)


proc writeFilm(
  path: string,
  width: int,
  frames: seq[seq[Rgb]],
  row_first = RowFirst.Top,
  hold = HOLD,
  is_of_numbers = false
): Option[OSErrorCode] =
  ## Write whole film, whose frames stand in memory in that order and that form.
  var film = initFilm(path, width, frames[0].len div width, row_first)
  for frame in frames:
    if is_of_numbers: film.add(frame.numbers, hold) else: film.add(frame.bytes, hold)
  film.finish


randomize(0)



suite "4 Concepts":
  test "4.9 a film plays back frame by frame, whichever row stands first":
    withFolder folder:
      let path = folder / "film.png"
      for _ in 1..SAMPLES:
        let (width, height) = (rand(1..SIDE_DRAWN), rand(1..SIDE_DRAWN))
        var
          frames = @[Look(rand(ord(Look.high))).sample(width, height)]
          spans = @[(0, height)]
        for _ in 2..rand(1..FRAMES_MOST):
          frames.add frames[^1].changed(width, Change(rand(ord(Change.high))))
          spans.add spanChanged(frames[^2], frames[^1], width)
        check writeFilm(path, width, frames).isNone
        let
          file = path.readFile
          played = path.play
        check played.mapIt(it.pixels) == frames  # 4.9.3
        check played.mapIt((it.top, it.height)) == spans  # 11.3.6.2
        check played.allIt(it.hold == (80, 1000))  # 11.3.6.2

        # Each other way to hold same frames gives same file.
        let turned = frames.mapIt(it.flipped(width))
        check writeFilm(path, width, turned, RowFirst.Bottom).isNone
        check path.readFile == file
        check writeFilm(path, width, frames, is_of_numbers = true).isNone
        check path.readFile == file
        check writeFilm(path, width, turned, RowFirst.Bottom, is_of_numbers = true).isNone
        check path.readFile == file


  test "4.9 a film as large as a window keeps each pixel, its last row and column too":
    withFolder folder:
      let path = folder / "film.png"
      var frames = @[Look.Shaded.sample(WIDTH_WINDOW, HEIGHT_WINDOW)]
      for at in [frames[0].high, WIDTH_WINDOW - 1]:
        frames.add frames[^1]
        frames[^1][at] = Rgb(red: not frames[^1][at].red)
      frames.add frames[^1].changed(WIDTH_WINDOW, Change.All)
      for is_of_numbers in [false, true]:
        check writeFilm(path, WIDTH_WINDOW, frames, is_of_numbers = is_of_numbers).isNone
        let played = path.play
        check played.mapIt(it.pixels) == frames  # 4.9.3
        check played.mapIt((it.top, it.height)) == [
          (0, HEIGHT_WINDOW), (HEIGHT_WINDOW - 1, 1), (0, 1), (0, HEIGHT_WINDOW)
        ]  # 11.3.6.2


  test "4.9 a film shows its first row at the top, unless it is told otherwise":
    withFolder folder:
      let path = folder / "film.png"
      proc failureOfFilm(): Option[OSErrorCode] =
        ## Write film of two rows, and leave order of rows out.
        var film = initFilm(path, 1, 2)
        film.add([1'u32, 2], HOLD)
        film.finish
      check failureOfFilm().isNone
      check path.play[0].pixels == @[Rgb(red: 1), Rgb(red: 2)]  # 4.9.3


  test "4.9 a viewer that knows no films shows the first frame":
    withFolder folder:
      let (path, path_picture) = (folder / "film.png", folder / "picture.png")
      for look in Look:
        let first = look.sample(200, 150)
        check writeFilm(path, 200, @[first, first.changed(200, Change.All)]).isNone
        check writePng(path_picture, 200, 150, first.bytes).isNone
        check path.readPicture.parts.filterIt(it.kind notin KINDS_FILM) ==
            path_picture.readPicture.parts  # 4.9



suite "11 Chunk specifications":
  test "11.3.6.1 the film counts its frames, and plays for ever":
    withFolder folder:
      let path = folder / "film.png"
      for count in [1, 2, 300, 600]:  # Past one byte of count, and of sequence of chunks.
        check writeFilm(path, 1, repeat(@[Rgb()], count)).isNone
        let parts = path.readPicture.parts
        check parts[1] ==
            ("acTL", @[0'u8, 0, uint8(count div 256), uint8(count mod 256), 0, 0, 0, 0])  # 11.3.6.1
        check parts.countIt(it.kind == "acTL") == 1  # 5.6, table 7
        check path.play.len == count  # 4.9.2, 11.3.6.1


  test "11.3.6.2 a frame names the rows that it brings, and how long it stands":
    withFolder folder:
      let path = folder / "film.png"
      var frames = @[newSeq[Rgb](259 * 4)]
      frames.add frames[0]
      frames[1][259] = Rgb(blue: 1)
      frames[1][259*3-1] = Rgb(blue: 1)
      check writeFilm(path, 259, frames, hold = initDuration(milliseconds = 300)).isNone
      let controls = path.readPicture.parts.filterIt(it.kind == "fcTL").mapIt(it.data)
      check controls == @[
        @[0'u8, 0, 0, 0, 0, 0, 1, 3, 0, 0, 0, 4, 0, 0, 0, 0, 0, 0, 0, 0, 1, 44, 3, 232, 0, 0],
        @[0'u8, 0, 0, 1, 0, 0, 1, 3, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 44, 3, 232, 0, 0],
      ]  # 11.3.6.2


  test "11.3.6.2 a frame stands for the time that it is given, to the nearest millisecond":
    withFolder folder:
      let path = folder / "film.png"
      for (microseconds, milliseconds) in [
        (10_500, 11), (11_000, 11), (11_499, 11), (11_500, 12), (16_667, 17),
        (65_535_499, 65_535),
      ]:
        let hold = initDuration(microseconds = microseconds)
        check writeFilm(path, 1, @[@[Rgb()]], hold = hold).isNone
        check path.play[0].hold == (milliseconds, 1000)  # 11.3.6.2


  test "11.3.6.3 a later frame that fills several chunks holds each byte once":
    withFolder folder:
      let
        path = folder / "film.png"
        frames = @[Look.Noise.sample(257, 211), Look.Noise.sample(257, 211)]
      check writeFilm(path, 257, frames).isNone
      check path.play.mapIt(it.pixels) == frames  # 11.3.6.3
      let counts = path.readPicture.parts.filterIt(it.kind == "fdAT").mapIt(it.data.len - 4)
      check counts.len > 3 and counts[0..^2].allIt(it == BYTES_CHUNK_MOST)
      check counts[^1] in 1..BYTES_CHUNK_MOST  # 11.3.6.3



suite "Internal: Memory":
  test "a film gives back what it took, whether it ends whole, refused or unfinished":
    when not defined(linux): skip()  # Count of bytes in use is that of glibc.
    else:
      withFolder folder:
        let
          path = folder / "film.png"
          frames = @[Look.Noise.sample(150, 100), Look.Noise.sample(150, 100)]
        proc leave(path: string) =
          ## Begin film, and never finish it.
          var film = initFilm(path, 150, 100)
          film.add(frames[0].bytes, HOLD)
        for path_tried in [path, "/dev/full", folder / "none" / "film.png"]:
          for is_left in [false, true]:
            template turn() =
              ## Leave film or end it, as loop asks.
              if is_left: path_tried.leave else: discard writeFilm(path_tried, 150, frames)
            turn()
            let (bytes_before, files_before) = (bytesInUse(), filesOpen())
            for _ in 1..TURNS_KEPT: turn()
            check bytesInUse() - bytes_before < BYTES_KEPT_MOST
            check filesOpen() == files_before



suite "Internal: Refusal":
  test "a call that drops the outcome does not build":
    # Statement after call makes it one whose value nobody takes, rather than value of block.
    check compiles(block: (var film = initFilm("film.png", 1, 1); discard film.finish; echo 1))
    check not compiles(block: (var film = initFilm("film.png", 1, 1); film.finish; echo 1))


  test "a disk that is full is named, however small the film is":
    when not defined(linux): skip()  # Only Linux has device that is always full.
    else:
      for look in Look:
        for side in [1, 8, 64, 256, 700]:
          for count in 1..3:
            let frames = newSeqWith(count, look.sample(side, side))
            check writeFilm("/dev/full", side, frames) == some(OSErrorCode(ENOSPC))


  test "a disk that refuses at any byte leaves the old file":
    when not defined(linux): skip()  # Limit on size of file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "film.png"
        for look in Look:
          let frames = @[look.sample(150, 100), look.sample(150, 100)]
          check writeFilm(path, 150, frames).isNone
          let whole = int(path.getFileSize)
          var cuts = toSeq(0..60) & toSeq(whole - 8 ..< whole)
          for _ in 1..CUTS: cuts.add rand(0..<whole)
          for cut in cuts:
            path.writeFile "old file"
            bounded(cut, is_lifted = false):
              check writeFilm(path, 150, frames) == some(OSErrorCode(EFBIG))
            check path.readFile == "old file"
            check walkDir(folder).toSeq.len == 1
          bounded(whole, is_lifted = false):
            check writeFilm(path, 150, frames).isNone


  test "a file with a hole takes no place, though the system took each later byte":
    when not defined(linux): skip()  # Limit on size of file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "film.png"
        for look in Look:
          let frames = @[look.sample(150, 100), look.sample(150, 100)]
          for cut in [0, 1, 8, 40, 100]:
            bounded(cut, is_lifted = true):
              check writeFilm(path, 150, frames) == some(OSErrorCode(EFBIG))
            check walkDir(folder).toSeq.len == 0


  test "a path that cannot be written is named, and nothing is made":
    when not defined(linux): skip()  # Numbers of errors are those of Linux here.
    else:
      withFolder folder:
        let frames = @[@[Rgb()]]
        check writeFilm(folder / "none" / "film.png", 1, frames) == some(OSErrorCode(ENOENT))
        check not dirExists(folder / "none")
        check writeFilm(folder, 1, frames) == some(OSErrorCode(EISDIR))


  test "a pipe is refused at the end, since the count of frames stands at the start":
    when not defined(linux): skip()  # Pipe that stands as file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "pipe"
        withPipe path:
          check writeFilm(path, 1, @[@[Rgb()]]) == some(OSErrorCode(ESPIPE))


  test "a film too large for memory is named, and the old file stays":
    withFolder folder:
      let path = folder / "film.png"
      path.writeFile "old file"
      check initFilm(path, SIDE_MOST, SIDE_MOST).finish == some(MEMORY_MISSING)
      check path.readFile == "old file"


  test "a film without size, a frame of other size and a time out of range stop the program":
    withFolder folder:
      let path = folder / "film.png"
      for (width, height) in [(0, 1), (1, 0), (-1, 1), (1, SIDE_MOST + 1), (SIDE_MOST + 1, 1)]:
        expectStop "got `" & $width & "` by `" & $height & "`":
          discard initFilm(path, width, height).finish
      expectStop "no zero byte":
        discard initFilm(folder / "cut.png\0tail", 1, 1).finish
      check walkDir(folder).toSeq.len == 0

      proc refuse() =
        ## Offer frames that do not fit, then one that does, which film then holds alone.
        var film = initFilm(path, 2, 2)
        for count in [0, 2, 3, 5, 12]:
          expectStop "`4` of `uint32`; got `" & $count & "`":
            film.add(newSeq[uint32](count), HOLD)
        for count in [0, 4, 11, 13, 16]:
          expectStop "`12` of `uint8`; got `" & $count & "`":
            film.add(newSeq[uint8](count), HOLD)
        for hold in [
          initDuration(milliseconds = -1), initDuration(), initDuration(microseconds = 10_499),
          initDuration(microseconds = 65_535_500),
          initDuration(days = -300_000_000), initDuration(days = 300_000_000),
            # Microseconds of last two fit no number.
        ]:
          expectStop "`11 .. 65535` ms; got `" & $hold & "`":
            film.add(newSeq[uint32](4), hold)
        film.add(newSeq[uint32](4), HOLD)
        check film.finish.isNone
      refuse()
      check path.play.len == 1


  test "a film without frames stops the program, and leaves no file open":
    withFolder folder:  # Windows removes no folder whose file is open, so it holds this too.
      let path = folder / "film.png"
      when defined(linux):
        let files_before = filesOpen()
      expectStop "one frame or more":
        discard initFilm(path, 1, 1).finish
      when defined(linux): check filesOpen() == files_before


  test "a film that was never begun, or that ended, stops the program and names the call":
    withFolder folder:
      proc refuse() =
        ## Offer frame to film that has no file, before `initFilm` and after `finish`.
        var film: Film
        for _ in 1..2:
          for count in [0, 1]:
            expectStop "begin it with `initFilm`":
              film.add(newSeq[uint32](count), HOLD)
          expectStop "begin it with `initFilm`":
            discard film.move.finish
          film = initFilm(folder / "film.png", 1, 1)
          film.add([0'u32], HOLD)
          check film.move.finish.isNone
      refuse()


  test "the old file stands until the film ends, and after a film that nobody finished":
    withFolder folder:
      let path = folder / "film.png"
      proc leave() =
        ## Begin film that fills buffer of C library, and never finish it.
        var film = initFilm(path, 64, 64)
        for _ in 1..3: film.add(Look.Noise.sample(64, 64).numbers, HOLD)
        check path.readFile == "old file"
        let second = readFile(folder / "glazier_1.part")
        check second[41..44] == "\0\0\0\1"  # 11.3.6.1: 0 is no count, and end is yet to come.
      path.writeFile "old file"
      leave()
      check path.readFile == "old file"
      check walkDir(folder).toSeq.len == 1
