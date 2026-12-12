## Measure scalars and vectors in drawing's own conventions.
##
##   Bearings run clockwise from straight up page, because that is how pictures are read.
##   Coordinate y grows downward, as SVG's does.
##   Number is written with one decimal and no negative zero.
##     So two poses that are same pose emit same markup.
##     Cost of one decimal: two points less than one twentieth apart write as
##         one point.  Accepted -- at drawing scale that distance says nothing.

{.experimental: "strictFuncs".}

import std/[math, strutils]

import ../measure

export measure


type Point* = tuple  ## Define position on page, in SVG's own axes.
  x, y: float


func numeral*(value: float): string =
  ## Write one decimal and no negative zero, i.e. `-0.04` comes out as `0`.
  ##   Two poses that are same pose must emit same markup, not `0`
  ##       against `-0`.
  let written = formatFloat(value, ffDecimal, 1)
  if written in ["0.0", "-0.0"]:
    return "0"
  written.strip(leading = false, chars = {'0'})
         .strip(leading = false, chars = {'.'})

func numeral*(value: int): string = $value
  ## Write whole number as itself; only floats carry decimal machinery.


func coordinates*(point: Point): string = numeral(point.x) & " " & numeral(point.y)
  ## Write point as SVG path data expects it.


func polar*(centre_x, centre_y, radius: float; along: Degrees): Point =
  ## Get point at bearing, measured clockwise from straight up page.
  let angle = radians(along)
  (centre_x + radius * sin(angle), centre_y - radius * cos(angle))


func bearing*(delta_x, delta_y: float): Degrees =
  ## Get bearing of vector, in same clockwise-from-up convention.
  fromRadians(arctan2(delta_x, -delta_y))


func distance*(a, b: Point): float =
  ## Get straight distance between two points.
  sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y))


func wrap180*(angle: Degrees): Degrees =
  ## Take angle short way round, into (-180, 180].
  Degrees(floorMod(float(angle) + 180.0, 360.0) - 180.0)


func wrap360*(angle: Degrees): Degrees =
  ## Take angle clockwise from nought, into [0, 360).
  Degrees(floorMod(float(angle), 360.0))


func continuous*(angles: seq[Degrees]): seq[Degrees] =
  ## Say same turning without jump in it.
  ##   Each angle is taken short way from one before.
  ##     So sequence handed to animation is monotonic through half turn.
  ##     It does not step from 179 to -179.
  ##       Anything interpolating between two frames reads that step as most of one turn backwards.
  ##       It then draws body spinning wrong way.
  ##   Turning of no angle is no angle, i.e. empty in gives empty out.
  ##   First angle is taken from nought, which adds and subtracts exactly.
  for angle in angles:
    let previous = if result.len == 0: 0'deg else: result[^1]
    result.add previous + wrap180(angle - previous)


func turn*(point, about: Point; by: Degrees): Point =
  ## Rotate point about another, clockwise on page.
  let
    angle = radians(by)
    (delta_x, delta_y) = (point.x - about.x, point.y - about.y)
  (about.x + delta_x * cos(angle) - delta_y * sin(angle),
   about.y + delta_x * sin(angle) + delta_y * cos(angle))
