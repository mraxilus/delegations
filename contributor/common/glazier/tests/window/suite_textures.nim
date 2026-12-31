## Hold picture of plain pixels in window: each pixel that is read back, and what drawing leaves.
##   `tools/window.nim` runs suite on screen of each scale, as it runs `suite_window.nim`.
##   Reference of squares counts in whole numbers here, on processor.
##   Pictures of page come from Chromium (`tests/suites/canvases_page.nim`).
##   Not covered: real card, whose smoothing can round otherwise than Mesa's does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, math, options, os, strutils, unittest]

import ../../src/glazier
import ../../src/glazier/[extents, opengl, sdl3]
import ../suites/canvases_page


const  #  Fix window and ground under its pictures.
  TITLE = "Glazier under test"
  GROUND = 0xFF_604020'u32  ## Hold colour of ground, with red in its lowest byte.
  NEVER = 0x0200'u32  ## Name test of depth that nothing passes, i.e. `GL_NEVER`.
  LIGHT_APART_MOST = 1
    ## Bound how far smoothed light stands from that of page, of 255.
    ##   Page and Mesa cut place between two pixels to 256ths, and round each by its own way.

let SCALE = getEnv("GLAZIER_SCALE", "1").parseFloat  ## Hold scale of screen, as driver set it.


when not defined(windows):
  # Count rooms that card gives, by routine that linker takes before that of library.
  {.passC: "-D_GNU_SOURCE".}
  let NEXT {.header: "<dlfcn.h>", importc: "RTLD_NEXT".}: pointer
    ## Name each library after this program, where search for routine begins.

  var ROOMS_GIVEN = 0  ## Count them; global, since OpenGL calls with no room for it.

  type Unwritten {.nodecl, importc: "const void*".} = pointer
    ## Define pointer that routine only reads through, as header spells it.

  proc symbolOf(library: pointer, name: cstring): pointer {.header: "<dlfcn.h>", importc: "dlsym".}
    ## Find routine that library after this program holds under name.


  proc giveRoom(
    target: uint32;
    level, form: int32;
    width, height: int32;
    border: int32;
    format, kind: uint32;
    pixels: Unwritten
  ) {.cdecl, exportc: "glTexImage2D".} =
    ## Count room, then have OpenGL give it.
    inc ROOMS_GIVEN
    let own = NEXT.symbolOf("glTexImage2D")
    cast[proc (
      target: uint32; level, form: int32; width, height: int32; border: int32;
      format, kind: uint32; pixels: Unwritten
    ) {.cdecl.}](own)(target, level, form, width, height, border, format, kind, pixels)


func noise(count: int): seq[uint32] =
  ## Give picture of this many pixels, none like its neighbour, as that of page has them.
  for k in 1..count: result.add uint32(k) * 2654435761'u32 shr 8

func opaque(pixel: uint32): uint32 = pixel or 0xFF000000'u32
  ## Give pixel without its alpha, as window holds it.


proc open(): Window =
  ## Open window with its ground, and stop where system gives none.
  var opened = openWindow(TITLE, (640, 400))
  doAssert opened.isSome, "Window must open; got `" & failure() & "`."
  result = move opened.get
  clearColor(0x20 / 255, 0x40 / 255, 0x60 / 255, 1)
  let drawn = result.sizeDrawn
  viewport(0, 0, int32(drawn.width), int32(drawn.height))
  clear(COLOR_BUFFER_BIT)


proc readBack(window: Window): seq[uint32] =
  ## Read whole window, first row at top.
  let (width, height) = window.sizeDrawn
  var rows = newSeq[uint32](width * height)
  readPixels(0, 0, int32(width), int32(height), RGBA, UNSIGNED_BYTE, addr rows[0])
  for row in countdown(height - 1, 0): result.add rows[row*width..<(row+1)*width]


proc toLaid(frame: Frame): FrameLaid =
  ## Give box of layout that takes these pixels of screen.
  (
    float(frame.x) / SCALE, float(frame.y) / SCALE,
    float(frame.width) / SCALE, float(frame.height) / SCALE,
  )


func countApart(
  got: seq[uint32], width: int, frame: Frame, pixels: openArray[uint32] = []
): tuple[inside, outside: int] =
  ## Count pixels of box that part from these, and those around it that lost their ground.
  ##   Box is not looked into where no pixels are given.
  for i, pixel in got:
    let (x, y) = (i mod width - frame.x, i div width - frame.y)
    if x in 0..<frame.width and y in 0..<frame.height:
      if len(pixels) > 0 and pixel != pixels[frame.width*y+x].opaque: inc result.inside
    elif pixel != GROUND: inc result.outside


proc hold() =
  ## Run suite inside routine, so each window closes at end of its test.
  privateAccess(Texture)  # Tests set what OpenGL draws with, and ask card for names.



  suite "Internal: Textures":
    test "each pixel stands as it was given, where one of the screen shows one of the picture":
      for is_smooth in [true, false]:
        let window = open()
        var picture = initTexture(is_smooth)
        let (pixels, frame) = (noise(200 * 90), (30, 47, 200, 90))
        picture.fill(200, 90, pixels)
        window.draw(picture, frame.toLaid)
        check window.readBack.countApart(window.sizeDrawn.width, frame, pixels) == (0, 0)


    test "a picture of squares takes the pixel under each middle, and the lower one of two":
      for (width, height, frame) in [
        (37, 23, (9, 11, 74, 46)), (37, 23, (0, 0, 111, 69)), (37, 23, (13, 5, 200, 131)),
        (37, 23, (20, 30, 18, 12)), (37, 23, (-40, -31, 222, 138)), (37, 23, (590, 380, 74, 46)),
        (16384, 2, (-32000, 9, 32767, 40)),  # Largest that shader counts through.
      ]:
        let
          pixels = noise(width * height)
          window = open()
        var picture = initTexture(is_smooth = false)
        picture.fill(width, height, pixels)
        window.draw(picture, frame.toLaid)
        func under(at, size, size_drawn: int): int = ((2 * at + 1) * size - 1) div (2 * size_drawn)
          ## Find pixel of picture under middle of screen's; tie goes to lower one.
        var squares: seq[uint32]
        for y in 0..<frame[3]:
          for x in 0..<frame[2]:
            squares.add pixels[width*y.under(height, frame[3])+x.under(width, frame[2])]
        check window.readBack.countApart(window.sizeDrawn.width, frame, squares) == (0, 0)


    test "a picture stands and is smoothed as the canvas of a page is":
      for one in CANVASES_PAGE:
        let window = open()
        var picture = initTexture(one.is_smooth)
        let (width_picture, height_picture) = one.extent
        picture.fill(width_picture, height_picture, noise(width_picture * height_picture))
        window.draw(picture, if one.scale == SCALE: one.frame else: one.drawn.toLaid)
        let (got, width) = (window.readBack, window.sizeDrawn.width)
        var count = 0
        for word in one.lights.splitWhitespace:
          let
            x = one.drawn.x + count mod one.drawn.width
            y = one.drawn.y + count div one.drawn.width
            (light, light_page) = (got[y*width+x], fromHex[uint32](word))
          for (shift, shift_page) in [(0, 16), (8, 8), (16, 0)]:
            let apart = int(light shr shift and 0xFF) - int(light_page shr shift_page and 0xFF)
            check abs(apart) <= (if one.is_smooth: LIGHT_APART_MOST else: 0)
          inc count
        check count == one.drawn.width * one.drawn.height
        # Nothing stands around box, so box itself ends where that of page does.
        check got.countApart(width, one.drawn).outside == 0


    test "a texture draws nothing before its first picture, nor into a box with no size":
      let window = open()
      var picture = initTexture()
      window.draw(picture, (0.0, 0.0, 100.0, 100.0))
      picture.fill(2, 2, noise(4))
      for frame in [(10.0, 10.0, 0.0, 50.0), (10.0, 10.0, 50.0, 0.0), (10.0, 10.0, -5.0, 50.0)]:
        window.draw(picture, frame)
      check window.readBack.countApart(window.sizeDrawn.width, (0, 0, 0, 0)).outside == 0


    test "a new picture takes the place of the old one, and new room only where its size is new":
      let window = open()
      var picture = initTexture()
      when not defined(windows): ROOMS_GIVEN = 0
      for (width, height, rooms) in [(40, 30, 1), (40, 30, 1), (30, 40, 2), (30, 40, 2)]:
        var pixels = noise(width * height)
        for pixel in pixels.mitems: pixel = pixel xor uint32(rooms * 0x112233 + width)
        picture.fill(width, height, pixels)
        clear(COLOR_BUFFER_BIT)
        let frame = (5, 6, width, height)
        window.draw(picture, frame.toLaid)
        check window.readBack.countApart(window.sizeDrawn.width, frame, pixels) == (0, 0)
        when not defined(windows): check ROOMS_GIVEN == rooms


    test "each setting of OpenGL that a program made stays, and keeps no picture from its box":
      const names = [
        ACTIVE_TEXTURE, CURRENT_PROGRAM, PIXEL_UNPACK_BUFFER_BINDING, SAMPLER_BINDING,
        TEXTURE_BINDING_2D, UNPACK_ROW_LENGTH, UNPACK_SKIP_PIXELS, UNPACK_SKIP_ROWS,
        VERTEX_ARRAY_BINDING,
      ]
      const capabilities = [BLEND, CULL_FACE, DEPTH_TEST, STENCIL_TEST]
      proc readAll(): seq[int32] =
        ## Read each setting, at first unit of textures and at current one.
        var unit: Int
        getIntegerv(ACTIVE_TEXTURE, addr unit)
        for at in [Enum(unit), TEXTURE0]:
          activeTexture(at)
          for name in names:
            var value: Int
            getIntegerv(name, addr value)
            if name != ACTIVE_TEXTURE or at == Enum(unit): result.add value
        activeTexture(Enum(unit))
        for capability in capabilities: result.add Int(isEnabled(capability))
        var port: array[4, Int]
        getIntegerv(VIEWPORT, addr port[0])
        result.add port

      # TODO: Describe stage's purpose.
      let window = open()
      var (picture, other) = (initTexture(), initTexture())
      other.fill(3, 3, noise(9))

      # Set what would shear picture, hide it, or colour it.
      var buffer, sampler: Uint
      genBuffers(1, addr buffer)
      cast[proc (count: Sizei, samplers: ptr Uint) {.stdcall.}](glGetProcAddress("glGenSamplers"))(
        1, addr sampler
      )
      bindBuffer(PIXEL_UNPACK_BUFFER, buffer)
      bufferData(PIXEL_UNPACK_BUFFER, 64, nil, STATIC_DRAW)
      pixelStorei(UNPACK_ROW_LENGTH, 70)
      pixelStorei(UNPACK_SKIP_PIXELS, 2)
      pixelStorei(UNPACK_SKIP_ROWS, 1)
      for unit in [TEXTURE0 + 3, TEXTURE0]:  # First unit stays current at end of neither way.
        activeTexture(unit)
        bindTexture(TEXTURE_2D, other.texture)
        bindSampler(unit - TEXTURE0, sampler)
      activeTexture(TEXTURE0 + 3)
      useProgram(other.program)
      bindVertexArray(other.vertices)
      viewport(3, 4, 50, 60)
      for capability in capabilities: enable(capability)
      depthFunc(NEVER)
      blendFunc(0, 0)  # That is `GL_ZERO` twice, so all that is drawn turns black.

      # TODO: Describe stage's purpose.
      let
        (before, pixels, frame) = (readAll(), noise(61 * 41), (70, 80, 122, 82))
        third = initTexture()
      check readAll() == before
      picture.fill(61, 41, pixels)
      check readAll() == before
      picture.fill(61, 41, pixels)  # Same size goes other way.
      check readAll() == before
      window.draw(picture, frame.toLaid)
      check readAll() == before
      let got = window.readBack
      check got.countApart(window.sizeDrawn.width, frame).outside == 0

      # Same picture in program that set nothing shows same light.
      let plain = open()
      var again = initTexture()
      again.fill(61, 41, pixels)
      plain.draw(again, frame.toLaid)
      check plain.readBack == got


    test "a texture gives its room back, and never that of a later window":
      let window = open()
      var name: Uint
      proc isTexture(name: Uint): bool =
        ## Tell whether card knows texture of this name.
        cast[proc (name: Uint): Boolean {.stdcall.}](glGetProcAddress("glIsTexture"))(name) != FALSE
      block:
        var picture = initTexture()
        name = picture.texture
        check name.isTexture
      check not name.isTexture


    test "a texture that outlives its window is refused, and takes nothing of the next one":
      proc outlive(): Texture =
        ## Give texture whose window closes here.
        let window = open()
        result = initTexture()
        result.fill(2, 2, noise(4))
        window.draw(result, (0.0, 0.0, 4.0, 4.0))
      let frame = (5, 6, 20, 20)
      var old = outlive()
      expect AssertionDefect: old.fill(2, 2, noise(4))
      let window = open()
      expect AssertionDefect: window.draw(old, frame.toLaid)
      var picture = initTexture()
      picture.fill(20, 20, noise(400))
      block: discard move old  # Old one has same names on card as this one.
      window.draw(picture, frame.toLaid)
      check window.readBack.countApart(window.sizeDrawn.width, frame, noise(400)) == (0, 0)


    test "a texture before any window, a picture that lacks pixels, and a box past all are refused":
      expect AssertionDefect: discard initTexture()
      let window = open()
      var picture = initTexture()
      for (width, height, count) in [(3, 2, 5), (3, 2, 7), (0, 5, 0), (-2, -2, 4)]:
        expect AssertionDefect: picture.fill(width, height, noise(count))
      expect AssertionDefect: picture.fill(1_000_000, 1, noise(1_000_000))
      picture.fill(2, 2, noise(4))
      for edge in [NaN, Inf, -40_000.0]:
        expect AssertionDefect: window.draw(picture, (edge, 0.0, 4.0, 4.0))
        expect AssertionDefect: window.draw(picture, (0.0, 0.0, 4.0, edge))


hold()
