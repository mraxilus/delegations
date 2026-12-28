## Say what camera in room sees of couple: where place falls in picture, and what hides it.
##
##   Camera is object in room like any other: it stands somewhere, looks some way, and may move.
##     Lens is pinhole, so one number says how wide it sees.
##     Cost: phone bends straight lines near edges of its picture, and nothing here does.
##   This is first model of what film must show, before anything is learned from film.
##     Joint that body hides from every camera is one that some other source has to tell.
##   Picture is measured in its own height, from its middle: across to right, and down.
##     So size of picture in pixels is asked of nobody.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../couple/figure
import ../simulation/vector


type  #  Define camera, and what it sees of one place.
  Camera* = object  ## Define one camera as it stands at one moment.
    at*: Vector
    right*, up*, ahead*: Vector  ## Hold its own axes in room, each square to others.
    focal*: float  ## Hold how far picture lies from lens, in heights of picture.
    aspect*: float  ## Hold width of picture as share of its height.

  Seen* = object  ## Define where place falls in picture.
    across*, down*: float  ## Hold it from middle of picture, in heights of picture.
    far*: float  ## Hold how far ahead of camera it lies, in metres.


func initCamera*(at, target: Vector; opening, aspect: float): Camera =
  ## Stand camera level at place, looking at target, that sees so many radians from top to bottom.
  ##   Camera that looks straight up or down has no level, so it takes room's own right.
  let
    ahead = (target - at).unit.get((0.0, 1.0, 0.0))
    right = cross(ahead, (0.0, 0.0, 1.0)).unit.get((1.0, 0.0, 0.0))
  Camera(
    at: at, right: right, up: cross(right, ahead), ahead: ahead,
    focal: 0.5 / tan(0.5 * opening), aspect: aspect)


func rolled*(camera: Camera, by: float): Camera =
  ## Roll camera about way it looks, clockwise as it sees, as hand that holds it does.
  result = camera
  result.right = camera.right * cos(by) - camera.up * sin(by)
  result.up = camera.up * cos(by) + camera.right * sin(by)


func seen*(camera: Camera, place: Vector): Option[Seen] =
  ## Say where place falls in picture; none where it is behind camera, or outside picture.
  let
    off = place - camera.at
    far = dot(off, camera.ahead)
  if far <= 0.0: return none(Seen)
  let seen = Seen(
    across: dot(off, camera.right) / far * camera.focal,
    down: -dot(off, camera.up) / far * camera.focal,
    far: far)
  if abs(seen.down) > 0.5 or abs(seen.across) > 0.5 * camera.aspect: return none(Seen)
  some(seen)


func toRoom*(camera: Camera, seen: Seen): Vector =
  ## Find place in room that falls there in picture, so far ahead.
  camera.at + camera.ahead * seen.far + camera.right * (seen.across * seen.far / camera.focal) -
    camera.up * (seen.down * seen.far / camera.focal)


func hides*(figure: Figure; camera: Camera; place: Vector; clear: set[uint8] = {}): Option[int] =
  ## Name part of couple that stands between camera and place; none where nothing does.
  ##   Parts in `clear` hide nothing, as limb that joint itself is on: joint lies inside it.
  ##   Part hides place where line of sight passes nearer to its line than it is thick there.
  for i in 0..<figure.capsules.len:
    if uint8(i) in clear: continue
    template part: untyped = figure.capsules[i]
      ## Alias part, since `let` of object copies it.
    let
      near = closest(camera.at, place, figure.spots[part.a].at, figure.spots[part.z].at)
      thick = part.radius_a + (part.radius_z - part.radius_a) * near.u
    if near.gap < thick: return some(i)


func limbs*(figure: Figure, arm: Arm): set[uint8] =
  ## List parts that joint of arm lies inside: that arm, and hands that its own hand holds.
  for i in 0..<figure.capsules.len:
    let part = figure.capsules[i]
    if part.arm.isNone: continue
    if part.arm.get == arm: result.incl uint8(i)
    elif part.part == Part.Hand and figure.hold.link(arm).isSome and
        figure.hold.link(part.arm.get) == figure.hold.link(arm): result.incl uint8(i)
