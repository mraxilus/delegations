## Turn things in space by three axes that stand square to each other.
##
##   |-------------|--------------------------------------------------------------|
##   | Code        | Meaning                                                      |
##   |-------------|--------------------------------------------------------------|
##   | Axes        | where own three axes of thing point, in room                 |
##   | outward     | way in room of what is given in own axes of thing            |
##   | inward      | way in own axes of thing of what is given in room            |
##   | toAxes      | axes that turn of so many radians about its line leaves      |
##   | toTurn      | turn that leaves such axes, i.e. inverse of `toAxes`         |
##   | `*`         | axes of thing that stands so in other thing, which stands so |
##   |-------------|--------------------------------------------------------------|
##
##   Turn is one vector: its line is what thing turns about, and its length says by how much.
##   Three axes are kept, and no quaternion, since each use reads whole turn many times.
##     Cost: product of many drifts off square, by some 1e-16 each, so 1e-10 after million.

{.experimental: "strictFuncs".}

import std/math

import ../simulation/vector

export vector


type Axes* = array[3, Vector]  ## Define where own three axes of thing point, each one long.

const
  AXES_ROOM*: Axes = [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)]
    ## Hold axes of thing that stands as room does.
  TURN_LEAST = 1e-7  ## Take turn of fewer radians as so short that its sine is itself.


func outward*(axes: Axes, own: Vector): Vector {.inline.} =
  ## Read way in room of what is given in own axes.
  (axes[0].x * own.x + axes[1].x * own.y + axes[2].x * own.z,
   axes[0].y * own.x + axes[1].y * own.y + axes[2].y * own.z,
   axes[0].z * own.x + axes[1].z * own.y + axes[2].z * own.z)


func inward*(axes: Axes, way: Vector): Vector {.inline.} =
  ## Read way in own axes of what is given in room.
  (dot(axes[0], way), dot(axes[1], way), dot(axes[2], way))


func `*`*(outer, own: Axes): Axes {.inline.} =
  ## Stand thing in room that stands so in thing that itself stands so.
  [outer.outward(own[0]), outer.outward(own[1]), outer.outward(own[2])]


func flipped*(axes: Axes): Axes =
  ## Say how room stands in own axes of thing.
  [(axes[0].x, axes[1].x, axes[2].x), (axes[0].y, axes[1].y, axes[2].y),
   (axes[0].z, axes[1].z, axes[2].z)]


func toAxes*(turn: Vector): Axes =
  ## Turn thing that stood as room does.
  let angle = norm(turn)
  if angle < TURN_LEAST:
    for k in 0..2: result[k] = AXES_ROOM[k] + cross(turn, AXES_ROOM[k])
    return
  let
    axis = turn * (1.0 / angle)
    (c, s) = (cos(angle), sin(angle))
  for k in 0..2: result[k] = AXES_ROOM[k].spunBy(axis, c, s)


func toTurn*(axes: Axes): Vector =
  ## Read turn that leaves such axes; exact for less than half turn.
  let
    twice = (axes[1].z - axes[2].y, axes[2].x - axes[0].z, axes[0].y - axes[1].x)
    angle = arctan2(norm(twice), axes[0].x + axes[1].y + axes[2].z - 1.0)
  if angle < TURN_LEAST: twice * 0.5 else: twice * (angle / norm(twice))
