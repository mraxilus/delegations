## Hold text in font faces of store: outlines as fontTools reads them, and lines as page sets them.
##   `tools/window.nim` fetches font faces, which repository never holds, and runs this suite.
##     It stands beside suites of window for that, and opens none.
##   Answers of page stand in `lines_page.nim`, and digests of its pixels here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, strformat, strutils, unicode, unittest]

import ../../src/glazier/[glyphs, letters, lines]
import ../suites/fixtures
import ./lines_page


const  #  Name files of store, and what stands in them.
  FOLDER = "build" / "window" / "fonts"  ## Name folder that `tools/window.nim` fetches them into.
  LUT_FILE_BY_FACE: array[Face, string] = [
    "NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf", "NotoSans-Bold.ttf", "NotoSerif-Regular.ttf",
    "NotoSerif-Italic.ttf", "commit-mono-latin-400-normal.otf", "NotoSansMath-Regular.ttf",
    "NotoSansSymbols2-Regular.ttf",
  ]
  DIGESTS = [
    ("CommitMonoV142-400Regular.otf", 1926, 0xd5ee53fd6a3b72f5'u64),
    ("commit-mono-latin-400-normal.otf", 1932, 0xa6eba576279fdfeb'u64),
    ("commit-mono-latin-700-normal.otf", 1932, 0xa7cdc521cc2e3b45'u64),
    ("NotoSans-Bold.ttf", 3884, 0x4feddf6fc3a1fd3a'u64),
    ("NotoSans-Regular.ttf", 3884, 0xe3c7e8992ee5001b'u64),
    ("NotoSans-SemiBold.ttf", 3884, 0x0858f5d72b71661c'u64),
    ("NotoSansMath-Regular.ttf", 4521, 0x871aa97db0beef59'u64),
    ("NotoSansSymbols2-Regular.ttf", 2632, 0x4565f81d62ddd3d4'u64),
    ("NotoSerif-Italic.ttf", 3836, 0x32d098cbfb8929ff'u64),
    ("NotoSerif-Regular.ttf", 3830, 0x4f824d40b2c92a48'u64),
    ("NotoSerif-SemiBold.ttf", 3830, 0x039eab770ac2a74d'u64),
  ]
    ## List font faces, each with count of its glyphs and one number for all that stands in it.
    ##   Number is FNV-1a of 64 bits over its letters, advances and outlines as fontTools 4 reads
    ##       them, 2027-01-01.
  RANGES = [
    0x21..0x7e, 0xa1..0xac, 0xae..0x17f, 0x370..0x45f, 0x2010..0x2027, 0x2030..0x205e,
    0x20a0..0x20bf, 0x2100..0x214f, 0x2190..0x22ff, 0x25a0..0x25ff, 0x1d400..0x1d467,
  ]  ## List letters that page drew, where font face has them.
  SIZES = [11.0, 13.3, 16.5, 18.0, 24.0, 37.3]  ## List sizes that they go through in turn.
  PATCH = Patch(left: -16, top: -48, width: 80, height: 64)
    ## Set what page cut each letter to, counted from where it stands.
  LUT_INK_BY_FACE: array[Face, (int, Digest)] = [
    (718, Digest(0x80274cd346a0a5f8'u64)), (718, Digest(0xe01f66ccb7cacdba'u64)),
    (718, Digest(0x583783e8c379a4f9'u64)), (718, Digest(0xe4b50d1a251e4f52'u64)),
    (718, Digest(0x578fedfbcc904411'u64)), (568, Digest(0x40b30da50f2a08a9'u64)),
    (768, Digest(0xe0bb9eb00a104cb3'u64)), (128, Digest(0xe9d49ef7226f9625'u64)),
  ]
    ## Count letters that page drew in each font face, with digest of all their pixels.
    ##   Chromium 159.0.8154.112 drew them in black on white, 2027-01-01.
  APART_MOST = 1.0 / 64.0 + 1e-3
    ## Let letter stand this far from place that page tells, which it cuts to such parts.
  PIXELS_SAME = 1e-3  ## Let width and height differ so little, since page tells four digits here.


func digest(text: string): uint64 =
  ## Digest text by FNV-1a of 64 bits.
  result = 0xcbf29ce484222325'u64
  for letter in text: result = (result xor uint64(letter)) * 0x100000001b3'u64


proc read(name: string): FontFace =
  ## Read font face of store.
  let file = readFile(FOLDER / name)
  result.read file.toOpenArrayByte(0, file.high)


proc said(face: FontFace, glyph: int): string =
  ## Write number of glyph, its advance and its steps, each part moved to where it stands.
  var
    steps: seq[StepOutline]
    x, y = 0
  face.outline(uint16(glyph), steps)
  result = &"{glyph} {face.advance(uint16(glyph))}"
  for i, step in steps:
    let (x_end, y_end) = (x + step.x, y + step.y)
    case step.kind
    of KindStep.None: discard
    of KindStep.Part:
      if i == 0 or steps[i-1].kind != KindStep.Part: (x, y) = (0, 0)
      x += step.x
      y += step.y
    of KindStep.Move: result.add &" M{x_end},{y_end}"
    of KindStep.Line: result.add &" L{x_end},{y_end}"
    of KindStep.Quadratic, KindStep.QuadraticStated:
      let sign = if step.kind == KindStep.Quadratic: 'q' else: 'Q'
      result.add &" {sign}{x + step.x_first},{y + step.y_first},{x_end},{y_end}"
    of KindStep.Cubic:
      result.add &" C{x + step.x_first},{y + step.y_first},{x + step.x_last},{y + step.y_last}"
      result.add &",{x_end},{y_end}"


#  Hold font faces that texts are set in.
let FACES = block:
  var faces: array[Face, FontFace]
  for face, name in LUT_FILE_BY_FACE: faces[face] = name.read
  faces


proc chosen(faces: seq[Face]): seq[FontFace] =
  ## Give font faces in order of their names.
  for face in faces: result.add FACES[face]



suite "Font Faces of the Store":
  test "each outline, advance and letter is the one that fontTools reads":
    for (name, count, number) in DIGESTS:
      let face = name.read
      var lines: seq[string]
      for glyph in 0..<count: lines.add face.said(glyph)
      for code in 1..0x1ffff:
        let glyph = face.glyph(Rune(code))
        if glyph.isSome: lines.add &"{code}:{glyph.get}"
      checkpoint name
      check lines.join("\n").digest == number


  test "each letter has the pixels that the page gives it":
    var
      area: Area
      steps: seq[StepOutline]
      pixels = newSeq[uint8](PATCH.width * PATCH.height)
    for face, (count, digest_page) in LUT_INK_BY_FACE:
      var
        digest = initDigest()
        rank = 0
      for codes in RANGES:
        for code in codes:
          let glyph = FACES[face].glyph(Rune(code))
          if glyph.isNone: continue
          FACES[face].outline(glyph.get, steps)
          let placing = Placing(
            scale: Style(size: SIZES[rank mod SIZES.len]).sizeDrawn / float(FACES[face].units),
            quarter: Quarter(rank div SIZES.len mod QUARTERS),
          )
          area.inkLetter(PATCH, steps, placing, 0, pixels)
          digest.add pixels
          inc rank
      checkpoint $face
      check rank == count and digest == digest_page



suite "Lines as on a Page":
  test "each letter stands where the page has it, and the line is as wide":
    var line: Line
    for placed in TEXTS_PLACED:
      checkpoint &"{placed.text} at {placed.size} px, scale {placed.scale}"
      let style = Style(size: placed.size, spacing: placed.spacing, is_typed: true)
      line.lay(placed.faces.chosen, style, placed.text, placed.scale)
      check abs(line.width - placed.width) <= PIXELS_SAME
      var
        places: seq[float]
        rank = 0
        at = 0
      for place in placed.places.split(' '): places.add place.parseFloat
      for i, letter in line.letters:
        while at < letter.at:  # Joined letters have one place here, and several on page.
          at += placed.text.runeLenAt(at)
          inc rank
        check abs(letter.x - places[rank]) <= APART_MOST


  test "a text breaks where the page breaks it":
    var line: Line
    for broken in TEXTS_BROKEN:
      checkpoint &"{broken.text} in {broken.width} px"
      let style = Style(size: broken.size, spacing: broken.spacing)
      var lines: seq[string]
      for part in line.breakLines(
        broken.faces.chosen, style, broken.text, broken.width, broken.scale, broken.should_cut
      ):
        lines.add broken.text[part].replace("|", "¦")
        check line.letters[0].at == 0
      check lines.join("|") == broken.lines


  test "a line is as tall as on the page, and its letters stand as deep":
    var line: Line
    for stood in LINES_STOOD:
      checkpoint &"{stood.text} at {stood.size} px, line {stood.line}, scale {stood.scale}"
      line.lay(
        stood.faces.chosen, Style(size: stood.size, line: stood.line), stood.text, stood.scale
      )
      check abs(line.height - stood.height) <= PIXELS_SAME
      check abs(line.baseline - stood.baseline) <= PIXELS_SAME
