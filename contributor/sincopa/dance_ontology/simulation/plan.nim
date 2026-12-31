## Plan couple's arms through turn: at each moment, comfiest allowed pose near last one.
##   Allowed pose keeps hands joined, and every capsule clear of every other.
##   Allowed pose keeps every joint inside its range, and joined hands inside their band.
##   Engine then stands every moment of plan and judges it (`walk.replay`).
##
##   Why plan at all: engine carries arms where weak pulls on hands leave them.  Arms
##       caught on head or on each other stay caught.  Dancer chooses whole arm, and so does
##       plan.  It chooses elbow, shoulder's roll, collarbone, waist and where to stand, each
##       moment.
##   Plan is geometry alone, same capsules and ranges engine has (`rigid`).  So engine
##       springing toward plan meets nothing plan did not already keep clear.
##   Continuity: each moment starts from last.  It may move no point of any arm further
##       than its style's leap, under arm's own thickness.  Engine, following, carries arms
##       between moments as solid capsules.  So arm that would pass through arm is stopped
##       and judged there.

{.experimental: "strictFuncs".}

import std/[bitops, math, options, typetraits]

import ./[body, hold, rig, vector]
from ../src/dance_ontology/measure import `'turnsSimulation`, `*`, `+`, `-`, `/`, `<`, `<=`, `=~`,
  abs, cos, isAtLeast, max, Metres, min, Radians, sin, toRadians, TOLERANCE_ABS, TurnsSimulation
from ./shoulder import outside
from ./rigid {.all.} import ARM_FIRST, ArmPlacing, CLEAR, DEPTH_FIRST, ELBOW_END, ELBOWS_APART,
  faceCapsule, FACING, FreedomArm, FREEDOMS_SHOULDER, FREEDOMS_WRIST, GIRDLE_RADIUS, handCapsules,
  INDEX_APART, indexArm, indexDepth, INDEX_SIDEWAYS, indexWaist, Matrix, MATRIX_REST, ON_UPPER,
  order, OVER, PartArm, PartHand, RAISE, relaxedCapsules, SAG, SIZE, SPREAD_STANDING, times,
  transposed, trunkCapsules, turnAbout, turnVector, twistRange


const  #  Count capsules and terms of cost of one arm, and capsules of all four.
  PER_ARM_CAPSULES = enumLen(PartArm)  ## Count capsules of one arm, shoulder outward.
  ARM_CAPSULES = enumLen(Body) * enumLen(Arm) * PER_ARM_CAPSULES
    ## Count capsules of four arms, after trunks.
  PER_ARM_EASES = 6  ## Count eases of one arm: twist, bend, cone, extend, protract, elevate.
  PER_ARM_MARGINS = 4  ## Count margins of one arm: twist, cone, extend, shoulder's edge.

type  #  Define plan, capsules it places, and what one moment asks of it.
  Plan* = array[SIZE, float]
    ## Define one pose of couple, as planner holds it: laid out as `rigid.indexArm` locates it.

  Owner = enum  ## Define what one capsule is part of.
    Trunk, Limb, Face

  Shape = object  ## Define one capsule's owner, as engine's filters read it.
    who: Body
    case owner: Owner
    of Owner.Limb:
      arm: Arm
      part: PartArm
    of Owner.Trunk, Owner.Face: discard

  LinkArm {.pure.} = enum
    ## Define links of one arm plan turns, shoulder outward: each carries every link past it.
    Girdle, Upper, Fore, Palm

  Style* = object  ## Define how couple go about turn: one setting among several planner tries.
    gather*: float  ## Set newtons per metre, as weight, drawing two joined pairs to one point.
    leap*: Metres  ## Bound distance any point of arm may move between two moments.
    stay*: float  ## Set weight holding each moment near last one.
    seed*: int  ## Name which of fixed starting poses rest is sought from.
    margin*: Radians  ## Set angle plan keeps inside every joint's end engine holds.
    room*: Metres  ## Set distance plan keeps inside band judge holds hands to.
    clearance*: Metres  ## Set distance plan keeps between capsules: engine's own slop under it.
    slack*: float  ## Set weight on keeping well clear of arms and band's edges, beyond margins.

  Problem* = object  ## Define what one moment asks: hold, rest, band, style.
    style*: Style
    links*: seq[Link]
    is_away*: bool
    turner*: Body  ## Name dancer whose facing carries wind: one at centre of turn.
    band*: Band  ## Name height hold is asked at: crown rises from torso band, torso and neck stay.
    straight*: Option[Arm]
      ## Name lead's arm whose connection swan runs straight through other's hoop, or none.
      ##   Past whole turn, plan draws hoop round it (`total`).
    lower*, upper*: Metres  ## Bound band joined hands are held to.
    shapes: seq[Shape]
    pairs: seq[(int, int)]
    crossing: seq[int]  ## List pairs of one dancer's upper arm and their other arm, by place.

const  #  Set room plan keeps round arms, hoop that winds swan, window of facing, and bounds.
  LUT_LINK_BY_PART: array[PartArm, LinkArm] =
    [LinkArm.Girdle, LinkArm.Upper, LinkArm.Fore, LinkArm.Palm, LinkArm.Palm, LinkArm.Palm]
    ## Give link each capsule of arm hangs on.
  CROSS_ROOM = ON_UPPER + Metres(0.005)
    ## Hold distance plan keeps upper arm from another arm, short of its elbow's end.
    ##   It is judge's own, and engine's slop under it.
  ELBOW_ROOM = ELBOWS_APART + Metres(0.01)
    ## Hold distance plan keeps right elbow right of left: judge's own, and room under it.
  ROOMY = Metres(0.04)
    ## Hold distance plan would sooner keep from arms and band's edges, where it can.
  HOOP = 100.0
    ## Hold weight drawing swan's hoop round connection that runs straight, past whole turn.
    ##   Left to itself, planner hands hoop to other pair each half turn.  Its last half turn
    ##       gives it to same pair in both chains.  That is right for Face-to-back C01, and wrong
    ##       for Face-to-face D01 (`PROVENANCE.md`, Rules of chain).
  HOOP_ROOM = 0.3  ## Hold turns of writhe hoop is drawn to keep over straight pair.
  HOOP_FROM = 1'turnsSimulation
    ## Hold turns of wind past which plan draws hoop: swan is wound beyond whole turn.
    ##   Compared exactly: bound is choice, and planner is chaotic.  So tolerance there is expected,
    ##       unmeasured, to move which moment weighs hoop near whole turn.  That would move every
    ##       plan after it too.
    ##   Rounding places wind of whole turn either side.  50 full strides sum to 1.0000000000000004,
    ##       past bound, so that moment weighs hoop.
  FACE_WINDOW = 2.0 * FACING
    ## Bound fraction of way up within which plan holds hands at torso band.
    ##   It is twice judge's `rigid.FACING`, so engine standing plan has hands down when judged.
  HEIGHTS_ANY = (lower: Metres(0.0), upper: Metres(3.0))
    ## Hold band of problem before moment sets its own (`bandAt`): floor to over any reach.
  TURN_BALL_MOST = 7.0
    ## Bound each component of ball's turn vector, in radians: beyond whole turn, `2π`.


func apply(a: Matrix, v: Vector): Vector =
  ## Turn vector by matrix, i.e. `a` `v`.
  (a[0][0] * v.x + a[0][1] * v.y + a[0][2] * v.z,
   a[1][0] * v.x + a[1][1] * v.y + a[1][2] * v.z,
   a[2][0] * v.x + a[2][1] * v.y + a[2][2] * v.z)

func column(a: Matrix, j: int): Vector = (a[0][j], a[1][j], a[2][j])
  ## Read column `j` of matrix: where turn carries axis `j`.


func aboutUp(angle: float): Matrix =
  ## Turn by `angle` about vertical axis, anticlockwise seen from above.
  [[cos(angle), -sin(angle), 0.0], [sin(angle), cos(angle), 0.0], [0.0, 0.0, 1.0]]


func aboutFore(angle: float): Matrix =
  ## Turn by `angle` about forward axis.
  [[cos(angle), 0.0, sin(angle)], [0.0, 1.0, 0.0], [-sin(angle), 0.0, cos(angle)]]


func aboutRight(angle: float): Matrix =
  ## Turn by `angle` about rightward axis.
  [[1.0, 0.0, 0.0], [0.0, cos(angle), -sin(angle)], [0.0, sin(angle), cos(angle)]]


func shoulderTurn*(plan: Plan, who: Body, arm: Arm): Matrix =
  ## Get upper arm's turn from rest in frame of its girdle: what engine's ball reads.
  times(
    transposed(MATRIX_REST),
    times(turnAbout(turnVector(plan, who, arm, FREEDOMS_SHOULDER)), MATRIX_REST),
  )


func wristTurn*(plan: Plan, who: Body, arm: Arm): Matrix =
  ## Get hand's turn in frame of its forearm: what engine's wrist reads.
  turnAbout(turnVector(plan, who, arm, FREEDOMS_WRIST))


func twistBall(turn: Matrix): Radians =
  ## Read engine's twist of ball's turn about its own z (`b3GetTwistAngle`).
  Radians(arctan2(turn[1][0] - turn[0][1], turn[0][0] + turn[1][1]))


type  #  Define arm and couple as plan places them.
  ArmPlaced* = object  ## Define one arm placed in world, and what its joints read.
    shoulder*, elbow*, wrist*, join*: Vector
    carried*: Vector  ## Locate where hand is carried, which band is asked of (`limb.pointCarried`).
    palm*, fingers*: Vector  ## Hold unit out of palm, and unit along fingers.
    depth*: Metres  ## Measure how far past wrist hand holds.
    capsules*: array[PartArm, Capsule]
    twist*, bend*, cone*, extend*, protract*, elevate*: Radians
    outside*: Radians
      ## Hold how far upper arm lies past shoulder's edge, negative inside (`shoulder.outside`).
    turns: array[LinkArm, Matrix]  ## Hold each link's turn, in body's frame.
    joints: tuple[shoulder, elbow, wrist: Vector]  ## Locate each joint, in body's frame.

  Placed* = object  ## Define whole couple placed.
    arms*: array[Body, array[Arm, ArmPlaced]]
    trunks*: array[Body, seq[Capsule]]
    faces*: array[Body, Capsule]  ## Hold sphere ahead of each head, which every arm keeps off.


func facingChest*(
  plan: Plan, who: Body, wind: TurnsSimulation, is_away: bool, turner = Body.Two
): Radians =
  ## Give way chest faces: lead along y, follow back along it, turner turned by wind.
  ##   Turner turns on own spot and partner stays where they stand, as card draws it.  Lead
  ##       who turns quarter has follow at side, and follow who turns quarter is still ahead.
  ##   Wind is added second, in one order for both.  Swan's planned still holds or not on
  ##       last bit of this sum.  Added last, D01 and D07 stood no pose.
  let
    turned = (if who == turner: wind.toRadians else: Radians(0.0))
    waist = Radians(plan[indexWaist(who)])
  if who == Body.One: Radians(PI / 2.0) + turned + waist
  else: Radians(-PI / 2.0) + turned + Radians(if is_away: PI else: 0.0) + waist


func axesChest(plan: Plan, who: Body, wind: TurnsSimulation, is_away: bool, turner: Body): Axes =
  ## Find where chest stands at this plan and wind, and which way its right and fore point.
  let
    facing = facingChest(plan, who, wind, is_away, turner)
    origin: Vector =
      if who == Body.One: (0.0, 0.0, 0.0) else: (plan[INDEX_SIDEWAYS], plan[INDEX_APART], 0.0)
  Axes(
    origin: origin,
    right: (sin(facing), -cos(facing), 0.0),
    fore: (cos(facing), sin(facing), 0.0),
  )


func turnCollar(plan: Plan, who: Body, arm: Arm): Matrix =
  ## Get collarbone's turn about chest's up, in body's frame: its swing fore.
  aboutUp(side(arm) * plan[indexArm(who, arm, FreedomArm.CollarFore)])


func isReckoned(first: Option[LinkArm], link: LinkArm): bool {.inline.} =
  ## Decide whether placing from link `first` on reckons `link` again; none reckons no link.
  first.isSome and first.get <= link


func placeArm(
  rig: Rig,
  plan: Plan,
  who: Body,
  arm: Arm,
  axes: Axes,
  first: Option[LinkArm] = some(LinkArm.Girdle),
  held = default(ArmPlaced),
): ArmPlaced =
  ## Give one arm placed in world, its chest standing on `axes`, and what its joints read.
  ##   Turns and joints of links before `first` are `held`'s.
  ##     So arm is placed from its girdle, upper arm, forearm or palm on.
  ##     Or from none, where body alone moved.
  ##   Each link is reckoned by same steps from same freedoms, so arm is same to last bit.
  ##     Every point is carried into world again.
  ##   Hand holds as deep as plan's depth says (`indexDepth`).
  ##     Its capsules reach as far as that depth lets (`rig.handLong`).
  ##   Emitted C read: `first` passes by value in two bytes, read four times.
  ##     `plan` and `held` pass by pointer, so neither is copied.
  let
    neck = halfBreadth(rig, Part.Neck)
    handedness = side(arm)
    root = rootCollar(rig, arm)
  result = held
  if isReckoned(first, LinkArm.Girdle):
    let
      reach: Vector = (
        float(handedness * (rig.shoulder_out - neck)),
        0.0,
        float(rig.shoulder_up - rig.top[Part.Torso]),
      )
      protract = plan[indexArm(who, arm, FreedomArm.CollarFore)]
      elevate = plan[indexArm(who, arm, FreedomArm.CollarUp)]
    result.turns[LinkArm.Girdle] =
      times(turnCollar(plan, who, arm), aboutFore(-handedness * elevate))
    result.joints.shoulder = root + apply(result.turns[LinkArm.Girdle], reach)
    result.protract = Radians(protract)
    result.elevate = Radians(elevate)
  if isReckoned(first, LinkArm.Upper):
    result.turns[LinkArm.Upper] = times(
      result.turns[LinkArm.Girdle],
      times(turnAbout(turnVector(plan, who, arm, FREEDOMS_SHOULDER)), MATRIX_REST),
    )
    result.joints.elbow =
        result.joints.shoulder + column(result.turns[LinkArm.Upper], 2) * rig.upper
    result.twist = twistBall(shoulderTurn(plan, who, arm))
    result.extend = Radians(arcsin(clamp(-column(result.turns[LinkArm.Upper], 2).y, -1.0, 1.0)))
    # Edge is read in body's mirrored terms, left arm in mirror (`shoulder`).
    let along = column(result.turns[LinkArm.Upper], 2)
    result.outside = outside(if handedness < 0.0: mirrored(along) else: along).angle
  if isReckoned(first, LinkArm.Fore):
    let bend = plan[indexArm(who, arm, FreedomArm.Elbow)]
    result.turns[LinkArm.Fore] = times(result.turns[LinkArm.Upper], aboutRight(bend))
    result.joints.wrist = result.joints.elbow + column(result.turns[LinkArm.Fore], 2) * rig.fore
    result.bend = Radians(bend)
  if isReckoned(first, LinkArm.Palm):
    result.turns[LinkArm.Palm] = times(result.turns[LinkArm.Fore], wristTurn(plan, who, arm))
    result.cone = Radians(arccos(clamp(
      dot(column(result.turns[LinkArm.Fore], 2), column(result.turns[LinkArm.Palm], 2)),
      -1.0,
      1.0,
    )))
  let
    (shoulder, elbow, wrist) = (result.joints.shoulder, result.joints.elbow, result.joints.wrist)
    (upper, forearm, hand) =
      (result.turns[LinkArm.Upper], result.turns[LinkArm.Fore], result.turns[LinkArm.Palm])
    depth = Metres(plan[indexDepth(who, arm)])
    join = wrist + column(hand, 2) * depth
    direction = column(upper, 2)
  result.shoulder = axes.toWorld(shoulder)
  result.elbow = axes.toWorld(elbow)
  result.wrist = axes.toWorld(wrist)
  result.join = axes.toWorld(join)
  result.carried = axes.toWorld(wrist + column(hand, 2) * rig.carry)
  # Palm faces in toward body at rest: link's negative x for right arm (`rigid.tieFrame`).
  result.palm = axes.toWorldDirection(column(hand, 0) * -handedness)
  result.fingers = axes.toWorldDirection(column(hand, 2))
  result.depth = depth
  result.capsules[PartArm.Girdle] = (axes.toWorld(root), axes.toWorld(shoulder), GIRDLE_RADIUS)
  result.capsules[PartArm.Upper] = (
    axes.toWorld(shoulder + direction * rig.limb),
    axes.toWorld(shoulder + direction * (rig.upper - rig.limb)),
    rig.limb,
  )
  result.capsules[PartArm.Fore] = (
    axes.toWorld(elbow + column(forearm, 2) * rig.limb),
    axes.toWorld(elbow + column(forearm, 2) * (rig.fore - rig.limb)),
    rig.limb,
  )
  # Free hand holds nothing, and its depth is whole hand (`initBounds`): it hangs relaxed.
  let hand_capsules =
    if depth >= rig.hand: relaxedCapsules(rig, handedness)
    else: handCapsules(rig, handLong(rig, depth))
  for part, (a, z, radius) in hand_capsules:
    result.capsules[part] = (axes.toWorld(wrist + apply(hand, a)),
                             axes.toWorld(wrist + apply(hand, z)), radius)


func place(
  rig: Rig,
  plan: Plan,
  wind: TurnsSimulation,
  is_away: bool,
  turner: Body,
  trunk: openArray[Capsule],
  face: Capsule,
): Placed =
  ## Get every capsule and joint reading of couple at this plan and wind.
  ##   Each trunk is `trunk` and each face `face`, in body's own terms (`rigid.trunkCapsules`,
  ##       `rigid.faceCapsule`).
  for who in Body:
    let axes = axesChest(plan, who, wind, is_away, turner)
    for (a, z, radius) in trunk: result.trunks[who].add (axes.toWorld(a), axes.toWorld(z), radius)
    result.faces[who] = (axes.toWorld(face.a), axes.toWorld(face.z), face.radius)
    for arm in Arm: result.arms[who][arm] = placeArm(rig, plan, who, arm, axes)


func place*(rig: Rig, plan: Plan, wind: TurnsSimulation, is_away: bool, turner = Body.Two): Placed =
  ## Get every capsule and joint reading of couple at this plan and wind.
  ##   Rig's trunk and face are built once here, for both bodies.
  let trunk = trunkCapsules(rig)
  place(rig, plan, wind, is_away, turner, trunk, faceCapsule(trunk))

func pairsCollided*(problem: Problem): seq[(int, int)] = problem.pairs
  ## List every pair of capsules engine collides, by index into `toCapsules`.


func toCapsules*(placed: Placed): seq[Capsule] =
  ## List every capsule: trunks first, then each arm's girdle, upper, fore and three of hand.
  ##   Faces come last.
  for who in Body:
    for capsule in placed.trunks[who]: result.add capsule
  for who in Body:
    for arm in Arm:
      for capsule in placed.arms[who][arm].capsules: result.add capsule
  for who in Body: result.add placed.faces[who]


func hand(shape: Shape): Option[Hand] =
  ## Name hand whose arm capsule is part of, or none where capsule is trunk's or face's.
  if shape.owner == Owner.Limb: some((shape.who, shape.arm)) else: none(Hand)


func initProblem*(
  rig: Rig, band: Band, links: seq[Link], is_away: bool, turner = Body.Two
): Problem =
  ## Build problem: hold at its band, and every pair of capsules engine collides, by its filters.
  result = Problem(links: links, is_away: is_away, turner: turner, band: band,
                   lower: HEIGHTS_ANY.lower, upper: HEIGHTS_ANY.upper)
  for who in Body:
    for _ in trunkCapsules(rig):
      result.shapes.add Shape(who: who, owner: Owner.Trunk)
  for who in Body:
    for arm in Arm:
      for part in PartArm:
        result.shapes.add Shape(who: who, owner: Owner.Limb, arm: arm, part: part)
  for who in Body:
    result.shapes.add Shape(who: who, owner: Owner.Face)
  var joined: seq[(Hand, Hand)]
  for link in links:
    joined.add (link.ends[0], link.ends[1])
    joined.add (link.ends[1], link.ends[0])
  for i in 0..<result.shapes.len:
    for j in i + 1 ..< result.shapes.len:
      let (p, q) = (result.shapes[i], result.shapes[j])
      # Face meets every link of every arm, and partner's girdles.  Own girdles run from neck,
      #     and share its group.
      if p.owner == Owner.Face or q.owner == Owner.Face:
        let (face, other) = (if p.owner == Owner.Face: (p, q) else: (q, p))
        if other.owner == Owner.Limb and (other.part != PartArm.Girdle or other.who != face.who):
          result.pairs.add (i, j)
        continue
      # Own trunk and own girdles share one group.
      if p.who == q.who and (p.owner == Owner.Trunk or p.part == PartArm.Girdle) and
          (q.owner == Owner.Trunk or q.part == PartArm.Girdle):
        continue
      let is_limb_pair = p.owner == Owner.Limb and q.owner == Owner.Limb
      # One arm's own links never meet; girdle meets them but not upper arm it holds.
      if is_limb_pair and p.hand == q.hand:
        if p.part != PartArm.Girdle and q.part != PartArm.Girdle: continue
        if {p.part, q.part} == {PartArm.Girdle, PartArm.Upper}: continue
      # Joined hands are one joint apart.
      if is_limb_pair and LUT_LINK_BY_PART[p.part] == LinkArm.Palm and
          LUT_LINK_BY_PART[q.part] == LinkArm.Palm and (p.hand.get, q.hand.get) in joined:
        continue
      # Dancer's own arms cross below elbow alone: upper arm keeps off their other arm.
      if is_limb_pair and p.arm != q.arm and p.who == q.who and
          ((p.part == PartArm.Upper and q.part in {PartArm.Upper, PartArm.Fore}) or
          (q.part == PartArm.Upper and p.part in {PartArm.Upper, PartArm.Fore})):
        result.crossing.add result.pairs.len
      result.pairs.add (i, j)


func ease(value, lower, upper, ease_lower, ease_upper: Radians): float =
  ## Measure squared fraction into either ease band: comfort's cost.
  var cost = 0.0
  if ease_upper > Radians(0.0):
    cost += max(Radians(0.0), value - (upper - ease_upper)) / ease_upper
  if ease_lower > Radians(0.0):
    cost += max(Radians(0.0), (lower + ease_lower) - value) / ease_lower
  cost * cost


func easesArm(rig: Rig, a: ArmPlaced, arm: Arm): array[PER_ARM_EASES, float] =
  ## Measure one arm's squared way into each joint's ease, in order `comfort` sums them.
  ##   Twist's range is mirrored for left arm (`rigid.twistRange`).
  let
    twist_range = twistRange(rig, arm)
    bend_range = rig.range[Dof.Bend]
    wrist_range = rig.range[Dof.Wrist]
    extend_range = rig.range[Dof.Extend]
    (fore, up) = (rig.collar[Collar.Fore], rig.collar[Collar.Up])
  [ease(a.twist, twist_range.lower, twist_range.upper, twist_range.ease_lower,
        twist_range.ease_upper),
   ease(a.bend, bend_range.lower, bend_range.upper, Radians(0.0), bend_range.ease_upper),
   ease(a.cone, Radians(0.0), wrist_range.upper, Radians(0.0), wrist_range.ease_upper),
   ease(a.extend, Radians(-PI), extend_range.upper, Radians(0.0), extend_range.ease_upper),
   ease(a.protract, fore.lower, fore.upper, fore.ease_lower, fore.ease_upper),
   ease(a.elevate, up.lower, up.upper, up.ease_lower, up.ease_upper)]


func eases(rig: Rig, placed: Placed): array[Body, array[Arm, array[PER_ARM_EASES, float]]] =
  ## Measure each arm's squared way into each joint's ease.
  for who in Body:
    for arm in Arm: result[who][arm] = easesArm(rig, placed.arms[who][arm], arm)


func waists(rig: Rig, plan: Plan): array[Body, float] =
  ## Measure each waist's squared way into its ease.
  for who in Body:
    result[who] = ease(Radians(plan[indexWaist(who)]), rig.waist.lower, rig.waist.upper,
                       rig.waist.ease_lower, rig.waist.ease_upper)


func comfort(
  eases: array[Body, array[Arm, array[PER_ARM_EASES, float]]], waists: array[Body, float]
): float =
  ## Add every joint's ease, arm by arm, then waists.
  for terms_arms in eases:
    for terms in terms_arms:
      for term in terms: result += term
  for term in waists: result += term


func comfort*(rig: Rig, placed: Placed, plan: Plan): float =
  ## Add every joint's squared way into its ease, as `rigid.discomfortWorst` reads them.
  comfort(eases(rig, placed), waists(rig, plan))

func gap(p, q: Capsule): Metres = Metres(closest(p.a, p.z, q.a, q.z).gap) - p.radius - q.radius
  ## Measure how far apart two capsules' skins are: negative where they overlap.


func marginsArm(rig: Rig, problem: Problem, a: ArmPlaced, arm: Arm): array[PER_ARM_MARGINS, float] =
  ## Measure how far one arm's twist, cone, extend and upper arm's direction pass margin, squared.
  ##   Margin stands inside each end of each.
  ##   Direction's end is shoulder's edge, which engine's wall holds (`rigid.holdSwing`).
  let twist_range = twistRange(rig, arm)
  [max(0.0, float(twist_range.lower + problem.style.margin - a.twist))^2 +
     max(0.0, float(a.twist - twist_range.upper + problem.style.margin))^2,
   max(0.0, float(a.cone - rig.range[Dof.Wrist].upper + problem.style.margin))^2,
   max(0.0, float(a.extend - rig.range[Dof.Extend].upper + problem.style.margin))^2,
   max(0.0, float(a.outside + problem.style.margin))^2]


func margins(
  rig: Rig, problem: Problem, placed: Placed
): array[Body, array[Arm, array[PER_ARM_MARGINS, float]]] =
  ## Measure each arm's twist, cone, extend and direction past margin inside their ends, squared.
  for who in Body:
    for arm in Arm: result[who][arm] = marginsArm(rig, problem, placed.arms[who][arm], arm)


func leaps(problem: Problem; now, then: Capsule): array[2, float] =
  ## Measure how far each end of one capsule moved past leap since last moment, squared.
  [max(0.0, distance(now.a, then.a) - float(problem.style.leap))^2,
   max(0.0, distance(now.z, then.z) - float(problem.style.leap))^2]


type Gaps = object
  ## Define each pair's gap, as `problem.pairs` lists them, and which of them may add to any sum.
  ##   Pair whose bit is clear is past every threshold, so no sum adds it.  Sums run over
  ##       set bits alone, in pairs' own order, and come out same to last bit.
  values: seq[Metres]
  near: seq[uint64]  ## Hold bit `k` of word `k div 64` set where pair `k` may add.


func mark(gaps: var Gaps, k: int, threshold: Metres) =
  ## Set or clear pair `k`'s bit by its gap.
  let bit = 1'u64 shl (k mod 64)
  if gaps.values[k] < threshold: gaps.near[k div 64] = gaps.near[k div 64] or bit
  else: gaps.near[k div 64] = gaps.near[k div 64] and not bit


iterator nearOnes(gaps: Gaps): Metres =
  ## Yield gap of every pair that may add to any sum, in pairs' order.
  for word_index, word in gaps.near:
    var bits = word
    while bits != 0:
      yield gaps.values[64*word_index+countTrailingZeroBits(bits)]
      bits = bits and (bits - 1)


func cramped(problem: Problem, arms: array[Body, array[Arm, ArmPlaced]], gaps: Gaps): float =
  ## Add cramped's terms: pairs nearer than `ROOMY`, then joined hands near band's edge.
  for gap in gaps.nearOnes:
    if gap < ROOMY: result += float(ROOMY - gap)^2
  for link in problem.links:
    for hand in link.ends:
      let z = Metres(arms[hand.body][hand.arm].carried.z)
      result += max(0.0, float(problem.lower + ROOMY - z))^2 +
          max(0.0, float(z - problem.upper + ROOMY))^2


func onUpper(problem: Problem, arms: array[Body, array[Arm, ArmPlaced]], k: int): float =
  ## Weigh pair `k` meeting upper arm: nought within `ELBOW_END` of its elbow.
  ##   There arms cross just before elbow.
  ##   Weight rises from there, full at one arm's radius further up.
  let
    (i, j) = problem.pairs[k]
    (p, q) = (problem.shapes[i], problem.shapes[j])
    first = arms[p.who][p.arm].capsules[p.part]
    second = arms[q.who][q.arm].capsules[q.part]
    met = closest(first.a, first.z, second.a, second.z)
  for (shape, capsule, along) in [(p, first, met.t), (q, second, met.u)]:
    if shape.part == PartArm.Upper:
      # Capsule stops its radius short of elbow (`placeArm`).
      let before = Metres((1.0 - along) * distance(capsule.a, capsule.z)) + capsule.radius
      result = max(result, clamp((before - ELBOW_END) / capsule.radius, 0.0, 1.0))


func gripBroken*(rig: Rig; a, b: ArmPlaced; margin: Radians): float =
  ## Measure square by which two joined hands turn against each other past what their grip lets.
  ##   Grip lets palms tilt off facing within its cone, and fingers turn off opposed within
  ##       its twist.  Both are by how deep it holds (`rig.gripFreedom`), and `margin` is kept
  ##       inside each.  Measured as cosines, so cost is smooth where hands are square.
  let (cone, twist) = gripFreedom(rig, max(a.depth, b.depth))
  if cone < Radians(PI):
    result += max(0.0, cos(max(Radians(0.0), cone - margin)) + dot(a.palm, b.palm))^2
  if twist < Radians(PI):
    result += max(0.0, cos(max(Radians(0.0), twist - margin)) + dot(a.fingers, b.fingers))^2


func violation(
  rig: Rig,
  problem: Problem,
  arms: array[Body, array[Arm, ArmPlaced]],
  gaps: Gaps,
  margins: array[Body, array[Arm, array[PER_ARM_MARGINS, float]]],
  leaps: openArray[array[2, float]],
): float =
  ## Add violation's terms: joined hands apart, out of band and turned past their grip.
  ##   Then pairs nearer than clearance, joints past margin, then each arm capsule's leap.
  for link in problem.links:
    let
      a = arms[link.ends[0].body][link.ends[0].arm].join
      b = arms[link.ends[1].body][link.ends[1].arm].join
      apart = distance(a, b)
    result += apart * apart
    for hand in link.ends:
      let z = Metres(arms[hand.body][hand.arm].carried.z)
      result += max(0.0, float(problem.lower - z))^2 + max(0.0, float(z - problem.upper))^2
    result += gripBroken(
      rig,
      arms[link.ends[0].body][link.ends[0].arm],
      arms[link.ends[1].body][link.ends[1].arm],
      problem.style.margin,
    )
  for gap in gaps.nearOnes:
    if gap < problem.style.clearance: result += float(problem.style.clearance - gap)^2
  for k in problem.crossing:
    if gaps.values[k] < CROSS_ROOM:
      result += onUpper(problem, arms, k) * float(CROSS_ROOM - gaps.values[k])^2
  for who in Body:
    let
      (left, right) = (arms[who][Arm.Left], arms[who][Arm.Right])
      across = right.capsules[PartArm.Girdle].a - left.capsules[PartArm.Girdle].a
      apart = Metres(dot(right.elbow - left.elbow, across) / sqrt(dot(across, across)))
    result += max(0.0, float(ELBOW_ROOM - apart))^2
  for terms_arms in margins:
    for terms in terms_arms:
      for term in terms: result += term
  for ends in leaps:
    for term in ends: result += term


func initGaps(problem: Problem, capsules: seq[Capsule]): Gaps =
  ## Build every pair's gap, each one free to add.
  result.near = newSeq[uint64]((problem.pairs.len + 63) div 64)
  for k, (i, j) in problem.pairs:
    result.values.add gap(capsules[i], capsules[j])
    result.mark(k, Metres(Inf))


func leaps(problem: Problem; capsules, before: seq[Capsule]; first_arm: int):
    seq[array[2, float]] =
  ## Measure each arm capsule's leap terms since last moment, or none where there is no last moment.
  if before.len > 0:
    # Arms only: trunks and faces are carried by turn itself.
    for k in first_arm ..< first_arm + ARM_CAPSULES:
      result.add leaps(problem, capsules[k], before[k])


func cramped*(rig: Rig, problem: Problem, placed: Placed): float =
  ## Measure how near this pose sits to what it must keep, inside its margins.
  ##   Capsules nearer than `ROOMY` and joined hands nearer band's edge than `ROOMY` cost by square.
  cramped(problem, placed.arms, initGaps(problem, placed.toCapsules))


func violation*(rig: Rig, problem: Problem, placed: Placed, before: seq[Capsule]): float =
  ## Add squares by which this pose breaks what plan must keep.
  let capsules = placed.toCapsules
  violation(rig, problem, placed.arms, initGaps(problem, capsules),
            margins(rig, problem, placed),
            leaps(problem, capsules, before, 2 * trunkCapsules(rig).len))

type Bounds = array[SIZE, (float, float)]  ## Define lower and upper end of each freedom of plan.


func initBounds(rig: Rig, margin: Radians, links: seq[Link]): Bounds =
  ## Set each freedom's ends: collarbones, waists and elbow at engine's own, sideways held nought.
  ##   Held hand holds anywhere from palm to fingertips.  Free hand holds nothing, its depth
  ##       whole hand, and hangs relaxed, as engine builds it (`rigid.build`).
  let near = float(touching(rig) + CLEAR)
  result[INDEX_APART] = (near, near + float(SPREAD_STANDING))
  result[INDEX_SIDEWAYS] = (0.0, 0.0)
  for who in Body: result[indexWaist(who)] = (float(rig.waist.lower), float(rig.waist.upper))
  for who in Body:
    for arm in Arm:
      let (fore, up) = (rig.collar[Collar.Fore], rig.collar[Collar.Up])
      result[indexArm(who, arm, FreedomArm.CollarFore)] = (float(fore.lower), float(fore.upper))
      result[indexArm(who, arm, FreedomArm.CollarUp)] = (float(up.lower), float(up.upper))
      for freedoms in [FREEDOMS_SHOULDER, FREEDOMS_WRIST]:
        for freedom in freedoms:
          result[indexArm(who, arm, freedom)] = (-TURN_BALL_MOST, TURN_BALL_MOST)
      result[indexArm(who, arm, FreedomArm.Elbow)] =
        (float(rig.range[Dof.Bend].lower), float(rig.range[Dof.Bend].upper - margin))
      result[indexDepth(who, arm)] = (float(rig.hand), float(rig.hand))
  for link in links:
    for hand in link.ends:
      result[indexDepth(hand.body, hand.arm)] = (float(gripAtPalm(rig)), float(gripAtTips(rig)))


func clamped(plan: Plan, bounds: Bounds): Plan =
  ## Hold every freedom of plan inside its bounds.
  for k in 0..<SIZE: result[k] = clamp(plan[k], bounds[k][0], bounds[k][1])



#[ Reckoning ]#

const FAR_SLOP = Metres(TOLERANCE_ABS * SCALE_BODY)
  ## Hold metres by which two capsules' balls must clear every threshold for gap to go unreckoned.
  ##   It is tolerance at scale of body, while rounding of bound and of gap are some 1e-15 metre.
  ##   So pair left out is one whose term no sum would add.

type  #  Define what weighing keeps between steps, so each step reckons only what moved.
  Ball = tuple[centre: Vector, reach: Metres]  ## Define ball holding one capsule whole.

  Reckoning = object
    ## Define one pose's cost term by term, so step of one freedom re-reckons only what it moves.
    ##   Each term is reckoned by what plain cost reckons it with, and every sum runs in
    ##       plain cost's order.  So cost is same to last bit (`tests/test_plan.nim`).
    ##   Gap whose balls keep it past every threshold reads `Inf`: no sum adds it.
    placed: Placed
    capsules: seq[Capsule]  ## List capsules as `toCapsules` lists them.
    balls: seq[Ball]  ## Hold each capsule's ball.
    gaps: Gaps
    first_arm: int  ## Locate first arm capsule in `capsules`.
    first_face: int  ## Locate first face in `capsules`, after every arm's.
    trunk: seq[Capsule]  ## Hold one trunk's capsules in body's own frame (`rigid.trunkCapsules`).
    face: Capsule  ## Hold one face in body's own frame (`rigid.faceCapsule`).
    eases: array[Body, array[Arm, array[PER_ARM_EASES, float]]]
    waists: array[Body, float]
    margins: array[Body, array[Arm, array[PER_ARM_MARGINS, float]]]
    leaps: seq[array[2, float]]  ## Hold each arm capsule's, or none with no last moment.


func ballBounding(capsule: Capsule): Ball =
  ## Build ball holding capsule whole: its middle, and half its length and its radius.
  ((capsule.a + capsule.z) * 0.5, Metres(distance(capsule.a, capsule.z) * 0.5) + capsule.radius)


func gap(r: Reckoning; i, j: int; threshold: Metres): Metres =
  ## Measure gap between capsules `i` and `j`, or `Inf` where their balls alone keep them
  ##     `threshold` apart.
  ##   Segment lies inside its ball, so gap is never less than balls'.
  ##   Balls are compared squared, both sides positive, and slop covers rounding.
  let
    (p, q) = (r.balls[i], r.balls[j])
    reach = p.reach + q.reach + threshold + FAR_SLOP
    (x, y, z) = (p.centre.x - q.centre.x, p.centre.y - q.centre.y, p.centre.z - q.centre.z)
  if x * x + y * y + z * z >= float(reach) * float(reach): return Metres(Inf)
  gap(r.capsules[i], r.capsules[j])


func thresholdNear(problem: Problem): Metres =
  ## Get gap beyond which pair adds to no sum: clearance, and `ROOMY` where cramped is weighed.
  if problem.style.slack > 0.0: max(max(problem.style.clearance, ROOMY), CROSS_ROOM)
  else: max(problem.style.clearance, CROSS_ROOM)


proc reckon(
  r: var Reckoning,
  rig: Rig,
  problem: Problem,
  plan: Plan,
  wind: TurnsSimulation,
  before: seq[Capsule],
) =
  ## Compute every term of pose at `plan`.
  ##   Trunk and face are built at first reckoning, and placed from what `r` holds after it.
  if r.trunk.len == 0:
    r.trunk = trunkCapsules(rig)
    r.face = faceCapsule(r.trunk)
  r.placed = place(rig, plan, wind, problem.is_away, problem.turner, r.trunk, r.face)
  r.capsules = r.placed.toCapsules
  r.first_arm = 2 * r.placed.trunks[Body.One].len
  r.first_face = r.first_arm + ARM_CAPSULES
  r.balls.setLen(r.capsules.len)
  for k, capsule in r.capsules: r.balls[k] = ballBounding(capsule)
  let threshold = thresholdNear(problem)
  r.gaps.values.setLen(problem.pairs.len)
  r.gaps.near.setLen((problem.pairs.len + 63) div 64)
  for k, (i, j) in problem.pairs:
    r.gaps.values[k] = r.gap(i, j, threshold)
    r.gaps.mark(k, threshold)
  r.eases = eases(rig, r.placed)
  r.waists = waists(rig, plan)
  r.margins = margins(rig, problem, r.placed)
  r.leaps = leaps(problem, r.capsules, before, r.first_arm)


type Weighing = object
  ## Define what one stage of `solve` weighs every pose by, beyond pose itself.
  ##   Fields are open to `tests/test_plan.nim`, which weighs plain cost by them.
  problem*: Problem
  wind*: TurnsSimulation
  before*: seq[Capsule]  ## Hold last moment's capsules, or none.
  last*, bias*: Plan
  weight*, holding*: float  ## Set weight on violation, and on staying near `last`.


func straightOver(problem: Problem, placed: Placed): float =
  ## Measure turns connection that runs straight winds on itself past hoop's own, either way.
  ##   Below nought where hoop winds more, as swan's does (`vector.writhe`).
  ##   Each read shoulder to shoulder through lead's join, as reader reads it (`read.polyline`).
  for link in problem.links:
    let
      a = placed.arms[link.ends[0].body][link.ends[0].arm]
      b = placed.arms[link.ends[1].body][link.ends[1].arm]
      coil = abs(writhe([a.shoulder, a.elbow, a.wrist, a.join, b.wrist, b.elbow, b.shoulder]))
    result += (if link.ends[0].arm == problem.straight.get: coil else: -coil)


func total(r: Reckoning, rig: Rig, weighing: Weighing, plan: Plan): float =
  ## Weigh pose: comfort, weighted violation, stay near last, bias, slack, gather and hoop.
  let problem = weighing.problem
  result = comfort(r.eases, r.waists) +
      weighing.weight * violation(rig, problem, r.placed.arms, r.gaps, r.margins, r.leaps)
  for k in 0..<SIZE:
    result += weighing.holding * (plan[k] - weighing.last[k])^2 + weighing.bias[k] * plan[k]
  if problem.style.slack > 0.0:
    result += problem.style.slack * cramped(problem, r.placed.arms, r.gaps)
  if problem.style.gather > 0.0 and problem.links.len == 2:
    let
      (one, two) = (problem.links[0].ends[0], problem.links[1].ends[0])
      first = r.placed.arms[one.body][one.arm].join
      second = r.placed.arms[two.body][two.arm].join
    result += problem.style.gather * distance(first, second)^2
  if problem.straight.isSome and abs(weighing.wind) > HOOP_FROM:
    result += HOOP * max(0.0, problem.straightOver(r.placed) + HOOP_ROOM)^2


#  Construct LUT of what each arm freedom moves: its arm, and first link of that arm it moves.
#    Collarbone moves girdle on, shoulder upper arm on, elbow forearm on.
#    Wrist and depth move hand alone.
#    Walks plan's layout once, at compile time, so no step works arm or link out of number.
#    Each lookup is one load from constant table (emitted C read).
const LUT_MOVED_BY_FREEDOM = block:
  const lut_link_by_freedom: array[FreedomArm, LinkArm] = [
    LinkArm.Girdle, LinkArm.Girdle, LinkArm.Upper, LinkArm.Upper, LinkArm.Upper, LinkArm.Fore,
    LinkArm.Palm, LinkArm.Palm, LinkArm.Palm,
  ]
  var lut: array[ARM_FIRST..SIZE-1, tuple[hand: Hand, first: LinkArm]]
  for who in Body:
    for arm in Arm:
      for freedom in FreedomArm:
        lut[indexArm(who, arm, freedom)] = ((who, arm), lut_link_by_freedom[freedom])
      lut[indexDepth(who, arm)] = ((who, arm), LinkArm.Palm)
  lut

func armMoved(freedom: int): Hand = LUT_MOVED_BY_FREEDOM[freedom].hand
  ## Find arm that arm freedom belongs to.

func firstMoved(freedom: int): LinkArm = LUT_MOVED_BY_FREEDOM[freedom].first
  ## Find first link of its arm that arm freedom moves.


type Moving = object
  ## Define pairs each step moves, listed once for every step of one solve.
  ##   Fields are open to `tests/test_plan.nim`, which steps each freedom by them.
  arms*: array[Body, array[Arm, array[LinkArm, seq[int]]]]
    ## List pairs by arm, and first link its step moves.
  bodies*: array[Body, seq[int]]  ## List pairs by body whose frame moves.


func movedPairs(problem: Problem): Moving =
  ## List pairs that each step moves: one arm's from link `first` on, and each of body's capsules.
  ##   Read off owner of each capsule (`Problem.shapes`), in pairs' own order.

  func isMoved(shape: Shape, hand: Hand, first: LinkArm): bool =
    ## Decide whether step of arm of `hand` from link `first` on moves capsule `shape`.
    shape.owner == Owner.Limb and shape.who == hand.body and shape.arm == hand.arm and
        LUT_LINK_BY_PART[shape.part] >= first

  for k, (a, b) in problem.pairs:
    let (p, q) = (problem.shapes[a], problem.shapes[b])
    for who in Body:
      for arm in Arm:
        for first in LinkArm:
          if p.isMoved((who, arm), first) or q.isMoved((who, arm), first):
            result.arms[who][arm][first].add k
    for who in Body:
      if p.who == who or q.who == who: result.bodies[who].add k


func indexCapsule(first_arm: int, who: Body, arm: Arm, part: PartArm): int =
  ## Locate capsule of arm among those `toCapsules` lists, from `first_arm` on.
  ##   Arms run in plan's order (`rigid.order`), and parts of each arm in `PartArm`'s order.
  first_arm + PER_ARM_CAPSULES * order(who, arm) + ord(part)


type Held = object  ## Define what one arm's step re-reckoned away from, to put back.
  arm: ArmPlaced
  balls: array[PartArm, Ball]
  ease: array[PER_ARM_EASES, float]
  margin: array[PER_ARM_MARGINS, float]
  leaps: array[PartArm, array[2, float]]
  gaps: seq[Metres]  ## Hold gap of each moved pair, in order moved.
  near: seq[uint64]


func stepArm(
  r: var Reckoning,
  held: var Held,
  rig: Rig,
  problem: Problem,
  plan: Plan,
  wind: TurnsSimulation,
  freedom: int,
  moved: seq[int],
  before: seq[Capsule],
) =
  ## Re-reckon `r` for `plan`, which differs from pose it holds in one arm freedom alone.
  ##   Keep in `held` what it held.
  ##   Every other arm, every trunk and each body's frame are untouched by arm freedom.  So
  ##       each term reckoned again is reckoned from what plain cost reckons it from.  And
  ##       every other term is as plain cost has it.
  let
    (who, arm) = armMoved(freedom)
    first_arm = r.first_arm
    threshold = thresholdNear(problem)
  held.arm = r.placed.arms[who][arm]
  held.ease = r.eases[who][arm]
  held.margin = r.margins[who][arm]
  r.placed.arms[who][arm] = placeArm(
    rig,
    plan,
    who,
    arm,
    axesChest(plan, who, wind, problem.is_away, problem.turner),
    some(firstMoved(freedom)),
    held.arm,
  )
  for part in PartArm:
    let k = indexCapsule(first_arm, who, arm, part)
    held.balls[part] = r.balls[k]
    r.capsules[k] = r.placed.arms[who][arm].capsules[part]
    r.balls[k] = ballBounding(r.capsules[k])
    if r.leaps.len > 0:
      held.leaps[part] = r.leaps[k-first_arm]
      r.leaps[k-first_arm] = leaps(problem, r.capsules[k], before[k])
  held.near.setLen(r.gaps.near.len)
  for w in 0..<r.gaps.near.len: held.near[w] = r.gaps.near[w]
  held.gaps.setLen(moved.len)
  for n, k in moved:
    held.gaps[n] = r.gaps.values[k]
    let (a, b) = problem.pairs[k]
    r.gaps.values[k] = r.gap(a, b, threshold)
    r.gaps.mark(k, threshold)
  r.eases[who][arm] = easesArm(rig, r.placed.arms[who][arm], arm)
  r.margins[who][arm] = marginsArm(rig, problem, r.placed.arms[who][arm], arm)


func restore(r: var Reckoning, held: Held, freedom: int, moved: seq[int]) =
  ## Put back pose `stepArm` re-reckoned away from.
  let
    (who, arm) = armMoved(freedom)
    first_arm = r.first_arm
  r.placed.arms[who][arm] = held.arm
  for part in PartArm:
    let k = indexCapsule(first_arm, who, arm, part)
    r.capsules[k] = held.arm.capsules[part]
    r.balls[k] = held.balls[part]
    if r.leaps.len > 0: r.leaps[k-first_arm] = held.leaps[part]
  for n, k in moved: r.gaps.values[k] = held.gaps[n]
  for w in 0..<held.near.len: r.gaps.near[w] = held.near[w]
  r.eases[who][arm] = held.ease
  r.margins[who][arm] = held.margin


type HeldBody = object  ## Define what one body's step re-reckoned away from, to put back.
  arms: array[Arm, ArmPlaced]
  trunk: seq[Capsule]
  face: Capsule
  balls_trunk: seq[Ball]
  balls_arms: array[Arm, array[PartArm, Ball]]
  ball_face: Ball
  leaps: array[Arm, array[PartArm, array[2, float]]]
  waists: array[Body, float]
  gaps: seq[Metres]  ## Hold gap of each moved pair, in order moved.
  near: seq[uint64]


func bodyMoving(freedom: int): Body =
  ## Find body whose frame freedom moves: one's waist turns lead, apart and other waist follow.
  if freedom == indexWaist(Body.One): Body.One else: Body.Two


func stepBody(
  r: var Reckoning,
  held: var HeldBody,
  rig: Rig,
  problem: Problem,
  plan: Plan,
  wind: TurnsSimulation,
  freedom: int,
  moved: seq[int],
  before: seq[Capsule],
) =
  ## Re-reckon `r` for `plan`, which differs from pose it holds in one freedom of body.
  ##   That freedom is where body stands or which way it faces.
  ##   Keep in `held` what it held.
  ##   Body's capsules move together, its arms' joints read same, and other body stands
  ##       where it stood.  So every capsule of body is carried into world again, and pairs it is
  ##       in reckoned again.
  let
    who = bodyMoving(freedom)
    axes = axesChest(plan, who, wind, problem.is_away, problem.turner)
    trunk = r.trunk.len
    threshold = thresholdNear(problem)
  held.trunk.setLen(trunk)
  held.balls_trunk.setLen(trunk)
  for t in 0..<trunk:
    let k = ord(who) * trunk + t
    held.trunk[t] = r.capsules[k]
    held.balls_trunk[t] = r.balls[k]
    r.capsules[k] = (axes.toWorld(r.trunk[t].a), axes.toWorld(r.trunk[t].z), r.trunk[t].radius)
    r.placed.trunks[who][t] = r.capsules[k]
    r.balls[k] = ballBounding(r.capsules[k])
  let face = r.first_face + ord(who)
  held.face = r.capsules[face]
  held.ball_face = r.balls[face]
  r.capsules[face] = (axes.toWorld(r.face.a), axes.toWorld(r.face.z), r.face.radius)
  r.placed.faces[who] = r.capsules[face]
  r.balls[face] = ballBounding(r.capsules[face])
  for arm in Arm:
    held.arms[arm] = r.placed.arms[who][arm]
    r.placed.arms[who][arm] = placeArm(rig, plan, who, arm, axes, none(LinkArm), held.arms[arm])
    for part in PartArm:
      let k = indexCapsule(r.first_arm, who, arm, part)
      held.balls_arms[arm][part] = r.balls[k]
      r.capsules[k] = r.placed.arms[who][arm].capsules[part]
      r.balls[k] = ballBounding(r.capsules[k])
      if r.leaps.len > 0:
        held.leaps[arm][part] = r.leaps[k-r.first_arm]
        r.leaps[k-r.first_arm] = leaps(problem, r.capsules[k], before[k])
  held.waists = r.waists
  r.waists = waists(rig, plan)
  held.near.setLen(r.gaps.near.len)
  for w in 0..<r.gaps.near.len: held.near[w] = r.gaps.near[w]
  held.gaps.setLen(moved.len)
  for n, k in moved:
    held.gaps[n] = r.gaps.values[k]
    let (a, b) = problem.pairs[k]
    r.gaps.values[k] = r.gap(a, b, threshold)
    r.gaps.mark(k, threshold)


func restoreBody(r: var Reckoning, held: HeldBody, freedom: int, moved: seq[int]) =
  ## Put back pose `stepBody` re-reckoned away from.
  let
    who = bodyMoving(freedom)
    trunk = r.trunk.len
  for t in 0..<trunk:
    let k = ord(who) * trunk + t
    r.capsules[k] = held.trunk[t]
    r.placed.trunks[who][t] = held.trunk[t]
    r.balls[k] = held.balls_trunk[t]
  let face = r.first_face + ord(who)
  r.capsules[face] = held.face
  r.placed.faces[who] = held.face
  r.balls[face] = held.ball_face
  for arm in Arm:
    r.placed.arms[who][arm] = held.arms[arm]
    for part in PartArm:
      let k = indexCapsule(r.first_arm, who, arm, part)
      r.capsules[k] = held.arms[arm].capsules[part]
      r.balls[k] = held.balls_arms[arm][part]
      if r.leaps.len > 0: r.leaps[k-r.first_arm] = held.leaps[arm][part]
  r.waists = held.waists
  for n, k in moved: r.gaps.values[k] = held.gaps[n]
  for w in 0..<held.near.len: r.gaps.near[w] = held.near[w]


proc weigh(r: var Reckoning, rig: Rig, weighing: Weighing, plan: Plan): float =
  ## Weigh pose at `plan`, every term reckoned afresh into `r`.
  r.reckon(rig, weighing.problem, plan, weighing.wind, weighing.before)
  r.total(rig, weighing, plan)


const  #  Set numerics of `solve`: step of gradient, line search, kept pairs and stop.
  STEP_GRADIENT = 1e-7
    ## Set step of forward difference that reads gradient, in each freedom's own unit.
    ##   Near square root of float's precision, 1.5e-8, where error of truncation and of rounding
    ##       balance.
  DECREASE_SUFFICIENT = 1e-4
    ## Set share of decrease that slope promises and step must give, for line search to take it.
    ##   Armijo's condition, small, so step that lowers cost at all is mostly taken.
    ##   Chosen, and unmeasured.
  CURVATURE_LEAST = 1e-12
    ## Bound curvature of step against change of gradient, under which pair is not kept.
    ##   Kept pair needs it above nought, or search direction leaves descent.
    ##   Chosen, and unmeasured.
  IMPROVEMENT_LEAST = 1e-12
    ## Bound improvement of one step, relative to cost, under which search stops.
    ##   Chosen; what looser bound costs answers is unmeasured.


func stepped(
  here: var Reckoning,
  held: var Held,
  held_body: var HeldBody,
  rig: Rig,
  weighing: Weighing,
  plan: Plan,
  bounds: Bounds,
  moving: Moving,
): Plan =
  ## Weigh pose one forward step along each free freedom from `plan`, which `here` holds.
  ##   Nought for freedom held.
  ##   Each step re-reckons what it moves in `here`, and puts it back.  Arm freedom re-reckons
  ##       its arm from link it moves, and body's freedom every capsule of body.
  for k in 0..<SIZE:
    # Exact: held freedom's two ends are one value (`initBounds`).
    if bounds[k][0] == bounds[k][1]: continue
    var z = plan
    z[k] += STEP_GRADIENT
    if k < ARM_FIRST:
      let moved = moving.bodies[bodyMoving(k)]
      here.stepBody(held_body, rig, weighing.problem, z, weighing.wind, k, moved, weighing.before)
      result[k] = here.total(rig, weighing, z)
      here.restoreBody(held_body, k, moved)
      continue
    let
      hand = armMoved(k)
      moved = moving.arms[hand.body][hand.arm][firstMoved(k)]
    here.stepArm(held, rig, weighing.problem, z, weighing.wind, k, moved, weighing.before)
    result[k] = here.total(rig, weighing, z)
    here.restore(held, k, moved)


type Solved* = object  ## Define one moment planned.
  plan*: Plan
  broken*: float  ## Hold violation left: nought kept everything.
  cost*: float  ## Hold comfort there.


proc solve*(
  rig: Rig;
  problem: Problem;
  start, last: Plan;
  wind: TurnsSimulation;
  before: seq[Capsule];
  stay = none(float);
  iterations = 200;
  bias = default(Plan);
): Solved =
  ## Find comfiest pose near `last`, by penalty on what must be kept, on growing weight.
  ##   Limited-memory quasi-Newton on numerical gradient, bounds by clamping.
  let
    bounds = initBounds(rig, problem.style.margin, problem.links)
    holding = stay.get(problem.style.stay)
  var x = clamped(start, bounds)
  let moving = movedPairs(problem)
  var
    here, there: Reckoning  #  Hold pose at `x`, and pose last weighed.
    held: Held
    held_body: HeldBody
  for stage in 0..2:
    let weighing = Weighing(problem: problem, wind: wind, before: before, last: last,
                            bias: bias, weight: [1e3, 1e5, 1e7][stage], holding: holding)
    proc cost(r: var Reckoning, y: Plan): float = r.weigh(rig, weighing, y)
      ## Weigh pose `y`, every term reckoned afresh into `r`.
    proc gradient(y: Plan, at: float): Plan =
      ## Read gradient of cost by forward difference, `at` being cost at `y`, which `here`
      ##     holds.
      let costs = stepped(here, held, held_body, rig, weighing, y, bounds, moving)
      for k in 0..<SIZE:
        if bounds[k][0] == bounds[k][1]: continue  # Exact: held freedom, as `stepped` reads it.
        result[k] = (costs[k] - at) / STEP_GRADIENT
    const memory = 8  # Pairs kept: oldest is written over once ring is full.
    var
      steps, changes: array[memory, Plan]  # Ring of pairs, `first` oldest, `count` kept.
      curvatures: array[memory, float]  # Hold sᵀy of each pair, summed once as it is kept.
      (first, count) = (0, 0)
      cost_x = cost(here, x)
      g = gradient(x, cost_x)
    for iteration in 0..<iterations:
      # Two-loop recursion for search direction, newest pair first.  `projection_step` is sᵀq,
      #     `projection_change` yᵀq and `square_change` yᵀy.
      var
        q = g
        alphas: array[memory, float]
      for i in countdown(count - 1, 0):
        let m = (first + i) mod memory
        var projection_step = 0.0
        for k in 0..<SIZE: projection_step += steps[m][k] * q[k]
        alphas[m] = projection_step / curvatures[m]
        for k in 0..<SIZE: q[k] -= alphas[m] * changes[m][k]
      if count > 0:
        let newest = (first + count - 1) mod memory
        var square_change = 0.0
        for k in 0..<SIZE: square_change += changes[newest][k] * changes[newest][k]
        for k in 0..<SIZE: q[k] *= curvatures[newest] / square_change
      for i in 0..<count:
        let m = (first + i) mod memory
        var projection_change = 0.0
        for k in 0..<SIZE: projection_change += changes[m][k] * q[k]
        let beta = projection_change / curvatures[m]
        for k in 0..<SIZE: q[k] += steps[m][k] * (alphas[m] - beta)
      var slope = 0.0
      for k in 0..<SIZE: slope -= g[k] * q[k]
      if slope >= 0.0:
        # Not descent: forget history, fall back to steepest descent.
        (first, count) = (0, 0)
        q = g
        slope = 0.0
        for k in 0..<SIZE: slope -= g[k] * g[k]
      # Backtracking line search.
      var
        length = (if count == 0: 0.1 / max(sqrt(-slope), 0.1) else: 1.0)
        is_accepted = false
        y: Plan
        cost_y: float
      for tries in 0..<30:
        for k in 0..<SIZE: y[k] = x[k] - length * q[k]
        y = clamped(y, bounds)
        cost_y = cost(there, y)
        if cost_y <= cost_x + DECREASE_SUFFICIENT * length * slope:
          is_accepted = true
          break
        length *= 0.5
      if not is_accepted: break
      swap(here, there)
      let gradient_y = gradient(y, cost_y)
      var
        step, change: Plan
        curvature = 0.0
      for k in 0..<SIZE:
        step[k] = y[k] - x[k]
        change[k] = gradient_y[k] - g[k]
        curvature += step[k] * change[k]
      if curvature > CURVATURE_LEAST:
        let slot = (first + count) mod memory
        (steps[slot], changes[slot], curvatures[slot]) = (step, change, curvature)
        if count < memory: inc count
        else: first = (first + 1) mod memory
      let improvement = cost_x - cost_y
      x = y
      cost_x = cost_y
      g = gradient_y
      if improvement < IMPROVEMENT_LEAST * max(1.0, abs(cost_x)): break
  result.plan = x
  let placed = place(rig, x, wind, problem.is_away, problem.turner)
  result.broken = violation(rig, problem, placed, before)
  result.cost = comfort(rig, placed, x)



#[ Path ]#

const  #  Bound violation plan counts as kept, and turns between its moments.
  KEPT* = 1e-6
    ## Bound violation under which plan counts as keeping everything: millimetre squared.
  STRIDE* = 0.02'turnsSimulation  ## Hold turns between two moments of plan, as walk's own step.

type Path* = object  ## Define planned turn: one pose per moment, and how far it got.
  winds*: seq[TurnsSimulation]
  plans*: seq[Plan]
  is_reached*: bool
  problem*: Problem  ## Hold what was planned: hold, band and turner each moment stands by.
  direction*: float


func phase(wind: TurnsSimulation, is_away: bool): TurnsSimulation =
  ## Measure how far round from face to face couple are wound, turns, nought to whole.
  ##   Whole turns fold away.
  TurnsSimulation(floorMod(float(wind) + (if is_away: 0.5 else: 0.0), 1.0))


func away(wind: TurnsSimulation, is_away: bool): TurnsSimulation =
  ## Measure how far couple are from face to face, turns, nought to half.
  let turned = phase(wind, is_away)
  min(turned, 1'turnsSimulation - turned)


func bandAt*(
  rig: Rig, band: Band, wind: TurnsSimulation, direction: float, is_away: bool, room: Metres
): tuple[lower, upper: Metres] =
  ## Get band plan holds joined hands to: judge's own where judge reads it, with margin.
  ##   Band is continuous between, as carry lets hands down and lifts them.
  ##   Held at torso or neck: that band at every wind, with torso band's slack facing.  Judge
  ##       holds it so there (`rigid.bandNow`).
  ##   Over crown, facing (`rigid.FACING` of way up): torso band and its slack.  Risen going up,
  ##       from quarter turn away: crown band less its sag.  Coming back, crown band to half way.
  if band != Band.Crown:
    let held = rig.band[band]
    return (held.lower - SAG + room, held.upper + OVER - room)
  let
    torso = rig.band[Band.Torso]
    crown = rig.band[Band.Crown]
    low_torso = torso.lower - SAG + room
    high_torso = torso.upper + OVER - room
    low_crown = crown.lower - SAG + room
    high_crown = crown.upper - room
    up = min(1.0, away(wind, is_away) / RAISE)
    is_leaving = wind =~ 0'turnsSimulation or
        ((phase(wind, is_away) < 0.5'turnsSimulation) == (direction > 0.0))
  const window = FACE_WINDOW
  if up <= window: return (low_torso, high_torso)
  if is_leaving:
    (low_torso + clamp((up - window) / (1.0 - window), 0.0, 1.0) * (low_crown - low_torso),
     high_torso + clamp((up - window) / 0.2, 0.0, 1.0) * (high_crown - high_torso))
  else:
    (low_torso + clamp((up - window) / (0.5 - window), 0.0, 1.0) * (low_crown - low_torso),
     high_torso + clamp((up - window) / (0.5 - window), 0.0, 1.0) * (high_crown - high_torso))

func spread(x: float): float = x - floor(x)
  ## Take fractional part: deterministic scatter for starts and nudges.


func hanging*(rig: Rig, apart: Metres): Plan =
  ## Make plan that hangs every arm, elbow soft at its neutral, couple `apart` axis to axis.
  result[INDEX_APART] = float(apart)
  for who in Body:
    for arm in Arm:
      result[indexArm(who, arm, FreedomArm.Elbow)] = float(rig.range[Dof.Bend].neutral)


proc planRest*(rig: Rig, problem: var Problem, tries = 8): tuple[plan: Plan, broken: float] =
  ## Find comfiest rest pose from several starts: couple stand where rest sits easiest.
  ##   Starts are fixed, so plan is same on every build and every core.
  let (lower, upper) =
    bandAt(rig, problem.band, 0'turnsSimulation, 1.0, problem.is_away, problem.style.room)
  problem.lower = lower
  problem.upper = upper
  result.broken = Inf
  var best = Inf
  for k in 0..<tries:
    var start = hanging(rig, Metres(0.45 + 0.06 * float((k + problem.style.seed) mod tries)))
    # Deterministic spread of starting arms, by golden ratio.
    for j in ARM_FIRST..<DEPTH_FIRST:
      start[j] += 0.4 *
          (spread(float(j * (k + 1 + 17 * problem.style.seed)) * 0.6180339887) - 0.5) *
          float(min(k + problem.style.seed, 1))
    let solved =
      solve(rig, problem, start, start, 0'turnsSimulation, @[], stay = some(0.0), iterations = 400)
    if solved.broken < KEPT and solved.cost < best:
      best = solved.cost
      result = (solved.plan, solved.broken)


proc rearrangeAtFaceToFace(rig: Rig, problem: var Problem, path: var Path, failures: int): bool =
  ## Return to last moment couple faced, and place arms afresh there at standing wind, many leaps.
  ##   Way down into facing decides way up.
  ##   False where no moment past rest faced, path then as it was.
  var facing_at = none(int)
  for k in countdown(path.winds.len - 1, 0):
    if min(1.0, away(path.winds[k], problem.is_away) / RAISE) <= FACE_WINDOW:
      facing_at = some(k)
      break
  if facing_at.isNone or facing_at.get == 0: return false

  # Cut path back to that moment, and hold hands to its band.
  path.winds.setLen(facing_at.get + 1)
  path.plans.setLen(facing_at.get + 1)
  let
    at = path.winds[^1]
    (lower_at, upper_at) =
      bandAt(rig, problem.band, at, path.direction, problem.is_away, problem.style.room)
  problem.lower = lower_at
  problem.upper = upper_at

  # Walk arms off from there, keeping each walk that holds.
  for walk in 0..<12:
    var start = path.plans[^1]
    for j in ARM_FIRST..<DEPTH_FIRST:
      start[j] += 0.3 * (spread(float(j * (walk + 5) + 31 * failures +
                                      17 * problem.style.seed) * 0.6180339887) - 0.5) * 2.0
    let
      here = place(rig, path.plans[^1], at, problem.is_away, problem.turner).toCapsules
      moved = solve(rig, problem, start, path.plans[^1], at, here, stay = some(0.0))
    if moved.broken < KEPT:
      path.winds.add at
      path.plans.add moved.plan
  true


proc nudgeBack(rig: Rig, problem: var Problem, path: var Path, failures: int) =
  ## Nudge arms within one leap, at wind two moments back for each failure.

  # Cut path back, and hold hands to band of moment it stops at.
  let back = min(path.winds.len - 1, 2 * failures)
  path.winds.setLen(path.winds.len - back)
  path.plans.setLen(path.plans.len - back)
  let
    at = path.winds[^1]
    (lower_at, upper_at) =
      bandAt(rig, problem.band, at, path.direction, problem.is_away, problem.style.room)
  problem.lower = lower_at
  problem.upper = upper_at

  # Nudge arms four ways, keeping each nudge that holds.
  for nudge in 0..<4:
    var start = path.plans[^1]
    for j in ARM_FIRST..<DEPTH_FIRST:
      start[j] += 0.1 * sqrt(float(failures)) *
          (spread(float(j * (nudge + 7 * failures)) * 0.7548776662) - 0.5) * 2.0
    let
      here = place(rig, path.plans[^1], at, problem.is_away, problem.turner).toCapsules
      nudged = solve(rig, problem, start, path.plans[^1], at, here, stay = some(0.02))
    if nudged.broken < KEPT:
      path.winds.add at
      path.plans.add nudged.plan


proc planPath*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  is_away: bool,
  turns: TurnsSimulation,
  style: Style,
  turner = Body.Two,
  straight = none(Arm),
): Path =
  ## Plan couple from rest to `turns` of wind, `turner` turning, moment by moment.
  ##   Go as far as plan keeps everything, joined hands at `band` (`bandAt`).
  ##   Stuck, it backs off, nudges arms at standing wind and tries again.
  ##   Swan's straight pair, where named, draws hoop round it past whole turn (`Problem.straight`).
  var problem = initProblem(rig, band, links, is_away, turner)
  problem.style = style
  problem.straight = straight
  let rest = planRest(rig, problem)
  if rest.broken >= KEPT: return
  let direction = (if turns >= 0'turnsSimulation: 1.0 else: -1.0)
  result.problem = problem
  result.direction = direction
  result.winds = @[0'turnsSimulation]
  result.plans = @[rest.plan]
  var
    stride = STRIDE
    failures = 0
    bias: Plan
    biased = 0
  while not isAtLeast(abs(result.winds[^1]), abs(turns)):
    if biased > 0:
      dec biased
      if biased == 0: bias = default(Plan)
    let
      wind = result.winds[^1]
      last = result.plans[^1]
      target = wind + direction * min(stride, abs(turns) - abs(wind))
      (lower, upper) = bandAt(rig, band, target, direction, is_away, style.room)
    problem.lower = lower
    problem.upper = upper
    let
      before = place(rig, last, wind, is_away, turner).toCapsules
      solved = solve(rig, problem, last, last, target, before, bias = bias)
    if solved.broken < KEPT:
      result.winds.add target
      result.plans.add solved.plan
      stride = min(STRIDE, 2.0 * stride)
      continue
    if stride > STRIDE / 16.0:
      stride = stride / 2.0
      continue
    inc failures
    if failures > 24: return
    # Every third time stuck, rearrange arms at last moment couple faced before going on.
    if failures mod 3 == 0 and rearrangeAtFaceToFace(rig, problem, result, failures):
      stride = STRIDE
      continue
    # Back off, nudge arms at that wind, and bias next moments off where they stuck.
    nudgeBack(rig, problem, result, failures)
    for j in ARM_FIRST..<DEPTH_FIRST:
      bias[j] = 0.02 * float(failures) *
                (spread(float(j * (3 + 11 * failures + 13 * problem.style.seed)) *
                        0.5698402910) - 0.5) * 2.0
    biased = 15
    stride = STRIDE
  result.is_reached = true



#[ Mirror ]#

func mirrored*(plan: Plan): Plan =
  ## Mirror pose across couple's line: each dancer's left arm is their right.
  ##   Reflection `M` flips body's right.  Collarbone's two angles are unchanged by it,
  ##       elbow too.  Turn `R(v)` becomes `M R M = R(-M v)`, so shoulder's and wrist's
  ##       vectors keep x and change sign in y and z.  Waists turn other way.
  const flipped = {FreedomArm.ShoulderY, FreedomArm.ShoulderZ, FreedomArm.WristY, FreedomArm.WristZ}
    #  Name freedoms of arm that mirror changes sign of: y and z of each ball's vector.
  result[INDEX_APART] = plan[INDEX_APART]
  result[INDEX_SIDEWAYS] = -plan[INDEX_SIDEWAYS]
  for who in Body: result[indexWaist(who)] = -plan[indexWaist(who)]
  for who in Body:
    for arm in Arm:
      let other = armOther(arm)
      for freedom in FreedomArm:
        let value = plan[indexArm(who, arm, freedom)]
        result[indexArm(who, other, freedom)] = (if freedom in flipped: -value else: value)
      result[indexDepth(who, other)] = plan[indexDepth(who, arm)]


func mirrored*(link: Link): Link =
  ## Mirror one connection: each hand on other arm.
  for k in 0..1:
    result.ends[k] = (link.ends[k].body, armOther(link.ends[k].arm))


func isMirrorSame*(links: seq[Link]): bool =
  ## Decide whether hold seen in mirror is same hold: true of both two-hand holds, not single ones.
  for link in links:
    let image = mirrored(link)
    var is_found = false
    for other in links:
      if (other.ends[0] == image.ends[0] and other.ends[1] == image.ends[1]) or
          (other.ends[0] == image.ends[1] and other.ends[1] == image.ends[0]):
        is_found = true
    if not is_found: return false
  true


func mirrored*(path: Path): Path =
  ## Mirror planned turn: same couple winding other way.
  result = path
  result.direction = -path.direction
  for i in 0..<path.winds.len:
    result.winds[i] = -path.winds[i]
    result.plans[i] = mirrored(path.plans[i])


func placings*(rig: Rig, plan: Plan, wind: TurnsSimulation, is_away: bool, turner = Body.Two):
    tuple[chests: array[Body, Stance], arms: array[Body, array[Arm, ArmPlacing]]] =
  ## Find where every body of couple stands at this plan, as engine places bodies.
  ##   It is what `rigid.placeBodies` is handed, so couple start where plan starts.
  ##   Each arm is placed as cost places it (`placeArm`), so engine stands what plan weighed.
  const trunk_axes: Matrix = [[1.0, 0.0, 0.0], [0.0, 0.0, -1.0], [0.0, 1.0, 0.0]]
    #  Hold trunk's and girdle's own axes in body's terms: right, up, back (`rigid.standing`).
  for who in Body:
    let
      axes = axesChest(plan, who, wind, is_away, turner)
      world: Matrix =
        [[axes.right.x, axes.fore.x, 0.0], [axes.right.y, axes.fore.y, 0.0], [0.0, 0.0, 1.0]]
    result.chests[who] = Stance(
      centre: (axes.origin.x, axes.origin.y),
      facing: facingChest(plan, who, wind, is_away, turner),
    )
    # TODO: Reckon only turns and joints here.  `placeArm` also reads edge, twist, cone and
    #     capsules, which this never reads (VII.3).
    #   Candidate: split part of `placeArm` that sets `turns` and `joints` into routine both
    #       call.
    #   Benefit: each moment of replay skips ten polynomials of edge and nine capsules per arm.
    #   Cost: one more routine, which must keep `first` and `held` as `placeArm` reads them.
    #   Evidence needed: time of one replay before and after (VII.5).
    for arm in Arm:
      let placed = placeArm(rig, plan, who, arm, axes)
      result.arms[who][arm] = ArmPlacing(
        root: axes.toWorld(rootCollar(rig, arm)),
        shoulder: placed.shoulder,
        elbow: placed.elbow,
        wrist: placed.wrist,
        collar: times(world, times(turnCollar(plan, who, arm), trunk_axes)),
        girdle: times(world, times(placed.turns[LinkArm.Girdle], trunk_axes)),
        upper: times(world, placed.turns[LinkArm.Upper]),
        fore: times(world, placed.turns[LinkArm.Fore]),
        palm: times(world, placed.turns[LinkArm.Palm]),
        depth: placed.depth,
      )
