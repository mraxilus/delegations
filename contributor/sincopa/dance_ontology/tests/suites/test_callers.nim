## Hold what `capture/poses` exports to caller who sees that alone, as app or program does.
##   Suite of its own, since `test_poses` imports what module keeps private as well.
##     Name that only module sees can then stand in generic routine, and nobody else builds it.

{.experimental: "strictFuncs".}

import std/[options, unittest]

import ../../capture/poses
import ../../simulation/vector


type Part {.pure.} = enum  #  Define forearm, and hand of other that it holds.
  Elbow, Hand, Held


const
  MOMENTS = 5
  BONES = [Bone[Part](base: Part.Elbow, tip: Part.Hand, length: 0.3)]
  SOLIDS = [
    Solid[Part](base: Part.Elbow, tip: Part.Hand, thick: 0.04),
    Solid[Part](base: Part.Held, tip: Part.Held, thick: 0.02)]
  FOOTINGS = [Footing[Part](
    feet: [Part.Elbow, Part.Held], shares: [Part.Elbow: 0.5, Part.Hand: 0.5, Part.Held: 0.0])]
  CAMERA: Vector = (0.0, -4.0, 1.4)
  PLACES: array[Part, Vector] = [
    Part.Elbow: (0.0, 0.0, 1.2), Part.Hand: (0.3, 0.0, 1.2), Part.Held: (0.3, 0.0, 1.32)]
    ## Stand arm still, so that every source can agree.


suite "Internal: Callers":
  test "caller who sees exported names alone tells window every source, and settles it":
    var window = initWindow(
      MOMENTS, BONES, straps = [0], pairs = [[Part.Hand, Part.Held]], solids = SOLIDS,
      aparts = [[0, 1]], footings = FOOTINGS)
    check window.len == MOMENTS
    for i in 0..<MOMENTS:
      var
        row: Row[Part, 3]
        sights: array[Part, Sight]
      for part, at in PLACES:
        row[part] = some(Reading[3](
          trust: toTrust(0.05), value: [float32(at.x + 0.05), float32(at.y), float32(at.z)]))
        sights[part] = Sight(at: CAMERA, way: (at - CAMERA).unit.get, chance: 0.9)
      window.guess(i, row)
      window.see(0, i, sights)
      window.point(0, i, some((1.0, 0.0, 0.0)))
      window.join(0, i, 0.9)
      if i in 1..MOMENTS - 2: window.feel(Part.Hand, i, some((0.0, 0.0, 0.0)))
    window.settle
    for i in 0..<MOMENTS:
      let value = window[i][Part.Hand].get.value
      check abs(float(value[0]) - PLACES[Part.Hand].x) < 0.04  # Guess alone stands 5 cm off.
