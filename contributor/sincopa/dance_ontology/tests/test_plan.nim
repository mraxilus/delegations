discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on -d:danger $options $file"
"""
## Hold planner to engine it plans for.
##   One body in one place, mirror exact, turn keeping what it claims, and engine standing turn.
##
##   Planner is geometry alone (`simulation/plan`), and engine judges.
##     Plan placing any body other than where engine stands it is plan of some other rig.
##     So first law stands couple from plan and reads every point back.
##   Mirror is how planner answers wind one way from plan of other way.
##     So it is held to reflection of every point, not to its own formulas.
##   Turn is held to what planner claims of every moment, measured here again from points.
##     Hands together, capsules apart, no point leaping.
##     Then engine stands each moment of it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, options, random, sequtils, strformat, unittest]

import ../simulation/[body, hold, limb, plan {.all.}, rig, rigid, vector, walk]
from ../simulation/engine import nil
from ../simulation/rigid {.all.} import ARM_FIRST
from ../simulation/shoulder import GIVE_EDGE, outside
import ../src/dance_ontology/measure


const  #  Count samples, and set floors, bounds, winds and holds laws of planner read.
  SAMPLES = 64  ## Count seeded random poses each kinematic law is asked of.
  FLOOR_EDGE = 7
    ## Set floor of each case judge's law at shoulder's edge reads, so it reads all four.
    ##   Held arm stopped by edge alone, connection inside, free couple past and inside.
    ##   Counts read 39, 57, 49 and 15 on 2026-10-11, of 64 poses; floor is half of fewest.
  PLACED = 1e-4
    ## Bound metres engine may stand point from plan's.
    ##   Engine holds single precision, and float's own error over one metre is under this.
  WINDS = [0'turnsSimulation, 0.3'turnsSimulation, -0.7'turnsSimulation, 1.25'turnsSimulation]
    ## List winds mirror law asks: facing, away, and past whole turn.
  HAND_TO_HAND = @[Link(ends: [(Body.One, Arm.Left), (Body.Two, Arm.Right)]),
                   Link(ends: [(Body.One, Arm.Right), (Body.Two, Arm.Left)])]
    ## Join hands in cross-name two-hand hold, uncrossed Face-to-face: chain this suite turns.
  CROSS = 0.5'turnsSimulation
    ## Count turns from rest to its cross, Face-to-back.
    ##   It is shortest wind of chain that lifts hands over crown, where they stay.
  JOINED = 1e-3
    ## Bound metres planned joined hands may sit apart.
    ##   `plan.KEPT` is millimetre squared over whole violation, so one pair is never further.
  TIED = Metres(1e-4)
    ## Bound metres engine may part tie of hands stood where plan joins them: tenth of millimetre.
    ##   Single precision holds that over one metre.


func randomPlan(rig: Rig, generator: var Rand): Plan =
  ## Pose inside every range planner keeps, couple at arm's length or nearer.
  result[INDEX_APART] = generator.rand(0.5..1.2)
  # Plan holds each angle as plain float, as its solver steps it (`plan.Plan`).
  let (waist, fore, up, bend) =
    (rig.waist, rig.collar[Collar.Fore], rig.collar[Collar.Up], rig.range[Dof.Bend])
  for who in Body: result[indexWaist(who)] = generator.rand(float(waist.lower)..float(waist.upper))
  for who in Body:
    for arm in Arm:
      result[indexArm(who, arm, FreedomArm.CollarFore)] =
        generator.rand(float(fore.lower)..float(fore.upper))
      result[indexArm(who, arm, FreedomArm.CollarUp)] =
        generator.rand(float(up.lower)..float(up.upper))
      for freedom in FREEDOMS_SHOULDER:
        result[indexArm(who, arm, freedom)] = generator.rand(-1.5..1.5)
      result[indexArm(who, arm, FreedomArm.Elbow)] =
        generator.rand(float(bend.lower)..float(bend.upper))
      for freedom in FREEDOMS_WRIST: result[indexArm(who, arm, freedom)] = generator.rand(-0.8..0.8)
  for who in Body:
    for arm in Arm:
      result[indexDepth(who, arm)] = generator.rand(float(gripAtPalm(rig))..float(gripAtTips(rig)))


func points(placed: ArmPlaced): array[4, Vector] =
  ## Read four points of arm planner placed, shoulder to join.
  [placed.shoulder, placed.elbow, placed.wrist, placed.join]


func points(pose: ArmPose): array[4, Vector] =
  ## Read four points of posed arm, shoulder to join.
  [pose.shoulder, pose.elbow, pose.wrist, pose.join]

func reflected(point: Vector): Vector = (-point.x, point.y, point.z)
  ## Mirror point across couple's line.


func isPast(stance: Stance, arm: Arm, pose: ArmPose): bool =
  ## Decide whether upper arm lies past shoulder's edge by more than judge's give.
  outside(stance.toAxes, arm, pose).angle > GIVE_EDGE


func asVector(vector: engine.Vector): Vector =
  ## Convert engine's vector to this project's, in same body's own terms.
  ##   Copy of `test_rigid.asVector`, since each binary links engine alone and shares no module.
  (float(vector.x), float(vector.y), float(vector.z))


proc plainCost(weighing: Weighing, plan: Plan): float =
  ## Compute cost of pose as planner weighed it before it kept any term.
  ##   Every term is reckoned whole from points, and every pair's gap measured.
  let
    problem = weighing.problem
    placed = place(HUMAN, plan, weighing.wind, problem.is_away, problem.turner)
  result = comfort(HUMAN, placed, plan) +
      weighing.weight * violation(HUMAN, problem, placed, weighing.before)
  for k in 0..<SIZE:
    result += weighing.holding * (plan[k] - weighing.last[k])^2 + weighing.bias[k] * plan[k]
  if problem.style.slack > 0.0: result += problem.style.slack * cramped(HUMAN, problem, placed)
  if problem.style.gather > 0.0 and problem.links.len == 2:
    let (one, two) = (problem.links[0].ends[0], problem.links[1].ends[0])
    result += problem.style.gather * distance(placed.arms[one.body][one.arm].join,
                                              placed.arms[two.body][two.arm].join)^2
  if problem.straight.isSome and abs(weighing.wind) > HOOP_FROM:
    result += HOOP * max(0.0, problem.straightOver(placed) + HOOP_ROOM)^2



suite "Internal: Planner and engine are one rig":
  test "gap to point is read from nearest point of segment, wherever point lies along it":
    #  Read gap from nearest point: planner holds each face as point with radius (`plan.place`).
    #    So every gap it keeps to face asks `vector.closest` of segment and point.
    #    Gap read from segment's start failed, measured 2026-10-02, when palm was point too.
    #      Plan of drawn D01 kept 5.8 cm between palm and forearm where palm sat 5.4 cm inside it.
    #      Engine stood that palm 4.3 cm inside forearm.
    let point: Vector = (0.5, 0.2, 0.0)
    for (a, b) in [((0.0, 0.0, 0.0), (1.0, 0.0, 0.0)), ((1.0, 0.0, 0.0), (0.0, 0.0, 0.0))]:
      let
        near = closest(a, b, point, point)
        back = closest(point, point, a, b)
      check near.gap =~ 0.2
      check near.t =~ 0.5
      check back.gap =~ 0.2


  test "joined hands turn against each other only as far as their grip lets":
    #  Hold that palm to palm, grip locks; by fingertips, it turns freely (`rig.gripFreedom`).
    #    So palms turned off facing past its cone break plan held at handshake.
    #      They never break plan held by fingertips.
    #    Fingers turned off opposed, likewise past its twist.
    #    Two hands that hold at two depths turn as far as one held nearer fingertips lets.
    #      Plan keeps its margin inside cone and twist alike.
    #      Red with freedom set by hand held nearer palm, measured 2026-10-09.
    const margin = toRadians(6'deg)
    let (cone, twist) = gripFreedom(HUMAN, gripAtPalm(HUMAN))
    for k in 0..SAMPLES:
      let angle = Radians(PI * float(k) / float(SAMPLES))
      var a, b: ArmPlaced
      a.palm = (1.0, 0.0, 0.0)
      a.fingers = (0.0, 0.0, 1.0)
      for (palm, fingers, limit) in [
        ((-cos(angle), sin(angle), 0.0), (0.0, 0.0, -1.0), cone),
        ((-1.0, 0.0, 0.0), (0.0, sin(angle), -cos(angle)), twist),
      ]:
        b.palm = palm
        b.fingers = fingers
        for (depth_a, depth_b, is_locked) in [
          (gripAtPalm(HUMAN), gripAtPalm(HUMAN), true),
          (gripAtTips(HUMAN), gripAtTips(HUMAN), false),
          (gripAtPalm(HUMAN), gripAtTips(HUMAN), false),
          (gripAtTips(HUMAN), gripAtPalm(HUMAN), false),
        ]:
          a.depth = depth_a
          b.depth = depth_b
          check (gripBroken(HUMAN, a, b, Radians(0.0)) > 0.0) ==
              (is_locked and not isAtLeast(float(limit), float(angle)))
          check (gripBroken(HUMAN, a, b, margin) > 0.0) ==
              (is_locked and not isAtLeast(float(limit - margin), float(angle)))


  test "engine stands every joint where plan places it, and reads plan back":
    #  Fail with collarbone's lift read back with lead's sign on both sides.
    #    Furthest point stood 164 mm off plan, measured 2026-10-02.
    #    Stood past rest too, turned by either dancer.
    #      Plan that turns lead stands follow where lead's turn leaves them.
    #      Engine must stand follow there.
    #    Red with engine's bodies placed turning follow whatever plan turns.
    #      Furthest point stood 1.25 m off plan, measured 2026-10-02.
    var
      generator = initRand(31)
      worst = 0.0
    for sample in 0..<SAMPLES:
      let plan = randomPlan(HUMAN, generator)
      for is_away in [false, true]:
        let (wind, turner) =
          [(0'turnsSimulation, Body.Two), (0.3'turnsSimulation, Body.Two),
           (0.3'turnsSimulation, Body.One)][sample mod 3]
        var couple = build(
          HUMAN,
          turned(restStance(Metres(plan[INDEX_APART]), is_away), turner, wind),
          Band.Crown,
          HAND_TO_HAND,
          turner,
          is_away,
        )
        let start = placings(HUMAN, plan, wind, is_away, turner)
        couple.placeBodies(start.chests, start.arms)
        var read: Plan
        let vector = couple.poseVector
        for k in 0..<SIZE: read[k] = vector[k]
        let
          planned = place(HUMAN, plan, wind, is_away, turner)
          again = place(HUMAN, read, wind, is_away, turner)
        for who in Body:
          for arm in Arm:
            let stood = points(couple.armPoseNow(who, arm))
            for k in 0..3:
              worst = max(worst, distance(stood[k], points(planned.arms[who][arm])[k]))
              worst = max(
                worst,
                distance(points(again.arms[who][arm])[k], points(planned.arms[who][arm])[k]),
              )
        couple.free()
    checkpoint "furthest point off plan: " & $worst
    check worst < PLACED


  test "judge stops at every arm stood past shoulder's edge, held or free, and names it":
    #  Hold that upper arm past edge by more than `GIVE_EDGE` stops connection holding it.
    #    Stop is named by its hand, as swing past its range does (`stoppedBy`, `Stop.Swing`).
    #    Free arm past it stops couple, named by its hand (`stoppedFree`, `gives`).
    #    Arm inside stops nothing by swing.
    #    Engine's wall keeps every recorded arm inside give, so no recording reaches judge.
    #      Poses here are seeded, and stood where plan places them, nothing stepped.
    #    Red with no reading of edge in judge.
    #      Arm past edge and inside both swing ranges stopped nothing, held or free.
    var
      generator = initRand(43)
      (held_past, held_inside, free_past, free_inside) = (0, 0, 0, 0)
    for sample in 0..<SAMPLES:
      let
        plan = randomPlan(HUMAN, generator)
        start = placings(HUMAN, plan, 0'turnsSimulation, false, Body.Two)
      var held_couple = build(
        HUMAN, restStance(Metres(plan[INDEX_APART])), Band.Crown, HAND_TO_HAND, Body.Two
      )
      held_couple.placeBodies(start.chests, start.arms)
      for i, link in HAND_TO_HAND:
        var expected = (why: Stop.None, whose: none(Hand))
        for k in 0..1:
          let
            (who, arm) = (link.ends[k].body, link.ends[k].arm)
            stance = held_couple.chestStance(who)
            pose = held_couple.armPoseNow(who, arm)
            swing = joints(stance, arm, pose)
            is_swung = margin(HUMAN.range[Dof.Extend], swing.extend) < -GIVE or
                margin(HUMAN.range[Dof.Across], swing.across) < -GIVE
          if expected.why != Stop.None or not (is_swung or isPast(stance, arm, pose)): continue
          expected = (Stop.Swing, some(link.ends[k]))
          if not is_swung: inc held_past
        let got = held_couple.stoppedBy(i)
        if expected.why == Stop.Swing:
          check got == expected
          if i == 0: check held_couple.gives == Stop.Swing
        else:
          inc held_inside
          check got.why != Stop.Swing
      check held_couple.stoppedFree.isNone
      held_couple.free()
      # Same pose, nothing held: every arm is free.
      var free_couple =
        build(HUMAN, restStance(Metres(plan[INDEX_APART])), Band.Crown, @[], Body.Two)
      free_couple.placeBodies(start.chests, start.arms)
      var past: seq[Hand]
      for who in Body:
        for arm in Arm:
          if isPast(free_couple.chestStance(who), arm, free_couple.armPoseNow(who, arm)):
            past.add (who, arm)
      if past.len > 0:
        inc free_past
        check free_couple.gives == Stop.Swing
        check free_couple.stoppedFree == some(past[0])
      else:
        inc free_inside
        check free_couple.gives != Stop.Swing
        check free_couple.stoppedFree.isNone
      free_couple.free()
    checkpoint &"held arm stopped by edge alone {held_past}, connection inside {held_inside}, " &
        &"free couple past {free_past}, inside {free_inside}"
    for count in [held_past, held_inside, free_past, free_inside]: check count >= FLOOR_EDGE


  test "plan curls each free hand toward its palm, where engine holds it":
    #  Answer Architect, 2026-10-04: free hand hangs relaxed, half curled, as hand at rest does.
    #    Its fingertip lies `rig.relaxed` from wrist, and `rig.curled` off hand's line toward palm.
    #    Plan places each of its three capsules where engine holds them.
    #    Free hand holds nothing, so its depth is whole hand, as `initBounds` keeps it.
    #    Red with curl turned across knuckles, 30 degrees off line still, measured 2026-10-09.
    let
      single = @[Link(ends: [(Body.One, Arm.Left), (Body.Two, Arm.Right)])]
      free_hands = [(Body.One, Arm.Right), (Body.Two, Arm.Left)]
    var
      generator = initRand(37)
      worst = 0.0
    for sample in 0..<SAMPLES:
      var plan = randomPlan(HUMAN, generator)
      for (who, arm) in free_hands: plan[indexDepth(who, arm)] = float(HUMAN.hand)
      let
        placed = place(HUMAN, plan, 0'turnsSimulation, false)
        start = placings(HUMAN, plan, 0'turnsSimulation, false, Body.Two)
      var couple =
        build(HUMAN, restStance(Metres(plan[INDEX_APART])), Band.Crown, single, Body.Two)
      couple.placeBodies(start.chests, start.arms)
      for (who, arm) in free_hands:
        let
          hand = placed.arms[who][arm]
          middle = hand.capsules[PartArm.HandMiddle]
          finger = unit(middle.z - middle.a).get
          tip = middle.z + finger * middle.radius
        check Metres(distance(hand.wrist, tip)) =~ HUMAN.relaxed
        check Radians(arccos(clamp(dot(finger, hand.fingers), -1.0, 1.0))) =~ HUMAN.curled
        # Palm worked out here from capsules across knuckles and hand's line, not read off plan.
        #   Palm faces link's negative x for right arm (`rigid.tieFrame`).
        let
          (thumb, little) = (hand.capsules[PartArm.HandThumb], hand.capsules[PartArm.HandLittle])
          across = unit(little.a - thumb.a).get
          palm = cross(across, hand.fingers) * -side(arm)
          toward = hand.fingers * cos(HUMAN.curled) + palm * sin(HUMAN.curled)
        check isNought(distance(finger, toward), 1.0)
        let palms = couple.shapes.filterIt(it.mark == Mark.Palm and it.who == who and it.arm == arm)
        check palms.mapIt(PartArm(it.part.get)).sorted ==
            toSeq(PartArm.HandThumb..PartArm.HandLittle)
        for shape in palms:
          let
            part = shape.part.get
            ends = couple.ends(shape)
          worst = max(worst, distance(ends.a, hand.capsules[part].a))
          worst = max(worst, distance(ends.z, hand.capsules[part].z))
      couple.free()
    checkpoint "furthest end of free hand's capsule off plan: " & $worst
    check worst < PLACED


  test "engine shortens each held hand to its grip, as plan does":
    #  Check that hand holding `depth` deep reaches `rig.handLong` past wrist.
    #    Fingers past join curl round partner's hand.
    #    Engine reshapes each held hand so (`rigid.curl`), and holds capsule couple records of it.
    #    Within two millimetres of plan, since engine leaves hand that close alone.
    #    Red with no hand reshaped: every hand stood whole hand long, measured 2026-10-09.
    const reshaped = 0.002
    let single = @[Link(ends: [(Body.One, Arm.Left), (Body.Two, Arm.Right)])]
    var
      generator = initRand(41)
      worst = 0.0
    for sample in 0..<SAMPLES:
      let
        plan = randomPlan(HUMAN, generator)
        placed = place(HUMAN, plan, 0'turnsSimulation, false)
        start = placings(HUMAN, plan, 0'turnsSimulation, false, Body.Two)
      var couple =
        build(HUMAN, restStance(Metres(plan[INDEX_APART])), Band.Crown, single, Body.Two)
      couple.placeBodies(start.chests, start.arms)
      for hand in single[0].ends:
        let
          long = handLong(HUMAN, Metres(plan[indexDepth(hand.body, hand.arm)]))
          palms = couple.shapes.filterIt(
            it.mark == Mark.Palm and it.who == hand.body and it.arm == hand.arm
          )
        check palms.mapIt(PartArm(it.part.get)).sorted ==
            toSeq(PartArm.HandThumb..PartArm.HandLittle)
        for shape in palms:
          let (held, part) = (engine.capsuleOf(shape.id), shape.part.get)
          check held.center1 == shape.a and held.center2 == shape.z  # Exact: stored as given.
          worst = max(worst, float(abs(Metres(float(held.center2.z)) + shape.radius - long)))
          worst = max(
            worst,
            distance(couple.ends(shape).z, placed.arms[hand.body][hand.arm].capsules[part].z),
          )
      couple.free()
    checkpoint "furthest held hand from its grip's length: " & $worst
    check isAtLeast(reshaped, worst)


  test "mirror image of plan stands every point at its reflection":
    #  Check reflection, by which planner answers wind one way (`walk.pathsFor`).
    #    It mirrors plan of other way.
    #    So each point of mirrored plan wound other way reflects one point of plan, on other arm.
    #    Red with sign of shoulder's second component kept in mirror, measured 2026-10-02.
    #      Furthest point stood 1.21 m off its reflection.
    var
      generator = initRand(37)
      worst = 0.0
    for sample in 0..<SAMPLES:
      var plan = randomPlan(HUMAN, generator)
      plan[INDEX_SIDEWAYS] = generator.rand(-0.1..0.1)
      for is_away in [false, true]:
        for wind in WINDS:
          let
            placed = place(HUMAN, plan, wind, is_away)
            image = place(HUMAN, mirrored(plan), -wind, is_away)
          for who in Body:
            for arm in Arm:
              let other = armOther(arm)
              for k in 0..3:
                worst = max(
                  worst,
                  distance(
                    reflected(points(placed.arms[who][arm])[k]),
                    points(image.arms[who][other])[k],
                  ),
                )
    checkpoint "furthest reflected point: " & $worst
    check isNought(worst, 1.0)


  test "worst discomfort of plan's mirror image is plan's, eases carried with their ends":
    #  Check worst discomfort on rig whose two twist eases differ.
    #    Left arm mirrors right arm's joint.
    #    Its ends swap and turn sign, and each ease goes with its end (`rigid.twistRange`).
    #    Plan and its mirror image stand one pose on other arms, so worst of each is same.
    #    Human's twist eases are equal, so only rig that parts them reads ease left behind.
    #    Red with `discomfortWorst`'s own copy of swap, found 2026-12-11.
    #      That copy swapped left arm's ends, and left each ease where rig names it.
    const floor_twisted = 3  # Count poses of 64 whose worst is twist: 7, measured 2026-12-11.
    var rig = HUMAN
    rig.range[Dof.Twist].ease_lower = toRadians(10'deg)
    rig.range[Dof.Twist].ease_upper = toRadians(30'deg)
    var
      generator = initRand(41)
      twisted = 0
      worst = 0.0
    for sample in 0..<SAMPLES:
      let plan = randomPlan(rig, generator)
      var discomforts: array[2, Discomfort]
      for k, each in [plan, mirrored(plan)]:
        var couple = build(rig, restStance(Metres(each[INDEX_APART])), Band.Crown, HAND_TO_HAND)
        let start = placings(rig, each, 0'turnsSimulation, is_away = false)
        couple.placeBodies(start.chests, start.arms)
        discomforts[k] = couple.discomfortWorst
        couple.free()
      worst = max(worst, abs(discomforts[0].most - discomforts[1].most))
      let at = discomforts[0].at
      if at.isSome and at.get.joint.kind == KindJoint.Freedom and
          at.get.joint.freedom.dof == Dof.Twist:
        inc twisted
    checkpoint "furthest worst discomfort off its mirror image's: " & $worst
    check isNought(worst, 1.0)
    check twisted >= floor_twisted


  test "plan keeps each face from every capsule engine's face meets":
    #  Hold plan to what engine's face meets: every link of every arm and partner's girdles.
    #    It meets nothing of its own trunk and girdles, which share its group.
    #      See `rigid.FACE_BIT` and `rigid.ownGroup`.
    #    Plan keeping less stands engine against what plan never kept clear.
    #    Red with partner's girdles left out of plan, found 2026-10-04 by reading both filters.
    let
      placed = place(HUMAN, default(Plan), 0'turnsSimulation, false)
      capsules = placed.toCapsules
      first_arm = 2 * trunkCapsules(HUMAN).len
      first_face = capsules.len - placed.faces.len
    for who in Body:
      let face = first_face + ord(who)
      var
        expected, paired: seq[int]
        k = first_arm
      # Arms lie as `plan.toCapsules` lists them: each body's, each arm's, each part's.
      for owner in Body:
        for _ in Arm:
          for part in PartArm:
            if part != PartArm.Girdle or owner != who: expected.add k
            inc k
      check k == first_face
      for (a, b) in pairsCollided(initProblem(HUMAN, Band.Crown, HAND_TO_HAND, false)):
        if a == face: paired.add b
        elif b == face: paired.add a
      check paired.len == expected.len
      for k in expected: check k in paired



suite "Internal: Planned turn":
  let path = planPath(HUMAN, Band.Crown, HAND_TO_HAND, false, CROSS, Style.first)


  test "plan winds hand-to-hand from rest to its cross":
    check path.is_reached
    check path.winds[^1] =~ CROSS


  test "every moment keeps hands joined, capsules apart and no point leaping":
    #  Measure again from points rather than read off planner's own sum.
    #    Planner that miscounted its violation would agree with itself.
    #    Red with joined hands' distance left out of planner's violation, measured 2026-10-02.
    #      Every moment past rest parted hands.
    var before: seq[Capsule]
    for moment in 0..<path.plans.len:
      let
        placed = place(HUMAN, path.plans[moment], path.winds[moment], false)
        capsules = placed.toCapsules
      for link in HAND_TO_HAND:
        let (one, two) = (link.ends[0], link.ends[1])
        check distance(
          placed.arms[one.body][one.arm].join,
          placed.arms[two.body][two.arm].join,
        ) < JOINED
      for (i, j) in pairsCollided(path.problem):
        let
          (p, q) = (capsules[i], capsules[j])
          gap = Metres(closest(p.a, p.z, q.a, q.z).gap) - p.radius - q.radius
        check gap > path.problem.style.clearance - Metres(JOINED)
      if moment > 0:
        # Arms only, as planner holds them: trunks and faces are carried by turn itself.
        for k in 2 * trunkCapsules(HUMAN).len ..< capsules.len - placed.faces.len:
          let bound = path.problem.style.leap + Metres(JOINED)
          check Metres(distance(capsules[k].a, before[k].a)) < bound
          check Metres(distance(capsules[k].z, before[k].z)) < bound
      before = capsules


  test "engine stood at each moment of plan holds it to cross, and stands there":
    #  Judge as engine judges every still (`rigid.gives`).
    #    Nothing through anything, no joint past its end, hands not parted.
    #    Each moment is stood afresh and every joint aimed at plan (`rigid.steer`).
    #      That is how rig's recording stands it (`walk.replay`).
    #      Then it is left to stand at cross.
    #    Red with shoulder aimed at plan's turn outside its rest frame, measured 2026-12-11.
    #      Every moment holds, and swing gives once couple stand at cross.
    let replayed = replayed(
      HUMAN,
      Band.Crown,
      HAND_TO_HAND,
      is_away = false,
      head = Body.Two,
      path = path,
      should_stand = true,
    )
    checkpoint "stopped by " & $replayed.why & " at " & $replayed.at
    check replayed.is_holding
    check replayed.at =~ CROSS


  test "engine holds each planned moment with every tie whole":
    #  Check that engine parts no tie, stood at each moment and sprung toward it (`walk.BEATS`).
    #    Spring lasts one moment of walk.
    #    What engine holds of grip, it measures as plan does.
    #    Red with tie's twist limited by engine's own measure, measured 2026-10-09.
    #      That measure is twist about second palm after swing.
    #      Plan reads angle between finger lines instead.
    #      With palms tilted far apart those part.
    #      Engine dragged joined hands up to 0.8 mm apart, at winds 0.12 to 0.26.
    var stance = restStance(Metres(path.plans[0][INDEX_APART]), is_away = false)
    stance[Body.Two].centre.x = path.plans[0][INDEX_SIDEWAYS]
    var
      couple = build(HUMAN, stance, Band.Crown, HAND_TO_HAND, Body.Two, is_away = false)
      most = Metres(0.0)
    for moment in 0..<path.plans.len:
      var here = restStance(Metres(path.plans[moment][INDEX_APART]), is_away = false)
      here[Body.Two].centre.x = path.plans[moment][INDEX_SIDEWAYS]
      here = turned(here, path.problem.turner, path.winds[moment])
      let at = placings(HUMAN, path.plans[moment], path.winds[moment], is_away = false,
                        turner = path.problem.turner)
      couple.standAt(here, at.chests, at.arms)
      couple.steer(path.plans[moment], STEER)
      couple.advance(BEATS)
      for i in 0..<HAND_TO_HAND.len: most = max(most, couple.poseLink(i).apart)
    couple.free()
    checkpoint "ties parted by " & $(float(most) * 1000.0) & " mm at most"
    check most < TIED



suite "Internal: Planner's cost":
  test "cost of each freedom's step, from terms planner keeps, is plain cost to last bit":
    #  Check planner, which weighs step of arm freedom from terms it keeps.
    #    It re-reckons only what arm moves.
    #    It leaves unreckoned pair whose balls keep it past every threshold (`plan.Reckoning`).
    #    Held here to plain cost of each stepped pose, every term reckoned whole.
    #      Equal to last bit, since recording made either way must be same.
    #    Red with each of six faults, measured 2026-10-04.
    #      Collarbone's step moving palm alone.
    #      Near pairs marked at half their threshold.
    #      Mask or leaps not put back after step.
    #      Arm placed one link too late.
    #      Waist's ease not reckoned in body's step.
    #      Trunk's pairs left out of body's step.
    #    Two-hand holds name swan's straight pair, and wind runs to swan's turn and half.
    #      So hoop is weighed past whole turn too (`plan.Problem.straight`).
    var generator = initRand(20261004)
    const same_name = @[Link(ends: [(Body.One, Arm.Left), (Body.Two, Arm.Left)]),
                        Link(ends: [(Body.One, Arm.Right), (Body.Two, Arm.Right)])]
    for links in [HAND_TO_HAND, same_name, @[HAND_TO_HAND[0]]]:
      for is_away in [false, true]:
        for style in [Style.first, Style.firmSoftSecond]:
          var problem = initProblem(HUMAN, Band.Crown, links, is_away)
          problem.style = style
          if links.len == 2: problem.straight = some(Arm.Left)
          (problem.lower, problem.upper) =
            bandAt(HUMAN, Band.Crown, 0.3'turnsSimulation, 1.0, is_away, style.room)
          let
            bounds = initBounds(HUMAN, style.margin, links)
            moving = movedPairs(problem)
          for sample in 0 ..< SAMPLES div 8:
            let wind = TurnsSimulation(generator.rand(-1.5..1.5))
            var weighing = Weighing(problem: problem, wind: wind,
                                    last: randomPlan(HUMAN, generator),
                                    weight: [1e3, 1e5, 1e7][sample mod 3],
                                    holding: style.stay)
            if sample mod 2 == 1:
              weighing.before = toCapsules(place(HUMAN, randomPlan(HUMAN, generator), wind,
                                                 is_away))
            for k in ARM_FIRST..<SIZE: weighing.bias[k] = generator.rand(-0.05..0.05)
            let plan = randomPlan(HUMAN, generator)
            var
              here: Reckoning
              held: Held
              held_body: HeldBody
            check here.weigh(HUMAN, weighing, plan) == plainCost(weighing, plan)
            let costs = stepped(here, held, held_body, HUMAN, weighing, plan, bounds, moving)
            for k in 0..<SIZE:
              if bounds[k][0] == bounds[k][1]: continue
              var stepped_plan = plan
              stepped_plan[k] += 1e-7
              check costs[k] == plainCost(weighing, stepped_plan)
            check here.total(HUMAN, weighing, plan) == plainCost(weighing, plan)
            # Long step of each freedom carries pairs across every threshold, and back.
            for k in 0..<SIZE:
              if bounds[k][0] == bounds[k][1]: continue
              var far_plan = plan
              far_plan[k] += generator.rand(-0.6..0.6)
              if k < ARM_FIRST:
                let moved = moving.bodies[bodyMoving(k)]
                here.stepBody(held_body, HUMAN, problem, far_plan, wind, k, moved, weighing.before)
                check here.total(HUMAN, weighing, far_plan) == plainCost(weighing, far_plan)
                here.restoreBody(held_body, k, moved)
              else:
                let
                  hand = armMoved(k)
                  moved = moving.arms[hand.body][hand.arm][firstMoved(k)]
                here.stepArm(held, HUMAN, problem, far_plan, wind, k, moved, weighing.before)
                check here.total(HUMAN, weighing, far_plan) == plainCost(weighing, far_plan)
                here.restore(held, k, moved)
              check here.total(HUMAN, weighing, plan) == plainCost(weighing, plan)


  test "left arm's ease is right arm's mirrored, eases carried with their ends":
    #  Check twist's cost on rig whose two eases differ: left arm is right arm's joint mirrored.
    #    So its ends swap and turn sign, and each ease goes with its end (`rigid.twistRange`).
    #    Human's twist eases are equal, so only rig that parts them can read ease left behind.
    #    Equal to last bit: mirrored ends and eases run same operations on same magnitudes.
    const floor_eased = 8  #  Count samples of 41 that sit in ease: 10, computed 2026-12-11.
    var rig = HUMAN
    rig.range[Dof.Twist].ease_lower = toRadians(10'deg)
    rig.range[Dof.Twist].ease_upper = toRadians(30'deg)
    let twist_range = rig.range[Dof.Twist]
    var checked = 0
    for step in 0..40:
      let
        twist = Radians(float(twist_range.lower) +
            float(twist_range.upper - twist_range.lower) * float(step) / 40.0)
        (right, left) = (ArmPlaced(twist: twist), ArmPlaced(twist: -twist))
      checkpoint &"twist `{float(toDegrees(twist)):.1f}` degrees"
      check easesArm(rig, left, Arm.Left)[0] == easesArm(rig, right, Arm.Right)[0]
      if easesArm(rig, right, Arm.Right)[0] > 0.0: inc checked
    check checked >= floor_eased
