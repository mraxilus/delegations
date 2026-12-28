## Write picture as file that each viewer opens, i.e. as PNG.
##   Authority is Portable Network Graphics Specification, Third Edition (W3C, 24 June 2025).
##     Suite is named after its chapters, and table in `chunks.nim` maps names to its sections.
##   Writer makes one form of those that authority allows: 8 bits for each light, and no alpha.
##   Pixels go through zlib in stream, so writer holds no copy of picture (`chunks.nim`).
##   Picture is opaque, as window is: alpha of pixel is left out.
##   Picture names no colour space, as that of Chromium's canvas names none.
##     Cost: viewer that manages colours takes it for its own, where browser takes sRGB.
##
##   Page has encoder in its browser, so `writePng` fails its build there, and names that one.
##     Both files hold same pixels, and other bytes.

{.experimental: "strictFuncs".}

import std/[options, oserrors]

import ./chunks


type  #  Define what picture is made of.
  Rgb* = object  ## Define pixel of three bytes, as OpenGL reads window back.
    red*, green*, blue*: uint8

  RowFirst* {.pure.} = enum  ## Define which row of picture stands first in memory.
    Top,  ## Mark picture as canvas of page holds it.
    Bottom,  ## Mark picture as OpenGL reads window back.


const PIXELS_PIECE = 1024
  ## Bound pixels whose alpha is taken out at once, so piece stays on stack.

static:
  doAssert sizeof(Rgb) == BYTES_LIGHT, "Pixel must take 3 bytes; got `" & $sizeof(Rgb) & "`."


func toRgb(pixel: uint32): Rgb =
  ## Leave alpha out of pixel that holds red in its lowest byte.
  Rgb(
    red: uint8(pixel and 0xff), green: uint8(pixel shr 8 and 0xff),
    blue: uint8(pixel shr 16 and 0xff),
  )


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
      piece[count] = pixel.toRgb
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
    let height = pixels.len div width
    checkPlace(path, width, height)

    # Take memory of zlib first, so file that stood at path outlives want of it.
    var
      packer: Packer
      writer: Writer
    writer.failure = packer.begin(Chunk.Data)
    if writer.failure.isSome: return writer.failure
    writer.open(path, width, height)

    # Pack rows from top to foot, whichever stands first in memory.
    for row in 0..<height:
      if writer.failure.isSome: break
      let first = width * (if row_first == RowFirst.Top: row else: height - 1 - row)
      writer.packRow(packer, pixels.toOpenArray(first, first + width - 1))
    if writer.failure.isNone: writer.finish(packer)
    packer.drop
    writer.putChunk(Chunk.End, [])
    writer.close
    writer.failure

else:
  proc writePng*[P: Rgb | uint32](
    path: string; width: int; pixels: openArray[P]; row_first = RowFirst.Top
  ): Option[OSErrorCode] {.error:
    "Page has no file to write; ask its browser: `canvas.toBlob(take, \"image/png\")`."
  .}
    ## Refuse on page, whose browser packs picture itself.
