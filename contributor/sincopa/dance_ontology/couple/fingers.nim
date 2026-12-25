## Lay fingers of hand that rests along skin, from its palm on.
##
##   Palm is what touches, so solver ends hand that rests there (`DEPTH_LAID` of `score`).
##     Fingers show how it lies there: round waist, over shoulder, or closed round wrist.
##     Rejected: hand that ends at its fingertips.
##       One straight link lies on round body at one place alone, so palm then stands off.
##     Cost: solver keeps no room for fingers, so law asks of played dance that they meet nothing.
##   They go on as hand points, and turn with skin at each step, so they are as long as asked.

{.experimental: "strictFuncs".}

import std/options

import ../simulation/vector except Capsule
import ./figure


type Fingers* = object  ## Define fingers of one hand as one piece, bent in its middle.
  middle*, tips*: Vector
  radius_middle*, radius_tips*: float

const
  LONG = 0.062  ## Measure fingers past palm, so hand that rests is as long as free one.
  STEPS = 6  ## Turn with skin this often: 1 cm at time, where neck is 5 cm round.
  RADIUS_PALM = 0.022  ## Measure half thickness where fingers leave palm.
  RADIUS_TIPS = 0.014  ## Measure half thickness at their tips.
  PIECES_MOST = 4
    ## Take step in so many pieces at most, since skin that bends inward gives part of it back.
  LEFT_LEAST = 0.0005  ## Leave step unfinished by so much.
  SHARE_FLAT = 0.25
    ## Take hand that points at skin more squarely than this as pointing nowhere along it.


func offSkin*(figure: Figure; part: Capsule, at: Vector): tuple[gap: float, away: Vector] =
  ## Find how far place stands off skin of part, and which way skin faces there.
  let
    (a, z) = (figure.spots[part.a].at, figure.spots[part.z].at)
    along = z - a
    share = clamp(dot(at - a, along) / max(dot(along, along), 1e-12), 0.0, 1.0)
    off = at - a - along * share
  result.gap = norm(off) - part.radius_a * (1.0 - share) - part.radius_z * share
  result.away = off.unit.get(figure.chests[part.dancer].fore)


func skinNearest(figure: Figure; arm: Arm, at: Vector): tuple[gap: float, away: Vector] =
  ## Find how far place stands off skin that hand rests on, and which way skin faces there.
  result.gap = Inf
  for part in figure.capsules:
    if not figure.contact.isUnder(arm, part): continue
    let skin = figure.offSkin(part, at)
    if skin.gap < result.gap: result = skin


func fingers*(figure: Figure, arm: Arm): Option[Fingers] =
  ## Lay fingers of hand that rests on skin past its palm, or none where it rests on nothing.
  ##   Hand that is held as it lies there closes round other hand, so it has none to lay.
  if figure.contact.rests[arm].isNone or figure.contact.hold.link(arm).isSome:
    return none(Fingers)
  let
    size = figure.stature[arm.dancer]
    palm = figure.tip(arm).at
    pointing = (palm - figure.wrist(arm)).unit.get
    face = figure.skinNearest(arm, palm).away
  func flat(way, face: Vector): Vector = way - face * dot(way, face)
    ## Take out of way what points into skin or off it.

  # Go on as hand points, or up skin where it points straight at it.
  var
    at = palm
    way = pointing.flat(face)
  if norm(way) < SHARE_FLAT: way = figure.chests[arm.dancer].up.flat(face)
  way = way.unit.get(face.perpendicular)

  # Step along skin, and turn with it.
  var laid = Fingers(
    radius_middle: (RADIUS_PALM + RADIUS_TIPS) * 0.5 * size, radius_tips: RADIUS_TIPS * size)
  for step in 1..STEPS:
    let
      share = step / STEPS
      thick = (RADIUS_PALM * (1.0 - share) + RADIUS_TIPS * share) * size
    var left = LONG * size / float(STEPS)
    for _ in 1..PIECES_MOST:
      let
        ahead = at + way * left
        skin = figure.skinNearest(arm, ahead)
        next = ahead - skin.away * (skin.gap - thick - GAP_TOUCH)
      left -= norm(next - at)
      at = next
      way = way.flat(skin.away).unit.get(way)
      if left < LEFT_LEAST: break
    if step == STEPS div 2: laid.middle = at
  laid.tips = at
  some(laid)
