discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on -d:danger $options $file"
"""
## Hold what pose says about itself to poses engine actually holds.
##
##   Crossings law reads poses of rig in engine.
##     Every crossing must sit on both connections in plan, and name which is higher there.
##     Which is higher is read off arms as drawn, and not assumed.
##     Corpus is both two-hand holds at every band over five turns, settled as engine settles them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, atomics, cpuinfo, math, options, random, strformat, tables, typedthreads,
            unittest]

from ./kinematics import placed
import ../simulation/[body, hold, limb, read, rig, rigid, vector]
from ../src/dance_ontology/measure import `'turnsSimulation`, `-`, `=~`, Degrees, isAtLeast,
  isNought, isNoughtSquare, Metres, Radians, toRadians, TOLERANCE_ABS, TurnsSimulation


const  #  Set distance, holds, turns, samples and bounds laws of reader read.
  APART = Metres(0.40)
  PAIRS = [(@[Link(ends: [(Body.One, Arm.Left), (Body.Two, Arm.Right)]),
              Link(ends: [(Body.One, Arm.Right), (Body.Two, Arm.Left)])], false),
           (@[Link(ends: [(Body.One, Arm.Left), (Body.Two, Arm.Left)]),
              Link(ends: [(Body.One, Arm.Right), (Body.Two, Arm.Right)])], true)]
    ## List both two-hand holds, and whether each rests with follow turned away.
  TURNS = [0'turnsSimulation, 0.25'turnsSimulation, 0.5'turnsSimulation, 0.75'turnsSimulation,
           1'turnsSimulation]
    ## List turns each hold is settled at.
  FLOOR_CROSSINGS = 4
    ## Set floor of crossings settled holds show, so crossing law reads some: 8 on 2026-10-02.
    ##   Margin, not 8: engine is chaotic, and same walks built into another binary differ.
    ##     See `test_rigid.nim`, suite "Internal: Couple stand for sweep".
  TRIALS_JITTER = 1000  ## Count jittered copies of each knife-edge pose reader reads, seeded.
  JITTER = TOLERANCE_ABS / 10.0
    ## Bound how far jitter moves each point of knife-edge pose: tenth of tolerance.
    ##   So reader must not tell jittered pose from exact one, at any count of places.
  SEED_MEASURES = 375  ## Set seed of polylines measures are read over: issue that rules swan.
  SAMPLES_MEASURES = 1000  ## Count polylines each law of measures reads.
  FLAT = 1e-6
    ## Bound turns polyline in one plane may read: arc-sine's noise near its ends.
    ##   It reads at most 2e-8 over 2000 arcs, measured 2026-11-03.


func nearestOn(line: array[7, Vector], point: Vector): tuple[offset, z: float] =
  ## Measure how far `point` lies off polyline in plan, and how high polyline is there.
  ##   Rebuilt here rather than borrowed from reader, which keeps its own copy private.
  ##     Borrowing it would check reader against itself (Article II.9).
  result = (Inf, 0.0)  # No segment found yet, and every offset nearer than none.
  for i in 0..<6:
    let
      a = line[i]
      b = line[i+1]
      delta_x = b.x - a.x
      delta_y = b.y - a.y
      run = delta_x * delta_x + delta_y * delta_y
    if isNoughtSquare(run, 1.0):
      continue
    let
      u = clamp(((point.x - a.x) * delta_x + (point.y - a.y) * delta_y) / run, 0.0, 1.0)
      offset = sqrt((point.x - a.x - delta_x * u)^2 + (point.y - a.y - delta_y * u)^2)
    if offset < result.offset:
      result = (offset, a.z + (b.z - a.z) * u)



#[ Parallel Settling ]#

var  #  Hold mutable globals: thread takes one argument, so workers write into slots allotted here.
  SETTLES: seq[tuple[pair: int, band: Band, turn: TurnsSimulation]]
    ## List every couple to settle, set before any thread starts.
  SETTLE_NEXT: Atomic[int]  ## Mark next couple not yet taken.
  SETTLED_ARMS: seq[array[2, array[2, ArmPose]]]  ## Hold each couple's arms, at its own index.


proc settling(id: int) {.thread.} =
  ## Take couples until none is left, and give back arm poses alone.
  ##   Holds are constants, so each worker reads its own copy, and each couple
  ##       builds its own world.  Poses are plain numbers, each written to place
  ##       allotted before any thread starts.
  {.cast(gcsafe).}:
    while true:
      let i = SETTLE_NEXT.fetchAdd(1)
      if i >= SETTLES.len: return
      let
        task = SETTLES[i]
        links = PAIRS[task.pair][0]
        is_away = PAIRS[task.pair][1]
      var couple = build(
        HUMAN,
        turned(restStance(APART, is_away), Body.Two, task.turn),
        task.band,
        links,
        is_away = is_away,
      )
      couple.settle()
      for k in 0..<links.len: SETTLED_ARMS[i][k] = couple.poseLink(k).arms
      couple.free()


proc settleAll() =
  ## Settle both holds at every band and turn, on every core at once, once for every law.
  ##   Thirty couples settled one after another cost 8.1 s of suite's run.
  ##     Measured 2026-09-26 on four cores.
  if SETTLES.len > 0: return
  for pair in 0..<PAIRS.len:
    for band in Band:
      for turn in TURNS: SETTLES.add (pair, band, turn)
  SETTLED_ARMS = newSeq[array[2, array[2, ArmPose]]](SETTLES.len)
  SETTLE_NEXT.store(0)
  var workers = newSeq[Thread[int]](max(1, countProcessors()))
  for worker in 0..<workers.len: createThread(workers[worker], settling, worker)
  joinThreads(workers)



suite "Internal: Two hands":
  test "crossings are counted off drawn arms, not assumed":
    settleAll()
    var seen = 0
    for i in 0..<SETTLES.len:
      let
        arms: Arms = @[SETTLED_ARMS[i][0], SETTLED_ARMS[i][1]]
        first_line = polyline(arms, 0)
        second_line = polyline(arms, 1)
      for crossing in crossings(arms):
        inc seen
        let
          k = int(crossing.along)
          on = first_line[k] + (first_line[k+1] - first_line[k]) * (crossing.along - float(k))
          other = nearestOn(second_line, crossing.at)
        check crossing.at.x =~ on.x and crossing.at.y =~ on.y
        check isNought(other.offset, 1.0)
        check (crossing.over == 0) == (crossing.at.z >= other.z)
    checkpoint &"{seen} crossings read off two holds, three bands, five turns"
    check seen >= FLOOR_CROSSINGS


  test "crossing reader gives one answer at knife edge":
    #  Settle count of crossings in two shapes that broke it.
    #    Crossing at vertex of both polylines read once per adjacent segment pair: four for one.
    #    Arm lying along other in plan, then leaving to far side, read nought, one or two.
    #      Sign noise inside overlap gave that.
    #    Two poses differing by less than float carries read as four crossings and one (issue 88).
    #    Same count for exact figures and for thousand poses jittered by `JITTER`, below tolerance.
    #      Count in exact terms is one in both.
    func toArms(first, second: array[7, Vector]): Arms =
      ## Build two connections from their seven points each, join in middle.

      func pose(shoulder_point, elbow_point, wrist_point, join_point: Vector): ArmPose =
        ## Build arm pose from its four joints.
        ArmPose(shoulder: shoulder_point, elbow: elbow_point, wrist: wrist_point, join: join_point)

      @[
        [
          pose(first[0], first[1], first[2], first[3]),
          pose(first[6], first[5], first[4], first[3]),
        ],
        [
          pose(second[0], second[1], second[2], second[3]),
          pose(second[6], second[5], second[4], second[3]),
        ],
      ]
    let
      # Along x at y nought; vertex two at (0.4, 0).
      base: array[7, Vector] = [
        (0.0, 0.0, 1.0), (0.2, 0.0, 1.1), (0.4, 0.0, 1.2), (0.6, 0.0, 1.3),
        (0.8, 0.0, 1.3), (1.0, 0.0, 1.2), (1.2, 0.0, 1.1)
      ]
      # Up y at x 0.4; vertex three at (0.4, 0): crossing at vertex of both.
      at_vertex: array[7, Vector] = [
        (0.4, -0.6, 1.5), (0.4, -0.4, 1.5), (0.4, -0.2, 1.5),
        (0.4, 0.0, 1.5), (0.4, 0.2, 1.5), (0.4, 0.4, 1.5), (0.4, 0.6, 1.5)
      ]
      # In from below, along p for four vertices, out to above: one crossing.
      along_base: array[7, Vector] = [
        (0.05, -0.05, 1.5), (0.3, 0.0, 1.5), (0.5, 0.0, 1.5),
        (0.7, 0.0, 1.5), (0.9, 0.0, 1.5), (1.1, 0.1, 1.5), (1.3, 0.2, 1.5)
      ]
    var random = initRand(7)
    for (name, other) in [("at vertex", at_vertex), ("along", along_base)]:
      let exact = crossings(toArms(base, other)).len
      var counts: CountTable[int]
      for trial in 0..<TRIALS_JITTER:
        var
          base_jittered = base
          other_jittered = other
        for i in 0..6:
          base_jittered[i] = (
            base_jittered[i].x + random.rand(-JITTER..JITTER),
            base_jittered[i].y + random.rand(-JITTER..JITTER),
            base_jittered[i].z,
          )
          other_jittered[i] = (
            other_jittered[i].x + random.rand(-JITTER..JITTER),
            other_jittered[i].y + random.rand(-JITTER..JITTER),
            other_jittered[i].z,
          )
        counts.inc crossings(toArms(base_jittered, other_jittered)).len
      checkpoint &"{name}: exact {exact}, jittered {counts}"
      check exact == 1
      check counts.len == 1
      check counts.hasKey(exact)


  test "tightest joint is one nearest its edge, and discomfort is one there":
    #  Read off same poses: no joint of any held arm has less margin than joint `tightest` names.
    #    Joint at its edge reads discomfort of one.
    #    Poses are couples crossing law settles, and one single hold settled at rest.
    #    Every joint's margin is worked out here against rig's own range, as `joints` gives it.
    #      Left arm is read in mirror there, so one range serves both arms.
    #    Law is argument minimum itself.
    #      So reader that leaves out one end of each connection fails here.
    #    Law below holds reader fair to both arms.

    func marginsHeld(
      stance: array[Body, Stance], links: seq[Link], arms: Arms, tight: Tight
    ): tuple[least: float, named: Option[float]] =
      ## Find least margin of any joint of any held arm, and margin of joint `tight` names.
      ##   Give none for second where no held arm has that joint.
      result = (Inf, none(float))
      for i in 0..<links.len:
        for k in 0..1:
          let
            hand = links[i].ends[k]
            arm_joints = joints(stance[hand.body], hand.arm, arms[i][k])
          for dof in Dof:
            let joint_margin = margin(HUMAN.range[dof], arm_joints.reading(dof))
            result.least = min(result.least, joint_margin)
            if tight.at == some((dof: dof, whose: hand)): result.named = some(joint_margin)

    settleAll()
    let links = @[Link(ends: [(Body.One, Arm.Left), (Body.Two, Arm.Right)])]
    var couple = build(HUMAN, restStance(APART), Band.Torso, links)
    couple.settle()
    var poses = @[(stance: couple.stance, links: links, arms: @[couple.poseLink(0).arms])]
    couple.free()
    for i, task in SETTLES:
      # Stance each couple was built at, which settling keeps.
      poses.add (
        stance: turned(restStance(APART, PAIRS[task.pair][1]), Body.Two, task.turn),
        links: PAIRS[task.pair][0],
        arms: @[SETTLED_ARMS[i][0], SETTLED_ARMS[i][1]],
      )
    for (stance, pose_links, arms) in poses:
      let
        tight = tightest(HUMAN, stance, pose_links, arms)
        (least, named) = marginsHeld(stance, pose_links, arms, tight)
      check tight.room < Inf
      check tight.at.isSome
      check tight.discomfort >= 0.0 and tight.discomfort <= 1.0
      check named.get =~ tight.room
      check least =~ tight.room
    check discomfort(Tight(room: 0.0)) =~ 1.0
    check discomfort(Tight(room: 1.0)) =~ 0.0


  test "couple holding nothing reads no tightest joint, and room without bound":
    #  Hold that no held arm has joint, so reading names none.
    #    Its room is bound of empty set (`read.Tight`), so discomfort there is nought.
    let tight = tightest(HUMAN, restStance(APART), @[], @[])
    check tight.at.isNone
    check tight.room == Inf
    check tight.discomfort =~ 0.0


  test "pose and its mirror read same tightest joint, on mirrored arm":
    #  Read off pose and its reflection across couple's line.
    #    `tightest` gives same room and same freedom, of same body's other arm.
    #    Reflection turns plan's `x` over: centre `(x, y)` to `(-x, y)`, facing `f` to `PI - f`.
    #      Each point of each arm goes likewise, and each hand is other arm of its body.
    #      Read in body's own terms, both read same joints.
    #    One held arm's twist is swept past both ends of its range; rig's ends are asymmetric.
    #      Reader that judges one arm's twist against other's ends fails here.
    #      Reader that swapped left arm's ends fails too.

    func inMirror(stance: array[Body, Stance]): array[Body, Stance] =
      ## Mirror couple's stance across their line.
      for who in Body:
        result[who] = Stance(
          centre: (-stance[who].centre.x, stance[who].centre.y),
          facing: Radians(PI) - stance[who].facing,
        )

    func inMirror(point: Vector): Vector = (-point.x, point.y, point.z)
      ## Mirror world point across same line.

    func inMirror(pose: ArmPose): ArmPose =
      ## Mirror arm's four points across same line.
      ArmPose(
        shoulder: inMirror(pose.shoulder),
        elbow: inMirror(pose.elbow),
        wrist: inMirror(pose.wrist),
        join: inMirror(pose.join),
      )

    func otherArm(hand: Hand): Hand =
      ## Get same body's other arm, which mirror makes of it.
      (hand.body, armOther(hand.arm))

    let
      stance = restStance(APART)
      links = @[Link(ends: [(Body.One, Arm.Left), (Body.Two, Arm.Right)])]
      seen_links = @[Link(ends: [otherArm(links[0].ends[0]), otherArm(links[0].ends[1])])]
      upper_direction = unit((0.3, 0.4, -0.8)).get
    var swept = 0
    for degrees in countup(-106, 106, 2):
      let
        arms: Arms = @[[
          placed(HUMAN, stance[Body.One], Arm.Left, upper_direction,
                 Degrees(float(degrees)).toRadians, Radians(1.2), Radians(0.3), Radians(0.0)),
          placed(HUMAN, stance[Body.Two], Arm.Right, upper_direction, Radians(0.0), Radians(0.8),
                 Radians(0.2), Radians(0.0)),
        ]]
        seen: Arms = @[[inMirror(arms[0][0]), inMirror(arms[0][1])]]
        tight = tightest(HUMAN, stance, links, arms)
        seen_tight = tightest(HUMAN, inMirror(stance), seen_links, seen)
      checkpoint &"twist {degrees}: room {tight.room}, in mirror {seen_tight.room}"
      check seen_tight.room =~ tight.room
      check tight.at.isSome and seen_tight.at.isSome
      let (at, seen_at) = (tight.at.get, seen_tight.at.get)
      check seen_at.dof == at.dof
      check seen_at.whose == otherArm(at.whose)
      if at.dof == Dof.Twist and at.whose == links[0].ends[0]: inc swept
    check swept > 0



suite "Internal: How far one connection winds and runs":
  #  Hold each measure to what it claims, over seeded polylines of seven points, as connection is.
  #    Swan is one connection making hoop and other passing straight through it (issue 375).
  #    Reader tells which is which by how far each winds on itself (`vector.writhe`) and runs
  #        in plan (`vector.runInPlan`).
  test "polyline in one plane that crosses itself nowhere winds nowhere":
    #  Take arc of circle short of whole turn, in plane tilted at random: it crosses itself nowhere.
    var seeded = initRand(SEED_MEASURES)
    for _ in 0..<SAMPLES_MEASURES:
      let
        normal = unit((seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0))).get
        across = perpendicular(normal)
        along = cross(normal, across)
        centre: Vector = (seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0))
        radius = seeded.rand(0.1..1.0)
        start = seeded.rand(0.0 .. 2.0 * PI)
        span = seeded.rand(0.2 .. 1.8 * PI)
      var points: array[7, Vector]
      for k in 0..6:
        let angle = start + span * float(k) / 6.0
        points[k] = centre + across * (radius * cos(angle)) + along * (radius * sin(angle))
      checkpoint &"arc of {span} radians, radius {radius}: writhe {writhe(points)}"
      check abs(writhe(points)) < FLAT


  test "every polyline winds other way round in mirror, by as much":
    var seeded = initRand(SEED_MEASURES)
    for _ in 0..<SAMPLES_MEASURES:
      var points, seen: array[7, Vector]
      for k in 0..6:
        points[k] = (seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0))
        seen[k] = mirrored(points[k])
      checkpoint &"writhe {writhe(points)}, in mirror {writhe(seen)}"
      check writhe(seen) =~ -writhe(points)


  test "polyline runs one length in plan along straight line, and more off it":
    #  Hold that points in order along line between its ends, at any height, run it once.
    #    Points anywhere else run further, and never less.
    var seeded = initRand(SEED_MEASURES)
    for _ in 0..<SAMPLES_MEASURES:
      let
        first: Vector = (seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0))
        last: Vector = (seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0))
      var
        stops = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]
        straight, bent: array[7, Vector]
      for k in 1..5: stops[k] = seeded.rand(0.0..1.0)
      stops.sort()
      for k in 0..6:
        straight[k] = first + (last - first) * stops[k]
        straight[k].z = seeded.rand(-1.0..1.0)
        bent[k] = (if k in [0, 6]: straight[k]
                   else: (seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0), straight[k].z))
      checkpoint &"straight runs {runInPlan(straight)}, bent {runInPlan(bent)}"
      check runInPlan(straight).get =~ 1.0
      check isAtLeast(runInPlan(bent).get, 1.0)


  test "polyline whose ends stand one above other in plan runs no length there":
    #  Hold zero policy of run in plan (`vector.runInPlan`).
    #    Straight line in plan between ends is its unit.
    #      So ends within tolerance of one point in plan give none.
    #      Ends further apart give finite run.
    #    Mistake as found: `vector.runInPlan` divided by that line with no policy for nought.
    #      Its site was `simulation/vector.nim:254` of `802988393`.
    #      So ends one above other gave `inf` where polyline ran in plan, and `nan` where it stood.
    #      Either flowed into `walk.isSwanDrawn`, which read `inf` as hoop running further.
    #        It read `nan` as never.
    #    Domain: seeded polylines of seven points, last over first.
    #      Offset in plan is nought, half or twice tolerance at scale of body, any way round.
    #      Same polylines still in plan are read too.
    let edge = TOLERANCE_ABS * SCALE_BODY
    var seeded = initRand(SEED_MEASURES)
    for _ in 0..<SAMPLES_MEASURES:
      var points: array[7, Vector]
      for k in 0..5:
        points[k] = (seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0), seeded.rand(-1.0..1.0))
      let (bearing, height) = (seeded.rand(0.0 .. 2.0 * PI), seeded.rand(-1.0..1.0))
      for (offset, is_run) in [(0.0, false), (0.5 * edge, false), (2.0 * edge, true)]:
        points[6] =
          (points[0].x + offset * cos(bearing), points[0].y + offset * sin(bearing), height)
        let run = runInPlan(points)
        checkpoint &"ends {offset} apart in plan: run {run}"
        check run.isSome == is_run
        if run.isSome: check isAtLeast(run.get, 1.0) and run.get < Inf
      var still = points
      for k in 0..6: (still[k].x, still[k].y) = (points[0].x, points[0].y)
      check runInPlan(still).isNone
