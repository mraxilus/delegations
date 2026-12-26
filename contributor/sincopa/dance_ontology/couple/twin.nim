## Show one state of couple as three others: its mirror twin, its exchange, and both at once.
##
##   Map asks each question once, for four states that are same question (`states.canonical`).
##     So its pose has to be carried over where couple stand in one of other three.
##   Mirror turns left into right, on both dancers and in room.
##   Exchange gives each dancer place and hold of other, and couple are seen from other end.
##     Lead stands at origin in every pose, so room is turned by half turn round middle of couple.
##   Each change undoes itself, and two of them in either order give third.
##     So changes add up as bits do, and walk through many states keeps one of four in hand.

{.experimental: "strictFuncs".}

import std/options

import ../simulation/vector
import ./[figure, states]


type Twin* {.pure.} = enum  ## Define four ways to see one state, by bits: mirrored, then exchanged.
  Same, Mirror, Exchange, Both


func isMirrored*(twin: Twin): bool = (ord(twin) and ord(Twin.Mirror)) != 0
  ## Say whether left and right change places.


func isExchanged*(twin: Twin): bool = (ord(twin) and ord(Twin.Exchange)) != 0
  ## Say whether two dancers change places.


func then*(first, last: Twin): Twin = Twin(ord(first) xor ord(last))
  ## Show through one change what was seen through other.


func other(side: Side): Side = Side(1 - ord(side))
  ## Name side across.


func other(who: Dancer): Dancer = Dancer(1 - ord(who))
  ## Name partner.


func exchanged(link: Side, hold: Hold): Side =
  ## Say which hand of follow has connection, which is hand of lead once they change places.
  ##   Grip that joins nothing keeps number that is left, so none is lost.
  if hold[link].isSome: return hold[link].get
  if hold[link.other].isSome: hold[link.other].get.other else: link


func seen*(state: State, twin: Twin): State =
  ## Show state through change.
  result = state
  if twin.isMirrored: result = result.mirrored
  if twin.isExchanged: result = result.exchanged


func seen*(turned: array[Dancer, float], twin: Twin): array[Dancer, float] =
  ## Show through change how far each dancer has turned.
  result = turned
  if twin.isMirrored:
    for who in Dancer: result[who] = -result[who]
  if twin.isExchanged: swap(result[Dancer.Lead], result[Dancer.Follow])


func seen*(who: Dancer, twin: Twin): Dancer = (if twin.isExchanged: who.other else: who)
  ## Show through change which dancer moves.


func seenWay*(way: int, twin: Twin): int = (if twin.isMirrored: -way else: way)
  ## Show through change which way dancer turns.


func seen*(link: Side, hold: Hold, twin: Twin): Side =
  ## Show through change which connection of hold it is, by hand of lead that has it then.
  result = link
  if twin.isExchanged: result = link.exchanged(hold)
  if twin.isMirrored: result = result.other


func mirrored(pose: Pose): Pose =
  ## Turn pose over, left to right.
  result = pose
  result[ASIDE] = -pose[ASIDE]
  for who in Dancer: result[who.waist] = -pose[who.waist]
  func over(at: Vector): Vector = (-at.x, at.y, at.z)
    ## Turn one point over.
  for arm in Arm:
    let across = arm(arm.dancer, arm.side.other)
    result.setPoint(across.elbow, pose.point(arm.elbow).over)
    result.setPoint(across.wrist, pose.point(arm.wrist).over)
  for link in Side: result.setPoint(link.other.grip, pose.point(link.grip).over)


func exchanged(pose: Pose, hold: Hold): Pose =
  ## Give each dancer place of other, in pose that has this hold.
  result = pose
  for who in Dancer: result[who.waist] = pose[who.other.waist]
  func round(at: Vector): Vector = (pose[ASIDE] - at.x, pose[APART] - at.y, at.z)
    ## Turn one point round middle of couple.
  for arm in Arm:
    let across = arm(arm.dancer.other, arm.side)
    result.setPoint(across.elbow, pose.point(arm.elbow).round)
    result.setPoint(across.wrist, pose.point(arm.wrist).round)
  for link in Side: result.setPoint(link.exchanged(hold).grip, pose.point(link.grip).round)


func seen*(pose: Pose, hold: Hold, twin: Twin): Pose =
  ## Show pose of this hold through change.
  result = pose
  if twin.isExchanged: result = result.exchanged(hold)
  if twin.isMirrored: result = result.mirrored


func twinsTo*(state, target: State): set[Twin] =
  ## Say through which changes one state is other: two or more where it is its own twin.
  for twin in Twin:
    if state.seen(twin) == target: result.incl twin
