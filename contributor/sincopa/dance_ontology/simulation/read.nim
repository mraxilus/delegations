## Read what pose says about itself, still in body's own words.
##
##   Where held arm lies on its own body: across front or behind
##       back, at chest or neck.  Whether it presses there or is merely carried there.
##     And where two connections cross in plan, and which is higher.
##     Dance's words for these are put on outside simulation.
##   Read off poses alone: four points per arm, whichever model posed them.  So nothing here
##       knows which answered.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[body, contact, hold, limb, rig, vector]
from ../src/dance_ontology/measure import `*`, `+`, `<`, isNought, isNoughtSquare, Metres,
  TOLERANCE_ABS


type  #  Define what reading finds: where arm lies, where connections cross, tightest joint.
  Aspect* {.pure.} = enum  ## Define which face of its own body hand is carried to.
    Fore,  ## Mark across front: past midline, on other arm's side.
    Aft  ## Mark behind back.

  Lying* = object  ## Define where one held arm lies on its own body.
    aspect*: Aspect
    band*: Band
    is_pressing*: bool  ## Tell whether forearm or hand is on torso or neck.
    is_elbow_fore*: bool  ## Tell whether elbow is in front of body: arm folded forward.

  Crossing* = object  ## Define where two connections cross in plan.
    at*: Vector
    along*: float  ## Measure how far along first connection, nought to six.
    across*: float  ## Measure same along second, which says whether crossing sits
                   ##     where it can slide off that one's end.
    over*: int  ## Name which connection is higher there, 0 or 1.
    sense*: int  ## Hold +1 where second crosses first left to right
                ##     looking along it, else -1.

  Arms* = seq[array[2, ArmPose]]  ## Define every connection's two arms, as `walk.Moment`
                                 ##     and `rigid.Pose` both hand them over.

  Tight* = object  ## Define joint nearest its edge across every held arm.
    room*: float
      ## Hold `margin` of that joint: nought at edge, one ease in, negative past.
      ##   `Inf` where no arm is held, bound of empty set.
    at*: Option[tuple[dof: Dof, whose: Hand]]
      ## Name which joint, of whose held arm; none where no arm is held.


func endOwn*(links: seq[Link], i: int, who: Body): int =
  ## Find which end of connection `i` is `who`'s.
  if links[i].ends[0].body == who: 0 else: 1


func lyingOn*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  stances: array[Body, Stance],
  arms: Arms,
  i: int,
  who: Body,
): Option[Lying] =
  ## Find where `who`'s arm in connection `i` lies on `who`'s own body.
  ##   None where it is out in front, or carried over crown.
  if band == Band.Crown:
    return none(Lying)
  let
    end_index = endOwn(links, i, who)
    hand = links[i].ends[end_index]
    pose = arms[i][end_index]
    stance = stances[who]
    axes = stance.toAxes
    join = toBody(axes, pose.join)
    elbow = toBody(axes, pose.elbow)
    own_side = side(hand.arm)
  var aspect: Aspect
  if join.y < -0.01:
    aspect = Aspect.Aft
  elif join.x * own_side < -0.01 and Metres(join.y) < halfDepth(rig, Part.Torso) + 4.0 * rig.limb:
    aspect = Aspect.Fore
  else:
    return none(Lying)
  some(
    Lying(
      aspect: aspect,
      band: band,
      is_pressing: isPressingBody(rig, stance, (pose.elbow, pose.wrist, pose.join)),
      is_elbow_fore: elbow.y > 0.0,
    ),
  )


func polyline*(arms: Arms, i: int): array[7, Vector] =
  ## Trace one connection as seven points: shoulder to shoulder through join.
  let
    arm_a = arms[i][0]
    arm_b = arms[i][1]
  [arm_a.shoulder, arm_a.elbow, arm_a.wrist, arm_a.join, arm_b.wrist, arm_b.elbow, arm_b.shoulder]

func writhe*(arms: Arms, i: int): float = writhe(polyline(arms, i))
  ## Measure turns one connection winds on itself, shoulder to shoulder (`vector.writhe`).
  ##   Swan's hoop winds, and pair that runs straight through it barely does.

func runInPlan*(arms: Arms, i: int): Option[float] = runInPlan(polyline(arms, i))
  ## Measure how far one connection runs in plan (`vector.runInPlan`).
  ##   Unit is length of straight line between its shoulders there.
  ##   None where shoulders stand one above other in plan.

const ON_LINE = TOLERANCE_ABS * SCALE_BODY
  ## Hold metres within which point counts as lying on segment's line in plan.
  ##   Tolerance is at scale of body, below anything pose carries and above float noise.
  ##   So answer is same for two poses that differ by less than float carries.


func sideLine(a, b, p: Vector): int =
  ## Tell which side of line through `a` and `b` point `p` lies on in plan.
  ##   One either way, nought within `ON_LINE`, nought for segment too short to have line.
  let
    delta_x = b.x - a.x
    delta_y = b.y - a.y
    run = sqrt(delta_x * delta_x + delta_y * delta_y)
  if isNought(run, SCALE_BODY):
    return 0
  let offset = (delta_x * (p.y - a.y) - delta_y * (p.x - a.x)) / run
  if offset > ON_LINE: 1 elif offset < -ON_LINE: -1 else: 0


func lifted(side: int): int =
  ## Count point on line as on its positive side.
  ##   One rule for every point on line, so vertex two segments share is counted for exactly one of
  ##       them.  And arm lying along other crosses it once, where it leaves to far side, and never
  ##       inside overlap.
  ##   Simulation of simplicity, with point on line set by `ON_LINE` rather than by whichever way
  ##       last bit fell.
  if side == 0: 1 else: side


func crossings*(arms: Arms): seq[Crossing] =
  ## Find where two connections cross in plan, and which is over at each.
  ##   Two segments cross where each has other's ends on opposite sides of its
  ##       line.  Sides are read with points on line lifted.
  ##     Rejected: parametric intersection alone.  It would count crossing at vertex of
  ##         both polylines four times, and once under any jitter.  It would count arm laid
  ##         along other as nought, one or two.
  if arms.len < 2:
    return
  let
    first = polyline(arms, 0)
    second = polyline(arms, 1)
  for i in 0..<6:
    for j in 0..<6:
      let
        a = first[i]
        b = first[i+1]
        c = second[j]
        d = second[j+1]
      if lifted(sideLine(a, b, c)) == lifted(sideLine(a, b, d)):
        continue
      if lifted(sideLine(c, d, a)) == lifted(sideLine(c, d, b)):
        continue
      let
        (delta_x, delta_y) = (b.x - a.x, b.y - a.y)
        (other_x, other_y) = (d.x - c.x, d.y - c.y)
        denominator = delta_x * other_y - delta_y * other_x
        run = delta_x * delta_x + delta_y * delta_y
      var t, u: float
      if isNoughtSquare(denominator * denominator, run * (other_x * other_x + other_y * other_y)):
        # Sides differ only where point sits on line.  Here segments run along one another, sine
        #     between them within tolerance.  One end sits on other's line.  Crossing is that end.
        let is_first_end = sideLine(a, b, c) == 0
        u = (if is_first_end: 0.0 else: 1.0)
        let end_point = (if is_first_end: c else: d)
        t = (if isNoughtSquare(run, SCALE_BODY * SCALE_BODY): 0.0
             else: clamp(
               ((end_point.x - a.x) * delta_x + (end_point.y - a.y) * delta_y) / run,
               0.0,
               1.0,
             ))
      else:
        t = clamp(((c.x - a.x) * (d.y - c.y) - (c.y - a.y) * (d.x - c.x)) / denominator, 0.0, 1.0)
        u = clamp(((c.x - a.x) * (b.y - a.y) - (c.y - a.y) * (b.x - a.x)) / denominator, 0.0, 1.0)
      let
        first_z = a.z + (b.z - a.z) * t
        second_z = c.z + (d.z - c.z) * u
      result.add Crossing(
        at: (a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, first_z),
        along: float(i) + t,
        across: float(j) + u,
        over: (if first_z >= second_z: 0 else: 1),
        sense: (if denominator > 0.0: 1 else: -1),
      )


func tightest*(rig: Rig, stances: array[Body, Stance], links: seq[Link], arms: Arms): Tight =
  ## Find which joint of which held arm is nearest its edge, and how near; none where no arm
  ##     is held.
  ##   Read off pose by `joints`, so it says same thing whichever model posed it.
  ##   `joints` reads left arm in mirror, so rig's own ranges serve both arms as
  ##       they stand.  Twist's ends are swapped only for engine's own reading
  ##       (`rigid.twistRange`), which is not mirrored.
  # TODO: Should twist read here be engine's own?  Off four points, `joints` reads twist that
  #     lies -101 to +76 degrees from engine's.  It lies so on planned way of same-name chain held
  #     above.  There engine's matches plan's to 0.01 degree inside its ends.  Here 106 of 207
  #     moments read 1.00, and engine reads 1.00 at 2, measured 2026-10-12.  Right arms differ
  #     too, so issue 610's swapped ends of left arm are not all of it.
  #   Candidate: record engine's twist with each moment, which pages then read.
  #     Cost: field drawing chain cannot derive.
  #   Candidate: read twist off points in engine's own joint frame.
  #   Evidence needed: which twist pages show (`PROVENANCE.md`, Open questions).
  result = Tight(room: Inf)
  for i in 0..<links.len:
    for k in 0..1:
      let
        hand = links[i].ends[k]
        room = margins(rig, joints(stances[hand.body], hand.arm, arms[i][k]))
      for dof in Dof:
        if room[dof] < result.room:
          result = Tight(room: room[dof], at: some((dof: dof, whose: hand)))


func discomfort*(tight: Tight): float =
  ## Measure how far into last stretch before edge tightest joint is: one is edge.
  clamp(1.0 - tight.room, 0.0, 1.0)
