## Describe how what engine holds is put on canvas.
##   It says where each world point lands on screen, and in what order capsules are painted.
##   It says what each capsule is put down as.
##     Capsule with length is stroke between its ends with round caps, so its outline is stadium.
##     Capsule is disc where it has no length.
##
##   One place to say so, compiled for browser by `rig_view` and natively by its law.
##     Browsers disagree on stroke of no length: disc with round caps in one, nothing in another.
##     Face is sphere, capsule of no length, so it is disc on every browser.
##   Projection is orthographic on purpose.
##     Under it capsule's outline is exactly stadium.
##     Stadium is round capped line from one end to other, as wide as twice its radius.
##     So line drawn with round cap *is* shape, not likeness of it.
##     Under perspective it is not.
##     Drawing would then quietly stop being true at angles where it mattered most.

{.experimental: "strictFuncs".}

import std/[algorithm, math, strutils]

from ../simulation/vector import SCALE_BODY
from ../src/dance_ontology/measure import isNoughtSquare


const  #  Set longest dab, and steps from shade to light.
  DAB = 0.04  ## Set longest dab one capsule is painted in, metres: torso in eight, upper arm in
              ##     six, sphere in one.
  LEVELS* = 255  ## Set steps `Shades` mixes from shade to light.
    ##   Light between two steps takes nearer.
    ##     That moves each channel at most `0.5 * 255 / LEVELS` before rounding.
    ##     So it stays within one unit of exact mix, held by `test_drawn`.

type  #  Define points viewer projects, and pieces it paints.
  Spot* = tuple[x, y, z: float]  ## Define one point in world, metres, z up.
  Framing* = tuple[middle: array[3, float], reach: float]
    ## Define middle of what one entry covers, and half of how far it spreads.
  Seen* = tuple[x, y, depth: float]  ## Define point on screen: across, down, and depth toward eye.
  Drawn* = enum  ## Define what one capsule is put on canvas as.
    Stroke, Disc
  Piece* = tuple[capsule: int, a, z: Spot]
    ## Define part of capsule `capsule` put down as one stroke.
  Shades* = array[0..LEVELS, string]
    ## Define colour at each step from shade to light, mixed once for each scheme.


func seen*(point: Spot; azimuth, elevation: float; framing: Framing): Seen =
  ## Project one world point: screen across, screen down, and depth toward eye.
  ##   Screen's down is world's up negated: canvas counts y downward.
  ##     So point higher off floor has to come out smaller.
  ##     Signed other way, floor grid draws above dancers standing on it.
  let
    (cosine_azimuth, sine_azimuth) = (cos(azimuth), sin(azimuth))
    (cosine_elevation, sine_elevation) = (cos(elevation), sin(elevation))
    x = point.x - framing.middle[0]
    y = point.y - framing.middle[1]
    z = point.z - framing.middle[2]
  (x: -sine_azimuth * x + cosine_azimuth * y,
   y: cosine_azimuth * sine_elevation * x + sine_azimuth * sine_elevation * y -
       cosine_elevation * z,
   depth: cosine_azimuth * cosine_elevation * x + sine_azimuth * cosine_elevation * y +
       sine_elevation * z)


func drawnAs*(a, z: Spot): Drawn =
  ## Choose stroke between its two ends, and disc where they are one point.
  ##   One point at tolerance, at scale of body (`isNoughtSquare`).
  ##     Ends that part by rounding alone would be stroke of no length.
  ##     One browser draws such stroke as nothing.
  let long = (z.x - a.x) * (z.x - a.x) + (z.y - a.y) * (z.y - a.y) + (z.z - a.z) * (z.z - a.z)
  if isNoughtSquare(long, SCALE_BODY * SCALE_BODY): Drawn.Disc else: Drawn.Stroke


func along(a, z: Spot; t: float): Spot =
  ## Find point fraction `t` of way from `a` to `z`.
  (a.x + (z.x - a.x) * t, a.y + (z.y - a.y) * t, a.z + (z.z - a.z) * t)


func drawOrder*(
  capsules: openArray[tuple[a, z: Spot]]; azimuth, elevation: float; framing: Framing
): seq[Piece] =
  ## Cut every capsule in pieces no longer than `DAB`, in painter's order.
  ##   Furthest piece comes first, by depth of each piece's middle.
  ##   Equal depths keep engine's order.
  ##   Piece by its own depth goes under torso's top where it is below it.
  ##     Rejected: whole capsule by depth of its nearer end.
  ##       It paints upper arm over torso all way down, seen from near overhead (A05).
  ##   Two capsules through one another can still come out wrong way round within one piece.
  ##     Bodies are filtered not to.
  var keyed: seq[(float, Piece)]
  for i, capsule in capsules:
    let
      long = sqrt(
        (capsule.z.x - capsule.a.x)^2 + (capsule.z.y - capsule.a.y)^2 +
        (capsule.z.z - capsule.a.z)^2,
      )
      n = max(1, int(ceil(long / DAB)))
    for k in 0..<n:
      let
        a = along(capsule.a, capsule.z, float(k) / float(n))
        z = along(capsule.a, capsule.z, float(k + 1) / float(n))
        middle = along(capsule.a, capsule.z, (float(k) + 0.5) / float(n))
      keyed.add (seen(middle, azimuth, elevation, framing).depth, (capsule: i, a: a, z: z))
  keyed.sort(proc (p, q: (float, Piece)): int = cmp(p[0], q[0]))
  for entry in keyed: result.add entry[1]


func litAt*(fore: Seen, s: float): float =
  ## Measure how lit one body's side is at offset `s` across it, given where it faces on screen.
  ##   Offset runs from -1 at its back edge to 1 at its front edge.
  ##   Light runs from 0 dark to 1 light.
  ##   Each dancer is lit from their own front, as if they carried lamp on their chest.
  ##     Side of body toward where they face is light, and other side dark.
  ##     Body facing eye is light all over, and one facing away dark all over.
  ##     Rounded body's normal at that offset has that much of facing across
  ##         screen and rest toward eye.  Architect: see facing without chevrons on
  ##         floor and lines at shoulder height, which were noise.
  let across = sqrt(fore.x * fore.x + fore.y * fore.y)
  clamp(0.5 + 0.5 * (s * across + sqrt(max(0.0, 1.0 - s * s)) * fore.depth), 0.0, 1.0)


func lightAcross*(fore, axis: Seen): Seen =
  ## Find facing's image on screen as light runs across one piece whose screen axis is `axis`.
  ##   Its part along piece is dropped, so gradient runs square to piece.
  ##   So one piece meets next without seam.
  ##   Rejected: light along facing as it falls, which bands torso.
  ##     It centres each piece's gradient on its own middle.
  ##   Sphere has no axis and takes facing whole.
  let long = axis.x * axis.x + axis.y * axis.y
  if isNoughtSquare(long, SCALE_BODY * SCALE_BODY): return fore
  let t = (fore.x * axis.x + fore.y * axis.y) / long
  (x: fore.x - axis.x * t, y: fore.y - axis.y * t, depth: fore.depth)


func mixColours*(dark, light: string; t: float): string =
  ## Colour `t` of way from `dark` to `light`, each `#rrggbb`, as `rgb(r, g, b)`.
  var parts: seq[string]
  for k in 0..2:
    let
      a = float(parseHexInt(dark[1+2*k..2+2*k]))
      b = float(parseHexInt(light[1+2*k..2+2*k]))
    parts.add $int(round(a + (b - a) * t))
  "rgb(" & parts.join(", ") & ")"


func initShades*(dark, light: string): Shades =
  ## Build colour at each step from `dark` to `light`, so painting picks each stop and mixes none.
  for step in 0..LEVELS:
    result[step] = mixColours(dark, light, step / LEVELS)


func level*(lit: float): int =
  ## Find step of `Shades` nearest light `lit`, nought dark to one light.
  int(round(lit * float(LEVELS)))
