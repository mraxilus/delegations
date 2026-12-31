## Replicate sources that `colours.nim` names, and hold each promise of its header.
##   Models of warmth, of colour vision and of contrast live here, since rule itself needs none.

{.experimental: "strictFuncs".}

import std/[math, os, sequtils, strutils, unittest]
import ../../src/colours {.all.}
import ../../src/domains


type Vision = tuple[name: string, seen: Matrix]  ## Define one way of seeing colour, on linear sRGB.


const  #  Name files of repository, models and floors that tests read.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
  FOLDERS = @["abstand", "bangu", "common", "ronri", "sincopa", "curator"]
    ## List domains in order of table in GUIDE.md.
  VISIONS: array[4, Vision] = [
    ("full", [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]),
    ("without red cones", [
      [0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216],
      [-0.003882, -0.048116, 1.051998],
    ]),
    ("without green cones", [
      [0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413],
      [-0.011820, 0.042940, 0.968881],
    ]),
    ("without blue cones", [
      [1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602],
      [0.004733, 0.691367, 0.303900],
    ]),
  ]
    ## Hold how eye sees that lacks one kind of cone, at severity 1.0 (Machado and others, 2009).
    ##   Matrices are those of `colour/blindness/datasets/machado2010.py` of `colour-science`.
  STEP_SEEN = 0.02  ## Hold least difference in Oklab that eye sees (CSS Color 4, 14.2.1).
  CONTRAST_SHAPE = 3.0  ## Ask this of shape on its ground (WCAG 2.2, 1.4.11).
  CONTRAST_TEXT = 4.5  ## Ask this of text on its ground (WCAG 2.2, 1.4.3).


func toLinear(hex: string): Coordinates =
  ## Read colour of style sheet as linear sRGB.
  for i in 0..2:
    let x = hex[2*i+1 .. 2*i+2].parseHexInt / 255
    result[i] = if x <= 0.04045: x / 12.92 else: ((x + 0.055) / 1.055).pow(2.4)


func distance(a, b: Coordinates): float =
  ## Measure how far two colours stand apart.
  sqrt((a[0] - b[0])^2 + (a[1] - b[1])^2 + (a[2] - b[2])^2)


func contrast(a, b: string): float =
  ## Read contrast of two colours (WCAG 2.2, relative luminance and contrast ratio).
  func luminance(hex: string): float =
    ## Read share of white that colour gives off.
    let c = hex.toLinear
    0.2126*c[0] + 0.7152*c[1] + 0.0722*c[2]

  let (x, y) = (a.luminance, b.luminance)
  (max(x, y) + 0.05) / (min(x, y) + 0.05)


func colours(markup: string): seq[string] =
  ## Read each colour that picture names, in order.
  for i, c in markup:
    if c == '#' and i + 6 < markup.len and markup[i+1 .. i+6].allCharsInSet(HexDigits):
      result.add markup[i .. i+6]


func warmth(hex: string): float =
  ## Read how warm people call colour, i.e. −0.5 + 0.02 (C*)^1.07 cos(h − 50°) in CIELAB.
  ##   Equation 1 of https://shura.shu.ac.uk/514/.
  func f(t: float): float =
    ## Bend share of white as CIELAB does.
    if t > 216 / 24389: t.pow(1 / 3) else: (24389 / 27 * t + 16) / 116

  let
    xyz = LINEAR_TO_XYZ * hex.toLinear
    (x, y, z) = (f(xyz[0] / WHITE_SCREEN[0]), f(xyz[1]), f(xyz[2] / WHITE_SCREEN[2]))
    (a, b) = (500 * (x - y), 200 * (y - z))
  0.02 * hypot(a, b).pow(1.07) * cos(arctan2(b, a) - degToRad(50.0)) - 0.5



suite "Spaces":
  test "XYZ maps to Oklab as table of its author gives it":
    for (xyz, oklab) in [  # https://bottosson.github.io/posts/oklab/, last table.
      ([0.950, 1.000, 1.089], [1.000, 0.000, 0.000]),
      ([1.000, 0.000, 0.000], [0.450, 1.236, -0.019]),
      ([0.000, 1.000, 0.000], [0.922, -0.671, 0.263]),
      ([0.000, 0.000, 1.000], [0.153, -1.415, -0.449]),
    ]:
      checkpoint $xyz
      check xyz.toOklabFromXyz.distance(oklab) < 0.002
      check oklab.toXyz.distance(xyz) < 0.01


  test "hue and strength give place on plane, as pairs of examples in standard do":
    for (l, c, h, a, b) in [  # CSS Color 4, 9.4: `oklch()` and `oklab()` of same colours.
      (0.40101, 0.12332, 21.555, 0.1147, 0.0453), (0.59686, 0.15619, 49.7694, 0.1009, 0.1192),
      (0.65125, 0.13138, 104.097, -0.0320, 0.1274), (0.66016, 0.15546, 134.231, -0.1084, 0.1114),
      (0.72322, 0.12403, 247.996, -0.0465, -0.1150),
    ]:
      check Colour(lightness: l, strength: c, hue: h).toOklab.distance([l, a, b]) < 1e-4


  test "each colour that screen shows comes back from Oklab as it was":
    const steps = 15  # 16 values of each channel, both ends among them, 4096 colours.
    for r in 0..steps:
      for g in 0..steps:
        for b in 0..steps:
          let hex = "#" & [r, g, b].mapIt((17 * it).toHex(2).toLowerAscii).join
          if (LINEAR_TO_XYZ * hex.toLinear).toOklabFromXyz.toHex != hex:
            checkpoint hex
            fail()


  test "colour that screen cannot show loses strength, and keeps lightness and hue":
    for hue in countup(0, 345, 15):
      let
        wide = Colour(lightness: 0.6, strength: 0.4, hue: float(hue)).toOklab
        shown = (LINEAR_TO_XYZ * wide.toHex.toLinear).toOklabFromXyz
      checkpoint $hue
      check abs(shown[0] - wide[0]) < 0.01 and hypot(shown[1], shown[2]) < 0.4
      # Angle between both is small, where cross product of unit vectors is.
      let cross = (shown[1]*wide[2] - shown[2]*wide[1]) / (0.4 * hypot(shown[1], shown[2]))
      check abs(cross) < 0.03


  test "light turns white of screen into its own white":
    var cones = XYZ_TO_BRADFORD * WHITE_SCREEN
    for i, x in cones.mpairs: x *= LIGHT_BY_CONE[i]
    check (BRADFORD_TO_XYZ * cones).distance(WHITE_LIGHT) < 1e-9



suite "Set":
  test "light warms each colour of set, in pictures and on page":
    var count = 0
    for seed in SEEDS:
      for part in Tint:
        checkpoint seed.folder & " " & $part
        check seed.tint(part).warmed.warmth > seed.tint(part).toOklab.toHex.warmth
        inc count
    for theme in Theme:
      for shade in Shade:
        checkpoint $theme & " " & $shade
        let c = SHADES[theme][shade]
        check c.warmed.warmth > c.toOklab.toHex.warmth
        inc count
    check count == 44


  test "grounds of two domains look apart, also to person who lacks one kind of cone":
    for (name, seen) in VISIONS:
      for i in 0 ..< TINTS.len:
        for j in i + 1 ..< TINTS.len:
          func view(hex: string): Coordinates =
            ## Read colour in Oklab as this eye sees it.
            var linear = seen * hex.toLinear
            for x in linear.mitems: x = x.clamp(0.0, 1.0)
            (LINEAR_TO_XYZ * linear).toOklabFromXyz

          checkpoint name & ": " & TINTS[i].folder & " and " & TINTS[j].folder
          check TINTS[i].colours[Tint.Ground].view.distance(
            TINTS[j].colours[Tint.Ground].view) > 2 * STEP_SEEN


  test "light and accent of picture stand out from its ground, and deep stays part of it":
    let gold = GOLD.warmed
    for (folder, colours) in TINTS:
      checkpoint folder
      check contrast(colours[Tint.Light], colours[Tint.Ground]) >= CONTRAST_SHAPE
      check contrast(colours[Tint.Accent], colours[Tint.Ground]) >= CONTRAST_SHAPE
      check contrast(colours[Tint.Deep], colours[Tint.Ground]) < CONTRAST_SHAPE
      # One gold ties cards together, wherever it stands out from ground.
      check (colours[Tint.Accent] == gold) == (
        contrast(gold, colours[Tint.Ground]) >= CONTRAST_SHAPE)


  test "middle of grey ground stays grey, and each other one keeps strength of set":
    for seed in SEEDS:
      checkpoint seed.folder
      let (ground, middle) = (seed.ground, seed.tint(Tint.Middle))
      check middle.hue == ground.hue
      if seed.folder == "common": check middle.strength < STEP_SEEN
      else: check middle.strength == 0.092


  test "text of page reads on its ground in both looks":
    for theme in Theme:
      let background = SHADES[theme][Shade.Background].warmed
      for shade in [Shade.Ink, Shade.InkSecond, Shade.Muted, Shade.Link]:
        checkpoint $theme & " " & $shade
        check contrast(SHADES[theme][shade].warmed, background) >= CONTRAST_TEXT
      # Line and bare plate are seen on that ground, and link has one hue, which no domain takes.
      for shade in [Shade.Line, Shade.Bare]:
        checkpoint $theme & " " & $shade
        check contrast(SHADES[theme][shade].warmed, background) > 1.1
      check SHADES[theme][Shade.Link].hue == 259 and SEEDS.allIt(it.ground.hue != 259)



suite "Copies":
  test "each domain has its colours, and folder of none has no ground":
    check TINTS.mapIt(it.folder) == FOLDERS
    for folder in DOMAINS.mapIt(it.folder) & @[CURATOR]:
      checkpoint folder
      check folder.ground == TINTS[FOLDERS.find(folder)].colours[Tint.Ground]
    check "tools".ground == ""


  test "table in GUIDE.md holds what rule gives":
    let rows = readFile(ROOT / "GUIDE.md").splitLines.filterIt("| `#" in it).mapIt(it.strip)
    var wanted: seq[string]
    for (folder, colours) in TINTS:
      wanted.add "| " & folder & " | " & colours.mapIt("`" & it & "`").join(" | ") & " |"
    check rows == wanted


  test "each picture of curator project takes colours of its set alone, and stands on its ground":
    # Picture of domain bears name of its folder, and takes colours of that domain.
    var count = 0
    for path in walkFiles(ROOT / CURATOR / "*/pages/pictures/*.svg"):
      checkpoint path
      let
        name = path.splitFile.name
        folder = if name in FOLDERS: name else: CURATOR
        found = readFile(path).colours
      check found[0] == folder.ground
      check found.allIt(it in TINTS[FOLDERS.find(folder)].colours)
      inc count
    check count >= 3


  test "each domain has picture, which page of repository shows":
    for folder in FOLDERS:
      checkpoint folder
      check fileExists(ROOT / CURATOR / "overseer/pages/pictures" / folder & ".svg")


  test "style of each look names each colour of page once":
    for theme in Theme:
      check STYLES[theme].count(":") == ord(Shade.high) + 1
      for shade in Shade: check STYLES[theme].count("--" & $shade & ": #") == 1
