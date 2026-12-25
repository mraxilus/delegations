## Read couple as strands: which connection lies over which, and how often they cross.
##
##   Two joined pairs between two dancers are braid of two strands.
##     Braids of two strands are whole numbers and nothing more: σ to some power.
##       So neutral is σ⁰, cross σ¹, diamond σ² and swan σ³, one crossing for each half turn.
##     One joined pair is braid of one strand, which has no crossing to keep.
##       So hand held above turns without end (rule 16 of `design/rules`).
##     Pose is right state exactly where its signed crossings give that number.
##       Nobody looks at picture to say so, and no path has to be walked to know it.
##   Turns of two dancers add up in it, and do not take each other away.
##     Pair of arms rises from one dancer and comes down to other, over both heads.
##       So turn that twists its rising end one way twists its falling end same way.
##     Couple who both turn anticlockwise by half stand in diamond, and one each way in neutral.
##   Strand runs shoulder, elbow, wrist, grip, wrist, elbow, shoulder, seen from above.
##     Crossing counts one where second pair lies over first as follow turns anticlockwise.
##       There right hand of lead lies over left, by hand and by `turns` alike.
##   Braid also lays couple out from nothing: strands twist evenly about one line between dancers.
##     Solver starts there, so it starts in right braid, and limits only move it aside.
##   Swan is one braid, and two shapes: either strand may wind round other, which runs straight.
##     Architect ruled which one winds, by facing (issue 375, 2026-10-06).
##       Couple who face same way loop lower strand up, so one on top at first crossing is straight.
##       Couple Face-to-face loop upper strand down, so one under it is straight.
##       Swan Back-to-back is not ruled on, so either shape passes there.
##
##   |---------|--------------------------------------------|---------------------|
##   | Code    | Authority                                  | Meaning             |
##   |---------|--------------------------------------------|---------------------|
##   | `wound` | σⁿ, Artin 1925, braid group of two strands | half turns wound, n |
##   |---------|--------------------------------------------|---------------------|

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector
import ./[ask, figure]


type  #  Define strand, its crossings, and how braid is laid out.
  Strand* = array[7, Vector]
    ## Define one connection, from shoulder of lead to shoulder of follow.

  Crossings* = object  ## Define how two strands cross, seen from above.
    signed*: int  ## Count crossings of one sense, less those of other.
    all*: int  ## Count every crossing.
    over*: int  ## Count crossings where first strand lies on top.

  Layout* = object  ## Define one way to lay braid out, before solver settles it.
    apart*: float  ## Set how far apart couple stand.
    height*: float  ## Set height of grips between couple Face-to-face.
    height_over*: float  ## Set height of grips over crown.
    spread*: float  ## Set how far each grip stands from line they twist about.
    share_grip*: float  ## Set share of twist wound by lead's arms, up to grips.
    share_wrist*: float  ## Set share of that wound by wrists.
    ahead*: float  ## Set how far ahead of crown grips stand.

const  #  Bound arm as laid, and set how far couple turn from each other as hands rise.
  REACH_LAYOUT = UPPER + FORE - 1e-3  ## Bound arm laid out just short of straight.
  RISE_FROM = degToRad(10.0)
  RISE_TO = degToRad(75.0)


func wound*(ask: Ask): float =
  ## Count half turns couple are wound from where hold crosses nothing, anticlockwise.
  (ask.turned[Dancer.Follow] + ask.turned[Dancer.Lead] - ask.hold.rest) / PI


func strand*(figure: Figure, link: Side): Option[Strand] =
  ## Read one connection off couple as it stands, or none where that hand of lead is free.
  if figure.hold[link].isNone: return
  let
    lead = SPOTS_ARM * ord(arm(Dancer.Lead, link))
    follow = SPOTS_ARM * ord(arm(Dancer.Follow, figure.hold[link].get))
  template at(capsule: int, is_end: bool): Vector =
    ## Read one end of one link.
    figure.spots[if is_end: figure.capsules[capsule].z else: figure.capsules[capsule].a].at
  some([
    at(lead, false), at(lead, true), at(lead + 1, true), at(lead + 2, true),
    at(follow + 1, true), at(follow, true), at(follow, false),
  ])


func crossings*(a, z: Strand): Crossings =
  ## Count where one strand crosses other from above, each crossing once.
  for i in 0..<a.high:
    for j in 0..<z.high:
      let
        along_a = a[i+1] - a[i]
        along_z = z[j+1] - z[j]
        offset = z[j] - a[i]
        face = along_a.x * along_z.y - along_a.y * along_z.x
      if abs(face) < 1e-12: continue
      let
        at_a = (offset.x * along_z.y - offset.y * along_z.x) / face
        at_z = (offset.x * along_a.y - offset.y * along_a.x) / face
      if at_a < 0.0 or at_a >= 1.0 or at_z < 0.0 or at_z >= 1.0: continue
      let is_over = a[i].z + along_a.z * at_a > z[j].z + along_z.z * at_z
      inc result.all
      if is_over: inc result.over
      result.signed += (if (face > 0.0) == is_over: -1 else: 1)


func crossings*(figure: Figure): Crossings =
  ## Count where two connections of couple cross; none where one hand is free.
  let (left, right) = (figure.strand(Side.Left), figure.strand(Side.Right))
  if left.isSome and right.isSome: crossings(left.get, right.get) else: Crossings()


func isBraid(crossings: Crossings, ask: Ask): bool =
  ## Decide whether crossings are braid that ask winds, with none to spare.
  ##   Holds at each half turn alone: between two, crossing is on its way in.
  let wanted = int(round(ask.wound))
  crossings.signed == wanted and crossings.all == abs(wanted)


func isTurnedAway(ask: Ask, who: Dancer): bool = cos(ask.turned[who]) < 0.0
  ## Say whether dancer has back to other rather than face.


func isSwanFacing*(ask: Ask): bool =
  ## Say whether couple are asked for swan Face-to-face, where joined hands come down.
  ask.hold.isTwo and abs(int(round(ask.wound))) == 3 and
    not ask.isTurnedAway(Dancer.Lead) and not ask.isTurnedAway(Dancer.Follow)


func straightAtSwan(crossings: Crossings, ask: Ask): Option[Side] =
  ## Name hand of lead whose connection runs straight through hoop of other, as ruling has it.
  ##   None where couple stand in no swan, or in one that no ruling shapes.
  ##   Strand on top at first of three crossings is on top at last too, so at two of them.
  if crossings.all != 3 or abs(crossings.signed) != 3: return
  if ask.isTurnedAway(Dancer.Lead) and ask.isTurnedAway(Dancer.Follow): return
  let is_left_over = crossings.over == 2
  some(if is_left_over == ask.isSwanFacing: Side.Right else: Side.Left)


func isState*(figure: Figure, ask: Ask): bool =
  ## Decide whether couple as placed stand in state of chain that ask winds.
  ##   Braid says which state it is, and at swan ruling says which strand winds round other.
  ##     Strand that winds has more writhe, and runs further from above (`simulation/vector`).
  let crossings = figure.crossings
  if not crossings.isBraid(ask): return false
  let straight = crossings.straightAtSwan(ask)
  if straight.isNone: return true
  let
    pole = figure.strand(straight.get).get
    hoop = figure.strand(Side(1 - ord(straight.get))).get
    (run_pole, run_hoop) = (runInPlan(pole), runInPlan(hoop))
  run_pole.isSome and run_hoop.isSome and run_pole.get <= run_hoop.get and
    abs(writhe(pole)) < abs(writhe(hoop))


const ELBOW_HANGS*: Vector = (0.5, -0.5, -0.7)
  ## Hang elbow of free arm out and behind, so forearm comes round it as arm does.


func elbowLaid*(shoulder, wrist, hint: Vector, size = 1.0): Vector =
  ## Put elbow where two links of arm meet, on side `hint` points to.
  ##   Wrist out of reach leaves elbow on line to it; solver then draws both in.
  let
    along = wrist - shoulder
    (upper, fore) = (UPPER * size, FORE * size)
    apart = clamp(norm(along), abs(upper - fore) + 0.02, REACH_LAYOUT * size)
    way = along.unit.get((0.0, 0.0, -1.0))
    share = (upper * upper - fore * fore + apart * apart) / (2.0 * apart)
    aside = hint - way * dot(hint, way)
  shoulder + way * share +
      aside.unit.get((0.0, 0.0, -1.0)) * sqrt(max(0.0, upper * upper - share * share))


func reachTo*(
  pose: var Pose; arm: Arm; grip: Vector; turned: array[Dancer, float]; stoops: Stoops
) =
  ## Lay arm out so that its hand is at grip: wrist short of it, elbow out and under.
  let
    who = arm.dancer
    chest = initFrame(turned.heading(who), 0.0, 1.0, stoops[who], pose.foot(who))
    shoulder = chest.toRoom((OUT_SHOULDER * arm.hand, 0.0, UP_SHOULDER))
    wrist = grip - (grip - shoulder).unit.get((0.0, 0.0, 1.0)) * DEPTH
    hint = chest.right * (0.6 * arm.hand) - (0.0, 0.0, 0.6)
  pose.setPoint(arm.wrist, wrist)
  pose.setPoint(arm.elbow, elbowLaid(shoulder, wrist, hint))


func smooth*(share: float): float =
  ## Ease from nought to one.
  let at = clamp(share, 0.0, 1.0)
  at * at * (3.0 - 2.0 * at)


func laid*(ask: Ask, layout: Layout): Pose =
  ## Lay couple out as braid that ask winds, with free arms by their sides.
  ##   Line strands twist about runs from chest of lead, through grips, to chest of follow.
  ##     Couple Face-to-back bend it over crown, and turn of that bend is no twist of strands.
  ##   Twist is counted from dancer who stands, since their hands are where hold rests.
  ##   Kept whole past sixty lines: every point is read off same few runs, laid out at its top.
  let
    risen = smooth((ask.turned.away - RISE_FROM) / (RISE_TO - RISE_FROM))
    twist = ask.wound * PI
    is_two = ask.hold.isTwo
    center = ask.guide.center
    start = if center == Dancer.Lead: twist else: 0.0
  result[APART] = layout.apart

  # Stand both dancers, and put line between them through grips.
  var origins, rights, fores: array[Dancer, Vector]
  for who in Dancer:
    let heading = ask.turned.heading(who)
    origins[who] = (0.0, layout.apart * float(ord(who)), 0.0)
    rights[who] = (cos(heading), sin(heading), 0.0)
    fores[who] = (-sin(heading), cos(heading), 0.0)
  let
    toward = if center == Dancer.Follow: -1.0 else: 1.0
    over: Vector = origins[center] + (0.0, toward * layout.ahead, layout.height_over)
    between: Vector =
      (origins[Dancer.Lead] + origins[Dancer.Follow]) * 0.5 + (0.0, 0.0, layout.height)
    middle = between * (1.0 - risen) + over * risen
    rise = 0.32 * risen - 0.2
  var chests: array[Dancer, Vector]
  for who in Dancer: chests[who] = origins[who] + fores[who] * 0.25 + (0.0, 0.0, UP_SHOULDER + rise)
  let
    way_lead = (middle - chests[Dancer.Lead]).unit.get((0.0, 1.0, 0.0))
    way_follow = (chests[Dancer.Follow] - middle).unit.get((0.0, 1.0, 0.0))
    way_grips = (way_lead + way_follow + (0.0, 0.01, 0.0)).unit.get((0.0, 1.0, 0.0))

  func around(twist, spread: float; middle, way: Vector): Vector =
    ## Put point beside line, turned about it by twist so far.
    let up = cross((1.0, 0.0, 0.0), way).unit.get((0.0, 0.0, 1.0))
    middle + ((1.0, 0.0, 0.0) * cos(twist) + up * sin(twist)) * spread

  # Lay each strand: grip, both wrists, then elbows where links meet.
  for link in Side:
    if ask.hold[link].isNone: continue
    let
      hand = if link == Side.Left: -1.0 else: 1.0
      spread = (if is_two: layout.spread else: 0.0) * hand
      spread_wrist = (if is_two: max(layout.spread, 0.08) else: 0.0) * hand
      share = layout.share_grip
      lead = arm(Dancer.Lead, link)
      follow = arm(Dancer.Follow, ask.hold[link].get)
    result.setPoint(link.grip, around(twist * share - start, spread, middle, way_grips))
    for arm in [lead, follow]:
      let
        who = arm.dancer
        wrist =
          if who == Dancer.Lead:
            around(twist * share * layout.share_wrist - start, spread_wrist,
              middle - way_lead * DEPTH, way_lead)
          else:
            around(twist * (1.0 - (1.0 - share) * layout.share_wrist) - start, spread_wrist,
              middle + way_follow * DEPTH, way_follow)
        shoulder = origins[who] + rights[who] * (OUT_SHOULDER * arm.hand) + (0.0, 0.0, UP_SHOULDER)
        hint = rights[who] * (0.6 * arm.hand) + fores[who] * (0.6 * risen) - (0.0, 0.0, 0.6)
      result.setPoint(arm.wrist, wrist)
      result.setPoint(arm.elbow, elbowLaid(shoulder, wrist, hint))

  # Hang free arms.
  for arm in Arm:
    if ask.hold.link(arm).isSome: continue
    let
      who = arm.dancer
      elbow = origins[who] + rights[who] * (0.23 * arm.hand) - fores[who] * 0.03 + (0.0, 0.0, 1.10)
    result.setPoint(arm.elbow, elbow)
    result.setPoint(arm.wrist, elbow + fores[who] * 0.075 - (0.0, 0.0, 0.237))


func sown(n, k: int): float =
  ## Read fraction for one measure of n-th try: tries spread evenly, and none repeats soon.
  const steps = [0.7548776662, 0.5698402910, 0.6180339887, 0.4142135624, 0.7320508076, 0.2360679775]
  let at = 0.5 + float(n) * steps[k]
  at - floor(at)


func layout*(ask: Ask, n: int): Layout =
  ## Name n-th way to lay out braid that ask winds.
  ##   Wrists of each dancer stand past quarter turn before two forearms lie across each other.
  ##     So share wound by them follows from twist, once couple are wound past half turn.
  let
    twist = abs(ask.wound) * PI
    crossed = degToRad(120.0 + 45.0 * sown(n, 4)) / max(1e-6, 0.5 * twist)
    share_near = 0.3 + 0.5 * sown(n, 4)
    far = smooth((twist - PI) / (0.5 * PI))
  Layout(
    apart: 0.33 + 0.45 * sown(n, 0),
    height: 1.05 + 0.33 * sown(n, 1),
    height_over: 1.76 + 0.20 * sown(n, 1),
    spread: 0.03 + 0.15 * sown(n, 2),
    share_grip: 0.38 + 0.24 * sown(n, 3),
    share_wrist: share_near * (1.0 - far) + min(1.0, crossed) * far,
    ahead: -0.10 + 0.25 * sown(n, 5),
  )
