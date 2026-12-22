discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold couple of points to body it stands for, and to what `couple/` promises of its motion.
##
##   Solver reads slopes, so each is held to difference of what it is slope of.
##   Pose is measured here again from its points, and never read off solver.
##   Proof that nothing meets between moments is held to dense sampling of same stretch.
##     Sampling can only refute it, so stretches that do meet are asked too.
##   Turn is asked at every hold, height, dancer and way.
##     So wraps and locks are held here, though nothing in `couple/` names them.
##   Danger build, since every turn there is is walked.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, random, strformat, unittest]

import ../couple/[ask, braid, clear, dance, figure, limits, settle, social, trace, turn]
import ../couple/band {.all.}
import ../couple/settle {.all.}
import ../simulation/vector
from std/importutils import privateAccess


privateAccess(Equations)
privateAccess(Band)

type  #  Define hold with name to report it by, and what is seen in video.
  Named = tuple[name: string, hold: Hold]

  Look {.pure.} = enum  ## Define where hand is seen about one dancer.
    Before, Behind, Over, Low

  Seen = tuple[time: float, arm: Arm, who: Dancer, look: Look]

  View {.pure.} = enum  ## Define what camera sees of dancer: each is quarter turn left of last.
    Front, Right, Back, Left

  Faced = tuple[time: float, view: View]  ## Define which way hips are seen to face in picture.

  Whirl = tuple[time_from, time_to: float, links: set[Side]]
    ## Define turn of video, and which hands of lead are seen to hold all through it.

const  #  List holds, and count samples with floor of each.
  HOLDS: array[6, Named] = [
    ("L-l", [some(Side.Left), none(Side)]),
    ("L-r", [some(Side.Right), none(Side)]),
    ("R-l", [none(Side), some(Side.Left)]),
    ("R-r", [none(Side), some(Side.Right)]),
    ("cross-name chain", [some(Side.Right), some(Side.Left)]),
    ("same-name chain", [some(Side.Left), some(Side.Right)]),
  ]
  ARMS_SAMPLED = 4000
  ARMS_FLOOR = 3000  ## Set floor of arms slopes are read at: rest point where reading has none.
  STEP_DIFFERENCE = 1e-6
  SLOPE_GIVE = 1e-3  ## Bound how far slope may be from difference taken for it.
  STOOPS_SAMPLED = 500
  SLOPES_SAMPLED = 100
  STEP_WAIST = 1e-4
  STOOP_STEPS = 8  ## Bend by so many steps.
  STRETCHES_SAMPLED = 3000
  STRETCHES_FLOOR = 300  ## Set floor of stretches proved clear, and of stretches that meet.
  SAMPLES_STRETCH = 64  ## Look at so many places along each stretch.
  GIVE_HALF_TURN = 1e-6
  LENGTH_MISS = 0.0031  ## Bound metres link may miss its length: `GIVE`, and rounding.
  WEIGHED_MOST = 13_000
    ## Bound poses weighed for each half turn over head: budget, and it pins no fault.
    ##   Most was 11,795 when set, for cross-name chain that lead turns, which takes three searches.
  FACING_MOST = degToRad(48.0)  ## Let hips stand so far from middle of view they are seen in.
  UNREAD_MOST = 0.35  ## Leave no hand unread for longer than this many seconds.
  WHIRL_LEAST = 3.0 * PI  ## Take dancer who turns so fast, in radians in second, as one in whirl.
  WHIRL_SLACK = 0.1  ## Let whirl start or end so many seconds from where it is listed.

const  #  List what is seen in video, read frame by frame and apart from score.
  FACEDS: array[Dancer, seq[Faced]] = [
    @[
      (4.92, View.Right), (6.2, View.Front), (9.2, View.Right), (10.8, View.Front),
      (11.9, View.Right), (13.08, View.Back), (13.79, View.Left), (14.3, View.Front),
      (15.12, View.Left), (15.5, View.Back), (16.25, View.Back), (16.71, View.Left),
      (17.3, View.Front), (18.2, View.Front), (19.1, View.Front),
    ],
    @[
      (4.9, View.Left), (5.3, View.Front), (5.54, View.Right), (5.79, View.Front),
      (5.92, View.Left), (6.04, View.Back), (6.17, View.Right), (6.33, View.Front),
      (6.5, View.Left), (6.67, View.Back), (6.92, View.Right), (8.1, View.Right),
      (8.42, View.Back), (8.54, View.Left), (8.67, View.Front), (8.79, View.Right),
      (8.92, View.Back), (9.08, View.Left), (9.25, View.Front), (9.71, View.Left),
      (10.71, View.Left), (10.83, View.Back), (11.17, View.Right), (11.38, View.Front),
      (11.6, View.Front), (12.1, View.Left), (12.33, View.Front), (12.83, View.Left),
      (13.62, View.Front), (13.75, View.Right), (13.88, View.Back), (14.08, View.Left),
      (14.2, View.Front), (14.75, View.Right), (15.21, View.Front), (15.5, View.Front),
      (15.9, View.Left), (16.21, View.Front), (16.33, View.Right), (16.46, View.Back),
      (16.67, View.Left), (16.79, View.Front), (17.1, View.Right), (17.71, View.Front),
      (17.92, View.Right), (18.04, View.Back), (18.4, View.Left), (18.83, View.Back),
      (19.17, View.Left), (19.42, View.Front),
    ],
  ]
  WHIRLS: array[9, Whirl] = [
    (5.65, 6.55, {Side.Left, Side.Right}), (6.67, 7.0, {Side.Left}), (8.25, 9.2, {Side.Left}),
    (10.68, 10.9, {Side.Right}), (10.98, 11.32, {Side.Left, Side.Right}),
    (11.4, 11.55, {Side.Left}), (13.5, 14.55, {}), (16.1, 17.0, {Side.Left}),
    (17.8, 18.1, {}),
  ]
  SEENS: array[15, Seen] = [
    (5.55, Arm.FollowRight, Dancer.Follow, Look.Before),
    (6.35, Arm.FollowLeft, Dancer.Follow, Look.Over),
    (6.45, Arm.LeadLeft, Dancer.Lead, Look.Before),
    (7.95, Arm.LeadRight, Dancer.Follow, Look.Behind),
    (8.6, Arm.LeadLeft, Dancer.Follow, Look.Over),
    (9.42, Arm.LeadRight, Dancer.Follow, Look.Over),
    (10.7, Arm.LeadLeft, Dancer.Lead, Look.Behind),
    (10.8, Arm.FollowRight, Dancer.Follow, Look.Low),
    (11.1, Arm.LeadLeft, Dancer.Lead, Look.Behind),
    (11.1, Arm.FollowRight, Dancer.Lead, Look.Behind),
    (14.0, Arm.FollowLeft, Dancer.Follow, Look.Over),
    (14.0, Arm.FollowRight, Dancer.Follow, Look.Over),
    (14.6, Arm.FollowRight, Dancer.Follow, Look.Behind),
    (14.8, Arm.LeadRight, Dancer.Follow, Look.Behind),
    (17.4, Arm.LeadRight, Dancer.Follow, Look.Behind),
  ]


const SCORE = Score(  #  Write dance out: turn, swap of hands, half turn, hand on back, out.
  rate: 60.0,
  stature: [1.04, 0.97],
  stations: stations([
    (0.0, Station(apart: 0.70)),
    (0.8, Station(apart: 0.70)),
    (1.8, Station(apart: 0.70, turned: [0.0, TAU])),
    (2.6, Station(apart: 0.65, turned: [0.0, TAU])),
    (3.4, Station(apart: 0.60, turned: [0.0, 1.5 * TAU])),
    (4.6, Station(apart: 0.60, turned: [0.0, 1.5 * TAU])),
    (5.4, Station(apart: 0.70, turned: [0.0, 2.0 * TAU])),
    (6.0, Station(apart: 0.70, turned: [0.0, 2.0 * TAU])),
  ], 60.0),
  helds: @[
    Held(link: Side.Left, hand: Side.Right, time_from: 0.0, time_to: 2.3),
    Held(link: Side.Right, hand: Side.Right, time_from: 2.3, time_to: 6.1),
  ],
  resteds: @[
    Rested(arm: Arm.LeadLeft, stops: @[
      (3.7, initPlace(degToRad(140.0), 1.15)), (4.5, initPlace(degToRad(140.0), 1.15)),
    ]),
  ],
  lifts: @[
    Lift(link: Side.Left, time: 0.0, height: 1.10),
    Lift(link: Side.Left, time: 0.8, height: 1.80),
    Lift(link: Side.Left, time: 1.9, height: 1.15),
    Lift(link: Side.Right, time: 2.3, height: 1.15),
    Lift(link: Side.Right, time: 2.7, height: 1.80),
    Lift(link: Side.Right, time: 5.4, height: 1.15),
  ],
)


const BEHIND = 0.10  ## Ask hand taken behind back to stand this far behind spine, in metres.

#  Turn lead away by right, left hand held low, and take both of lead's hands behind own back.
let SCORE_BEHIND = Score(
  rate: 60.0,
  stature: [1.0, 1.0],
  stations: stations([
    (0.0, Station(apart: 0.75)),
    (0.6, Station(apart: 0.75)),
    (1.8, Station(apart: 0.65, turned: [-PI, 0.0])),
    (4.0, Station(apart: 0.65, turned: [-PI, 0.0])),
  ], 60.0),
  helds: @[Held(link: Side.Left, hand: Side.Right, time_from: 0.0, time_to: 4.1)],
  lifts: @[Lift(link: Side.Left, time: 0.0, height: 1.05)],
  kepts: @[
    Kept(arm: Arm.LeadLeft, firm: FIRM_CARRY, stops: @[
      (1.3, carryTo((0.10, 0.0, -0.42))), (1.8, carryTo((-0.06, -0.26, -0.36))),
      (4.0, carryTo((-0.06, -0.26, -0.36))),
    ]),
    Kept(arm: Arm.LeadRight, firm: FIRM_CARRY, stops: @[
      (2.6, carryTo((0.0, -0.22, -0.44))), (3.4, carryTo((0.0, -0.22, -0.44))),
    ]),
  ],
)


func direction(generator: var Rand): Vector =
  ## Pick direction, every way as likely.
  while true:
    let
      v: Vector = (generator.rand(-1.0..1.0), generator.rand(-1.0..1.0), generator.rand(-1.0..1.0))
      length = norm(v)
    if length > 0.1 and length < 1.0: return v * (1.0 / length)


func beside(v: Vector, generator: var Rand): Vector =
  ## Pick direction square to another.
  let
    other = generator.direction
    square = other - v * dot(other, v)
  square * (1.0 / norm(square))


func nudged(v, way: Vector, by: float): Vector =
  ## Turn direction little toward another.
  let moved = v + way * by
  moved * (1.0 / norm(moved))


func initAsk(hold: Hold, level: Level): Ask =
  ## Stand couple at rest in one hold, every connection at one height.
  result = Ask(hold: hold, level: [level, level])
  result.turned[Dancer.Follow] = hold.rest


func mirrored(hold: Hold): Hold =
  ## Swap left and right of both dancers.
  for side in Side:
    let hand = hold[Side(1 - ord(side))]
    if hand.isSome: result[side] = some(Side(1 - ord(hand.get)))


func stoop(generator: var Rand): Stoop =
  ## Pick stoop as far as dancers go.
  Stoop(
    ahead: generator.rand(-0.5..1.2), aside: generator.rand(-0.5..0.5),
    down: generator.rand(0.0..0.3))


proc measured(figure: var Figure, guide: Guide, pose: Pose): tuple[length, gap: float] =
  ## Measure worst miss of any link's length, and least gap, off points alone.
  figure.place(guide.turned, guide.stoops, pose)
  result.gap = Inf
  for arm in Arm:
    let base = 3 * ord(arm)
    result.length = max(result.length, abs(
      distance(figure.spots[base].at, figure.elbow(arm)) - UPPER * figure.stature[arm.dancer]))
    result.length = max(result.length, abs(
      distance(figure.elbow(arm), figure.wrist(arm)) - FORE * figure.stature[arm.dancer]))
  for i in 0..<figure.bound:
    if not figure.pairs[i].is_let: result.gap = min(result.gap, figure.between(figure.pairs[i]).gap)



suite "Internal: Joints of couple":
  test "slope of reach and of roll is what each changes by":
    var
      generator = initRand(1)
      count = 0
    for _ in 0..<ARMS_SAMPLED:
      let (upper, fore) = (generator.direction, generator.direction)
      # Leave out arm at middle of its reach or straight away from it, where roll has no meaning.
      if abs(dot(upper, MIDDLE)) > 0.95 or abs(dot(upper, fore)) > 0.95: continue
      let
        (by_upper, by_fore) = (upper.beside(generator), fore.beside(generator))
        (upper_a, upper_z) =
          (upper.nudged(by_upper, -STEP_DIFFERENCE), upper.nudged(by_upper, STEP_DIFFERENCE))
        (fore_a, fore_z) =
          (fore.nudged(by_fore, -STEP_DIFFERENCE), fore.nudged(by_fore, STEP_DIFFERENCE))
        turned = roll(upper, fore)
        change_upper = (roll(upper_z, fore).at - roll(upper_a, fore).at) / (2.0 * STEP_DIFFERENCE)
        change_fore = (roll(upper, fore_z).at - roll(upper, fore_a).at) / (2.0 * STEP_DIFFERENCE)
      if abs(change_upper) > 1e3 or abs(change_fore) > 1e3: continue  # Whole turn folded away.
      inc count
      check abs(change_upper - dot(turned.by_upper, by_upper)) < SLOPE_GIVE
      check abs(change_fore - dot(turned.by_fore, by_fore)) < SLOPE_GIVE
    check count > ARMS_FLOOR


  test "everyday arms stand inside every end":
    for (name, upper, fore) in [
      ("arm hanging, bent little", (0.10, 0.0, -0.99), (0.0, 0.35, -0.94)),
      ("hand on wheel", (0.25, 0.60, -0.76), (-0.30, 0.90, 0.30)),
      ("hand to own mouth", (0.20, 0.55, -0.81), (-0.45, 0.30, 0.84)),
      ("hand raised to greet", (0.75, 0.40, -0.53), (0.0, 0.20, 0.98)),
      ("hand over own head", (0.55, 0.45, 0.70), (-0.50, -0.10, 0.86)),
      ("hand on own hip", (0.55, -0.35, -0.76), (-0.55, 0.45, -0.70)),
    ]:
      let
        (upper, fore) = (upper.unit.get, fore.unit.get)
        (past_reach, past_roll) = (reach(upper).past, rollPast(upper, fore, 0.0).past)
      checkpoint &"{name}: past reach `{past_reach}`, past roll `{past_roll}`"
      check past_reach <= 0.0
      check past_roll <= 0.0



suite "Internal: Couple standing still":
  test "still of every hold at every half turn keeps lengths, room and braid":
    var desk: Desk
    for (name, hold) in HOLDS:
      var figure = initFigure(hold)
      for who in Dancer:
        for half in -2..2:
          let
            ask = hold.initAsk(Level.Above).turnedBy(who, float(half) * PI)
            stills = desk.stills(figure, ask, 1)
          checkpoint &"{name}, {who} by `{half}` half turns"
          require stills.len > 0
          let (length, gap) = figure.measured(ask.guide, stills[0].pose)
          check length < LENGTH_MISS
          check gap > 0.0
          check figure.crossings.signed == (if hold.isTwo: half else: 0)
          check figure.crossings.all == (if hold.isTwo: abs(half) else: 0)


  test "couple seen in mirror stand as easily":
    var desk: Desk
    for (name, hold) in HOLDS:
      var (figure, figure_mirrored) = (initFigure(hold), initFigure(hold.mirrored))
      for half in 0..2:
        var (ask, ask_mirrored) =
          (hold.initAsk(Level.Above), hold.mirrored.initAsk(Level.Above))
        ask.turned[Dancer.Follow] = hold.rest + float(half) * PI
        ask_mirrored.turned[Dancer.Follow] = -ask.turned[Dancer.Follow]
        let
          pose = laid(ask, layout(ask, 0))
          settled = desk.settle(figure, ask.guide, pose, pose)
        var pose_mirrored = pose
        pose_mirrored[ASIDE] = -pose[ASIDE]
        for who in Dancer: pose_mirrored[who.waist] = -pose[who.waist]
        for arm in Arm:
          let other = arm(arm.dancer, Side(1 - ord(arm.side)))
          for (at, onto) in [(arm.elbow, other.elbow), (arm.wrist, other.wrist)]:
            let v = pose.point(at)
            pose_mirrored.setPoint(onto, (-v.x, v.y, v.z))
        for link in Side:
          let v = pose.point(link.grip)
          pose_mirrored.setPoint(Side(1 - ord(link)).grip, (-v.x, v.y, v.z))
        let settled_mirrored =
          desk.settle(figure_mirrored, ask_mirrored.guide, pose_mirrored, pose_mirrored)
        checkpoint &"{name}, `{half}` half turns: `{settled.cost}`, `{settled_mirrored.cost}`"
        check abs(settled.cost - settled_mirrored.cost) < 1e-6 * (1.0 + settled.cost)



suite "Internal: Dancer who bends":
  test "chest goes whole wherever it leans, and head goes where it is asked to":
    var generator = initRand(3)
    for _ in 0..<STOOPS_SAMPLED:
      let
        stoop = generator.stoop
        size = generator.rand(0.9..1.1)
        foot: Vector = (generator.rand(-1.0..1.0), generator.rand(-1.0..1.0), 0.0)
        frame = initFrame(generator.rand(-PI..PI), generator.rand(-0.5..0.5), size, stoop, foot)
        (a, z) = (generator.direction * 0.6, generator.direction * 0.6)
      # Hold lengths, and way back into own terms.
      check abs(distance(frame.toRoom(a, size), frame.toRoom(z, size)) -
        size * distance(a, z)) < 1e-9
      check distance(frame.toOwn(frame.toRoom(a, size), size), a) < 1e-9

    # Hold each way by its sign: lead faces along y, and x is own right.
    for (stoop, way) in [
      (Stoop(ahead: 0.5), (0.0, 1.0, -1.0)), (Stoop(ahead: -0.5), (0.0, -1.0, -1.0)),
      (Stoop(aside: 0.5), (1.0, 0.0, -1.0)), (Stoop(down: 0.1), (0.0, 0.0, -1.0)),
    ]:
      let
        moved = initFrame(0.0, 0.0, 1.0, stoop, (0.0, 0.0, 0.0)).toRoom((0.0, 0.0, TOP_HEAD)) -
          (0.0, 0.0, TOP_HEAD)
      checkpoint &"`{stoop}` moves head by `{moved}`"
      check abs(moved.x) < 1e-9 or moved.x * way[0] > 0.0
      check abs(moved.y) < 1e-9 or moved.y * way[1] > 0.0
      check moved.z * way[2] > 0.0
      check (way[0] != 0.0) == (abs(moved.x) > 0.1)
      check (way[1] != 0.0) == (abs(moved.y) > 0.1)


  test "slope of each spot by waist is what it moves by, upright and bent":
    var
      generator = initRand(4)
      desk: Desk
      figure = initFigure([some(Side.Right), some(Side.Left)])
    let
      ask = initAsk([some(Side.Right), some(Side.Left)], Level.High)
      pose = desk.stills(figure, ask, 1)[0].pose
    for n in 0..<SLOPES_SAMPLED:
      var stoops: Stoops
      if n mod 2 == 1:
        for who in Dancer: stoops[who] = generator.stoop
      for who in Dancer:
        var places: array[2, Places]
        for k, step in [-STEP_WAIST, STEP_WAIST]:
          var moved = pose
          moved[who.waist] += step
          figure.place(ask.turned, stoops, moved)
          places[k] = figure.places
        figure.place(ask.turned, stoops, pose)
        for i, spot in figure.spots:
          if spot.dancer != who: continue
          let change = (places[1][i] - places[0][i]) * (0.5 / STEP_WAIST)
          checkpoint &"sample `{n}`, spot `{i}`: slope `{spot.turning}`, change `{change}`"
          check distance(change, spot.turning) < 1e-6


  test "couple who bend keep hold, lengths and room":
    var desk: Desk
    for (name, hold) in HOLDS:
      for who in Dancer:
        for stoop in [
          Stoop(ahead: degToRad(45.0), down: 0.10), Stoop(ahead: degToRad(-20.0), down: 0.05),
          Stoop(aside: degToRad(25.0)), Stoop(down: 0.20),
        ]:
          var
            figure = initFigure(hold)
            guide = hold.initAsk(Level.High).guide
            pose = desk.stills(figure, hold.initAsk(Level.High), 1)[0].pose
            settled: Settled
          # Leave height of hands open, as dance does, and bend by little at time.
          for link in Side: (guide.floor[link], guide.ceiling[link]) = (0.3, 2.2)
          guide.apart = 0.75
          for k in 1..STOOP_STEPS:
            var next = guide
            let share = float(k) / STOOP_STEPS
            next.stoops[who] = Stoop(
              ahead: stoop.ahead * share, aside: stoop.aside * share, down: stoop.down * share)
            pose = pose.carried(guide, next)
            settled = desk.settle(figure, next, pose, pose)
            (guide, pose) = (next, settled.pose)
          checkpoint &"{name}, `{who}` bends `{stoop}`: `{desk.miss}`"
          check settled.is_standing
          let (length, gap) = figure.measured(guide, pose)
          check length < LENGTH_MISS
          check gap > 0.0

          # Read shoulders in terms of chest that leans, where their ends are measured.
          for arm in Arm:
            let
              frame = pose.chest(arm.dancer, guide.turned, guide.stoops, 1.0)
              shoulder = frame.toOwn(figure.spots[3*ord(arm)].at)
              (elbow, wrist) = (frame.toOwn(figure.elbow(arm)), frame.toOwn(figure.wrist(arm)))
            var (upper, fore) = (elbow - shoulder, wrist - elbow)
            upper.x *= arm.hand
            fore.x *= arm.hand
            check reach(upper.unit.get).past < 0.0
            check rollPast(upper.unit.get, fore.unit.get, 0.0).past <= 0.0



suite "Internal: Couple in motion":
  test "stretch proved clear is clear wherever it is looked at, and stretch that meets is refused":
    # Shake couple who stand in chain, wound one half turn, where four arms are close.
    var
      generator = initRand(2)
      desk: Desk
      (count_clear, count_met) = (0, 0)
      figure = initFigure([some(Side.Right), some(Side.Left)])
    let
      ask = initAsk([some(Side.Right), some(Side.Left)], Level.Above).turnedBy(Dancer.Follow, PI)
      pose = desk.stills(figure, ask, 1)[0].pose
    for i in 0..<STRETCHES_SAMPLED:
      let reach = if i mod 2 == 0: 0.02 else: 0.15
      var (first, last) = (pose, pose)
      for q in POINTS..<SIZE:
        first[q] += generator.rand(-0.01..0.01)
        last[q] = first[q] + generator.rand(-reach..reach)
      figure.place(ask.turned, first)
      let places_first = figure.places
      figure.place(ask.turned, last)
      let
        places_last = figure.places
        clearance = clearance(figure, places_first, places_last)
      var gap = Inf
      for k in 0..SAMPLES_STRETCH:
        let share = float(k) / SAMPLES_STRETCH
        for i in 0..<places_first.len:
          figure.spots[i].at = places_first[i] * (1.0 - share) + places_last[i] * share
        for i in 0..<figure.bound:
          if not figure.pairs[i].is_let: gap = min(gap, figure.between(figure.pairs[i]).gap)
      if clearance.is_clear:
        inc count_clear
        check gap > 0.0
      if gap < 0.0:
        inc count_met
        check not clearance.is_clear
    checkpoint &"clear `{count_clear}`, met `{count_met}`"
    check count_clear > STRETCHES_FLOOR
    check count_met > STRETCHES_FLOOR


  test "step of band is step its whole curve asks for":
    # Lay few moments, and solve same equations again whole, by elimination with no structure.
    const count = 4
    let ask = initAsk([some(Side.Right), some(Side.Left)], Level.Above)
    var band = initBand(Contact(hold: ask.hold))
    for k in 0..<count:
      let asked = ask.turnedBy(Dancer.Follow, 1.0 + 0.1 * float(k))
      band.lay(asked.guide, laid(asked, layout(asked, 0)))
    discard band.relax(0)
    for value in band.damping.mitems: value = 0.1
    check band.step
    const whole = count * SIZE
    var
      curve = newSeq[seq[float]](whole)
      slope = newSeq[float](whole)
    let pull = weights(band.pull)
    for i in 0..<whole: curve[i] = newSeq[float](whole)
    for i in 0..<count:
      for r in 0..<SIZE:
        for c in 0..r:
          curve[i*SIZE+r][i*SIZE+c] = band.now[i].curve[r*SIZE+c]
          curve[i*SIZE+c][i*SIZE+r] = band.now[i].curve[r*SIZE+c]
        curve[i*SIZE+r][i*SIZE+r] = curve[i*SIZE+r][i*SIZE+r] * 1.1 + 0.1 * 1e-2 + 1e-7
        slope[i*SIZE+r] = band.now[i].slope[r]
        for j in [i - 1, i + 1]:
          if j < 0 or j >= count: continue
          curve[i*SIZE+r][i*SIZE+r] += pull[r]
          curve[i*SIZE+r][j*SIZE+r] -= pull[r]
          slope[i*SIZE+r] += pull[r] * (band.poses[i][r] - band.poses[j][r])
    for i in 0..<whole:
      for j in i + 1 ..< whole:
        let share = curve[j][i] / curve[i][i]
        if share == 0.0: continue
        for k in i..<whole: curve[j][k] -= share * curve[i][k]
        slope[j] -= share * slope[i]
    var largest, furthest = 0.0
    for i in countdown(whole - 1, 0):
      for k in i + 1 ..< whole: slope[i] -= curve[i][k] * slope[k]
      slope[i] = slope[i] / curve[i][i]
      largest = max(largest, abs(slope[i]))
      furthest = max(furthest, abs(slope[i] - band.ups[i div SIZE][i mod SIZE]))
    checkpoint &"step `{largest}`, apart `{furthest}`"
    check furthest < 1e-3 * largest


  test "connection held above turns as far as asked, clear, and through every state of its chain":
    for (name, hold) in HOLDS:
      for who in Dancer:
        # Lead who winds same-name chain by three half turns ends back to back, past arm's reach.
        let
          halves = if hold.isSame and who == Dancer.Lead: 2 elif hold.isTwo: 3 else: 4
          route = walk(hold.initAsk(Level.Above), who, float(halves) * PI)
        checkpoint &"{name}, {who}: cost `{route.cost}`, gap `{route.gap}`, " &
          &"broken `{route.broken}` {route.worst}, weighed `{route.weighed}`"
        check route.is_whole
        check route.gap > 0.0
        check route.weighed < WEIGHED_MOST * halves
        var figure = initFigure(hold)
        for i in countup(0, route.poses.high, 10):
          let (length, gap) = figure.measured(route.guides[i], route.poses[i])
          check length < LENGTH_MISS
          check gap > 0.0
        if not hold.isTwo: continue
        for half in 0..halves:
          let i = half * MOMENTS_TURN div 2
          figure.place(route.guides[i].turned, route.poses[i])
          checkpoint &"half turn `{half}`: `{figure.crossings}`"
          check figure.crossings.signed == half
          check figure.crossings.all == half


  test "connection held low or high winds round body, past wrap and as far as lock":
    # Same-name hand reaches lock at whole turn, as Architect asks of it (issue 1405).
    for (name, hold) in HOLDS:
      for level in [Level.Low, Level.High]:
        for who in Dancer:
          let
            route = walk(hold.initAsk(level), who, 2.0 * TAU)
            reached = float(route.poses.high) / MOMENTS_TURN
            least = if hold.isSame: 0.35 elif hold.isTwo: 0.55 else: 0.85
          checkpoint &"{name}, {level}, {who}: `{reached}` of turn, gap `{route.gap}`"
          check route.is_kept
          check route.gap > 0.0
          check reached > least



suite "Internal: Dance":
  test "swap, turn and block are played clear, by two dancers of two sizes":
    let dance = SCORE.play
    check dance.gap > 0.0
    checkpoint &"blocked at `{dance.blocked}`, strained at `{dance.strained}`"
    check dance.blocked.len == 0
    check dance.strained.len == 0
    for i in 0..<dance.poses.len:
      var figure = dance.figure(i)
      let (length, gap) = figure.measured(dance.guides[i], dance.poses[i])
      checkpoint &"moment `{i}`: length `{length}`, gap `{gap}`"
      check length < LENGTH_MISS
      check gap > 0.0


  test "hand on partner's back stays there as both move":
    let dance = SCORE.play
    var count = 0
    for i in 0..<dance.poses.len:
      var figure = dance.figure(i)
      if figure.contact.rests[Arm.LeadLeft].isNone: continue
      inc count
      figure.place(dance.guides[i].turned, dance.guides[i].stoops, dance.poses[i])
      let
        hand = figure.tip(Arm.LeadLeft).at
        reach = distance(figure.wrist(Arm.LeadLeft), hand)
      check reach > DEPTH_LEAST * figure.stature[Dancer.Lead] - LENGTH_MISS
      check reach < DEPTH_MOST * figure.stature[Dancer.Lead] + LENGTH_MISS
    check count == 48


  test "arm that score takes behind back goes there round outside, held or free":
    let dance = SCORE_BEHIND.play
    checkpoint &"blocked at `{dance.blocked}`, strained at `{dance.strained}`"
    check dance.blocked.len == 0
    check dance.strained.len == 0
    for (time, arm, is_behind) in [
      (0.5, Arm.LeadLeft, false), (0.5, Arm.LeadRight, false), (3.0, Arm.LeadLeft, true),
      (3.0, Arm.LeadRight, true), (4.0, Arm.LeadRight, false),
    ]:
      let
        i = int(time * dance.score.rate)
        heading = dance.guides[i].turned[Dancer.Lead] + dance.poses[i][Dancer.Lead.waist]
        wrist = dance.poses[i].point(arm.wrist)
        ahead = -wrist.x * sin(heading) + wrist.y * cos(heading)
      checkpoint &"{arm} at `{time}` s: `{ahead}` ahead of spine"
      check (if is_behind: ahead < -BEHIND else: ahead > 0.0)


  test "social dance read off video is played with nothing touching and every limit kept":
    let dance = initScoreSocial().play.bettered
    checkpoint &"blocked at `{dance.blocked}`, strained at `{dance.strained}`"
    check dance.blocked.len == 0
    check dance.strained.len == 0
    check dance.hasty.len == 0
    check dance.gap > 0.0
    for i in 0..<dance.poses.len:
      var figure = dance.figure(i)
      let (length, gap) = figure.measured(dance.guides[i], dance.poses[i])
      checkpoint &"moment `{i}`: length `{length}`, gap `{gap}`"
      check length < LENGTH_MISS
      check gap > 0.0

    # Pass behind back is what picture shows and first reading missed: hold it by itself.
    for time in [10.7, 10.9, 11.1]:
      let
        i = int((time - TIME_FROM) * dance.score.rate)
        heading = dance.guides[i].turned[Dancer.Lead] + dance.poses[i][Dancer.Lead.waist]
        wrist = dance.poses[i].point(Arm.LeadLeft.wrist)
        ahead = -wrist.x * sin(heading) + wrist.y * cos(heading)
      checkpoint &"left hand of lead at `{time}` s: `{ahead}` ahead of spine"
      check ahead < -BEHIND


  test "every hand of social dance is read at every moment":
    let score = initScoreSocial()
    for arm in Arm:
      var since = 0.0
      for i in 0..<score.stations.len:
        let time = float(i) / score.rate
        var is_read = not score.contact(time).contact.isFree(arm)
        for kept in score.kepts:
          if kept.arm == arm and time >= kept.stops[0].time and time <= kept.stops[^1].time:
            is_read = true
        if is_read: since = time
        checkpoint &"`{arm}` is unread from `{TIME_FROM + since:.2f}` to `{TIME_FROM + time:.2f}`"
        check time - since <= UNREAD_MOST


  test "every whirl of social dance holds hands that are seen to hold through it":
    let score = initScoreSocial()
    for i in 1..<score.stations.len:
      let
        time = TIME_FROM + float(i) / score.rate
        (last, here) = (score.stations[i-1], score.stations[i])
        links = score.contact(time - TIME_FROM).contact.hold
      var is_listed = false
      for whirl in WHIRLS:
        if time > whirl.time_from - WHIRL_SLACK and time < whirl.time_to + WHIRL_SLACK:
          is_listed = true
        if time < whirl.time_from or time > whirl.time_to: continue
        for link in Side:
          checkpoint &"`{link}` hand of lead holds `{links[link]}` at `{time:.2f}`"
          check links[link].isSome == (link in whirl.links)
      for who in Dancer:
        let speed = abs(here.turned[who] + here.axis - last.turned[who] - last.axis) * score.rate
        checkpoint &"`{who}` whirls at `{time:.2f}`, and `WHIRLS` lists no whirl there"
        check speed < WHIRL_LEAST or is_listed


  test "dancers of social dance turn as they are seen to turn":
    let score = initScoreSocial()
    for who in Dancer:
      var turned_last, view_last: float
      for k, (time, view) in FACEDS[who]:
        let
          station = score.stations[int(round((time - TIME_FROM) * score.rate))]
          facing = station.turned[who] + station.axis + 0.5 * PI + float(ord(who)) * PI
          seen = 0.5 * PI * float(ord(view))
        checkpoint &"`{who}` at `{time}` faces `{radToDeg(wrapped(facing)):.0f}`, seen `{view}`"
        check abs(wrapped(facing - seen)) < FACING_MOST

        # Hold whole turns too: score that turns once too often faces same way at its end.
        if k > 0:
          checkpoint &"`{who}` turns `{radToDeg(facing - turned_last):.0f}` until `{time}`"
          check abs(facing - turned_last - wrapped(seen - view_last)) < 2.0 * FACING_MOST
        (turned_last, view_last) = (facing, seen)


  test "hands of social dance are played where they are seen: before, behind, over or low":
    let dance = initScoreSocial().play.bettered
    for (time, arm, who, look) in SEENS:
      let i = int(round((time - TIME_FROM) * dance.score.rate))
      let
        figure = dance.placed(i)
        own = figure.chests[who].toOwn(figure.tip(arm).at, dance.score.stature[who])
      checkpoint &"`{arm}` at `{time}` is `{own.y:.2f}` ahead of `{who}`, and `{own.z:.2f}` up"
      check(
        case look
        of Look.Before: own.y > 0.25
        of Look.Behind: own.y < -0.08
        of Look.Over: own.z > TOP_HEAD and hypot(own.x, own.y) < 0.25
        of Look.Low: own.z < 0.8
      )

    # What was read stays within slack of its frame, however often stretch was played again.
    let read = initScoreSocial()
    for k, held in dance.score.helds:
      check abs(held.time_from - read.helds[k].time_from) <= SLACK_READ.time + 1e-9
      check abs(held.time_to - read.helds[k].time_to) <= SLACK_READ.time + 1e-9


  test "stretch played again leaves rest of dance as it was":
    let once = SCORE_BEHIND.play
    var spoiled = once
    for i in 150..152: spoiled.poses[i][Arm.LeadLeft.wrist] += 0.5
    for i in 150..152: spoiled.misses[i].amount = 100.0
    let dance = spoiled.bettered
    check dance.strained.len == 0
    for i in 0..<once.poses.len:
      if abs(i - 151) < 60: continue
      checkpoint &"moment `{i}`"
      check dance.poses[i] == once.poses[i]
