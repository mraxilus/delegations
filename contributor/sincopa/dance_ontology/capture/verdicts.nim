## Judge whether path of phone holds, by what solver was never told, and find heading of room.
##
##   |----------|-------------------------------------------------------------------------|
##   | Code     | Meaning                                                                 |
##   |----------|-------------------------------------------------------------------------|
##   | Weight   | how far pull of ground that came out is off true one, as share          |
##   | Unseen   | how far marks fall off in pictures that room was not solved for, as     |
##   |          |   share of width of picture                                             |
##   | Gap      | how far film and chip part across time with no film, in spreads of chip |
##   | Upright  | how far upright edges in pictures stand off upright of room, in degrees |
##   | Blind    | longest time in film for which too few marks were held while phone      |
##   |          |   moved, in seconds                                                     |
##   | judged   | each of these, with bound that it has to keep                           |
##   | Late     | how far clocks of film and chip part, in seconds                        |
##   | Silent   | longest time between pictures for which chip said nothing, in seconds   |
##   | headed   | room turned so that most level edges run along its axes                 |
##   |----------|-------------------------------------------------------------------------|
##
##   Path is refused where one of them breaks its bound, or where `Unseen` cannot be read.
##     Nobody then has to look at pictures to know that path is wrong.
##   Solver was never told four of them, and made none of them small:
##     - weight, which shows whether size of room is right;
##     - pictures between solved ones, which show whether phone went there as path says;
##     - edges of doors and walls, which show whether room stands upright, and lens is right;
##     - how long film or chip said nothing.
##   Solver does make `Gap` and `Late` small, so they only show where it could not.
##     Clocks of one phone agree within few milliseconds, so more says that chip or film lies.
##   Measure that recording cannot give is none, as edges in field with no wall.
##     Measure that comes out as no number is broken, and never none.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options]

import ./[axes, greys, lenses, rooms, trails, walks]
from ./motions import WEIGHT


type  #  Define what path is judged by.
  Measure* {.pure.} = enum  ## Define what is measured of path.
    Weight, Unseen, Gap, Upright, Blind, Late, Silent

  Verdict* = array[Measure, Option[float]]  ## Define what was measured, and none for what was not.

  Edge = object  ## Define straight edge in picture, as plane through camera and edge.
    normal: Vector  ## Hold way square to that plane, in room, one long.
    weight: float

const
  BOUNDS*: array[Measure, float] = [
    Measure.Weight: 0.03, Measure.Unseen: 6.0 / 1920.0, Measure.Gap: 3.0, Measure.Upright: 1.0,
    Measure.Blind: 1.5, Measure.Late: 0.012, Measure.Silent: 0.2]
    ## Set most that each may be: between first real recording and ones that were broken on purpose.
    ##   `PROVENANCE.md`, section on phone in room, gives both.
    ##   Silence is bound by time between moments.

const  #  Set how edges are read.
  SIZE_EDGES = 1  ## Read edges in picture of so many halvings.
  REACH = 5  ## Weigh edge over so many points to each side.
  EVERY = 2  ## Look at each point that lies so many apart, across and down.
  STRONG = 60.0'f32  ## Ask slopes for so much, squared, on mean of points about it.
  STRAIGHT = 0.03'f32  ## Let slopes along edge be this share of those across it.
  BLUR_MOST = 1.5  ## Read no edge in picture that phone smeared by more points.
  LEAN_MOST = degToRad(8.0)  ## Take edge that leans by less as upright one.
  EDGES_LEAST = 300  ## Ask for so many before they say anything.
  CLOSE = degToRad(1.0)  ## Take mean of edges within so much of lean that most have.
  ASIDE_LEAST = degToRad(8.0)  ## Ask plane of edge to stand so far off heading of room.
  FACINGS = 6  ## Sort upright edges by way in which they face, each sixth of half turn.
  BINS_LEAN = 32  ## Sort leans by half degree.
  BINS = 180  ## Sort headings by half degree, up to right angle.
  SHARPNESS = 2.0  ## Ask heading that most edges have for so many times mean of all.

const  #  Set what counts as gap, and as blind.
  GAP_LEAST = 1.0  ## Take time between pictures as gap from so many seconds on.
  UNSEEN_LEAST = 100  ## Ask reel for so many marks before it says anything.
  MARKS_LEAST* = 12
    ## Ask picture for so many marks, or it holds phone by nothing; `surveys` reaches it too.



#[ Edges ]#

func edges(
  room: Room; moment: int; take: Take; grey: Grey
): seq[Edge] =
  ## Read straight edges of picture, each as plane in room.
  ##   Point that lies on edge has slopes that all run one way (structure tensor).
  ##   Picture is halved one, since slopes of sharp edge lean too far: by fifth, as measured on
  ##       first real recording.
  let
    (width, height) = (grey.width, grey.height)
    camera = room.moments[moment].axes * take.camera * toAxes(room.glasses[take.lens].lean)
  template side(i, step, beside: int): int =
    ## Add up three points in row, by 3, 10 and 3 (Scharr), so slope leans to neither axis.
    3 * int(grey.cells[i+step-beside]) + 10 * int(grey.cells[i+step]) +
      3 * int(grey.cells[i+step+beside])
  template slopeAcross(i: int): float32 =
    ## Read slope across at point.
    float32(side(i, 1, width) - side(i, -1, width)) / 32'f32
  template slopeDown(i: int): float32 =
    ## Read slope down at point.
    float32(side(i, width, 1) - side(i, -width, 1)) / 32'f32
  for y in countup(REACH + 1, height - REACH - 2, EVERY):
    for x in countup(REACH + 1, width - REACH - 2, EVERY):
      let i = y * width + x
      if slopeAcross(i) * slopeAcross(i) + slopeDown(i) * slopeDown(i) < 2'f32 * STRONG: continue
      var (xx, xy, yy) = (0'f32, 0'f32, 0'f32)
      for down in -REACH..REACH:
        for across in -REACH..REACH:
          let
            k = i + down * width + across
            (a, b) = (slopeAcross(k), slopeDown(k))
          xx += a * a
          xy += a * b
          yy += b * b
      let
        root = sqrt(0.25'f32 * (xx - yy) * (xx - yy) + xy * xy)
        (most, least) = (0.5'f32 * (xx + yy) + root, 0.5'f32 * (xx + yy) - root)
      if most < STRONG * float32((2 * REACH + 1) * (2 * REACH + 1)) or least > STRAIGHT * most:
        continue

      # Stand plane through camera and two places on edge.
      let
        turn = 0.5'f32 * arctan2(2'f32 * xy, xx - yy) + float32(0.5 * PI)
        along = Spot(x: cos(turn), y: sin(turn)) * float32(REACH)
        at = Spot(x: float32(x), y: float32(y))
        scale = float32(1 shl SIZE_EDGES)
      template way(spot: Spot): Vector =
        ## Get way in room in which spot lies.
        camera.outward(room.straightened(take.lens, (spot * scale).toRay(take.focal, take.middle)))
      let normal = cross(way(at - along), way(at + along)).unit
      if normal.isSome: result.add Edge(normal: normal.get, weight: sqrt(float(most)))


func leaning(edges: openArray[Edge]; heading: Option[float]): Option[float] =
  ## Measure how far most upright edges lean, in radians: mean over ways in which they face, each
  ##     by how many edges face so.
  ##   Edge that runs up has plane whose normal lies level, and tells of lean in that way alone.
  ##   Board of floor that runs away from phone looks upright too, and each such one leans anew.
  ##     Its plane holds heading of room, so edge whose plane holds one says nothing here.
  ##     Lean is one that most edges share as well, and never mean of all.
  ##   None where too few edges face any one way.
  var (leaned, faced) = (0.0, 0.0)
  for facing in 0..<FACINGS:
    var
      votes: array[BINS_LEAN, float]
      count = 0
    template toBin(lean: float): int = int((lean / LEAN_MOST + 1.0) * 0.5 * BINS_LEAN)
      ## Find bin of lean.
    template near(edge: Edge): Option[float] =
      ## Read lean of edge that faces so, by one side of its plane.
      block:
        let
          turn = arctan2(edge.normal.y, edge.normal.x)
          sign = if turn < 0.0: -1.0 else: 1.0
          own = int(euclMod(turn, PI) / PI * FACINGS) mod FACINGS
          lean = arcsin(clamp(sign * edge.normal.z, -1.0, 1.0))
          # Normal lies square to heading that plane holds, and room has one each right angle.
          aside = euclMod(turn - heading.get(turn + 0.25 * PI) + 0.25 * PI, 0.5 * PI) - 0.25 * PI
        if own == facing and abs(lean) < LEAN_MOST and abs(aside) > ASIDE_LEAST: some(lean)
        else: none(float)
    for edge in edges:
      let lean = edge.near
      if lean.isNone: continue
      votes[toBin(lean.get)] += edge.weight
      inc count
    if count < EDGES_LEAST: continue

    # Take mean about bin that most edges fall in.
    var best = 1
    template about(i: int): float = votes[i-1] + votes[i] + votes[i+1]
      ## Add up votes of lean and of ones beside it.
    for i in 1..BINS_LEAN - 2:
      if about(i) > about(best): best = i
    let middle = ((float(best) + 0.5) / BINS_LEAN * 2.0 - 1.0) * LEAN_MOST
    var (sum, whole) = (0.0, 0.0)
    for edge in edges:
      let lean = edge.near
      if lean.isNone or abs(lean.get - middle) > CLOSE: continue
      sum += edge.weight * lean.get
      whole += edge.weight
    leaned += abs(sum)  # Mean lean of this facing, times what all of its edges weigh.
    faced += whole
  if faced > 0.0: result = some(leaned / faced)


func heading(edges: openArray[Edge]): Option[float] =
  ## Find heading that most level edges have, within right angle; none where none stands out.
  ##   Edge is taken as level, and one that is not then votes for some heading at random.
  var votes: array[BINS, float]
  for edge in edges:
    let level = cross(edge.normal, (0.0, 0.0, 1.0))
    if norm(level) < 0.3 or abs(edge.normal.z) < 0.1: continue  # Seen from above, or upright.
    let turn = euclMod(arctan2(level.y, level.x), 0.5 * PI)
    votes[int(turn / (0.5 * PI) * BINS) mod BINS] += edge.weight
  var
    best = 0
    whole = 0.0
  template about(i: int): float =
    ## Add up votes of heading and of ones beside it.
    votes[(i+BINS-1) mod BINS] + votes[i] + votes[(i+1) mod BINS]
  for i in 0..<BINS:
    whole += votes[i]
    if about(i) > about(best): best = i
  if whole == 0.0 or about(best) < SHARPNESS * 3.0 * whole / BINS: return
  let lean = (votes[(best+1) mod BINS] - votes[(best+BINS-1) mod BINS]) / about(best)
  some((float(best) + 0.5 + lean) * 0.5 * PI / BINS)


func edges*(
  room: Room; takes: openArray[Take]; pictures: openArray[Halvings]; felt: Felt
): seq[Edge] =
  ## Read edges of each picture that phone held still.
  for moment, picture in pictures:
    let
      take = takes[room.moments[moment].take]
      spin = norm(felt.read(Instrument.Turn, room.moments[moment].at))
    if spin * take.exposure * take.focal > BLUR_MOST: continue
    result.add room.edges(moment, take, picture[SIZE_EDGES])


func headed*(room: Room, edges: openArray[Edge]): Room =
  ## Turn room about upright so that most level edges run along its axes, and stand floor at nought.
  result = room
  let
    turn = -edges.heading.get(0.0)
    height: Vector = (0.0, 0.0, room.floor.get(0.0))
    up: Vector = (0.0, 0.0, 1.0)
  template turned(way: Vector): Vector = way.spunBy(up, cos(turn), sin(turn))
    ## Turn way about upright.
  for moment in result.moments.mitems:
    moment.place = turned(moment.place - height)
    moment.speed = turned(moment.speed)
    for k in 0..2: moment.axes[k] = turned(moment.axes[k])
  for mark in result.marks.mitems: mark = turned(mark - height)
  if result.floor.isSome: result.floor = some(0.0)



#[ Verdict ]#

func orBroken(value: float): float = (if value.isNaN: Inf else: value)
  ## Get measure, or one past each bound where it is no number: `max` passes such one over.


func unseen(
  room: Room; glimpses: openArray[Glimpse]; takes: openArray[Take]; chosen: openArray[int];
  felt: Felt; height: float
): Option[float] =
  ## Measure how far marks fall off in pictures that room was not solved for: median of worst reel.
  ##   Phone stands there where path says, and mark where room says.
  var
    is_chosen = newSeq[bool](takes.len)
    ats: seq[float]
    others: seq[int]
  for i in chosen: is_chosen[i] = true
  for i in 0..takes.high:
    if is_chosen[i]: continue
    others.add i
    ats.add takes[i].seenAtMiddle
  let walk = room.walked(felt, ats)
  var
    between = room
    moment_by_take = newSeq[int](takes.len)
    mark_by_name: seq[int]
    misses: seq[seq[float]]  # Hold how far each mark falls off, reel by reel.
  between.moments.setLen 0
  for i in 0..moment_by_take.high: moment_by_take[i] = -1  # Local alone, and never handed out.
  for k, i in others:
    if walk[k].isNone: continue
    moment_by_take[i] = between.moments.len
    between.moments.add walk[k].get.phone
    between.moments[^1].take = i
  for place, name in room.names:
    while mark_by_name.len <= name: mark_by_name.add -1
    mark_by_name[name] = place
  for glimpse in glimpses:
    let moment = moment_by_take[glimpse.take]
    if moment < 0 or glimpse.mark >= mark_by_name.len or mark_by_name[glimpse.mark] < 0: continue
    let miss = between.missed(between.lookAt(
      takes, felt, moment, mark_by_name[glimpse.mark], glimpse.spot, height))
    if miss.isNone: continue
    let reel = takes[glimpse.take].reel
    if reel >= misses.len: misses.setLen reel + 1
    misses[reel].add hypot(miss.get.across, miss.get.down) / room.width
  for reel in misses:
    if reel.len >= UNSEEN_LEAST: result = some(max(result.get(0.0), reel.median.orBroken))


func gap(room: Room, felt: Felt): Option[float] =
  ## Measure how far film and chip part across longest wait between pictures, in spreads of chip.
  for i in 0..<room.moments.high:
    let
      (before, after) = (room.moments[i], room.moments[i+1])
      step = after.at - before.at
    if step < GAP_LEAST or step > CARRIED_MOST: continue
    let
      carry = felt.carry(before.at, after.at, room.bias)
      way = before.axes.inward(after.place - before.place - before.speed * step -
        DOWN * (0.5 * step * step))
      parted = (norm(way - carry.way) / drift(step)).orBroken
    result = some(max(result.get(0.0), parted))


func blind(room: Room; looks: openArray[Look]; takes: openArray[Take]; felt: Felt): float =
  ## Measure longest time within one film for which too few marks held phone while it moved.
  ##   Phone that lies still needs none, since its chip says that it does.
  var counts = newSeq[int](room.moments.len)
  for look in looks: inc counts[look.moment]
  var since = 0  # Hold last moment that was held, or first of film.
  for i in 0..room.moments.high:
    if takes[room.moments[i].take].film != takes[room.moments[since].take].film: since = i
    result = max(result, felt.stirred(room.moments[since].at..room.moments[i].at))
    if counts[i] >= MARKS_LEAST: since = i


func silent(room: Room, felt: Felt): float =
  ## Measure longest time for which chip said nothing while it had to carry phone.
  ##   It carries none across long gap, so silence there costs nothing.
  var since = 0  # Hold moment from which chip carries phone without break.
  for i in 0..room.moments.high:
    if i < room.moments.high and isCarried(room.moments[i], room.moments[i+1]): continue
    result = max(result, felt.silence(room.moments[since].at..room.moments[i].at))
    since = i + 1


func judged*(
  room: Room; looks: openArray[Look]; glimpses: openArray[Glimpse]; takes: openArray[Take];
  chosen: openArray[int]; edges: openArray[Edge]; felt: Felt; height: float
): Verdict =
  ## Measure path by each thing that shows it wrong.
  result[Measure.Weight] = some(abs(room.weight / WEIGHT - 1.0).orBroken)
  result[Measure.Unseen] = room.unseen(glimpses, takes, chosen, felt, height)
  result[Measure.Gap] = room.gap(felt)
  let leaning = edges.leaning(edges.heading)
  if leaning.isSome: result[Measure.Upright] = some(radToDeg(leaning.get))
  result[Measure.Blind] = some(room.blind(looks, takes, felt))
  result[Measure.Late] = some(abs(room.late).orBroken)
  result[Measure.Silent] = some(room.silent(felt))


func isHeld*(verdict: Verdict, measure: Measure): bool =
  ## Say whether measure keeps its bound, or could not be read.
  verdict[measure].get(0.0) <= BOUNDS[measure]


func isHeld*(verdict: Verdict): bool =
  ## Say whether path holds: each measure keeps its bound, and pictures between bear it out.
  for measure in Measure:
    if not verdict.isHeld(measure): return false
  verdict[Measure.Unseen].isSome
