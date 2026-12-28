## Write film as file that browser plays, i.e. as animated PNG.
##   Authority is Portable Network Graphics Specification, Third Edition (W3C, 24 June 2025).
##     It gives films in 4.9 and 11.3.6, and table in `chunks.nim` maps names to its sections.
##   Film keeps each colour, and first frame is picture to viewer that knows no films.
##     Rejected: GIF, whose frame holds 256 colours at most (PROVENANCE.md, Films).
##       Fixed ones turn dark grey of window into navy blue.
##       Ones fitted to each frame look right, and need two more algorithms here.
##     Cost: file is up to third larger, and place that takes GIF alone takes no such film.
##   Frames go to file one by one, so film of any length takes memory of one.
##     Each frame after first holds only rows from first to last that changed.
##       Rejected: box around change, 2% smaller and no faster on same film.
##     Cost: count of frames stands at start of file, so writer goes back there at end.
##       Pipe takes no such step, so film in pipe is refused at its end.
##
##   Page has recorder in its browser, so `initFilm` fails its build there, and names that one.
##     Its file is video, whose frames are near to picture and not equal.

{.experimental: "strictFuncs".}

import std/[options, oserrors, times]

import ./pictures {.all.}

when not defined(js):
  import ./chunks

export pictures.RowFirst


when not defined(js):
  const  #  Fix form of film.
    PLAYS = 0'u32  ## Play film for ever (11.3.6.1).
    UNITS_SECOND = 1000'u16  ## Count parts of second that time of frame is told in (11.3.6.2).
    HOLDS = 11'i64..int64(high(uint16))
      ## Bound time of frame, in milliseconds.
      ##   Authority allows 0, and lets viewer show such frame for longer.
      ##     Chromium shows frame of 10 ms or less for 100 ms, so film would play far too slowly.
      ##     Cost: film shows 90 frames in second at most, and its caller leaves others out.
    FRAMES_UNFINISHED = 1'u32
      ## Name count of frames until film is finished, where authority allows no 0 (11.3.6.1).


  type Film* = object  ## Define film under way, from `initFilm` to `finish`.
    ##   Film owns its file and its memory, so it moves and is never copied.
    writer: Writer
    width, height: int  ## Hold size, which is 0 where film was never begun or moved away.
    row_first: RowFirst
    count: uint32  ## Count frames so far.
    kept: ptr UncheckedArray[uint8]  ## Hold last frame in bytes, first row at top.


  proc calloc(count, size: csize_t): pointer {.header: "<stdlib.h>", importc, sideEffect.}
    ## Take memory that holds zeroes, or give `nil` where system has none.

  proc free(memory: pointer) {.header: "<stdlib.h>", importc, sideEffect.}
    ## Give memory back; `nil` is none.


  proc `=copy`*(target: var Film, source: Film) {.error.}
    ## Refuse second owner of file; pass film as `var`, or give it away with `move`.
    ##   Compiler refuses it in words of its own, and names other use of film.


  proc `=destroy`*(film: Film) =
    ## Give back what film took, where nobody finished it too; path then keeps what stood there.
    `=destroy`(film.writer)
    free(film.kept)


  proc checkBegun(film: Film) =
    ## Stop program where film has no file, since nobody began it or it was moved away.
    doAssert film.width > 0, "Film must be under way; begin it with `initFilm`."


  proc putControl(writer: var Writer, count: uint32) =
    ## Write how many frames film has, and how often it plays (11.3.6.1).
    var control: array[8, uint8]
    control[0..3] = count.toBytes
    control[4..7] = PLAYS.toBytes
    writer.putChunk(Chunk.ControlAnimation, control)


  proc keep[P: uint8 | uint32](kept: var openArray[uint8], row: openArray[P]): bool =
    ## Take row in place of one kept, and tell whether it differs.
    when P is uint8:
      if equalMem(addr kept[0], addr row[0], row.len): return false
      copyMem(addr kept[0], addr row[0], row.len)
      true
    else:
      var
        apart = 0'u8  # Gather each bit that differs, so loop holds no branch.
        at = 0
      for pixel in row:
        for light in pixel.toLights:
          apart = apart or (kept[at] xor light)
          kept[at] = light
          inc at
      apart != 0


  proc initFilm*(
    path: string; width, height: int; row_first = RowFirst.Top
  ): Film {.raises: [].} =
    ## Begin film as PNG file at path, whose frames all have that size and that order of rows.
    ##   `finish` gives error of system, one met here too.
    ##   File that stood at path stands until `finish`.
    checkPlace(path, width, height)
    result = Film(width: width, height: height, row_first: row_first)
    result.kept = cast[ptr UncheckedArray[uint8]](
      calloc(csize_t(width) * csize_t(BYTES_PIXEL), csize_t(height))
    )
    if result.kept.isNil:
      result.writer.fail(OSErrorCode(MEMORY_ABSENT))
      return
    result.writer.open(path, width, height)
    result.writer.putControl(FRAMES_UNFINISHED)


  proc add*[P: uint8 | uint32](
    film: var Film; pixels: openArray[P]; hold: Duration
  ) {.raises: [].} =
    ## Write next frame of film, which stands for that time, told to nearest millisecond.
    ##   Pixels are those that `writePng` takes.
    ##   Frame equal to one before it adds one row to file, so caller need not look for such frames.
    ##   Nothing is written once system refused some byte, and `finish` then says so.
    ##   Program stops where frame has other size than film, as after its window grew.
    ##   Program stops where time is outside 11 to 65,535 ms.
    ##     Browser shows shorter frame for 100 ms, and file has no room for longer time.
    ##   Work grows with size of frame, and packing with rows that changed; only zlib allocates.
    film.checkBegun
    checkPixels(pixels, film.width, film.height)
    let
      hold_near = hold.clamp(DurationZero, initDuration(minutes = 2))  # Any time fits number so.
      units = (hold_near.inMicroseconds + 500) div 1000
    doAssert units in HOLDS,
      "Frame must stand for `" & $HOLDS & "` ms; got `" & $hold & "`."
    if film.writer.failure.isSome: return

    # Keep frame, and find first and last row that differ from frame before.
    let (stride, stride_kept) = (film.width * P.countPerPixel, film.width * BYTES_PIXEL)
    var (top, foot) = (film.height, -1)
    for row in 0..<film.height:
      let
        source = if film.row_first == RowFirst.Top: row else: film.height - 1 - row
        (first, first_kept) = (source * stride, row * stride_kept)
      if not keep(
        film.kept.toOpenArray(first_kept, first_kept + stride_kept - 1),
        pixels.toOpenArray(first, first + stride - 1),
      ): continue
      top = min(top, row)
      foot = row

    # Film opens with whole frame, and each frame needs one row at least (11.3.6.2).
    if film.count == 0: (top, foot) = (0, film.height - 1)
    elif foot < 0: (top, foot) = (0, 0)

    # Say where rows stand, and for how long.
    var control: array[22, uint8]
      # Column stays 0, and so do last two: rows replace those before, and then stay.
    control[0..3] = uint32(film.width).toBytes
    control[4..7] = uint32(foot - top + 1).toBytes
    control[12..15] = uint32(top).toBytes
    control[16..17] = uint16(units).toBytes
    control[18..19] = UNITS_SECOND.toBytes

    # Pack rows, first frame as picture that viewer of pictures shows.
    var packer: Packer
    let failure = packer.begin(if film.count == 0: Chunk.Data else: Chunk.DataFrame)
    if failure.isSome:
      film.writer.fail(failure.get)
      return
    film.writer.putChunk(Chunk.ControlFrame, control)
    for row in top..foot:
      if film.writer.failure.isSome: break
      let first = row * stride_kept
      film.writer.packRow(packer, film.kept.toOpenArray(first, first + stride_kept - 1))
    if film.writer.failure.isNone: film.writer.finish(packer)
    packer.drop
    inc film.count


  proc finish*(film: sink Film): Option[OSErrorCode] {.raises: [].} =
    ## Put film at its path, and give error of system where it does not stand there whole.
    ##   Path then keeps file that stood there, as `finish` of `saves.nim` says.
    ##   Program stops where film holds no frame.
    ##   Film is gone afterwards, so build refuses `add` that follows in routine that owns film.
    ##     Film that is global, `var` parameter or part of closure needs `film.move.finish`.
    ##       Program then stops at `add` that follows.
    film.checkBegun
    var film = film
    if film.writer.failure.isSome: return film.writer.failure
    if film.count == 0: film.writer.drop  # Stop of program runs no `=destroy` here.
    doAssert film.count > 0, "Film must hold one frame or more."
    film.writer.putChunk(Chunk.End, [])
    film.writer.rewind
    film.writer.putControl(film.count)
    film.writer.finish

else:
  const REFUSAL =
    "Page has no file to write; record its canvas: `new MediaRecorder(canvas.captureStream())`."
    ## Name what records film on page, whose browser packs it itself.

  type Film* = object  ## Define film that no page begins.

  proc initFilm*(
    path: string; width, height: int; row_first = RowFirst.Top
  ): Film {.error: REFUSAL.}
    ## Refuse on page.

  proc add*[P: uint8 | uint32](
    film: var Film; pixels: openArray[P]; hold: Duration
  ) {.error: REFUSAL.}
    ## Refuse on page.

  proc finish*(film: sink Film): Option[OSErrorCode] {.error: REFUSAL.}
    ## Refuse on page.
