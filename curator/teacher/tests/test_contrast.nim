discard """
action: run
targets: "c js"
cmd: "nim $target --hints:off -d:testing $options $file"
"""
## Replicate definitions and criteria of WCAG 2.2 on contrast; page runs them as script too.
##   Suites are named after terms of its glossary and its criteria, and tests after their notes.
##     Comment after each check names note or sentence that it holds (Article IX.1).
##     Text was read at https://www.w3.org/TR/WCAG22/, edition of 12 December 2024.
##   Reference writes formula of Note 1 again, as authority prints it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, unittest]

import ../src/contrast


const  #  Fix samples, and both ends of colours.
  SAMPLES = 2_000  ## Count random pairs of colours.
  BLACK = [0'u8, 0, 0]
  WHITE = [255'u8, 255, 255]

func `=~`(a, b: float): bool = abs(a - b) <= 1e-9 * max(1.0, max(abs(a), abs(b)))
  ## Compare numbers within tolerance of rounding.


proc colourRandom(): Coded =
  ## Give random colour.
  for level in result.mitems: level = uint8(rand(255))


func lightReference(share, bound: float): float =
  ## Give R of RsRGB as Note 1 prints it, with bound of its edition.
  if share <= bound: share / 12.92 else: ((share + 0.055) / 1.055).pow(2.4)


randomize(0)



suite "Relative luminance":
  test "Definition":
    check luminance(BLACK) =~ 0  # "normalized to 0 for darkest black"
    check luminance(WHITE) =~ 1  # "and 1 for lightest white"


  test "Note 1":
    for level in 0'u8..255'u8:  # Every level of each light.
      let light = lightReference(float(level) / 255, 0.04045)
      check luminance([level, 0, 0]) =~ 0.2126 * light  # L = 0.2126 * R + …
      check luminance([0'u8, level, 0]) =~ 0.7152 * light  # … + 0.7152 * G + …
      check luminance([0'u8, 0, level]) =~ 0.0722 * light  # … + 0.0722 * B
    for _ in 0..<SAMPLES:
      let c = colourRandom()
      check luminance(c) =~ luminance([c[Light.Red], 0, 0]) + luminance([0'u8, c[Light.Green], 0]) +
          luminance([0'u8, 0, c[Light.Blue]])  # L is sum of its lights


  test "Note 2":
    for level in 0'u8..255'u8:
      let share = float(level) / 255
      check lightReference(share, 0.03928) == lightReference(share, 0.04045)  # "no … effect"



suite "Contrast ratio":
  test "Definition":
    for _ in 0..<SAMPLES:
      let
        (a, b) = (colourRandom(), colourRandom())
        (l1, l2) = (max(a.luminance, b.luminance), min(a.luminance, b.luminance))
      check contrast(a, b) =~ (l1 + 0.05) / (l2 + 0.05)  # L1 is lighter one
      check contrast(a, b) == contrast(b, a)  # order of colours says nothing


  test "Note 1":
    check contrast(BLACK, WHITE) =~ 21  # "can range from 1 to 21"
    for _ in 0..<SAMPLES:
      let (a, b) = (colourRandom(), colourRandom())
      check contrast(a, a) =~ 1  # "from 1"
      check contrast(a, b) >= 1 and contrast(a, b) <= 21 + 1e-9  # "1:1 to 21:1"



suite "Large scale (text)":
  test "Definition":
    check isLarge(24, 400) and not isLarge(23.9, 400)  # "at least 18 point", i.e. 24 px
    check isLarge(18.7, 700) and not isLarge(18.6, 700)  # "or 14 point bold", i.e. 18 2/3 px
    check isLarge(18.7, 900) and not isLarge(18.7, 699)  # CSS: `bold` is weight 700, or heavier



suite "Success Criterion":
  test "1.4.3 Contrast (Minimum)":
    check ratioLeast(Criterion.Minimum) == 4.5  # "at least 4.5:1"
    check ratioLeast(Criterion.Minimum, is_large = true) == 3  # Large Text: "at least 3:1"


  test "1.4.6 Contrast (Enhanced)":
    check ratioLeast(Criterion.Enhanced) == 7  # "at least 7:1"
    check ratioLeast(Criterion.Enhanced, is_large = true) == 4.5  # Large Text: "at least 4.5:1"


  test "1.4.11 Non-text Contrast":
    check ratioLeast(Criterion.Part) == 3  # "at least 3:1 against adjacent color(s)"
