## Hold pane over scene of window to pixels of page, to slow painter, and to what it leaves behind.
##   `tools/window.nim` runs suite on screen of each scale, as it runs `suite_textures.nim`.
##   Pictures of page come from Chromium (`panes_page.nim`), and hold rules of style sheets.
##   Painter inks each shape whole by `letters.nim` and `shapes.nim`, and adds it up in numbers that
##       round nothing. So it holds what pane does with pieces, tiles, cuts and groups.
##   Font face is Noto Sans of store, which runner lays out beside its build (`tools/window.nim`).
##   Not covered: real card, whose blending can round otherwise than Mesa's does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, math, os, random, sequtils, strformat, strutils, unittest]

import ../../src/glazier
import ../../src/glazier/[areas, extents, opengl, panes {.all.}, plans, stores]
import ./[canvases, panes_page]

privateAccess(Pane)  # Tests count what it keeps, and ask card for its names.
privateAccess(Names)
privateAccess(Group)


const  #  Fix random scenes, and how far window may stand from both references.
  SCENES = 40  ## Count random scenes at each scale.
  ITEMS = 7  ## Count things in each, groups among them.
  SIZE_MOST = 60.0  ## Bound size of letters in them.
  LIGHT_APART_PAGE = 3  ## Bound how far light stands from that of page, of 255.
    ##   Browser rounds light otherwise than card, once for each thing that lies over other one.
    ##   One pixel of 63,360 stands that far, 248 stand 2 away, and others 1 at most.
  (SCENES_FAR, LIGHT_APART_FAR) = (14..18, 20)
    ## Name first scene whose shapes run far past window, and bound how far light stands then.
    ##   Page draws in tiles, and cuts sides of such shape at edge of each.
    ##     It then puts both ends at quarter of pixel, so whole side can stand eighth of pixel off.
    ##   73 pixels of 13,200 stand more than 6 away.
  LIGHT_APART_LAYER = 1.5  ## Bound how far each thing moves light from that of painter.
    ##   Card rounds thing, what lies under it and their sum, each by half step at most.

var  #  Hold font face, since it is large; global, as `README.md` has it.
  FACE: array[1, FontFace]

let FILE = readFile(getAppDir() / "fonts" / "NotoSans-Regular.ttf")
  ## Hold file of font face, which stands beside program on each system.
FACE[0].read FILE.toOpenArrayByte(0, FILE.high)

func gray(light: int, alpha = 1.0): Colour =
  ## Give colour of one light in all three, as scenes of page have it.
  Colour(red: light / 255, green: light / 255, blue: light / 255, alpha: alpha)


proc lay(text: string, size: float): Line =
  ## Lay line out for scale of this run.
  result.lay(FACE, Style(size: size), text, SCALE)


proc clearAll(light: float) =
  ## Fill window with one gray.
  clearColor(light, light, light, 1)
  clear(COLOR_BUFFER_BIT)



#[ Scenes of Page ]#

proc addScene(pane: var Pane, rank: int) =
  ## Add scene that page drew under that rank.

  template place(across, down: float): areas.Place = areas.Place(x: across, y: down)
    ## Write point shortly.

  case rank
  of 0: pane.addBox(
    (12.3, 10.0, 60.0, 40.0),
    StyleBox(radius: 12, ground: gray(0, 0.7), border: gray(255, 0.4), thickness: 1)
  )
  of 1: pane.addBox(
    (12.0, 10.6, 58.4, 40.0),
    StyleBox(radius: 9, ground: gray(40), border: gray(250), thickness: 1.5)
  )
  of 2: pane.addBox(
    (20.0, 16.0, 60.0, 40.0),
    StyleBox(
      radius: 10,
      ground: gray(255, 0.25),
      shadow: Shadow(colour: gray(0, 0.5), y: 4, blur: 10)
    )
  )
  of 3: pane.addBox(
    (20.0, 16.0, 60.0, 40.0),
    StyleBox(
      radius: 8,
      ground: gray(255),
      shadow: Shadow(colour: gray(0, 0.8), x: 2, y: 3, blur: 6, spread: -1)
    )
  )
  of 4: pane.addBox(
    (16.5, 12.0, 50.0, 36.0),
    StyleBox(
      ground: gray(90, 0.5),
      border: gray(230, 0.6),
      thickness: 2,
      shadow: Shadow(colour: gray(0, 0.6), blur: 5, spread: 2)
    )
  )
  of 5:
    let line = lay("Agfi, AV", 24)
    pane.addHalo(FACE, line, 10, 8, gray(255), reach = 2)
    pane.addText(FACE, line, 10, 8, gray(10))
  of 6:
    pane.fade(0.45):
      pane.addBox((12.0, 10.0, 50.0, 36.0), gray(0), radius = 8)
      pane.addText(FACE, lay("Point", 20), 20, 14, gray(255))
  of 7:
    pane.cut((14.0, 12.0, 40.0, 22.0)):
      pane.addBox((4.0, 18.0, 80.0, 30.0), gray(20, 0.8))
      pane.addText(FACE, lay("Line q", 20), 8, 8, gray(255))
  of 8:
    pane.addLine([place(12, 14), place(50, 20.5), place(24, 40)], gray(0, 0.8), 1.5)
    pane.addLine([place(30, 12), place(60, 26), place(40, 38)], gray(255), 3, is_closed = true)
    pane.addInside([place(14, 24), place(30, 30), place(16, 44.5)], gray(0, 0.5))
  of 9:
    pane.addLine([place(12, 14), place(40, 28)], gray(0, 0.5), 0.8, is_closed = true)
    pane.addLine([place(12, 30), place(42, 17), place(14, 32)], gray(255, 0.3), 0.33)
  of 10: pane.addBox(
    (10.0, 10.0, 40.0, 30.0),
    StyleBox(
      radius: 3,
      ground: gray(255),
      shadow: Shadow(colour: gray(0, 0.7), x: 5, y: 3, blur: 3, spread: 7)
    )
  )
  of 11: pane.addText(FACE, lay("Angle q", 17), 10.095, 8.61, gray(10))
  of 12: pane.addBox(
    (12.0, 10.0, 48.0, 34.0), StyleBox(radius: 9, border: gray(0, 0.5), thickness: 1)
  )
  of 13: pane.addBox(
    (14.0, 12.0, 40.0, 40.0),
    StyleBox(
      radius: 20,
      border: gray(255, 0.3),
      thickness: 0.5,
      shadow: Shadow(colour: gray(0, 0.4), y: 2, blur: 4)
    )
  )
  of 14: pane.addBox(
    (20.0, 14.0, 40.0, 30.0),
    StyleBox(radius: 6, ground: gray(230), shadow: Shadow(colour: gray(0, 0.6), spread: 9_999))
  )
  of 15: pane.addBox(
    (14.0, -39_960.0, 60.0, 40_000.0),
    StyleBox(
      radius: 12,
      ground: gray(60),
      border: gray(240, 0.5),
      thickness: 2,
      shadow: Shadow(colour: gray(0, 0.5), y: 3, blur: 6)
    )
  )
  of 16: pane.addBox(
    (20.5, -1_060.0, 2_200.0, 2_200.0),
    StyleBox(radius: 999_999, ground: gray(40), border: gray(250), thickness: 3)
  )
  of 17:
    pane.addLine([place(-90_000, -45_000), place(60, 34), place(40, 60_000)], gray(0), 3)
    pane.addLine([place(-50_000, 30_000), place(50_000, -29_900)], gray(255, 0.6), 0.7)
  of 18: pane.addInside(
    [
      place(-50_000, -50_000), place(50_000, -50_000), place(50_000, 50_000),
      place(-50_000, 50_000), place(-50_000, -50_000), place(16, 14), place(20, 40), place(60, 30),
    ],
    gray(20, 0.7)
  )
  of 19: pane.addBox(
    (12.0, 10.0, 50.0, 34.0),
    StyleBox(radius: 8, ground: gray(40), border: gray(250), thickness: 1),
    moved = place(0.3, 0.65)
  )
  of 20: pane.addBox(
    (12.4, 10.0, 50.0, 34.0),
    StyleBox(radius: 9, ground: gray(20, 0.9), border: gray(255, 0.4), thickness: 2),
    moved = place(0.5, -0.3)
  )
  of 21: pane.addBox(
    (14.0, 12.0, 46.0, 32.0),
    StyleBox(
      ground: gray(230, 0.5),
      border: gray(20, 0.7),
      thickness: 1,
      shadow: Shadow(colour: gray(0, 0.6), x: 1, y: 3, blur: 5, spread: 1)
    ),
    moved = place(-0.4, 0.35)
  )
  of 22: pane.addBox(
    (14.0, 12.0, 46.0, 32.0),
    StyleBox(radius: 7, ground: gray(230), shadow: Shadow(colour: gray(0, 0.6), y: 4, blur: 8)),
    moved = place(0.45, 0.2)
  )
  of 23: pane.addRectangle(
    (14.3, 12.6, 44.0, 30.0),
    StyleBox(radius: 5, ground: gray(20, 0.6), border: gray(250), thickness: 1.5)
  )
  of 24: pane.addRectangle(
    (14.3, 12.6, 44.5, 30.0), StyleBox(ground: gray(250, 0.5), border: gray(20, 0.8), thickness: 3)
  )
  of 25:
    let
      line = lay("Point p", 14)
      edge = floor(SCALE) / SCALE  # Border of one pixel, which page cuts to whole ones of screen.
      (wide, high) = (line.width + 2 * (8 + edge), line.height + 2 * (5 + edge))
      moved = place(0.35, 0.6)
    pane.addBox(
      (12.0, 10.0, wide, high),
      StyleBox(radius: 6, ground: gray(30), border: gray(200), thickness: 1), moved
    )
    pane.addText(FACE, line, 20 + edge, 15 + edge, gray(250), moved)
  of 26:
    let line = lay("Angle q", 16)
    pane.addShade(FACE, line, 12.3, 10.4, Shadow(colour: gray(0), x: 1, y: 1.5, blur: 2))
    pane.addText(FACE, line, 12.3, 10.4, gray(250))
  of 27:
    pane.addTextTurned(
      FACE, lay("Line q", 15), 20, 16.3, gray(10), turn = 33, about = place(30, 24.8)
    )
  else:
    pane.addTextTurned(FACE, lay("Ag.", 17.3), 24, 14, gray(250), turn = 90, about = place(33, 23))



#[ Slow Painter ]#

type  #  Define canvas of painter, which holds gray of each pixel as it adds up.
  Tone = tuple[light, alpha: float]  ## Define light times alpha, and alpha.

  Painter = object  ## Define painter.
    width, height: int
    canvases: seq[seq[Tone]]  ## Hold canvas of window, then that of each open group.
    layers: seq[int]  ## Count things that lie over each other in pixel.
    area: Area


func blend(
  painter: var Painter;
  patch: Patch;
  x, y: int;
  coverage: openArray[uint8];
  colour: Colour;
  seen: Frame
) =
  ## Lay patch of one colour over canvas, as far as cut lets it.
  for row in 0..<patch.height:
    for column in 0..<patch.width:
      let
        (across, down) = (x + patch.left + column, y + patch.top + row)
        share = float(coverage[row*patch.width+column]) / 255 * colour.alpha
      if share == 0 or across notin max(0, seen.x)..<min(painter.width, seen.x + seen.width) or
          down notin max(0, seen.y)..<min(painter.height, seen.y + seen.height): continue
      let at = down * painter.width + across
      template pixel: untyped = painter.canvases[^1][at]
        ## Name what stands there.

      pixel = (pixel.light * (1 - share) + colour.red * share, pixel.alpha * (1 - share) + share)
      inc painter.layers[at]


func cutInside(coverage: var seq[uint8]; whole: Patch; thick, wide, high: float) =
  ## Leave border of sharp box alone, so thick.
  for i, share in coverage.mpairs:
    let (x, y) = (float(whole.left + i mod whole.width), float(whole.top + i div whole.width))
    if x >= thick and y >= thick and x < wide - thick and y < high - thick: share = 0


proc paint(painter: var Painter, pane: var Pane, depth: int, seen: Frame) =
  ## Draw lots for few things, add each to pane, and paint it whole.
  let
    reach = int(ceil(SIZE_MOST * SCALE))  # Letter stands left of its place and above it too.
    whole = Patch(left: -reach, top: -reach, width: 400 + reach, height: 400 + reach)
  var coverage = newSeq[uint8](whole.width * whole.height)
  for _ in 1 .. ITEMS - 2 * depth:
    let
      colour = gray(rand(255), sample([1.0, 0.8, 0.5]))
      frame: FrameLaid = (
        float(rand(-20..90)), float(rand(-20..60)) + 0.25, float(rand(1..90)), rand(1.0..60.0)
      )
      box = frame.frameDrawn(SCALE)
      (wide, high) = (float(box.width), float(box.height))
    case rand(if depth < 2: 9 else: 7)
    of 0:
      let radius = clamp(float(rand(0..14)) * SCALE, 0.0, min(wide, high) / 2)
      pane.addBox(frame, colour, radius / SCALE)
      painter.area.inkBox(whole, Box(right: wide, foot: high, radius: radius), coverage)
      painter.blend(whole, box.x, box.y, coverage, colour, seen)
    of 1:
      let
        thick = max(1.0, floor(float(rand(1..3)) * SCALE))
        radius = clamp(float(sample([0, 0, 4, 9, 14])) * SCALE, 0.0, min(wide, high) / 2)
      if min(wide, high) <= 2 * thick + 2 or radius in 0.01..thick: continue
      pane.addBox(
        frame, StyleBox(radius: radius / SCALE, border: colour, thickness: thick / SCALE + 0.001)
      )
      if radius > 0:
        painter.area.inkBorder(
          whole, Box(right: wide, foot: high, radius: radius), thick, coverage, colour.alpha
        )
      else:
        # Page draws sharp border as whole pixels: those of box that lie not inside of it.
        painter.area.inkBox(whole, Box(right: wide, foot: high), coverage)
        coverage.cutInside(whole, thick, wide, high)
      let full = Colour(red: colour.red, alpha: 1)  # Ink of round one holds alpha.
      painter.blend(whole, box.x, box.y, coverage, if radius > 0: full else: colour, seen)
    of 2:
      # Text stands at whole pixels here, where place of line adds nothing to those of letters.
      let
        line = lay(sample(["Point p", "fi AV.", "m", "Éşñ"]), sample([13.0, 20.0, SIZE_MOST]))
        (x, y) = (float(rand(-10..60)), float(rand(-10..60)))
        ring = sample([0.0, 0.0, 1 / SCALE, 1.0, 2.5])  # None is letter itself.
      if ring > 0: pane.addHalo(FACE, line, x, y, colour, ring) else:
        pane.addText(FACE, line, x, y, colour)
      for letter in line.letters:
        let quarters = int(floor((floor(x * SCALE * 64) / 64 + letter.x * SCALE) * 4 + 0.5))
        var steps: seq[StepOutline]
        FACE[0].outline(letter.glyph, steps)
        if steps.len == 0: continue
        let
          placing = Placing(scale: line.size / 1000, quarter: Quarter(floorMod(quarters, 4)))
          level = levelInk(colour.red, colour.red, colour.red)
        if ring > 0:
          painter.area.inkHalo(whole, steps, placing, ring * SCALE, level, coverage)
        else: painter.area.inkLetter(whole, steps, placing, level, coverage)
        painter.blend(
          whole, floorDiv(quarters, 4),
          int(floor(y * SCALE + 0.5)) + int(round(line.baseline * SCALE)),
          coverage, colour, seen
        )
    of 3, 4:
      let
        is_inside = rand(2) == 0
        is_closed = rand(1) == 0
        thickness = sample([0.7, 1.5, 4.0])
        (across, down) = (float(rand(20..60)), float(rand(20..50)))
        side = sample([-30.0, 30.0])
      var points = (1..rand(3..6)).mapIt(
        areas.Place(x: float(rand(-20..110)), y: float(rand(-20..80)))
      )
      # Joint of two sides so steep reaches as far past its point as limit lets it, less 1/40.
      if rand(3) == 0: points = @[
        areas.Place(x: across + side, y: down), areas.Place(x: across, y: down + 8),
        areas.Place(x: across + side, y: down + 16)
      ]
      let
        drawn = points.mapIt(areas.Place(x: it.x * SCALE, y: it.y * SCALE))
      if is_inside:
        pane.addInside(points, colour)
        painter.area.inkInside(whole, drawn, coverage)
        painter.blend(whole, 0, 0, coverage, colour, seen)
      else:
        pane.addLine(points, colour, thickness, is_closed = is_closed)
        painter.area.inkLine(whole, drawn, thickness * SCALE, 4, is_closed, coverage, colour.alpha)
        painter.blend(
          whole, 0, 0, coverage, Colour(red: colour.red, alpha: 1), seen
        )  # Ink holds alpha.
    of 5, 6:
      # Cast whole shadow, take box out of it, and lay box over that; box that hides its edge keeps
      #     one pixel more of shadow on each side.
      let
        radius = clamp(float(sample([0, 2, 5, 12])) * SCALE, 0.0, min(wide, high) / 2)
        shadow = Shadow(
          colour: colour, x: float(rand(-6..6)), y: float(rand(-6..6)),
          blur: sample([0.0, 1.0, 5.0, 12.0]), spread: sample([-4.0, 0.0, 2.0, 7.0])
        )
        is_hiding = rand(1) == 0
        ground = if is_hiding: gray(rand(255)) else: Colour()
        (x, y, spread) = (shadow.x * SCALE, shadow.y * SCALE, shadow.spread * SCALE)
        inset = if is_hiding: 1.0 else: 0.0
      if inset * 2 >= min(wide, high): continue
      pane.addBox(frame, StyleBox(radius: radius / SCALE, ground: ground, shadow: shadow))
      if wide + 2 * spread > 0 and high + 2 * spread > 0 and
          (shadow.x, shadow.y, shadow.blur, shadow.spread) != (0.0, 0.0, 0.0, 0.0):
        var hole = newSeq[uint8](coverage.len)
        painter.area.inkShadow(
          whole,
          Box(
            left: x - spread, top: y - spread, right: wide + x + spread, foot: high + y + spread,
            radius: radius.radiusSpread(spread, box.width, box.height)
          ),
          shadow.blur * SCALE / 2,
          coverage
        )
        painter.area.inkBox(
          whole,
          Box(
            left: inset, top: inset, right: wide - inset, foot: high - inset,
            radius: max(0.0, radius - inset)
          ),
          hole
        )
        for i, share in coverage.mpairs:
          share = uint8(round(float(share) * float(255 - hole[i]) / 255))
        painter.blend(whole, box.x, box.y, coverage, colour, seen)
      if is_hiding:
        painter.area.inkBox(whole, Box(right: wide, foot: high, radius: radius), coverage)
        painter.blend(whole, box.x, box.y, coverage, ground, seen)
    of 7:
      # Lay border over background: page keeps that half under opaque one, and else cuts both by one
      #     outer edge, past which nothing shows.
      let
        thick = max(1.0, floor(float(rand(1..4)) * SCALE))
        radius = clamp(float(sample([0, 5, 9, 14])) * SCALE, 0.0, min(wide, high) / 2)
        ground = gray(rand(255), sample([1.0, 0.6]))
      if min(wide, high) <= 2 * thick + 2 or radius in 0.01..thick: continue
      pane.addBox(
        frame,
        StyleBox(
          radius: radius / SCALE, ground: ground, border: colour, thickness: thick / SCALE + 0.001
        )
      )

      func inset(by: float): Box =
        ## Give box that stands so far within this one.
        Box(left: by, top: by, right: wide - by, foot: high - by, radius: max(0.0, radius - by))

      if radius == 0 or colour.alpha == 1:
        painter.area.inkBox(whole, inset(if radius == 0: 0.0 else: thick / 2), coverage)
        painter.blend(whole, box.x, box.y, coverage, ground, seen)
        if radius == 0:
          painter.area.inkBox(whole, inset(0), coverage)
          coverage.cutInside(whole, thick, wide, high)
        else: painter.area.inkBorder(whole, inset(0), thick, coverage)
        painter.blend(whole, box.x, box.y, coverage, colour, seen)
      else:
        var edge = newSeq[uint8](coverage.len)
        painter.area.inkBox(whole, inset(0), edge)
        painter.area.inkOutside(whole, inset(thick), coverage)
        for i, share in edge:
          let (x, y) = (whole.left + i mod whole.width, whole.top + i div whole.width)
          if x < 0 or y < 0 or x >= box.width or y >= box.height or share == 0: continue
          let
            over = colour.alpha * float(coverage[i]) / 255
            alpha = (over + ground.alpha * (1 - over)) * float(share) / 255
            light = (colour.red * over + ground.red * ground.alpha * (1 - over)) *
                float(share) / 255
            one = [255'u8]
          painter.blend(
            Patch(left: x, top: y, width: 1, height: 1), box.x, box.y, one,
            Colour(red: light / alpha, alpha: alpha), seen
          )
    of 8:
      var inner = box
      if inner.width <= 0 or inner.height <= 0: continue
      (inner.x, inner.y) = (max(box.x, seen.x), max(box.y, seen.y))
      inner.width = max(0, min(box.x + box.width, seen.x + seen.width) - inner.x)
      inner.height = max(0, min(box.y + box.height, seen.y + seen.height) - inner.y)
      pane.cut(frame): painter.paint(pane, depth + 1, inner)
    else:
      let share = sample([1.0, 0.45, 0.2, 0.0])
      painter.canvases.add newSeq[Tone](painter.width * painter.height)
      pane.fade(share): painter.paint(pane, depth + 1, seen)
      let group = painter.canvases.pop
      for i, tone in group:
        template pixel: untyped = painter.canvases[^1][i]
          ## Name what stands there.

        let share_left = 1 - tone.alpha * share
        pixel = (
          pixel.light * share_left + tone.light * share,
          pixel.alpha * share_left + tone.alpha * share,
        )
        if tone.alpha > 0: inc painter.layers[i]



#[ Laws ]#

proc hold() =
  ## Run suite inside routine, so each window closes at end of its test.
  suite "Internal: Panes":
    test "a pane gives its room back, and never that of a later window":
      proc held(asking: cstring, name: Uint): bool =
        ## Tell whether card still knows name, by call that asks for its kind.
        addressed(asking, proc (name: Uint): Boolean {.stdcall.})(name) != FALSE

      proc listNames(pane: Pane): seq[(cstring, Uint)] =
        ## List each name that card gave it, with call that asks for it.
        for pages in pane.names.pages:
          for page in pages: result.add (cstring"glIsTexture", page)
        for canvas in pane.names.canvases:
          result.add [(cstring"glIsTexture", canvas.texture), (cstring"glIsFramebuffer",
              canvas.canvas)]
        result.add [
          (cstring"glIsProgram", pane.names.program),
          (cstring"glIsProgram", pane.names.program_group),
          (cstring"glIsVertexArray", pane.names.vertices), (cstring"glIsBuffer", pane.names.buffer),
        ]

      proc outlive(): Pane =
        ## Give pane whose window closes here.
        let window = open()
        result = initPane()
        for scene in [6, 8]: result.addScene(scene)
        window.draw(result)

      var all: seq[(cstring, Uint)]
      block:  # First window of program has number of its own too, so this test goes first.
        let window = open()
        block:
          var pane = initPane()
          for scene in [6, 8]: pane.addScene(scene)
          window.draw(pane)
          all = pane.listNames
          check all.len == 2 + 2 + 4
          for (asking, name) in all: check held(asking, name)
        for (asking, name) in all: check not held(asking, name)

      var old = outlive()
      let window = open()
      # One whose window is gone takes nothing with it, though card of next one gave same names.
      var standing = initPane()
      for scene in [6, 8]: standing.addScene(scene)
      window.draw(standing)
      check "Pane must belong" in refusal(old.addScene(6))
      old = initPane()
      for (asking, name) in standing.listNames: check held(asking, name)


    test "boxes, text, groups, cuts and lines stand as on the page":
      let window = open()
      var
        pane = initPane()
        count = 0
      for (scene, scale, place, lights) in CROPS_PAGE:
        if scale != SCALE: continue
        clearAll(160 / 255)
        pane.addScene(scene)
        window.draw(pane)
        let (got, width) = (window.readBack, window.sizeDrawn.width)
        var apart = 0
        for i in 0 ..< WIDTH_CROP * HEIGHT_CROP:
          let
            light = got[(place.y+i div WIDTH_CROP)*width+place.x+i mod WIDTH_CROP]
            light_page = fromHex[int](lights[2*i..2*i+1])
          for shift in [0, 8, 16]:
            apart = max(apart, abs(int(light shr shift and 0xff) - light_page))
        checkpoint &"scene {scene}"
        check apart <= (if scene in SCENES_FAR: LIGHT_APART_FAR else: LIGHT_APART_PAGE)
        inc count
      check count > 2  # Each scale has few of them.


    test "random scenes stand as a painter paints them that cuts nothing in pieces":
      let window = open()
      var pane = initPane()
      randomize(7)
      for i in 1..SCENES:
        let (width, height) = window.sizeDrawn
        var painter = Painter(width: min(width, 300), height: min(height, 300))
        painter.canvases.add newSeqWith(painter.width * painter.height, (light: 0.25, alpha: 1.0))
        painter.layers.setLen(painter.width * painter.height)
        clearAll(0.25)
        painter.paint(pane, 0, (0, 0, painter.width, painter.height))
        window.draw(pane)
        let got = window.readBack
        var (worst, at) = (0.0, 0)
        for y in 0..<painter.height:
          for x in 0..<painter.width:
            let
              rank = y * painter.width + x
              light = float(got[y*width+x] and 0xff)
              apart = abs(light - painter.canvases[0][rank].light * 255) -
                  LIGHT_APART_LAYER * float(painter.layers[rank]) - 0.51
            if apart > worst: (worst, at) = (apart, rank)
        checkpoint &"scene {i}: {worst} too far at {at mod painter.width}, {at div painter.width}"
        check worst == 0


    test "a frame that shows the same as before inks nothing, and takes no memory":
      let window = open()
      var
        pane = initPane()
        line = lay("Point p and line q", 14)
        picture = initTexture()
        kept, held, rooms: int
      picture.fill(1, 1, [0xff_0000ff'u32])
      for i in 1..6:
        clearAll(0.5)
        for scene in [0, 1, 2, 3, 4, 8]: pane.addScene(scene)
        pane.fade(0.5): pane.addText(FACE, line, 9, 9, gray(255))
        pane.cut((0.0, 0.0, 30.0, 30.0)): pane.addHalo(FACE, line, 9, 9, gray(255), 2)
        pane.addPicture(picture, (50.0, 50.0, 9.0, 9.0))
        window.draw(pane)
        check pane.pictures.len == 0
        let (kept_now, held_now) = (
          pane.plan.stores.mapIt(it.rank).foldl(a + b), getOccupiedMem()
        )
        when not defined(windows):
          if i > 2: check ROOMS_GIVEN == rooms
          rooms = ROOMS_GIVEN
        if i > 2: check (kept_now, held_now) == (kept, held)
        (kept, held) = (kept_now, held_now)
      check kept > 40
      # Line that moves by whole pixels of screen stays inked too, and text by any.
      pane.addLine(
        [areas.Place(x: 12 + 4, y: 14 + 8), areas.Place(x: 50 + 4, y: 20.5 + 8),
          areas.Place(x: 24 + 4, y: 40 + 8)],
        gray(9),
        1.5
      )
      window.draw(pane)
      check pane.plan.stores.mapIt(it.rank).foldl(a + b) == kept


    test "what one frame draws stays inked, in several draws and on several pages, and no more":
      let window = open()
      var
        pane = initPane()
        pictures: seq[seq[uint32]]
        ranks, pages: seq[int]
      proc add(pane: var Pane, first: int) =
        ## Add many crowded outlines, each of which fills most of its tiles in part.
        for i in first ..< first + 75:
          pane.addInside(
            (0..<60).mapIt(areas.Place(
              x: float(it * 9 + i), y: (if it mod 2 == 0: 3.0 else: 380.0 - float(i)))),
            gray(255 - i mod 150, 0.02)
          )
      for frame in 0..<12:
        clearAll(0)
        for half in 0..1:  # Later frames show another second half, each one its own.
          pane.add(if half == 0 or frame < 4: 75 * half else: 75 * frame)
          window.draw(pane)
        if frame < 4: pictures.add window.readBack
        ranks.add pane.plan.stores[Stay.Moving].rank
        pages.add pane.plan.stores[Stay.Moving].count
        window.present
      check pictures.allIt(it == pictures[0]) and pictures[0].deduplicate.len > 20
      check pages[0] > 1 and ranks[0..3].deduplicate.len == 1
      # Store forgets what no frame shows any more, and stands right after that.
      check pages.max <= pages[0] + 2 and ranks.max < 4 * ranks[0]
      clearAll(0)
      for half in 0..1:
        pane.add 75 * half
        window.draw(pane)
      let is_same = window.readBack == pictures[0]
      check is_same


    test "a program that presents no frame, since it reads each one back, takes no endless room":
      let window = open()
      var
        pane = initPane()
        each, pages = 0
      const draws = 200
      for i in 0..<draws:
        pane.addLine(
          (0..<150).mapIt(areas.Place(
            x: float(it * 4) + sqrt(float(i)), y: (if it mod 2 == 0: 3.0 else: 380.0))),
          gray(9),
          1.5
        )
        if i == 0: each = pane.plan.stores[Stay.Moving].rank
        window.draw(pane)
        pages = max(pages, pane.plan.stores[Stay.Moving].count)
      # Page holds 240 tiles. Pane counts 16 draws as one frame, keeps what one needs and page more,
      #     and next one adds as much before it forgets any.
      check each * draws > 12 * 240  # So all of them would fill more.
      check pages <= 2 * each * 16 div 240 + 3


    test "each setting of OpenGL that a program made stays, and hides nothing of the pane":
      for is_spoiled in [false, true]:
        let window = open()
        var
          (pane, other) = (initPane(), initTexture())
          (canvas, resolved) = (window.openCanvas(samples = 4), window.openCanvas(samples = 0))
        other.fill(3, 3, noise(9))
        bindFramebuffer(FRAMEBUFFER, canvas)
        if is_spoiled:
          other.spoil
          var buffer: Uint
          genBuffers(1, addr buffer)
          bindBuffer(ARRAY_BUFFER, buffer)
        let before = settings()
        var second = initPane()
        check settings() == before
        for target in [addr pane, addr second]:
          for scene in [0, 5, 6, 7, 8]: target[].addScene(scene)
          target[].addPicture(other, (90.0, 10.0, 30.0, 30.0))
          check settings() == before
          window.draw(target[])
          check settings() == before

        # Hold canvas with samples against plain window.
        for capability in CAPABILITIES: disable(capability)
        bindFramebuffer(READ_FRAMEBUFFER, canvas)
        bindFramebuffer(DRAW_FRAMEBUFFER, resolved)
        let (width, height) = (Int(window.sizeDrawn.width), Int(window.sizeDrawn.height))
        blitFramebuffer(0, 0, width, height, 0, 0, width, height, COLOR_BUFFER_BIT, NEAREST)
        bindFramebuffer(READ_FRAMEBUFFER, resolved)
        let
          got = window.readBack
          plain = open()
        var (again, picture) = (initPane(), initTexture())
        picture.fill(3, 3, noise(9))
        for _ in 1..2:
          for scene in [0, 5, 6, 7, 8]: again.addScene(scene)
          again.addPicture(picture, (90.0, 10.0, 30.0, 30.0))
          plain.draw(again)
        let is_same = plain.readBack == got
        check is_same


    test "a program that masks or cuts its canvas masks and cuts the pane, groups too":
      let window = open()
      var (pane, picture) = (initPane(), initTexture(is_smooth = false))
      picture.fill(1, 1, [0xff_ffffff'u32])
      let (width, height) = window.sizeDrawn
      for (own, seen) in [
        ((20, 10, 30, 40), (0, 0, 300, 200)), ((20, 10, 30, 40), (30, 5, 40, 20)),
        ((20, 10, 30, 40), (5, 30, 30, 40)), ((0, 0, 90, 90), (20, 30, 15, 10)),
      ]:  # Each box states its left, its top and its sides, in pixels of screen.
        for kind in 0..2:
          clearAll(0)
          enable(SCISSOR_TEST)
          scissor(Int(own[0]), Int(height - own[1] - own[3]), Sizei(own[2]), Sizei(own[3]))
          colorMaski(0, TRUE, FALSE, TRUE, FALSE)
          pane.cut(Frame(seen).toLaid):
            case kind
            of 0:
              pane.fade(0.999): pane.addBox((0.0, 0.0, 300.0, 300.0), gray(255))
            of 1: pane.addBox((0.0, 0.0, 300.0, 300.0), gray(255))
            else: pane.addPicture(picture, (0.0, 0.0, 300.0, 300.0))
          let before = settings()
          window.draw(pane)
          check settings() == before
          disable(SCISSOR_TEST)
          colorMaski(0, TRUE, TRUE, TRUE, TRUE)
          var is_cut = true
          for i, pixel in window.readBack:
            let (x, y) = (i mod width, i div width)
            var is_within = true
            for box in [own, seen]:
              is_within = is_within and x in box[0] ..< box[0] + box[2] and
                  y in box[1] ..< box[1] + box[3]
            is_cut = is_cut and (pixel and 0xffffff'u32) == (if is_within: 0xff00ff'u32 else: 0)
          checkpoint $own & " " & $seen & " " & $kind
          check is_cut


    test "a picture stands in its turn, in cuts and in groups":
      let window = open()
      var (pane, picture) = (initPane(), initTexture(is_smooth = false))
      picture.fill(1, 1, [0xff_0000ff'u32])
      clearAll(0)
      pane.addBox((10.0, 10.0, 40.0, 40.0), gray(255))
      pane.cut((20.0, 0.0, 200.0, 200.0)): pane.addPicture(picture, (10.0, 20.0, 40.0, 10.0))
      pane.addBox((30.0, 10.0, 5.0, 40.0), gray(0))
      pane.fade(0.5): pane.addPicture(picture, (10.0, 60.0, 20.0, 20.0))
      window.draw(pane)
      let (got, width) = (window.readBack, window.sizeDrawn.width)
      proc at(x, y: float): uint32 = got[int(y*SCALE)*width+int(x*SCALE)] and 0xffffff
        ## Read pixel under place of layout.
      check at(15, 25) == 0xffffff and at(25, 25) == 0x0000ff and at(32, 25) == 0
      check at(45, 25) == 0x0000ff and at(25, 35) == 0xffffff
      check at(20, 70) in [0x000080'u32, 0x00007f] and at(40, 70) == 0


    test "groups stand within each other as deep as a program likes":
      let window = open()
      var pane = initPane()
      const lights = [240, 30, 200, 90, 160]  # Each group shows through to others by these.
      proc add(rank: int) =
        ## Add box, and group within it, whose box covers less.
        if rank == lights.len: return
        let x = float(20 * rank)
        pane.fade(0.5):
          pane.addBox((x, 10.0, 200.0 - x, 30.0), gray(lights[rank]))
          add(rank + 1)
      clearAll(0)
      add(0)
      window.draw(pane)
      let (got, width) = (window.readBack, window.sizeDrawn.width)

      func light(rank, last: int): float =
        ## Find light of group of that rank, half of which shows, where boxes stand up to last one.
        if rank == last: float(lights[rank]) / 2
        else: (float(lights[rank]) / 2 + light(rank + 1, last)) / 2

      for last in 0..lights.high:
        let share = int(got[int(20*SCALE)*width+int(float(20*last+10)*SCALE)] and 0xff)
        checkpoint &"{last}: {share}"
        check abs(float(share) - light(0, last)) <= 2


    test "an error in a cut, in a group or in a view closes each, and a pane can be emptied":
      let window = open()
      var (pane, picture) = (initPane(), initTexture())
      picture.fill(1, 1, [0xff_0000ff'u32])
      clearAll(0.5)
      let before = window.readBack
      for rank in 0..3:
        try:
          pane.addBox((0.0, 0.0, 50.0, 50.0), gray(255))
          pane.addPicture(picture, (0.0, 0.0, 50.0, 50.0))
          if rank == 0:
            pane.cut((1.0, 1.0, 9.0, 9.0)): raise newException(ValueError, "stop")
          elif rank == 1:
            pane.fade(0.5): raise newException(ValueError, "stop")
          elif rank == 2:
            window.view((1.0, 1.0, 9.0, 9.0)): raise newException(ValueError, "stop")
          else:
            pane.beginCut (1.0, 1.0, 9.0, 9.0)  # Nobody closes these, unlike body of templates.
            pane.beginFade(0.5)
            raise newException(ValueError, "stop")
        except ValueError: discard
        checkpoint &"{rank}"
        check pane.plan.isOpen == (rank == 3)
        pane.clear
        check not pane.plan.isOpen and pane.pictures.len == 0 and pane.plan.quads.len == 0
        window.draw(pane)
        check window.readBack == before
      pane.addBox((0.0, 0.0, 50.0, 50.0), gray(255))
      window.draw(pane)
      check window.readBack != before


    test "a pane stands right once its window has another size":
      let window = open()
      var pane = initPane()
      for size in [(500, 300), (610, 390)]:
        window.resize(size)
        window.present  # Driver can hand over buffers of new size only then, as Mesa on Windows.
        let drawn = window.sizeDrawn
        viewport(0, 0, Sizei(drawn.width), Sizei(drawn.height))
        var seen: array[2, seq[uint32]]
        for i in 0..1:
          clearAll(0.5)
          if i == 0: pane.addScene(6)
          else:
            var fresh = initPane()
            fresh.addScene(6)
            window.draw(fresh)
          window.draw(pane)
          seen[i] = window.readBack
        var apart = 0
        for i, pixel in seen[0]: apart += ord(pixel != seen[1][i])
        checkpoint $size & " gave " & $drawn & ", " & $seen[0].deduplicate.len & " lights"
        check apart == 0
        check seen[0].deduplicate.len > 9


    test "a pane draws nothing where nothing was added, or where all of it is out of sight":
      let window = open()
      var (pane, picture) = (initPane(), initTexture())
      window.draw(pane)
      let before = window.readBack
      pane.addBox((-90.0, 5.0, 80.0, 50.0), StyleBox(radius: 8, ground: gray(0), border: gray(9)))
      pane.addBox((9000.0, 5.0, 80.0, 50.0), gray(0), radius = 3)
      for (width, height) in [(0.0, 50.0), (50.0, 0.0), (0.0, 0.0), (-9.0, 50.0), (50.0, -9.0)]:
        for radius in [0.0, 5.0]:
          pane.addBox(
            (5.0, 5.0, width, height),
            StyleBox(
              radius: radius, ground: gray(0), border: gray(9), thickness: 1,
              shadow: Shadow(colour: gray(0), blur: 4, spread: 3)
            )
          )
      for (spread, width, height) in [(-20.0, 40.0, 90.0), (-20.0, 90.0, 40.0), (0.0, 40.0, 40.0)]:
        # Shadow that its spread shrinks to nothing, and one that stands under its box whole.
        for radius in [0.0, 6.0]:
          pane.addBox(
            (5.0, 5.0, width, height),
            StyleBox(radius: radius, shadow: Shadow(colour: gray(0), spread: spread))
          )
      pane.addBox((5.0, 5.0, 50.0, 50.0), StyleBox(radius: 3, thickness: 4))  # No colour, no ink.
      pane.addText(FACE, lay("", 14), 5, 5, gray(0))
      pane.addText(FACE, lay("x", 14), 5, 5, gray(0, 0))
      pane.addText(FACE, lay("x", 14), 5, -50, gray(0))
      pane.addHalo(FACE, lay("x", 14), 5, 5, gray(0), reach = 0)
      pane.addLine([areas.Place(x: 5, y: 5)], gray(0))
      pane.addLine([areas.Place(x: 5, y: 5), areas.Place(x: 9, y: 9)], gray(0), thickness = 0)
      pane.addLine([areas.Place(x: 5, y: -60), areas.Place(x: 90, y: -50)], gray(0))
      for wrong in [NaN, Inf, -Inf]:
        pane.addInside([areas.Place(x: 5, y: 5), areas.Place(x: 9, y: wrong)], gray(0))
        pane.addLine([areas.Place(x: 5, y: 5), areas.Place(x: wrong, y: 9)], gray(0))
      pane.addPicture(picture, (5.0, 5.0, 50.0, 50.0))
      pane.fade(0): pane.addBox((5.0, 5.0, 50.0, 50.0), gray(0))
      pane.cut((5.0, 5.0, 0.0, 50.0)): pane.addBox((5.0, 5.0, 50.0, 50.0), gray(0))
      check pane.plan.steps.len == 0
      window.draw(pane)
      let is_same = window.readBack == before
      check is_same


    test "a corner that ends between two pixels leaves its trace past the edge, as on the page":
      # Page cuts box with translucent border to its edge, and draws each other one whole.
      let window = open()
      const box: Frame = (10, 10, 60, 50)
      var pane = initPane()
      for (look, has_trace) in [
        (StyleBox(ground: gray(0)), true),
        (StyleBox(border: gray(0), thickness: 1 / SCALE), true),
        (StyleBox(ground: gray(0), border: gray(0, 0.5), thickness: 1 / SCALE), false),
      ]:
        var traces = 0
        for quarters in 20..60:
          var style = look
          style.radius = quarters / 4 / SCALE
          clearAll(1)
          pane.addBox(box.toLaid, style)
          window.draw(pane)
          let (got, width) = (window.readBack, window.sizeDrawn.width)
          for i, pixel in got:
            let (x, y) = (i mod width, i div width)
            if x in box.x ..< box.x + box.width and y in box.y ..< box.y + box.height: continue
            if pixel.opaque != 0xffff_ffff'u32: inc traces
        check (traces > 0) == has_trace


    test "a group that shows nothing leaves each thing around it as it is":
      let window = open()
      var
        pane = initPane()
        frames: array[2, seq[uint32]]
      for i in 0..1:
        clearAll(0.5)
        pane.addBox((5.0, 5.0, 20.0, 20.0), gray(0))
        if i == 1:
          pane.fade(0): pane.addBox((50.0, 5.0, 20.0, 20.0), gray(0))
        pane.addBox((5.0, 50.0, 20.0, 20.0), gray(255))
        window.draw(pane)
        frames[i] = window.readBack
      let is_same = frames[0] == frames[1]
      check is_same


    test "a pane is refused where it cannot draw right":
      let first = open()
      var pane = initPane()
      pane.addBox((0.0, 0.0, 9.0, 9.0), gray(0))
      pane.beginCut (0.0, 0.0, 9.0, 9.0)
      check "Pane must be drawn outside of `cut` and `fade`." in refusal(first.draw(pane))
      pane.endCut
      pane.beginFade(0.5)
      check "Pane must be drawn outside of `cut` and `fade`." in refusal(first.draw(pane))
      pane.endFade
      var line: Line
      line.lay(FACE, Style(size: 14), "x", SCALE + 1)
      check "Line must be laid out for scale of window" in refusal(
        pane.addText(FACE, line, 0, 0, gray(0))
      )
      var (picture, gone) = (initTexture(), initTexture())
      picture.fill(1, 1, [0xff_0000ff'u32])
      check "Box of picture must stand within" in refusal(
        pane.addPicture(picture, (0.0, 0.0, 40_000.0, 9.0))
      )
      let second = open()
      check "Pane must belong" in refusal(second.draw(pane))
      var pane_second = initPane()
      check "Texture must belong" in refusal(pane_second.addPicture(gone, (0.0, 0.0, 9.0, 9.0)))
      check "Pane must belong" in refusal(first.draw(pane))


    test "a pane before any window is refused":
      var pane: Pane
      let words = refusal:
        pane = initPane()
      check "Window must stand open before its first pane." in words



  suite "Internal: Views":
    test "a view draws inside its box alone, and one within other one in both":
      let
        window = open()
        (width, height) = window.sizeDrawn
      clearAll(0)
      viewport(1, 2, 30, 40)
      for is_scissored in [false, true]:
        for (outer, inner) in [
          ((10.3, 20.0, 70.0, 50.5), (40.0, 10.0, 80.0, 30.0)),
          ((500.0, 1.0, 9.0, 9.0), (0.0, 0.0, 9.0, 9.0)),
          ((20.0, 20.0, 40.0, 40.0), (25.0, 25.0, 0.0, 9.0)),
        ]:
          clearColor(0, 0, 0, 1)
          clear(COLOR_BUFFER_BIT)
          let own: Frame = (20, 15, 50, 40)  # Cuts each view on two sides, or not at all.
          scissor(Int(own.x), Int(height - own.y - own.height), Sizei(own.width), Sizei(own.height))
          if is_scissored: enable(SCISSOR_TEST)
          let before = settings()
          window.view(outer):
            var box: array[4, Int]
            getIntegerv(VIEWPORT, addr box[0])
            let drawn = outer.frameDrawn(SCALE)
            check box == [
              Int(drawn.x), Int(height - drawn.y - drawn.height), Int(drawn.width),
              Int(drawn.height)
            ]
            clearColor(1, 0, 0, 1)
            clear(COLOR_BUFFER_BIT)
            window.view(inner):
              clearColor(0, 1, 0, 1)
              clear(COLOR_BUFFER_BIT)
            clearColor(0, 0, 0, 1)
          check settings() == before
          disable(SCISSOR_TEST)

          func isWithin(box: Frame; x, y: int): bool =
            ## Tell whether box has pixel.
            x in box.x ..< box.x + box.width and y in box.y ..< box.y + box.height

          var is_right = true
          for i, pixel in window.readBack:
            let
              (x, y) = (i mod width, i div width)
              is_within = (not is_scissored or own.isWithin(x, y)) and
                  outer.frameDrawn(SCALE).isWithin(x, y)
              wanted =
                if not is_within: 0'u32
                elif inner.frameDrawn(SCALE).isWithin(x, y): 0x00ff00
                else: 0x0000ff
            is_right = is_right and (pixel and 0xffffff) == wanted
          check is_right


    test "the settings come back where the scene stops with an error":
      let
        window = open()
        before = settings()
      try:
        window.view((1.0, 1.0, 9.0, 9.0)): raise newException(ValueError, "stop")
      except ValueError: discard
      check settings() == before


hold()
