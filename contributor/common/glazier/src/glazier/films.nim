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

export pictures.Rgb, pictures.RowFirst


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


  proc calloc(count, size: csize_t): pointer {.header: "<stdlib.h>", importc, sideEffect.}
    ## Take memory that holds zeroes, or give `nil` where system has none.

  proc free(memory: pointer) {.header: "<stdlib.h>", importc, sideEffect.}
    ## Give memory back; `nil` is none.


  type Film* = object  ## Define film under way, from `initFilm` to `finish`.
    ##   Film owns its file and its memory, so it moves and is never copied.
    writer: Writer
    width, height: int
    row_first: RowFirst
    count: uint32  ## Count frames so far.
    kept: ptr UncheckedArray[Rgb]  ## Hold last frame, first row at top.


  proc `=copy`*(target: var Film, source: Film) {.error.}
    ## Refuse second owner of file; pass film as `var`, or give it away with `move`.
    ##   Compiler refuses it in words of its own, and names other use of film.


  proc `=destroy`*(film: Film) =
    ## Give back what film took, where nobody finished it too; its file then stays cut.
    var writer = film.writer
    writer.close
    free(film.kept)


  proc putControl(writer: var Writer, count: uint32) =
    ## Write how many frames film has, and how often it plays (11.3.6.1).
    var control: array[8, uint8]
    control[0..3] = count.toBytes
    control[4..7] = PLAYS.toBytes
    writer.putChunk(Chunk.ControlAnimation, control)


  proc keep[P: Rgb | uint32](kept: var openArray[Rgb], row: openArray[P]): bool =
    ## Take row in place of one kept, and tell whether it differs.
    when P is Rgb:
      let count = row.len * sizeof(Rgb)
      if equalMem(addr kept[0], addr row[0], count): return false
      copyMem(addr kept[0], addr row[0], count)
      true
    else:
      var is_changed = false
      for index, pixel in row:
        let light = pixel.toRgb
        if kept[index] == light: continue
        kept[index] = light
        is_changed = true
      is_changed


  proc initFilm*(
    path: string; width, height: int; row_first = RowFirst.Top
  ): Film {.raises: [].} =
    ## Begin film as PNG file at path, whose frames all have that size and that order of rows.
    ##   `finish` gives error of system, one met here too.
    ##   File that stood at path is gone from here on, unless memory for one frame is missing.
    doAssert width > 0 and height > 0,
      "Film must have size; got `" & $width & "` by `" & $height & "`."
    checkPlace(path, width, height)
    result = Film(width: width, height: height, row_first: row_first)
    result.kept = cast[ptr UncheckedArray[Rgb]](
      calloc(csize_t(width) * csize_t(sizeof(Rgb)), csize_t(height))
    )
    if result.kept.isNil:
      result.writer.failure = some(OSErrorCode(MEMORY_ABSENT))
      return
    result.writer.open(path, width, height)
    result.writer.putControl(FRAMES_UNFINISHED)


  proc add*[P: Rgb | uint32](
    film: var Film; pixels: openArray[P]; hold: Duration
  ) {.raises: [].} =
    ## Write next frame of film, which stands for that time, told to nearest millisecond.
    ##   Time is 11 ms at least, since browser shows shorter frame for 100 ms.
    ##   Pixel of `uint32` holds red in its lowest byte, as `writePng` takes it.
    ##   Frame equal to one before it costs one row, so caller need not look for such frames.
    ##   Nothing is written once system refused some byte, and `finish` then says so.
    ##   Work grows with size of frame, and packing with rows that changed; only zlib allocates.
    doAssert pixels.len == film.width * film.height,
      "Frame must have size of film; got `" & $pixels.len & "` pixels for `" & $film.width &
      "` by `" & $film.height & "`."
    let units = (hold.inMicroseconds + 500) div 1000
    doAssert units in HOLDS,
      "Frame must stand for `" & $HOLDS & "` ms; got `" & $hold & "`."
    if film.writer.failure.isSome: return

    # Keep frame, and find first and last row that differ from frame before.
    var (top, foot) = (film.height, -1)
    for row in 0..<film.height:
      let
        source = if film.row_first == RowFirst.Top: row else: film.height - 1 - row
        (first, first_kept) = (source * film.width, row * film.width)
      if not keep(
        film.kept.toOpenArray(first_kept, first_kept + film.width - 1),
        pixels.toOpenArray(first, first + film.width - 1),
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
    film.writer.failure = packer.begin(if film.count == 0: Chunk.Data else: Chunk.DataFrame)
    film.writer.putChunk(Chunk.ControlFrame, control)
    for row in top..foot:
      if film.writer.failure.isSome: break
      let first = row * film.width
      film.writer.packRow(packer, film.kept.toOpenArray(first, first + film.width - 1))
    if film.writer.failure.isNone: film.writer.finish(packer)
    packer.drop
    inc film.count


  proc finish*(film: sink Film): Option[OSErrorCode] {.raises: [].} =
    ## End film, and give error of system where file is not whole.
    ##   Film is gone afterwards, so build refuses `add` that follows.
    var film = film
    doAssert film.count > 0 or film.writer.failure.isSome, "Film must hold one frame or more."
    film.writer.putChunk(Chunk.End, [])
    film.writer.rewind
    film.writer.putControl(film.count)
    film.writer.close
    film.writer.failure

else:
  const REFUSAL =
    "Page has no file to write; record its canvas: `new MediaRecorder(canvas.captureStream())`."
    ## Name what records film on page, whose browser packs it itself.

  type Film* = object  ## Define film that no page begins.

  proc initFilm*(
    path: string; width, height: int; row_first = RowFirst.Top
  ): Film {.error: REFUSAL.}
    ## Refuse on page.

  proc add*[P: Rgb | uint32](
    film: var Film; pixels: openArray[P]; hold: Duration
  ) {.error: REFUSAL.}
    ## Refuse on page.

  proc finish*(film: sink Film): Option[OSErrorCode] {.error: REFUSAL.}
    ## Refuse on page.
