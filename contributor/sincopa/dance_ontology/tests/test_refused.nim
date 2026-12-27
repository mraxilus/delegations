discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold couple model to each pose and turn that Architect refused.
##
##   People dance what is comfortable, so no film shows pose that nobody can take.
##     Poses that model must refuse therefore come from rulings, and from clinic.
##   `PROVENANCE.md`, Poses that rulings refused, lists each with its reason and its ruling.
##     Refusals that `test_couple.nim` holds already are named there, and not held here again.
##   Arm is refused by direction, so every direction is asked, one degree apart.
##     Arms that older simulation once recorded are asked too: they are what Architect saw.
##   Turn is walked at every hold, level and dancer, and each moment is read off its points.
##     Mirror twin of hold is left out, as model of couple is same in mirror.
##     Cost: law reads routes that search finds, and says nothing of route it passes over.
##   Refusal that model does not hold yet is skipped by name, with how far model goes instead.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, strformat, unittest]

import ../couple/[ask, braid, figure, limits, settle, turn]
import ../simulation/vector


type  #  Define arm that was refused, turn that is walked, and swan that is ruled.
  Refused = tuple[name: string, upper, fore: Vector, joint: Joint]
    ## Define ways two links of arm point, in chest's terms: out, ahead and up.

  Walked = tuple[name: string, level: Level, who: Dancer, route: Route]

  Ruled = tuple[name: string, hold: Hold, who: Dancer, halves: int, straight: Side]
    ## Define swan by turn that ends there, and hand of lead whose connection runs straight.

const  #  Bound what is read of each moment.
  BEHIND_MOST = 0.0
    ## Let raised arm that holds go so far behind own chest, as share of its length: not at all.
  FACE_LEAST = 0.06  ## Expect face to be so big, and so far ahead of neck, in metres.
  GIVE_FACE = 1e-6  ## Let rounding of turned head take so much off that.
  BACK_HEAD = 0.089  ## Expect back of head so far behind middle of neck, in metres.
  AWAY_WHOLE = degToRad(90.0)  ## Take couple as turned away from here on, as ruling does.
  AWAY_NONE = degToRad(1.0)  ## Take couple as Face-to-face up to here.
  ABOVE_LEAST = 1.705
    ## Bound how low joined hands go there: band over heads, less slack that simulation lets.
  DOWN_LEAST = 1.00  ## Bound how low joined hands come between couple: middle of torso.
  DOWN_MOST = 1.40  ## Bound how high they stay there, with slack that simulation lets.
  DOWN_FLOOR = 30  ## Set floor of hands read there.
  STILLS_SWAN = 4  ## Read so many stills of each swan at most, easiest first.
  TURNS_ROUND = 2.0
    ## Ask this much of turn that winds round body: held low, furthest ends at 1.46.
    ##   Held high, one goes all this way, with hands near top of head.
  DIRECTIONS_FLOOR = 4_000  ## Set floor of directions that lie past own spine, behind chest.
  MOMENTS_FLOOR = 1_000  ## Set floor of moments each law of walked turns reads.

const  #  List holds, arms and swans.
  HOLDS: array[4, tuple[name: string, hold: Hold, ways: seq[float]]] = [
    ("L-l", [some(Side.Left), none(Side)], @[1.0, -1.0]),
    ("L-r", [some(Side.Right), none(Side)], @[1.0, -1.0]),
    ("cross-name chain", [some(Side.Right), some(Side.Left)], @[1.0]),
    ("same-name chain", [some(Side.Left), some(Side.Right)], @[1.0]),
  ]
  REFUSEDS: array[9, Refused] = [
    ("D07, behind own neck", (-0.827, -0.561, -0.029), (-0.773, 0.575, -0.267), Joint.Reach),
    ("L-l low, furthest past spine", (-0.876, -0.465, -0.132), (-0.260, 0.901, -0.347),
      Joint.Reach),
    ("cross-name chain low, swung back furthest", (-0.949, -0.309, -0.061),
      (-0.509, 0.559, -0.655), Joint.Reach),
    ("L-l high, highest behind own neck", (-0.716, -0.451, 0.533), (-0.300, 0.839, -0.453),
      Joint.Reach),
    ("L-r high, round own neck to throat", (-0.899, -0.414, 0.145), (0.116, 0.982, 0.148),
      Joint.Reach),
    ("free arm behind neck", (-0.997, -0.072, 0.024), (-0.999, 0.009, -0.051), Joint.Reach),
    ("same-name chain above, behind head", (-0.333, -0.373, 0.866), (-0.595, 0.592, 0.544),
      Joint.Reach),
    ("L-r above, behind head", (-0.265, -0.301, 0.916), (-0.282, -0.312, 0.907), Joint.Reach),
    ("L-l high, turned out behind back", (-0.388, -0.583, -0.714), (0.788, 0.031, 0.615),
      Joint.Roll),
  ]
    ## List arms of simulation that were refused, as recorded at `9555c440` (issue 611).
  RULEDS: array[6, Ruled] = [
    ("C01", HOLDS[2].hold, Dancer.Follow, 3, Side.Right),
    ("C07", HOLDS[2].hold, Dancer.Follow, -3, Side.Left),
    ("C07, by turn of lead", HOLDS[2].hold, Dancer.Lead, 3, Side.Left),
    ("C01, by turn of lead", HOLDS[2].hold, Dancer.Lead, -3, Side.Right),
    ("D01", HOLDS[3].hold, Dancer.Follow, 3, Side.Left),
    ("D07", HOLDS[3].hold, Dancer.Follow, -3, Side.Right),
  ]
    ## List swans as ruled on issue 375, 2026-10-06: facing sets which connection runs straight.
    ##   Lead who turns winds chain other way than follow does, so each ends at other swan.
    ##   Lead winds same-name chain one moment short of its swan, so no row asks for it.


func initAsk(hold: Hold, level: Level): Ask =
  ## Stand couple at rest in one hold, every connection at one height.
  result = Ask(hold: hold, level: [level, level])
  result.turned[Dancer.Follow] = hold.rest


proc walked(): seq[Walked] =
  ## Walk every turn there is, as far as it goes or as chain has states.
  for (name, hold, ways) in HOLDS:
    for level in Level:
      for who in Dancer:
        for way in ways:
          let
            turns =
              if level != Level.Above or not hold.isTwo: TURNS_ROUND
              elif hold.isSame and who == Dancer.Lead: 1.0
              else: 1.5
            route = walk(hold.initAsk(level), who, way * turns * TAU)
          result.add (&"{name}, {level}, {who} by `{way * turns}`", level, who, route)


let WALKEDS = walked()  ## Keep every turn, since each law reads all of them.


func onChest(figure: Figure, who: Dancer, v: Vector): Vector =
  ## Read way in room as chest sees it: right, ahead and up.
  let chest = figure.chests[who]
  (dot(v, chest.right), dot(v, chest.fore), dot(v, chest.up))


func upper(figure: Figure, arm: Arm): Vector =
  ## Read way upper arm points, outward first.
  let own = figure.onChest(
    arm.dancer, (figure.elbow(arm) - figure.spots[SPOTS_ARM*ord(arm)].at).unit.get)
  (own.x * arm.hand, own.y, own.z)


template checkAt(is_held: bool, name: string) =
  ## Check one moment, and name it only where it fails, since each law reads thousands.
  if not is_held:
    checkpoint name
    check is_held


iterator moments(): tuple[name: string, level: Level, guide: Guide, pose: Pose, figure: Figure] =
  ## Yield every moment of every turn, with couple placed as it has them.
  for (name, level, _, route) in WALKEDS:
    var figure = initFigure(route.ask.hold)
    for i, pose in route.poses:
      figure.place(route.guides[i].turned, route.guides[i].stoops, pose)
      yield (&"{name}, moment `{i}`", level, route.guides[i], pose, figure)



suite "Internal: Arms that Architect refused":
  test "arm that simulation once laid behind back, neck or head is refused by its joint":
    for (name, upper, fore, joint) in REFUSEDS:
      let
        (upper, fore) = (upper.unit.get, fore.unit.get)
        past_reach = radToDeg(reach(upper).past)
        past_roll = -radToDeg(rollInside(roll(upper, fore).at, upper).by)
      checkpoint &"{name}: past reach `{past_reach:.0f}`, past roll `{past_roll:.0f}`"
      check (if joint == Joint.Reach: past_reach else: past_roll) > radToDeg(MARGIN)


  test "no arm swings behind own back past own spine, whichever way it points":
    var count = 0
    for elevation in -89..89:
      for azimuth in -180..179:
        let
          (rise, round) = (degToRad(float(elevation)), degToRad(float(azimuth)))
          upper: Vector = (cos(rise) * cos(round), cos(rise) * sin(round), sin(rise))
        if upper.y >= 0.0 or OUT_SHOULDER + UPPER * upper.x >= 0.0: continue
        inc count
        checkAt(reach(upper).past > 0.0,
          &"arm `{elevation}` over level, `{azimuth}` round from side")
    check count > DIRECTIONS_FLOOR


  test "no upper arm points straight up, since nobody who was measured raised it so far":
    check reach((0.0, 0.0, 1.0)).past > 0.0



suite "Internal: Turns that Architect refused":
  test "every turn is walked, and hands hold all through it":
    for (name, _, _, route) in WALKEDS:
      checkpoint name
      check route.is_kept


  test "no shoulder goes past its end in any moment, held arm or free":
    for (name, _, _, _, figure) in moments():
      for arm in Arm:
        let past = reach(figure.upper(arm)).past
        checkAt(past <= 0.0, &"{name}, `{arm}`: `{radToDeg(past):.1f}` degrees past")


  test "no held arm goes behind own head as hands pass over it":
    # Read whole arm: its upper part once it is raised, and its wrist while head is beside it.
    var count = 0
    for (name, level, _, _, figure) in moments():
      if level != Level.Above: continue
      for arm in Arm:
        if figure.hold.link(arm).isNone: continue
        let
          upper = figure.upper(arm)
          wrist = figure.wrist(arm)
          ahead = figure.onChest(arm.dancer, wrist - figure.chests[arm.dancer].root).y
        checkAt(wrist.z > TOP_HEAD or ahead > -BACK_HEAD,
          &"{name}, `{arm}`: wrist `{-ahead:.2f}` m behind own neck, at `{wrist.z:.2f}` m")
        if upper.z <= 0.0: continue
        inc count
        checkAt(-upper.y <= BEHIND_MOST,
          &"{name}, `{arm}`: `{radToDeg(arcsin(-upper.y)):.1f}` degrees behind")
    check count > MOMENTS_FLOOR


  test "own arms cross below elbow alone, and elbows keep their order":
    for (name, _, _, _, figure) in moments():
      for who in Dancer:
        let
          (left, right) = (arm(who, Side.Left), arm(who, Side.Right))
          order = figure.onChest(who, figure.elbow(right) - figure.elbow(left)).x
        checkAt(order > 0.0, &"{name}, {who}: right elbow stands `{order}` m right of left one")
        for (own, other) in [(left, right), (right, left)]:
          for part in 0..2:
            let
              pair = Pair(a: SPOTS_ARM * ord(own), z: SPOTS_ARM * ord(other) + part)
              gap = figure.between(pair).gap
            checkAt(gap > 0.0, &"{name}: upper `{own}` and part `{part}` of `{other}`, `{gap}` m")


  test "no arm goes into any face":
    # Hold face itself first, since law that reads small face, or none, would pass.
    var count = 0
    for (name, _, _, _, figure) in moments():
      for z, on in figure.capsules:
        if on.part != Part.Face: continue
        let
          chest = figure.chests[on.dancer]
          ahead = figure.onChest(on.dancer, figure.spots[on.a].at - chest.root).y
        checkAt(min(on.radius_a, ahead) > FACE_LEAST - GIVE_FACE,
          &"{name}: face of {on.dancer} is `{on.radius_a}` m round and `{ahead}` m ahead")
        for a in 0..<LINKS:
          inc count
          let gap = figure.between(Pair(a: a, z: z)).gap
          checkAt(gap > 0.0, &"{name}: part `{a}` of arms and face of {on.dancer}, `{gap}` m")
    check count > LINKS * MOMENTS_FLOOR


  test "joined hands stay above heads while couple are turned away":
    var count = 0
    for (name, level, guide, pose, figure) in moments():
      if level != Level.Above or guide.turned.away < AWAY_WHOLE - 1e-6: continue
      for link in Side:
        if figure.hold[link].isNone: continue
        inc count
        let height = pose[link.grip+2]
        checkAt(height >= ABOVE_LEAST, &"{name}, hand `{link}` of lead at `{height:.3f}` m")
    check count > MOMENTS_FLOOR


  test "joined hands come down between couple once they are Face-to-face again":
    var count = 0
    for (name, level, guide, pose, figure) in moments():
      if level != Level.Above or guide.turned.away > AWAY_NONE: continue
      for link in Side:
        if figure.hold[link].isNone: continue
        inc count
        let height = pose[link.grip+2]
        checkAt(height in DOWN_LEAST..DOWN_MOST,
          &"{name}, hand `{link}` of lead at `{height:.3f}` m")
    check count > DOWN_FLOOR


  test "swan winds one connection, and other runs straight through its hoop, as ruled":
    var desk: Desk
    for (name, hold, who, halves, straight) in RULEDS:
      var figure = initFigure(hold)
      let
        asked = hold.initAsk(Level.Above)
        ended = asked.turnedBy(who, float(halves) * PI)
        route = walk(asked, who, float(halves) * PI)
        stills = desk.stills(figure, ended, STILLS_SWAN)
      checkpoint &"{name}: `{stills.len}` stand still, and turn goes `{route.poses.len}` moments"
      require route.poses.len > 0
      check route.is_whole
      check stills.len > 0
      var poses = @[route.poses[^1]]
      for still in stills: poses.add still.pose
      for i, pose in poses:
        figure.place(ended.turned, pose)
        let
          pole = figure.strand(straight).get
          hoop = figure.strand(Side(1 - ord(straight))).get
          (run_pole, run_hoop) = (runInPlan(pole).get, runInPlan(hoop).get)
        checkpoint &"{name}, pose `{i}`: straight one winds `{writhe(pole):.2f}` and runs " &
          &"`{run_pole:.2f}`, other `{writhe(hoop):.2f}` and `{run_hoop:.2f}`"
        check figure.crossings.signed == halves
        check figure.crossings.all == 3
        check abs(writhe(pole)) < abs(writhe(hoop))
        check run_pole <= run_hoop


  test "left to left held low stops half turn into wrap, and whole turn into lock":
    # Ruled so on issue 440, 2026-10-04, since further is uncomfortable, though no joint ends there.
    #   Model has no stop by comfort yet (issue 601), so this says how far it goes instead.
    for (name, level, who, route) in WALKEDS:
      if level != Level.Low or route.ask.hold != HOLDS[0].hold or who != Dancer.Follow: continue
      echo &"    {name}: goes on to {float(route.poses.high) / MOMENTS_TURN:.2f} of turn"
    skip()
