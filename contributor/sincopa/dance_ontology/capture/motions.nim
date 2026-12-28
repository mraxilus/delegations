## Say what motion sensor on limb reads, off where that limb goes.
##
##   Sensor holds two instruments, and both speak in its own axes.
##     Pull is what springs inside it feel: change of its speed, and weight, which it cannot part.
##       So sensor at rest reads weight upward, and one that falls reads nothing.
##     Turn is how fast its axes turn, and about which of them.
##   This is first model of what sensor must read, before anything is learned from it.
##     Model that learns has to foretell better than this does off same pose.
##   Three moments of one limb give both, so error falls with square of time between them.
##     Cost: jolt that is shorter than that time is smoothed away, as heel that strikes floor.
##   Sensor drifts and is noisy, and nothing here is.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ../simulation/vector


const WEIGHT* = 9.81  ## Set pull of ground, in metres per second squared.


type  #  Define limb that carries sensor, and two instruments that sensor holds.
  Limb* = object  ## Define where limb with sensor on it is, and how it stands.
    at*: Vector  ## Hold place of sensor in room.
    axes*: array[3, Vector]  ## Hold its axes in room, each square to others, by right hand.

  Instrument* {.pure.} = enum  ## Define what sensor speaks of, each part of its stream.
    Pull,  ## Read in metres per second squared.
    Turn  ## Read in radians per second.


func initLimb*(at, along, side: Vector): Limb =
  ## Lay sensor on limb that runs one way, with its second axis toward side as far as that allows.
  ##   Side that runs along limb says nothing, so any square one is taken there.
  let
    first = along.unit.get((0.0, 0.0, -1.0))
    second = (side - first * dot(side, first)).unit.get(first.perpendicular)
  Limb(at: at, axes: [first, second, cross(first, second)])


func turned(a, z: Limb): Vector =
  ## Read turn that takes first stand of axes to second, as axis times angle, in room.
  ##   Half turn between two moments has no one axis, so limb is asked for more often than that.
  for k in 0..2: result = result + cross(a.axes[k], z.axes[k]) * 0.5
  let
    trace = dot(a.axes[0], z.axes[0]) + dot(a.axes[1], z.axes[1]) + dot(a.axes[2], z.axes[2])
    angle = arctan2(norm(result), (trace - 1.0) * 0.5)
  if norm(result) < 1e-12: return (0.0, 0.0, 0.0)
  result = result * (angle / norm(result))


func along(v: Vector, limb: Limb): Vector =
  ## Read way in room along axes of limb.
  (dot(v, limb.axes[0]), dot(v, limb.axes[1]), dot(v, limb.axes[2]))


func read*(before, now, after: Limb; step: float): array[Instrument, Vector] =
  ## Say what sensor reads now along its own axes, off limb so many seconds before and after.
  doAssert step > 0.0, &"Moments must lie apart; got `{step}` s."
  let
    pull = (before.at + after.at - now.at * 2.0) * (1.0 / (step * step)) + (0.0, 0.0, WEIGHT)
    turn = turned(before, after) * (0.5 / step)
  [Instrument.Pull: pull.along(now), Instrument.Turn: turn.along(now)]
