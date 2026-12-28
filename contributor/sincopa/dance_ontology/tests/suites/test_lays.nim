## Hold bodies that are laid where camera saw them to pictures that camera took.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]

import ../../capture/[cameras, lays, poses]
import ../../simulation/vector


type Part {.pure.} = enum  #  Define parts of one body, from its head to its feet.
  Head, Left, Right, Hip, Knee, Foot


const
  BODIES = 200  ## Lay so many bodies in each law.
  HEIGHTS: array[Part, float] = [1.7, 1.2, 1.1, 0.95, 0.5, 0.1]  ## Stand each part so high.
  SAME = 1e-6  ## Take two places as one within this, in metres.


func drawn(rng: var Rand): array[Part, Vector] =
  ## Draw body that stands about middle of room.
  for part, height in HEIGHTS:
    result[part] = (rng.rand(-0.4..0.4), rng.rand(-0.4..0.4), height + rng.rand(-0.1..0.1))


func stood(rng: var Rand): Camera =
  ## Stand camera some metres off body, looking at it.
  initCamera(
    (rng.rand(-1.0..1.0), -rng.rand(2.5..5.0), rng.rand(0.9..1.9)), (0.0, 0.0, 1.0),
    degToRad(rng.rand(60.0..85.0)), 1.6)


func sighted(row: array[Part, Vector], camera: Camera): array[Part, Sight] =
  ## Say what camera sees of body, each part right.
  for part, at in row:
    result[part] = Sight(at: camera.at, chance: 0.95, way: (at - camera.at).unit.get)


func miss(a, b: Seen): float = hypot(a.across - b.across, a.down - b.down)
  ## Measure how far two places of picture lie apart, in heights of picture.


suite "Internal: Lays":
  test "body read through other lens covers its own place in picture again, once relaid":
    var
      rng = initRand(2301)
      count = 0
      plain, laid = 0.0
    for _ in 0..<BODIES:
      let
        (camera, row) = (rng.stood, rng.drawn)
        focal = camera.focal * rng.sample([0.85, 0.9, 1.1, 1.15])
      var other = camera
      other.focal = focal
      let moved = row.relaid(camera, focal, Part.Hip)
      if other.seen(row[Part.Hip]).isNone: continue
      check miss(camera.seen(moved[Part.Hip]).get, other.seen(row[Part.Hip]).get) < SAME
      for part in Part:
        let (right, before, after) = (
          other.seen(row[part]), camera.seen(row[part]), camera.seen(moved[part]))
        if right.isNone or before.isNone or after.isNone: continue
        inc count
        plain += miss(before.get, right.get)
        laid += miss(after.get, right.get)
    checkpoint $(count, plain, laid)
    check count > BODIES * 3
    check laid < 0.2 * plain


  test "lens with no length lays no body":
    # It threw body infinitely far (2026-12-28).
    var rng = initRand(2304)
    let (camera, row) = (rng.stood, rng.drawn)
    for focal in [0.0, -0.8, NaN]:
      expect AssertionDefect: discard row.relaid(camera, focal, Part.Hip)


  test "body that was moved whole goes back onto its sights, whatever wrong ones say":
    var rng = initRand(2302)
    for _ in 0..<BODIES:
      let
        (camera, row) = (rng.stood, rng.drawn)
        off: Vector = (rng.rand(-0.3..0.3), rng.rand(-0.3..0.3), rng.rand(-0.3..0.3))
      var
        sights = row.sighted(camera)
        moved = row
      for at in moved.mitems: at = at + off
      sights[Part.Left] = Sight(at: camera.at, chance: 0.5, way: (0.0, 0.0, 1.0))
      check distance(moved.sunk(sights).get, -off) < SAME


  test "sights that are few, or that run side by side, pin no place":
    var rng = initRand(2303)
    let (camera, row) = (rng.stood, rng.drawn)
    var few, beside = row.sighted(camera)
    for part in [Part.Head, Part.Left, Part.Right]: few[part].chance = 0.0
    for sight in beside.mitems: sight.way = (0.0, 1.0, 0.0)
    check row.sunk(few).isNone
    check row.sunk(beside).isNone
