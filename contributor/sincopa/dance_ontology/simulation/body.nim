## Describe two bodies standing somewhere and facing some way, and where their
##   shoulders are.
##
##   Body is rig's stack of cylinders on vertical axis, so all it has of
##     its own is plan position and facing.  Facing accumulates: two
##     whole turns are not no turns to anyone counting them, and couple's
##     twist is read off difference.
##   Simulation has its own `Arm` and `Body` on purpose: ontology next door
##     has enums near these in meaning and this directory shares nothing with
##     it, so that what simulation says is evidence rather than echo.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[rig, vector]
from ../src/dance_ontology/measure import `*`, `+`, `-`, `/`, `=~`, cos, floorMod, Metres, Radians,
  sin, toRadians, Turns


type  #  Define two bodies, their arms and hands, and where each stands.
  Arm* {.pure.} = enum  ## Define one of body's two arms, from its own point of view.
    Left, Right

  Body* {.pure.} = enum  ## Define one of two bodies.
    One, Two

  Hand* = tuple[body: Body, arm: Arm]  ## Define name of one of four hands.

  Stance* = object  ## Define where one body stands and which way it is turned.
    centre*: tuple[x, y: float]  ## Hold plan position of its axis: point, so plain as `Vector`.
    facing*: Radians  ## Hold angle anticlockwise from x axis, laps and all.

  Axes* = object  ## Define body's own directions, in world terms.
    origin*: Vector  ## Locate axis at floor level.
    right*, fore*: Vector  ## Hold unit direction, horizontal.  Up is up.


func facing*(rig: Rig, apart: Metres): array[Body, Stance] =
  ## Stand two face to face, `apart` axis to axis: One at origin facing +y, Two along +y facing
  ##     back.
  [Stance(centre: (0.0, 0.0), facing: Radians(PI / 2.0)),
   Stance(centre: (0.0, float(apart)), facing: Radians(-PI / 2.0))]

func toAxes*(stance: Stance): Axes =
  ## Get body's own right and forward, in world.
  let
    c = cos(stance.facing)
    s = sin(stance.facing)
  Axes(origin: (stance.centre.x, stance.centre.y, 0.0), right: (s, -c, 0.0), fore: (c, s, 0.0))

func toBody*(axes: Axes, point: Vector): Vector =
  ## Put world point in body's own terms: x to its right, y forward, z up.
  let d = point - axes.origin
  (dot(d, axes.right), dot(d, axes.fore), d.z)

func toWorld*(axes: Axes, point: Vector): Vector =
  ## Put body's own terms back in world.
  axes.origin + axes.right * point.x + axes.fore * point.y + (0.0, 0.0, point.z)

func toWorldDirection*(axes: Axes, direction: Vector): Vector =
  ## Put direction in body's own terms back in world: `toWorld` without body's place.
  axes.right * direction.x + axes.fore * direction.y + (0.0, 0.0, direction.z)

func mirrored*(point: Vector): Vector = (-point.x, point.y, point.z)
  ## Mirror body's own terms: left arm is right arm here.

func side*(arm: Arm): float = (if arm == Arm.Right: 1.0 else: -1.0)
  ## Tell which way along body's right each arm's shoulder lies.

func armOther*(arm: Arm): Arm = (if arm == Arm.Left: Arm.Right else: Arm.Left)
  ## Get arm on other side of same body: one that mirror makes of this one.

func rootCollar*(rig: Rig, arm: Arm): Vector =
  ## Locate collarbone's inner end in body's own terms: at neck's side, on torso's top.
  (float(side(arm) * halfBreadth(rig, Part.Neck)), 0.0, float(rig.top[Part.Torso]))

func shoulder*(rig: Rig, stance: Stance, arm: Arm): Vector =
  ## Locate joint's centre in world.
  toWorld(stance.toAxes, (float(side(arm) * rig.shoulder_out), 0.0, float(rig.shoulder_up)))

func twist*(stances: array[Body, Stance]): Radians =
  ## Measure how far Two has turned relative to One, from face-to-face.
  stances[Body.Two].facing - stances[Body.One].facing + Radians(PI)

func turned*(stances: array[Body, Stance], who: Body, turns: Turns): array[Body, Stance] =
  ## Give stances with one body turned on its spot by `turns` whole turns,
  ##   anticlockwise seen from above.
  result = stances
  result[who].facing = result[who].facing + toRadians(turns)

func quartersTo*(stances: array[Body, Stance], who: Body): Option[int] =
  ## Tell where this body sees other, in whole quarter turns clockwise from its own
  ##   front: nought ahead, one at its right, two behind, three at its left.
  ##   Clockwise, so turning on spot to right steps through them in order.
  ##   None between quarters: body there sees other at no one side.
  let
    here = stances[who]
    there = stances[if who==Body.One: Body.Two else: Body.One]
    bearing = Radians(arctan2(there.centre.y - here.centre.y, there.centre.x - here.centre.x))
    quarters = floorMod(here.facing - bearing, Radians(2.0 * PI)) / Radians(PI / 2.0)
  if quarters =~ round(quarters): some(int(round(quarters)) mod 4)
  else: none(int)

func lifted*(point: Vector, delta_z: Metres): Vector = (point.x, point.y, point.z + float(delta_z))
  ## Raise point by `delta_z`.
