## Lay body where camera saw it: through lens of that camera, and on its sights.
##
##   Network that reads whole body off picture takes some lens, and seldom that of camera.
##     Its body covers right place in picture through its own lens alone.
##     So it goes farther off or nearer, by how two lenses differ (`relaid`).
##       Left out, body stands too tall in picture where lens of network is wider.
##       On blurred film it was 11% wider, and head and feet stood 7 to 10 cm too far out.
##         Measured 2026-12-27.
##   Height of camera is guessed off floor and off how tall dancers are, so it errs by some cm.
##     Model that knows how high feet stand then lifts body off its sights.
##     So body goes whole to where its sights have it (`sunk`), and what it moves up tells error.
##       Caller takes middle of that over film, takes it off height of camera, and asks model again.
##       On two films, camera goes up by 5 and 7 cm. Neck of read pose lies 5 to 7 cm off
##         reading without that, and under 2.5 cm with it. Measured 2026-12-27.
##   Rejected: letting model's place of whole dancer go in `poses` in place of this.
##     Body then left floor on couples that were measured, and their wrists got 5 to 6 mm worse.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ./[cameras, poses]
import ../simulation/vector


const
  CHANCE_LEAST = 0.8  ## Lay body by sights that are likelier right than this.
  SIGHTS_LEAST = 4  ## Lay no body by fewer sights, since one wrong one would lead them.
  SPAN_LEAST = 1e-6  ## Take sights as parallel where they pin place less than this.


func relaid*[P: enum](
  row: array[P, Vector]; camera: Camera; focal: float; middle: P
): array[P, Vector] =
  ## Lay body, that was read through lens `focal`, so far off that camera has it at same place.
  ##   Middle then falls just where it did, and each other part near there.
  ##     Cost: near body looks other through other lens, and moving it whole does not follow that.
  ##   With `focal`, caller says it in heights of picture, as `Camera.focal` is.
  doAssert focal > 0.0, &"Lens must have length; got `{focal}`."
  let
    far = dot(row[middle] - camera.at, camera.ahead)
    off = camera.ahead * (far * (camera.focal / focal - 1.0))
  for part in P: result[part] = row[part] + off


func sunk*[P: enum](row: array[P, Vector]; sights: array[P, Sight]): Option[Vector] =
  ## Find how far body moves whole to lie best on its sights.
  ##   None where too few sights are trusted, or where they run side by side and pin no place.
  var
    count = 0
    pins: array[3, Vector]  # Hold rows of matrix that sums what each sight pins.
    pull: Vector
  for part in P:
    let sight = sights[part]
    if sight.chance < CHANCE_LEAST: continue
    inc count
    let off = row[part] - sight.at
    pull = pull - (off - sight.way * dot(off, sight.way))
    for i, axis in [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)]:
      let axis: Vector = axis
      pins[i] = pins[i] + axis - sight.way * dot(axis, sight.way)
  if count < SIGHTS_LEAST: return none(Vector)

  # Solve three rows by their volumes (Cramer).
  let volume = dot(pins[0], cross(pins[1], pins[2]))
  if volume < SPAN_LEAST: return none(Vector)
  let answer = cross(pins[1], pins[2]) * pull.x + cross(pins[2], pins[0]) * pull.y +
    cross(pins[0], pins[1]) * pull.z
  some(answer * (1.0 / volume))
