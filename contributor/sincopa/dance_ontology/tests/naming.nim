## Name state that pose of dance stands in, off its points alone, for laws of map and of rises.
##
##   Laws ask map whether it holds what two dances do, so this reads no part of map.
##     Angles here are drawn half way between what states ask for.
##   Pose between two facings names none, since couple are on way from one to other there.
##   Two suites read it (`test_states`, `test_rises`), and library names no pose (Article IX.11).

{.experimental: "strictFuncs".}

import std/[math, options]

import ../couple/[ask, braid, figure, states]
import ../simulation/vector


const
  FACING_OFF* = degToRad(30.0)  ## Take dancer as at half turn within this, as map does.


func levelRead*(figure: Figure, height: float): Level =
  ## Read level off joints, as Architect ruled: from shoulders to top of head is high.
  ##   Read here off points of figure, and not by `ask.level`.
  var (shoulders, top) = (Inf, Inf)
  for who in Dancer:
    let chest = figure.chests[who]
    shoulders = min(shoulders, chest.root.z + chest.up.z * (UP_SHOULDER - HEIGHT_BEND) *
      figure.stature[who])
  for capsule in figure.capsules:
    if capsule.part != Part.Head: continue
    top = min(top, max(figure.spots[capsule.a].at.z, figure.spots[capsule.z].at.z) +
      capsule.radius_z)
  if height < shoulders: Level.Low elif height > top: Level.Above else: Level.High


func named*(figure: Figure, pose: Pose): Option[State] =
  ## Name state of couple as placed, where each dancer is near half turn from other.
  # Read which side each dancer turns to other.
  var state = State(hold: figure.hold)
  for who in Dancer:
    let
      own = figure.chests[who]
      there = figure.chests[Dancer(1 - ord(who))].root - own.root
      ahead = dot((there.x, there.y, 0.0).unit.get, own.fore)
    state.is_away[who] = ahead < 0.0
    if abs(ahead) < cos(FACING_OFF): return

  # Read height of each connection, then how each arm lies.
  for link in Side:
    if state.hold[link].isNone: continue
    state.level[link] = figure.levelRead(pose[link.grip+2])
  for arm in Arm:
    if state.isRound(arm): state.is_wound[arm] = abs(figure.round(arm)) > 0.5
  if state.isAbove and state.hold.isTwo: state.crossed = figure.crossings.signed
  some(state)
