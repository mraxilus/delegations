## Lay one arm: where its joints are for given hand, and what each joint reads.
##
##   Arm is three rigid links -- upper arm, forearm, hand -- on shoulder
##     that swings and twists, elbow that bends, and wrist that bends any
##     way.  Forearm's own rotation is left free: it turns palm, and
##     join, where hand meets partner's, is one point.
##   Given shoulder and join, pose has three freedoms: which way
##     hand points off wrist (two), and where elbow sits on
##     circle its two-link chain leaves it (one).  Everything else follows.  So
##     `posed` lays arm from three numbers, for laws of
##     `tests/suites/test_limb.nim`, and every pose it lays has its lengths
##     right by construction.
##   Joints are read back off pose, in body's own terms, and
##     left arm is read in mirror so that one set of ranges serves both.
##     Shoulder's twist is read swing-and-twist: arm at rest hangs
##     down with elbow bending forward; at any other direction
##     resting plane is carried there by least rotation, and twist is
##     how far actual elbow plane is turned from it.  That reading is
##     continuous everywhere but vertical arm, which no hold reaches.
##     Cost: reading is convention, and anatomists have three.  Accepted
##       -- this one has its one singularity where no dancer's arm goes, and
##       ranges cited for it are ordinary clinical ones.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[body, rig, vector]
from ../src/dance_ontology/measure import `'deg`, `*`, `+`, `-`, `/`, `<`, cos, isNought, Metres,
  Radians, sin, toRadians


type
  ArmPose* = object  ## Define four points of one arm, in world.
    shoulder*, elbow*, wrist*, join*: Vector
      ## Locate shoulder, elbow, wrist, and join: where hand meets partner's.

  Joints* = object  ## Define what each joint reads, in body's own terms.
    extend*, across*, elevation*: Radians  ## Hold upper arm's reading: behind, across, up.
    twist*, bend*, wrist*: Radians

  Chain* = object  ## Define what laying out arm to join found.
    pose*: ArmPose
    stretch*: Metres  ## Measure shoulder to wrist: over `upper + fore` is out of reach.

  Circle* = object  ## Define circle elbow can sit on for one join and hand.
    ##   Everything `posed` works out that does not depend on swivel; `posed`
    ##     alone builds it, once for each arm it lays.
    shoulder*, wrist*: Vector  ## Locate shoulder and wrist.
    stretch*: Metres  ## Measure shoulder to wrist.
    axis*: Option[Vector]  ## Hold unit direction, shoulder towards wrist; none where two meet.
    along*, radius*: Metres  ## Hold circle's centre along `axis`, and its radius.
    down*, side*: Vector  ## Hold its basis: lowest point's direction, and across.

  Swing* = object  ## Define joints read before twist, and what twist needs.
    joints*: Joints  ## Hold everything but `twist`, which is nought here.
    upper*, fore*: Vector  ## Hold unit directions: upper arm and forearm, in body's mirrored terms.

const
  REST_DOWN = (0.0, 0.0, -1.0)  ## Hold direction of upper arm hanging: swing's rest.
  REST_PLANE = (1.0, 0.0, 0.0)  ## Hold its elbow plane's normal at rest: bending
                               ##   forward, with arm read as right arm.
  STRAIGHT = toRadians(5'deg)
    ## Bound bend below which elbow has no plane, so no twist is read off it.


func shoulderLocal*(rig: Rig): Vector = (float(rig.shoulder_out), 0.0, float(rig.shoulder_up))
  ## Locate shoulder in body's mirrored terms: always right arm here.


func initCircle*(
  rig: Rig; shoulder_point, join_point, hand_direction: Vector; depth: Metres
): Circle =
  ## Find elbow's circle for arm from shoulder `shoulder_point` to join `join_point` with
  ##   hand pointing along unit `hand_direction`, holding `depth` past wrist.
  result.shoulder = shoulder_point
  result.wrist = join_point - hand_direction * depth
  let d = distance(result.wrist, shoulder_point)
  result.stretch = Metres(d)
  if isNought(d, SCALE_BODY):
    return
  let axis = (result.wrist - shoulder_point) * (1.0 / d)
  result.axis = some(axis)
  let (upper, fore) = (float(rig.upper), float(rig.fore))  # Plain: law of cosines squares each.
  result.along = Metres(clamp((upper * upper - fore * fore + d * d) / (2.0 * d), -upper, upper))
  result.radius = Metres(sqrt(max(0.0, upper * upper - float(result.along) * float(result.along))))
  var down = REST_DOWN - axis * dot(REST_DOWN, axis)
  if norm(down) < SINE_PARALLEL:
    down = perpendicular(axis)
  else:
    down = unit(down).get  # Guarded: reaches `SINE_PARALLEL`.
  result.down = down
  result.side = cross(axis, down)

func posedOn*(
  rig: Rig; circle: Circle; join_point: Vector; cosine_swivel, sine_swivel: float
): Chain =
  ## Lay arm with its elbow on circle at swivel whose cosine and
  ##   sine these are.
  result.stretch = circle.stretch
  if circle.axis.isNone:
    result.pose = ArmPose(
      shoulder: circle.shoulder,
      elbow: circle.shoulder + (0.0, 0.0, -float(rig.upper)),
      wrist: circle.wrist,
      join: join_point,
    )
    return
  let elbow_point = circle.shoulder + circle.axis.get * circle.along +
      circle.down * (cosine_swivel * circle.radius) + circle.side * (sine_swivel * circle.radius)
  result.pose = ArmPose(
    shoulder: circle.shoulder,
    elbow: elbow_point,
    wrist: circle.wrist,
    join: join_point,
  )

func posed*(
  rig: Rig; shoulder_point, join_point, hand_direction: Vector; depth: Metres; swivel: Radians
): Chain =
  ## Lay arm from shoulder `shoulder_point` to join `join_point` with hand pointing along
  ##   unit `hand_direction`, holding `depth` past wrist, and elbow at `swivel` round its
  ##   circle, nought being lowest elbow can hang.
  ##   Out of reach is not refused here: elbow goes as far as it can and
  ##     forearm is left too long, which `stretch` shows.  Laws of
  ##     `tests/suites/test_limb.nim` read it, and hold lengths only within reach.
  posedOn(
    rig,
    initCircle(rig, shoulder_point, join_point, hand_direction, depth),
    join_point,
    cos(swivel),
    sin(swivel),
  )


func placed*(
  rig: Rig; stance: Stance; arm: Arm; upper_direction: Vector; twist, bend, wrist, roll: Radians
): ArmPose =
  ## Build arm from its joints: upper arm along unit `upper_direction` in
  ##   body's mirrored terms, twisted, bent at elbow, hand off
  ##   forearm by `wrist` in direction `roll` turns it to.
  ##   Hand holds palm to palm (`gripAtPalm`).
  ##   Forward kinematics, for laws: what `joints` reads must be what
  ##     was set here.
  let
    plane = spun(carried(REST_PLANE, REST_DOWN, upper_direction), upper_direction, twist)
    fore_direction = upper_direction * cos(bend) + cross(plane, upper_direction) * sin(bend)
    tip_direction = spun(plane, fore_direction, roll)
    hand_direction = fore_direction * cos(wrist) + tip_direction * sin(wrist)
    shoulder_point = shoulderLocal(rig)
    elbow_point = shoulder_point + upper_direction * rig.upper
    wrist_point = elbow_point + fore_direction * rig.fore
    join_point = wrist_point + hand_direction * gripAtPalm(rig)
    axes = stance.toAxes
  if arm == Arm.Left:
    ArmPose(
      shoulder: toWorld(axes, mirrored(shoulder_point)),
      elbow: toWorld(axes, mirrored(elbow_point)),
      wrist: toWorld(axes, mirrored(wrist_point)),
      join: toWorld(axes, mirrored(join_point)),
    )
  else:
    ArmPose(
      shoulder: toWorld(axes, shoulder_point),
      elbow: toWorld(axes, elbow_point),
      wrist: toWorld(axes, wrist_point),
      join: toWorld(axes, join_point),
    )


func pointCarried*(rig: Rig, pose: ArmPose): Vector =
  ## Locate where hand is carried, which band is asked of: `rig.carry` past wrist, on hand's own
  ##   line from wrist through join.
  ##   Between join of palm grip and that of finger grip, since neither serves.  Asked of
  ##     fingertips, wrist and elbow passed under crown band at head's height: left to right
  ##     over crown stopped by swing at 0.40 to 0.42 of turn from 0.36 to 0.46 m, and from
  ##     0.48 m turned free with follow's arm behind head, at end of its swing.  Left to
  ##     right at torso leapt 244 mm in one moment.  Asked at middle of palm, same-name
  ##     chain wound half turn held from no distance.  Measured 2026-10-08.
  pose.wrist + unit(pose.join - pose.wrist).get * rig.carry  # Link: hand holds past wrist.


func ownTerms*(axes: Axes, arm: Arm, point: Vector): Vector =
  ## Put world point in body's mirrored terms: right arm's, always.
  let body_point = toBody(axes, point)
  if arm == Arm.Left: mirrored(body_point) else: body_point

func swing*(axes: Axes, arm: Arm, pose: ArmPose): Swing =
  ## Read every joint but twist off pose, in body's own terms.
  ##   Twist is read apart, off elbow's plane that upper arm and forearm here give
  ##     (`twistShoulder`).
  let
    shoulder_point = ownTerms(axes, arm, pose.shoulder)
    elbow_point = ownTerms(axes, arm, pose.elbow)
    wrist_point = ownTerms(axes, arm, pose.wrist)
    join_point = ownTerms(axes, arm, pose.join)
    # Links, each of length rig gives it.
    upper_direction = unit(elbow_point - shoulder_point).get
    fore_direction = unit(wrist_point - elbow_point).get
    hand_direction = unit(join_point - wrist_point).get
  result.upper = upper_direction
  result.fore = fore_direction
  result.joints.extend = Radians(arcsin(clamp(-upper_direction.y, -1.0, 1.0)))
  result.joints.across = Radians(arcsin(clamp(-upper_direction.x, -1.0, 1.0)))
  result.joints.elevation = Radians(arcsin(clamp(upper_direction.z, -1.0, 1.0)))
  result.joints.bend = angleBetween(upper_direction, fore_direction)
  result.joints.wrist = angleBetween(fore_direction, hand_direction)

func twistShoulder*(arm_swing: Swing): Radians =
  ## Get shoulder's twist, read off elbow's plane.
  ##   Nought where elbow gives no plane: bent less than `STRAIGHT`, or folded back to one line.
  ##     Folded back is read where links' cross falls under `LENGTH_LEAST` (`vector.unit`).
  if arm_swing.joints.bend > STRAIGHT:
    let
      rest = carried(REST_PLANE, REST_DOWN, arm_swing.upper)
      plane = unit(cross(arm_swing.upper, arm_swing.fore))  # None where arm folds back.
    if plane.isSome: return signedAngle(rest, plane.get, arm_swing.upper)
  Radians(0.0)

func joints*(axes: Axes, arm: Arm, pose: ArmPose): Joints =
  ## Read every joint off pose, in body's own terms, body's
  ##   axes already worked out.
  let arm_swing = swing(axes, arm, pose)
  result = arm_swing.joints
  result.twist = twistShoulder(arm_swing)

func joints*(stance: Stance, arm: Arm, pose: ArmPose): Joints =
  ## Read every joint off pose, in body's own terms.
  joints(stance.toAxes, arm, pose)


func reading*(arm_joints: Joints, dof: Dof): Radians =
  ## Get one value of joints that range applies to.
  case dof
  of Dof.Extend: arm_joints.extend
  of Dof.Across: arm_joints.across
  of Dof.Twist: arm_joints.twist
  of Dof.Bend: arm_joints.bend
  of Dof.Wrist: arm_joints.wrist

func margins*(rig: Rig, arm_joints: Joints): array[Dof, float] =
  ## Measure each freedom's distance inside its range, in its ease.
  for dof in Dof:
    result[dof] = margin(rig.range[dof], reading(arm_joints, dof))

func strain*(rig: Rig, arm_joints: Joints): tuple[most: float, dof: Dof] =
  ## Measure how far into last stretch before edge arm is: nought well
  ##   inside, one at edge, more past it; and which joint that is.
  result = (0.0, Dof.Extend)
  var least = Inf
  for dof in Dof:
    let joint_margin = margin(rig.range[dof], reading(arm_joints, dof))
    if joint_margin < least:
      least = joint_margin
      result.dof = dof
  result.most = max(0.0, 1.0 - least)

func room*(rig: Rig, arm_joints: Joints): float =
  ## Measure how far nearest joint is from *either* end of its range, in that
  ##   end's ease: freedom arm has to move any way at all.
  ##   Unlike `margin`, stop with no ease counts as end here --
  ##     straight elbow cannot straighten further, however painless it is.
  ##     Wrist's range is cone, so its nought is its middle, not
  ##     end, and only cone's edge counts.
  result = Inf
  for dof in Dof:
    let
      joint_range = rig.range[dof]
      value = reading(arm_joints, dof)
      unit_lower = if joint_range.ease_lower > Radians(0.0): joint_range.ease_lower
                   else: joint_range.ease_upper
      unit_upper = if joint_range.ease_upper > Radians(0.0): joint_range.ease_upper
                   else: joint_range.ease_lower
    result = min(result, (joint_range.upper - value) / unit_upper)
    if dof != Dof.Wrist:
      result = min(result, (value - joint_range.lower) / unit_lower)

func comfort*(rig: Rig, arm_joints: Joints): float =
  ## Compute smooth cost of pose: how far every joint sits from its rest,
  ##   squared and summed, with arm's lift counted too.
  ##   Nothing calls it.  Planner's cost of comfort is its own routine,
  ##     `plan.comfort`.
  for dof in Dof:
    let from_neutral = eased(rig.range[dof], reading(arm_joints, dof))
    result += from_neutral * from_neutral
  let lift = (arm_joints.elevation + Radians(PI / 2.0)) / Radians(PI)
  result += lift * lift
