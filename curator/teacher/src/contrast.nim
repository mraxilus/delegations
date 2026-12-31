## Tell how far two colours stand apart for eye, as WCAG 2.2 defines contrast ratio.
##   Authority: Web Content Accessibility Guidelines (WCAG) 2.2, W3C Recommendation of
##       12 December 2024, https://www.w3.org/TR/WCAG22/.
##     Its glossary defines both quantities, and three criteria say which ratio is enough.
##
##   |-------------|----------------------------------------|----------------------------|
##   | Here        | In WCAG 2.2                            | Where                      |
##   |-------------|----------------------------------------|----------------------------|
##   | `Coded`     | R8bit, G8bit, B8bit                    | relative luminance, Note 1 |
##   | `linear`    | R, G, B                                | relative luminance, Note 1 |
##   | `luminance` | L = 0.2126 R + 0.7152 G + 0.0722 B     | relative luminance, Note 1 |
##   | `contrast`  | (L1 + 0.05) / (L2 + 0.05)              | contrast ratio             |
##   | `isLarge`   | 18 point, or 14 point bold             | large scale (text)         |
##   | `Criterion` | Success Criterion 1.4.3, 1.4.6, 1.4.11 | Guideline 1.4              |
##   |-------------|----------------------------------------|----------------------------|
##
##   Colour is that of sRGB with eight bits for each light, as page codes it.
##     Cost: colour of wider space has no value here.
##   Module imports nothing of project, so project that shows words copies it alone.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/math


type  #  Define colour, and criteria that ask for contrast.
  Light* {.pure.} = enum  ## Define three lights of screen, in order that code gives them.
    Red
    Green
    Blue

  Coded* = array[Light, uint8]  ## Define colour by level of each light.

  Criterion* {.pure.} = enum  ## Define success criteria on contrast.
    Minimum = "1.4.3"  ## Ask it of text, at level AA.
    Enhanced = "1.4.6"  ## Ask more of text, at level AAA.
    Part = "1.4.11"  ## Ask it of each part of control or figure that person needs, at level AA.

const  #  Fix numbers of authority.
  LUT_WEIGHT_BY_LIGHT: array[Light, float] = [
    Light.Red: 0.2126, Light.Green: 0.7152, Light.Blue: 0.0722
  ]
    ## Hold share of each light in relative luminance.
  LEVEL_LINEAR = 0.04045
    ## Bound share of light up to which its code is linear.
    ##   Editions before May 2021 say 0.03928, and no level of eight bits lies between both.
  PIXELS_POINT = 4 / 3  ## Count pixels of CSS in one point, i.e. 96 / 72.
  POINTS_LARGE = 18  ## Count points from which text is large.
  POINTS_LARGE_BOLD = 14  ## Count points from which bold text is.
  WEIGHT_BOLD = 700  ## Give weight of font from which CSS calls it bold.



#[ Quantities ]#

func linear(level: uint8): float =
  ## Give light that level of code stands for, from 0 to 1.
  let share = float(level) / 255
  if share <= LEVEL_LINEAR: share / 12.92 else: pow((share + 0.055) / 1.055, 2.4)


func luminance*(colour: Coded): float =
  ## Give relative luminance, i.e. L: 0 for darkest black, and 1 for lightest white.
  for light, level in colour: result += LUT_WEIGHT_BY_LIGHT[light] * level.linear


func contrast*(a, b: Coded): float =
  ## Give contrast ratio, from 1 for one colour twice to 21 for black and white.
  ##   Order of colours says nothing, since lighter one goes first by itself.
  let (l_a, l_b) = (a.luminance, b.luminance)
  (max(l_a, l_b) + 0.05) / (min(l_a, l_b) + 0.05)



#[ Criteria ]#

func isLarge*(pixels: float, weight: int): bool =
  ## Tell whether text of that size in pixels of CSS, and of that weight, is large scale.
  ##   WCAG gives no weight for bold, so weight is that of CSS.
  ##   Cost: size that WCAG calls equivalent for Chinese, Japanese and Korean is not known here.
  let points = (if weight >= WEIGHT_BOLD: POINTS_LARGE_BOLD else: POINTS_LARGE)
  pixels >= float(points) * PIXELS_POINT


func ratioLeast*(criterion: Criterion, is_large = false): float =
  ## Give least contrast ratio that criterion asks for; large text needs less.
  ##   Cost: caller leaves out what criterion exempts, as logotype or part that is off.
  case criterion
  of Criterion.Minimum: (if is_large: 3.0 else: 4.5)
  of Criterion.Enhanced: (if is_large: 4.5 else: 7.0)
  of Criterion.Part: 3.0
