## Say what couple are asked: hold, turn of each dancer, height of each connection.
##   Then lay out guide: heights, and where lead carries joined hands.
##
##   Ask is in words of project, and guide in metres.
##     One table turns first into second, here alone.
##   Turn of each dancer is counted from Face-to-face, so two numbers give every facing.
##     Orbit is partner at centre turning other way, as Architect ruled, so it needs no ask.
##   Level is read off body, as Architect ruled: under shoulders is low, from there to top of head
##       is high, and over top of head is above.
##   Turn led above brings hands down between couple when they are Face-to-face, where they rest.
##     Architect ruled so: hands stay above heads from quarter turn away.
##     Hand leads forward off crown first, and only then down.
##       Lowered straight, it lands behind neck, which is wrap that nobody led.
##     Hands that rest there are not above, so state that is asked for above keeps them up
##         (`Ask.is_raised`).
##   Connection held low or high keeps its height at every facing.
##     So turning winds arm round body, and wraps and locks need no code of their own.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector
import ./figure


type  #  Define height of connection, what is asked, and guide solver follows.
  Carry* = tuple[elbow, wrist: Vector]
    ## Define where arm is kept: out from shoulder, ahead and up, for `HUMAN` size.

  Level* {.pure.} = enum  ## Define height connection is carried at.
    Low,  ## Hold joined hands under shoulders.
    High,  ## Hold them over shoulders, and under top of head.
    Above  ## Hold them over top of head.

  Ask* = object  ## Define what couple are asked to stand as.
    hold*: Hold
    level*: array[Side, Level]
    turned*: array[Dancer, float]
    is_raised*: bool  ## Say whether hands held above stay over heads Face-to-face too.
    beside*: array[Arm, float]
      ## Say on which side of own head hand held high lies, where it is behind it: `hand` of side.
      ##   Nought where nobody asks.

  Guide* = object  ## Define heights each grip keeps to, and where lead carries it.
    turned*: array[Dancer, float]
    stoops*: Stoops
    waists*: array[Dancer, float]  ## Hold how far each chest is asked to turn on its hips.
    firm_waist*: float  ## Hold how firmly it is kept there.
    floor*, ceiling*: array[Side, float]
    seat*: array[Side, Vector]  ## Hold place grip is drawn to.
    pull*: array[Side, float]  ## Hold how firmly it is drawn there; nought where it is not.
    pull_up*: array[Side, float]  ## Hold how firmly it is drawn to that height.
    beside*: array[Arm, float]
      ## Hold side of own head that grip keeps to where it is behind it, and nought for either.
    front*: float  ## Bound how far grips stay from dancer who turns, toward partner.
    is_led*: bool  ## Say whether `front` binds: only where every connection is above.
    center*: Dancer  ## Name dancer who turns, whose crown grips are carried over.
    apart*, aside*: float  ## Hold where follow is asked to stand.
    is_placed*: bool  ## Say whether follow is held there, or only eased there.
    firm_place*: float  ## Hold how much more firmly than score holds them, for each metre.
    carry*: array[Arm, Carry]  ## Hold where each arm is kept.
    depth*: array[Arm, float]  ## Hold how far past its wrist hand touches what it holds.
    firm_carry*: array[Arm, float]  ## Hold how firmly it is kept there; nought where hold decides.
    told*: array[Arm, float]
      ## Hold how far score says where arm is, from nought to one.
      ##   Comfort of shoulder and elbow draws told arm nowhere; held wrist is still eased straight.
    meeting*: array[Side, float]  ## Hold how firmly two hands about to meet are drawn together.
    landing*: array[Arm, float]  ## Hold how firmly hand is drawn to where it is about to rest.
    leaning*: array[Arm, array[Lower, float]]
      ## Hold how firmly forearm, and heel of hand, is drawn onto trunk of partner.
    wider*: float
      ## Hold how much further inside its end each joint of arm and waist is kept than `MARGIN`.
      ##   Nought but where map asks whether pose exists that leaves more room (`states.WIDER`).
    is_folded*: array[Arm, bool]
      ## Say whether arm is in high lock: its shape folds elbow and wrist, so `wider` spares them.

const  #  Set heights of levels, and angles at which hands come forward and down.
  CLEAR_LEVEL = 0.03  ## Ask for hands so far inside their level: solver asks, and does not hold.
  FLOOR: array[Level, float] = [0.90, UP_SHOULDER + CLEAR_LEVEL, 1.75]
  CEILING: array[Level, float] = [UP_SHOULDER - CLEAR_LEVEL, TOP_HEAD - CLEAR_LEVEL, 2.02]
  FLOOR_REST = 1.00  ## Bound how low hands held above come down between couple.
  CEILING_REST = 1.38  ## Bound how high they stay there.
  SEAT_REST = 1.16  ## Set height they are drawn to there, middle of torso.
  SEAT_ABOVE* = 1.85  ## Set height they are drawn to over crown.
  DOWN_BY = degToRad(8.0)  ## Bring hands down by this far from Face-to-face.
  UP_BY = degToRad(75.0)  ## Bring hands above by this far from it.
  AHEAD_BY = degToRad(65.0)  ## Keep hands ahead of crown until this far from it.
  OVER_BY = degToRad(120.0)  ## Bring hands over crown by this far from it.
  AHEAD = 0.20  ## Keep grips this far ahead of dancer who turns, before they come down.
  BEHIND = -0.12  ## Let grips go this far past crown.
  APART_EASE* = 0.62  ## Set how far apart couple stand at ease; Harmony4D has 0.66.
  FIRM_WAIST* = 0.35  ## Weigh chest off way its hips face, for each radian.
  PULL_ONE = 0.3  ## Set how firmly one connection is drawn to its seat.
  PULL_TWO = 0.15  ## Set how firmly each of two is, since they stand either side of it.

static:
  doAssert FLOOR[Level.Above] >= TOP_HEAD + CLEAR_LEVEL,
    "Hands held above clear top of head; got `" & $FLOOR[Level.Above] & "` m."


const  #  Keep free arm so.
  FIRM_CARRY* = 0.8  ## Weigh elbow and wrist of free arm off where they are kept, for each metre.
  CARRY_HANG*: Carry = ((0.05, -0.03, -0.303), (0.07, 0.045, -0.540))
    ## Hang arm of couple who stand: by side, bent some 20 degrees.
  CARRY_DANCE*: Carry = ((0.02, -0.02, -0.285), (-0.02, 0.155, -0.290))
    ## Carry arm of couple who dance: bent square, hand ahead.
    ##   Free hands of couples of Harmony4D hang as far ahead and down, within 3 cm.
    ##     Theirs lie 14 cm further out, and elbow bends by 71 degrees at median.
    ##     Here hand stays near own side, so that it meets partner less.


func between*(a, z: Carry, share: float): Carry =
  ## Go part way from one place to other, round outside of own body.
  ##   So hand that goes behind back passes its own hip, and never goes through trunk.
  ##   Bearing is read about spine from straight out to side: positive ahead, negative behind.
  func round(a, z: Vector): Vector =
    ## Go part way by bearing, by how far out, and by height.
    let
      (a_out, z_out) = (a.x + OUT_SHOULDER, z.x + OUT_SHOULDER)
      bearing = arctan2(a.y, a_out) * (1.0 - share) + arctan2(z.y, z_out) * share
      radius = hypot(a.y, a_out) * (1.0 - share) + hypot(z.y, z_out) * share
    (radius * cos(bearing) - OUT_SHOULDER, radius * sin(bearing), a.z * (1.0 - share) + z.z * share)
  (round(a.elbow, z.elbow), round(a.wrist, z.wrist))


func isTwo*(hold: Hold): bool =
  ## Say whether both hands are held.
  result = true
  for side in Side:
    if hold[side].isNone: result = false


func isSame*(hold: Hold): bool =
  ## Say whether both hands hold hand of same name, so couple rest Face-to-back.
  hold == [some(Side.Left), some(Side.Right)]


func rest*(hold: Hold): float = (if hold.isSame: PI else: 0.0)
  ## Say how far follow has turned where hold crosses nothing.


func wrapped*(turn: float): float = arctan2(sin(turn), cos(turn))
  ## Fold whole turns away, to half turn either way.


func away*(turned: array[Dancer, float]): float =
  ## Measure how far couple are from Face-to-face: larger of what two dancers turned.
  max(abs(wrapped(turned[Dancer.Lead])), abs(wrapped(turned[Dancer.Follow])))


func level*(figure: Figure, height: float): Level =
  ## Read level off body, by where height lies to shoulders and to top of head as couple stand.
  ##   Shorter dancer decides where two differ in size, since hands go over that head first.
  var (shoulder, top) = (Inf, Inf)
  for who in Dancer:
    let own = figure.chests[who].toRoom((0.0, 0.0, UP_SHOULDER), figure.stature[who])
    shoulder = min(shoulder, own.z)
  for i, capsule in figure.capsules:
    if capsule.part == Part.Head:
      top = min(top, figure.spots[capsule.z].at.z + capsule.radius_z)
  if height < shoulder: Level.Low elif height < top: Level.High else: Level.Above


func ramp(at, at_from, at_to, value_from, value_to: float): float =
  ## Go from one value to another as `at` goes between two marks, and hold outside them.
  value_from + (value_to - value_from) * clamp((at - at_from) / (at_to - at_from), 0.0, 1.0)


func guide*(ask: Ask): Guide =
  ## Lay out heights and seats for what couple are asked.
  let
    away = ask.turned.away
    is_two = ask.hold.isTwo
    turned_follow = abs(ask.turned[Dancer.Follow] - ask.hold.rest)
  result.center =
    if abs(ask.turned[Dancer.Lead]) > turned_follow: Dancer.Lead else: Dancer.Follow
  result.turned = ask.turned
  result.apart = APART_EASE
  result.firm_waist = FIRM_WAIST
  for arm in Arm:
    result.carry[arm] = CARRY_HANG
    result.depth[arm] = DEPTH
    if ask.hold.link(arm).isNone: result.firm_carry[arm] = FIRM_CARRY
  result.is_led = true
  result.front = ramp(away, AHEAD_BY, OVER_BY, AHEAD, BEHIND)
  let
    risen = if ask.is_raised: 1.0 else: ramp(away, DOWN_BY, UP_BY, 0.0, 1.0)
    over = ramp(away, AHEAD_BY, OVER_BY, 0.0, 1.0)
    ahead = 0.5 * APART_EASE * (1.0 - over) + 0.06 * over
    y = if result.center == Dancer.Follow: APART_EASE - ahead else: ahead
  for side in Side:
    if ask.hold[side].isNone: continue
    let level = ask.level[side]
    if level != Level.Above:
      result.floor[side] = FLOOR[level]
      result.ceiling[side] = CEILING[level]
      if level == Level.High:
        for arm in [arm(Dancer.Lead, side), arm(Dancer.Follow, ask.hold[side].get)]:
          result.beside[arm] = ask.beside[arm]
      result.is_led = false
      continue
    result.floor[side] = FLOOR_REST + (FLOOR[Level.Above] - FLOOR_REST) * risen
    result.ceiling[side] =
      if ask.is_raised: CEILING[Level.Above]
      else: ramp(away, 0.4 * DOWN_BY, 0.6 * UP_BY, CEILING_REST, CEILING[Level.Above])
    result.seat[side] = (0.0, y, SEAT_REST + (SEAT_ABOVE - SEAT_REST) * risen)
    result.pull[side] = if is_two: PULL_TWO else: PULL_ONE
    result.pull_up[side] = result.pull[side]
