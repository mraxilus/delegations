discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on -d:danger $options $file"
"""
## Hold rig built on engine to what tape and clinical tables say, and to geometry.
##
##   Every law here failed on tree before it passed on this one.
##     First caught rig laid flat on floor.
##       Trunk's turn was built from project's three axes in project's order.
##       Engine's basis puts body's forward on its negative z.
##       So both dancers lay down with shoulders at ankle height.
##   Second law is why engine's readings may be trusted at all.
##     Engine reports wrist's cone, and same angle is worked out from three drawn points.
##     They agree, so every other law may ask engine rather than measure pose again.
##     Law itself was wrong first time it ran, and rig was right.
##       `angleBetween` takes units, and raw vectors gave it constant eighty-nine degrees.
##   Where couple stand is read from `simulation/answers.json` (`simulation/answers.nim`).
##     It is not searched for here.
##     Suite took 545 s under testament; its twenty laws that search for nothing took 22.8 s.
##       Each was run alone, measured 2026-09-24 on four cores.
##     Answers change only when simulation does.
##     Every pose and walk law holds is still stood or walked live, at answered distance.
##       It is stood or walked with current code.
##     Answers are held to tree by their stamp.
##     They are held by walking them again too (suite "Internal: Answers").

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[atomics, cpuinfo, importutils, json, math, options, os, random, strformat, strutils,
          tables, typedthreads, unittest]

import ../simulation/[answers, body, hold, limb, read, rig, rigid, vector, walk]
from ../simulation/engine import nil
from ../simulation/plan import Path, STRIDE
from ../simulation/rigid {.all.} import ArmRig, asEngine, asWorldLength, EDGE_MEN_SEAM, edgeWall,
  Figure, inertiaUpper, RAISE, SEAM, SLOPE_SEAM
from ../simulation/shoulder import edge, edgeMen, GIVE_EDGE, Polar, SPAN_ADULTS, toPolar
from ../simulation/walk {.all.} import atSwan, CROSSINGS_SWAN, cut, isSwanDrawn
import ../src/dance_ontology/measure


type  #  Define what engine weighs, and what laws read of each walk and still stood live.
  Columns {.bycopy, header: "box3d/box3d.h", importc: "b3Matrix3".} = object
    ## Define engine's three by three matrix, column by column.
    cx, cy, cz: engine.Vector

  MassData {.bycopy, header: "box3d/box3d.h", importc: "b3MassData".} = object
    ## Define engine's weighing of one body: mass, its centre in body's own terms, inertia about
    ##     centre.
    mass: cfloat
    center: engine.Vector
    inertia: Columns

  Went = object  ## Define one walk walked live, reduced to numbers laws read of it.
    is_holding: bool  ## Tell whether hold stood at rest there.
    is_stopped: bool
    at: TurnsSimulation  ## Count turns reached when something gave.
    why: Stop
    moments: int
    deepest: Metres  ## Hold deepest any link sits in any body; below nought is inside.
    leap: float  ## Hold furthest any point of held arm moves between two moments.
    leap_at: TurnsSimulation  ## Hold turn where it does.
    peak: Radians  ## Hold furthest first connection's arms extend.
    at_end: int  ## Count arm-moments of first connection at their swing's end.

  Go = tuple[is_sweep: bool, index: int, is_positive: bool, apart: Metres]
    ## Define one walk to walk live: way of sweep of `SWEEPS`, or walk of `WALKS` from one
    ##     distance, from `apart`.
    ##   Plain numbers, so threads share nothing but this list.

  Seen = tuple[name: string, band: Band, links: seq[Link], went: Went]

  Crossed = tuple[is_holding: bool, crossings: int, past: seq[string]]
    ## Define one walk's crossings of seam at 270 by any arm between two moments.
    ##   Each that landed past edge by more than its give is named.

  Posed = tuple[key: string, is_holding: bool, discomfort: Discomfort, depth: Metres, pair: string,
                     apart, parted: Metres]
    ## Define one still of corpus stood live once, and every measure two laws read of it.

const  #  Set where couple stand, floors, bounds and counts laws read.
  APART = Metres(1.10)
    ## Set one distance laws below that do not care where couple stand use.
    ##   It is only place to build couple at.
  FLOOR_CROSSINGS = 48
    ## Set floor of crossings of seam at 270 law at seam reads, so it reads some.
    ##   In 50 walks of left to left above, 96 with wall on step and 109 with its slope, 2026-10-12.
    ##   Floor is half of fewer.
  FLOOR_STOPS = 4
    ## Set floor of stopped walks law on stops reads, so it reads some.
    ##   It read 10 on 2026-10-04, five ways each kept and walked live.
    ##   Margin, not 10: recording moves which ways stop.
  GIVE_REST = Metres(0.01)
    ## Bound metres shoulder may sit off tape at rest, girdle being on spring.
    ##   Measured 6.3 mm, pushed by its own arm resting against torso.
  HUNDREDTH = toRadians(0.01'deg)  ## Set step wall's edge is read at: hundredth of degree.
  GAP_LINKS = Metres(0.01)
    ## Allow metres two links of one arm may part past their radii.
    ##   Joint may part `PART`, and hand laid 30 mm off its wrist must fail.
  INERTIA_READ = 1e-4
    ## Bound share engine's weighing of link may differ from damper's.
    ##   Engine weighs in single precision, and differed by under 1e-7, measured 2026-10-11.
  SAME_SIDE = cos(toRadians(30'deg))
    ## Bound cosine between two lines that lie on one side of hand: within thirty degrees.
    ##   Other side is near half turn away.
  SAMPLES_DOOR = 1000  ## Count lengths door law crosses to engine and back, seeded.
  SAMPLES_HOOP = 200  ## Count ways round swan's reading law moves hoop's last shoulder, seeded.
  SLACK = toRadians(3'deg)
    ## Allow slack: engine's limits are solved, not clamped.
    ##   So joint may stand this far past its end for one step and come back.
  STEPS_WALKED = 15
    ## Count steps walk law walks to, each count in turn.
    ##   Ten to fourteen steps sum under bound each is asked as, 2026-12-08.
  STRIDES_WINDOW = int(round(MOST / STRIDE))
    ## Count strides swan's window law winds to, each count in turn: `MOST`.
  TRUNK_KEPT = 1e-4
    ## Bound metres trunk's capsule end may move off hip axis, or in height, as other dancer turns.
    ##   Waist is soft constraint: chest under hold read 9.7e-6 m off hip axis, 2026-09-12.
  TURN_MOVED = 0.05
    ## Set metres some end of turned dancer's arms must move in quarter turn: frozen drawing moves
    ##     none.
  TWINS_SWEPT = 1  ## Count pairs of `SWEEPS` that are each other's mirror twin: shake, and left
                   ##     to right as far.
  WEDGE_READ = 0.05
    ## Bound degrees wedge's width may read off `WEDGE_SEAM`: half of tenth that figure is given to.
  WEDGE_SEAM = 9.5
    ## Hold degrees of meridian wedge before seam at 270 spans.
    ##   There wall leans on arm inside shoulder's edge: cost `rigid.holdSwing` states, to tenth.
  WINDS_REST = [0'turnsSimulation, 0.1'turnsSimulation, 0.25'turnsSimulation, 0.5'turnsSimulation,
                1'turnsSimulation, 1.5'turnsSimulation, -0.5'turnsSimulation]
    ## List winds rest flag is read at: rest, quarter and inside it, whole turns, back past rest.
  WORST_SHOWN = 12  ## Count meridians off wall's climb that failure lists.
  WRIST_READ = Radians(0.01)
    ## Bound radians engine's reading of wrist may part from angle its three points make.
    ##   Margin, unmeasured: engine reads in single floats, far finer than this.
  YAW_SETTLED = Radians(1e-3)
    ## Bound radians chest settled with nothing pulling may yaw off hips: milliradian.
    ##   `rigid.settle` runs fixed count of steps, so chest nears square and stops short of it.
    ##   Worst read was 1.6e-4, measured 2026-12-11.


func asVector(vector: engine.Vector): Vector =
  ## Convert engine's vector to this project's, in same body's own terms.
  ##   Copy of `test_plan.asVector`, since each binary links engine alone and shares no module.
  (float(vector.x), float(vector.y), float(vector.z))

proc massOf(
  body: engine.BodyId
): MassData {.header: "box3d/box3d.h", importc: "b3Body_GetMassData".}
  ## Get engine's own weighing of body, over every shape on it.
  ##   Bound here and not in `simulation/engine`: only law below asks it, and model never does.


proc rest(band = Band.Torso, apart = APART): Couple =
  ## Build couple at rest at `band`, `apart` metres apart, and settle it.
  result = build(HUMAN, standFaceToFace(apart), band, SHAKE)
  result.settle()


var  #  Hold mutable state: answers are read on first law that wants them, then kept for rest.
  ANSWERS_GIVEN: Answers  ## Hold answers as kept, read on first law that wants them.
  IS_GIVEN_READ = false


proc answered(): Answers =
  ## Give every search's answer as kept (`simulation/answers.json`), read once.
  if not IS_GIVEN_READ:
    ANSWERS_GIVEN = parseFile(KEPT).to(Answers)  # Read here, since only laws read kept file whole.
    IS_GIVEN_READ = true
  ANSWERS_GIVEN

proc live(key: string, is_positive: bool): Went
  ## Walk sweep of `SWEEPS` live one way, from distance its kept answer chose.


proc standLive(question: StillAsked): tuple[is_holding: bool, couple: Couple, links: seq[Link]] =
  ## Stand couple live for still, at distance and way about kept answer gives, and hold stood.
  ##   Simulation answers mirror twin as other twin reflected (`walk.twinAnswering`).
  ##     So twin's answer is stood as other twin, which shows same holds, discomfort and heights.
  ##   Twin stood raw there may not hold, measured 2026-10-04.
  ##     Right to left at half, either way, stood 0.36 apart wound minus half, does not hold.
  ##     Its discomfort is 1.01, where left to right wound plus half is at ease.
  let
    where = answered().stillKept(question.key)
    twin = twinAnswering(question.links, question.turns, question.is_away)
    turns = (if twin.is_reflected: -where.turns else: where.turns)
    (is_holding, couple) = stood(HUMAN, Band.Crown, twin.links, turns, question.is_away,
                                 Body.Two, where.apart)
  (is_holding, couple, twin.links)


func asked(key: string): StillAsked =
  ## Find still of `STILLS` by its key.
  for question in STILLS:
    if question.key == key: return question
  raiseAssert "No still asked by that key; got `" & key & "`."


func carried(walk: Walk): TurnsSimulation =
  ## Measure how far this walk went, ranking one that never stopped over any that did (`Inf`).
  ##   Rank one with no rest under all, as bound of empty set (`-Inf`).
  if not walk.found_rest: TurnsSimulation(-Inf)
  elif walk.is_stopped: walk.at
  else: TurnsSimulation(Inf)


func carried(walk: Way | Walked | Went): TurnsSimulation =
  ## Measure how far kept walk went, counted as live one is.
  if not walk.is_holding: TurnsSimulation(-Inf)
  elif walk.is_stopped: walk.at
  else: TurnsSimulation(Inf)


func askedSweep(key: string): SweepAsked =
  ## Find sweep of `SWEEPS` by its key.
  for question in SWEEPS:
    if question.key == key: return question
  raiseAssert "No sweep asked by that key; got `" & key & "`."


proc crossedFrom(apart: Metres): Crossed {.gcsafe, nimcall.} =
  ## Walk left to left above from `apart`, positive way, as `walk.walkedRaw` walks it.
  ##   Read every arm, held or free, at each moment.
  ##     Read each crossing of seam at 270 from adults' side to men's since moment before.
  ##     Read each that came from within edge's give and lands past it.
  ##   Read here, not in walk: walk keeps no moment it stops at.
  {.cast(gcsafe).}:
    let
      question = askedSweep("left to left over crown")
      seam = SEAM
    var
      couple = build(HUMAN, restStance(apart), question.band, question.links)
      before: array[Body, array[Arm, Polar]]
      at = 0'turnsSimulation
    couple.settle()
    while true:
      # Read each arm's direction, and what judge says of moment.
      var now: array[Body, array[Arm, Polar]]
      for who in Body:
        for arm in Arm:
          let
            axes = couple.chestStance(who).toAxes
            pose = couple.armPoseNow(who, arm)
          now[who][arm] = toPolar(ownTerms(axes, arm, pose.elbow) -
              ownTerms(axes, arm, pose.shoulder))
      var why = couple.stoppedBy(0).why
      if why == Stop.None and couple.stoppedFree.isSome: why = Stop.Swing
      if at =~ 0'turnsSimulation:
        result.is_holding = why == Stop.None
        if not result.is_holding: break
      else:
        # Count crossings since moment before, by shorter way round; name each past give.
        for who in Body:
          for arm in Arm:
            let
              (was, got) = (before[who][arm], now[who][arm])
              turned = floorMod(got.φ - was.φ + Radians(PI), Radians(2.0 * PI)) - Radians(PI)
            if was.φ > seam or was.φ + turned <= seam: continue
            inc result.crossings
            let past = got.θ - edge(got.φ).θ
            if was.θ - edge(was.φ).θ <= GIVE_EDGE and past > GIVE_EDGE:
              result.past.add &"{float(apart):.2f} m, {who} {arm} at {float(at):.2f}: " &
                  &"{float(toDegrees(was.φ)):.1f} to {float(toDegrees(got.φ)):.1f}, " &
                  &"{float(toDegrees(past)):.1f} past"
      if why != Stop.None or isAtLeast(at, question.most): break
      before = now
      couple.turn(Body.Two, STEP, BEATS)
      at += STEP
    couple.free()



suite "Internal: Two dancers in rigid body engine":
  test "a length crosses to engine and back in single precision, and plain number crosses no door":
    #  Hold engine's two doors for length (`rigid.asEngine`, `rigid.asWorldLength`).
    #    Engine holds metres in single precision.
    #      So length written and read back is nearest single to it.
    #      Single read and written back is itself.
    #    Plain number names no unit, so door to engine refuses it at build time.
    check not compiles(asEngine(0.5)) and compiles(asEngine(Metres(0.5)))
    var random = initRand(43)
    for _ in 0..<SAMPLES_DOOR:
      let
        length = Metres(random.rand(-3.0..3.0))
        single = asEngine(length)
        back = asWorldLength(single)
      check float(back) == float(float32(float(length)))  # Exact: one rounding to single.
      check abs(back - length) <= Metres(abs(float(length)) / 2.0^24)  # Half unit of last place.
      check asEngine(back) == single  # Exact: single widened and narrowed again.


  test "each dancer stands where tape puts them":
    #  Hold dancer within `GIVE_REST`: shoulder girdle is on spring.
    #    At rest it sits 6.3 mm off tape, pushed by its own arm resting against torso.
    #    Tape is where shoulder hangs unloaded; centimetres would be shoulder placed wrong.
    let
      couple = rest()
      pose = couple.poseLink(0)
    for k in 0..1:
      let hand = couple.links[0].ends[k]
      check Metres(
        distance(pose.arms[k].shoulder, shoulder(HUMAN, couple.chestStance(hand.body), hand.arm)),
      ) < GIVE_REST
    check abs(Metres(pose.arms[0].shoulder.z) - HUMAN.shoulder_up) < GIVE_REST
    couple.free()


  test "shoulders yaw on hips no further than thorax turns, and rest square":
    #  Check chest, which shoulders hang from.
    #    With hold pulling it yields, sprung, and never past clinical thoracic rotation.
    #    With nothing pulling it sits square on hips.
    var couple = rest()
    for who in Body:
      let yaw = couple.chestStance(who).facing - couple.stance[who].facing
      check abs(yaw) <= toRadians(40'deg) + SLACK
    couple.turn(Body.Two, 0.5'turnsSimulation, 600)
    for who in Body:
      let yaw = couple.chestStance(who).facing - couple.stance[who].facing
      check abs(yaw) <= toRadians(40'deg) + SLACK
    couple.free()
    var free = build(HUMAN, standFaceToFace(APART), Band.Torso, @[])
    free.settle()
    for who in Body:
      check abs(free.chestStance(who).facing - free.stance[who].facing) < YAW_SETTLED
    free.free()


  test "engine's own reading of wrist is angle its three points make":
    for apart in [Metres(0.6), Metres(0.9), Metres(1.1)]:
      let
        couple = rest(apart = apart)
        pose = couple.poseLink(0)
      for k in 0..1:
        let
          arm = pose.arms[k]
          drawn = angleBetween(unit(arm.wrist - arm.elbow).get, unit(arm.join - arm.wrist).get)
        check abs(pose.wrist[k] - drawn) < WRIST_READ
      couple.free()


  test "hands that are joined stay joined":
    for band in Band:
      let
        couple = rest(band)
        pose = couple.poseLink(0)
      check pose.apart < PARTED
      check couple.stopLink(0) == Stop.None
      couple.free()


  test "no joint goes past what rig allows it, at rest or through quarter":
    #  Check while hold stands.
    #    Turn is forced on by quarters at 1.10 m.
    #    By half turn hands have parted by twenty centimetres.
    #      What wrist does then is no pose model reports.
    #      It was carried nine degrees past its cone there once shoulder girdle could give.
    #    Rest and first quarter, with wrists at twenty and twist at fifty, are what this holds.
    var checked = 0
    for band in Band:
      var couple = rest(band)
      for quarter in 0..3:
        let pose = couple.poseLink(0)
        if pose.apart < PARTED:
          inc checked
          for k in 0..1:
            let twist_range = twistRange(HUMAN, couple.links[0].ends[k].arm)
            check pose.twist[k] >= twist_range.lower - SLACK
            check pose.twist[k] <= twist_range.upper + SLACK
            check pose.bend[k] >= HUMAN.range[Dof.Bend].lower - SLACK
            check pose.bend[k] <= HUMAN.range[Dof.Bend].upper + SLACK
            check pose.wrist[k] <= HUMAN.range[Dof.Wrist].upper + SLACK
        couple.turn(Body.Two, 0.25'turnsSimulation, 600)
      couple.free()
    check checked >= 2 * 3


  test "couple are never offered place inside each other":
    #  Hold only thing fixed about where couple stand.
    #    Architect: stand for turn, hand height for turn, everything for turn.
    #      Nothing fixed but preventing collisions.
    #    So this is whole of what constrains standing, and if it does not hold nothing does.
    var count = 0
    for apart in stands(HUMAN):
      check apart >= touching(HUMAN) + CLEAR
      count += 1
    check count > 1


  test "no distance couple could stand at carries turn further than one they chose":
    #  Test standing, once chosen at rest: wherever joints were freest standing still.
    #    Couple walked straight out of it.
    #      Measured, chain over crown stood at 0.96 and turned 0.22.
    #      Standing at 0.36 turns 1.12.
    #      Room to move standing still is not what turning spends.
    #    Law is argument maximum itself, so search broken any way at all fails here.
    #      Best started at infinity, sign of step dropped, range stopping short.
    #      Rest that never held counted as carrying.
    #    Held to one step: stop is decided at moment something gives.
    #      Search counts distances carrying within one step as carrying as far.
    #      Nearest of them is kept (`chosen`).
    #      Exact, this law would fail from noise fix was for.
    #        One build carries one step more from one distance than another build does.
    #        Neither is wrong.
    #    Both sides are kept answers: search's choice, and walk from every distance.
    #      Each is answered by simulation at stamp suite "Internal: Answers" holds.
    #      Walk from every distance is in `simulation/answers.nim`.
    let sweep = answered().sweepKept("shake at torso")
    for (chose, every) in [(sweep.negative, "shake at torso, negative"),
                           (sweep.positive, "shake at torso, positive")]:
      check chose.is_holding
      let got = answered().walksKept(every)
      check got.len > 1
      for walk in got:
        check isAtLeast(chose.carried + STEP, walk.carried)


  test "turn couple are said to reach is turn some distance carries":
    #  Check `reaches`, which answers at first distance that carries turn, not at best of them.
    #    That is same answer for less work only while it looks at every distance before saying no.
    #    Walk that holds rest and never stops is turn running whole way.
    var found_any = false
    for walk in answered().walksKept("shake at torso, asked"):
      if walk.is_holding and not walk.is_stopped: found_any = true
    check found_any
    check answered().isReaching("shake asked")
    check not answered().isReaching("chain beyond")


  test "every walk that stops names what stopped it":
    #  Walk is marked stopped only where `stoppedBy` names stop (`walk.walked`).
    #    So page and report can say what ends each turn they show.
    #    Every way of every sweep is read as kept and as walked again live.
    #      Laws below walk those anyway, so this walks nothing of its own.
    #    Still that holds at no distance and in no plan is marked stopped (`seen.still`).
    #      It names no stop, and rig viewer says no pose holds there (`design/rig.nim`).
    #    No law stands such still: every still card Reference draws is modelled.
    #      See `suites/test_asks.nim`.
    var stops = 0
    let given = answered()
    for question in SWEEPS:
      let sweep = given.sweepKept(question.key)
      for (is_positive, kept) in [(true, sweep.positive), (false, sweep.negative)]:
        if not kept.is_holding: continue
        let went = live(question.key, is_positive)
        for (is_stopped, why) in [(kept.is_stopped, kept.why), (went.is_stopped, went.why)]:
          if not is_stopped: continue
          check why != Stop.None
          stops += 1
    check stops >= FLOOR_STOPS


  test "walk asked whole count of steps stops at last of them, cut there too":
    #  Check walk to `k` steps of turn, either way, holds rest and `k` moments past it.
    #    So does walk cut to `k` steps from longer one (`walk.cut`).
    #    Bound is reached within tolerance.
    #    Free couple, so nothing stops walk short of its bound.
    #    Red with bound read exactly, 2026-12-08.
    #      Ten steps of 0.02 sum to 0.19999999999999998, under 0.2.
    #      So walk asked 0.2 took eleventh step to 0.22, and so did its cut.
    for step in [STEP, -STEP]:
      let long = walkedRaw(HUMAN, Band.Torso, FREE, Body.Two, APART, float(STEPS_WALKED) * STEP,
                           step, false, Body.Two)
      check long.found_rest and not long.is_stopped
      for k in 1..STEPS_WALKED:
        let most = float(k) * STEP
        for (name, walk) in [
          ("walked", walkedRaw(HUMAN, Band.Torso, FREE, Body.Two, APART, most, step, false,
                               Body.Two)),
          ("cut", cut(long, most)),
        ]:
          checkpoint &"{name} to {most} turns, step {step}: {walk.moments.len - 1} steps"
          check not walk.is_stopped
          check walk.moments.len == k + 1


  test "wind one stride short of swan is within stride of it":
    #  Check swan's window holds wind one stride off swan (`walk.atSwan`).
    #    Plan strides at most one stride: path wound `n` strides, swan at `n + 1`.
    #    Red with window read exactly, 2026-12-08.
    #      Wind of ten strides of 0.02 sums under 0.2, so swan at 0.22 had no wind within stride.
    var path = Path(winds: @[0'turnsSimulation])
    for n in 1..STRIDES_WINDOW:
      path.winds.add path.winds[^1] + STRIDE
      let swan = some((straight: Arm.Left, turns: float(n + 1) * STRIDE))
      checkpoint &"{n} strides, wound {path.winds[^1]}, swan at {swan.get.turns}"
      let found = path.atSwan(swan)
      check found.isSome and float(found.get) == float(path.winds[^1])  # Exact: wind itself.


  test "a hoop whose shoulders stand one above other in plan draws no swan":
    #  Hold swan's reading where hoop runs no length in plan (`walk.isSwanDrawn`).
    #    Straight pole is crossed three times by hoop that winds more, so hoop's run alone decides.
    #    Hoop's shoulders within tolerance of one point in plan give no run, so no swan is drawn.
    #    Twice tolerance apart give run past pole's, so swan is drawn.
    #    Domain: hoop's last shoulder off its first in plan by nought, half and twice tolerance.
    #      Tolerance is at scale of body, any way round; seeded.
    func toArms(points: array[7, Vector]): array[2, ArmPose] =
      ## Split polyline of one connection into its two arms, joined at its middle point.
      [ArmPose(shoulder: points[0], elbow: points[1], wrist: points[2], join: points[3]),
       ArmPose(shoulder: points[6], elbow: points[5], wrist: points[4], join: points[3])]

    let
      edge = TOLERANCE_ABS * SCALE_BODY
      links = @[Link(ends: [(Body.One, Arm.Left), (Body.Two, Arm.Right)]),
                Link(ends: [(Body.One, Arm.Right), (Body.Two, Arm.Left)])]
    var
      seeded = initRand(29)
      pole: array[7, Vector]
    for k in 0..6: pole[k] = (-1.0 + float(k) / 3.0, 0.0, 0.0)
    for _ in 0..<SAMPLES_HOOP:
      let bearing = seeded.rand(0.0 .. 2.0 * PI)
      for (offset, is_drawn) in [(0.0, false), (0.5, false), (2.0, true)]:
        let
          (x, y) = (offset * edge * cos(bearing), -0.5 + offset * edge * sin(bearing))
          hoop: array[7, Vector] = [
            (0.0, -0.5, -0.3), (-0.5, 0.5, 0.2), (0.1, -0.5, -0.2), (0.5, 0.5, 0.2),
            (1.5, 0.5, 0.1), (1.5, -0.5, -0.1), (x, y, 0.3)
          ]
          arms: Arms = @[pole.toArms, hoop.toArms]
        checkpoint &"hoop's shoulders {offset} tolerance apart in plan, bearing {bearing}"
        check crossings(arms).len == CROSSINGS_SWAN
        check isSwanDrawn(arms, links, Arm.Left) == is_drawn


  test "at rest every joint is free to move either way":
    #  Check `freedom`, which `roomAt` reads with: it counts both ends of range.
    #    `margin` counts stop with no ease as costing nothing to lean on.
    #      On it, straight elbow reads perfectly comfortable.
    #      Every moment page draws then reports room it does not have.
    let sweep = answered().sweepKept("shake at torso")
    for way in [sweep.negative, sweep.positive]:
      let couple = rest(Band.Torso, way.apart)
      check roomAt(couple, couple.poseLink(0), 0) > 0.0
      couple.free()


  test "left arm's room is right arm's mirrored, eases carried with their ends":
    #  Check judge's room on rig whose two twist eases differ: left arm mirrors right arm's joint.
    #    Its ends swap and turn sign, and each ease goes with its end (`rigid.twistRange`).
    #    Human's twist eases are equal, so only rig that parts them reads ease left behind.
    #    Equal to last bit: mirrored ends and eases run same operations on same magnitudes.
    #    Red with `roomAt`'s own copy of swap, found 2026-12-11.
    #      That copy swapped left arm's ends, and left each ease where rig names it.
    const floor_eased = 8  # Count samples of 41 whose twist sits in ease: 10, computed 2026-12-11.
    var rig = HUMAN
    rig.range[Dof.Twist].ease_lower = toRadians(10'deg)
    rig.range[Dof.Twist].ease_upper = toRadians(30'deg)
    # Hold bend and wrist freer than any twist in ease, so room reads twist.
    #   Chain's two connections are each other's mirror: left to right, and right to left.
    let
      couple = build(rig, standFaceToFace(APART), Band.Torso, CHAIN_CROSS_NAME)
      twist_range = rig.range[Dof.Twist]
      bend = Radians(float(rig.range[Dof.Bend].lower + rig.range[Dof.Bend].upper) / 2.0)
    var checked = 0
    for step in 0..40:
      let
        twist = Radians(float(twist_range.lower) +
            float(twist_range.upper - twist_range.lower) * float(step) / 40.0)
        (right, left) = (
          Pose(twist: [twist, Radians(0.0)], bend: [bend, bend]),
          Pose(twist: [-twist, Radians(0.0)], bend: [bend, bend]),
        )
      checkpoint &"twist `{float(toDegrees(twist)):.1f}` degrees"
      check roomAt(couple, left, 0) == roomAt(couple, right, 1)  # Exact: mirror reads same numbers.
      if roomAt(couple, right, 1) < 1.0: inc checked
    couple.free()
    check checked >= floor_eased


  test "no arm swings past what rig allows while hold still stands":
    #  Read what engine lacks: it holds elbow, wrist and twist.
    #    Extension and adduction across body it was never given.
    #      Rig states them as two ranges of their own, and engine offers one cone.
    #      So nothing holds them but this reading.
    #    Asking only once hands had parted meant nothing held them at all.
    #      Follow could turn two whole turns and more with their arm wrapped away behind them.
    #      Sweep called it free.
    #    `GIVE` is what arm resting against its end may sink by, and is claim in its own right.
    #      Torque holding arm back has to be stiff enough that pressed arm stays within it.
    #      Slackening this figure to make suite pass would be weakening test.
    #      It is here because model now says arm may lean on its end.
    #      It still fails outright if that lean is not held.
    let sweep = swept(HUMAN, Band.Torso, SHAKE, most = 1.5'turnsSimulation, apart = APART)
    check sweep.found_rest
    for walk in [sweep.positive, sweep.negative]:
      for moment in walk.moments:
        for k in 0..1:
          let
            hand = SHAKE[0].ends[k]
            joint_angles = joints(moment.stance[hand.body], hand.arm, moment.arms[0][k])
          check margin(HUMAN.range[Dof.Extend], joint_angles.extend) >= -GIVE
          check margin(HUMAN.range[Dof.Across], joint_angles.across) >= -GIVE


  test "every capsule page draws is one engine was given":
    #  Hold page to engine: page is debug view, so its honesty rests on this.
    #    List it draws from is list handed to engine.
    #      It is recorded as it was handed over, rather than worked out again afterwards.
    #    `build` makes two trunks of four capsules and one face, and four shoulders of one.
    #    It makes four arms too, each of upper arm, forearm and hand of three.
    let couple = rest()
    check couple.shapes.len == 2 * (4 + 1) + 4 + 4 * (2 + 3)
    var trunks, faces, girdles, limbs = 0
    for shape in couple.shapes:
      check shape.radius > Metres(0.0)
      case shape.mark
      of Mark.Trunk: trunks += 1
      of Mark.Face: faces += 1
      of Mark.Girdle: girdles += 1
      else: limbs += 1
    check trunks == 8
    check faces == 2
    check girdles == 4
    check limbs == 20
    couple.free()


  test "wall of shoulder's edge weighs upper arm as engine does":
    #  Check wall's damper, critical on upper arm's inertia about shoulder (`rigid.holdSwing`).
    #    It is reckoned from capsule `buildLimb` builds (`inertiaUpper`), and never asked of engine.
    #    Link built otherwise leaves damper reckoned on arm engine does not have.
    #      Then arm crossing seam at 270 is under-damped.
    #    Engine weighs each link about its own centre.
    #      Carried to shoulder, across link's length, it is damper's figure.
    #    Red with damper's figure taken about link's centre, not carried to shoulder.
    let couple = rest()
    var uppers = 0
    for shape in couple.shapes:
      if shape.mark != Mark.Upper: continue
      let
        weighed = massOf(shape.body)
        centre = asVector(weighed.center)
      for across in [float(weighed.inertia.cx.x) + float(weighed.mass) * (centre.y^2 + centre.z^2),
                     float(weighed.inertia.cy.y) + float(weighed.mass) * (centre.x^2 + centre.z^2)]:
        checkpoint &"engine {across}, damper {inertiaUpper(HUMAN)}"
        check abs(across - inertiaUpper(HUMAN)) <= INERTIA_READ * inertiaUpper(HUMAN)
      uppers += 1
    check uppers == 4
    couple.free()


  test "no arm carried across seam at 270 lands past edge's give":
    #  Check crossings of seam: shoulder's edge steps down 8.6 degrees at 270 of meridian.
    #    It steps from adults' to men's, where adults stop deciding (`shoulder.SPAN_ADULTS`).
    #    Arm under adults' edge that crosses there lies past men's.
    #      Wall holds it to men's edge before it crosses.
    #      So crossing lands within give and stops no walk.
    #    Found 2026-10-11: left to left above from 0.46 m stopped at 0.38 of turn.
    #      Follow's left arm went from 269.1 to 270.0 degrees of meridian between two moments.
    #      It lay 6.9 degrees past men's edge (`rigid.holdSwing`, its cost).
    #    Domain: each arm, held or free, of that way and hold, from each distance couple stand at.
    #      Read each moment to next: 109 crossings in 50 walks, 2026-10-12.
    #    Red with wall on shoulder's edge as it steps.
    #      Then 4 crossings landed 2.7 to 7.9 degrees past men's edge, each stopping its walk.
    var aparts: seq[Metres]
    for apart in stands(HUMAN): aparts.add apart
    var
      (walks, crossings) = (0, 0)
      past: seq[string]
    for got in onEveryCore(aparts, crossedFrom):
      if not got.is_holding: continue
      inc walks
      crossings += got.crossings
      past.add got.past
    let past_all = past.join("; ")
    checkpoint &"`{crossings}` crossings in `{walks}` walks; past give: {past_all}"
    check crossings >= FLOOR_CROSSINGS
    check past.len == 0


  test "wall's edge is shoulder's but on wedge before seam at 270, climbing from men's at slope":
    #  Keep wall's edge within shoulder's: wall holds arm to its own edge (`rigid.edgeWall`).
    #    Judge holds arm to shoulder's edge.
    #    So arm wall holds within give of its edge lies within give of shoulder's.
    #    At 270 shoulder's edge steps 8.6 degrees, adults' to men's.
    #      Wall's edge climbs back from men's there at `SLOPE_SEAM`.
    #      So arm carried across seam meets no step.
    #    Cost wall states is held too (`rigid.holdSwing`).
    #      Wall's edge lies inside shoulder's on one wedge before seam alone, `WEDGE_SEAM` wide.
    #      It climbs at its slope all across it.
    #      Wall flat from men's edge at seam fails here, measured 2026-10-12.
    #      So does wall climbing at 0.8 or 1.9.
    #    Read every hundredth of degree of meridian, and either side of seam.
    #      Seam is read from `HUNDREDTH` down to millionth of it, where shoulder's edge steps.
    let seam = SEAM
    var
      meridian = Radians(0.0)
      first = seam
        #  Track meridian furthest back from seam where wall's edge lies inside shoulder's.
      off, gaps: seq[string]
    while meridian < Radians(2.0 * PI):
      let (wall, shoulder) = (edgeWall(meridian), edge(meridian).θ)
      check wall <= shoulder
      if wall < shoulder:
        first = min(first, meridian)
        let climbed = edgeMen(seam) + SLOPE_SEAM * (seam - meridian)
        if meridian > seam or not (wall =~ climbed):
          off.add &"{float(toDegrees(meridian)):.2f}"
      elif first < meridian and meridian < seam:
        gaps.add &"{float(toDegrees(meridian)):.2f}"
      meridian = meridian + HUNDREDTH
    let
      wide = float(toDegrees(seam - first))
      astray = off & gaps
      astray_first = astray[0..<min(astray.len, WORST_SHOWN)].join(" ")
    checkpoint &"Wedge `{wide:.2f}` degrees wide, off its climb at `{off.len}` meridians, and " &
        &"broken at `{gaps.len}`: {astray_first}"
    check off.len == 0
    check gaps.len == 0
    check abs(wide - WEDGE_SEAM) <= WEDGE_READ
    var near = float(HUNDREDTH)
    while near > float(HUNDREDTH) * 1e-6:
      let (before, after) = (edgeWall(seam - Radians(near)), edgeWall(seam + Radians(near)))
      checkpoint &"`{float(toDegrees(Radians(near)))}` degrees either side: " &
          &"`{float(toDegrees(before))}` and `{float(toDegrees(after))}`; shoulder's " &
          &"`{float(toDegrees(edge(seam - Radians(near)).θ))}` before"
      check float(abs(before - after)) <= SLOPE_SEAM * 2.0 * near
      near /= 10.0


  test "men's edge at seam read at build time is one run time reads":
    #  Hold bits of `rigid.EDGE_MEN_SEAM` to bits run time's `cos` and `sin` read.
    #    Compiler's `cos` and `sin` work out that constant.
    #    Wall's edge, and so every recording, holds bit for bit only where they agree.
    #    Bits, not tolerance, since tolerance would pass edge that moves recordings.
    let seam = SPAN_ADULTS.upper.toRadians
    check cast[uint64](float(SEAM)) == cast[uint64](float(seam))
    check cast[uint64](float(EDGE_MEN_SEAM)) == cast[uint64](float(edgeMen(seam)))


  test "arm's three links run end to end":
    #  Hold links joined: drawing that lets links drift apart draws arm nobody has.
    #    Far end of one link and near end of next are same joint.
    #      So they meet within what solver lets joint separate.
    #    Hand is read along its middle capsule (`rigid.handCapsules`).
    #    Each capsule is set in from its joints by its own radius.
    #      So two that meet at one joint end their two radii apart.
    #      Forearm and hand end 60 mm apart, where elbow's two ends are 90.
    #      One bound of 100 mm for both passed hand laid 30 mm off its wrist, measured 2026-10-09.
    let couple = rest()
    for who in Body:
      for arm in Arm:
        var
          run: seq[tuple[a, z: Vector, radius: Metres]]
          hand: seq[tuple[a, z: Vector, radius: Metres]]
        for shape in couple.shapes:
          if shape.who != who or shape.arm != arm: continue
          let (a, z) = couple.ends(shape)
          if shape.mark in {Mark.Upper, Mark.Fore}: run.add (a, z, shape.radius)
          elif shape.part.isSome: hand.add (a, z, shape.radius)
          if shape.part == some(PartHand(PartArm.HandMiddle)): run.add (a, z, shape.radius)
        check hand.len == 3
        check run.len == 3
        for i in 0 ..< run.len - 1:
          check Metres(distance(run[i].z, run[i+1].a)) <
              run[i].radius + run[i+1].radius + GAP_LINKS
    couple.free()


  test "capsules move where couple move":
    #  Guard against drawing frozen at rest: ends are asked of engine each moment.
    #    So turning one dancer has to move their arms and leave other's trunk alone.
    var couple = rest()
    let before = couple.ends(couple.shapes[0])
    var arms_before: seq[tuple[a, z: Vector]]
    for shape in couple.shapes:
      if shape.mark != Mark.Trunk and shape.who == Body.Two: arms_before.add couple.ends(shape)
    couple.turn(Body.Two, 0.25'turnsSimulation, 600)
    var arms_after: seq[tuple[a, z: Vector]]
    for shape in couple.shapes:
      if shape.mark != Mark.Trunk and shape.who == Body.Two: arms_after.add couple.ends(shape)
    var moved = 0.0
    for i in 0..<arms_before.len:
      moved = max(moved, distance(arms_before[i].a, arms_after[i].a))
    check moved > TURN_MOVED
    #  Let other dancer's trunk yaw on hips as hold pulls, and nothing else.
    #    Each capsule end keeps its distance from hip axis and its height.
    #    That still catches drawing frozen, and catches trunk carried off or tilted.
    #      Law "stays put" caught those too, and yaw does not break them.
    #    To tenth of millimetre, not micron: waist is soft constraint.
    #      Chest under hold measured ten microns off hip axis (9.7e-6 m, 2026-09-12).
    let
      hip = couple.stance[Body.One].toAxes.origin
      after = couple.ends(couple.shapes[0]).a
      radius_was = sqrt((before.a.x - hip.x)^2 + (before.a.y - hip.y)^2)
      radius_now = sqrt((after.x - hip.x)^2 + (after.y - hip.y)^2)
    check abs(radius_was - radius_now) < TRUNK_KEPT
    check abs(before.a.z - after.z) < TRUNK_KEPT
    couple.free()


  test "rig is same seen in mirror":
    #  Hold that lead's left to follow's left, reflected, is lead's right to follow's right.
    #    Turning one way reflects to turning other.
    #    Anything applied per arm in body's mirrored terms says if it is vector or pseudovector.
    #      Torque is pseudovector.
    #      Mirroring it as vector turned left arm's own correction into shove further out.
    #    Where couple stand each way is search's answer, kept.
    #      How far each walk goes from there, and what stops it, is walked live (`live`).
    #    Simulation answers R-r as L-l reflected (`walk.twinAnswering`), so R-r is asked raw.
    #      Its search and its walks are engine's own, as they were before twins.
    let
      left_to_left = answered().sweepKept("left to left at torso")
      right_to_right = answered().sweepKept("right to right at torso")
      left_to_left_positive = live("left to left at torso", true)
      left_to_left_negative = live("left to left at torso", false)
      right_to_right_positive = live("right to right at torso", true)
      right_to_right_negative = live("right to right at torso", false)
    # Compare per way: standing distance is chosen per way, so it is compared per way.
    #   Every other figure here is compared so too.
    #   `Swept.apart` is whichever way went furthest.
    #     When both run free they are equal, and it takes positive way for both.
    #     Mirror does not equate those, since positive way of one is negative way of other.
    #   Comparing it passed only while ways were not equal.
    #   Within one step of search grid, not exact.
    #   Chest is dynamic, and its yaw mirrors to two ten-thousandths of degree at rest.
    #     It mirrors to six thousandths at 0.60 metres.
    #     At 0.40 it sits four centimetres from contact.
    #     There engine's iteration order, which differs between mirror-image holds, is amplified.
    #       It reaches six tenths of degree.
    #   Of two distances carrying equally far, one is taken for one hold and other for its mirror.
    #   Turn reached and what stopped it are still held exact below.
    #     That is what caught torque mirrored as vector.
    #   Way that stood nowhere reads as not stopped at no turn, which matches its mirror by nothing.
    #     So every way must stand.
    for went in [left_to_left_positive, left_to_left_negative, right_to_right_positive,
                 right_to_right_negative]:
      check went.is_holding
    let
      positive_apart = abs(left_to_left.positive.apart - right_to_right.negative.apart)
      negative_apart = abs(left_to_left.negative.apart - right_to_right.positive.apart)
    check isAtLeast(float(SEEK), float(positive_apart))
    check isAtLeast(float(SEEK), float(negative_apart))
    check left_to_left_positive.is_stopped == right_to_right_negative.is_stopped
    check left_to_left_negative.is_stopped == right_to_right_positive.is_stopped
    # Turn reached within one step, not exact, since bodies became solid.
    #   Contact is where stop is decided now, and engine's contact is not mirror symmetric to step.
    #   Mirror-image holds stop one step apart from same distance, 0.02, measured 2026-09-13.
    #   What stopped them is still exact.
    check isAtLeast(STEP, abs(left_to_left_positive.at - right_to_right_negative.at))
    check isAtLeast(STEP, abs(left_to_left_negative.at - right_to_right_positive.at))
    check left_to_left_positive.why == right_to_right_negative.why
    check left_to_left_negative.why == right_to_right_positive.why


  test "mirror twin's hands are question's, capsule by capsule":
    #  Hold where twin answered in mirror (`walk.walked`) lays each side capsule of each hand.
    #    It lays each on side of hand where question walked raw lays it (`walk.walkedRaw`).
    #    Mirror keeps order of capsules across hand, since hand's own terms are mirrored with it.
    #    Read as side of middle capsule, since engine is not exact in mirror.
    #      At rest, twin's wrist stands 34 mm from question's.
    #    Red with order turned about: each side capsule on other side, measured 2026-10-09.
    let
      twin = walked(HUMAN, Band.Torso, RIGHT_TO_RIGHT, Body.Two, APART, STEP, STEP, false, Body.Two)
      raw = walkedRaw(HUMAN, Band.Torso, RIGHT_TO_RIGHT, Body.Two, APART, STEP, STEP, false,
                      Body.Two)
    check twinAnswering(RIGHT_TO_RIGHT, STEP, false).is_reflected
    for e in 0..1:
      let (seen, own) = (twin.moments[0].hands[0][e], raw.moments[0].hands[0][e])
      for part in [PartArm.HandThumb, PartArm.HandLittle]:
        let
          middle = PartArm.HandMiddle
          alike =
            dot(unit(seen[part].a - seen[middle].a).get, unit(own[part].a - own[middle].a).get)
        checkpoint "end " & $e & ", capsule " & $part & ": cosine " & $alike
        check alike > SAME_SIDE


  test "walk keeps capsules of trunks and girdles only where it is asked":
    #  Hold search off work for nobody (VII.3): only law of depth reads these capsules.
    let
      bare = walkedRaw(HUMAN, Band.Torso, RIGHT_TO_RIGHT, Body.Two, APART, STEP, STEP,
                       is_away = false, head = Body.Two)
      kept = walkedRaw(HUMAN, Band.Torso, RIGHT_TO_RIGHT, Body.Two, APART, STEP, STEP,
                       is_away = false, head = Body.Two, should_keep_capsules = true)
    for who in Body:
      check bare.moments[0].trunks[who].len == 0
      check kept.moments[0].trunks[who].len == trunkCapsules(HUMAN).len
      check kept.moments[0].girdles[who][Arm.Left].radius > Metres(0.0)


  test "kept sweep of mirror twin is its other twin's, ways swapped":
    #  Hold that simulation answers hold with lead's right first as its mirror twin reflected.
    #    Way that turns positive is twin's that turns negative (`walk.twinAnswering`).
    #    Distance, turn reached and what stopped it are twin's own, to last bit.
    #    Pair is one engine does not mirror exactly.
    #      In `9bbf656:design/turns.json`, shake walked raw reaches 1.36 turns one way.
    #      Left to right reaches 1.34 other way.
    #      So law fails where twin is answered raw, as it was before twins.
    var pairs = 0
    let given = answered()
    for question in SWEEPS:
      let twin = twinAnswering(question.links, 1'turnsSimulation, false)
      if question.is_raw or not twin.is_reflected: continue
      for other in SWEEPS:
        # Exact: one ask, as `SWEEPS` spells it.
        if other.band != question.band or float(other.most) != float(question.most) or
            other.links.len != twin.links.len: continue
        var is_same = true
        for k in 0..<other.links.len:
          is_same = is_same and other.links[k].ends == twin.links[k].ends
        if not is_same: continue
        inc pairs
        let (asked, mirror) = (given.sweepKept(question.key), given.sweepKept(other.key))
        for (way, image) in [(asked.positive, mirror.negative), (asked.negative, mirror.positive)]:
          check way.is_holding == image.is_holding
          check float(way.apart) == float(image.apart)  # Exact: twin reflected, to last bit.
          check way.is_stopped == image.is_stopped
          check float(way.at) == float(image.at)  # Exact: twin reflected, to last bit.
          check way.why == image.why
    check pairs == TWINS_SWEPT


  test "held above, nothing stops single hold turning":
    #  Answer Architect, who dances it: above is level that blocks by twist alone.
    #    Floor's own table says no block either way for either single hold there.
    #    Arms are clear of both bodies and swing is nowhere near its ends.
    #      So this is what rig should say without being told.
    #    Red before crown's own rule was put back.
    #      Joined hands over crown go over turning dancer's head, not between two bodies.
    #      Pulled to midpoint, both dancers reach across themselves and spend their adduction.
    #      Hold then blocks at 0.28 of turn.
    #    Whole turn, not turn and half.
    #      Cross-name hold, bodies solid, winds follow's shoulder to its end at 1.20 to 1.30 turns.
    #      That holds turning one way from every distance, which is twist alone and past every card.
    #      Turn and half was free only with arm through head.
    #      Architect's to say whether that wind is real.
    #    And no held arm is carried to its swing's end on way there.
    #      Architect watched viewer at 0.68 of cross-name turn.
    #        Nobody lets arm wrap behind own head so.
    #      Held arm sat forty five degrees behind frontal plane, swing's end, for six arm-moments.
    #        It sat in its ease for fifty five, where going over top costs nothing.
    #      Engine's limits are walls, and nothing preferred middle of range.
    for key in ["left to left over crown", "left to right over crown"]:
      let (positive, negative) = (live(key, true), live(key, false))
      check positive.is_holding or negative.is_holding
      check not positive.is_stopped
      check not negative.is_stopped
      let
        peak = max(positive.peak, negative.peak)
        at_end = positive.at_end + negative.at_end
      echo &"    {key}: extension peaks {float(toDegrees(peak)):.1f} degrees, " &
          &"{at_end} arm-moments at swing's end"
      check at_end == 0



#[ Sweep Stances ]#

suite "Internal: Couple stand for sweep":
  #  Check where couple stand for sweep, chosen from every distance walked.
  #    Choice reads what each carried and how its arms moved.
  #    Both are chaotic: two walks differing in last bit answer differently.
  #      Same source built by another compiler differs in last bits.
  #    Choice has to stand still under that.
  func toCarries(rows: openArray[(float, TurnsSimulation, bool, float)]): seq[Carry] =
    ## Read walked distances as recorded below, each length as figure in metres.
    for (apart, got, is_free, leap) in rows: result.add (Metres(apart), got, is_free, Metres(leap))


  #  Record same-name single hold at torso, walked 0.8 of turn, measured 2026-09-18.
  #    It records distances carrying most and their largest leaps.
  #    L-l turning follow's positive way and R-r follow's negative are one hold seen in mirror.
  #    Nearer distances carry 0.46 at most, and 0.52 on carries 0.66.
  const
    left_to_left_positive = toCarries(
      [
        (0.44, 0.72'turnsSimulation, false, 0.125), (0.46, 0.72'turnsSimulation, false, 0.171),
        (0.48, 0.72'turnsSimulation, false, 0.126), (0.50, 0.68'turnsSimulation, false, 0.121)]
    )
    right_to_right_negative = toCarries(
      [
        (0.44, 0.72'turnsSimulation, false, 0.135), (0.46, 0.72'turnsSimulation, false, 0.174),
        (0.48, 0.72'turnsSimulation, false, 0.106), (0.50, 0.72'turnsSimulation, false, 0.121)]
    )
    #  Record same walks from same source, built into another binary.
    #    Leaps differ by up to thirty five per cent, and at 0.50 L-l carries 0.68 either way.
    left_to_left_positive_else = toCarries(
      [
        (0.44, 0.72'turnsSimulation, false, 0.114), (0.46, 0.72'turnsSimulation, false, 0.169),
        (0.48, 0.72'turnsSimulation, false, 0.133), (0.50, 0.68'turnsSimulation, false, 0.163)]
    )
    right_to_right_negative_else = toCarries(
      [
        (0.44, 0.72'turnsSimulation, false, 0.116), (0.46, 0.72'turnsSimulation, false, 0.155),
        (0.48, 0.72'turnsSimulation, false, 0.124), (0.50, 0.68'turnsSimulation, false, 0.159)]
    )
    #  Record same hold at neck, walked whole sweep.
    #    L-l carries 1.00 from 0.42 and 0.98 from 0.38, and R-r 0.98 from both.
    #    That is one step, which is how exactly stop is decided.
    left_to_left_high = toCarries(
      [
        (0.36, 0.22'turnsSimulation, false, 0.045), (0.38, 0.98'turnsSimulation, false, 0.093),
        (0.40, 0.96'turnsSimulation, false, 0.100), (0.42, 1.00'turnsSimulation, false, 0.099),
        (0.44, 0.82'turnsSimulation, false, 0.114), (0.46, 0.96'turnsSimulation, false, 0.104)]
    )
    right_to_right_high = toCarries(
      [
        (0.36, 0.22'turnsSimulation, false, 0.046), (0.38, 0.98'turnsSimulation, false, 0.099),
        (0.40, 0.96'turnsSimulation, false, 0.097), (0.42, 0.98'turnsSimulation, false, 0.100),
        (0.44, 0.82'turnsSimulation, false, 0.109), (0.46, 0.98'turnsSimulation, false, 0.104)]
    )
    #  Record same hold over crown, running free from first distance.
    #    Chest to chest, joined hands are pinned between torsos and pop up, 189 mm in one moment.
    #    From 0.42 on, arms move under 90 mm.
    left_to_left_above = toCarries(
      [
        (0.36, MOST, true, 0.189), (0.38, MOST, true, 0.155), (0.40, MOST, true, 0.131),
        (0.42, MOST, true, 0.086), (0.44, MOST, true, 0.077), (0.46, MOST, true, 0.084)]
    )

  func standAt(walks: openArray[Carry]): Metres = walks[chosen(walks).get].apart
    ## Read distance kept walks chose.


  test "stance chosen is same seen in mirror and built by another compiler":
    #  Fail where five millimetres chose between equal 0.44 and 0.48 for R-r, leaps 135 and 106.
    #    It held that choice for L-l, leaps 125 and 126.
    #    So stances stood two steps apart for one hold in mirror.
    #    So `rig is same seen in mirror` failed on this tree and not on last, rig unchanged.
    for (walks_a, walks_b) in [
      (left_to_left_positive, right_to_right_negative),
      (left_to_left_positive, left_to_left_positive_else),
      (right_to_right_negative, right_to_right_negative_else),
      (left_to_left_positive_else, right_to_right_negative_else),
      (left_to_left_high, right_to_right_high),
    ]:
      check isAtLeast(float(SEEK), float(abs(standAt(walks_a) - standAt(walks_b))))


  test "turn that runs free is taken over any that stops, however far that one gave":
    #  Check stance that carries turn free as far as asked outranks stance that gave at last step.
    #    That holds however little that one's arms move.
    #    Smoother of two free ones is taken (`walk.chosen`).
    #    Free carry is marked by its own flag, and not by turn it carried (Article IV.4).
    const walks = toCarries(
      [
        (0.36, MOST, false, 0.010), (0.38, MOST, true, 0.200), (0.40, MOST, true, 0.050),
        (0.42, MOST, false, 0.001)]
    )
    check chosen(walks) == some(2)
    check chosen([walks[0], walks[3]]) == some(1)
    check chosen(newSeq[Carry]()) == none(int)


  test "stance steps out from hands pinned between torsos":
    #  Keep law from before: nearest distance that carries turn is chest to chest.
    check standAt(left_to_left_above) >= Metres(0.40)
    let pick = chosen(left_to_left_above).get
    check 2.0 * left_to_left_above[pick].leap <= left_to_left_above[0].leap



#[ Arm Motion ]#

const  #  Bound how far any point of arm may move between two moments.
  LEAP = float(STEP.toRadians) * float(HUMAN.shoulder_out + span(HUMAN)) + 0.08
    ## Bound furthest any point of arm may move between two moments.
    ##   Point carried at arm's span from turning axis goes 115 mm in one fiftieth of turn.
    ##   Arm moving on its own at one metre per second adds eight centimetres.
    ##     That is while couple turn at quarter turn per second.
    ##   Both act at once and along one line.
    ##   Measured before: 245 to 891 mm.
    ##     Hands pinned between torsos popped up between heads, and arms slid off head's dome.
    ##     Elbow of weightless arm wandered about line from shoulder to wrist.
    ##   After: 83 and 161 mm, second being wrist dragged in last moment before swing gives.


func between(a, b, c, d: Vector): float =
  ## Measure least distance between two segments.
  ##   Worked out here, so law borrows nothing from what it checks.
  let
    first = b - a
    second = d - c
    offset = a - c
    first_squared = dot(first, first)
    first_dot_second = dot(first, second)
    second_squared = dot(second, second)
    first_dot_offset = dot(first, offset)
    second_dot_offset = dot(second, offset)
    denominator = first_squared * second_squared - first_dot_second * first_dot_second
  var
    s = 0.0
    t = 0.0
  if not isNoughtSquare(denominator, first_squared * second_squared):  # Not parallel.
    s = clamp(
      (first_dot_second * second_dot_offset - second_squared * first_dot_offset) / denominator,
      0.0,
      1.0,
    )
  t = (first_dot_second * s + second_dot_offset) / max(second_squared, TOLERANCE_ABS^2)
  if t < 0.0:
    t = 0.0
    s = clamp(-first_dot_offset / max(first_squared, TOLERANCE_ABS^2), 0.0, 1.0)
  elif t > 1.0:
    t = 1.0
    s = clamp((first_dot_second - first_dot_offset) / max(first_squared, TOLERANCE_ABS^2), 0.0, 1.0)
  distance(a + first * s, c + second * t)


func linkCapsules(
  rig: Rig, pose: ArmPose, hand: array[PartHand, tuple[a, z: Vector, radius: Metres]]
): seq[tuple[p, q: Vector, radius: Metres]] =
  ## Build arm's links as engine holds them.
  ##   Upper arm and forearm are set in from each joint by their radius.
  ##   Hand's three capsules are where engine has them (`walk.Moment.hands`).
  for (joint_a, joint_b) in [(pose.shoulder, pose.elbow), (pose.elbow, pose.wrist)]:
    let direction = unit(joint_b - joint_a).get
    result.add (joint_a + direction * rig.limb, joint_b - direction * rig.limb, rig.limb)
  for capsule in hand: result.add (capsule.a, capsule.z, capsule.radius)


func deepestHeld(walk: Walk, links: seq[Link]): Metres =
  ## Measure deepest any link of any held arm sits in any body, over every moment.
  ##   Read against trunk capsules where engine has them, with distance worked out here.
  ##     Engine's manifolds are not read.
  ##   Arm hangs from its own girdle and overlaps it by construction, so that one pair is left out.
  # One loop for each axis of data: moment, link, end, capsule, dancer, trunk capsule.
  # Split would hide its shape.
  for moment in walk.moments:
    for i in 0..<links.len:
      for k in 0..1:
        let hand = links[i].ends[k]
        for (link_a, link_b, link_radius) in linkCapsules(
          HUMAN, moment.arms[i][k], moment.hands[i][k]
        ):
          for who in Body:
            for (trunk_a, trunk_b, trunk_radius) in moment.trunks[who]:
              result = min(
                result,
                Metres(between(link_a, link_b, trunk_a, trunk_b)) - link_radius - trunk_radius,
              )
            for arm in Arm:
              if who == hand.body and arm == hand.arm: continue
              let (girdle_a, girdle_b, girdle_radius) = moment.girdles[who][arm]
              result = min(
                result,
                Metres(between(link_a, link_b, girdle_a, girdle_b)) - link_radius - girdle_radius,
              )


func leapIn(walk: Walk, links: seq[Link]): tuple[most: float, at: TurnsSimulation] =
  ## Measure furthest any joint or join of any held arm moves between two moments, and where.
  ##   Worked out here rather than borrowed from `walk.leap`.
  ##     So law does not check simulation against itself.
  ##   `leap` reads breadth of hand too, and this does not (issue 605).
  ##     In L-r low, edge of held hand moves 150 mm at 0.38 of turn, where join moves 137.
  ##     Measured 2026-10-11.
  # One loop for each axis of data: moment, link, end, joint.
  # Split would hide its shape.
  for j in 1..<walk.moments.len:
    for i in 0..<links.len:
      for k in 0..1:
        let
          before = walk.moments[j-1].arms[i][k]
          after = walk.moments[j].arms[i][k]
        for (joint_before, joint_after) in [
          (before.shoulder, after.shoulder),
          (before.elbow, after.elbow),
          (before.wrist, after.wrist),
          (before.join, after.join),
        ]:
          if distance(joint_before, joint_after) > result.most:
            result = (distance(joint_before, joint_after), walk.moments[j].at)

const SWING_END = HUMAN.range[Dof.Extend].upper - toRadians(5'deg)
  ## Mark extension within five degrees of swing's end.


func extension(walk: Walk, links: seq[Link]): tuple[peak: Radians, at_end: int] =
  ## Measure furthest first connection's two arms extend, and arm-moments at swing's end.
  result.peak = Radians(-Inf)
  for moment in walk.moments:
    for k in 0..1:
      let
        hand = links[0].ends[k]
        joint_angles = joints(moment.stance[hand.body], hand.arm, moment.arms[0][k])
      result.peak = max(result.peak, joint_angles.extend)
      if joint_angles.extend > SWING_END: inc result.at_end


func toWent(walk: Walk, links: seq[Link]): Went =
  ## Reduce walk to numbers laws read.
  let
    (most, at) = leapIn(walk, links)
    (peak, at_end) = extension(walk, links)
  Went(
    is_holding: walk.found_rest,
    is_stopped: walk.is_stopped,
    at: walk.at,
    why: walk.why,
    moments: walk.moments.len,
    deepest: deepestHeld(walk, links),
    leap: most,
    leap_at: at,
    peak: peak,
    at_end: at_end,
  )



#[ Parallel Live Walks ]#

var  #  Hold mutable globals: thread takes one argument, so workers write into slots allotted here.
  GOES: seq[Go]  ## List every walk, set before any thread starts.
  GO_NEXT: Atomic[int]  ## Mark next walk not yet taken.
  WENTS: seq[Went]  ## Hold each walk's numbers, at its own index.
  WALKS_DRAWN: seq[tuple[index: int, kept: Walked]]  ## List walks drawn to walk again.


proc going(id: int) {.thread.} =
  ## Take walks until none is left.
  ##   Holds are constants, so each worker reads its own copy.
  ##   Each walk builds its own world; only numbers come back.
  ##   `design/record.nim` records dying of list of strings and sequences read by four threads.
  {.cast(gcsafe).}:
    while true:
      let i = GO_NEXT.fetchAdd(1)
      if i >= GOES.len: return
      let task = GOES[i]
      if task.is_sweep:
        let
          question = SWEEPS[task.index]
          step = (if task.is_positive: STEP else: -STEP)
          walk = (if question.is_raw: walkedRaw(HUMAN, question.band, question.links, Body.Two,
                                                task.apart, question.most, step, is_away = false,
                                                head = Body.Two, should_keep_capsules = true)
                  else: walked(HUMAN, question.band, question.links, Body.Two, task.apart,
                               question.most, step, is_away = false, head = Body.Two,
                               should_keep_capsules = true))
        WENTS[i] = toWent(walk, question.links)
      else:
        let
          question = WALKS[task.index]
          walk = walked(
            HUMAN,
            question.band,
            question.links,
            Body.Two,
            task.apart,
            question.most,
            question.step,
            is_away = false,
            head = Body.Two,
            should_keep_capsules = true,
          )
        WENTS[i] = toWent(walk, question.links)


proc walkEveryWay() =
  ## Walk, on every core at once, every way of every sweep from its kept distance.
  ##   Walk two walks of `WALKS` too, drawn by stamp, from their kept distances.
  ##   Laws read nine of those fourteen ways between them, and law of answers reads all fourteen.
  ##   Twelve walked one after another cost 14.5 s of one law's time, measured 2026-09-24.
  ##   Way whose search found no distance is not walked.
  if GOES.len > 0: return
  let given = answered()
  for i, question in SWEEPS:
    let sweep = given.sweepKept(question.key)
    for (is_positive, way) in [(true, sweep.positive), (false, sweep.negative)]:
      if way.is_holding: GOES.add (true, i, is_positive, way.apart)
  var every: seq[tuple[index: int, kept: Walked]]
  for i, question in WALKS:
    for walk in given.walksKept(question.key): every.add (i, walk)
  var draw = initRand(fromHex[int](given.stamp[0..<12]))
  for _ in 0..1:
    let got = every[draw.rand(every.high)]
    WALKS_DRAWN.add got
    GOES.add (false, got.index, true, got.kept.apart)
  WENTS = newSeq[Went](GOES.len)
  GO_NEXT.store(0)
  let cores = max(1, countProcessors())
  var workers = newSeq[Thread[int]](cores)
  for worker in 0..<cores: createThread(workers[worker], going, worker)
  joinThreads(workers)


proc live(key: string, is_positive: bool): Went =
  ## Walk sweep of `SWEEPS` live one way, from distance its kept answer chose.
  ##   Walk is simulation's own, on this build: only where couple stand comes from
  ##       answers.  `walked` builds its own world, so it walks exactly what search
  ##       walked from that distance.  Raw question is walked on engine as it is
  ##       (`walkedRaw`), as its search was.
  ##   Way whose search found no distance to stand at is not walked, and reads
  ##       as hold that did not stand.
  walkEveryWay()
  for i, question in SWEEPS:
    if question.key == key:
      for k, task in GOES:
        if task.is_sweep and task.index == i and task.is_positive == is_positive: return WENTS[k]
      return Went(is_holding: false)
  raiseAssert "No sweep asked by that key; got `" & key & "`."


proc replayed(): seq[tuple[question: WalkAsked, kept: Walked, went: Went]] =
  ## Replay two walks of `WALKS` drawn by stamp, as kept and as walked again live.
  walkEveryWay()
  for k, task in GOES:
    if not task.is_sweep:
      result.add (WALKS[task.index], WALKS_DRAWN[result.len].kept, WENTS[k])


proc corpus(): seq[Seen] =
  ## Walk two single holds one way from where couple choose to stand, which is what pages draw.
  ##   Crown is where arm goes over head, torso is where arms lie against bodies.
  ##   Walked live from kept answer (`live`), once, and read by two laws.
  @[("L-l above", Band.Crown, LEFT_TO_LEFT, live("left to left over crown", true)),
    ("L-r low", Band.Torso, LEFT_TO_RIGHT, live("left to right at torso", true))]



suite "Internal: Arms move as arms do":
  #  Answer Architect, watching viewer: bodies too rigid, arms crushed and passing through them.
  #    And sharp moves between frames.
  #    Measured before these laws: forearm 45 mm inside its own trunk with nothing said.
  #      Hand crossed 359 mm between first two moments.
  test "no arm sits inside any body in any moment":
    #  Read against trunk capsules where engine has them, with distance worked out here.
    #    Engine's manifolds are not read, so engine never marks its own work (Article II.9).
    #    Not reader's `bodyGap` either: it draws parts as cylinders with flat ends.
    #      Over torso's dome it reads arm 37 mm inside body at rest, where engine has it clear.
    #    Own body counts as other does: engine collides own arm with own trunk.
    #    Deeper than `THROUGH` is what model itself calls arm through body and stops at.
    #      So no recorded moment may be deeper.
    #      Engine once reported no touch with upper arm 67 mm inside own head; this is for that.
    for (name, band, links, went) in corpus():
      check went.is_holding
      check went.moments > 5
      echo &"    {name}: deepest any link sits in any body {-float(went.deepest) * 1000:.1f} mm"
      check isAtLeast(float(went.deepest), float(-THROUGH))


  test "every shoulder hangs from its own body":
    #  Answer Architect, on viewer at 1.68 of same-name crown turn.
    #    Bodies looked too rigid, and arms looked put out of joint by it.
    #    Measured, no joint parts by more than four millimetres.
    #      What reads as dislocation is that shoulder joint sits at 0.18 out and 1.40 up.
    #      Torso's stadium is 0.166 wide, and its dome has dropped below 1.24.
    #      So arm hangs from point nine centimetres outside body with nothing between.
    #    Rig had no shoulder girdle, in mass or in motion.
    #    Shoulder joint must lie inside some capsule of its own body that is not arm.
    var couple = build(HUMAN, standFaceToFace(APART), Band.Torso, @[])
    couple.settle()
    for who in Body:
      for arm in Arm:
        let shoulder_point = couple.armPoseNow(who, arm).shoulder
        var gap = Metres(Inf)
        for shape in couple.shapes:
          if shape.who != who or shape.mark in {Mark.Upper, Mark.Fore, Mark.Palm}: continue
          let ends = couple.ends(shape)
          gap = min(
            gap,
            Metres(between(shoulder_point, shoulder_point, ends.a, ends.z)) - shape.radius,
          )
        echo &"    {who} {arm}: shoulder joint {float(gap) * 1000:.0f} mm outside own body"
        check gap <= Metres(0.0)
    couple.free()


  test "still asked past face to face has its joined hands in their band":
    #  Answer Architect: face to face, arms may be at any height.
    #    Once couple are no longer face to face, hands must actually be above.
    #    Still card was built at its facing and settled, and lift starts only after settling.
    #      Over crown at half turn every joined hand hung at hip height, 0.87 m.
    #      So each still past face to face on Reference had hands nowhere near its band.
    var found_pose = false
    for apart in stands(HUMAN):
      let (is_holding, couple) =
        stood(HUMAN, Band.Crown, CHAIN_CROSS_NAME, 0.5'turnsSimulation, is_away = false,
              head = Body.Two, apart = apart)
      if is_holding:
        found_pose = true
        for link in CHAIN_CROSS_NAME:
          for hand in link.ends:
            let carried = pointCarried(HUMAN, couple.armPoseNow(hand.body, hand.arm))
            check Metres(carried.z) >= HUMAN.band[Band.Crown].lower - SAG
      couple.free()
      if found_pose: break
    check found_pose


  test "still at diamond is wound where open is not":
    #  Hold that winding is path, not facing.
    #    Couple built at whole turn stand as they do at none.
    #      Diamond read as open and swan as cross.
    #      Every wound still on Reference was answered by unwound pose.
    #    Turned there, diamond's two connections cross twice in plan where open's run clear.
    #    Wound there whether or not pose holds, and from `diamond`.
    #      What is claimed here is path, not hold.
    #    From `APART`, whole turn ends with arm through body and one crossing.
    #      Measured 2026-09-18 with hands asked down to mid torso facing.
    #    From 0.70 it comes round with nothing given.
    const diamond = Metres(0.70)
    proc crossed(turns: TurnsSimulation): int =
      ## Count how many times two connections cross, wound there from `diamond`.
      var couple = build(HUMAN, restStance(diamond), Band.Crown, CHAIN_CROSS_NAME, Body.Two)
      couple.settle()
      var at = 0'turnsSimulation
      while not isAtLeast(abs(at), abs(turns)):
        couple.turn(Body.Two, STEP, BEATS)
        at += STEP
      var arms: Arms
      for i in 0..<CHAIN_CROSS_NAME.len:
        arms.add couple.poseLink(i).arms
      result = crossings(arms).len
      couple.free()
    check crossed(0'turnsSimulation) == 0
    check crossed(1'turnsSimulation) >= 2


  test "no joint of any arm, nor its join, leaps between two moments":
    #  Read shoulder, elbow, wrist and join of each held arm, and not breadth of hand
    #      (`leapIn`, issue 605).
    for (name, band, links, went) in corpus():
      echo &"    {name}: furthest any point moves between moments {went.leap * 1000:.0f} mm, " &
          &"at {float(went.leap_at):.2f}"
      check went.leap < LEAP



#[ Stills At Ease ]#

const  #  Bound overlap, discomfort, join and parting each still stands within.
  SLOP = Metres(0.005)  ## Allow engine's own linear slop, metres: overlap it never resolves.
  AT_EASE = 0.1
    ## Bound discomfort no dancer feels: two degrees of twenty into ease.
    ##   Ease is assumed to begin there, under what its own start is known to.
  DEGREE = toRadians(1'deg)  ## Hold one degree.
  JOINED = Metres(0.005)  ## Bound metres joined hands may sit apart and still be joined: slop.
  PART = Metres(0.002)
    ## Bound metres any joint of any arm may be pulled apart: dislocation past this.
  CURL_READ = DEGREE
    ## Bound radians free hand's curl may read off `rig.curled`: margin, unmeasured.
  RELAXED_READ = Metres(0.002)
    ## Bound metres free hand's fingertip may read off `rig.relaxed` from wrist: margin, unmeasured.


proc overlap(couple: Couple): tuple[depth: Metres, pair: string] =
  ## Measure deepest any two capsules engine collides sit in each other, and which two.
  ##   Measured by geometry worked out here, and not engine's manifolds.
  ##   Pairs engine never collides are left out.
  ##     They are capsules of one body, one arm's own links, and girdle and upper arm it hangs from.
  ##     So are trunk and girdles of one dancer, and two joined palms.
  ##     So is face against anything but arm's link or partner's girdle.

  proc isSkipped(shape_a, shape_b: Shape): bool =
    ## Decide whether pair of shapes may overlap.
    ##   Pair may overlap where of one body, or of one arm's own links.
    ##   Face may overlap anything but arm's link or girdle.
    let limbs = {Mark.Upper, Mark.Fore, Mark.Palm}
    if shape_a.body == shape_b.body: return true
    let marks = {shape_a.mark, shape_b.mark}
    if Mark.Face in marks and Mark.Girdle notin marks and marks * limbs == {}: return true
    if shape_a.who == shape_b.who:
      if shape_a.mark notin limbs and shape_b.mark notin limbs: return true
      if shape_a.arm == shape_b.arm and shape_a.mark in limbs and shape_b.mark in limbs: return true
      if shape_a.arm == shape_b.arm and
          {shape_a.mark, shape_b.mark} == {Mark.Girdle, Mark.Upper}: return true
    if shape_a.mark == Mark.Palm and shape_b.mark == Mark.Palm:
      for link in couple.links:
        let (first_hand, second_hand) = (link.ends[0], link.ends[1])
        if (first_hand == (shape_a.who, shape_a.arm) and
            second_hand == (shape_b.who, shape_b.arm)) or
           (second_hand == (shape_a.who, shape_a.arm) and
            first_hand == (shape_b.who, shape_b.arm)): return true
    false

  result = (Metres(0.0), "")
  for i in 0..<couple.shapes.len:
    for k in i + 1 ..< couple.shapes.len:
      let (shape_a, shape_b) = (couple.shapes[i], couple.shapes[k])
      if isSkipped(shape_a, shape_b): continue
      let
        ends_a = couple.ends(shape_a)
        ends_b = couple.ends(shape_b)
        depth =
          shape_a.radius + shape_b.radius - Metres(between(ends_a.a, ends_a.z, ends_b.a, ends_b.z))
      if depth > result.depth:
        result = (
          depth,
          &"{shape_a.who} {shape_a.arm} {shape_a.mark} against " &
          &"{shape_b.who} {shape_b.arm} {shape_b.mark}",
        )

# Mutable: corpus is stood on first law that wants it, then kept for rest.
var STILLS_POSED: seq[Posed]  ## Hold corpus of stills, stood once.


func named(discomfort: Discomfort): string =
  ## Name joint discomfort sits at, as echo writes it: which joint, whose, and on which arm.
  if discomfort.at.isNone: return "no joint"
  let
    at = discomfort.at.get
    (joint, arm) =
      case at.joint.kind
      of KindJoint.Freedom: (toLowerAscii($at.joint.freedom.dof), " " & $at.joint.freedom.arm)
      of KindJoint.Girdle: ("collar " & $at.joint.girdle.collar, " " & $at.joint.girdle.arm)
      of KindJoint.Waist: ("waist", "")
  joint & " " & $at.who & arm


proc partedAt(couple: Couple, who: Body, arm: Arm): array[3, Metres] =
  ## Measure how far shoulder, elbow and wrist of one arm have each been pulled apart.
  ##   Engine's joints are soft, and what they give is dislocation.
  ##   Joints are private to `rigid`, since only `build` makes them, so law reaches them here.
  privateAccess(Couple)
  privateAccess(Figure)
  privateAccess(ArmRig)
  let arm_rig = couple.who[who].arm[arm]
  [
    asWorldLength(engine.partedBy(arm_rig.shoulder)),
    asWorldLength(engine.partedBy(arm_rig.elbow)),
    asWorldLength(engine.partedBy(arm_rig.wrist)),
  ]


proc poses(): seq[Posed] =
  ## Stand every still of corpus live at its kept answer, once.
  ##   Discomfort is for one law; overlap, joined hands and parted joints for other.
  ##   Two laws stood same eight poses each, 6.2 s apiece, measured 2026-09-24.
  if STILLS_POSED.len == 0:
    for question in STILLS[0..<CORPUS]:
      let (is_holding, couple, _) = standLive(question)
      var still: Posed =
        (question.key, is_holding, Discomfort(), Metres(0.0), "", Metres(0.0), Metres(0.0))
      if is_holding:
        still.discomfort = couple.discomfortWorst
        (still.depth, still.pair) = couple.overlap
        for i in 0..<question.links.len: still.apart = max(still.apart, couple.poseLink(i).apart)
        for who in Body:
          for arm in Arm: still.parted = max(still.parted, max(couple.partedAt(who, arm)))
      couple.free()
      STILLS_POSED.add still
  STILLS_POSED



suite "Internal: Every still stands at ease":
  #  Answer Architect: every state is easily doable in reality, without strain, effort or forcing.
  #    No clipping, no dislocations, no cheating.
  #    Read where couple stand for each still.
  #      Nothing at any end past `AT_EASE`, nothing through anything, nothing pulled apart.
  #      Hands joined.
  test "still couple stand for has nothing at its end":
    #  Read discomfort as nought outside every ease band, one at some end.
    #    Every arm, held or free, both waists, every collarbone.
    #      Free arm shoved to its end by partner's trunk counts, as held one's does.
    #    Where to stand is kept answer; pose there is stood live (`poses`).
    for still in poses():
      let where = answered().stillKept(still.key)
      check where.is_holding
      check still.is_holding
      echo &"    {still.key}: stood {float(where.apart):.2f}, " &
          &"discomfort {still.discomfort.most:.2f} at {still.discomfort.named}"
      check still.discomfort.most <= AT_EASE


  test "free hand hangs relaxed, its fingers curled toward its palm":
    #  Answer Architect, 2026-10-04: free hand hangs relaxed, half curled, as hand at rest does.
    #    Fingertip lies `rig.relaxed` from wrist, and `rig.curled` off hand's line toward palm.
    #    Read off engine's own capsules (`rigid.relaxedCapsules`).
    #      Middle one of three runs from wrist to fingertip, and side ones lie across knuckles.
    #    Palm faces link's negative x for right arm and its x for left (`rigid.tieFrame`).
    #    Red with curl turned across knuckles, 30 degrees off line still, measured 2026-10-09.
    #    Red too with engine never told of curl.
    let (is_holding, couple) =
      stood(HUMAN, Band.Crown, FREE, 0'turnsSimulation, false, Body.Two, Metres(0.36))
    check is_holding
    for who in Body:
      for arm in Arm:
        var
          hand: array[PartHand, tuple[a, z: Vector]]
          found: set[PartArm]
        for shape in couple.shapes:
          if shape.part.isSome and shape.who == who and shape.arm == arm:
            hand[shape.part.get] = couple.ends(shape)
            found.incl shape.part.get
            # Engine's own capsule, and not only couple's record of what it was given.
            let held = engine.capsuleOf(shape.id)
            check held.center1 == shape.a and held.center2 == shape.z  # Exact: stored as given.
        check found == {PartArm.HandThumb..PartArm.HandLittle}
        if found != {PartArm.HandThumb..PartArm.HandLittle}: continue
        let
          pose = couple.armPoseNow(who, arm)
          along = unit(pose.join - pose.wrist).get
          across = unit(hand[PartArm.HandLittle].a - hand[PartArm.HandThumb].a).get
          palm = cross(across, along) * -side(arm)
          middle = hand[PartArm.HandMiddle]
          finger = unit(middle.z - middle.a).get
          tip = middle.z + finger * (handThick(HUMAN) / 2.0)
          curl = Radians(arccos(clamp(dot(finger, along), -1.0, 1.0)))
        echo &"    {who} {arm}: fingertip {distance(pose.wrist, tip) * 1000:.0f} mm from wrist, " &
            &"{float(toDegrees(curl)):.1f} degrees off hand's line"
        check abs(Metres(distance(pose.wrist, tip)) - HUMAN.relaxed) < RELAXED_READ
        check abs(curl - HUMAN.curled) < CURL_READ
        check distance(finger, along * cos(HUMAN.curled) + palm * sin(HUMAN.curled)) <
            float(CURL_READ)
    couple.free()


  test "free couple at rest hang their arms by their sides":
    #  Answer Architect: with nothing held, arms are down by sides and look joined to nothing.
    #    Every arm hangs near plumb, out by what its own flank pushes it.
    #      Elbow is near straight, and arm untwisted.
    #    No arm comes within its own thickness of other dancer's arms.
    #    Red with fixed elbow moment: hanging arms twisted forty degrees and swung forward twenty.
    #      Forearms pointed at partner; free couple at rest stood with arms crossed between them.
    #    Hand is read where it is carried (`pointCarried`), on hand's own line.
    #      Free hand hangs relaxed, its fingers curled off that line.
    let (is_holding, couple) =
      stood(HUMAN, Band.Crown, FREE, 0'turnsSimulation, false, Body.Two, Metres(0.36))
    check is_holding
    var nearest = Metres(Inf)
    for who in Body:
      for arm in Arm:
        let
          (swings, twist_angle, bend_angle, wrist_angle) = couple.jointsNow(who, arm)
          pose = couple.armPoseNow(who, arm)
          hang = pointCarried(HUMAN, pose) - pose.shoulder
        echo &"    {who} {arm}: extend {float(toDegrees(swings.extend)):.1f}, " &
            &"across {float(toDegrees(swings.across)):.1f}, " &
            &"twist {float(toDegrees(twist_angle)):.1f}, " &
            &"bend {float(toDegrees(bend_angle)):.1f}, " &
            &"wrist {float(toDegrees(wrist_angle)):.1f}, " &
            &"hand {sqrt(hang.x * hang.x + hang.y * hang.y) * 1000:.0f} mm off plumb"
        check abs(swings.extend) <= 10.0 * DEGREE
        check abs(twist_angle) <= 15.0 * DEGREE
        check bend_angle <= 20.0 * DEGREE
        check wrist_angle <= 10.0 * DEGREE
        check sqrt(hang.x * hang.x + hang.y * hang.y) <= 0.2
    for shape_a in couple.shapes:
      for shape_b in couple.shapes:
        if shape_a.who == shape_b.who or shape_a.mark notin {Mark.Upper, Mark.Fore, Mark.Palm} or
            shape_b.mark notin {Mark.Upper, Mark.Fore, Mark.Palm}: continue
        let (ends_a, ends_b) = (couple.ends(shape_a), couple.ends(shape_b))
        nearest = min(
          nearest,
          Metres(between(ends_a.a, ends_a.z, ends_b.a, ends_b.z)) - shape_a.radius - shape_b.radius,
        )
    echo &"    nearest two arms of different dancers come: {float(nearest) * 1000:.0f} mm"
    check nearest >= 2.0 * HUMAN.limb
    couple.free()


  test "free couple wound half a turn hang their arms by their sides":
    #  Check same, wound to A02: follow's arms come along with turn and hang again once it stops.
    #    Red with shoulder's spring at one hertz: two newton metres per radian held hanging arm.
    #      Follow's arms lagged slow half turn by twenty five and forty nine degrees.
    #      Then they crept back through settle to eighteen and thirty three, hand 413 mm off plumb.
    #      Flank's friction against spring was nothing like weight of arm.
    for turns in [-0.5'turnsSimulation, 0.5'turnsSimulation]:
      let (is_holding, couple) =
        stood(HUMAN, Band.Crown, FREE, turns, false, Body.Two, Metres(0.48))
      check is_holding
      for who in Body:
        for arm in Arm:
          let
            swings = couple.jointsNow(who, arm).swings
            pose = couple.armPoseNow(who, arm)
            hang = pointCarried(HUMAN, pose) - pose.shoulder
          echo &"    wound {float(turns):+.1f} {who} {arm}: " &
              &"extend {float(toDegrees(swings.extend)):.1f}, " &
              &"hand {sqrt(hang.x * hang.x + hang.y * hang.y) * 1000:.0f} mm off plumb"
          check abs(swings.extend) <= 10.0 * DEGREE
          check sqrt(hang.x * hang.x + hang.y * hang.y) <= 0.2
      couple.free()


  test "no capsule of any arm sits in any other, hands joined, no joint parted":
    #  Read against every capsule engine collides, with distance worked out here.
    #    Engine's manifolds are not read, so engine is not asked to mark its own work.
    #    Deeper than slop is one thing in another.
    #    Hands further apart than slop are not joined.
    #    Joint pulled further than `PART` is dislocation.
    for still in poses():
      check answered().stillKept(still.key).is_holding
      check still.is_holding
      if not still.is_holding: continue
      echo &"    {still.key}: deepest {float(still.depth) * 1000:.1f} mm ({still.pair}), hands " &
          &"{float(still.apart) * 1000:.1f} mm apart, " &
          &"joints parted {float(still.parted) * 1000:.1f} mm"
      check still.depth <= SLOP
      check still.apart <= JOINED
      check still.parted <= PART


  test "hands are above whenever couple are not face to face, from rest on":
    #  Answer Architect: face to face, arms may be at any height.
    #    Once couple are no longer face to face, hands must actually be above.
    #    Hold that rests pillion is not face to face, so its hands are above at its rest.
    #      That is as its card draws them.
    #    Keyed to hold's own rest instead, every same-name still was wound from hold at hip.
    let question = asked("same-name at rest")
    check answered().stillKept(question.key).is_holding
    let (is_holding, couple, _) = standLive(question)
    check is_holding
    for link in CHAIN_SAME_NAME:
      for hand in link.ends:
        let carried = pointCarried(HUMAN, couple.armPoseNow(hand.body, hand.arm))
        check Metres(carried.z) >= HUMAN.band[Band.Crown].lower - SAG
    couple.free()


  test "hands are up only while couple are not face to face, whole turns and all":
    #  Answer Architect, on A09, wound half turn from pillion rest to face to face.
    #    Hands still stood over heads: modelled but unnatural.
    #    Relaxed position facing is hands at mid torso.
    #      Pillion or back to back they have to be above; facing, arms naturally come down.
    #    Whole turns fold away: couple wound whole turn face each other again, hands down again.
    #      `risen` keyed to wind from rest never let them be so.
    #      Swan may be reached only so, one connection straightening out as arms come down.
    #    Nought face to face, one from `RAISE` of turn away, whole turns and all.
    #    Going up, hands rise over follow's head as they always did.
    #    Coming back, they come forward off that crown first and then down.
    #      Let down straight from over crown to mid torso, they passed through head.
    var couple = build(HUMAN, restStance(Metres(0.44)), Band.Crown, CHAIN_CROSS_NAME, Body.Two)
    for wind in [0'turnsSimulation, 0.1'turnsSimulation, 0.2'turnsSimulation, 0.3'turnsSimulation,
                 0.5'turnsSimulation, 0.7'turnsSimulation, 0.9'turnsSimulation, 1'turnsSimulation,
                 1.5'turnsSimulation]:
      couple.stance = turned(restStance(Metres(0.44)), Body.Two, wind)
      check couple.wound =~ wind
      let
        phase = float(wind) mod 1.0
        away = min(phase, 1.0 - phase)
      check couple.up =~ min(1.0, away / 0.25)
      if not isNought(away, 1.0) and not (away =~ 0.5):
        check couple.isLeavingCrown == (wind < 0.5'turnsSimulation)
      check couple.height >= couple.up
      if couple.isLeavingCrown: check couple.over == 1.0
    couple.free()
    var turned_away = build(
      HUMAN,
      restStance(Metres(0.44), is_away = true),
      Band.Crown,
      CHAIN_SAME_NAME,
      Body.Two,
      is_away = true,
    )
    check float(turned_away.wound) == 0.0  # Exact: rest is where wind is read from.
    check turned_away.up == 1.0
    check turned_away.height == 1.0
    turned_away.free()


  test "couple rest away as built at every wind, and hands of rest away are risen whole":
    #  Hold whether couple rest Face-to-back to what `build` was asked (`Couple.is_away`).
    #    Hold `risen` to it too.
    #    `risen` read that rest as `rest_twist != 0.0` at `rigid.nim:1032` of `935d227cb`.
    #      That is exact compare of float standing for state (issue 1068, simulation row 31).
    #    Stance is turned after build, so rest stays where wind is read from, either way round.
    privateAccess(Couple)  # Flag is private to `rigid`, since only `build` sets it.
    for is_away in [false, true]:
      let rest = restStance(Metres(0.44), is_away)
      var couple = build(
        HUMAN,
        rest,
        Band.Torso,
        CHAIN_SAME_NAME,
        Body.Two,
        is_away,
      )
      for wind in WINDS_REST:
        couple.stance = turned(rest, Body.Two, wind)
        check couple.is_away == is_away
        if is_away: check couple.risen == 1.0  # Exact: whole from rest away.
        else: check couple.risen =~ min(1.0, abs(wind) / RAISE)
      couple.free()


  test "facing couple rest their joined hands at mid torso":
    #  Apply same ruling, on couple as they stand.
    #    Cross-name chain at its face to face rest holds with every joined hand in torso band.
    #    So does same-name chain wound half turn from pillion rest to face to face (A09).
    #    Before, A09 stood at 0.60 m with every hand over crown.
    for name in ["cross-name at +0.0", "same-name at half"]:
      let
        question = asked(name)
        where = answered().stillKept(name)
      check where.is_holding
      let (is_holding, couple, links) = standLive(question)
      check is_holding
      for link in links:
        for hand in link.ends:
          let z = Metres(pointCarried(HUMAN, couple.armPoseNow(hand.body, hand.arm)).z)
          echo &"    {name}: {hand.body} {hand.arm} hand at {float(z):.2f} m, " &
              &"stood {float(where.apart):.2f}"
          check z >= HUMAN.band[Band.Torso].lower - SAG
          check z <= HUMAN.band[Band.Torso].upper + SAG
      couple.free()


  test "still that fixes no way about is wound whichever way sits easier":
    #  Take easier way: card whose picture is same turned either way claims position, not path:
    #      couple take whichever way there sits easier, and answer is never worse
    #      than way asked alone.
    #    Both searches' answers are kept; each pose is stood live there.
    let
      (is_asked_holding, asked_at, _) = standLive(asked("right to left at half"))
      (is_free_holding, free_at, _) = standLive(asked("right to left at half, either way"))
      (asked_way, free_way) = (answered().stillKept("right to left at half"),
                             answered().stillKept("right to left at half, either way"))
      (asked_discomfort, free_discomfort) = (asked_at.discomfortWorst, free_at.discomfortWorst)
    echo &"    right to left at half: asked way stood {float(asked_way.apart):.2f} discomfort " &
        &"{asked_discomfort.most:.2f}; either way stood {float(free_way.apart):.2f} at " &
        &"{float(free_way.turns):+.1f} discomfort {free_discomfort.most:.2f}"
    check is_asked_holding
    check is_free_holding
    check free_discomfort.most <= asked_discomfort.most
    check free_discomfort.most <= AT_EASE
    asked_at.free()
    free_at.free()


  test "same still from same distance answers same on each of four stands":
    #  Check gives same verdict on same code.
    #    Winding is chaotic enough that distances differing in their last bit answer differently.
    #      So what is held is exact repetition: same distance, same numbers.
    #    Four stands, and not two, so state that one stand leaves behind shows in later one.
    var got: array[4, Option[float]]
    for run in 0..got.high:
      let (is_holding, couple) =
        stood(HUMAN, Band.Crown, CHAIN_CROSS_NAME, 1'turnsSimulation, is_away = false,
              head = Body.Two, apart = Metres(0.44))
      got[run] = (if is_holding: some(couple.discomfortWorst.most) else: none(float))
      couple.free()
    for run in 1..got.high: check got[run] == got[0]



#[ Answers ]#

suite "Internal: Answers":
  #  Serve laws above, which read where couple stand from `simulation/answers.json`, and search for
  #      nothing.
  #    These hold that file to tree: every question laws ask is answered there, by simulation as it
  #        is now.
  test "answers carry stamp of simulation that gave them":
    #  Stamp is digest of every `simulation/*.nim` and engine's pinned commit
    #      (`answers.stamp`).
    #    Simulation changed and not answered again reads other stamp here, and fails until
    #        `nim r tools/build.nim answers` is run.
    check engineCommit(readFile(engine.HERE / "tools" / "build.nim")).len == 40
    check answered().stamp == stamp()


  test "every question is answered, at distance couple may stand at":
    #  Guard against kept distance off grid of `stands`.
    #    It would stand couple where search never looked.
    #    Walk from there would be no walk search made.
    var fars: seq[float]  # Plain: kept distance is one of grid's to last bit, so compared exactly.
    for far in stands(HUMAN): fars.add float(far)
    let given = answered()
    check given.sweeps.len == SWEEPS.len
    check given.walks.len == WALKS.len
    check given.reaches.len == REACHES.len
    check given.stills.len == STILLS.len
    for question in SWEEPS:
      let sweep = given.sweepKept(question.key)
      for way in [sweep.negative, sweep.positive]:
        if way.is_holding: check float(way.apart) in fars
    for question in WALKS:
      let got = given.walksKept(question.key)
      check got.len == fars.len
      for i in 0..<min(got.len, fars.len): check float(got[i].apart) == fars[i]
    for question in REACHES: discard given.isReaching(question.key)
    for question in STILLS:
      let where = given.stillKept(question.key)
      if where.is_holding: check float(where.apart) in fars


  test "kept answers are what simulation answers now":
    #  Walk from kept distance is search's own walk from there (`live`).
    #    So it has to hold, carry and stop as kept one did, number for number.
    #    And two walks from single distances, drawn by stamp, are walked again.
    #    Stamp says simulation has not changed; this says answers came from it.
    let given = answered()
    for question in SWEEPS:
      let sweep = given.sweepKept(question.key)
      for (is_positive, kept) in [(true, sweep.positive), (false, sweep.negative)]:
        if not kept.is_holding: continue
        let went = live(question.key, is_positive)
        check went.is_holding
        check went.is_stopped == kept.is_stopped
        check float(went.at) == float(kept.at)  # Exact: kept answer, to last bit.
        check went.why == kept.why
    for (question, kept, went) in replayed():
      echo &"    {question.key}, from {float(kept.apart):.2f}: kept {float(kept.carried):.2f}, " &
          &"walked {float(went.carried):.2f}"
      check went.is_holding == kept.is_holding
      check went.is_stopped == kept.is_stopped
      check float(went.at) == float(kept.at)  # Exact: kept answer, to last bit.
