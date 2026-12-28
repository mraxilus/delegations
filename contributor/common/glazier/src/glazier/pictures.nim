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


type RowFirst* {.pure.} = enum  ## Define which row of picture stands first in memory.
  Top,  ## Mark picture as canvas of page holds it.
  Bottom,  ## Mark picture as OpenGL reads window back.

const PIXELS_PIECE = 1024
  ## Bound pixels whose alpha is taken out at once, so piece stays on stack.


func countPerPixel(element: typedesc[uint8 | uint32]): int =
  ## Count elements that one pixel takes: three bytes, or one number.
  when element is uint8: BYTES_PIXEL else: 1


func toLights(pixel: uint32): array[BYTES_PIXEL, uint8] =
  ## Leave alpha out of pixel that holds red in its lowest byte.
  [uint8(pixel and 0xff), uint8(pixel shr 8 and 0xff), uint8(pixel shr 16 and 0xff)]


proc checkPixels[P: uint8 | uint32](pixels: openArray[P]; width, height: int) =
  ## Stop program where pixels do not fill picture, as those with alpha in byte of its own.
  let count = int64(width) * height * P.countPerPixel  # Program of 32 bits counts whole too.
  doAssert pixels.len == count,
    "Picture of `" & $width & "` by `" & $height & "` must hold `" & $count & "` of `" & $P &
    "`; got `" & $pixels.len & "`."


proc packRow[P: uint8 | uint32](writer: var Writer, packer: var Packer, row: openArray[P]) =
  ## Pack one row: its filter, then red, green and blue of each pixel (7.2).
  writer.pack(packer, FILTER)
  when P is uint8: writer.pack(packer, row)
  else:
    # Leave alpha out piece by piece, so row of any width needs no memory of its own.
    var
      piece {.noinit.}: array[PIXELS_PIECE * BYTES_PIXEL, uint8]
      count = 0
    for index, pixel in row:
      for light in pixel.toLights:
        piece[count] = light
        inc count
      if count < piece.len and index < row.high: continue
      writer.pack(packer, piece.toOpenArray(0, count - 1))
      count = 0


when not defined(js):
  proc writePng*[P: uint8 | uint32](
    path: string; width, height: int; pixels: openArray[P]; row_first = RowFirst.Top
  ): Option[OSErrorCode] {.raises: [].} =
    ## Write picture as PNG file at path, and give error of system where file is not whole.
    ##   Pixel is three bytes, i.e. red, green and blue, as OpenGL reads window back.
    ##     Or it is one `uint32`, with red in its lowest byte, then green, blue and alpha.
    ##       Canvas of page holds it so on each machine that browser runs on today.
    ##   Program stops where pixels do not fill picture, or where path holds zero byte.
    ##   Want of memory is error of system too, and file that stood at path then stays.
    ##   File that stood at path is gone from first byte on, also where new one is cut short.
    ##     Cut file stays, since path can name what is not writer's to remove, as device.
    checkPlace(path, width, height)
    checkPixels(pixels, width, height)

    # Take memory of zlib first, so file that stood at path outlives want of it.
    var
      packer: Packer
      writer: Writer
    writer.failure = packer.begin(Chunk.Data)
    if writer.failure.isSome: return writer.failure
    writer.open(path, width, height)

    # Pack rows from top to foot, whichever stands first in memory.
    let stride = width * P.countPerPixel
    for row in 0..<height:
      if writer.failure.isSome: break
      let first = stride * (if row_first == RowFirst.Top: row else: height - 1 - row)
      writer.packRow(packer, pixels.toOpenArray(first, first + stride - 1))
    if writer.failure.isNone: writer.finish(packer)
    packer.drop
    writer.putChunk(Chunk.End, [])
    writer.close
    writer.failure

else:
  proc writePng*[P: uint8 | uint32](
    path: string; width, height: int; pixels: openArray[P]; row_first = RowFirst.Top
  ): Option[OSErrorCode] {.error:
    "Page has no file to write; ask its browser: `canvas.toBlob(take, \"image/png\")`."
  .}
    ## Refuse on page, whose browser packs picture itself.
