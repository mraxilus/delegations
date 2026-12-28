discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold couple of points to body it stands for, and to what `couple/` promises of its motion.
##
##   Solver reads slopes, so each is held to difference of what it is slope of.
##   Pose is measured here again from its points, and never read off solver.
##   Proof that nothing meets between moments is held to dense sampling of same stretch.
##     Sampling reads thickness along both parts here, and never asks `between` that proof asks.
##     It can only refute, so stretches that do meet are asked too.
##   Turn is asked at every hold, height, dancer and way.
##     So wraps and locks are held here, though nothing in `couple/` names them.
##   Danger build, since every turn there is is walked.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, hashes, math, options, random, sequtils, strformat, unittest]

import ../couple/[ask, braid, clear, dance, figure, fingers, limits, reading, settle, social]
import ../couple/[trace, turn]
import ../couple/band {.all.}
import ../couple/clear {.all.}
import ../couple/dance {.all.}
from ../couple/figure {.all.} import RADIUS_HAND
import ../couple/score {.all.}
import ../couple/trace {.all.}
import ../couple/turn {.all.}
import ../couple/settle {.all.}
import ../simulation/vector
import ./watched
import ./watched/[duck, stroll]
from std/importutils import privateAccess


privateAccess(Equations)
privateAccess(Site)
privateAccess(Band)
privateAccess(Sway)

type  #  Define hold with name to report it by, and what is measured of pose.
  Named = tuple[name: string, hold: Hold]

  Measured = tuple[length, gap, past, room: float, name: string]
    ## Define what is read off pose: worst miss of length and least gap, each in metres.
    ##   Then how far worst arm is past what clinic lets it bear, and least room any joint has left.
    ##     Both are in degrees, and name says which arms these are.

const  #  List holds, and count samples with floor of each.
  HOLDS: array[6, Named] = [
    ("L-l", [some(Side.Left), none(Side)]),
    ("L-r", [some(Side.Right), none(Side)]),
    ("R-l", [none(Side), some(Side.Left)]),
    ("R-r", [none(Side), some(Side.Right)]),
    ("cross-name chain", [some(Side.Right), some(Side.Left)]),
    ("same-name chain", [some(Side.Left), some(Side.Right)]),
  ]
  CLIMBS: array[19, tuple[name: string, upper, fore: Vector, hurts: bool]] = [
    ("K01, follow", (0.049, -0.580, -0.812), (-0.883, 0.104, 0.443), true),
    ("K02, follow", (0.038, -0.590, -0.806), (-0.828, 0.148, 0.529), true),
    ("N01, lead", (-0.237, -0.587, -0.777), (-0.862, 0.115, 0.484), true),
    ("N01, follow", (-0.302, -0.645, -0.704), (-0.910, -0.009, 0.410), true),
    ("N02, lead", (-0.317, -0.587, -0.752), (-0.877, 0.159, 0.434), true),
    ("N02, follow", (-0.319, -0.600, -0.737), (-0.892, 0.071, 0.437), true),
    ("same hand, elbow drawn back", (0.290, -0.690, -0.660), (-0.970, 0.160, 0.160), true),
    ("same hand, elbow drawn out", (0.670, -0.570, -0.480), (-0.980, 0.210, 0.070), true),
    ("same hand, elbow out like wing", (0.790, -0.410, -0.460), (-0.970, 0.200, -0.120), true),
    ("same hand, forearm up spine", (-0.300, -0.650, -0.700), (-0.360, 0.500, 0.790), true),
    ("lock held low", (-0.233, -0.638, -0.737), (-0.959, 0.272, -0.092), false),
    ("lock of first dance", (-0.220, -0.600, -0.770), (-0.970, 0.230, 0.010), false),
    ("hand on own shoulder, elbow out", (0.910, -0.210, -0.350), (-0.540, 0.120, 0.830), false),
    ("high lock", (0.240, 0.530, -0.810), (-0.661, -0.099, 0.735), false),
    ("hand past other shoulder", (-0.740, 0.640, -0.190), (-0.230, -0.860, 0.450), false),
    ("hand at own neck from above", (0.310, 0.350, 0.890), (-0.630, -0.650, -0.430), false),
    ("hand over own head", (0.550, 0.450, 0.700), (-0.500, -0.100, 0.860), false),
    ("hand at own chest, elbow back", (0.320, -0.600, -0.730), (0.300, 0.620, 0.720), false),
    ("hand at own ribs, elbow drawn back", (0.0, -0.700, -0.700), (-0.200, 0.900, 0.400), false),
  ]
    ## List ways of arm whose hand is behind own back, or near it: elbow, then wrist from elbow.
    ##   Four pictures that Architect refused, then ways solver took once those were refused.
    ##   Then arms of dances and of everyday, which come nearest to those.
  ARMS_SAMPLED = 4000
  ARMS_FLOOR = 3000  ## Set floor of arms slopes are read at: rest point where reading has none.
  ARMS_PAST_FLOOR = 500  ## Set floor of arms turned past end, whose slopes are read too.
  BEHIND_FLOOR = 150  ## Set floor of arms that go 30 degrees behind chest and are let.
  EDGE_GIVE = 0.02  ## Let edge pass bound by one step of its trace, and by its slope between two.
  SHOULDER_ROUNDS = 12  ## Lay arm anew so often, until shoulder that rides with it stands.
  WAYS_SAMPLED = 200
  WAYS_FLOOR = 100  ## Set floor of ways that wrist reaches, and of ways that stop it.
  STEP_DIFFERENCE = 1e-6
  SLOPE_GIVE = 1e-3  ## Bound how far slope may be from difference taken for it.
  TELLINGS_SAMPLED = 4000  ## Tell so many arms where to be, all over their reach.
  TELLINGS_FLOOR = 150  ## Set floor of arms told that every end and own body leave room for.
  TELLING_MISS = 1e-3  ## Let elbow and wrist of told arm stand so far off, in metres.
  TELLING_DRAWN = 0.001  ## Read comfort as drawing arm where it moves elbow or wrist so far.
  STOOPS_SAMPLED = 500
  SLOPES_SAMPLED = 100
  THIGH_GIVE = 0.06
    ## Let thigh grow by so many metres: knee goes ahead by half of leg, and thigh is shorter.
    ##   Most was 0.052 when set, with hips 0.3 down.
  LENGTH_THIGH = 0.42  ## Set length of thigh, joint to joint, for `HUMAN` size.
  LENGTH_SHIN = 0.41
  KNEE_BOW = 0.036  ## Let knee stand off line of nearly straight leg this far any way: 10 degrees.
  FLOOR_MISS = 0.03  ## Let ankle of standing foot be this far off its height: heel lifts.
  RADIUS_SHIN = 0.04  ## Take shin and foot as this thick, in metres.
  RADIUS_THIGH = 0.075
  STEP_WAIST = 1e-4
  FIRM_LED = 4.0  ## Take each arm of led dance this firmly, as `FIRM_CARRY` is.
  SEEDS_MOVED = [5, 6, 7]
    ## Move social dance off itself by each of these seeds.
    ##   Score is kept only where these three heal, so laws hold it to what it was picked by.
  MOVED_ARM = 0.008  ## Move each stop of arm by this, in metres, as standard deviation.
  MOVED_FACING = degToRad(5.0)  ## Move each facing by this, as standard deviation.
  MOVED_SECONDS = 0.5  ## Set new move of facings this often, and go evenly between.
  ROUNDS_REPAIR = 4
    ## Play and repair moved dance so often at most, until one play is clean.
    ##   Bound is loose, as rounds differ by seed: six moved dances took 2 at most (2026-12-25).
  MEETINGS_FLOOR: array[Social, int] = [20, 25]
    ## Set floor of meetings that moved ones of each dance hold, and that laws read.
  PARTED_FLOOR: array[Social, int] = [12, 7]  ## Set floor of meetings that pushing alone parts.
  SWAYS_FLOOR: array[Social, int] = [120, 180]
    ## Set floor of sides to which moved bodies open gap.
  SWAY_SHARE = 1e-5
    ## Move bodies by this share of slack, to read which way gap goes.
    ##   Coarser step reads curve of way too, and shuts gap by 2 nm where side points straight up.
  SWAY_STILL = 0.05  ## Take places as still where they move by less than this share of it.
  NUDGES = 60  ## Move score so many times over, as stretch played again and again is.
  STOOP_STEPS = 8  ## Bend by so many steps.
  BENDS_LITTLE = 5.0..30.0  ## Bend elbow of arm laid by hand by so many degrees.
  ROLL_NEAR = 12.0  ## Turn it to within so many degrees of its end, either side.
  LAID_FLOOR = 300  ## Set floor of arms laid past their end, refused by roll, and laid inside.
  ASKS_CHANGED = 1000  ## Change still of each hold at random so many times.
  STOOD_LEAST = 1000  ## Take law as read only where at least so many of changed poses stand.
  PARTS_SAMPLED = 4000
  DOWN_HANGING = 0.7  ## Read arm as hanging where its way points down by more than this.
  UP_LEVEL = 0.3  ## Read arm as level where its way points up or down by less than this.
  OUT_HANGING = 100.0  ## Bound turn of hanging arm outward, in degrees, as clinic reads it.
  OUT_LEVEL = 126.0  ## Bound turn of level arm outward, in degrees, as clinic reads it.
  LOOK_MOST = degToRad(25.0)  ## Let face point so far from where it is seen to point.
  FLICK_MOST = 0.94
    ## Let hand turn on its wrist and back so far in sixth of second, as difference of two
    ##     directions. In captured couple, one moment in hundred goes beyond.
  THROW_MOST = 189.0
    ## Let elbow, wrist or hand be thrown so hard, in metres per second squared, over 1/20 s.
    ##   In captured couple, one moment in ten thousand goes beyond.
  FLICK_BY = 5  ## Look for flick against so many moments before and after.
  TOLD_MISS = 0.015
    ## Let nine elbows in ten stand so far off where score tells them: 13 mm in both when set.
    ##   Where comfort draws them too, it is 28 and 19.
  TOLD_LEAST = 7000  ## Expect so many arm-moments that score tells of: 7,196 and 7,204 when set.
  THROW_BY = 3  ## Read throw off so many moments before and after.
  BEARINGS_TOUCHED = 12  ## Lay hand on partner all round, thirty degrees apart.
  SAMPLES_PART = 8  ## Look at so many places along each part, and one more.
  STRETCHES_SAMPLED = 3000
  STRETCHES_FLOOR = 300  ## Set floor of stretches proved clear, and of stretches that meet.
  SAMPLES_STRETCH = 64  ## Look at so many places along each stretch.
  APART_PRESSED = 0.25  ## Stand couple this near, in metres, so trunks and arms press.
  STRAYS_SAMPLED = 4000
    ## Try so many poses thrown wide: nearest pair stood out of balls of its parts in 1 of 25.
  ROOMS_SAMPLED = 400  ## Move couple so many steps, each tenth of them far.
  GIVE_HALF_TURN = 1e-6
  LENGTH_MISS = 0.0031  ## Bound metres link may miss its length: `GIVE`, and rounding.
  AIR_MOST = GAP_TOUCH + LENGTH_MISS
    ## Let hand that rests stand so far off skin, about two pixels of film.
  WEIGHED_MOST = 1_600
    ## Bound poses weighed for each half turn over head: it pins chain whose first seed fails.
    ##   Most is 1,090 where first seed does, and two seeds weigh 2,000 or more (2026-12-24).
  WEIGHED_SWAN = 2_200
    ## Bound same for turn that ends or starts in swan of same-name chain, whose hoop ruling shapes.
    ##   Hands come down there, so turn is laid twice as fine, and swan it ends in is looked for.
    ##   It took 2,020 when set, and second seed adds as many again (2026-12-25).
  FACING_MOST = degToRad(48.0)  ## Let hips stand so far from middle of view they are seen in.
  UNREAD_MOST = 0.35  ## Leave no hand unread for longer than this many seconds.
  CHEST_MOST = degToRad(25.0)  ## Let chest stand so far from where it is seen to face.
  WHIRL_LEAST = 3.0 * PI  ## Take dancer who turns so fast, in radians in second, as one in whirl.
  WHIRL_SLACK = 0.1  ## Let whirl start or end so many seconds from where it is listed.
  JOIN_SLACK = 0.05  ## Let hold start or end one frame of video from where it is listed.

const WATCHEDS: array[Social, Watched] = [WATCHED_DUCK, WATCHED_STROLL]
  ## List what is seen of each dance.

const  #  Bound what is played by what is seen in video.
  TOUCH_SLACK = 0.05  ## Let touch start or end so much off frame it is seen on.
  FINGERS_LEAST = 0.05  ## Let fingers past palm be so short, since chord cuts across round neck.
  FINGERS_MOST = 0.075  ## Let them be so long.
  FINGERS_SUNK = 0.005  ## Let fingers sink so far into part that hand does not rest on.
  FINGERS_FLOOR = 400  ## Ask for so many hands that rest, over whole dance.
  BRUSH_MOST = 0.02  ## Let forearm or heel of hand that lies on body stand so far off skin.

const
  BEARING_SWAP = degToRad(140.0)  ## Lay hand so far round partner's back, in score below.
  HEIGHT_SWAP = 1.15
  DEPTH_SOFT = 0.012  ## Let hands hold so much deeper or less, since depth is asked and not forced.
  BEARING_MISS = degToRad(8.0)  ## Let bearing miss by this: hand is pressed off its skin.

const SCORE_SWAP = Score(  #  Write dance out: turn, swap of hands, half turn, hand on back, out.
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
      (3.7, initPlace(BEARING_SWAP, HEIGHT_SWAP)), (4.5, initPlace(BEARING_SWAP, HEIGHT_SWAP)),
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


const SCORE_SEATED = Score(  #  Write hold out that turns to palm on palm, before chest of lead.
  rate: 60.0,
  stature: [1.04, 0.97],
  stations: stations([(0.0, Station(apart: 0.60)), (3.0, Station(apart: 0.60))], 60.0),
  helds: @[Held(
    link: Side.Left, hand: Side.Right, time_from: 0.0, time_to: 3.1, palms: @[1.0..2.0])],
  seateds: @[Seated(link: Side.Left, stops: @[
    (1.2, Dancer.Lead, initPlace(0.0, 1.2), 0.10), (1.8, Dancer.Lead, initPlace(0.0, 1.2), 0.10),
  ])],
)


const SCORE_SHORT = Score(  #  Write short dance out, one hand held: cheap to play again and again.
  rate: 12.0,
  stature: [1.0, 1.0],
  stations: stations([
    (0.0, Station(apart: 0.60)),
    (0.5, Station(apart: 0.60)),
    (1.5, Station(apart: 0.60, turned: [0.0, 0.7 * PI])),
    (2.0, Station(apart: 0.60, turned: [0.0, 0.7 * PI])),
  ], 12.0),
  helds: @[Held(link: Side.Left, hand: Side.Right, time_from: 0.0, time_to: 2.1)],
  lifts: @[
    Lift(link: Side.Left, time: 0.0, height: 1.10), Lift(link: Side.Left, time: 0.8, height: 1.80),
  ],
)


const
  STOPS_EACH = 3  ## Take every third moment of dance as stop, when it is read back off itself.
  STOPS_EACH_SHORT = 2  ## Take every second moment of short dance so.
  SLACK_WIDE = Slack(time: 0.1, turn: degToRad(60.0), apart: 0.3, place: 0.3)
    ## Let repair move score far past what reading may be off, so that bad try is far worse.
  READ_BACK_MOST = 0.035
    ## Let joint of dance read back stand so many metres from where it was.
    ##   Most was 0.030 when set, in quickest turn, where band rounds joint's way off.
  BEARINGS_NECK = 24  ## Look at neck from so many bearings.
  SKIN_NECK = 0.055..0.075  ## Expect skin of neck so many metres from its axis, as people have it.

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
    down: generator.rand(0.0..0.3), nod: generator.rand(-0.7..0.7),
    tilt: generator.rand(-0.5..0.5), look: generator.rand(-1.2..1.2))


func gapSampled(
  a_from, a_to, z_from, z_to: Vector; radii_a, radii_z: tuple[first, last: float]; pieces: int
): float =
  ## Look at gap between two parts at places spread along both, which can only read it wide.
  result = Inf
  for i in 0..pieces:
    for j in 0..pieces:
      let
        (s, t) = (float(i) / float(pieces), float(j) / float(pieces))
        apart = a_from + (a_to - a_from) * s - z_from - (z_to - z_from) * t
      result = min(result, norm(apart) - radii_a.first * (1.0 - s) - radii_a.last * s -
        radii_z.first * (1.0 - t) - radii_z.last * t)


func gapSampled(figure: Figure, pair: Pair, pieces: int): float =
  ## Look at gap between two parts of couple as placed.
  let (a, z) = (figure.capsules[pair.a], figure.capsules[pair.z])
  gapSampled(
    figure.spots[a.a].at, figure.spots[a.z].at, figure.spots[z.a].at, figure.spots[z.z].at,
    (a.radius_a, a.radius_z), (z.radius_a, z.radius_z), pieces)


func airLower(figure: Figure, arm: Arm, part: Lower): float =
  ## Look at gap between forearm or heel of hand and trunk of partner.
  result = Inf
  let a = SPOTS_ARM * ord(arm) + 1 + ord(part)
  for z, on in figure.capsules:
    if on.dancer == arm.dancer or on.part notin TRUNKS: continue
    result = min(result, figure.gapSampled(Pair(a: a, z: z), SAMPLES_PART))


func toCarry(figure: Figure, arm: Arm, size: float): Carry =
  ## Read arm of couple as placed off its own shoulder, outward first.
  let
    chest = figure.chests[arm.dancer]
    shoulder = figure.spots[SPOTS_ARM * ord(arm)].at
  func own(at: Vector): Vector =
    ## Read one joint so.
    let v = (at - shoulder) * (1.0 / size)
    (dot(v, chest.right) * arm.hand, dot(v, chest.fore), dot(v, chest.up))
  (elbow: own(figure.elbow(arm)), wrist: own(figure.wrist(arm)))


func toScoreLed(dance: Dance, stops_each: int): Score =
  ## Read every arm of played dance back as stops, off shoulder that rides with it.
  result = dance.score
  result.kepts = @[]
  for i in 0..<result.stations.len:
    result.stations[i].apart = dance.poses[i][APART]
    for who in Dancer: result.stations[i].waists[who] = dance.poses[i][who.waist]
  for arm in Arm:
    var kept = Kept(arm: arm, firm: FIRM_LED)
    for i in countup(0, dance.poses.high, stops_each):
      kept.stops.add (
        float(i) / result.rate, dance.placed(i).toCarry(arm, result.stature[arm.dancer]))
    kept.stops[^1].time = float(dance.poses.high) / result.rate
    result.kepts.add kept


func trouble(dance: Dance): int =
  ## Count what is wrong anywhere in dance, moment that is blocked weighed as repair weighs it.
  WEIGHT_BLOCKED * dance.blocked.len + dance.strained.len + dance.hasty.len


func turnedOut(upper, fore, neutral, outward: Vector): float =
  ## Read how far forearm is turned about upper arm, in degrees, from one way toward other.
  let
    from_neutral = (neutral - upper * dot(neutral, upper)).unit.get
    to_outward = (outward - upper * dot(outward, upper) -
      from_neutral * dot(outward, from_neutral)).unit.get
  radToDeg(arctan2(dot(fore, to_outward), dot(fore, from_neutral)))


func pain(figure: Figure, arm: Arm): tuple[past: float, name: string] =
  ## Read how far arm goes past what its shoulder, elbow and wrist bear, in degrees, and where.
  ##   Terms are those of clinic, read off points alone: nothing here asks `limits` or solver.
  ##     So edge that is wrong, as one that let arm lie 70 degrees behind chest, fails here.
  func spot(part: Part, count: int): tuple[a, z: Vector] =
    ## Find ends of part of own trunk, `count` such parts passed over.
    var passed = 0
    for capsule in figure.capsules:
      if capsule.arm.isSome or capsule.dancer != arm.dancer or capsule.part != part: continue
      if passed == count: return (figure.spots[capsule.a].at, figure.spots[capsule.z].at)
      inc passed
  let
    (left, right) = (spot(Part.Torso, 0), spot(Part.Torso, 1))
    up = (left.z - left.a).unit.get
    side = (right.a - left.a).unit.get
    ahead = cross(up, side)
    out_side = side * arm.hand
    shoulder = figure.spots[SPOTS_ARM*ord(arm)].at
    upper = (figure.elbow(arm) - shoulder).unit.get
    fore = (figure.wrist(arm) - figure.elbow(arm)).unit.get
    palm = (figure.tip(arm).at - figure.wrist(arm)).unit.get
    behind = radToDeg(arcsin(clamp(-dot(upper, ahead), -1.0, 1.0)))
    height = dot(upper, up)
    bend = radToDeg(arccos(clamp(dot(upper, fore), -1.0, 1.0)))
  result = (-Inf, "")
  template ask(amount: float, name: string) =
    ## Keep what is furthest past its end.
    if amount > result.past: result = (amount, name)
  ask(behind - (if height > -0.1: 47.0 else: 60.0), "arm goes back")
  if behind > 20.0: ask(radToDeg(arcsin(clamp(-dot(upper, out_side), -1.0, 1.0))) - 30.0,
    "arm goes across own back")
  if bend > 20.0:
    if height < -DOWN_HANGING:
      ask(upper.turnedOut(fore, ahead, out_side) - OUT_HANGING, "arm that hangs turns out")
    elif abs(height) < UP_LEVEL and dot(upper, out_side) > 0.0:
      # Clinic reads level arm off forearm level with floor, wherever arm points.
      let level = cross(up, upper) * arm.hand
      ask(upper.turnedOut(fore, level, up) - OUT_LEVEL, "level arm turns out")
  ask(bend - 150.0, "elbow bends")
  if not figure.contact.isFree(arm):
    ask(radToDeg(arccos(clamp(dot(fore, palm), -1.0, 1.0))) - 60.0, "wrist bends")


func layArm(figure: var Figure; pose: var Pose; guide: Guide; arm: Arm; upper, fore: Vector) =
  ## Lay arm by hand, past solver: ways its two links point, in chest's terms.
  let chest = figure.chests[arm.dancer]
  func toRoom(v: Vector): Vector =
    ## Turn way in chest's terms into way in room.
    chest.right * (v.x * arm.hand) + chest.fore * v.y + chest.up * v.z
  for _ in 0..<SHOULDER_ROUNDS:  # Shoulder rides with elbow, so lay arm until both agree.
    let at = figure.spots[SPOTS_ARM*ord(arm)].at + upper.toRoom * UPPER
    pose.setPoint(arm.elbow, at)
    pose.setPoint(arm.wrist, at + fore.toRoom * FORE)
    figure.place(guide.turned, guide.stoops, pose)


proc measure(figure: var Figure, guide: Guide, pose: Pose): Measured =
  ## Measure worst miss of any link's length, least gap, and arm that comes nearest to pain.
  ##   All is read off points alone.
  figure.place(guide.turned, guide.stoops, pose)
  (result.gap, result.past, result.room) = (Inf, -Inf, Inf)
  for arm in Arm:
    let
      (past, name) = figure.pain(arm)
      nearest = figure.roomJoints(pose, arm).worst
      (room, base) = (radToDeg(nearest.room), SPOTS_ARM * ord(arm))
    if past > result.past or room < result.room:
      result.name.add &"`{arm}`: {name}, `{past:.1f}` past; "
      result.name.add &"`{nearest.joint}` has `{room:.1f}` left. "
    (result.past, result.room) = (max(result.past, past), min(result.room, room))
    result.length = max(result.length, abs(
      distance(figure.spots[base].at, figure.elbow(arm)) - UPPER * figure.stature[arm.dancer]))
    result.length = max(result.length, abs(
      distance(figure.elbow(arm), figure.wrist(arm)) - FORE * figure.stature[arm.dancer]))
  for i in 0..<figure.bound:
    let pair = figure.pairs[i]
    if pair.is_let or not figure.isNear(pair, 0.02): continue
    # Take exact gap and sample too: sample reads gap wide, and shares no code with exact one.
    result.gap = min(result.gap, figure.between(pair).gap)
    result.gap = min(result.gap, figure.gapSampled(pair, SAMPLES_PART))


template measured(figure: var Figure, guide: Guide, pose: Pose): tuple[length, gap: float] =
  ## Measure pose, and check that no arm of it hurts, so no law that measures can pass one over.
  ##   Template, since check that fails in routine leaves test that called it marked as passed.
  let read = figure.measure(guide, pose)
  checkpoint read.name
  check read.past < 0.0
  check read.room > 0.0
  (read.length, read.gap)



suite "Internal: Joints of couple":
  test "slope of reach and of roll is what each changes by":
    var
      generator = initRand(1)
      count, count_past = 0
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

      # Hold slope of how far roll is past its ends as well, since ends lean with arm.
      let past = rollPast(upper, fore, MARGIN)
      if past.past < 0.01 or abs(upper.y) < 0.01 or abs(upper.z) < 0.01 or
          abs(upper.z + 0.5) < 0.01: continue  # Leave out where slope turns.
      inc count_past
      let
        past_upper = (rollPast(upper_z, fore, MARGIN).past - rollPast(upper_a, fore, MARGIN).past) /
          (2.0 * STEP_DIFFERENCE)
        past_fore = (rollPast(upper, fore_z, MARGIN).past - rollPast(upper, fore_a, MARGIN).past) /
          (2.0 * STEP_DIFFERENCE)
      if abs(past_upper) > 1e3 or abs(past_fore) > 1e3: continue  # Other end is nearer.
      checkpoint &"upper `{upper}`, fore `{fore}`"
      check abs(past_upper - dot(past.by_upper, by_upper)) < SLOPE_GIVE
      check abs(past_fore - dot(past.by_fore, by_fore)) < SLOPE_GIVE
    check count > ARMS_FLOOR
    check count_past > ARMS_PAST_FLOOR


  test "everyday arms stand inside every end":
    for (name, upper, fore) in [
      ("arm hanging, bent little", (0.10, 0.0, -0.99), (0.0, 0.35, -0.94)),
      ("hand on wheel", (0.25, 0.60, -0.76), (-0.30, 0.90, 0.30)),
      ("hand to own mouth", (0.20, 0.55, -0.81), (-0.45, 0.30, 0.84)),
      ("hand raised to greet", (0.75, 0.40, -0.53), (0.0, 0.20, 0.98)),
      ("hand over own head", (0.55, 0.45, 0.70), (-0.50, -0.10, 0.86)),
      ("hand on own hip", (0.55, -0.35, -0.76), (-0.55, 0.45, -0.70)),
      ("hand on own shoulder", (0.25, 0.75, -0.61), (-0.09, -0.26, 0.96)),
    ]:
      let
        (upper, fore) = (upper.unit.get, fore.unit.get)
        (past_reach, past_roll) = (reach(upper).past, rollPast(upper, fore, 0.0).past)
        bend = arccos(dot(upper, fore))
      checkpoint &"{name}: past reach `{past_reach}`, past roll `{past_roll}`, bent `{bend}`"
      check past_reach <= 0.0
      check past_roll <= 0.0
      check bend <= BEND_UPPER - MARGIN


  test "hand climbs own back as high as dances take it, and never as high as it hurts":
    for (name, upper, fore, hurts) in CLIMBS:
      let past = climb(upper.unit.get, fore.unit.get).past
      checkpoint &"{name}: `{past:.3f}` past"
      check (if hurts: past > 0.0 else: past < -MARGIN)


  test "slope of climb is what it changes by":
    var
      generator = initRand(31)
      count = 0
    for _ in 0..<ARMS_SAMPLED:
      let (upper, fore) = (generator.direction, generator.direction)
      let
        (by_upper, by_fore) = (upper.beside(generator), fore.beside(generator))
        read = climb(upper, fore)
        change_upper = (climb(upper.nudged(by_upper, STEP_DIFFERENCE), fore).past -
          climb(upper.nudged(by_upper, -STEP_DIFFERENCE), fore).past) / (2.0 * STEP_DIFFERENCE)
        change_fore = (climb(upper, fore.nudged(by_fore, STEP_DIFFERENCE)).past -
          climb(upper, fore.nudged(by_fore, -STEP_DIFFERENCE)).past) / (2.0 * STEP_DIFFERENCE)
      inc count
      check abs(change_upper - dot(read.by_upper, by_upper)) < SLOPE_GIVE
      check abs(change_fore - dot(read.by_fore, by_fore)) < SLOPE_GIVE
    check count > ARMS_FLOOR


  test "arm turns out no further than clinic lets it, whichever way it points":
    # Ends lean, so they are read in every direction, and not only where random poses fell.
    var count = 0
    for elevation in -89..17:
      for azimuth in -180..179:
        let
          (rise, round) = (degToRad(float(elevation)), degToRad(float(azimuth)))
          upper: Vector = (cos(rise) * cos(round), cos(rise) * sin(round), sin(rise))
          is_hanging = upper.z < -DOWN_HANGING
          is_level = abs(upper.z) < UP_LEVEL and upper.x > 0.0
        if not (is_hanging or is_level) or upper.reach.past > 0.0: continue
        let
          across = upper.perpendicular
          short = upper.rollUpper.at - upper.roll(across).at
          fore = across.spunBy(upper, cos(short), sin(short))
          turned =
            if is_hanging: upper.turnedOut(fore, (0.0, 1.0, 0.0), (1.0, 0.0, 0.0)) - OUT_HANGING
            else: upper.turnedOut(fore, cross((0.0, 0.0, 1.0), upper), (0.0, 0.0, 1.0)) - OUT_LEVEL
        inc count
        checkpoint &"arm `{elevation}` over level, `{azimuth}` round from side: `{turned:.1f}` past"
        check abs(wrapped(upper.roll(fore).at - upper.rollUpper.at)) < 1e-6
        check turned < 0.0
    check count > 5_000


  test "arm goes no further behind own chest than arms of couple who were captured":
    var
      generator = initRand(8)
      count = 0
      furthest = 0.0
    for _ in 0..<ARMS_SAMPLED:
      let upper = generator.direction
      if reach(upper).past > 0.0 or upper.y > -0.5: continue
      inc count
      furthest = max(furthest, arcsin(-upper.y))
      checkpoint &"arm to `{upper}` is `{radToDeg(arcsin(-upper.y)):.0f}` degrees behind"
      check arcsin(-upper.y) <= behindMost(upper.z) + EDGE_GIVE
    check count > BEHIND_FLOOR
    check radToDeg(furthest) > BEHIND_LEVEL  # Edge refuses no more than it has to.

    # Refuse arms that dislocate: straight back, low as in spin and level.
    for upper in [(0.0, -0.90, -0.44), (0.0, -1.0, 0.0), (0.45, -0.89, 0.0), (0.3, -0.9, -0.3)]:
      checkpoint &"arm to `{upper}`"
      check reach(upper.unit.get).past > 0.0


  test "leg bends its knee one way alone, and turns in its hip no further than socket lets it":
    const down: Vector = (0.0, 0.0, -1.0)

    # Let leg stand, sit, step and squat turned out, as people do.
    for (thigh, shin) in [
        (down, down), ((0.0, 1.0, -0.1), down), ((0.1, 0.4, -0.9), (0.0, -0.3, -0.95)),
        ((0.0, -0.3, -0.95), (0.0, -0.7, -0.7)), ((0.5, 0.7, -0.5), (-0.2, -0.3, -0.9))]:
      checkpoint &"thigh to `{thigh}`, shin to `{shin}`"
      check roomLeg(thigh.unit.get, shin.unit.get) > MARGIN

    # Refuse knee bent backward or aside, thigh past its ends, and heel driven into seat.
    for (thigh, shin) in [
        ((0.0, -0.2, -1.0), (0.0, 0.3, -0.95)), (down, (0.0, 0.5, -0.87)),
        ((0.4, 0.0, -0.9), (-0.4, 0.0, -0.9)), ((0.0, -0.8, -0.6), (0.0, -0.9, -0.4)),
        ((0.9, 0.0, -0.4), (0.9, -0.2, -0.4)), ((-0.7, 0.2, -0.7), (-0.7, 0.0, -0.7)),
        ((0.0, 0.5, -0.87), (0.0, -0.7, 0.7))]:
      checkpoint &"thigh to `{thigh}`, shin to `{shin}`"
      check roomLeg(thigh.unit.get, shin.unit.get) < 0.0


  test "turn of thigh in its hip is read about thigh itself, however far thigh swings":
    # Fold shin of hanging thigh, turn whole leg about thigh, then swing it: turn has to stay.
    for turn in countup(-50, 50, 10):
      for swing in countup(0, 100, 10):
        for heading in [-20, 0, 20]:
          for bend in [30, 60, 90]:
            let
              (t, b) = (degToRad(float(turn)), degToRad(float(bend)))
              (a, h) = (degToRad(float(swing)), degToRad(float(heading)))
              toward: Vector = (sin(h), cos(h), 0.0)
              hinge: Vector = (cos(h), -sin(h), 0.0)
              fold: Vector = (sin(t), -cos(t), 0.0)
              hanging = fold * sin(b) + (0.0, 0.0, -cos(b))
              thigh = toward * sin(a) + (0.0, 0.0, -cos(a))
              shin = hinge * dot(hanging, hinge) + thigh * -hanging.z +
                (toward * cos(a) + (0.0, 0.0, sin(a))) * dot(hanging, toward)
              others = min([
                THIGH_AHEAD - arctan2(thigh.y, -thigh.z), THIGH_BACK + arctan2(thigh.y, -thigh.z),
                THIGH_OUT - arcsin(thigh.x), THIGH_IN + arcsin(thigh.x), KNEE_UPPER - b])
            checkpoint &"turn `{turn}`, swing `{swing}` toward `{heading}`, bend `{bend}`"
            check abs(roomLeg(thigh, shin) - min(others, THIGH_TURN - abs(t))) < 1e-9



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


  test "knee goes ahead of its hip as hips come down, and thigh keeps its length":
    # Leave way thigh points unsaid: knee then goes straight ahead of hip, whatever trunk does.
    var generator = initRand(9)
    for n in 0..<STOOPS_SAMPLED:
      var
        turned, stature: array[Dancer, float]
        stoops: Stoops
      for who in Dancer:
        turned[who] = generator.rand(-PI..PI)
        stature[who] = generator.rand(0.9..1.1)
        stoops[who] = generator.stoop
      var figure = initFigure(default(Contact), stature)
      figure.place(turned, default(Pose))
      let upright = figure.places
      figure.place(turned, stoops, default(Pose))
      for thigh in figure.capsules:
        if thigh.part != Part.Thigh: continue
        let
          (who, down) = (thigh.dancer, stoops[thigh.dancer].down)
          heading = turned.heading(who)
          (knee, hip) = (figure.spots[thigh.a].at, figure.spots[thigh.z].at)
          ahead = dot(knee - hip, (-sin(heading), cos(heading), 0.0))
          aside = dot(knee - hip, (cos(heading), sin(heading), 0.0))
          grown = distance(knee, hip) - distance(upright[thigh.a], upright[thigh.z])
        checkpoint &"sample `{n}`, `{who}` comes down `{down:.3f}`: knee is `{ahead:.3f}` ahead"
        check distance(upright[thigh.z] - (0.0, 0.0, down), hip) < 1e-9
        check ahead > 0.0
        check abs(aside) < 1e-9
        check knee.z < hip.z
        checkpoint &"thigh is `{grown}` longer than upright"
        check abs(grown) < THIGH_GIVE


  test "neck carries head where it is asked to, whichever way chest faces and leans":
    const
      top: Vector = (0.0, 0.0, TOP_HEAD)
      root: Vector = (0.0, 0.0, HEIGHT_NECK)
    var generator = initRand(7)
    for _ in 0..<STOOPS_SAMPLED:
      let
        stoop = generator.stoop
        size = generator.rand(0.9..1.1)
        chest = initFrame(
          generator.rand(-PI..PI), generator.rand(-0.5..0.5), size, stoop, (0.0, 0.0, 0.0))
        head = chest.head(stoop, size)
        (a, z) = (generator.direction * 0.6, generator.direction * 0.6)
      # Hold root of neck still, lengths whole, and lean of head as asked.
      check distance(head.toRoom(root, size), chest.toRoom(root, size)) < 1e-9
      check abs(distance(head.toRoom(a, size), head.toRoom(z, size)) - size * distance(a, z)) < 1e-9
      check abs(arccos(clamp(dot(head.up, chest.up), -1.0, 1.0)) - hypot(stoop.nod, stoop.tilt)) <
        1e-6

    # Hold each way by its sign, in chest's own terms: nod goes ahead, tilt right and look left.
    let chest = initFrame(0.7, 0.2, 1.0, Stoop(ahead: 0.4), (0.0, 0.0, 0.0))
    for (stoop, way) in [
      (Stoop(nod: 0.6), (0.0, 1.0, -1.0)), (Stoop(nod: -0.6), (0.0, -1.0, -1.0)),
      (Stoop(tilt: 0.6), (1.0, 0.0, -1.0)), (Stoop(tilt: -0.6), (-1.0, 0.0, -1.0)),
    ]:
      let moved = chest.toOwn(chest.head(stoop).toRoom(top)) - top
      checkpoint &"`{stoop}` moves top of head by `{moved}`"
      check abs(moved.x) < 1e-9 or moved.x * way[0] > 0.1
      check abs(moved.y) < 1e-9 or moved.y * way[1] > 0.1
      check moved.z * way[2] > 0.0
    check dot(chest.head(Stoop(look: 0.6)).fore, chest.right) < -0.5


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


  test "free hand points where it is asked, as far as wrist bends, and thigh points there too":
    var
      generator = initRand(23)
      desk: Desk
      figure = initFigure([none(Side), none(Side)])
      (reached, stopped) = (0, 0)
    let
      ask = initAsk([none(Side), none(Side)], Level.High)
      pose = desk.stills(figure, ask, 1)[0].pose
      wrist_most = WRIST_UPPER - MARGIN
    figure.place(ask.turned, pose)
    let straight = distance(figure.wrist(Arm.LeadLeft), figure.tip(Arm.LeadLeft).at)
    for _ in 0..<WAYS_SAMPLED:
      var stoops: Stoops = [generator.stoop, generator.stoop]
      for who in Dancer:
        for side in Side:
          (stoops[who].palms[side], stoops[who].legs[side][Bone.Thigh]) =
            (generator.direction, generator.direction)
      figure.place(ask.turned, stoops, pose)
      for arm in Arm:
        let
          chest = figure.chests[arm.dancer]
          asked = stoops[arm.dancer].palms[arm.side]
          way = chest.right * (asked.x * arm.hand) + chest.fore * asked.y + chest.up * asked.z
          fore = (figure.wrist(arm) - figure.elbow(arm)).unit.get
          palm = figure.tip(arm).at - figure.wrist(arm)
          turn = arccos(clamp(dot(fore, way), -1.0, 1.0))
          short = arccos(clamp(dot(palm.unit.get, way), -1.0, 1.0))
        checkpoint &"`{arm}` asked `{radToDeg(turn):.0f}` off forearm," &
            &" stops `{radToDeg(short):.0f}` short"
        check abs(norm(palm) - straight) < 1e-4
        check abs(short - max(0.0, turn - wrist_most)) < 1e-6
        check figure.roomJoints(pose, arm)[Joint.Wrist] > MARGIN - 1e-6
        if turn > wrist_most: inc stopped else: inc reached

        # Read thigh from joint of its hip down, in terms of hips.
        let
          who = arm.dancer
          heading = ask.turned[who] + float(ord(who)) * PI
          right = (cos(heading), sin(heading), 0.0)
          ahead = (-sin(heading), cos(heading), 0.0)
          leg = figure.leg(stoops, who, arm.side)
          thigh = leg.knee - leg.hip
          leads = stoops[who].legs[arm.side][Bone.Thigh]
        check distance(
          thigh.unit.get,
          right * (leads.x * arm.hand) + ahead * leads.y + (0.0, 0.0, leads.z)) < 1e-9
    checkpoint &"`{reached}` ways were reached, `{stopped}` were not"
    check min(reached, stopped) >= WAYS_FLOOR


  test "free arm stands where it is told to, and comfort draws one that nothing tells of":
    var
      generator = initRand(29)
      desk: Desk
      figure = initFigure([none(Side), none(Side)])
      (count_told, count_drawn) = (0, 0)
    let
      ask = initAsk([none(Side), none(Side)], Level.High)
      still = desk.stills(figure, ask, 1)[0].pose
    var guide = ask.guide
    check guide.told == default(array[Arm, float])  # Nothing tells of arm of still or of turn.
    guide.apart = 1.5  # Partner stands beyond reach.
    guide.is_placed = true
    for _ in 0..<TELLINGS_SAMPLED:
      # Lay arm inside each end, and well outside own body, so that only comfort can move it.
      let
        (upper, fore) = (generator.direction, generator.direction)
        bend = arccos(clamp(dot(upper, fore), -1.0, 1.0))
        elbow = upper * UPPER
        wrist = elbow + fore * FORE
      if -reach(upper).past < 2.0 * MARGIN or bend > BEND_UPPER - 2.0 * MARGIN: continue
      if bend < 2.0 * BEND_SHOWN: continue
      if rollInside(roll(upper, fore).at, upper).by < 2.0 * MARGIN: continue
      if min(elbow.x, wrist.x) < 0.1: continue
      inc count_told
      let arm = Arm(generator.rand(ord(Arm.high)))
      var
        offs: array[bool, float]
        pose = still
      # Start told arm from where comfort holds it, since far start can stop at end of joint.
      for is_told in [false, true]:
        guide.carry[arm] = (elbow, wrist)
        guide.firm_carry[arm] = FIRM_LED
        guide.told[arm] = float(is_told)
        pose = desk.settle(figure, guide, pose, pose).pose
        figure.place(guide.turned, guide.stoops, pose)
        let
          chest = figure.chests[arm.dancer]
          shoulder = figure.spots[SPOTS_ARM*ord(arm)].at
        for (stands, told) in [(figure.elbow(arm), elbow), (figure.wrist(arm), wrist)]:
          let want = shoulder + chest.right * (told.x * arm.hand) + chest.fore * told.y +
            chest.up * told.z
          offs[is_told] = max(offs[is_told], distance(stands, want))
      guide.carry[arm] = CARRY_HANG
      guide.firm_carry[arm] = FIRM_CARRY
      guide.told[arm] = 0.0
      checkpoint &"`{arm}` told `{upper}`, `{fore}`: `{offs[true]:.5f}` off," &
          &" and `{offs[false]:.5f}` where comfort draws it"
      check offs[true] < TELLING_MISS
      if offs[false] > TELLING_DRAWN: inc count_drawn
    checkpoint &"`{count_told}` arms were told, and comfort drew `{count_drawn}`"
    check count_told >= TELLINGS_FLOOR
    check count_drawn >= count_told div 2


  test "every part of one dancer is kept from every part of other":
    # List cannot leave pair out in silence: legs were left out once, and passed through each other.
    #   Pair that may touch, or that is asked for less room, is as good as left out.
    let figure = initFigure([none(Side), none(Side)])
    var
      is_kept: array[32, array[32, bool]]
      count = 0
    check figure.bound == figure.pairs.len
    for i in 0..<figure.bound:
      let pair = figure.pairs[i]
      is_kept[pair.a][pair.z] = not pair.is_let and pair.gap >= GAP_SKIN
      if figure.capsules[pair.a].dancer != figure.capsules[pair.z].dancer: inc count
    check count == 256
    for a in 0..<figure.capsules.len:
      for z in a + 1 ..< figure.capsules.len:
        let (first, second) = (figure.capsules[a], figure.capsules[z])
        if first.dancer == second.dancer: continue
        checkpoint &"`{first.part}` of `{first.dancer}` and `{second.part}` of `{second.dancer}`"
        check is_kept[a][z]


  test "stoop half way asks for what lies between, hands and legs too":
    var generator = initRand(9)
    for _ in 0..<STOOPS_SAMPLED:
      var stoops = [generator.stoop, generator.stoop]
      for k in 0..1:
        for side in Side:
          stoops[k].palms[side] = generator.direction
          for bone in Bone: stoops[k].legs[side][bone] = generator.direction
      let middle = stoops[0].between(stoops[1], 0.5)
      check middle.ahead == (stoops[0].ahead + stoops[1].ahead) * 0.5
      check middle.look == (stoops[0].look + stoops[1].look) * 0.5
      for side in Side:
        var ways = @[(middle.palms[side], stoops[0].palms[side], stoops[1].palms[side])]
        for bone in Bone:
          ways.add (
            middle.legs[side][bone], stoops[0].legs[side][bone], stoops[1].legs[side][bone])
        for (at, a, z) in ways:
          check abs(norm(at) - 1.0) < 1e-12
          check abs(dot(at, a) - dot(at, z)) < 1e-9
          check dot(at, a) >= dot(a, z) - 1e-9

      # Leave out way that neither asks for, and keep one that other alone asks for.
      var plain = stoops[1]
      plain.palms[Side.Left] = (0.0, 0.0, 0.0)
      check distance(
        stoops[0].between(plain, 0.5).palms[Side.Left], stoops[0].palms[Side.Left]) < 1e-12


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
              shoulder = frame.toOwn(figure.spots[SPOTS_ARM*ord(arm)].at)
              (elbow, wrist) = (frame.toOwn(figure.elbow(arm)), frame.toOwn(figure.wrist(arm)))
            var (upper, fore) = (elbow - shoulder, wrist - elbow)
            upper.x *= arm.hand
            fore.x *= arm.hand
            check reach(upper.unit.get).past < 0.0
            check rollPast(upper.unit.get, fore.unit.get, 0.0).past <= 0.0



  test "arm that would hurt is refused by its joint, and solver asked for it stops short":
    # Lay each arm by hand: ways its two links point, in chest's terms, and joint that refuses it.
    #   Solver asked for it by score stops short, and stands, with each of four arms.
    for (name, upper, fore, joint) in [
      ("arm straight back, as in spin", (0.0, -0.90, -0.44), (0.2, -0.1, 0.97), Joint.Reach),
      ("level arm behind chest", (0.35, -0.94, 0.0), (0.9, 0.3, 0.3), Joint.Reach),
      ("arm across own back", (-0.75, -0.55, -0.37), (-0.8, 0.1, 0.6), Joint.Reach),
      ("raised arm behind head", (0.0, -0.45, 0.89), (0.0, -0.7, -0.7), Joint.Reach),
      ("hanging arm turned out", (0.05, 0.0, -1.0), (0.93, -0.37, 0.0), Joint.Roll),
      ("arm back and turned out", (0.3, -0.6, -0.74), (0.95, 0.1, 0.3), Joint.Roll),
      ("level arm turned under", (1.0, 0.0, 0.0), (0.0, -0.3, -0.95), Joint.Roll),
      ("elbow folded whole", (0.1, 0.6, -0.79), (-0.1, -0.75, 0.65), Joint.Bend),
    ]:
      var
        desk: Desk
        figure = initFigure(default(Hold))
        stood = 0
      for arm in Arm:
        let
          ask = initAsk(default(Hold), Level.Low)
          still = desk.stills(figure, ask, 1)[0].pose
          (upper, fore) = (upper.unit.get, fore.unit.get)
        # Ask for it by score, as firmly as arm is ever taken: arm stops short, and stands.
        var guide = ask.guide
        guide.firm_carry[arm] = FIRM_LED
        guide.carry[arm] = (elbow: upper * UPPER, wrist: upper * UPPER + fore * FORE)
        let settled = desk.settle(figure, guide, still, still)
        checkpoint &"{name}, `{arm}`: `{desk.miss}`"
        if settled.is_standing:
          inc stood
          discard figure.measured(guide, settled.pose)

        # Put it there by hand, past solver: joint that hurts is named.
        var pose = settled.pose
        figure.place(guide.turned, guide.stoops, pose)
        figure.layArm(pose, guide, arm, upper, fore)
        let room = figure.roomJoints(pose, arm)
        checkpoint &"{name}, `{arm}`: {room}"
        check room[joint] < 0.0
        check room.worst.room <= room[joint]
      checkpoint &"{name}: `{stood}` arms stand"
      check stood == ord(Arm.high) + 1


  test "neck that would hurt is refused in still pose and in dance, and easy one stands":
    # Ask neck by score, in degrees ahead, to right and turned left: solver cannot ease it.
    var
      desk: Desk
      figure = initFigure(default(Hold))
    let
      ask = initAsk(default(Hold), Level.Low)
      still = desk.stills(figure, ask, 1)[0].pose
    for (nod, tilt, look, stands) in [
      (40.0, 0.0, 0.0, true), (-70.0, 0.0, 0.0, true), (0.0, 38.0, 0.0, true),
      (0.0, 0.0, 75.0, true), (0.0, 0.0, -75.0, true), (20.0, 0.0, -60.0, true),
      (60.0, 0.0, 0.0, false), (-90.0, 0.0, 0.0, false), (0.0, 55.0, 0.0, false),
      (0.0, -55.0, 0.0, false), (0.0, 0.0, 95.0, false), (0.0, 0.0, -95.0, false),
      (0.0, 40.0, 70.0, false), (45.0, 0.0, 70.0, false),  # Neither end alone refuses these.
    ]:
      for who in Dancer:
        var guide = ask.guide
        guide.stoops[who].nod = degToRad(nod)
        guide.stoops[who].tilt = degToRad(tilt)
        guide.stoops[who].look = degToRad(look)
        let settled = desk.settle(figure, guide, still, still)
        checkpoint &"`{who}` nods `{nod}`, tilts `{tilt}`, looks `{look}`: `{desk.miss}`"
        check settled.is_standing == stands

    # Turn one head too far for part of dance: those moments are listed, and no other.
    var score = SCORE_SWAP
    for i in 100..120: score.stations[i].stoops[Dancer.Follow].look = degToRad(95.0)
    let dance = score.play
    checkpoint &"strained at `{dance.strained}`"
    check dance.strained == toSeq(100..120)


  test "hand that rests touches skin, with no air and nothing inside, all over body and arms":
    # Turn partner so that each place faces hand, and ask same place upright and bent.
    var
      desk: Desk
      places: seq[tuple[place: Place, turned: float]]
      free = initFigure(default(Hold))
      (count, count_limb) = (0, 0)
    let
      ask = initAsk(default(Hold), Level.Low)
      still = desk.stills(free, ask, 1)[0].pose
    for n in 0..<BEARINGS_TOUCHED:
      let bearing = TAU * float(n) / float(BEARINGS_TOUCHED)
      for height in [0.90, 1.0, 1.15, 1.30, 1.46]:
        places.add (initPlace(bearing, height), -bearing)
    for side in Side:
      for way in [(0.0, 0.0, 1.0), (0.0, 0.7, 0.7), (0.0, -0.7, 0.7)]:
        places.add (initPlace(side, way), (if way[1] < 0.0: PI else: 0.0))
      for along in [0.3, 0.6, 0.9, 1.2, 1.5, 1.8]:
        for way in [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.7, 0.7, 0.0), (0.0, 0.5, 0.9)]:
          places.add (initPlace((side, along), way), 0.0)
    for (place, turned) in places:
      for stoop in [Stoop(), Stoop(ahead: 0.25, aside: 0.1, down: 0.05, nod: 0.2)]:
        for arm in [Arm.LeadLeft, Arm.LeadRight]:
          var contact: Contact
          contact.rests[arm] = some(place.site)
          var
            figure = initFigure(contact)
            guide = ask.guide
            air = Inf
          guide.turned[Dancer.Follow] = turned
          guide.stoops[Dancer.Follow] = stoop
          guide.depth[arm] = DEPTH_LAID
          let settled = desk.settle(figure, guide, still, still)
          if not settled.is_standing: continue
          inc count
          if place.limb.isSome: inc count_limb
          let (length, gap) = figure.measured(guide, settled.pose)
          for z, part in figure.capsules:
            if part.dancer != Dancer.Follow: continue
            air = min(air, figure.gapSampled(Pair(a: SPOTS_ARM * ord(arm) + 2, z: z), SAMPLES_PART))
          checkpoint &"`{arm}` on `{place}`, partner turned `{radToDeg(turned):.0f}`, bent " &
            &"`{stoop.ahead}`: air `{air}`, gap `{gap}`, length `{length}`"
          check length < LENGTH_MISS
          check gap > 0.0
          check air < AIR_MOST
    checkpoint &"`{count}` stand, `{count_limb}` of them on arm, of `{places.len * 4}`"
    check count > places.len * 3
    check count_limb > 100


  test "hand closed round wrist may touch that hand, and hand laid further up arm may touch none":
    for side in Side:
      for (along, count_seen) in [(0.8, 0), (1.2, 0), (1.6, 0), (1.8, 1), (1.95, 1)]:
        var
          contact: Contact
          count = 0
        contact.rests[Arm.LeadRight] = some(initPlace((side, along), (0.0, 1.0, 0.0)).site)
        let figure = initFigure(contact)
        for i in 0..<figure.bound:
          let pair = figure.pairs[i]
          if not pair.is_let: continue
          inc count
          checkpoint &"at `{along}` of `{side}` arm, `{pair.a}` may touch `{pair.z}`"
          for part in [pair.a, pair.z]:
            check figure.capsules[part].part == Part.Hand
            check figure.capsules[part].arm.get in {Arm.LeadRight, arm(Dancer.Follow, side)}
        checkpoint &"`{count}` pairs may touch at `{along}`, not `{count_seen}`"
        check count == count_seen


  test "arm bent little, and turned past its end, is refused wherever it is laid":
    # Lay arms at random with roll near either end, where elbow bent little hides most of it.
    var
      generator = initRand(23)
      desk: Desk
      (count_past, count_alone, count_inside) = (0, 0, 0)
      figure = initFigure(default(Hold))
    let
      ask = initAsk(default(Hold), Level.Low)
      still = desk.stills(figure, ask, 1)[0].pose
    for n in 0..<ARMS_SAMPLED:
      let
        arm = Arm(generator.rand(ord(Arm.high)))
        upper = generator.direction
        bend = generator.rand(BENDS_LITTLE)
        turn = generator.rand(-ROLL_NEAR..ROLL_NEAR)
        is_out = generator.rand(1.0) < 0.5
      if reach(upper).past > -MARGIN: continue
      let
        # Find forearm that shows roll asked for: turn one about upper arm by what it lacks.
        side = upper.beside(generator)
        start = roll(upper, side).at
        at = (if is_out: rollUpper(upper).at else: rollLower(upper).at) + degToRad(turn)
        across = cross(upper, side)
        fore = upper * cos(degToRad(bend)) +
          (side * cos(at - start) + across * sin(at - start)) * sin(degToRad(bend))
      var pose = still
      figure.place(ask.guide.turned, ask.guide.stoops, pose)
      figure.layArm(pose, ask.guide, arm, upper, fore)
      let
        inside = radToDeg(min(rollInside(roll(upper, fore).at, upper).by, -climb(upper, fore).past))
        room = radToDeg(figure.roomJoints(pose, arm)[Joint.Roll])
        judged = desk.settle(figure, ask.guide, pose, pose, steps_most = 0)
      checkpoint &"arm `{n}`, bent `{bend:.1f}`: `{inside:.1f}` inside, room `{room:.1f}`, " &
        &"`{desk.miss}`"
      if bend < radToDeg(settle.BEND_SHOWN):
        check room > 180.0  # Arm that is all but straight shows no roll to judge.
        continue
      check abs(room - inside) < 1e-6
      if inside > 0.0:
        inc count_inside
        continue
      inc count_past
      if desk.miss.worst == Limit.Roll: inc count_alone
      check not judged.is_standing
    checkpoint &"past `{count_past}`, by roll `{count_alone}`, inside `{count_inside}`"
    check count_past > LAID_FLOOR
    check count_alone > LAID_FLOOR
    check count_inside > LAID_FLOOR


  test "hand that climbs own back is refused by its joint, and by solver, on either arm":
    var
      desk: Desk
      figure = initFigure(default(Hold))
    let
      ask = initAsk(default(Hold), Level.Low)
      still = desk.stills(figure, ask, 1)[0].pose
    for (name, upper, fore, hurts) in CLIMBS:
      for arm in Arm:
        var pose = still
        figure.place(ask.guide.turned, ask.guide.stoops, pose)
        figure.layArm(pose, ask.guide, arm, upper.unit.get, fore.unit.get)
        let
          room = radToDeg(figure.roomJoints(pose, arm)[Joint.Roll])
          judged = desk.settle(figure, ask.guide, pose, pose, steps_most = 0)
        checkpoint &"{name}, `{arm}`: room `{room:.1f}`, `{desk.miss}`"
        check (room < 0.0) == hurts
        if hurts: check not judged.is_standing


  test "pose that couple change at random hurts no arm wherever solver says it stands":
    # Ask for what nobody would: any facing, bend and height, and each arm drawn any way at all.
    var
      generator = initRand(17)
      desk: Desk
      stood, refused = 0
    proc way(): Vector =
      ## Draw direction, each as likely as other.
      let
        (up, turn) = (generator.rand(-1.0..1.0), generator.rand(-PI..PI))
        out_by = sqrt(1.0 - up * up)
      (out_by * cos(turn), out_by * sin(turn), up)
    for (name, hold) in HOLDS:
      let
        ask = initAsk(hold, Level.High)
        figure_still = initFigure(hold)
      var figure = figure_still
      let still = desk.stills(figure, ask, 1)[0].pose
      for k in 0..<ASKS_CHANGED:
        var guide = ask.guide
        for link in Side: (guide.floor[link], guide.ceiling[link]) = (0.3, 2.2)
        for who in Dancer:
          guide.turned[who] += generator.rand(-PI..PI)
          guide.stoops[who] = Stoop(
            ahead: degToRad(generator.rand(-20.0..45.0)),
            aside: degToRad(generator.rand(-25.0..25.0)),
            down: generator.rand(0.0..0.2))
        for arm in Arm:
          let (upper, fore) = (way(), way())
          guide.carry[arm] = (elbow: upper * UPPER, wrist: upper * UPPER + fore * FORE)
          guide.firm_carry[arm] = if generator.rand(1.0) < 0.5: FIRM_LED else: FIRM_CARRY
        figure = figure_still
        let settled = desk.settle(figure, guide, still, still)
        if not settled.is_standing:
          inc refused
          continue
        inc stood
        checkpoint &"{name}, ask `{k}`: `{desk.miss}`"
        let (length, gap) = figure.measured(guide, settled.pose)
        check length < LENGTH_MISS
        check gap > 0.0
    checkpoint &"`{stood}` stood, `{refused}` were refused"
    check stood >= STOOD_LEAST


suite "Internal: Couple in motion":
  test "gap between two tapered parts is least of all along both":
    var generator = initRand(5)
    for n in 0..<PARTS_SAMPLED:
      let
        (a_from, z_from) = (generator.direction * 0.3, generator.direction * 0.3)
        a_to = a_from + generator.direction * generator.rand(0.1..0.3)
        beside = (a_to - a_from) * generator.rand(-1.5..1.5) + generator.direction * 0.003
        across = generator.direction * generator.rand(0.1..0.3)
        # Lay every other pair near side by side, where thick end tells most.
        z_to = z_from + (if n mod 2 == 0: beside else: across)
        radii_a = (first: generator.rand(0.02..0.06), last: generator.rand(0.02..0.06))
        radii_z = (first: generator.rand(0.02..0.12), last: generator.rand(0.02..0.12))
      if distance(z_from, z_to) < 0.02: continue
      let
        gap = between(a_from, a_to, z_from, z_to, radii_a, radii_z).gap
        seen = gapSampled(a_from, a_to, z_from, z_to, radii_a, radii_z, 40)
      checkpoint &"pair `{n}`: gap `{gap}`, sampled `{seen}`"
      check gap <= seen + 1e-9
      check seen - gap < 0.005  # Places stand 7.5 mm apart at most, so half of that each way.

    # Lay forearm along own chest, wrist 1 mm nearer: thick end is 8 mm inside, and once read clear.
    let laid = between(
      (0.1580, 0.0, 1.20), (0.1570, 0.0, 0.95), (0.0, 0.0, 0.95), (0.0, 0.0, 1.25),
      (0.042, 0.030), (0.124, 0.124))
    check laid.gap < -0.0075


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
      var
        equations: Equations
        rooms: Rooms
      equations.weigh(figure, rooms, ask.guide, first, first, 0.0)
      let places_first = figure.places
      figure.place(ask.turned, last)
      let
        places_last = figure.places
        clearance = clearance(figure, places_first, places_last)
      check isClear(figure, rooms, places_first, places_last) == clearance.is_clear
      var gap = Inf
      for k in 0..SAMPLES_STRETCH:
        let share = float(k) / SAMPLES_STRETCH
        for i in 0..<places_first.len:
          figure.spots[i].at = places_first[i] * (1.0 - share) + places_last[i] * share
        for capsule in figure.capsules.mitems:
          let (a, z) = (figure.spots[capsule.a].at, figure.spots[capsule.z].at)
          capsule.middle = (a + z) * 0.5
          capsule.reach = 0.5 * distance(a, z) + max(capsule.radius_a, capsule.radius_z)
        for i in 0..<figure.bound:
          let pair = figure.pairs[i]
          if pair.is_let or not figure.isNear(pair, 0.0): continue
          gap = min(gap, figure.gapSampled(pair, SAMPLES_PART))
      if clearance.is_clear:
        inc count_clear
        check gap > 0.0
      if gap < 0.0:
        inc count_met
        check not clearance.is_clear
    checkpoint &"clear `{count_clear}`, met `{count_met}`"
    check count_clear > STRETCHES_FLOOR
    check count_met > STRETCHES_FLOOR


  test "pair passed over for its room is one that measuring would not have pressed":
    # Move couple step by step, and weigh and prove each step with rooms kept and with none.
    let
      hold: Hold = [some(Side.Right), some(Side.Left)]
      ask = hold.initAsk(Level.Above).turnedBy(Dancer.Follow, PI)
    var
      generator = initRand(4)
      desk: Desk
      figure = initFigure(hold)
      rooms: Rooms
      pose = desk.stills(figure, ask, 1)[0].pose
      places = figure.places
      (count_far, count_met) = (0, 0)
    figure.place(ask.turned, pose)
    places = figure.places
    for i in 0..<ROOMS_SAMPLED:
      var
        rooms_none: Rooms
        kept, plain: Equations
      let reach = if i mod 10 == 0: 0.1 else: 0.004
      for q in 0..<SIZE: pose[q] += generator.rand(-reach..reach)
      kept.weigh(figure, rooms, ask.guide, pose, pose, 0.0)
      plain.weigh(figure, rooms_none, ask.guide, pose, pose, 0.0)
      check kept.cost == plain.cost
      check kept.broken == plain.broken
      check kept.slope == plain.slope
      for pair in 0..<figure.bound:
        if rooms.isFar(pair, figure.pairs[pair].gap): inc count_far
      let
        with_rooms = clearance(figure, rooms, places, figure.places)
        without = clearance(figure, places, figure.places)
      check with_rooms.is_clear == without.is_clear
      check isClear(figure, rooms, places, figure.places) == without.is_clear
      if not without.is_clear: inc count_met
      if without.is_clear: check with_rooms.gap == without.gap
      places = figure.places
    checkpoint &"passed over `{count_far}`, met on `{count_met}` stretches"
    check count_far > ROOMS_SAMPLED * figure.bound div 2
    check count_met > ROOMS_SAMPLED div 20


  test "least gap of stretch is least of every pair, near or far":
    # Pair was passed over once where its balls stood apart, though it was nearest one there was.
    var
      generator = initRand(10)
      figure = initFigure(Contact())
      count = 0
    let ask = Ask(hold: [none(Side), none(Side)])
    for i in 0..<STRAYS_SAMPLED:
      var (first, last) = (laid(ask, layout(ask, i mod 8)), default(Pose))
      for q in 0..<SIZE:
        first[q] += generator.rand(-0.15..0.15)
        if q == APART: first[q] = generator.rand(0.6..1.2)
        last[q] = first[q] + generator.rand(-0.005..0.005)
      figure.place(ask.turned, first)
      let places = figure.places
      figure.place(ask.turned, last)
      let proved = clearance(figure, places, figure.places)
      if not proved.is_clear: continue
      inc count
      var least = Clearance(is_clear: true, gap: Inf)
      for pair in 0..<figure.bound:
        if not figure.pairs[pair].is_let: figure.clearance(pair, places, figure.places, least)
      check proved.gap == least.gap
    check count > STRAYS_SAMPLED div 20


  test "room kept in one contact holds in next one, which asks for other gaps":
    # Hand that is about to land may come nearer, so room read then was once too wide after.
    var
      generator = initRand(8)
      figures: array[2, Figure]
      count = 0
    let
      site = initPlace(degToRad(180.0), 1.15).site
      ask = Ask(hold: [none(Side), none(Side)], turned: [0.0, 0.0])
    figures[0] = initFigure(Contact(lands: [some(site), none(Site), none(Site), none(Site)]))
    figures[1] = initFigure(Contact())
    let pose_first = laid(ask, layout(ask, 0))
    for i in 0..<ROOMS_SAMPLED:
      var
        rooms, rooms_none: Rooms
        kept, plain: Equations
        pose = pose_first
      let arm = Arm.LeadLeft
      for q in 0..<SIZE: pose[q] += generator.rand(-0.02..0.02)
      let
        back = figures[1].chests[Dancer.Follow].root
        near = back +
          (generator.rand(-0.2..0.2), generator.rand(-0.2..0.2), generator.rand(0.1..0.4))
      pose.setPoint(arm.wrist, near)
      kept.weigh(figures[0], rooms, ask.guide, pose, pose, 0.0)
      kept.weigh(figures[1], rooms, ask.guide, pose, pose, 0.0)
      plain.weigh(figures[1], rooms_none, ask.guide, pose, pose, 0.0)
      check kept.cost == plain.cost
      if plain.cost > 0.0: inc count
    check count > ROOMS_SAMPLED div 2


  test "slope of gaps half way between two moments is what each of them changes by":
    # Pull two moments of one chain close, so parts between them are too near.
    let
      hold: Hold = [some(Side.Right), some(Side.Left)]
      ask = hold.initAsk(Level.Above)
      (first, last) = (ask.turnedBy(Dancer.Follow, 1.0), ask.turnedBy(Dancer.Follow, 1.3))
    var
      (pose_a, pose_z) = (laid(first, layout(first, 0)), laid(last, layout(last, 0)))
      figure = initFigure(hold)
      count_slopes = 0

    proc middle(figure: var Figure, a, z: Pose): Equations =
      ## Weigh gaps half way, with no room known.
      var rooms: Rooms
      result.weighMiddle(figure, rooms, first.guide, last.guide, a, z)

    (pose_a[APART], pose_z[APART]) = (APART_PRESSED, APART_PRESSED)
    let equations = figure.middle(pose_a, pose_z)
    check equations.cost > 0.0
    for q in 0..<SIZE:
      var (less, more) = (pose_a, pose_a)
      less[q] -= STEP_DIFFERENCE
      more[q] += STEP_DIFFERENCE
      # Half of slope is moment's own, and cost is twice what slope is taken of.
      let slope = (figure.middle(more, pose_z).cost - figure.middle(less, pose_z).cost) /
        (4.0 * STEP_DIFFERENCE)
      checkpoint &"freedom `{q}`: `{slope}`, `{0.5 * equations.slope[q]}`"
      check abs(slope - 0.5 * equations.slope[q]) < SLOPE_GIVE * (1.0 + abs(slope))
      if abs(slope) > SLOPE_GIVE: inc count_slopes
    check count_slopes > 0


  test "slope of push beside head is what it changes by":
    # Put grip whole way behind line of head, where push is as firm as it gets.
    var count_slopes = 0
    for arm in Arm:
      let
        link = arm.side
        ask = Ask(hold: [some(Side.Left), some(Side.Right)], turned: [0.3, -0.2])
      for way in [-1.0, 1.0]:
        var
          figure = initFigure(ask.hold)
          pose = laid(ask, layout(ask, 0))
        figure.place(ask.turned, pose)
        pose.setPoint(link.grip,
          figure.chests[arm.dancer].toRoom((0.02, -2.0 * BEHIND_HEAD, HEIGHT_BEND + 0.4)))

        proc pushed(pose: Pose): Equations =
          ## Weigh push alone.
          figure.place(ask.turned, pose)
          result.weighBeside(figure, pose, arm, link.grip, way)

        let equations = pose.pushed
        check equations.cost > 0.0
        for q in 0..<SIZE:
          var (less, more) = (pose, pose)
          less[q] -= STEP_DIFFERENCE
          more[q] += STEP_DIFFERENCE
          # Cost is twice what slope is taken of.
          let slope = (more.pushed.cost - less.pushed.cost) / (4.0 * STEP_DIFFERENCE)
          checkpoint &"`{arm}`, way `{way}`, freedom `{q}`: `{slope}`, `{equations.slope[q]}`"
          check abs(slope - equations.slope[q]) < SLOPE_GIVE * (1.0 + abs(slope))
          if abs(slope) > SLOPE_GIVE: inc count_slopes
    check count_slopes > 0


  test "chain asked to stop between two half turns goes there, through states it passes":
    for (name, hold) in HOLDS:
      if not hold.isTwo: continue
      for who in Dancer:
        let route = walk(hold.initAsk(Level.Above), who, 1.25 * PI)
        checkpoint &"{name}, {who}: `{route.poses.len}` moments, gap `{route.gap}`"
        check route.is_whole
        check route.gap > 0.0
        var figure = initFigure(hold)
        for i, pose in route.poses: discard figure.measured(route.guides[i], pose)
        figure.place(route.guides[MOMENTS_TURN div 2].turned, route.poses[MOMENTS_TURN div 2])
        check figure.crossings.signed == 1
        check figure.crossings.all == 1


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
        let is_swan = hold.isSame and who == Dancer.Follow
        check route.weighed < (if is_swan: WEIGHED_SWAN else: WEIGHED_MOST) * halves
        if is_swan:
          # Turn back out of swan is same turn, so it costs no more.
          let back = walk(route.ask.turnedBy(who, float(halves) * PI), who, -float(halves) * PI)
          checkpoint &"back out of swan, weighed `{back.weighed}`"
          check back.is_whole
          check back.weighed < WEIGHED_SWAN * halves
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


  test "of two routes, kept one is taken, then further one, and cheaper one only at last":
    func route(moments: int, cost: float, is_kept: bool): Route =
      ## Make route of so many moments.
      Route(poses: newSeq[Pose](moments), cost: cost, is_kept: is_kept)
    for (better, worse) in [
        (route(9, 5.0, true), route(12, 1.0, false)),
        (route(12, 5.0, true), route(9, 1.0, true)),
        (route(9, 1.0, true), route(9, 5.0, true)),
        (route(9, 1.0, false), route(12, 5.0, false)),
        (route(1, 1e6, false), Route(cost: Inf))]:
      check better.isBetter(worse)
      check not worse.isBetter(better)
      check not better.isBetter(better)

    # Search once let shorter route in where it cost less, and this turn ended at 1.26.
    let turned = walk([some(Side.Left), none(Side)].initAsk(Level.High), Dancer.Lead, -2.0 * TAU)
    check turned.is_kept
    check float(turned.poses.high) / MOMENTS_TURN > 1.35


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
          var figure = initFigure(hold)
          for i, pose in route.poses:
            let (length, gap) = figure.measured(route.guides[i], pose)
            checkpoint &"moment `{i}`: length `{length}`, gap `{gap}`"
            check length < LENGTH_MISS
            check gap > 0.0



suite "Internal: Dance":
  test "swap, turn and block are played clear, by two dancers of two sizes":
    let dance = SCORE_SWAP.play
    check dance.gap > 0.0
    checkpoint &"blocked at `{dance.blocked}`, strained at `{dance.strained}`"
    check dance.blocked.len == 0
    check dance.strained.len == 0
    check dance.hasty.len == 0
    for i in 0..<dance.poses.len:
      var figure = dance.figure(i)
      let (length, gap) = figure.measured(dance.guides[i], dance.poses[i])
      checkpoint &"moment `{i}`: length `{length}`, gap `{gap}`"
      check length < LENGTH_MISS
      check gap > 0.0


  test "first moment is proved again as stretch from it is played again":
    # Nothing leads to it, so repair once left word that it is blocked standing for ever.
    var
      desk: Desk
      dance = SCORE_SWAP.play
    let gap = dance.gaps[0]
    (dance.gaps[0], dance.is_clear[0]) = (-1.0, false)
    desk.replay(dance, (first: 0, last: 30))
    check dance.is_clear[0]
    check abs(dance.gaps[0] - gap) < LENGTH_MISS

    # Push wrist into partner, so proof has to refuse that moment too.
    dance.poses[0].setPoint(Arm.LeadLeft.wrist, dance.placed(0).chests[Dancer.Follow].root)
    dance.prove(0)
    check not dance.is_clear[0]


  test "hand on partner's back stays there as both move":
    let dance = SCORE_SWAP.play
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

      # Read place in terms of partner, since reach alone holds wherever hand lies.
      let own = figure.chests[Dancer.Follow].toOwn(hand, figure.stature[Dancer.Follow])
      checkpoint &"hand lies at `{radToDeg(arctan2(-own.x, own.y)):.0f}` degrees, `{own.z:.2f}` up"
      check abs(arctan2(-own.x, own.y) - BEARING_SWAP) < BEARING_MISS
      check abs(own.z - HEIGHT_SWAP) < LENGTH_MISS
    check count == 48


  test "joined hands lie palm to palm where score says so, and stay against body that seats them":
    let
      score = SCORE_SEATED
      dance = score.play
    checkpoint &"blocked at `{dance.blocked}`, strained at `{dance.strained}`"
    check dance.blocked.len == 0
    check dance.strained.len == 0
    var (count_palm, count_seat) = (0, 0)
    for i in 0..<dance.poses.len:
      let
        time = float(i) / score.rate
        figure = dance.placed(i)
        is_palm = time in 1.0..2.0
      if min(abs(time - 1.0), abs(time - 2.0)) < 0.3: continue  # Hands pass from one to other.
      for arm in [Arm.LeadLeft, Arm.FollowRight]:
        let deep = distance(figure.wrist(arm), figure.tip(arm).at) / score.stature[arm.dancer]
        checkpoint &"`{arm}` is held `{deep:.3f}` deep at `{time:.2f}`"
        check abs(deep - (if is_palm: 0.095 else: 0.14)) < DEPTH_SOFT
      if is_palm: inc count_palm
      if time notin 1.3..1.7: continue
      let own = figure.chests[Dancer.Lead].toOwn(
        figure.tip(Arm.LeadLeft).at, score.stature[Dancer.Lead])
      checkpoint &"hands stand at `{own.x:.3f}`, `{own.y:.3f}`, `{own.z:.3f}` of lead"
      check distance(own, (0.0, 0.2, 1.2)) < 0.05
      inc count_seat
    check count_palm > 20
    check count_seat > 20


  test "hand that is held as it lies on body touches it, though other hand has no rest there":
    # Two joined hands end at one point: where other one kept its own gap, both stood off skin.
    const thick = RADIUS_HAND * 1.04 + GAP_TOUCH
    let place = initPlace(0.0, 1.2)
    var score = SCORE_SEATED
    score.seateds = @[Seated(link: Side.Left, stops: @[
      (1.2, Dancer.Lead, place, thick), (1.8, Dancer.Lead, place, thick)])]
    score.resteds = @[Rested(arm: Arm.LeadLeft, stops: @[(1.2, place.own), (1.8, place.own)])]
    let dance = score.play
    check dance.blocked.len == 0
    check dance.strained.len == 0
    for i in 78..102:
      let figure = dance.placed(i)
      var air = Inf
      for z, part in figure.capsules:
        if part.dancer != Dancer.Lead or part.part notin TRUNKS: continue
        air = min(
          air, figure.gapSampled(Pair(a: SPOTS_ARM * ord(Arm.LeadLeft) + 2, z: z), SAMPLES_PART))
      checkpoint &"hand stands `{air:.4f}` off lead at moment `{i}`"
      check air < AIR_MOST
      for k in 0..<figure.bound:
        let (on, by) = (figure.capsules[figure.pairs[k].z], figure.capsules[figure.pairs[k].a])
        if by.arm == some(Arm.FollowRight) and by.part == Part.Hand and on.part in TRUNKS and
            on.dancer == Dancer.Lead: check figure.pairs[k].gap == GAP_TOUCH
      check figure.fingers(Arm.LeadLeft).isNone  # They close round hand of follow.


  test "forearm that score lays on partner lies there, and stands off again once it is let go":
    var score = SCORE_SWAP
    score.helds = @[]
    score.resteds = @[]
    score.lifts = @[]
    for (part, apart) in [(Lower.Fore, 0.42), (Lower.Heel, 0.55)]:
      # Stand couple so far apart that part stands well off by itself, and reaches.
      score.stations = stations([(0.0, Station(apart: apart)), (3.0, Station(apart: apart))], 60.0)
      score.leaneds = @[]
      let free = score.play
      for arm in Arm:
        score.leaneds = @[Leaned(arm: arm, part: part, time_from: 1.0, time_to: 2.0)]
        check score.isWhole
        let dance = score.play
        check dance.blocked.len == 0
        check dance.strained.len == 0
        for i in 60..120:
          let air = dance.placed(i).airLower(arm, part)
          checkpoint &"`{part}` of `{arm}` stands `{air:.4f}` off partner at moment `{i}`"
          check air < BRUSH_MOST
          check free.placed(i).airLower(arm, part) > 2.0 * BRUSH_MOST
        check dance.placed(dance.poses.high).airLower(arm, part) > 2.0 * BRUSH_MOST
    score.leaneds[0].time_to = score.leaneds[0].time_from
    check not score.isWhole


  test "arm that score takes behind back goes there round outside, held or free":
    let dance = SCORE_BEHIND.play
    checkpoint &"blocked at `{dance.blocked}`, strained at `{dance.strained}`"
    check dance.blocked.len == 0
    check dance.strained.len == 0
    check dance.hasty.len == 0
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


  test "place over chest lies on neck, and one lower lies on trunk":
    for n in 0..<BEARINGS_NECK:
      let bearing = TAU * float(n) / float(BEARINGS_NECK)
      for height in [1.45, 1.50]:
        let site = initSite(bearing, height)
        checkpoint &"bearing `{radToDeg(bearing):.0f}`, height `{height}`"
        check hypot(site.at.x, site.at.y) in SKIN_NECK
        check abs(site.at.z - height) < 1e-9
        check abs(norm(site.away) - 1.0) < 1e-9
        check dot(site.away, (site.at.x, site.at.y, 0.0)) > 0.0
      check hypot(initSite(bearing, 1.15).at.x, initSite(bearing, 1.15).at.y) > SKIN_NECK.b


  test "score that takes every arm all through is played as it says":
    let once = SCORE_SWAP.play
    check not SCORE_SWAP.isLed(0, once.poses.high)
    for guide in once.guides: check guide.told == default(array[Arm, float])

    var score = once.toScoreLed(STOPS_EACH)
    check score.isLed(0, once.poses.high)
    let dance = score.play
    checkpoint &"blocked at `{dance.blocked}`, strained at `{dance.strained}`"
    check dance.blocked.len == 0
    check dance.strained.len == 0
    check dance.hasty.len == 0
    for i in 0..once.poses.high:
      for arm in Arm:
        check dance.guides[i].told[arm] == 1.0
        for joint in [arm.elbow, arm.wrist]:
          let off = distance(dance.poses[i].point(joint), once.poses[i].point(joint))
          checkpoint &"`{arm}` at moment `{i}` is `{off:.3f}` off"
          check off < READ_BACK_MOST

    # Leave one arm to solver on part of dance: no moment there is led.
    score.kepts[^1].stops.setLen(score.kepts[^1].stops.len div 2)
    check score.isLed(0, 60)
    check not score.isLed(0, once.poses.high)


  # Play each social dance once for laws below, since play takes seconds.
  var playeds: array[Social, Dance]
  for social in Social: playeds[social] = social.initScore.play


  test "social dance read off video is played with nothing touching and every limit kept":
    for social, watched in WATCHEDS:
      let
        dance = playeds[social]
        start = READINGS[social].time_from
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
      for (time, arm) in watched.passeds:
        let
          i = int((time - start) * dance.score.rate)
          heading = dance.guides[i].turned[Dancer.Lead] + dance.poses[i][Dancer.Lead.waist]
          wrist = dance.poses[i].point(arm.wrist)
          ahead = -wrist.x * sin(heading) + wrist.y * cos(heading)
        checkpoint &"`{arm}` at `{time}` s: `{ahead}` ahead of spine of lead"
        check ahead < -BEHIND


  test "nine elbows in ten of social dance stand where its score tells them":
    for social in Social:
      let dance = playeds[social]
      var offs: seq[float]
      for i in 0..<dance.poses.len:
        let
          guide = dance.guides[i]
          figure = dance.placed(i)
        for arm in Arm:
          if guide.told[arm] < 1.0: continue
          let
            chest = figure.chests[arm.dancer]
            shoulder = figure.spots[SPOTS_ARM*ord(arm)].at
            told = guide.carry[arm].elbow * figure.stature[arm.dancer]
            want = shoulder + chest.right * (told.x * arm.hand) + chest.fore * told.y +
              chest.up * told.z
          offs.add distance(figure.elbow(arm), want)
      offs.sort
      checkpoint &"`{social}`: `{offs.len}` arm-moments, `{offs[offs.len*9 div 10]:.4f}` off"
      check offs.len > TOLD_LEAST
      check offs[offs.len*9 div 10] < TOLD_MISS


  func links(leg: Leg): array[3, tuple[a, z: Vector, radius: float]] =
    ## List thigh, shin and foot, each as line with its radius.
    [
      (leg.hip, leg.knee, RADIUS_THIGH), (leg.knee, leg.ankle, RADIUS_SHIN),
      (leg.ankle, leg.ball, RADIUS_SHIN),
    ]


  test "legs of social dance bend as knees do, stand on floor and pass through no other leg":
    for social in Social:
      let dance = playeds[social]
      for i in 0..<dance.poses.len:
        let figure = dance.placed(i)
        var legs: array[Dancer, array[Side, Leg]]
        for who in Dancer:
          let
            size = figure.stature[who]
            heading = dance.guides[i].turned.heading(who)
            fore: Vector = (-sin(heading), cos(heading), 0.0)
          for side in Side:
            legs[who][side] = figure.leg(dance.guides[i].stoops, who, side)
            let
              leg = legs[who][side]
              line = leg.ankle - leg.hip
              along = dot(leg.knee - leg.hip, line) / dot(line, line)
              bow = leg.knee - (leg.hip + line * along)
            checkpoint &"`{social}` moment `{i}`: `{side}` leg of `{who}` is `{leg}`"
            check abs(distance(leg.hip, leg.knee) - LENGTH_THIGH * size) < 1e-9
            check abs(distance(leg.knee, leg.ankle) - LENGTH_SHIN * size) < 1e-9
            check norm(bow) < KNEE_BOW or dot(bow, fore) > 0.0
            check leg.ball.z > 0.0
            check dot(leg.ball - leg.ankle, fore) > 0.0  # Foot never points behind.

          # Stand on one foot at least: dancer who hangs over floor is not standing.
          let lowest = min(legs[who][Side.Left].ankle.z, legs[who][Side.Right].ankle.z)
          checkpoint &"`{social}` moment `{i}`: lowest ankle of `{who}` is at `{lowest:.3f}`"
          check abs(lowest - ANKLE * size) < FLOOR_MISS

        # Keep every link of one dancer's legs off every link of other's.
        for first in legs[Dancer.Lead]:
          for second in legs[Dancer.Follow]:
            for (a, b, radius_a) in first.links:
              for (c, d, radius_c) in second.links:
                let gap = between(a, b, c, d, (radius_a, radius_a), (radius_c, radius_c)).gap
                checkpoint &"`{social}` moment `{i}`: gap of legs is `{gap}`"
                check gap > 0.0

        # Keep shins and feet of one dancer off each other; thighs meet at hips.
        for who in Dancer:
          for (a, b, radius_a) in legs[who][Side.Left].links[1..^1]:
            for (c, d, radius_c) in legs[who][Side.Right].links[1..^1]:
              let gap = between(a, b, c, d, (radius_a, radius_a), (radius_c, radius_c)).gap
              checkpoint &"`{social}` moment `{i}`: gap between own legs of `{who}` is `{gap}`"
              check gap > 0.0


  test "every hand of social dance is read at every moment":
    for social in Social:
      let
        score = social.initScore
        start = READINGS[social].time_from
      for arm in Arm:
        var since = 0.0
        for i in 0..<score.stations.len:
          let time = float(i) / score.rate
          var is_read = not score.contact(time).contact.isFree(arm)
          for kept in score.kepts:
            if kept.arm == arm and time >= kept.stops[0].time and time <= kept.stops[^1].time:
              is_read = true
          if is_read: since = time
          checkpoint &"`{arm}` is unread from `{start + since:.2f}` to `{start + time:.2f}`"
          check time - since <= UNREAD_MOST

      # Where one arm is unread at either end, engine leads none of them, and dance falls apart.
      check score.isLed(0, score.stations.high)


  test "every whirl of social dance holds hands that are seen to hold through it":
    for social, watched in WATCHEDS:
      let
        score = social.initScore
        start = READINGS[social].time_from
      for i in 1..<score.stations.len:
        let
          time = start + float(i) / score.rate
          (last, here) = (score.stations[i-1], score.stations[i])
          links = score.contact(time - start).contact.hold
        var is_listed = false
        for whirl in watched.whirls:
          if time > whirl.time_from - WHIRL_SLACK and time < whirl.time_to + WHIRL_SLACK:
            is_listed = true
          if time < whirl.time_from or time > whirl.time_to: continue
          for link in Side:
            checkpoint &"`{link}` hand of lead holds `{links[link]}` at `{time:.2f}`"
            check links[link].isSome == (link in whirl.links)
        for who in Dancer:
          let speed = abs(here.turned[who] + here.axis - last.turned[who] - last.axis) * score.rate
          checkpoint &"`{who}` whirls at `{time:.2f}`, and no whirl is seen there"
          check speed < WHIRL_LEAST or is_listed


  test "hands of social dance hold on where they are seen to hold, hidden or not, and nowhere else":
    for social, watched in WATCHEDS:
      let
        score = social.initScore
        start = READINGS[social].time_from
      for i in 0..<score.stations.len:
        let
          time = start + float(i) / score.rate
          links = score.contact(time - start).contact.hold
        for link in Side:
          var (is_sure, joined) = (true, none(Side))
          for hold in watched.joineds:
            if hold.link != link: continue
            let off = min(abs(time - hold.time_from), abs(time - hold.time_to))
            if off <= JOIN_SLACK: is_sure = false
            if time > hold.time_from and time < hold.time_to: joined = some(hold.hand)
          checkpoint &"`{link}` hand of lead holds `{links[link]}` at `{time:.2f}`, seen `{joined}`"
          check (not is_sure or links[link] == joined)


  test "dancers of social dance turn as they are seen to turn":
    for social, watched in WATCHEDS:
      let
        score = social.initScore
        start = READINGS[social].time_from
      for who in Dancer:
        var turned_last, view_last: float
        for k, (time, view) in watched.faceds[who]:
          let
            station = score.stations[int(round((time - start) * score.rate))]
            facing = station.turned[who] + station.axis + 0.5 * PI + float(ord(who)) * PI
            seen = 0.5 * PI * float(ord(view))
          checkpoint &"`{who}` at `{time}` faces `{radToDeg(wrapped(facing)):.0f}`, seen `{view}`"
          check abs(wrapped(facing - seen)) < FACING_MOST

          # Hold whole turns too: score that turns once too often faces same way at its end.
          if k > 0:
            checkpoint &"`{who}` turns `{radToDeg(facing - turned_last):.0f}` until `{time}`"
            check abs(facing - turned_last - wrapped(seen - view_last)) < 2.0 * FACING_MOST
          (turned_last, view_last) = (facing, seen)


  test "chest of each dancer faces where it is seen to face, however far hips turn under it":
    for social, watched in WATCHEDS:
      let
        dance = playeds[social]
        start = READINGS[social].time_from
      for (time, who, facing) in watched.chesteds:
        let
          i = int(round((time - start) * dance.score.rate))
          fore = dance.placed(i).chests[who].fore
          played = arctan2(fore.y, fore.x) + dance.score.stations[i].axis
        checkpoint &"chest of `{who}` at `{time}` faces `{radToDeg(wrapped(played)):.0f}`," &
            &" seen `{facing:.0f}`"
        check abs(wrapped(played - degToRad(facing))) < CHEST_MOST


  test "face of each dancer points where it is seen to, held through turn and whipped round after":
    for social, watched in WATCHEDS:
      let
        dance = playeds[social]
        start = READINGS[social].time_from
      for (time, who, facing) in watched.lookeds:
        let
          i = int(round((time - start) * dance.score.rate))
          chest = dance.placed(i).chests[who]
          fore = chest.head(dance.guides[i].stoops[who], dance.score.stature[who]).fore
          played = arctan2(fore.y, fore.x) + dance.score.stations[i].axis
        checkpoint &"face of `{who}` at `{time}` points `{radToDeg(wrapped(played)):.0f}`," &
            &" seen `{facing:.0f}`"
        check abs(wrapped(played - degToRad(facing))) < LOOK_MOST


  test "no hand of social dance turns on its wrist and back within sixth of second":
    for social in Social:
      let
        dance = playeds[social]
        start = READINGS[social].time_from
      for arm in Arm:
        var turns: seq[Vector]
        for i in 0..dance.poses.high:
          let figure = dance.placed(i)
          turns.add (figure.tip(arm).at - figure.wrist(arm)).unit.get -
            (figure.wrist(arm) - figure.elbow(arm)).unit.get
        for i in FLICK_BY..turns.high - FLICK_BY:
          let off = norm(turns[i] - (turns[i-FLICK_BY] + turns[i+FLICK_BY]) * 0.5)
          checkpoint &"`{arm}` flicks by `{off:.2f}` at `{start + float(i) / 60.0:.2f}`"
          check off < FLICK_MOST


  test "no arm of social dance is thrown harder than arms of couple who were captured":
    for social in Social:
      # Jump in depth, which picture does not show, reads as throw that no arm does.
      let
        dance = playeds[social]
        start = READINGS[social].time_from
      for arm in Arm:
        var joints: seq[array[3, Vector]]
        for i in 0..dance.poses.high:
          let figure = dance.placed(i)
          var in_room: array[3, Vector]
          for j, spot in [figure.elbow(arm), figure.wrist(arm), figure.tip(arm).at]:
            in_room[j] = dance.score.stations[i].toRoom(spot)
          joints.add in_room
        for i in THROW_BY..joints.high - THROW_BY:
          for j in 0..2:
            let
              bend = joints[i-THROW_BY][j] + joints[i+THROW_BY][j] - joints[i][j] * 2.0
              thrown = norm(bend) * (dance.score.rate / float(THROW_BY))^2
            checkpoint &"`{arm}` joint `{j}` thrown at `{thrown:.0f}` at " &
              &"`{start + float(i) / dance.score.rate:.2f}`"
            check thrown < THROW_MOST


  test "hands of social dance are played where they are seen: before, behind, beside or over":
    for social, watched in WATCHEDS:
      let
        dance = playeds[social]
        start = READINGS[social].time_from
      for (time, arm, who, look) in watched.seens:
        let
          i = int(round((time - start) * dance.score.rate))
          figure = dance.placed(i)
          size = dance.score.stature[who]
          tip = figure.tip(arm).at
          own = figure.chests[who].toOwn(tip, size)
          middle = (figure.wrist(arm) + tip) * 0.5
          crown = figure.chests[who].head(dance.guides[i].stoops[who], size).toOwn(middle, size)
        checkpoint &"`{arm}` at `{time}` is `{own.x:.2f}` right and `{own.y:.2f}` ahead of " &
            &"`{who}`, and `{own.z:.2f}` up"
        check(
          case look
          of Look.Before: own.y > 0.25
          of Look.Against: own.y in 0.05..0.35 and own.z < 1.5
          of Look.Collar: own.y in 0.05..0.35 and own.z in 1.35..1.6
          of Look.Flank: own.y in -0.16..0.02 and abs(own.x) in 0.1..0.3
          of Look.Behind: own.y < -0.08
          of Look.Nape: own.y < -0.03 and own.z in 1.4..1.7 and hypot(own.x, own.y) < 0.2
          of Look.Aside: own.x * arm.hand > 0.35 and abs(own.y) < 0.2
          of Look.Over: crown.z > TOP_HEAD and hypot(crown.x, crown.y) < 0.25
        )


  test "hand of social dance touches body wherever film shows it touch, with no air between":
    for social, watched in WATCHEDS:
      let
        dance = playeds[social]
        start = READINGS[social].time_from
      for (time_from, time_to, arm, on, is_own) in watched.toucheds:
        let
          bearer = if is_own == (arm.dancer == Dancer.Lead): Dancer.Lead else: Dancer.Follow
          first = int(ceil((time_from + TOUCH_SLACK - start) * dance.score.rate))
          last = int(floor((time_to - TOUCH_SLACK - start) * dance.score.rate))
        for i in first..last:
          let figure = dance.placed(i)
          var air = Inf
          for z, part in figure.capsules:
            if part.dancer != bearer or part.part notin on or part.arm == some(arm): continue
            air = min(air, figure.gapSampled(Pair(a: SPOTS_ARM * ord(arm) + 2, z: z), SAMPLES_PART))
          checkpoint &"`{arm}` at `{start + float(i) / dance.score.rate:.2f}` stands " &
            &"`{air:.3f}` off `{on}` of `{bearer}`"
          check figure.contact.rests[arm].isSome
          check air < AIR_MOST
      for (time, arm) in watched.aireds:
        let i = int(round((time - start) * dance.score.rate))
        checkpoint &"`{arm}` rests at `{time}`, where film shows air"
        check dance.placed(i).contact.rests[arm].isNone
      for (time_from, time_to, arm, part) in watched.brusheds:
        let
          first = int(ceil((time_from - start) * dance.score.rate))
          last = int(floor((time_to - start) * dance.score.rate))
        for i in first..last:
          let air = dance.placed(i).airLower(arm, part)
          checkpoint &"`{part}` of `{arm}` at `{start + float(i) / dance.score.rate:.2f}` stands " &
            &"`{air:.3f}` off body"
          check air < BRUSH_MOST


  test "fingers of social dance lie on skin past palm, as long as asked, and meet nothing else":
    for social in Social:
      let
        dance = playeds[social]
        start = READINGS[social].time_from
      var tally = 0
      for i in 0..<dance.guides.len:
        let figure = dance.placed(i)
        for arm in Arm:
          let
            laid = figure.fingers(arm)
            is_held = figure.contact.hold.link(arm).isSome  # Its fingers close on other hand.
          check laid.isSome == (figure.contact.rests[arm].isSome and not is_held)
          if laid.isNone: continue
          let
            size = dance.score.stature[arm.dancer]
            spots = [figure.tip(arm).at, laid.get.middle, laid.get.tips]
            long = norm(spots[1] - spots[0]) + norm(spots[2] - spots[1])
          checkpoint &"fingers of `{arm}` at `{start + float(i) / dance.score.rate:.2f}`"
          check long in FINGERS_LEAST * size .. FINGERS_MOST * size

          # Hold both joints on skin under hand: neither off it, nor sunk in it.
          for (at, radius) in [
              (laid.get.middle, laid.get.radius_middle), (laid.get.tips, laid.get.radius_tips)]:
            var skin = Inf
            for part in figure.capsules:
              if figure.contact.isUnder(arm, part): skin = min(skin, figure.offSkin(part, at).gap)
            checkpoint &"joint stands `{skin - radius:.4f}` off skin under hand"
            check abs(skin - radius - GAP_TOUCH) < LENGTH_MISS

          # Find part that fingers come nearest to, of those that hand does not rest on.
          var (air, near) = (Inf, "")
          for part in figure.capsules:
            if part.arm == some(arm) or figure.contact.isUnder(arm, part): continue
            for piece in 0..1:
              for step in 0..SAMPLES_PART:
                let
                  at = spots[piece] + (spots[piece+1] - spots[piece]) * (step / SAMPLES_PART)
                  gap = figure.offSkin(part, at).gap - laid.get.radius_tips
                if gap < air: (air, near) = (gap, &"{part.part} of {part.dancer}")
          checkpoint &"they stand `{air:.3f}` off `{near}`"
          check air > -FINGERS_SUNK
          inc tally
      check tally > FINGERS_FLOOR


  test "elbow of social dance stands over head where film shows it there, as hand combs hair":
    for social, watched in WATCHEDS:
      let
        dance = playeds[social]
        start = READINGS[social].time_from
      for (time, arm) in watched.raiseds:
        let
          i = int(round((time - start) * dance.score.rate))
          figure = dance.placed(i)
          size = dance.score.stature[arm.dancer]
          up = figure.chests[arm.dancer].toOwn(figure.elbow(arm), size).z
        checkpoint &"elbow of `{arm}` at `{time}` is `{up:.2f}` up"
        check up > TOP_HEAD


  func movedOff(score: Score, seed: int): Score =
    ## Move every stop of arm, and both facings, off what they are, as bad reading would.
    result = score
    var generator = initRand(seed)
    let count = int(float(score.stations.len) / (score.rate * MOVED_SECONDS)) + 2
    for who in Dancer:
      var offs = newSeq[float](count)
      for off in offs.mitems: off = generator.gauss(0.0, MOVED_FACING)
      for i, station in result.stations.mpairs:
        let
          at = float(i) / (score.rate * MOVED_SECONDS)
          share = at - floor(at)
        station.turned[who] += offs[int(at)] * (1.0 - share) + offs[int(at)+1] * share
    for kept in result.kepts.mitems:
      for stop in kept.stops.mitems:
        # Draw by arm and time, so stop put in or taken out changes no other draw.
        var drawn = initRand(hash((seed, ord(kept.arm), int(round(stop.time * 1000.0)))))
        let off: Vector = (
          drawn.gauss(0.0, MOVED_ARM), drawn.gauss(0.0, MOVED_ARM), drawn.gauss(0.0, MOVED_ARM))
        stop.carry = (stop.carry.elbow + off, stop.carry.wrist + off)


  func isWithinSlack(score, read: Score): bool =
    ## Say whether every reading of score is within slack of what was read.
    const give = 1e-9  #  Let rounding pass.
    for i, here in score.stations:
      let was = read.stations[i]
      if abs(here.axis - was.axis) > SLACK_READ.turn + give or
          abs(here.apart - was.apart) > SLACK_READ.apart + give: return false
      for who in Dancer:
        let off = here.turned[who] + here.axis - was.turned[who] - was.axis
        if abs(off) > SLACK_READ.turn + give: return false
    for k, held in score.helds:
      let was = read.helds[k]
      if abs(held.time_from - was.time_from) > SLACK_READ.time + give or
          abs(held.time_to - was.time_to) > SLACK_READ.time + give: return false
    for k, rested in score.resteds:
      for n, stop in rested.stops:
        let was = read.resteds[k].stops[n]
        if abs(stop.time - was.time) > SLACK_READ.time + give or
            abs(stop.place.height - was.place.height) > SLACK_READ.place + give or
            abs(stop.place.bearing - was.place.bearing) * RADIUS_SLID > SLACK_READ.place + give:
          return false
        let off = (stop.place.way - was.place.way) * RADIUS_ROUND
        if max([abs(off.x), abs(off.y), abs(off.z)]) > SLACK_READ.place + give: return false
        if stop.place.limb.isSome:
          let slid = stop.place.limb.get.along - was.place.limb.get.along
          if abs(slid) * UPPER > SLACK_READ.place + give: return false
    for k, met in score.mets:
      for n, stop in met.stops:
        let off = stop.place - read.mets[k].stops[n].place
        if max([abs(off.x), abs(off.y), abs(off.z)]) > SLACK_READ.place + give: return false
    for k, kept in score.kepts:
      for n, stop in kept.stops:
        let was = read.kepts[k].stops[n].carry
        for off in [stop.carry.elbow - was.elbow, stop.carry.wrist - was.wrist]:
          if max([abs(off.x), abs(off.y), abs(off.z)]) > SLACK_READ.place + give: return false
    true


  # Play and repair each moved dance once, for whichever law below asks first: each takes seconds.
  #   So any other law that runs alone waits for none of them.
  var moveds, repaireds: seq[Dance]
  proc playMoveds() =
    ## Play them where no law has yet.
    if moveds.len > 0: return
    for social in Social:
      for seed in SEEDS_MOVED:
        moveds.add social.initScore.movedOff(seed).play
        repaireds.add moveds[^1].bettered


  test "social dance moved off itself is repaired clean, within slack, and same each time":
    playMoveds()
    for k, moved in moveds:
      let
        read = moved.score
        dance = repaireds[k]
        seed = SEEDS_MOVED[k mod SEEDS_MOVED.len]
      checkpoint &"seed `{seed}` blocked at `{dance.blocked}`, strained at `{dance.strained}`"
      check moved.blocked.len > 0
      check dance.blocked.len == 0
      check dance.strained.len == 0
      check dance.hasty.len == 0

      # Prove it again from its poses alone, since repair puts stretches back as it goes.
      for i in 1..<dance.poses.len:
        checkpoint &"moment `{i}` of seed `{seed}`"
        check clearance(dance.placed(i - 1), dance.placed(i)).is_clear
        var figure = dance.figure(i)
        check figure.measured(dance.guides[i], dance.poses[i]).length < LENGTH_MISS

      # Whole play settles it less closely, so each spot that was mended keeps some room in hand.
      for i in moved.blocked & moved.strained:
        checkpoint &"moment `{i}` of seed `{seed}` gives `{dance.misses[i].amount:.3f}`"
        check dance.misses[i].amount < SURE

      check dance.score.isWithinSlack(read)
      if k == moveds.high: check moved.bettered.poses == dance.poses


  test "social dance that is repaired and played over and over comes out clean in one play":
    playMoveds()
    # Repair left score as it was where held ends alone showed way, so next play broke there again.
    for k, moved in moveds:
      var
        dance = repaireds[k].score.play
        rounds = 1
      while dance.blocked.len + dance.strained.len + dance.hasty.len > 0 and
          rounds < ROUNDS_REPAIR:
        dance = dance.bettered(read = moved.score).score.play
        inc rounds
      checkpoint &"after `{rounds}`: blocked at `{dance.blocked}`, strained at `{dance.strained}`"
      check dance.blocked.len == 0
      check dance.strained.len == 0
      check dance.hasty.len == 0
      check dance.score.isWithinSlack(moved.score)


  test "arms pushed out of each other meet nowhere on stretch, and its held ends stay":
    playMoveds()
    var meetings, parts, sways: array[Social, int]
    for k, dance in moveds:
      let social = Social(k div SEEDS_MOVED.len)
      for i in dance.blocked:
        let span = dance.around((i, i), NARROW_SECONDS)
        inc meetings[social]
        var is_parted = false
        for (meeting, movers) in dance.ways(i):
          # Move bodies little way too, and read whether gap opens to side that was asked.
          var by = dance.sway(SLACK_READ, i, meeting)
          let guide = dance.guides[i]
          var guide_to = guide
          for who in Dancer: guide_to.turned[who] += SWAY_SHARE * (by.turned[who] - by.axis)
          guide_to.apart = dance.poses[i][APART] + SWAY_SHARE * by.apart
          guide_to.aside = dance.poses[i][ASIDE]
          var
            before = dance.placed(i).bare
            after = before
          after.place(guide_to.turned, guide_to.stoops, dance.poses[i].carried(guide, guide_to))
          let (_, share_a, share_z, _) = before.between(meeting.pair)
          func at(figure: Figure, k: int, share: float): Vector =
            ## Read place along part.
            figure.spots[figure.capsules[k].a].at * (1.0 - share) +
                figure.spots[figure.capsules[k].z].at * share

          proc apart(figure: Figure): float =
            ## Read how far first part stands off second, to side asked, at places nearest before.
            let gap = figure.at(meeting.pair.a, share_a) - figure.at(meeting.pair.z, share_z)
            dot(gap, meeting.side)

          # Hands that both dancers hold stay where they are, so no body parts one from other.
          var shift = 0.0
          for (k, share) in [(meeting.pair.a, share_a), (meeting.pair.z, share_z)]:
            shift = max(shift, distance(before.at(k, share), after.at(k, share)))
          if shift > SWAY_STILL * SWAY_SHARE * SLACK_READ.apart:
            checkpoint &"gap at moment `{i}` goes from `{before.apart}` to `{after.apart}`"
            check after.apart >= before.apart - 1e-12  # Side straight up is moved by no body.
            if after.apart > before.apart + 1e-9: inc sways[social]

          let shoves = dance.parted(span, meeting, movers)
          if shoves.len == 0: continue
          is_parted = true
          check shoves[0] == default(Shove) or span.first == 0
          check shoves[^1] == default(Shove) or span.last == dance.poses.high
          var last: Figure
          for k, shove in shoves:
            var here = dance.placed(span.first + k)
            here.place(
              dance.guides[span.first+k].turned, dance.guides[span.first+k].stoops,
              dance.poses[span.first+k].shifted(here, shove))
            if k > 0: check clearance(last, here).is_clear
            last = here
        if is_parted: inc parts[social]
    for social in Social:
      checkpoint &"`{parts}` of `{meetings}` parted, and `{sways}` sides opened by bodies"
      check sways[social] >= SWAYS_FLOOR[social]
      check meetings[social] >= MEETINGS_FLOOR[social]
      check parts[social] >= PARTED_FLOOR[social]


  test "score that asks hand to do what it cannot is refused":
    let on_arm = initPlace((Side.Right, 1.5), (0.0, 1.0, 0.0))
    var score = SCORE_SWAP
    check score.isWhole
    score.resteds = @[Rested(arm: Arm.LeadRight, stops: @[(0.5, on_arm), (0.6, on_arm)])]
    check score.isWhole  # Partner's right arm is there to rest on.
    score.resteds = @[Rested(arm: Arm.LeadRight, stops: @[(0.5, on_arm.own), (0.6, on_arm.own)])]
    check not score.isWhole  # Its own is not.
    score = SCORE_SWAP
    score.seateds = @[Seated(link: Side.Left, stops: @[(0.5, Dancer.Lead, on_arm, 0.05)])]
    check not score.isWhole
    score = SCORE_SWAP
    score.helds.add score.helds[0]
    check not score.isWhole
    score = SCORE_SWAP
    score.stridings = @[Striding(bone: Bone.Shin, stops: @[(0.5, (0.0, 0.0, -1.0))])]
    check not score.isWhole  # Shin hangs off no thigh.
    score.stridings.add Striding(bone: Bone.Thigh, stops: @[(0.5, (0.0, 0.0, -1.0))])
    check score.isWhole


  test "hand that leaves skin may stay as near for moment, and nothing draws it back":
    # Where whole gap was asked at once, arm was thrown off shoulder in one frame.
    for (time, is_let) in [(4.45, false), (4.55, true), (4.70, true), (4.80, false)]:
      let (contact, _, landing) = SCORE_SWAP.contact(time)
      checkpoint &"at `{time}` hand has `{contact.lands[Arm.LeadLeft]}` to leave"
      check contact.lands[Arm.LeadLeft].isSome == is_let
      check landing[Arm.LeadLeft] == 0.0


  test "score moved often stays within slack of what was read, and hands never take two holds":
    var
      generator = initRand(6)
      moved = SCORE_SWAP
    let span = (first: 60, last: 240)
    for _ in 0..<NUDGES:
      moved = moved.nudged(SCORE_SWAP, SLACK_READ, 1.0, span, generator)
      check moved.isWhole
      for i, here in moved.stations:
        let was = SCORE_SWAP.stations[i]
        if i <= span.first or i >= span.last: check here == was
        check abs(here.axis - was.axis) <= SLACK_READ.turn + 1e-9
        check abs(here.apart - was.apart) <= SLACK_READ.apart + 1e-9
        for who in Dancer:
          let off = here.turned[who] + here.axis - was.turned[who] - was.axis
          checkpoint &"`{who}` at `{i}` faces `{radToDeg(off):.1f}` degrees off what was read"
          check abs(off) <= SLACK_READ.turn + 1e-9
      # Swap is one moment, so its two marks move as one.
      check moved.helds[0].time_to == moved.helds[1].time_from
      check abs(moved.helds[0].time_to - SCORE_SWAP.helds[0].time_to) <= SLACK_READ.time + 1e-9


  test "arm that repair has pushed stays within slack, its elbow as well as its wrist":
    # Push elbows alone to end of slack, as repair does, and let nudge carry whole arm from there.
    let read = Social.Duck.initScore
    var
      generator = initRand(6)
      moved = read
    for kept in moved.kepts.mitems:
      for stop in kept.stops.mitems:
        stop.carry.elbow = stop.carry.elbow + (SLACK_READ.place, 0.0, 0.0)
    for _ in 0..<NUDGES:
      moved = moved.nudged(read, SLACK_READ, 1.0, (first: 600, last: 900), generator)
    check moved.isWithinSlack(read)


  test "hand that is to land twice is drawn to nearer landing":
    var score = SCORE_SWAP
    let (near, far) = (initPlace(Side.Left), initPlace(Side.Right))
    score.resteds = @[
      Rested(arm: Arm.LeadLeft, stops: @[(3.0, near), (3.1, near)]),
      Rested(arm: Arm.LeadLeft, stops: @[(3.3, far), (3.4, far)]),
    ]
    for order in 0..1:
      let (contact, _, landing) = score.contact(2.95)
      check contact.lands[Arm.LeadLeft] == some(initSite(Side.Left))
      check landing[Arm.LeadLeft] > 0.85
      swap(score.resteds[0], score.resteds[1])


  test "place where joined hands meet yields to what arms reach, within slack of what was read":
    # Ask them to meet farther up than both arms reach.
    let
      once = SCORE_SHORT.play
      at = once.poses[14].point(Side.Left.grip)
    var score = SCORE_SHORT
    score.mets = @[Met(link: Side.Left, stops: @[
      (0.9, at), (1.17, at + (0.0, 0.0, 0.44)), (1.4, at)])]
    let
      spoiled = score.play
      dance = spoiled.bettered
    check spoiled.strained.len > 0
    check dance.trouble == 0
    let off = dance.score.mets[0].stops[1].place - score.mets[0].stops[1].place
    checkpoint &"hands meet `{off}` off place that was read"
    check off.z < 0.0
    check max([abs(off.x), abs(off.y), abs(off.z)]) <= SLACK_READ.place + 1e-9

    # Fault outside of moments that repair is bound to is left as it is.
    let left = spoiled.bettered(within = (0, spoiled.strained[0] - 1))
    check left.poses == spoiled.poses
    check left.strained == spoiled.strained


  test "hand on shoulder or arm of partner slides to what arm reaches, within slack":
    for (place, apart) in [
      (onShoulder(Side.Left, 70, -70, 0), 0.70), (onArm(Side.Left, 0.9, 0, -70, -70), 0.65),
    ]:
      var score = Score(
        rate: 12.0,
        stature: [1.0, 1.0],
        stations: stations(
          [(0.0, Station(apart: apart)), (2.0, Station(apart: apart))], 12.0),
        resteds: @[Rested(arm: Arm.LeadRight, stops: @[(0.9, place), (1.4, place)])],
      )
      let
        spoiled = score.play
        dance = spoiled.bettered
      check spoiled.strained.len > 0
      check dance.trouble == 0
      for stop in dance.score.resteds[0].stops:
        checkpoint &"hand lies at `{stop.place.way}`, `{stop.place.limb}`"
        let off = stop.place.way - place.way
        check max([abs(off.x), abs(off.y), abs(off.z)]) * RADIUS_ROUND <= SLACK_READ.place + 1e-9
        if place.limb.isSome:
          check abs(stop.place.limb.get.along - place.limb.get.along) * UPPER <=
            SLACK_READ.place + 1e-9


  test "end of stretch that is held stays, even where it breaks limit":
    var
      desk: Desk
      dance = SCORE_SWAP.play
    let span = (first: 60, last: 90)
    for i in [span.first, span.last]: dance.misses[i].amount = 100.0
    let kept = dance.poses
    desk.mend(dance, span, is_held_first = true, is_held_last = true)
    for i in [span.first, span.last]: check dance.poses[i] == kept[i]


  test "repair never leaves dance less easy than it was, and clears what slack can clear":
    # Put one stop of one arm where that arm meets something, or where its limit gives too much.
    #   Slack is as read, or so wide that try which is kept though it is worse goes far astray.
    let score = SCORE_SHORT.play.toScoreLed(STOPS_EACH_SHORT)
    check score.play.trouble == 0
    for (arm, stop, off, slack, is_cleared) in [
      (Arm.LeadRight, 2, (0.18, 0.02, 0.34), SLACK_READ, true),
      (Arm.LeadRight, 4, (0.29, 0.02, -0.05), SLACK_READ, true),
      (Arm.FollowLeft, 4, (-0.03, 0.10, -0.21), SLACK_READ, true),
      (Arm.FollowRight, 8, (-0.24, -0.09, -0.14), SLACK_READ, true),
      (Arm.LeadLeft, 4, (-0.11, 0.06, -0.30), SLACK_WIDE, true),
      (Arm.LeadLeft, 9, (-0.09, -0.38, -0.21), SLACK_WIDE, true),
      (Arm.LeadRight, 8, (-0.02, -0.23, 0.14), SLACK_WIDE, true),
      (Arm.FollowRight, 2, (-0.08, 0.31, -0.28), SLACK_WIDE, false),
    ]:
      var score_spoiled = score
      template carry: untyped = score_spoiled.kepts[ord(arm)].stops[stop].carry
        ## Alias place that is spoiled.
      carry = carryTo(carry.wrist + off, carry.elbow)
      let
        spoiled = score_spoiled.play
        dance = spoiled.bettered(slack)
      checkpoint &"`{arm}`, stop `{stop}` off by `{off}`: `{spoiled.trouble}` wrong at first, " &
        &"`{dance.trouble}` after, blocked at `{dance.blocked}`"
      check spoiled.trouble > 0
      check dance.trouble <= spoiled.trouble
      if is_cleared:
        check spoiled.blocked.len > 0
        check dance.blocked.len == 0


  test "stretch played again leaves rest of dance as it was":
    let once = SCORE_BEHIND.play
    var spoiled = once
    for i in 150..152: spoiled.poses[i][Arm.LeadLeft.wrist] += 0.5
    for i in 150..152: spoiled.misses[i].amount = 100.0
    let dance = spoiled.bettered
    check dance.strained.len == 0
    check dance.hasty.len == 0
    for i in 0..<once.poses.len:
      if abs(i - 151) < 60: continue
      checkpoint &"moment `{i}`"
      check dance.poses[i] == once.poses[i]
