## Hold rig's tape and one arm's geometry to what they claim.
##
##   Two suites hold rig and arm with no solver, which neither asks.
##     Rig's suite holds tape's numbers to their own arithmetic.
##     Arm's suite holds `placed` and `joints` to each other, forward kinematics against reading.
##       So what one sets other reads back.
##   Tolerance's suite holds zero test of length, and reach of count of turns, to their bounds.
##     Article IV.5 asks that.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]

from ../kinematics import Chain, initCircle, placed, posed
import ../../simulation/[body, contact, limb, rig, vector]
from ../../simulation/vector {.all.} import LENGTH_LEAST
from ../../src/dance_ontology/measure import `'deg`, `'turnsSimulation`, `*`, `+`, `-`, `/`, `<`,
  `<=`, `=~`, abs, cos, Degrees, isAtLeast, Metres, Radians, sin, toRadians, TOLERANCE_ABS,
  TurnsSimulation


const  #  Set distance, arms, samples, floors and noise of reader that laws of limb read.
  APART = Metres(0.40)
  LEFT = Arm.Left
  RIGHT = Arm.Right
  SAMPLES_ELBOW = 200  ## Count joins and hands elbow law draws, seeded.
  FLOOR_ELBOW = 125
    ## Set floor of those that arm reaches, so elbow's own checks run: 139 at seed 7, 2026-10-02.
  SAMPLES_CLIPPED = 300  ## Count segments clipped law draws, seeded.
  SAMPLES_GRIP = 50  ## Count depths grip law reads freedom at, palm to fingertips evenly.
  SAMPLES_MIRROR = 200  ## Count placings mirror law reads on both arms, seeded.
  SAMPLES_FOLDED = 200  ## Count wrists folded law lays nearer shoulder than arm unfolds, seeded.
  FLOOR_CLIPPED = 200
    ## Set floor of those that meet torso band, so its wide error is read: 226 at seed 11,
    ##     2026-10-02.
  GIRTH_READ = Metres(1e-3)
    ## Bound metres round worked from radii may part from tape's: millimetre tape reads girth to.
  SPAN_READ = Metres(5e-4)
    ## Bound metres span may part from sum of tape's three links: half of millimetre they read to.
  TRUTH_SAMPLED = 0.003
    ## Allow metres sampled truth may sit above nearest point: half of widest of 400 steps.
    ##   Segment law draws runs at most 1.92 m, so step is 4.8 mm and half 2.4 mm.
    ##   Bound keeps 0.6 mm above that as margin, unmeasured.
  TWIST_ACROSS = Radians(0.05)
    ## Bound radians twist may change across arm pointing forward.
    ##   Two directions read lie 0.04 apart, and reading that flips there moves half turn.
    ##   Margin over 0.04, unmeasured.
  READ_AT_NOUGHT = sqrt(8.0 / 2.0^52)
    ## Bound radians each read of joints law may miss what it set: arccos of 8 units below one.
    ##   Worst read is joint set to nought, where reader takes arccos of cosine just below one.
    ##   Arccos of 1 less k units (2^-53 each) is sqrt(k * 2^-52), so rounding, not places, sets it.
    ##   Worst read was 2 units, 2.1073424255447017e-8, measured 2026-12-11.



type Touch = object  ## Define nearest link comes to body, and to which part.
  part: Part
  gap: Metres  ## Hold clearance; negative is through skin.


func lifted(point: Vector, delta_z: Metres): Vector = (point.x, point.y, point.z + float(delta_z))
  ## Raise point by `delta_z`.


func bodyGap(rig: Rig; stance: Stance; a, b: Vector; is_own: bool): Touch =
  ## Find least clearance of link `a`-`b` from one body's three parts.
  ##   Against its own body, arm is allowed to press.
  ##     Clearance asked is part's radius alone, so link's axis may touch skin.
  ##     Shoulder joint itself sits only 8 mm outside torso, less than limb's radius.
  ##       So nothing else lets arm hang.
  ##     Cost: arm can sink half its thickness into its own chest.
  ##       Accepted: flesh gives about that much, and alternative refuses standing.
  let
    shape = toBodyShape(rig, stance)
    pad = if is_own: Metres(0.0) else: rig.limb
  result = Touch(part: Part.Torso, gap: Metres(Inf))
  for part in Part:
    let clearance = partGap(shape.axes, shape.parts[part], a, b)
    if clearance < Metres(Inf):
      let gap = clearance - pad
      if gap < result.gap:
        result = Touch(part: part, gap: gap)



suite "Internal: The rig":
  test "a body's rounds are the tape's, and the radii follow":
    for part in Part:
      let
        a = halfBreadth(HUMAN, part)
        b = halfDepth(HUMAN, part)
        h = ((a - b) / (a + b))^2
        round = PI * (1.0 + 3.0 * h / (10.0 + sqrt(4.0 - 3.0 * h))) * (a + b)
      check abs(round - HUMAN.round[part]) < GIRTH_READ
    check halfBreadth(HUMAN, Part.Neck) =~ HUMAN.round[Part.Neck] / (2.0 * PI)
    check halfDepth(HUMAN, Part.Torso) < halfBreadth(HUMAN, Part.Torso)


  test "the span is the three links to hooked fingertips, and the bands are ordered":
    #  Pin span to tape: 0.31 and 0.25, and fingertips hooked 0.175 past wrist.
    #    Law that read span's own sum back could not fail.
    check abs(span(HUMAN) - Metres(0.735)) < SPAN_READ
    check gripAtPalm(HUMAN) < gripAtTips(HUMAN)
    check gripAtTips(HUMAN) < HUMAN.hand
    check HUMAN.band[Band.Torso].upper < HUMAN.band[Band.Neck].lower
    check HUMAN.band[Band.Neck].upper <= HUMAN.band[Band.Crown].lower
    check isAtLeast(float(HUMAN.band[Band.Crown].lower), float(HUMAN.top[Part.Head] + HUMAN.limb))
    for part in Part:
      check rig.bottom(HUMAN, part) < HUMAN.top[part]


  test "a hand's section is a stadium of the tape's round and breadth":
    #  Check flat palm and back with round edges: two flats and one circle of hand's thickness.
    let thick = handThick(HUMAN)
    check 2.0 * (HUMAN.hand_broad - thick) + PI * thick =~ HUMAN.hand_round
    check thick > Metres(0.025) and thick < Metres(0.035)  # About three centimetres, as hand is.


  test "a grip locks palm to palm, frees at the fingertips, and frees more as it holds less deep":
    #  Hold that palm to palm, hands turn against each other only within handshake's cone and twist.
    #    By fingertips, they turn freely.
    #    Between, both grow with depth past palm.
    let
      (palm_cone, palm_twist) = gripFreedom(HUMAN, gripAtPalm(HUMAN))
      (tips_cone, tips_twist) = gripFreedom(HUMAN, gripAtTips(HUMAN))
    check palm_cone =~ GRIP_CONE_PALM
    check palm_twist =~ GRIP_TWIST_PALM
    check tips_cone =~ Radians(PI)
    check tips_twist =~ Radians(PI)
    var (last_cone, last_twist) = (palm_cone, palm_twist)
    for k in 1..SAMPLES_GRIP:
      let
        depth = gripAtPalm(HUMAN) +
            float(k) / float(SAMPLES_GRIP) * (gripAtTips(HUMAN) - gripAtPalm(HUMAN))
        (cone, twist) = gripFreedom(HUMAN, depth)
      check cone > last_cone and twist > last_twist
      last_cone = cone
      last_twist = twist


  test "the shoulder stands outside its own torso, and a hanging arm clears it":
    check HUMAN.shoulder_out > halfBreadth(HUMAN, Part.Torso)
    let stance = standFaceToFace(APART)[Body.One]
    for arm in Arm:
      let shoulder_point = shoulder(HUMAN, stance, arm)
      check bodyGap(
        HUMAN,
        stance,
        shoulder_point,
        lifted(shoulder_point, -HUMAN.upper),
        is_own = true,
      ).gap >= Metres(0.0)


  test "two bodies stand no closer than chest to chest":
    # At `touching` apart, front of second chest lies on first chest, at middle height of torso.
    #   Nearer, it would lie inside it.
    let
      apart = touching(HUMAN)
      height = (rig.bottom(HUMAN, Part.Torso) + HUMAN.top[Part.Torso]) / 2.0
      chest: Vector = (x: 0.0, y: float(apart - halfDepth(HUMAN, Part.Torso)), z: float(height))
    check bodyGap(HUMAN, standFaceToFace(apart)[Body.One], chest, chest, is_own = true).gap =~
        Metres(0.0)


  test "each shoulder stands a quarter turn off the way its body faces, at shoulder height":
    # Body one stands at origin and faces body two along y, so its left lies toward -x.
    #   Body two faces back, so its left lies toward +x.
    let stance = standFaceToFace(APART)
    for (body, ahead, along) in [(Body.One, 1.0, Metres(0.0)), (Body.Two, -1.0, APART)]:
      for (arm, side) in [(LEFT, -1.0), (RIGHT, 1.0)]:
        let point = shoulder(HUMAN, stance[body], arm)
        check Metres(point.x) =~ side * ahead * HUMAN.shoulder_out
        check Metres(point.y) =~ along
        check Metres(point.z) =~ HUMAN.shoulder_up



#[ One Arm ]#

suite "Internal: One arm, forward and back":
  let stance = standFaceToFace(APART)[Body.One]


  test "the elbow keeps both lengths on every swivel":
    var
      random = initRand(7)
      reached = 0
    for _ in 0..<SAMPLES_ELBOW:
      let
        shoulder_point = shoulder(HUMAN, stance, LEFT)
        join_point = shoulder_point + (
          random.rand(-0.5..0.5),
          random.rand(-0.5..0.5),
          random.rand(-0.5..0.3),
        )
        hand_direction = unit(
          (
            random.rand(-1.0..1.0),
            random.rand(-1.0..1.0),
            random.rand(-1.0..1.0),
          ),
        ).get
        depth = Metres(random.rand(float(gripAtPalm(HUMAN))..float(gripAtTips(HUMAN))))
        chain = posed(
          HUMAN,
          shoulder_point,
          join_point,
          hand_direction,
          depth,
          Radians(random.rand(0.0 .. 2.0 * PI)),
        )
      if chain.stretch <= HUMAN.upper + HUMAN.fore and
          chain.stretch >= abs(HUMAN.upper - HUMAN.fore):
        inc reached
        check Metres(distance(chain.pose.shoulder, chain.pose.elbow)) =~ HUMAN.upper
        check Metres(distance(chain.pose.elbow, chain.pose.wrist)) =~ HUMAN.fore
      check Metres(distance(chain.pose.wrist, chain.pose.join)) =~ depth
    check reached >= FLOOR_ELBOW


  test "where wrist meets shoulder, elbow's circle has no axis, and elbow hangs straight down":
    # Shoulder to wrist has no direction there, so circle names none (`limb.Circle.axis`).
    #   Arm is laid straight down from shoulder, its upper arm whole.
    let
      shoulder_point = shoulder(HUMAN, stance, LEFT)
      (hand_direction, depth) = ((0.0, 1.0, 0.0), gripAtPalm(HUMAN))
      join_point = shoulder_point + hand_direction * depth
      circle = initCircle(HUMAN, shoulder_point, join_point, hand_direction, depth)
      chain = posed(HUMAN, shoulder_point, join_point, hand_direction, depth, Radians(0.3))
    check circle.axis.isNone
    check chain.stretch =~ Metres(0.0)
    check Metres(distance(chain.pose.shoulder, chain.pose.elbow)) =~ HUMAN.upper
    check chain.pose.elbow.x =~ shoulder_point.x and chain.pose.elbow.y =~ shoulder_point.y
    check chain.pose.elbow.z < shoulder_point.z


  test "an arm folded back on its upper arm has no elbow's plane, so reads no twist":
    #  Hold twist nought where upper arm and forearm lie on one line (`limb.twistShoulder`).
    #    Folded back, as too straight, two links give no plane to read twist off.
    #    Mistake as found: `twistShoulder` unwrapped elbow's plane behind `bend > STRAIGHT` alone.
    #      That was `simulation/limb.nim:215` of `ca32be0eb`, which bounds bend from below only.
    #      Folded arm's cross product fell under `LENGTH_LEAST`, so reading joints failed.
    #    Domain: wrist nearer shoulder than `upper - fore`, where `posed` folds arm, nought too.
    #      Any way round from shoulder, hand any way, on both arms; seeded.
    var seeded = initRand(17)
    for arm in [LEFT, RIGHT]:
      let shoulder_point = shoulder(HUMAN, stance, arm)
      for k in 0..<SAMPLES_FOLDED:
        let
          away = unit((seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0))).get
          hand_direction =
            unit((seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0))).get
          reach = (if k == 0: 0.0 else: seeded.rand(0.0..float(HUMAN.upper - HUMAN.fore)))
          depth = gripAtPalm(HUMAN)
          join_point = shoulder_point + away * Metres(reach) + hand_direction * depth
          chain = posed(HUMAN, shoulder_point, join_point, hand_direction, depth, Radians(0.3))
          arm_joints = joints(stance, arm, chain.pose)
        checkpoint "wrist " & $reach & " m from shoulder, on arm " & $arm
        check arm_joints.twist =~ Radians(0.0)
        check toRadians(175'deg) < arm_joints.bend


  test "the joints read back what they were set to":
    var worst = 0.0
    for arm in Arm:
      for azimuth in [-60'deg, -20'deg, 20'deg, 60'deg, 120'deg]:
        for elevation in [-70'deg, -30'deg, 10'deg, 50'deg]:
          for twist in [-50'deg, 0'deg, 60'deg]:
            for bend in [20'deg, 70'deg, 120'deg]:
              for wrist in [0'deg, 30'deg]:
                let
                  upper_direction = unit(
                    (cos(toRadians(elevation)) * sin(toRadians(azimuth)),
                              cos(toRadians(elevation)) * cos(toRadians(azimuth)),
                              sin(toRadians(elevation))),
                  ).get
                  pose = placed(
                    HUMAN,
                    stance,
                    arm,
                    upper_direction,
                    toRadians(twist),
                    toRadians(bend),
                    toRadians(wrist),
                    Radians(0.7),
                  )
                  joint_angles = joints(stance, arm, pose)
                worst = max(worst, float(abs(joint_angles.twist - toRadians(twist))))
                worst = max(worst, float(abs(joint_angles.bend - toRadians(bend))))
                worst = max(worst, float(abs(joint_angles.wrist - toRadians(wrist))))
                worst = max(worst, abs(sin(joint_angles.elevation) - upper_direction.z))
                worst = max(worst, abs(-sin(joint_angles.extend) - upper_direction.y))
                worst = max(worst, abs(-sin(joint_angles.across) - upper_direction.x))
    checkpoint "worst " & $worst
    check worst <= READ_AT_NOUGHT


  test "the twist reads the same across the arm pointing forward":
    for arm in Arm:
      let
        (twist, bend, wrist, roll) = (Radians(0.3), Radians(1.2), Radians(0.2), Radians(0.0))
        above = placed(HUMAN, stance, arm, unit((0.0, 1.0, 0.02)).get, twist, bend, wrist, roll)
        below = placed(HUMAN, stance, arm, unit((0.0, 1.0, -0.02)).get, twist, bend, wrist, roll)
        above_angles = joints(stance, arm, above)
        below_angles = joints(stance, arm, below)
      check abs(above_angles.twist - below_angles.twist) < TWIST_ACROSS


  test "the left arm is the right arm in a mirror":
    # Hold each field of `joints` alike for one placing on either arm, over seeded placings.
    #   Elevation stays inside 70 degrees and bend off both ends, where twist has no axis.
    var random = initRand(13)
    for _ in 0..<SAMPLES_MIRROR:
      let
        (azimuth, elevation) = (random.rand(-PI..PI), random.rand(-1.2..1.2))
        upper_direction = (cos(elevation) * sin(azimuth), cos(elevation) * cos(azimuth),
          sin(elevation))
        (twist, bend) = (Radians(random.rand(-1.2..1.2)), Radians(random.rand(0.2..2.6)))
        (wrist, roll) = (Radians(random.rand(0.0..1.0)), Radians(random.rand(-PI..PI)))
        right_arm_angles = joints(
          stance,
          RIGHT,
          placed(HUMAN, stance, RIGHT, upper_direction, twist, bend, wrist, roll),
        )
        left_arm_angles = joints(
          stance,
          LEFT,
          placed(HUMAN, stance, LEFT, upper_direction, twist, bend, wrist, roll),
        )
      # Compare at floor of one radian: floor of whole round would loosen law.
      check float(right_arm_angles.extend) =~ float(left_arm_angles.extend)
      check float(right_arm_angles.across) =~ float(left_arm_angles.across)
      check float(right_arm_angles.elevation) =~ float(left_arm_angles.elevation)
      check float(right_arm_angles.twist) =~ float(left_arm_angles.twist)
      check float(right_arm_angles.bend) =~ float(left_arm_angles.bend)
      check float(right_arm_angles.wrist) =~ float(left_arm_angles.wrist)


  test "a range's margin is an ease in, nought at the edge, negative past it":
    let twist_range = HUMAN.range[Dof.Twist]
    check margin(twist_range, twist_range.upper) =~ 0.0
    check margin(twist_range, twist_range.upper - twist_range.ease_upper) =~ 1.0
    check margin(twist_range, twist_range.upper + Radians(0.1)) < 0.0
    check margin(twist_range, twist_range.lower) =~ 0.0
    let bend_range = HUMAN.range[Dof.Bend]
    check margin(bend_range, Radians(0.0)) > 1.0  # Stop leant on costs nothing.
    check margin(bend_range, Radians(-0.1)) < 0.0  # Past stop refuses.



#[ Contacts ]#

suite "Internal: Nothing passes through anybody":
  #  Hold `contact` and `vector` alone, which engine's own contact does not replace.
  #    Reader still asks them whether arm presses body.
  test "the clipped test agrees with a sampled truth, and errs only wide":
    var
      random = initRand(11)
      finite = 0
    for _ in 0..<SAMPLES_CLIPPED:
      let
        a: Vector = (random.rand(-0.5..0.5), random.rand(-0.5..0.5), random.rand(0.6..1.9))
        b: Vector = (random.rand(-0.5..0.5), random.rand(-0.5..0.5), random.rand(0.6..1.9))
        lower = 0.8
        upper = 1.36
        got = axisNear(a, b, lower, upper).distance
      var truth = Inf
      for i in 0..400:
        let p = a + (b - a) * (float(i) / 400.0)
        if p.z >= lower and p.z <= upper:
          truth = min(truth, sqrt(p.x * p.x + p.y * p.y))
      if truth == Inf:
        check got == Inf
      else:
        inc finite
        check isAtLeast(truth, got)
        check got >= truth - TRUTH_SAMPLED
    check finite >= FLOOR_CLIPPED


  test "over the crown there is nothing to hit":
    let
      stance = standFaceToFace(APART)[Body.Two]
      top = float(HUMAN.top[Part.Head] + HUMAN.limb + Metres(0.001))
    check float(bodyGap(HUMAN, stance, (0.0, 0.0, top), (0.0, 0.8, top), is_own = false).gap) ==
        Inf  # Exact: nothing to hit reads infinity.



suite "Internal: Tolerance of the simulation":
  test "a segment within tolerance of one metre long is a point, and its near end is its start":
    # Zero test of length takes one metre as its scale (`vector.SCALE_BODY`).
    #   Each length stands half or twice tolerance off bound, since rounding decides length on it.
    #   Point at one metre along segment's line is nearest its far end, unless segment is point.
    let
      edge = TOLERANCE_ABS * SCALE_BODY
      (inside, outside) = (0.5 * edge, 2 * edge)
      (origin, far) = ((0.0, 0.0, 0.0), (1.0, 0.0, 0.0))
    check closest(origin, (inside, 0.0, 0.0), far, far).t == 0.0
    check closest(origin, (outside, 0.0, 0.0), far, far).t == 1.0


  test "a vector under its least length has no direction, and one over it has unit direction":
    # Policy of zero length is in return type (Article IV.4).
    #   `unit` gives none under `vector.LENGTH_LEAST`, so no caller reads nought vector as way.
    #   Each length stands half or twice bound off it, since bound decides there.
    check unit((0.0, 0.0, 0.0)).isNone
    for direction in [(1.0, 0.0, 0.0), (0.0, -1.0, 0.0), (1.0 / 3.0, 2.0 / 3.0, -2.0 / 3.0)]:
      check unit(direction * (0.5 * LENGTH_LEAST)).isNone
      let found = unit(direction * (2.0 * LENGTH_LEAST))
      check found.isSome and norm(found.get) =~ 1.0
      check dot(found.get, direction) =~ 1.0


  test "a value reaches its bound within tolerance at scale of bound, and infinity only upward":
    # Law of `isAtLeast`, through which walk and plan read turns held; kept answers hold their
    #     calls.
    #   Scale is bound's alone, floor one turn.
    #   Walk reads negative infinity where no turn is held, and `=~` holds it near every bound.
    #     So count of turns never reaches bound by `=~`.
    for bound in [0.5, 2.0]:
      let edge = TOLERANCE_ABS * max(1.0, bound)
      check isAtLeast(bound - 0.5 * edge, bound) and isAtLeast(bound + 1.0, bound)
      check not isAtLeast(bound - 2 * edge, bound)
      # Count of turns, as walk has it.
      check isAtLeast(TurnsSimulation(bound - 0.5 * edge), TurnsSimulation(bound))
      check not isAtLeast(TurnsSimulation(bound - 2 * edge), TurnsSimulation(bound))
    check isAtLeast(Inf, 0.5) and not isAtLeast(-Inf, 0.5)
    # Walk that holds no rest reaches no turn.
    check not isAtLeast(TurnsSimulation(-Inf), 0.5'turnsSimulation)
    check isAtLeast(Inf, Inf) and not isAtLeast(1e300, Inf)
    check -Inf =~ 0.5  # Trap `isAtLeast` exists for.
