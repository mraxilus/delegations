## Derive each colour of home pages and of their pictures from few numbers, so all match as one set.
##   Architect asked for set that is slightly warmer and matches, and named hue of each domain
##       (#2008D5).
##   Rule has three steps:
##     Domain gives ground and accent of its pictures (`SEEDS`).
##       Hue of ground comes from Architect, and lightness from colour vision (below).
##       Accent is one gold, as Architect chose, but for ochre of `sincopa`.
##         Gold sinks into ochre, since both share hue, so that domain takes brown.
##     Other parts follow (`tint`).
##       Deep is shade of its ground. Middles share one strength, and so do lights, as nuance of
##           Natural Colour System is one across hues.
##         Middle of grey ground has less, since that strength would turn grey to tan.
##         Rule takes that idea alone, and no colour, code or table of that system.
##     One warm light falls on whole set (`warmed`), i.e. daylight of mid-morning, D55 of CIE.
##       It warms each colour and keeps relations between them, as one light in one room does.
##       Page takes same light for its ground, lines and text (`SHADES`).
##   Colours are in Oklab, whose steps look even: https://www.w3.org/TR/css-color-4/#ok-lab.
##   Sources, each with what it sets:
##     Warmth is model of Ou and Luo, highest at hue of 50 degrees: https://shura.shu.ac.uk/514/.
##       Test holds each colour to it, since light must warm every one.
##     Harmony of two colours is model of same paper: one hue, one strength and unlike lightness.
##       So deep and middle keep hue of their ground.
##       Schloss and Palmer found near same: similar hue, lower strength and unlike lightness
##           (https://pmc.ncbi.nlm.nih.gov/articles/PMC3037488).
##         They found that cooler pairs match better too, which speaks against warm set.
##       Cost: that model alone turns red to orange and greys purple, so it judged sets and
##           chose none.
##     Move is small, near one step that eye sees. Viewers of images preferred original to one moved
##         onto harmonic hues, and half of that move to all of it: https://arxiv.org/abs/1804.01225.
##   Grounds differ in lightness, so person with colour vision deficiency tells them apart.
##     Test holds that too, by model of Machado, Oliveira and Fernandes of 2009.
##   Rejected, each drawn first:
##     - Hue of each colour turned toward warm: blue and teal got loud, and harmony fell.
##     - Glaze of one amber over set: green and purple got muddy.
##     - One lightness and strength for all grounds: ochre became brown, and red lost its depth.
##     - Grey ground lighter than 0.32: eye without green cones takes it for green of `bangu`.
##     - Accent of its own hue for each domain: cards stood apart, and mint was cooler than rest.
##     - Ochre ground that carries gold, as burnt orange, dark ochre or umber, and gold as that
##           ground: Architect saw all four and kept bright ochre.
##   Cost: change of one number moves every picture that is drawn already.
##     So `GUIDE.md` holds result as table, which pictures copy, and test compares both.

{.experimental: "strictFuncs".}

import std/[math, strutils]


type  #  Define what rule takes and gives.
  Coordinates = array[3, float]  ## Define colour as three numbers of one space.
  Matrix = array[3, Coordinates]  ## Define linear map between two such spaces, by row.
  Colour = object  ## Define colour in Oklch, whose hue is in degrees.
    lightness*, strength*, hue*: float  ## Reach suite too, which builds colours of its own.

  Tint* {.pure.} = enum  ## Define parts that colours of picture play.
    Ground, Deep, Middle, Light, Accent

  Shade* {.pure.} = enum  ## Define parts that colours of page play, by name in its style sheet.
    Background = "bg", Ink = "ink", InkSecond = "ink-2", Muted = "muted", Line = "rule",
    Bare = "bare", Link = "link"

  Theme* {.pure.} = enum Light, Dark  ## Define look that viewer asks for.

  Seed = object  ## Define what domain chooses: ground and accent of its pictures.
    folder*: string  ## Name folder of domain; suite reads it, and `ground`.
    ground*, accent: Colour


const  #  Name spaces of colour and light, each by its source.
  LINEAR_TO_XYZ: Matrix = [
    [0.4123907992659595, 0.3575843393838780, 0.1804807884018343],
    [0.2126390058715104, 0.7151686787677559, 0.0721923153607337],
    [0.0193308187155918, 0.1191947797946259, 0.9505321522496608],
  ]
    ## Map linear sRGB to XYZ (CSS Color 4, Sample code).
  XYZ_TO_CONES: Matrix = [
    [0.8190224379967030, 0.3619062600528904, -0.1288737815209879],
    [0.0329836539323885, 0.9292868615863434, 0.0361446663506424],
    [0.0481771893596242, 0.2642395317527308, 0.6335478284694309],
  ]
    ## Map XYZ to cones of Oklab (CSS Color 4, Sample code).
  CONES_TO_OKLAB: Matrix = [
    [0.2104542683093140, 0.7936177747023054, -0.0040720430116193],
    [1.9779985324311684, -2.4285922420485799, 0.4505937096174110],
    [0.0259040424655478, 0.7827717124575296, -0.8086757549230774],
  ]
    ## Map cube roots of those cones to Oklab (CSS Color 4, Sample code).
  XYZ_TO_BRADFORD: Matrix = [
    [0.8951, 0.2664, -0.1614], [-0.7502, 1.7135, 0.0367], [0.0389, -0.0685, 1.0296]
  ]
    ## Map XYZ to cones in which eye adapts to light
    ##   (http://www.brucelindbloom.com/Eqn_ChromAdapt.html).
  WHITE_SCREEN: Coordinates = [0.95047, 1.0, 1.08883]
    ## Hold white of screen, D65 of ASTM E308-01, as same page gives it.
  WHITE_LIGHT: Coordinates = [0.95682, 1.0, 0.92149]
    ## Hold white of light that falls on set, D55 of ASTM E308-01, as same page gives it.
    ##   Light of 4800 K made greens olive, and one of 6000 K left most colours as they were.

const  #  Hold numbers of rule. Each was tuned on ten cards by model of harmony, then by eye.
  GOLD = Colour(lightness: 0.820, strength: 0.124, hue: 79)
    ## Hold accent before light, since one shared colour ties cards together.
    ##   Lighter than other parts, since dark yellow reads as mustard.
  BROWN = Colour(lightness: 0.345, strength: 0.124, hue: 45)
    ## Hold accent on ochre before light, since gold has contrast of 2.2 to 1 there.
  SEEDS = [
    Seed(
      folder: "abstand", ground: Colour(lightness: 0.446, strength: 0.064, hue: 213), accent: GOLD
    ),
    Seed(
      folder: "bangu", ground: Colour(lightness: 0.362, strength: 0.058, hue: 170), accent: GOLD
    ),
    Seed(
      folder: "common", ground: Colour(lightness: 0.300, strength: 0.004, hue: 60), accent: GOLD
    ),
    Seed(
      folder: "ronri", ground: Colour(lightness: 0.502, strength: 0.130, hue: 17), accent: GOLD
    ),
    Seed(
      folder: "sincopa", ground: Colour(lightness: 0.610, strength: 0.114, hue: 67), accent: BROWN
    ),
    Seed(
      folder: "curator", ground: Colour(lightness: 0.390, strength: 0.077, hue: 297), accent: GOLD
    ),
  ]
    ## Hold what each domain chooses, before light: teal, green, grey, red, ochre and purple.
    ##   Domains stand in order of table in `GUIDE.md`.
  SHADES: array[Theme, array[Shade, Colour]] = [
    Theme.Light: [
      Shade.Background: Colour(lightness: 0.985),
      Shade.Ink: Colour(lightness: 0.215),
      Shade.InkSecond: Colour(lightness: 0.415),
      Shade.Muted: Colour(lightness: 0.515),
      Shade.Line: Colour(lightness: 0.900),
      Shade.Bare: Colour(lightness: 0.930),
      Shade.Link: Colour(lightness: 0.470, strength: 0.125, hue: 259),
    ],
    Theme.Dark: [
      Shade.Background: Colour(lightness: 0.195),
      Shade.Ink: Colour(lightness: 0.945),
      Shade.InkSecond: Colour(lightness: 0.810),
      Shade.Muted: Colour(lightness: 0.690),
      Shade.Line: Colour(lightness: 0.320),
      Shade.Bare: Colour(lightness: 0.255),
      Shade.Link: Colour(lightness: 0.765, strength: 0.105, hue: 259),
    ],
  ]
    ## Hold colours of page before light: greys, and link in blue, which no domain has.



#[ Spaces of Colour ]#

func `*`(m: Matrix; v: Coordinates): Coordinates =
  ## Map coordinates through matrix.
  for i, row in m: result[i] = row[0]*v[0] + row[1]*v[1] + row[2]*v[2]


func inverse(m: Matrix): Matrix =
  ## Invert matrix by its cofactors, whose cyclic indices carry their signs.
  func cofactor(i, j: int): float =
    ## Read cofactor of entry.
    let (a, b, c, d) = ((i + 1) mod 3, (i + 2) mod 3, (j + 1) mod 3, (j + 2) mod 3)
    m[a][c]*m[b][d] - m[a][d]*m[b][c]

  var determinant = 0.0
  for j in 0..2: determinant += m[0][j] * cofactor(0, j)
  for i in 0..2:
    for j in 0..2: result[i][j] = cofactor(j, i) / determinant


const  #  Derive each way back.
  XYZ_TO_LINEAR = LINEAR_TO_XYZ.inverse  ## Map XYZ to linear sRGB.
  CONES_TO_XYZ = XYZ_TO_CONES.inverse  ## Map cones of Oklab to XYZ.
  OKLAB_TO_CONES = CONES_TO_OKLAB.inverse  ## Map Oklab to cube roots of cones.
  BRADFORD_TO_XYZ = XYZ_TO_BRADFORD.inverse  ## Map cones of adaptation to XYZ.
  LIGHT_BY_CONE = block:
    ## Hold how much more or less each cone gets under light than under white of screen.
    let (before, after) = (XYZ_TO_BRADFORD * WHITE_SCREEN, XYZ_TO_BRADFORD * WHITE_LIGHT)
    [after[0] / before[0], after[1] / before[1], after[2] / before[2]]


func toOklab(c: Colour): Coordinates =
  ## Spell colour by its place on plane of hues.
  let angle = c.hue.degToRad
  [c.lightness, c.strength * angle.cos, c.strength * angle.sin]


func toXyz(oklab: Coordinates): Coordinates =
  ## Map Oklab to XYZ.
  var cones = OKLAB_TO_CONES * oklab
  for x in cones.mitems: x = x * x * x
  CONES_TO_XYZ * cones


func toOklabFromXyz(xyz: Coordinates): Coordinates =
  ## Map XYZ to Oklab.
  ##   Root keeps sign of cone, since colour that no screen shows can have negative one.
  var cones = XYZ_TO_CONES * xyz
  for x in cones.mitems: x = x.abs.pow(1 / 3).copySign(x)
  CONES_TO_OKLAB * cones


func toHex(oklab: Coordinates): string =
  ## Spell colour as style sheet does, with strength cut to what screen can show.
  ##   Cut keeps lightness and hue, in steps of hundredth that no eye sees.
  const edge = 1e-4  # Rounding of this size changes no channel.
  var linear: Coordinates
  for percent in countdown(100, 0):
    let part = percent / 100
    linear = XYZ_TO_LINEAR * [oklab[0], oklab[1] * part, oklab[2] * part].toXyz
    if min(linear) >= -edge and max(linear) <= 1 + edge: break
  result = "#"
  for x in linear:
    let
      channel = x.clamp(0.0, 1.0)
      encoded = if channel <= 0.0031308: 12.92 * channel else: 1.055*channel.pow(1 / 2.4) - 0.055
    result.add int(round(255 * encoded)).toHex(2).toLowerAscii



#[ Rule ]#

func warmed(c: Colour): string =
  ## Spell colour as warm light shows it.
  var cones = XYZ_TO_BRADFORD * c.toOklab.toXyz
  for i, x in cones.mpairs: x *= LIGHT_BY_CONE[i]
  (BRADFORD_TO_XYZ * cones).toOklabFromXyz.toHex


func tint(seed: Seed; part: Tint): Colour =
  ## Derive colour of picture from what its domain chooses.
  ##   Three runs of search over model of harmony gave these numbers, alike to two digits.
  ##     Search kept hue of each domain, and let no colour turn cooler by more than trace.
  let ground = seed.ground
  case part
  of Tint.Ground: ground
  of Tint.Deep:  # Shade of ground, so it keeps depth of that ground.
    Colour(lightness: 0.81 * ground.lightness, strength: 0.85 * ground.strength, hue: ground.hue)
  of Tint.Middle:  # Ground of more lightness lifts it by part of that, so both stay apart.
    Colour(
      lightness: 0.69 + 0.40*(ground.lightness - 0.40), strength: min(0.092, 2 * ground.strength),
      hue: ground.hue
    )
  of Tint.Light: Colour(lightness: 0.961, strength: 0.014, hue: ground.hue)
  of Tint.Accent: seed.accent


func ground*(folder: string): string =
  ## Read ground that pictures of domain stand on; empty where no domain has that folder.
  ##   Curator projects count as one domain here, as page of repository shows them.
  for seed in SEEDS:
    if seed.folder == folder: return seed.tint(Tint.Ground).warmed


const  #  Derive each colour as koch compiles.
  TINTS* = block:
    ## Hold five colours of each domain, by its folder, in order of table in `GUIDE.md`.
    var tints: array[SEEDS.len, tuple[folder: string, colours: array[Tint, string]]]
    for i, seed in SEEDS:
      tints[i].folder = seed.folder
      for part in Tint: tints[i].colours[part] = seed.tint(part).warmed
    tints
  STYLES* = block:
    ## Hold colours of page as declarations of its style sheet, by look.
    var styles: array[Theme, string]
    for theme in Theme:
      for shade in Shade:
        if shade != Shade.low: styles[theme].add ' '
        styles[theme].add "--" & $shade & ": " & SHADES[theme][shade].warmed & ";"
    styles
