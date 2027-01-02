## Hold picture of plain pixels in window: each pixel that is read back, and what drawing leaves.
##   `tools/window.nim` runs suite on screen of each scale, as it runs `suite_window.nim`.
##   Reference of squares counts in whole numbers here, on processor.
##   Pictures of page come from Chromium (`tests/suites/canvases_page.nim`).
##   Not covered: real card, whose smoothing can round otherwise than Mesa's does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, strutils, unittest]

import ../../src/glazier
import ../../src/glazier/[extents, opengl, sdl3]
import ../suites/canvases_page
import ./canvases

privateAccess(Texture)  # Tests set what OpenGL draws with, and ask card for names.


const  #  Bound how far window stands from page.
  LIGHT_APART_MOST = 1
    ## Bound how far smoothed light stands from that of page, of 255.
    ##   Page and Mesa cut place between two pixels to 256ths, and round each by its own way.


proc hold() =
  ## Run suite inside routine, so each window closes at end of its test.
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
        (36, 22, (9, 11, 54, 33)), (36, 22, (31, 41, 18, 11)),  # Every third one is tie, or each.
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
      # Program has nothing on first, but for blending of first buffer alone, and then all.
      for is_spoiled in [false, true]:
        let window = open()
        var
          (picture, other) = (initTexture(), initTexture())
          (canvas, resolved) = (window.openCanvas(samples = 4), window.openCanvas(samples = 0))
        other.fill(3, 3, noise(9))
        bindFramebuffer(FRAMEBUFFER, canvas)
        if is_spoiled: other.spoil
        else: addressed("glEnablei", proc (capability: Enum, buffer: Uint) {.stdcall.})(BLEND, 0)

        # Read settings around each call that could move them.
        let
          (before, pixels, frame) = (settings(), noise(61 * 41), (70, 80, 122, 82))
          third = initTexture()
        check settings() == before
        picture.fill(61, 41, pixels)
        check settings() == before
        picture.fill(61, 41, pixels)  # Same size goes other way.
        check settings() == before
        window.draw(picture, frame.toLaid)
        check settings() == before

        # Take samples of canvas together, and hold picture against that of plain window.
        for capability in CAPABILITIES: disable(capability)
        bindFramebuffer(READ_FRAMEBUFFER, canvas)
        bindFramebuffer(DRAW_FRAMEBUFFER, resolved)
        let (width, height) = (Int(window.sizeDrawn.width), Int(window.sizeDrawn.height))
        blitFramebuffer(0, 0, width, height, 0, 0, width, height, COLOR_BUFFER_BIT, NEAREST)
        bindFramebuffer(READ_FRAMEBUFFER, resolved)
        let got = window.readBack
        check got.countApart(int(width), frame).outside == 0
        let plain = open()
        var again = initTexture()
        again.fill(61, 41, pixels)
        plain.draw(again, frame.toLaid)
        let is_same = plain.readBack == got  # Named, since failed check prints both sides.
        check is_same


    test "a scissor of the program cuts the picture":
      let window = open()
      var picture = initTexture()
      let pixels = noise(80 * 60)
      picture.fill(80, 60, pixels)
      enable(SCISSOR_TEST)
      let height = Int(window.sizeDrawn.height)
      addressed("glScissor", proc (x, y: Int; width, height: Sizei) {.stdcall.})(
        20, height - 50, 40, 30
      )
      window.draw(picture, (10, 10, 80, 60).toLaid)
      disable(SCISSOR_TEST)
      var seen: seq[uint32]
      for y in 10..<40:
        for x in 10..<50: seen.add pixels[80*y+x]
      check window.readBack.countApart(window.sizeDrawn.width, (20, 20, 40, 30), seen) == (0, 0)


    test "a picture stands right once its window has another size":
      let window = open()
      var picture = initTexture()
      let pixels = noise(80 * 60)
      picture.fill(80, 60, pixels)
      for size in [(500, 300), (610, 390)]:
        window.resize(size)
        let drawn = window.sizeDrawn
        viewport(0, 0, Sizei(drawn.width), Sizei(drawn.height))
        clear(COLOR_BUFFER_BIT)
        window.draw(picture, (10, 10, 80, 60).toLaid)
        check window.readBack.countApart(drawn.width, (10, 10, 80, 60), pixels) == (0, 0)


    test "a picture is smoothed unless the program says otherwise":
      var seen: array[3, seq[uint32]]
      for i in 0..2:
        let window = open()
        var picture = (if i == 0: initTexture() else: initTexture(is_smooth = i == 1))
        picture.fill(5, 3, noise(15))
        window.draw(picture, (10, 10, 80, 60).toLaid)
        seen[i] = window.readBack
      let is_smoothed = seen[0] == seen[1] and seen[0] != seen[2]
      check is_smoothed


    test "a texture gives its room back, and never that of a later window":
      let window = open()
      var
        names: array[3, Uint]
        shaders: array[2, Uint]
      proc held(asking: cstring, name: Uint): bool =
        ## Tell whether card still knows name, by call that asks for its kind.
        addressed(asking, proc (name: Uint): Boolean {.stdcall.})(name) != FALSE
      block:
        var picture = initTexture()
        picture.fill(2, 2, noise(4))
        window.draw(picture, (0.0, 0.0, 9.0, 9.0))  # Card knows some names from first use on.
        names = [picture.texture, picture.vertices, picture.program]
        addressed(
          "glGetAttachedShaders",
          proc (program: Uint, most: Sizei, count: ptr Sizei, shaders: ptr Uint) {.stdcall.}
        )(picture.program, 2, nil, addr shaders[0])
        check held("glIsTexture", names[0]) and held("glIsVertexArray", names[1])
        check held("glIsProgram", names[2])
        for shader in shaders: check held("glIsShader", shader)
      check not held("glIsTexture", names[0]) and not held("glIsVertexArray", names[1])
      check not held("glIsProgram", names[2])
      for shader in shaders: check not held("glIsShader", shader)


    test "a texture is refused by a window that it does not belong to":
      let first = open()
      var picture = initTexture()
      picture.fill(2, 2, noise(4))
      let second = open()
      check "Texture must belong" in refusal(second.draw(picture, (0.0, 0.0, 9.0, 9.0)))
      check "Texture must belong" in refusal(first.draw(picture, (0.0, 0.0, 9.0, 9.0)))
      var other = initTexture()
      other.fill(2, 2, noise(4))
      check "Texture must belong" in refusal(first.draw(other, (0.0, 0.0, 9.0, 9.0)))


    test "a texture that outlives its window is refused, and takes nothing of the next one":
      proc outlive(): Texture =
        ## Give texture whose window closes here.
        let window = open()
        result = initTexture()
        result.fill(2, 2, noise(4))
        window.draw(result, (0.0, 0.0, 4.0, 4.0))
      let frame = (5, 6, 20, 20)
      var old = outlive()
      check "Texture must belong" in refusal(old.fill(2, 2, noise(4)))
      let window = open()
      check "Texture must belong" in refusal(window.draw(old, frame.toLaid))
      var picture = initTexture()
      picture.fill(20, 20, noise(400))
      block: discard move old  # Old one has same names on card as this one.
      window.draw(picture, frame.toLaid)
      check window.readBack.countApart(window.sizeDrawn.width, frame, noise(400)) == (0, 0)


    test "a texture before any window, a picture that lacks pixels, and a box past all are refused":
      check "Window must stand open" in refusal((discard initTexture()))
      let window = open()
      var picture = initTexture()
      for (width, height, count) in [(3, 2, 5), (3, 2, 7), (0, 5, 0), (-2, -2, 4)]:
        check "one number for each pixel" in refusal(picture.fill(width, height, noise(count)))
      check "at most on this card" in refusal(picture.fill(1_000_000, 1, noise(1_000_000)))
      picture.fill(2, 2, noise(4))
      for edge in [NaN, Inf, -40_000.0]:
        check "Box of picture must stand" in refusal(window.draw(picture, (edge, 0.0, 4.0, 4.0)))
        check "Box of picture must stand" in refusal(window.draw(picture, (0.0, 0.0, 4.0, edge)))


hold()
