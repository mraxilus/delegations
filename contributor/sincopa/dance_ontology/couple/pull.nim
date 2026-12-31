## Let person move one joint of couple by hand, and keep all else where it stands.
##
##   | pulled       | what comes along                                             |
##   |--------------|--------------------------------------------------------------|
##   | elbow        | lower arm, bent as it was; joined hand stays                 |
##   | hand, free   | elbow, on side of arm where it was                           |
##   | hand, joined | both hands of that connection, and both their arms           |
##   | knee         | shin and foot, which point where they did                    |
##   | foot         | knee, on side of leg where it was                            |
##   | head         | nothing                                                      |
##   | chest        | arms of dancer; joined hands stay                            |
##   | dancer       | arms, legs and head, as dancer turns or steps                |
##
##   Solver eases couple toward rest wherever nobody says where they stand (`settle`).
##     Person who pulls one hand says so of nothing else, so each other part is kept where it was.
##       Each arm is carried where it stood, and told, so that comfort draws it nowhere.
##       Follow is placed where they stood, and each waist is asked for turn that it has.
##   Pull is measured from couple as they were grabbed (`Posed`), however long it goes on.
##     So hand that is pulled out and back brings couple back too, within some centimetres.
##     Cost: each new grab starts from there, so many of them drift (`PROVENANCE.md`).
##   Every limit has last word: joint stops at its end, and joined hands stay joined.
##     Shin and foot have no capsule, so solver sees none of them, and pull keeps them off itself.
##   Dancer who turns or steps goes on by little at each call, so that nobody is put past what
##       bars way. Caller asks again at each picture, and they go on.
##   Target that is no number moves nobody.
##   Change from one couple to other adds up (`Change`): share of it moves other couple part way.
##     Each point is told in terms of its own dancer, and step of follow in those of lead.
##       So change made at one moment of dance fits every other, however couple have turned.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector
import ./[ask, figure {.all.}, limits, settle]
from ./field {.all.} import shoulder


type  #  Define couple under hand of person, and what tells two of them apart.
  Posed* = object  ## Define couple who stand, with all that says where.
    figure*: Figure  ## Hold couple as they are placed.
    turned*: array[Dancer, float]
    stoops*: Stoops
    pose*: Pose

  Change* = object  ## Define what tells one couple from other, part by part.
    turned: array[Dancer, float]
    place: Vector  ## Hold step of follow over floor, as lead faced before it.
    waists: array[Dancer, float]
    points: Pose  ## Hold each point off its own dancer; joined hands off lead.
    stoops: Stoops  ## Hold way of each limb as difference of two ways, so none is one unit long.

  Legs = array[Dancer, array[Side, Leg]]  ## Define joints of all four legs.


const  #  Set how firmly couple are kept, and how long one pull settles.
  THICK_SHIN = 0.045
    ## Take shin and foot as this thick about their middle line, in metres.
    ##   Calf of adult is some 11 centimetres across, and ankle 7.
  THICK_THIGH = 0.075  ## Take thigh as thick as its capsule (`figure`).
  FIRM_KEPT = 5.0  ## Keep each arm where it was so firmly, for each metre.
  FIRM_PULL = 6.0  ## Draw what is pulled so firmly.
  FIRM_ALONG = 2.0
    ## Take both arms of joined hands along so firmly.
    ##   Looser, elbows wander, and pull out and back leaves some 20 cm off.
    ##   Firmer, whole couple moves with hand more than it has to.
  FIRM_STEP = 12.0
    ## Hold follow who step so much more firmly than score does, for each metre.
    ##   Without it, arms that go along hold them back, and they go six tenths of way.
  KEEPING = 0.05  ## Keep whole pose near one that was grabbed, by this little.
  STEPS_PULL = 10  ## Settle one pull so long: person sees it next picture, and pulls on.
  STEPS_REST = 60  ## Settle so long once person lets go, and while dancer turns against arms.
  TURN_MOST = degToRad(10.0)
    ## Turn dancer on by so much at each call: whole circle faces as none does, so it would stand.
  STEP_MOST = 0.1  ## Move follow on by so much at each call, in metres: no body is as thin.
  WALK = 16  ## Look at so many places on way of leg, so that it stops ahead of other leg.
  EASES = 2  ## Ease what one pull broke so many times at most.
  NEAR = 0.01  ## Take elbow as at its place within this, in metres.
  GIVES = 2  ## Let lower arm give way so many times: more brings next to nothing.
  RIDES = 3  ## Find shoulder and elbow in so many rounds, where one rides with other.
  NOWHERE: Vector = (0.0, 0.0, 0.0)  ## Hold no way, for elbow that has none yet.
  TOUCH = 1e-9  ## Take legs as no nearer than before within this, in metres: sums are rounded.
  RESTS = 4  ## Let go so many times at most, until every limit holds.
  STRAIGHT = 0.999  ## Take leg as straight from this share of its length on.
  HALVINGS = 12  ## Halve way to end of joint so often, to stop there.
  FLOOR_ANY = 0.25  ## Let joined hands go this low, in metres: person says how high they are.
  CEILING_ANY = 2.25  ## Let them go this high.



#[ Couple ]#

func hips(posed: Posed, who: Dancer): tuple[right, fore: Vector] =
  ## Read axes that legs are told in.
  let turn = posed.turned.heading(who)
  ((cos(turn), sin(turn), 0.0), (-sin(turn), cos(turn), 0.0))


func inHips(posed: Posed; who: Dancer; side: Side; way: Vector): Vector =
  ## Read way as hips see it: out, ahead and up.
  let (right, fore) = posed.hips(who)
  (dot(way, right) * arm(who, side).hand, dot(way, fore), way.z)


func inRoom(posed: Posed; who: Dancer; side: Side; way: Vector): Vector =
  ## Read way in room that hips see so: undoes `inHips`.
  let (right, fore) = posed.hips(who)
  right * (way.x * arm(who, side).hand) + fore * way.y + (0.0, 0.0, way.z)


func isFinite(values: openArray[float]): bool =
  ## Say whether each value is number that place can have: ray that misses room gives none.
  for value in values:
    if value.classify in {fcNan, fcInf, fcNegInf}: return false
  true


func isFinite(at: Vector): bool = [at.x, at.y, at.z].isFinite
  ## Say whether place is one.


func furthest(
  is_open: proc (share: float): bool {.closure, noSideEffect.}; steps = 1
): float =
  ## Find how far way goes on before it is barred, where one looks at so many places along it.
  ##   One step asks after its end alone, and takes whole of way where that is open.
  var barred = 1.0
  for k in 1..steps:
    let share = float(k) / float(steps)
    if not is_open(share):
      barred = share
      break
    result = share
  if result >= 1.0: return
  for _ in 0..<HALVINGS:
    let middle = 0.5 * (result + barred)
    if is_open(middle): result = middle else: barred = middle


func eased(stoop: Stoop): Stoop =
  ## Bring neck and legs back inside their ends, along way to dancer who stands upright.
  ##   Solver judges them and moves neither, so couple with one past its end could go nowhere.
  const down: Vector = (0.0, 0.0, -1.0)
  result = stoop
  let share = furthest(proc (share: float): bool =
    roomNeck(stoop.nod * share, stoop.tilt * share, stoop.look * share) >= MARGIN)
  result.nod *= share
  result.tilt *= share
  result.look *= share
  for side in Side:
    let leg = stoop.legs[side]
    func bent(share: float): array[Bone, Vector] =
      ## Go part way from leg that hangs.
      result = leg
      for bone in Bone.Thigh..Bone.Shin:
        result[bone] = (down * (1.0 - share) + leg[bone] * share).unit.get(down)
    result.legs[side] = bent(furthest(proc (share: float): bool =
      let leg = bent(share)
      roomLeg(leg[Bone.Thigh], leg[Bone.Shin]) >= MARGIN))


func gap(legs: Legs): float =
  ## Measure least gap between shin or foot of any leg and any other leg, in metres.
  ##   Two thighs are left out, since solver keeps those apart.
  const thick: array[Bone, float] = [
    Bone.Thigh: THICK_THIGH, Bone.Shin: THICK_SHIN, Bone.Foot: THICK_SHIN,
  ]
  func spans(leg: Leg): array[Bone, tuple[a, z: Vector]] = [
    Bone.Thigh: (leg.hip, leg.knee), Bone.Shin: (leg.knee, leg.ankle),
    Bone.Foot: (leg.ankle, leg.ball),
  ]
    ## Read middle line of each link.
  let links = [
    legs[Dancer.Lead][Side.Left].spans, legs[Dancer.Lead][Side.Right].spans,
    legs[Dancer.Follow][Side.Left].spans, legs[Dancer.Follow][Side.Right].spans,
  ]
  result = Inf
  for i in 0..links.high:
    for j in i + 1 .. links.high:
      for a in Bone:
        for z in Bone:
          if a == Bone.Thigh and z == Bone.Thigh: continue
          let (first, last) = (links[i][a], links[j][z])
          result = min(
            result, closest(first.a, first.z, last.a, last.z).gap - thick[a] - thick[z])


func legs(posed: Posed): Legs =
  ## Read each leg where couple are placed.
  for who in Dancer:
    for side in Side: result[who][side] = posed.figure.leg(posed.stoops, who, side)


func gapLeast(posed: Posed): float = min(0.0, posed.legs.gap)
  ## Read how near pull may bring legs: to touch, or no nearer than they are where they touch.


func initPosed*(
  figure: Figure; turned: array[Dancer, float]; pose: Pose; stoops = default(Stoops)
): Posed =
  ## Stand couple in pose, ready to be pulled.
  ##   Each leg is told out loud, so that it can be pulled from where it stands.
  ##   Neck or leg that is past its end comes back to it (`eased`).
  result = Posed(figure: figure, turned: turned, stoops: stoops, pose: pose)
  result.figure.place(turned, stoops, pose)
  for who in Dancer:
    for side in Side:
      let leg = result.figure.leg(stoops, who, side)
      result.stoops[who].legs[side] = [
        Bone.Thigh: result.inHips(who, side, (leg.knee - leg.hip).unit.get),
        Bone.Shin: result.inHips(who, side, (leg.ankle - leg.knee).unit.get),
        Bone.Foot: result.inHips(who, side, (leg.ball - leg.ankle).unit.get)]
    result.stoops[who] = result.stoops[who].eased
  result.figure.place(turned, result.stoops, pose)


func shoulder(posed: Posed, arm: Arm): Vector = posed.figure.spots[SPOTS_ARM*ord(arm)].at
  ## Read where shoulder of arm stands.


func own(posed: Posed; arm: Arm; off: Vector): Vector =
  ## Read way off shoulder as arm is carried: out, ahead and up, for dancer of middle size.
  let
    chest = posed.figure.chests[arm.dancer]
    size = posed.figure.stature[arm.dancer]
  (dot(off, chest.right) * arm.hand / size, dot(off, chest.fore) / size, dot(off, chest.up) / size)


func carry(posed: Posed, arm: Arm): Carry =
  ## Read where arm is, as solver carries it.
  let shoulder = posed.shoulder(arm)
  (posed.own(arm, posed.figure.elbow(arm) - shoulder),
    posed.own(arm, posed.figure.wrist(arm) - shoulder))


func kept(posed: Posed): Guide =
  ## Ask couple to stand where they stand.
  result.turned = posed.turned
  result.stoops = posed.stoops
  result.waists = [posed.pose[Dancer.Lead.waist], posed.pose[Dancer.Follow.waist]]
  result.firm_waist = FIRM_KEPT
  (result.apart, result.aside, result.is_placed) = (posed.pose[APART], posed.pose[ASIDE], true)
  for arm in Arm:
    result.carry[arm] = posed.carry(arm)
    result.firm_carry[arm] = FIRM_KEPT
    result.told[arm] = 1.0
    result.depth[arm] = DEPTH
    let link = posed.figure.hold.link(arm)
    if link.isNone: continue
    result.floor[link.get] = FLOOR_ANY
    result.ceiling[link.get] = CEILING_ANY
    result.depth[arm] = clamp(
      distance(posed.figure.wrist(arm), posed.pose.point(link.get.grip)) /
        posed.figure.stature[arm.dancer],
      DEPTH_LEAST, DEPTH_MOST)


proc settled(
  desk: var Desk; posed: var Posed; guide: Guide; near: Pose; gap_least: float; steps: int
): bool =
  ## Move couple to nearest pose that guide and limits allow, and say whether every limit holds.
  ##   Legs count as limit here, and come no nearer than `gap_least`.
  posed.turned = guide.turned
  posed.stoops = guide.stoops
  let settled = desk.settle(posed.figure, guide, posed.pose, near, KEEPING, steps)
  posed.pose = settled.pose
  posed.figure.place(posed.turned, posed.stoops, posed.pose)
  settled.is_standing and posed.legs.gap >= gap_least - TOUCH



proc pulled(desk: var Desk; posed: var Posed; guide: Guide; near: Pose): bool {.discardable.} =
  ## Move couple as pull asks, then ease whatever it broke, and say whether they moved.
  ##   Where some limit still breaks, couple stay as they stood: that is where joint stops.
  let (was, gap) = (posed, posed.gapLeast)
  if desk.settled(posed, guide, near, gap, STEPS_PULL): return true
  for _ in 0..<EASES:
    let (rest, there) = (posed.kept, posed.pose)
    if desk.settled(posed, rest, there, gap, STEPS_PULL): return true
  posed = was



#[ Arm Pulls ]#

func swung(first, last, middle: Vector; upper, lower: float): Vector =
  ## Bend limb of two links between its two ends, on side where its middle joint was.
  let
    along = last - first
    far = clamp(norm(along), abs(upper - lower) + 1e-6, upper + lower)
    way = along.unit.get((0.0, 0.0, -1.0))
    share = (upper * upper - lower * lower + far * far) / (2.0 * far)
    off = middle - first
    across = cross(way, (1.0, 0.0, 0.0)).unit.get((0.0, 1.0, 0.0))
    aside = (off - way * dot(off, way)).unit.get(across)
  first + way * share + aside * sqrt(max(0.0, upper * upper - share * share))


proc pullElbow*(desk: var Desk; posed: var Posed; grabbed: Posed; arm: Arm; to: Vector) =
  ## Draw elbow of arm toward place, from couple as they were grabbed.
  ##   Shoulder rides with elbow by fixed share, so elbow goes about place that neither moves.
  ##     It takes place on that ball which is nearest to one that is asked for.
  if not to.isFinite: return
  let
    figure = grabbed.figure
    upper = (to - figure.shoulder(arm, NOWHERE)).unit.get(
      (figure.elbow(arm) - grabbed.shoulder(arm)).unit.get)
    elbow = upper * (UPPER * figure.stature[arm.dancer])
    wrist =
      if figure.hold.link(arm).isSome: figure.wrist(arm) - figure.shoulder(arm, upper)
      else: elbow + figure.wrist(arm) - figure.elbow(arm)
  var guide = grabbed.kept
  guide.carry[arm] = (grabbed.own(arm, elbow), grabbed.own(arm, wrist))
  if not desk.pulled(posed, guide, grabbed.pose) or figure.hold.link(arm).isSome: return

  # Let lower arm give way, where elbow cannot go there with it bent as it was.
  for _ in 0..<GIVES:
    let carry = posed.carry(arm)
    if distance(carry.elbow, guide.carry[arm].elbow) < NEAR: return
    guide.carry[arm].wrist = guide.carry[arm].elbow + (carry.wrist - carry.elbow)
    if not desk.pulled(posed, guide, grabbed.pose): return


func reached(grabbed: Posed, arm: Arm, to: Vector): Carry =
  ## Lay arm out with its wrist at place, as near as it reaches, and elbow on side where it was.
  ##   Shoulder rides with elbow, so both are found in turn, and each round is some eight times
  ##       nearer, as `SHARE_GIRDLE` has it.
  let size = grabbed.figure.stature[arm.dancer]
  var
    shoulder = grabbed.shoulder(arm)
    elbow, wrist: Vector
  for _ in 0..<RIDES:
    let off = to - shoulder
    wrist = off * min(1.0, (UPPER + FORE) * size / max(norm(off), 1e-9))
    elbow = swung(NOWHERE, wrist, grabbed.figure.elbow(arm) - shoulder, UPPER * size, FORE * size)
    shoulder = grabbed.figure.shoulder(arm, elbow.unit.get)
  (grabbed.own(arm, elbow), grabbed.own(arm, wrist))


proc pullHand*(desk: var Desk; posed: var Posed; grabbed: Posed; arm: Arm; to: Vector) =
  ## Draw hand of arm toward place, from couple as they were grabbed; joined hands go together.
  if not to.isFinite: return
  var guide = grabbed.kept
  let link = grabbed.figure.hold.link(arm)
  if link.isNone: guide.carry[arm] = grabbed.reached(arm, to)
  else:
    let by = to - grabbed.pose.point(link.get.grip)
    guide.seat[link.get] = to
    guide.pull[link.get] = FIRM_PULL
    guide.pull_up[link.get] = FIRM_PULL
    for near in Arm:
      if grabbed.figure.hold.link(near) == link:
        guide.carry[near] = grabbed.reached(near, grabbed.figure.wrist(near) + by)
        guide.firm_carry[near] = FIRM_ALONG
  desk.pulled(posed, guide, grabbed.pose)



#[ Body Pulls ]#

proc turn*(desk: var Desk; posed: var Posed; grabbed: Posed; who: Dancer; by: float) =
  ## Turn dancer on their feet by so much, from how they were grabbed, as far as arms let them.
  ##   Each call goes on by `TURN_MOST` at most from where dancer stands now.
  ##   Turn that breaks limit is halved toward one that couple stand at, and left there.
  if not [by].isFinite: return
  let
    gap = posed.gapLeast
    ahead = clamp(grabbed.turned[who] + by - posed.turned[who], -TURN_MOST, TURN_MOST)
  var share = 1.0
  for _ in 0..<RESTS:
    var (guide, tried) = (grabbed.kept, posed)
    guide.turned[who] = posed.turned[who] + ahead * share
    for arm in Arm:
      if grabbed.figure.hold.link(arm).isSome: guide.firm_carry[arm] = FIRM_ALONG
    if desk.settled(tried, guide, grabbed.pose, gap, STEPS_REST):
      posed = tried
      return
    share *= 0.5


proc twist*(desk: var Desk; posed: var Posed; grabbed: Posed; who: Dancer; by: float) =
  ## Turn chest of dancer on their hips by so much, from how they were grabbed, up to its end.
  if not [by].isFinite: return
  var guide = grabbed.kept
  let most = WAIST_UPPER - MARGIN
  guide.waists[who] = clamp(guide.waists[who] + by, -most, most)
  for arm in Arm:
    if grabbed.figure.hold.link(arm).isSome: guide.firm_carry[arm] = FIRM_ALONG
  desk.pulled(posed, guide, grabbed.pose)


proc bow*(
  desk: var Desk; posed: var Posed; grabbed: Posed; who: Dancer; nod, tilt, look: float
) =
  ## Bend and turn neck of dancer by so much, from how they were grabbed, up to its end.
  if not [nod, tilt, look].isFinite: return
  let
    was = grabbed.stoops[who]
    share = furthest(proc (share: float): bool =
      roomNeck(was.nod + nod * share, was.tilt + tilt * share, was.look + look * share) >= MARGIN)
  var guide = grabbed.kept
  guide.stoops[who].nod = was.nod + nod * share
  guide.stoops[who].tilt = was.tilt + tilt * share
  guide.stoops[who].look = was.look + look * share
  desk.pulled(posed, guide, grabbed.pose)


proc step*(desk: var Desk; posed: var Posed; grabbed: Posed; by: Vector) =
  ## Move follow over floor by so much off lead, from how they were grabbed.
  ##   Each call goes on by `STEP_MOST` at most from where follow stand now.
  ##   Lead stands where room begins, so step of lead is step of follow other way.
  if not by.isFinite: return
  var guide = grabbed.kept
  let
    ahead: Vector = (
      guide.aside + by.x - posed.pose[ASIDE], guide.apart + by.y - posed.pose[APART], 0.0)
    share = min(1.0, STEP_MOST / max(norm(ahead), 1e-9))
  guide.aside = posed.pose[ASIDE] + ahead.x * share
  guide.apart = posed.pose[APART] + ahead.y * share
  guide.firm_place = FIRM_STEP
  for arm in Arm:
    if grabbed.figure.hold.link(arm).isSome: guide.firm_carry[arm] = FIRM_ALONG
  desk.pulled(posed, guide, grabbed.pose)



#[ Leg Pulls ]#

func leg*(posed: Posed; who: Dancer; side: Side): Leg =
  ## Read joints of leg where they stand.
  posed.figure.leg(posed.stoops, who, side)


proc bend(
  desk: var Desk; posed: var Posed; grabbed: Posed; who: Dancer; side: Side; thigh, shin: Vector
) =
  ## Bend leg from how it was grabbed toward two ways in room, as far as hip and knee let it.
  ##   Foot goes no lower than floor lets it, or than it was.
  ##   Then leg walks there from where it stands now, and stops ahead of any other leg.
  let
    (was, now) = (grabbed.stoops[who].legs[side], posed.stoops[who].legs[side])
    (legs, hip, gap) = (posed.legs, grabbed.leg(who, side).hip, posed.gapLeast)
    lowest = min(ANKLE * grabbed.figure.stature[who], grabbed.leg(who, side).ankle.z)
    asked = [
      Bone.Thigh: grabbed.inHips(who, side, thigh), Bone.Shin: grabbed.inHips(who, side, shin),
      Bone.Foot: was[Bone.Foot]]
  func mixed(first, last: array[Bone, Vector]; share: float): array[Bone, Vector] =
    ## Go part way with each link.
    for bone in Bone:
      result[bone] = (first[bone] * (1.0 - share) + last[bone] * share).unit.get(first[bone])
  func placed(ways: array[Bone, Vector]): Leg =
    ## Find joints of leg that is bent so: `figure.leg` reads knee where last pose put it.
    let size = grabbed.figure.stature[who]
    result.hip = hip
    result.knee = hip + grabbed.inRoom(who, side, ways[Bone.Thigh]) * ((HEIGHT_HIP - KNEE) * size)
    result.ankle =
      result.knee + grabbed.inRoom(who, side, ways[Bone.Shin]) * ((KNEE - ANKLE) * size)
    result.ball = result.ankle + grabbed.inRoom(who, side, ways[Bone.Foot]) * (FOOT * size)
  func isBendable(ways: array[Bone, Vector]): bool =
    ## Say whether hip, knee and floor let leg be bent so.
    roomLeg(ways[Bone.Thigh], ways[Bone.Shin]) >= MARGIN and
      ways.placed.ankle.z >= lowest - TOUCH
  let
    aim = was.mixed(asked, furthest(proc (share: float): bool =
      was.mixed(asked, share).isBendable))
    walked = furthest(proc (share: float): bool =
      let ways = now.mixed(aim, share)
      var legs = legs
      legs[who][side] = ways.placed
      ways.isBendable and legs.gap >= gap - TOUCH, WALK)
  var guide = grabbed.kept
  guide.stoops[who].legs[side] = now.mixed(aim, walked)
  desk.pulled(posed, guide, grabbed.pose)


proc pullKnee*(
  desk: var Desk; posed: var Posed; grabbed: Posed; who: Dancer; side: Side; to: Vector
) =
  ## Draw knee toward place, from leg as it was grabbed; shin points where it did.
  if not to.isFinite: return
  let
    leg = grabbed.leg(who, side)
    thigh = (to - leg.hip).unit.get((leg.knee - leg.hip).unit.get)
  desk.bend(posed, grabbed, who, side, thigh, (leg.ankle - leg.knee).unit.get)


proc pullFoot*(
  desk: var Desk; posed: var Posed; grabbed: Posed; who: Dancer; side: Side; to: Vector
) =
  ## Draw ankle toward place, from leg as it was grabbed; knee bends on side where it was.
  ##   Ankle goes no lower than floor lets it, and straight leg bends ahead.
  if not to.isFinite: return
  let
    leg = grabbed.leg(who, side)
    (upper, lower) = (distance(leg.hip, leg.knee), distance(leg.knee, leg.ankle))
    off: Vector = (to.x, to.y, max(to.z, ANKLE * grabbed.figure.stature[who])) - leg.hip
    ankle = leg.hip + off * min(1.0, (upper + lower) / max(norm(off), 1e-9))
    is_straight = distance(leg.hip, leg.ankle) > STRAIGHT * (upper + lower)
    bends = if is_straight: leg.hip + grabbed.hips(who).fore else: leg.knee
    knee = swung(leg.hip, ankle, bends, upper, lower)
  desk.bend(posed, grabbed, who, side, (knee - leg.hip).unit.get, (ankle - knee).unit.get)



#[ Rest ]#

proc letGo*(desk: var Desk; posed: var Posed): bool =
  ## Keep couple where they were pulled to, with last word for every limit: say whether each holds.
  ##   Where one does not, couple are left there: caller keeps ones of its last picture instead.
  let gap = posed.gapLeast
  for _ in 0..<RESTS:
    let (guide, near) = (posed.kept, posed.pose)
    if desk.settled(posed, guide, near, gap, STEPS_REST): return true



#[ Changes ]#

func turnedBy(at: Vector, turn: float): Vector =
  ## Turn way about upright.
  (at.x * cos(turn) - at.y * sin(turn), at.x * sin(turn) + at.y * cos(turn), at.z)


iterator points(): tuple[at: int, who: Dancer] =
  ## Walk points of pose, each with dancer it is told off; joined hands are told off lead.
  for arm in Arm:
    yield (arm.elbow, arm.dancer)
    yield (arm.wrist, arm.dancer)
  for link in Side: yield (link.grip, Dancer.Lead)


func isLoose(at: int, hold: Hold): bool =
  ## Say whether point is joined hand of connection that couple have not.
  for link in Side:
    if at == link.grip: return hold[link].isNone


func own(posed: Posed): Pose =
  ## Tell each point of couple off its own dancer.
  result = posed.pose
  for at, who in points():
    result.setPoint(at, (posed.pose.point(at) - posed.pose.foot(who)).turnedBy(
      -posed.turned.heading(who)))


func mixed(a, z: Stoop; share_a, share_z: float): Stoop =
  ## Add shares of two stoops, number by number.
  template mix(field: untyped) = result.field = a.field * share_a + z.field * share_z
    ## Add shares of one number of both.
  mix(ahead)
  mix(aside)
  mix(down)
  mix(nod)
  mix(tilt)
  mix(look)
  for side in Side:
    result.palms[side] = a.palms[side] * share_a + z.palms[side] * share_z
    for bone in Bone:
      result.legs[side][bone] = a.legs[side][bone] * share_a + z.legs[side][bone] * share_z


func `-`*(a, z: Posed): Change =
  ## Take one couple from other.
  let (first, last) = (z.own, a.own)
  for i in 0..<SIZE: result.points[i] = last[i] - first[i]
  result.place = (a.pose.foot(Dancer.Follow) - z.pose.foot(Dancer.Follow)).turnedBy(
    -z.turned.heading(Dancer.Lead))
  for who in Dancer:
    result.waists[who] = a.pose[who.waist] - z.pose[who.waist]
    result.turned[who] = a.turned[who] - z.turned[who]
    result.stoops[who] = mixed(a.stoops[who], z.stoops[who], 1.0, -1.0)


func `+`*(posed: Posed, change: Change): Posed =
  ## Move couple by change; arms and joined hands come nearly right, and `letGo` sets them right.
  result = posed
  var own = posed.own
  for i in 0..<SIZE: own[i] += change.points[i]
  let step = change.place.turnedBy(posed.turned.heading(Dancer.Lead))
  result.pose[APART] += step.y
  result.pose[ASIDE] += step.x
  for who in Dancer:
    result.pose[who.waist] += change.waists[who]
    result.turned[who] += change.turned[who]
    result.stoops[who] = mixed(posed.stoops[who], change.stoops[who], 1.0, 1.0)
    for leg in result.stoops[who].legs.mitems:
      for way in leg.mitems: way = way.unit.get((0.0, 0.0, -1.0))
  for at, who in points():
    if at.isLoose(result.figure.hold): continue
    result.pose.setPoint(at, result.pose.foot(who) + own.point(at).turnedBy(
      result.turned.heading(who)))
  result.figure.place(result.turned, result.stoops, result.pose)


func `*`*(change: Change, share: float): Change =
  ## Take share of change.
  result = change
  result.place = change.place * share
  for value in result.points.mitems: value *= share
  for who in Dancer:
    result.waists[who] *= share
    result.turned[who] *= share
    result.stoops[who] = mixed(change.stoops[who], change.stoops[who], share, 0.0)
