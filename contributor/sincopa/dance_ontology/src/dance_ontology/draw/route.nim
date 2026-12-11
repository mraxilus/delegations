## Route connection as taut string around two bodies.
##
##   Each end pays out along its own outline until straight stretch
##     between free ends clears both bodies, so reach hugs rim
##     exactly as far as it must and no further.
##   Every route is resampled to one fixed number of points, which is what
##     lets animation morph reach instead of jumping it.
##     Cost of fixed count: long reach and short one spend their points
##       at different densities.  Accepted -- morph needs like for like.
##   Which way round whole move goes is settled once, before any of it is
##     drawn (`oneWayRound`), because rule 1 must hold at every instant
##     browser blends, not merely at frames move is sampled at.
##     Cost of settling once: move that would genuinely change sides
##       mid-flight cannot be drawn.  Accepted -- no rule asks for one.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, strformat, strutils]

import ./[body, geometry, style, terms]


const
  ROUTE_COUNT* = 33  ## Count points in every emitted reach, so frames can morph.
  PASSES_MAX = 240
    ## Bound passes walk round both rims may take, for drawing (`taut`) and for rule 7's measure
    ##   (`wrapArc`) alike.  Each pass slides each end `RIM_STEP` round its rim, if straight
    ##   stretch still cuts its body.
    ##   One limit, so every lock or wrap that measure admits is one drawing can route.  Longest
    ##     walk of any allowed lock or wrap: 132 passes, low lock on crossed hold with follow
    ##     turned 85 degrees, where two ends slide mostly in turn.

type
  Body* = tuple  ## Define one dancer, as routing sees them.
    centre: Point
    facing: Degrees
  WayRound* = tuple  ## Define how reach sets off round each body: one side or
                    ##   other.
    a, b: float
  Run* = seq[Point]  ## Define one unbroken stretch of drawn reach.
  Ends* = tuple  ## Define one connection, as routing takes it.
    a, b: Point
    body_a, body_b: Body

  Mark* = tuple  ## Define something settled reach must not run through.
    centre: Point
    clear: float

  Release* {.pure.} = enum  ## Define where settled reach is let go from, shortest first (rule 23).
    Straight,  ## Let band go from straight chord, so it settles on shortest way.
    Across,  ## Let band go bowed clear over every mark, on side chord's normal points to.
    Opposite  ## Let band go bowed clear over every mark, on other side.

const WAYS*: array[4, WayRound] = [
  (1.0, 1.0), (1.0, -1.0), (-1.0, 1.0), (-1.0, -1.0),
]  ## List four ways reach can set off.
  ##   Which one whole move uses is settled once, before any of it is drawn -- see `oneWayRound`.

const BREAK* = 11.0  ## Set margin checks and tests allow round break.
  ##   No drawing code reads it: `hidesAt` sizes each gap as shadow of crossing line, about
  ##     9.5 square on and up to 19.7 at `GRAZING`, and `gapFor` narrows it near hand.

const SAME_SPOT* = 0.1  ## Set how far apart two meetings may lie and still be one meeting.
  ##   Point is written to one decimal (`geometry.numeral`), so two meetings this
  ##     close emit as one place and no picture can tell them apart.
  ##   Duplicate this drops is exact: vertex of one reach lying on other is
  ##     met by both segments sharing it, at that vertex both times.

const
  DIAMOND_ROOM* = 24.0  ## Set how wide diamond that wound pair holds opens at
                       ##   its middle.
  WIND_NIP = 0.4  ## Set how far wound pair draws together between its
                      ##   hands, by whole turn.
    ##   Two strands wound round each other pull in where they are wound and
    ##     are held apart only at their ends, so pair nips in at its middle
    ##     -- which is also what turns wide flat lens into diamond.  At no
    ##     wind there is nothing to pull, so it comes on with winding.
  WIND_NIP_MORE = 0.2  ## Set how much further it draws together by turn and half.
    ##   Pull does not stop growing at whole turn; only this number's cap
    ##     did, which left pair drawn as though winding had stopped.
    ##   What it buys is room between two connections where they run
    ##     alongside each other short of swan: they touched at 1.37 turns,
    ##     3.35 between their middles where line is 3.4 wide, and Architect
    ##     read Right as running into other rather than crossing it.
  BAND_STEPS = 120  ## Count points along reach relaxed past marks, before it.

const
  SWAN_FROM = 1'turns  ## Set wind past which pair stops sharing its
                      ##   swing evenly between two connections.
  SWAN_EASE = 7.0  ## Set how quickly it hands over, as power of way
                      ##   through.
    ##   Well over one, so hand-over is slow at start and quick at end:
    ##     connection that ends up straight keeps its bend nearly all
    ##     way to swan, and only gives it up at last.
    ##   Rejected: under one, meant to bring third crossing early.  Measured, it arrives at swan
    ##     either way, and quick hand-over collapses that connection to short stub through middle
    ##     of walk, so diamond falls apart and swan is built again rather than one opening into
    ##     other.
  SWAN_DRAW_IN* = 0.65  ## Set how far snake pulls in against its partner
                       ##   before it opens, as multiple of one connection's own.
    ##   Wind two strands past whole turn and they pull tight on each other
    ##     before either can wrap other, which is what `WIND_NIP` already
    ##     says of pair's middle.  Snake does it as whole.
  SWAN_DRAWS_AT = 3.0  ## Set how quickly it pulls in, as power of way through.
  SWAN_SWING* = 1.50  ## Set how much swing it carries once opened, on
                      ##   same scale.
    ##   Over one, so snake plainly goes *round* straight connection rather
    ##     than wobbling beside it (rule 31).
    ##   Width is Architect's: snake bows 21.9, and 12.8 with no opening at all.
  SWAN_OPENS_AT = 20.0  ## Set how late it opens, as power of way through.
    ##   Late, and that is what buys width.
    ##   Snake must stay in close where third crossing runs near hand -- around 1.42 turns -- or
    ##     that crossing is cut by trim and count of them falls.  Opening after that leaves crossing
    ##     clear of every hand by more than trim reaches, so it is drawn every step of way.
    ##   Cost: snake gains 0.26 of its swing over last hundredth of turn,
    ##     which is 5.2 of line.  Looked at frame by frame and it reads as
    ##     loops opening, not as jump.

## Note five knobs above, `SWAN_EASE` to `SWAN_OPENS_AT`, move where two reaches
##   cross, and they are chosen for that rather than for width alone.
##   Short argument says they cannot: it compares two reaches at same
##     point along each.  They cross where they hold same *place*, at their
##     own points, and their chords differ: follow's two hands sit up to 40
##     apart **along** pair's axis wherever follow has turned off half
##     turn, so equal-point argument holds only at whole and half turns.
##   Snake pulls in, then opens late, so third crossing arrives once and
##     never dives under hand mark while swan bows 22, Architect's width.
##     One swing for whole stretch cannot: widest that keeps count of
##     crossings monotonic bows 14.1 (`PROVENANCE.md`, Drawing chain).
##   Width is matter of looks and stays Architect's; what checks hold is
##     that snake goes round something, stays inside its own figure, and
##     that count of crossings never falls.



#[ Swan Hand-Over ]#

func overArm*(turns: Turns): Arm =
  ## Get which of lead's arms wound pair keeps on top at first
  ##   crossing, from sign of wind (rules 27, 29).
  if turns >= 0'turns: Arm.Left else: Arm.Right


func isSwanFaceToBack*(holds: Holds): bool =
  ## Tell whether pair's swans stand Face-to-back (rule 31).
  ##   Hand to hand, each lead hand in follow's hand of other name, rests Face-to-face, so its
  ##     swan, turn and half from rest, faces partners same way.  Same-name pair rests
  ##     Face-to-back, so its swan stands Face-to-face.  Hold of one hand has no swan.
  holds[Arm.Left] == some(Arm.Right) and holds[Arm.Right] == some(Arm.Left)


func straightArm*(turns: Turns, is_face_to_back: bool): Arm =
  ## Get which connection runs straight through middle of swan while
  ##   other snakes round it (rule 31).
  ##   Loop sets which one, and facing at swan sets loop (Architect, 2026-10-06, issue
  ##     #375).  Face-to-face, pair over at first crossing loops down round arm under, so
  ##     arm under runs straight, as ruled 2026-10-05.  Face-to-back, pair under loops up
  ##     round arm over, so arm over runs straight.
  ##   Position is named for arm on top at lead's own crossover either way, so
  ##     `Right over Left swan` has Right on top there; which of two goes round is facing's.
  ##   Both shapes draw, and drawing cannot tell which is danced, so ruling settles it.
  if is_face_to_back: overArm(turns) else: other(overArm(turns))


func wayThrough*(turns: Turns): float =
  ## Measure how far pair is from whole turn to turn and half: nought at
  ##   one, one at other, so nothing below whole turn is touched.
  clamp((abs(turns) - SWAN_FROM) / 0.5'turns, 0.0, 1.0)


func windShare*(turns: Turns, arm: Arm, is_face_to_back: bool): float =
  ## Measure how much of wound pair's swing this connection carries
  ##   (rule 31).
  ##   Evenly to whole turn, so frame, cross and diamond are drawn
  ##     exactly as they were.  Past that, pair cannot keep swinging
  ##     symmetrically -- wind two strands far enough and one pulls taut
  ##     through middle while other wraps it.
  ##   Two connections do two different things, which is why they take
  ##     two shapes rather than one shared between them.  Straight one
  ##     hinges: it gives up its bend, late and then all at once.  Snake
  ##     pulls in against it first, then opens out into loops that go
  ##     *round* it -- and it is that order, in from tight and out only
  ##     at end, that keeps third crossing clear of hands all way along.
  ##   Which of two is straight is facing at swan's (`straightArm`).
  let u = wayThrough(turns)
  if arm == straightArm(turns, is_face_to_back): 1 - pow(u, SWAN_EASE)
  else: 1 + (SWAN_DRAW_IN - 1) * pow(u, SWAN_DRAWS_AT) +
      (SWAN_SWING - SWAN_DRAW_IN) * pow(u, SWAN_OPENS_AT)

const
  BAND_PASSES = 240  ## Count turns of pulling tight and pushing clear.
    ##   Enough for band round marks that figure holds to stop moving:
    ##     pull travels one point per pass, so band of `BAND_STEPS` needs
    ##     several times its own length to settle end to end.
  SHOVES = 8  ## Count shoves point gets per pass to leave every mark.
  BAND_PULL = 0.5  ## Set how far point goes towards its neighbours' middle.
    ##   Half way is most that stays steady; further and band shivers
    ##     instead of settling.
  CLEAR_PASSES = 12  ## Bound times band may be widened to what it left clear.
    ##   Widening mark moves band, which can hand shortfall to
    ##     mark next door, so settling takes some goes; `checks` measures
    ##     line that comes out rather than trusting that it did.
  CLEAR_ENOUGH = 0.01  ## Set shortfall small enough to stop widening at.
    ##   One hundredth of unit is one fiftieth of thinnest thing drawn, so
    ##     band that is this close is as clear as picture can show.

const
  BOW_SWELL = 2.0  ## Set where bezier's control point starts, in apexes.
    ##   Twice apex is what puts bezier's own middle on it, so this is
    ##     least swelling that could clear what hull touched.
  BOW_MORE = 0.35  ## Set how much further out each try reaches.
  BOW_TRIES = 12  ## Count tries before hull is kept after all.

const
  BEND_MIN = 12'deg  ## Set angle turn must add up to before it is bend.
    ##   Under this is wander of curve drawn as `ROUTE_COUNT` straight bits,
    ##     which nobody reads as change of direction.
  BEND_COST* = 14.0  ## Set line second bend must save to be worth making.
    ##   About width of hand mark: turn reader has to follow should
    ##     buy at least as much as thing it is going round.
  SHARP_MAX* = 15'deg  ## Set angle at one corner past which bend is break.
    ##   Curve sampled at `ROUTE_COUNT` turns few degrees per corner however far
    ##     round it goes, so anything this sharp is change of direction made
    ##     at one point -- which is what rule 24 rules out.



#[ Taut Routes ]#

func isSegmentHitting*(p, q: Point; body: Body): bool =
  ## Test whether this straight stretch passes inside body's outline.
  const steps = 32
  for i in 0..steps:
    let
      t = i / steps
      point: Point = (p.x + (q.x - p.x) * t, p.y + (q.y - p.y) * t)
      offset = bearing(point.x - body.centre.x, point.y - body.centre.y) - body.facing
    if distance(point, body.centre) < outlineRadius(offset) - 0.05:
      return true
  false


func taut*(ends: Ends, way: WayRound): Option[tuple[points: seq[Point], length: float]] =
  ## Pull string tight from hand to hand around two bodies.
  ##   Each end pays out along its own outline, sample by sample, until
  ##     straight stretch between two free ends clears both bodies --
  ##     so reach hugs rim exactly as far as it has to, and where
  ##     straight way is already clear it never hugs at all.
  ##   None after `PASSES_MAX` passes, where `wrapArc` gives up too.
  var
    bearing_a = bearing(ends.a.x - ends.body_a.centre.x, ends.a.y - ends.body_a.centre.y)
    bearing_b = bearing(ends.b.x - ends.body_b.centre.x, ends.b.y - ends.body_b.centre.y)
    arc_a = @[ends.a]
    arc_b = @[ends.b]
  for _ in 0..<PASSES_MAX:
    let
      free_a = arc_a[^1]
      free_b = arc_b[^1]
      is_hitting_a = isSegmentHitting(free_a, free_b, ends.body_a)
      is_hitting_b = isSegmentHitting(free_a, free_b, ends.body_b)
    if not is_hitting_a and not is_hitting_b:
      let
        step = radians(RIM_STEP) * BODY_RADIUS
        length = step * float(arc_a.len + arc_b.len - 2) + distance(free_a, free_b)
      var points = arc_a
      for i in countdown(arc_b.high, 0):
        points.add arc_b[i]
      return some (points, length)
    if is_hitting_a:
      bearing_a = bearing_a + way.a * RIM_STEP
      arc_a.add outlinePoint(ends.body_a.centre, ends.body_a.facing, bearing_a)
    if is_hitting_b:
      bearing_b = bearing_b + way.b * RIM_STEP
      arc_b.add outlinePoint(ends.body_b.centre, ends.body_b.facing, bearing_b)
  none(tuple[points: seq[Point], length: float])


func polylineLength*(points: seq[Point]): float =
  ## Get drawn length of run.
  for i in 0..<points.high:
    result += distance(points[i], points[i+1])


func trimEnd(points: seq[Point], centre: Point, reach: float): seq[Point] =
  ## Cut path where it leaves hand's own mark, so ink starts on
  ##   mark's border rather than under its middle.
  for i, point in points:
    let curr_distance = distance(point, centre)
    if curr_distance >= reach:
      if i == 0:
        return points
      let
        prev = points[i-1]
        prev_distance = distance(prev, centre)
        t = if curr_distance > prev_distance:
              (reach - prev_distance) / (curr_distance - prev_distance)
            else: 0.0
        crossing: Point = (prev.x + (point.x - prev.x) * t,
                           prev.y + (point.y - prev.y) * t)
      return @[crossing] & points[i .. ^1]
  @[points[^1]]


func reversed(points: seq[Point]): seq[Point] =
  ## Walk same run from other end.
  for i in countdown(points.high, 0):
    result.add points[i]


func resample*(points: seq[Point], count: int): seq[Point] =
  ## Say same path as `count` evenly spaced points -- one shape for every
  ##   frame of animation, so route can morph instead of jumping.
  var cumulative = @[0.0]
  for i in 0..<points.high:
    cumulative.add cumulative[^1] + distance(points[i], points[i+1])
  let total = if cumulative[^1] > 0: cumulative[^1] else: 1.0
  var j = 0
  for k in 0..<count:
    let target = total * float(k) / float(count - 1)
    while j < points.len - 2 and cumulative[j+1] < target:
      inc j
    let
      gap = cumulative[j+1] - cumulative[j]
      span = if gap > 0: gap else: 1.0
      t = (target - cumulative[j]) / span
      p = points[j]
      q = points[j+1]
    result.add (p.x + (q.x - p.x) * t, p.y + (q.y - p.y) * t)



#[ Rim Directions ]#

func front*(hand: Point, body: Body): Option[float] =
  ## Get way round rim, from this hand, that heads for its own
  ##   dancer's front.
  ##   Hand's own side turns "front" or "back" into direction by itself,
  ##     so this is whole of what rule naming one has to work out.
  ##   Nothing where hand is dead ahead or dead behind and neither way
  ##     is more frontward than other -- typed absence, not zero
  ##     caller must know to test for.
  let offset = wrap180(bearing(hand.x - body.centre.x, hand.y - body.centre.y) - body.facing)
  if offset =~ 0'deg or abs(offset) =~ 180'deg:
    return none(float)
  some(if offset > 0'deg: -1.0 else: 1.0)


func wayFor*(ends: Ends, level: Option[Level], modifier: Option[Modifier]):
    Option[WayRound] =
  ## Get which way round both bodies this hold says its line goes.
  ##   Not what is shortest -- what dance says: both wraps come round
  ##     front, and low lock round back (rules 4 and 5).  High lock, and
  ##     hold that has named no level or no modifier, has no opinion, and
  ##     `routed` takes short way.
  let sends = sendsHold(level, modifier)
  if sends.isNone:
    return none(WayRound)
  let sides = (a: front(ends.a, ends.body_a), b: front(ends.b, ends.body_b))
  if sides.a.isNone or sides.b.isNone:
    return none(WayRound)  # dead ahead or behind: neither way
  if sends.get == Sends.FrontWay:
    some (sides.a.get, sides.b.get)
  else:
    some (-sides.a.get, -sides.b.get)


func wrapArc*(ends: Ends, way: WayRound): Option[tuple[a, b: Degrees]] =
  ## Measure how far round each body line actually hugs, in degrees.
  ##   `taut` walks these arcs already and throws count away; this keeps
  ##     it, because wrap that does not wrap is not wrap (rule 7) and
  ##     only way to know is to measure what was drawn.
  var
    bearing_a = bearing(ends.a.x - ends.body_a.centre.x, ends.a.y - ends.body_a.centre.y)
    bearing_b = bearing(ends.b.x - ends.body_b.centre.x, ends.b.y - ends.body_b.centre.y)
    free_a = ends.a
    free_b = ends.b
    steps_a = 0
    steps_b = 0
  for _ in 0..<PASSES_MAX:
    let
      is_hitting_a = isSegmentHitting(free_a, free_b, ends.body_a)
      is_hitting_b = isSegmentHitting(free_a, free_b, ends.body_b)
    if not is_hitting_a and not is_hitting_b:
      return some (float(steps_a) * RIM_STEP, float(steps_b) * RIM_STEP)
    if is_hitting_a:
      bearing_a = bearing_a + way.a * RIM_STEP
      free_a = outlinePoint(ends.body_a.centre, ends.body_a.facing, bearing_a)
      inc steps_a
    if is_hitting_b:
      bearing_b = bearing_b + way.b * RIM_STEP
      free_b = outlinePoint(ends.body_b.centre, ends.body_b.facing, bearing_b)
      inc steps_b
  none(tuple[a, b: Degrees])


func isWrappingEnough*(ends: Ends, level: Option[Level], modifier: Option[Modifier]): bool =
  ## Test whether this hold's line really does go round body far enough to
  ##   be lock or wrap it claims to be (rule 7).
  let asked = wayFor(ends, level, modifier)
  if asked.isNone:
    return false
  let arcs = wrapArc(ends, asked.get)
  arcs.isSome and max(arcs.get.a, arcs.get.b) >= WRAP_MIN


func straightReach*(a, b: Point): seq[Point] =
  ## Route reach that goes over everything instead of round it.
  ##   `above` connection passes over head, so from overhead there is
  ##     nothing in its way -- no head, no torso -- and it is drawn straight
  ##     across whatever it crosses (rule 1's one exception).
  ##   Trimmed and resampled like any other reach, so it has same shape
  ##     and animation can morph between it and wrapping one.
  let reach = min(HAND_RADIUS + CAP, distance(a, b) / 3)
  var points = trimEnd(@[a, b], a, reach)
  points = reversed(trimEnd(reversed(points), b, reach))
  resample(points, ROUTE_COUNT)



#[ Settling Past Marks ]#

func alongAt*(points: seq[Point], q: Point): float =
  ## Measure how far along line point nearest `q` lies.
  ##   Distance along, not distance away: line that comes back on itself
  ##     passes near same place twice, so nearness alone cannot say
  ##     where on line something is -- which is exactly what snaking
  ##     reach does (rule 31).
  var
    along = 0.0
    nearest = (distance: Inf, at: 0.0)
  for i, point in points:
    let d = distance(point, q)
    if d < nearest.distance:
      nearest = (d, along)
    if i < points.high:
      along += distance(point, points[i+1])
  nearest.at


func nearestOn*(points: seq[Point], q: Point): float =
  ## Measure how close drawn line comes to point, segments and all.
  ##   Sampled points alone would miss sag between them, which is
  ##     very place line that looks clear stops being clear.
  result = Inf
  for i in 0..<points.high:
    let
      (a, b) = (points[i], points[i+1])
      run = (x: b.x - a.x, y: b.y - a.y)
      square = run.x * run.x + run.y * run.y
      along = if isNoughtSquare(square, BODY_RADIUS^2): 0.0
              else: clamp(((q.x - a.x) * run.x + (q.y - a.y) * run.y) / square, 0.0, 1.0)
      near: Point = (a.x + run.x * along, a.y + run.y * along)
    result = min(result, distance(near, q))


func bendsIn*(points: seq[Point]): int =
  ## Count separate turns drawn line makes -- what it asks reader to
  ##   follow, rather than how many corners it happens to be drawn from.
  ##   Bend is sustained turn one way round: it counts once its corners
  ##     have added up to `BEND_MIN`, however many of them there were, so
  ##     long smooth arc is one bend and not thirty.
  ##   Turning back only starts new bend once *that* has added up to
  ##     `BEND_MIN` too.  Without that, hair of opposite wander in
  ##     curve drawn as straight bits would end arc it is inside and
  ##     same arc would be counted again and again.
  var
    way = 0  # Sign of turning, i.e. -1, 1, or 0 before first corner.
    turned = 0'deg
    against = 0'deg
    is_counted = false
  for i in 1..<points.high:
    let
      into = (x: points[i].x - points[i-1].x, y: points[i].y - points[i-1].y)
      away = (x: points[i+1].x - points[i].x, y: points[i+1].y - points[i].y)
      cross = into.x * away.y - into.y * away.x
      dot = into.x * away.x + into.y * away.y
      corner = fromRadians(arctan2(cross, dot))
    if corner =~ 0'deg:
      continue
    if way == 0:
      way = sgn(float(corner))
    if sgn(float(corner)) == way:
      turned = turned + abs(corner)
      against = 0'deg
    else:
      against = against + abs(corner)
      if against < BEND_MIN:
        continue
      way = -way
      turned = against
      against = 0'deg
      is_counted = false
    if not is_counted and turned >= BEND_MIN:
      inc result
      is_counted = true
  result


func sharpestIn*(points: seq[Point]): Degrees =
  ## Measure worst break in drawn line: most it turns at any one
  ##   of its corners (rule 24).
  ##   Curve drawn as `ROUTE_COUNT` straight bits turns slightly at every one
  ##     of them; corner turns much at one.  So sharpest corner, and
  ##     not total turning, is what tells break from bend.
  for i in 1..<points.high:
    let
      into = (x: points[i].x - points[i-1].x, y: points[i].y - points[i-1].y)
      away = (x: points[i+1].x - points[i].x, y: points[i+1].y - points[i].y)
      cross = into.x * away.y - into.y * away.x
      dot = into.x * away.x + into.y * away.y
    result = max(result, abs(fromRadians(arctan2(cross, dot))))


func crestReach*(points: seq[Point]): Option[tuple[at, offset: float]] =
  ## Say where drawn reach stands furthest off its own chord, and how far
  ##   (rule 24).
  ##   `at` is fraction of chord that happens at, `offset` is how far off it
  ##     reach has got there.
  ##   Sharpest corner says how hard reach turns at one place.  This says
  ##     where turning has put it, which is shape reader sees: same offset
  ##     crammed against one hand reads as kink beside that hand, and
  ##     carried whole way reads as curve.
  ##   Reach that never leaves its chord, or whose chord has no length, has no crest: none.
  let
    a = points[0]
    b = points[^1]
    span = distance(a, b)
  if isNought(span, BODY_RADIUS):
    return
  let along = ((b.x - a.x) / span, (b.y - a.y) / span)
  var crest: tuple[at, offset: float]
  for point in points:
    let
      delta_x = point.x - a.x
      delta_y = point.y - a.y
      offset = abs(delta_y * along[0] - delta_x * along[1])
    if offset > crest.offset:
      crest = ((delta_x * along[0] + delta_y * along[1]) / span, offset)
  if not isNought(crest.offset, BODY_RADIUS):
    result = some(crest)


func readingCost*(points: seq[Point]): float =
  ## Measure what drawn reach asks of reader: its length, and its turns.
  ##   Turn is worth `BEND_COST` of line: taking one has to save at least
  ##     that much to be worth following (rule 23).
  polylineLength(points) + BEND_COST * float(bendsIn(points))


func letGo*(a, b: Point; marks: seq[Mark]; release: Release): seq[Point] =
  ## Route settled reach as string pulled taut past marks in its
  ##   way, and straight everywhere else (rule 22).
  ##   Line through hand cell it does not end on says that hand is
  ##     held; line through chevron hides facing.  So line is
  ##     band, pinned at two hands, that no mark may be inside.
  ##   It is found as band finds its own shape: start it somewhere,
  ##     then take turns pulling it tight -- each point drawn towards
  ##     midpoint of its neighbours -- and pushing whatever has ended up
  ##     inside mark back out to that mark's edge.  Where nothing is in
  ##     way, pulling wins outright and band is straight; where
  ##     something is, band lies along its edge and leaves on side
  ##     it was already passing.
  ##     Cost of relaxing rather than solving: shape is settled
  ##       state of one hundred small steps, not closed form, and mark
  ##       sitting exactly on straight line is turned either way by
  ##       arithmetic hair.  Accepted -- it is what real band does, and
  ##       result is measured rather than trusted.
  ##   `release` is where band is let go from, which is what decides which
  ##     way round each mark it settles: on straight line, or bowed clear over
  ##     everything on one side or other.  `clearedReach` is what chooses between them.
  ##   Reach is drawn as `ROUTE_COUNT` points joined by straight segments, and
  ##     segment is chord across whatever band is bending round --
  ##     which falls inside curve it stands on.  So each mark is asked
  ##     for slightly more than it needs, by exactly that depth, and
  ##     drawn line is then measured against what marks really are.
  let span = distance(a, b)
  if marks.len == 0 or isNought(span, BODY_RADIUS):
    return straightReach(a, b)
  let
    along = ((b.x - a.x) / span, (b.y - a.y) / span)
    across = (-along[1], along[0])

  func asDrawn(points: seq[Point]): seq[Point] =
    ## Cut one way past marks back to hands' own edges and sample it
    ##   as every reach is, so any two of them can be compared -- and so
    ##   animation can morph between one and wrapping reach.
    let reach = min(HAND_RADIUS + CAP, span / 3)
    var cut = trimEnd(points, a, reach)
    cut = reversed(trimEnd(reversed(cut), b, reach))
    resample(cut, ROUTE_COUNT)

  func placed(x, y: float): Point =
    ## Put point back where it belongs: so far along chord, so far off
    ##   it.
    (a.x + along[0] * x + across[0] * y, a.y + along[1] * x + across[1] * y)

  func bowedPast(asked: seq[Mark], side: float): seq[Point] =
    ## Draw one-bend way past everything: single curve pinned at two
    ##   hands and held to one side of chord (rules 23 and 24).
    ##   `side` signs each offset off chord: one along its normal, minus one against it.
    ##   Marks are read as sky-line first: how far out string would
    ##     have to be at each step to clear everything reaching that far.
    ##     Its upper hull is taut string on that side -- shortest
    ##     line that turns one way only -- and its apex says where bulge
    ##     belongs and how far out it has to go.
    ##   Line drawn is not that hull, though.  Hull is polyline and
    ##     its apex is corner; rule 24 asks for curve.  So hull is
    ##     read as guide and reach is **one quadratic bezier** over
    ##     same apex, swelled until it clears every mark -- which turns
    ##     one way only, as bezier does, and has no break in it.
    ##     Cost of curve over hull: slightly more line, since
    ##       bezier passes short of its control point and has to reach
    ##       further out to clear what hull touched exactly.  Accepted
    ##       -- it is difference between bend and break.
    var sky = @[0.0]  # pinned at hand it starts from
    for step in 1..<BAND_STEPS:
      let x = span * float(step) / float(BAND_STEPS)
      var pushed = 0.0
      for mark in asked:
        let
          to_mark = (mark.centre.x - a.x, mark.centre.y - a.y)
          centre_x = to_mark[0] * along[0] + to_mark[1] * along[1]
          centre_y = side * (to_mark[0] * across[0] + to_mark[1] * across[1])
          reach = mark.clear * mark.clear - (x - centre_x) * (x - centre_x)
        if reach > 0:
          pushed = max(pushed, centre_y + sqrt(reach))
      sky.add pushed
    sky.add 0.0  # and at hand it ends on
    # Upper hull of sky-line, walked left to right: point stays
    # only while line to it still turns same way as one before.
    var hull: seq[int]
    for i in 0..sky.high:
      let x = span * float(i) / float(BAND_STEPS)
      while hull.len >= 2:
        let
          (prev, last) = (hull[^2], hull[^1])
          (prev_x, last_x) = (span * float(prev) / float(BAND_STEPS),
                      span * float(last) / float(BAND_STEPS))
        if (last_x - prev_x) * (sky[i] - sky[prev]) - (sky[last] - sky[prev]) * (x - prev_x) <= 0:
          break
        discard hull.pop()
      hull.add i
    result = @[]
    for i in hull:
      result.add placed(span * float(i) / float(BAND_STEPS), side * sky[i])
    # Where hull stands furthest off chord is where curve wants
    # its control point.  Flat hull is straight reach and wants none.
    var apex = 0
    for i in hull:
      if sky[i] > sky[apex]:
        apex = i
    if isNought(sky[apex], BODY_RADIUS):
      return
    let at = span * float(apex) / float(BAND_STEPS)

    func curveWith(swell: float): seq[Point] =
      ## Draw bezier from hand to hand over control point this far out.
      let hold = placed(at, side * swell * sky[apex])
      for step in 0..BAND_STEPS:
        let
          t = float(step) / float(BAND_STEPS)
          k = (1 - t) * (1 - t)
          m = 2 * (1 - t) * t
          n = t * t
        result.add (k * a.x + m * hold.x + n * b.x,
                    k * a.y + m * hold.y + n * b.y)

    # Bezier sags inside its control point, so it is swelled until it
    # really is clear of everything, and hull is kept for case --
    # mark sitting almost on hand -- where no swelling does it.
    for try_number in 0..BOW_TRIES:
      let
        curve = curveWith(BOW_SWELL + BOW_MORE * float(try_number))
        is_clear = asked.allIt(nearestOn(curve, it.centre) >= it.clear)
      if is_clear:
        return curve

  func drawnOver(asked: seq[Mark]): seq[Point] =
    ## Find shortest way past marks: band let go from straight line
    ##   and left to settle.
    var band: seq[Point]
    for step in 0..BAND_STEPS:
      band.add placed(span * float(step) / float(BAND_STEPS), 0.0)
    # One loop for each axis of data: pass, point of band, shove, mark.
    # Split would hide its shape.
    for pass_number in 1..BAND_PASSES:
      for i in 1..<band.high:
        let
          pull: Point = ((band[i-1].x + band[i+1].x) / 2,
                         (band[i-1].y + band[i+1].y) / 2)
        band[i] = (band[i].x + (pull.x - band[i].x) * BAND_PULL,
                   band[i].y + (pull.y - band[i].y) * BAND_PULL)
        # Pushed out of mark it is deepest inside, and then out of
        # whatever that put it into, and so on.  Marks overlap -- chevron
        # is row of them along its own legs -- so point shoved clear of
        # each in turn ends up inside one before; deepest first is
        # what actually leaves whole huddle.
        for shove in 1..SHOVES:
          var
            deepest = none(int)
            depth = 0.0
          for k, mark in asked:
            let into = mark.clear - distance(band[i], mark.centre)
            if into > depth:
              depth = into
              deepest = some(k)
          if deepest.isNone:
            break
          let mark = asked[deepest.get]
          # Out to edge, as it already lay; point exactly on
          # mark's centre has no way of its own, so it takes band's.
          var away = (x: band[i].x - mark.centre.x,
                      y: band[i].y - mark.centre.y)
          if isNought(hypot(away.x, away.y), BODY_RADIUS):
            let run = (x: band[i+1].x - band[i-1].x,
                       y: band[i+1].y - band[i-1].y)
            away = (x: -run.y, y: run.x)
          let length = hypot(away.x, away.y)
          band[i] = (mark.centre.x + away.x / length * mark.clear,
                     mark.centre.y + away.y / length * mark.clear)
    band

  func sagged(asked: seq[Mark], length: float): seq[Mark] =
    ## Grow each mark by how deep drawn chord across it cuts.
    let step = length / float(ROUTE_COUNT - 1)
    for mark in asked:
      result.add (mark.centre, mark.clear + step * step / (8 * mark.clear))

  # Widened until line as drawn, and not merely band behind it,
  # really does clear every mark.
  var
    asked = marks
    length = span
  for _ in 0..CLEAR_PASSES:
    let grown = sagged(asked, length)
    result = asDrawn(
      case release
      of Release.Straight: drawnOver(grown)
      of Release.Across: bowedPast(grown, 1.0)
      of Release.Opposite: bowedPast(grown, -1.0)
    )
    length = polylineLength(result)
    var lost = 0.0
    for i, mark in marks:
      let short = mark.clear - nearestOn(result, mark.centre)
      if short > 0:
        asked[i].clear += short
        lost = max(lost, short)
    if lost < CLEAR_ENOUGH:
      break



#[ Winding And Crossings ]#

func wound*(
  a, b: Point; across: Point; start, swept: Degrees; radius = BODY_RADIUS; share = 1.0
): seq[Point] =
  ## Route one reach of wound pair: shadow wound arm casts from
  ##   above (rules 27 and 28).
  ##   Two held hands sit on their own bodies' rims, one body's radius off
  ##     pair's axis, and winding pair carries them round that axis.
  ##     From above all that is left of going round is how far off axis
  ##     arm is, which swings with angle -- so reach's offset is
  ##     `radius * sin` of angle that runs from what one hand makes with
  ##     axis to what other does, long way round if pair has
  ##     wound further.
  ##   That is whole of drawing.  At no wind, angle holds still
  ##     and reach is straight.  At half turn it sweeps half way round
  ##     and offset crosses axis once: pair makes **cross**.  At
  ##     whole turn it sweeps whole way and crosses twice, once by
  ##     each dancer, with **diamond** between: rule 27's shape, arrived
  ##     at rather than imposed.
  ##   Nothing else moves off chord, so ends stay exactly on their
  ##     hands and turn's frames blend into one another without jump --
  ##     which is what rule 28 asks for.
  ##   `share` is how much of pair's swing this reach carries, which is
  ##     all of it until pair is wound past whole turn (rule 31).  At
  ##     none it is plain chord between its two hands, which is
  ##     straight connection swan is built round.
  var points: seq[Point]
  let
    (phi_a, sweep) = (radians(start), radians(swept))
    swing = radius * share
    offset_a = swing * sin(phi_a)
    offset_b = swing * sin(phi_a + sweep)
    # Wound strands pull in on each other where they are wound, and are
    # held apart only where they are held: at hands.
    wind = turns(swept)
    nip = WIND_NIP * min(abs(wind) / 1'turns, 1.0) +
        WIND_NIP_MORE * wayThrough(wind)
  for step in 0..BAND_STEPS:
    let
      t = float(step) / float(BAND_STEPS)
      drawn_in = swing * (1 - nip * sin(PI * t))
      # Chord's own offset taken out and swung one put in, so
      # two ends are hands however far middle has gone round.
      swung = drawn_in * sin(phi_a + sweep * t) -
          (offset_a + (offset_b - offset_a) * t)
    points.add (a.x + (b.x - a.x) * t + across.x * swung,
             a.y + (b.y - a.y) * t + across.y * swung)
  let reach = min(HAND_RADIUS + CAP, distance(a, b) / 3)
  var cut = trimEnd(points, a, reach)
  cut = reversed(trimEnd(reversed(cut), b, reach))
  resample(cut, ROUTE_COUNT)


func clearedReach*(a, b: Point; marks: seq[Mark]): seq[Point] =
  ## Route settled reach plainest way past marks it does not join
  ##   (rules 22 and 23).
  ##   Band let go from straight line finds *shortest* way past
  ##     marks -- which can be weave, one mark passed on left and
  ##     next on right, and reader has to follow every one of
  ##     those turns.  Length is not only thing picture costs.
  ##   So band is also let go from bow right over one side, and from
  ##     one right over other, and three are judged on **length and
  ##     turns together** (`readingCost`): turn has to save more than
  ##     `BEND_COST` of line to be worth making reader follow it.  In most
  ##     of these figures one bend does whole job for some units more.
  ##   All three are weighed, every time.  Shortest way was once taken
  ##     unweighed wherever it turned little and turned smoothly, on
  ##     grounds that nothing could be plainer -- but taut band hugs
  ##     whichever mark it meets, and mark near hand puts whole of that
  ##     hug against that hand.  Line then runs dead straight to its far
  ##     end and bends only there, which reads as kink beside hand
  ##     however few degrees each corner turns (rule 24, and `crestReach`
  ##     measures it).  B04 and B23 of Reference were drawn that way.
  ##     Cost of weighing always: three band relaxations per settled
  ##       reach where one sometimes did.  Accepted -- shape is what
  ##       page is for, and it buys curve over kink.
  ##     Margin can be slight: on those two, bow wins by hundredth of
  ##       unit of line.  Preference is real but thin, and it is
  ##       Reference's fixtures that keep flip from passing unseen.
  result = letGo(a, b, marks, Release.Straight)
  var least = readingCost(result)
  for release in Release.Across..Release.high:
    let
      tried = letGo(a, b, marks, release)
      cost = readingCost(tried)
    if cost < least:
      least = cost
      result = tried


func crossings*(one, other: seq[Point]): seq[Point] =
  ## Find where two drawn reaches cross, so each crossing can be broken.
  ##   Segment against segment, and where they really cross rather than
  ##     where their sampled points come close.  Two lines crossing steeply
  ##     pass between one another's points without any pair of them being
  ##     near at all, which is how one cross went unbroken.
  ##   In order along `one`, so arm that dives can be alternated from
  ##     first crossing to last (rules 14, 27, 29).
  for i in 0..<one.high:
    for j in 0..<other.high:
      let
        p = one[i]
        q = other[j]
        r = (x: one[i+1].x - p.x, y: one[i+1].y - p.y)
        s = (x: other[j+1].x - q.x, y: other[j+1].y - q.y)
        turn_of = r.x * s.y - r.y * s.x
      if isNoughtSquare(turn_of^2, (r.x^2 + r.y^2) * (s.x^2 + s.y^2)):
        continue  # running parallel, never meeting
      let
        gap = (x: q.x - p.x, y: q.y - p.y)
        along = (gap.x * s.y - gap.y * s.x) / turn_of
        across = (gap.x * r.y - gap.y * r.x) / turn_of
      if along < 0 or along > 1 or across < 0 or across > 1:
        continue  # lines meet, drawn bits do not
      let at: Point = (p.x + r.x * along, p.y + r.y * along)
      # One point per crossing: two segments of one reach can both meet
      # same segment of other where they turn across it, and duplicate that
      # makes is same point twice, so it is sameness of point that drops it.
      #   Folding by `BREAK` instead dropped two genuine crossings that fell
      #     closer than one gap's width, which states one over-under where
      #     there are two.  It bit on chain between diamond and swan, where
      #     third crossing ran within eleven units of second from 1.22 turns
      #     to 1.37 and was drawn with no break at all.
      if result.len == 0 or distance(result[^1], at) > SAME_SPOT:
        result.add at


const
  DAYLIGHT = LINK_WIDTH * 2 / 5  ## Leave space between cut end and what it
                            ##   passes under.
    ##   Two fifths of stroke either side.
    ##   At none, cut ends sit against thing they pass beneath and break reads as touch rather than
    ##     as clearance; at half stroke or more, gap opens past what it hides and reads as hole in
    ##     line again.
    ##   Settled by looking (rules 33 to 35): swan and diamond were drawn
    ##     side by side at four clearances and Architect chose between
    ##     third of stroke and half of it.
  GRAZING = 0.25  ## Set least sine of crossing angle break is sized from.
    ##   Two reaches meeting almost head on hide unbounded length of one
    ##     another; gap that long is hole in picture, so angle is floored
    ##     and grazing pair takes widest break drawing will draw.

func headingAt(points: seq[Point], at: Point): Radians =
  ## Say which way reach is going where it passes nearest this point.
  ##   Angle runs from page's right toward its foot, as `arctan2` reads page whose y grows down.
  ##     Only difference of two headings is read, so where angle starts is free.
  var near = (distance: Inf, index: 0)
  for i, point in points:
    let d = distance(point, at)
    if d < near.distance:
      near = (d, i)
  let
    a = points[max(near.index-1, 0)]
    b = points[min(near.index+1, points.high)]
  Radians(arctan2(b.y - a.y, b.x - a.x))


func hidesAt*(under, over: seq[Point]; at: Point): float =
  ## Say how wide gap in under reach is where over one crosses it.
  ##   Break is **shadow of line crossing over it**.  That line covers its
  ##     own width square on and more at slant, which is its width over
  ##     sine of angle between them.
  ##   Round caps put half width back on each end of gap, so what is
  ##     written is shadow plus one whole width, and `DAYLIGHT` either
  ##     side so cut ends do not touch what they pass beneath.
  ##   Break sized any other way is number rather than shadow, and reads
  ##     as gap in line wherever it is wider than thing it hides.
  var between = abs(headingAt(under, at) - headingAt(over, at))
  while between > Radians(PI):
    between = Radians(2 * PI) - between
  if between > Radians(PI / 2):
    between = Radians(PI) - between
  LINK_WIDTH / max(sin(between), GRAZING) + LINK_WIDTH + 2 * DAYLIGHT


func gapFor*(at, span, wide: float): tuple[opens, shuts: float] =
  ## Say where gap for crossing this far along reach opens and shuts.
  ##   Gap slides rather than hangs off end.  Crossing lying within half
  ##     break of hand would leave stub too short to draw at all, and
  ##     reach stopping short of its hand reads as unfinished line, never
  ##     as one passing beneath something -- which is whole of what break
  ##     is for (rule 14).
  ##   Centred on its crossing, always.  Break says line passes under
  ##     another one, and it says it where they cross; gap pushed to one
  ##     side leaves crossing drawn whole and puts hole in line where
  ##     nothing happens.
  ##   Narrowed, rather than slid, where crossing lies near hand.  Every
  ##     break was once same length and one that would not fit was left
  ##     off; threshold for that was exactly gap hanging off end, so
  ##     crossing hair inside it kept whole gap and left piece of line
  ##     shorter than line is wide.  Round cap draws such piece as dot,
  ##     and reach ending in dot reads as detached from its hand.
  ##     So gap gives way instead: piece left at each hand is never
  ##       shorter than `SEEN_RUN`, and break shrinks to make room.
  ##     Cost: breaks near hand are shorter than breaks in middle, where
  ##       before they were all one length.  Accepted -- break that hides
  ##       its crossing is what rule 14 asks for, and it still does.
  ##   Break narrower than line it hides says nothing at all, so crossing
  ##     with no room for that much carries none.
  let
    room = min(at, span - at) - SEEN_RUN
    half = min(wide / 2, room)
  if 2 * half < LINK_WIDTH:
    return (at, at)
  (at - half, at + half)


func alongPoints(points: seq[Point]): seq[float] =
  ## Measure how far along reach each of its points sits.
  result = @[0.0]
  for i in 0..<points.high:
    result.add result[^1] + distance(points[i], points[i+1])


func atAlong(points: seq[Point], along: seq[float], want: float): Point =
  ## Get point this far along reach, reading between two samples where it
  ##   falls between them.
  for i in 0..<points.high:
    if along[i+1] >= want:
      let step = along[i+1] - along[i]
      if step <= 0:
        return points[i]
      let part = (want - along[i]) / step
      return (x: points[i].x + (points[i+1].x - points[i].x) * part,
              y: points[i].y + (points[i+1].y - points[i].y) * part)
  points[^1]


func runsOutside(
  points: seq[Point], along: seq[float], gaps: seq[tuple[opens, shuts: float]]
): seq[Run] =
  ## Collect what is left of reach once its gaps are taken out.
  ##   Each piece is cut exactly on its gap's edge, between samples where
  ##     that is where edge lies.  Dropping whole samples instead widened
  ##     every gap by up to one step at each end and took as much off
  ##     pieces beside it, which is what left stub too short to read
  ##     however gap was placed.
  ##   Gap of no width is no gap, and takes nothing out.
  var shut: seq[tuple[opens, shuts: float]]
  for gap in gaps:
    if gap.shuts > gap.opens:
      shut.add gap
  shut.sort(proc (a, b: tuple[opens, shuts: float]): int = cmp(a.opens, b.opens))
  var
    keep: seq[tuple[from_here, to_there: float]]
    at = 0.0
  for gap in shut:
    if gap.opens > at:
      keep.add (at, gap.opens)
    at = max(at, gap.shuts)
  if at < along[^1]:
    keep.add (at, along[^1])
  for stretch in keep:
    if stretch.to_there <= stretch.from_here:
      continue
    var run = @[atAlong(points, along, stretch.from_here)]
    for i, point in points:
      if along[i] > stretch.from_here and along[i] < stretch.to_there:
        run.add point
    run.add atAlong(points, along, stretch.to_there)
    if run.len > 1:
      result.add run


func cutGapsAt*(points, over: seq[Point]; centres: seq[Point]): seq[Run] =
  ## Break reach at every place it runs under another, not only first.
  ##   Each gap is as wide as what hides it there, which is why reach that
  ##     crosses over is wanted here and not only its crossings.
  if centres.len == 0:
    return @[points]
  let along = alongPoints(points)
  var gaps: seq[tuple[opens, shuts: float]]
  for centre in centres:
    var nearest = (distance: Inf, at: 0.0)
    for i, point in points:
      let d = distance(point, centre)
      if d < nearest.distance:
        nearest = (d, along[i])
    gaps.add gapFor(nearest.at, along[^1], hidesAt(points, over, centre))
  runsOutside(points, along, gaps)



#[ Emitted Reach ]#

func routed*(ends: Ends, way = none(WayRound)):
    Option[tuple[points: seq[Point], way: WayRound]] =
  ## Route one reach: hand border to hand border, wrapping wherever it must.
  ##   With nothing said it takes short way round.  Hand it one of `WAYS`
  ##     and it takes that one instead, whatever length -- which is how
  ##     whole move keeps to one side of body from first frame to last.
  var best = none(tuple[points: seq[Point], length: float, way: WayRound])
  for combination in (if way.isSome: @[way.get] else: @WAYS):
    let pulled = taut(ends, combination)
    if pulled.isSome and (best.isNone or pulled.get.length < best.get.length):
      best = some (pulled.get.points, pulled.get.length, combination)
  if best.isNone:
    return none(tuple[points: seq[Point], way: WayRound])
  let reach = min(HAND_RADIUS + CAP, polylineLength(best.get.points) / 3)
  var points = trimEnd(best.get.points, ends.a, reach)
  points = reversed(trimEnd(reversed(points), ends.b, reach))
  some (resample(points, ROUTE_COUNT), best.get.way)


func oneWayRound*(frames: seq[Ends]): WayRound =
  ## Settle single way round whole move is drawn with.
  ##   Moving reach is interpolated between frames it is sampled at, so
  ##     two neighbouring frames that disagree about which side of body
  ##     line passes are drawn, in between, as line sweeping straight
  ##     through that body.  One way for whole move makes that
  ##     impossible: no two frames can disagree if there is only one answer.
  ##   It has to be way every frame can actually be routed, so ones
  ##     that fail anywhere are dropped and shortest of rest wins.
  var best = none(tuple[way: WayRound, total: float])
  for combination in WAYS:
    var
      total = 0.0
      is_served = true
    for ends in frames:
      let pulled = taut(ends, combination)
      if pulled.isNone:
        is_served = false
        break
      total += polylineLength(pulled.get.points)
    if is_served and (best.isNone or total < best.get.total):
      best = some (combination, total)
  doAssert best.isSome,
    &"No way round serves every frame of this move; got `{frames.len}` frames."
  best.get.way


func splitAt*(runs: seq[Run], midpoint: Point): tuple[near, far: seq[Run]] =
  ## Cut reach in two at point nearest `midpoint`, so it can be drawn in two
  ##   shades that meet there.
  ##   Two halves share that point, so join is join and not gap;
  ##     and any break over-and-under crossing has already cut stays cut,
  ##     because runs are split rather than rebuilt.
  var best = (distance: Inf, run_index: 0, point_index: 0)
  for i, run in runs:
    for j, point in run:
      let d = distance(point, midpoint)
      if d < best.distance:
        best = (d, i, j)
  var
    near = runs[0..<best.run_index] & @[runs[best.run_index][0..best.point_index]]
    far = @[runs[best.run_index][best.point_index .. ^1]] & runs[best.run_index+1 .. ^1]
  for run in near:
    if run.len > 1:
      result.near.add run
  for run in far:
    if run.len > 1:
      result.far.add run


func smoothed*(run: Run): string =
  ## Say run of points as one smooth curve instead of chain of straight
  ##   bits (rule 35).
  ##   Reach is stored as `ROUTE_COUNT` points because that is what lets it
  ##     morph, and drawn between them it is polygon.  Where it hardly
  ##     turns nobody can tell; where it turns hard -- swan's lobes, which
  ##     double back inside handful of points -- polygon is exactly
  ##     what is seen, and it reads as jagged.
  ##   So points become *control* points of quadratics and
  ##     midpoints between them become places curve passes through.  Every
  ##     corner is rounded by half its own segments, ends stay exactly
  ##     on their hands, and line that turns couple of degrees per corner
  ##     moves by fraction of its own width.
  ##   Command count follows point count, which is fixed, so
  ##     smoothed reach morphs exactly as straight-sided one did.
  result = "M" & coordinates(run[0])
  for i in 1..<run.high:
    let midpoint: Point = ((run[i].x + run[i+1].x) / 2,
                      (run[i].y + run[i+1].y) / 2)
    result.add " Q" & coordinates(run[i]) & " " & coordinates(midpoint)
  result.add " L" & coordinates(run[^1])


func reachMarkup*(runs: seq[Run], ink: string): string =
  ## Draw one shade's worth of reach as single path.
  var pieces: seq[string]
  for run in runs:
    if run.len > 1:
      pieces.add smoothed(run)
  let path_data = pieces.join(" ")
  &"""<path d="{path_data}" fill="none" stroke="{ink}"""" &
      &""" stroke-width="{LINK_WIDTH}" stroke-linecap="round"""" &
      """ stroke-linejoin="round"/>"""


func cutGap*(points: seq[Point], over: seq[Point]): seq[Run] =
  ## Break under reach where over one crosses it.
  ##   Where they cross, and nowhere else: break says reach passes
  ##     beneath something, so pair that never meets carries none.
  ##     Cutting at whichever point came nearest instead broke every
  ##     parallel pair, at end nearest point ties on.
  ##   Same crossings and same gaps as wound pair's, through same two
  ##     funcs, since one break should read like every other.
  cutGapsAt(points, over, crossings(points, over))
