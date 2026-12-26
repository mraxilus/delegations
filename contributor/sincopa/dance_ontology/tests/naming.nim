## Name state that pose of dance stands in, off its points alone, for laws of map and of rises.
##
##   Laws ask map whether it holds what two dances do, so this reads no part of map.
##     Heights and angles here are drawn half way between what states ask for.
##   Pose between two facings names none, since couple are on way from one to other there.
##   Two suites read it (`test_states`, `test_rises`), and library names no pose (Article IX.11).

{.experimental: "strictFuncs".}

import std/[math, options]

import ../couple/[ask, braid, figure, states]
import ../simulation/vector


const
  FACING_OFF* = degToRad(30.0)  ## Take dancer as at half turn within this, as map does.
  LOW_MOST = 1.34  ## Take joined hands under this as low: half way between two heights.
  HIGH_MOST = 1.63  ## Take them under this as high.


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
    let height = pose[link.grip+2]
    state.level[link] =
      if height < LOW_MOST: Level.Low elif height < HIGH_MOST: Level.High else: Level.Above
  for arm in Arm:
    if state.isRound(arm): state.is_wound[arm] = abs(figure.round(arm)) > 0.5
  if state.isAbove and state.hold.isTwo: state.crossed = figure.crossings.signed
  some(state)
