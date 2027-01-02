## Say how sensor on limb stands in room, off what it reads; and let film say what it cannot know.
##
##   Turn that is added up tells how sensor stands, and drifts.
##     Pull holds weight, so mean of it tells which way is up, and takes that drift out.
##     Mean runs over half second, since arm that swings there and back cancels within it.
##     Cost: arm that is flung round for longer leans sensor over, until it swings back.
##     Rejected: leaning less while mean pull is far from weight, which left sensor further off.
##   Dance that is over can be read both ways, and then says more than live one (`Stretch`).
##     Pull is smoothed forth and back, so it is not late, and never leans sensor behind limb.
##     Drift of chip is one for whole stretch: that under which weight wanders least.
##       Nothing else would turn weight in room of sensor, since weight stays as it is.
##       Drift that is less likely costs more, so stretch that says little gives little.
##       Limb that rests for three seconds tells drift whole, about upright too.
##     Cost: drift that changes as chip warms is taken at its mean.
##     Rejected: VQF, best published way, which follows drift by Kalman filter (`PROVENANCE.md`).
##   Nothing in sensor tells which way it faces about upright, for it has no compass.
##     Nor does it know which way it lies on limb, since strap sits as hand put it.
##     Both stay as they are for some time, so film that sees limb at many moments tells them.
##     Fit is exact in one angle: best lay on limb follows from heading, so heading alone is tried.
##     Cost: heading drifts on, by some 9 degrees each minute, so fit is done again as dance goes.
##   Read both ways over 12 forearms of Harmony4D, limb pointed 1.6 degrees off at median.
##     Nine in ten were under 3.1 degrees, and 99 in hundred under 4.9.
##     Film got each fifth way wrong, and rest off by 20 at median.
##     Measured 2027-01-02 on sensors made up with noise, drift, and scale off by hundredth.
##     Cost: those are ballroom dances, and arm is flung round faster in salsa.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ./[motions, streams]
import ../simulation/vector
from ../src/dance_ontology/measure import cos, Radians, sin


type  #  Define how sensor stands, and what film tells of it.
  Attitude* = object  ## Define how sensor stands, in room whose heading nobody told it.
    axes*: array[3, Vector]  ## Hold its axes in that room, each square to others.
    pull: Vector  ## Hold mean pull of last moments in that room, which is weight where arm rests.

  Mount* = object  ## Define what sensor cannot know of itself.
    along*: Vector  ## Hold which way limb runs in axes of sensor, one long.
    heading*: Radians  ## Hold turn about upright that takes room of sensor to room of session.


  Run = object  ## Define readings that nothing broke, each with time since one before.
    first: int  ## Hold place of first one in stream.
    reads: seq[array[Instrument, Vector]]
    steps: seq[float]  ## Hold seconds since reading before; first one has nought.

  Stillness = object  ## Define what limb at rest says of drift.
    drift: Vector
    spread: float  ## Hold how far that may be off; `Inf` where limb never rested.

  Stretch* = object  ## Define how sensor stood through readings that nothing broke.
    first*: int  ## Hold place of its first sample in stream.
    attitudes*: seq[Attitude]  ## Hold how it stood at each sample, in room that turns by nothing.
    drift*: Vector  ## Hold what its chip adds to turn, in radians per second.


const  #  Set how fast sensor leans on its pull, and how film is matched.
  UP: Vector = (0.0, 0.0, 1.0)
  LEAN = 0.5  ## Set share of tilt that is taken out in each second.
  REST = 0.5  ## Set seconds that mean of pull runs over.
  HEADINGS = 720  ## Try so many headings about upright, half degree apart.
  ROUNDS = 6  ## Weigh ways of film so many times, each time less where they part from fit.
  MISS_LEAST = 0.05  ## Count way that is nearer than this as good as any, in lengths of limb.
  HEADING_LEAST = 0.02
    ## Ask fit to gain so much by heading, as share of all ways, or leave heading open.

const  #  Set how dance that is over is read.
  LAG = 1.0
    ## Let mean of pull lag by so many seconds, twice forth and twice back.
    ##   Way of limb came out 2.05 degrees off at 0.5, 1.62 at 1.0, and 1.56 at 1.4 and at 2.0.
    ##     Measured 2027-01-02 on forearms of `WANDER`.
    ##   Cost: each start of mean reads first second whole, 0.3 in 100 of work over lag of 0.7.
    ##   At 1.4, bend of limb that swings once each second misses by more than 1 mm.
  DRIFT* = 0.052
    ## Take drift as off by so much, in radians per second: 3 degrees, which maker of `LSM6DS3TR-C`
    ##     gives as typical.
  WANDER = 0.1
    ## Let mean of pull wander off weight so far, though no drift is there.
    ##   It is square of angle, times seconds for which angle stays: 6 degrees for 10 s.
    ##   Forearms of free couples came out alike from 0.03 to 2, so any number there serves.
    ##     At nought they came out 0.1 degree worse. Measured 2027-01-02 (`PROVENANCE.md`).
  WINDOW = 20.0
    ## Ask weight to stay where it is for so many seconds, and no longer.
    ##   Forearms of `WANDER` came out alike from 10 to 40, and worse at 120.
  ROUNDS_DRIFT = 2  ## Find drift so many times: third one changed nothing.
  REST_LEAST = 3.0
    ## Ask limb to rest for so many seconds, before its chip tells drift by that.
    ##   Recorder asks dancer for five, so this fits inside them with second to spare at each end.
  REST_MOST = 3.0
    ## Take turn at rest as drift up to so many times its spread, and as limb that turns past that.
    ##   Chip whose three axes each drift by their spread passes it one time in 34.
    ##     At half of this, half of such chips would pass it, and their rest would tell nothing.
  SWAY = 0.005
    ## Let limb at rest turn by so much still, in radians per second.
    ##   Third of degree: hand that rests is never quite still. Expected, and unmeasured on limb.
  SPREADS = 1e-6..10.0  ## Take spread of drift within these: past them, numbers run out.



#[ Sensor Alone ]#

func initAttitude*(pull: Vector): Option[Attitude] =
  ## Stand sensor by its first pull, taken as weight; none where it falls and feels none.
  let up = pull.unit
  if up.isNone: return none(Attitude)
  var attitude = Attitude(pull: UP * WEIGHT)
  const own: array[3, Vector] = [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)]
  for k in 0..2: attitude.axes[k] = own[k].carried(up.get, UP)
  some(attitude)


func way*(attitude: Attitude, own: Vector): Vector =
  ## Read way that is given in axes of sensor, in room of sensor.
  attitude.axes[0] * own.x + attitude.axes[1] * own.y + attitude.axes[2] * own.z


func turnedBy(attitude: Attitude, turn: Vector): Attitude =
  ## Turn sensor by axis times angle, given in room.
  result = attitude
  let axis = turn.unit
  if axis.isNone: return
  for k in 0..2: result.axes[k] = attitude.axes[k].spun(axis.get, Radians(norm(turn)))


func followed*(attitude: Attitude; read: array[Instrument, Vector]; step: float): Attitude =
  ## Follow sensor through so many seconds, off what it read in them.
  ##   Hot path: runs once for each sample of each sensor.
  ##     Allocates nothing, as its code reads; no law counts that.
  ##     Took 0.3 µs on processor of delegate, release build, measured 2026-12-27.
  ##   Sensor that fell silent for longer leans all way back, and never past upright.
  doAssert step > 0.0, &"Step must take time; got `{step}` s."
  result = attitude.turnedBy(attitude.way(read[Instrument.Turn]) * step)

  # Lean on mean pull of last moments, which is weight where arm swings there and back.
  let pull = result.way(read[Instrument.Pull])
  result.pull = attitude.pull + (pull - attitude.pull) * min(1.0, step / REST)
  let up = result.pull.unit
  if up.isSome: result = result.turnedBy(cross(up.get, UP) * min(1.0, LEAN * step))



#[ Sensor through Whole Dance ]#

func smooth(pulls: var seq[Vector]; steps: openArray[float]) =
  ## Take mean of pull about each moment, by lag that runs forth and then back.
  ##   Lag goes by time that passed, so reading that was lost shifts nothing.
  ##   Each run begins at mean of first lag, since one jolt there would last as long as lag does.
  for is_back in [false, true]:
    for _ in 0..1:
      # Take mean of first lag of this run.
      var
        mean: Vector
        lasted = 0.0
        count = 0
      while count < pulls.len and lasted <= LAG:
        let at = if is_back: pulls.high - count else: count
        mean = mean + pulls[at]
        lasted += steps[at]
        inc count
      mean = mean * (1.0 / float(count))

      # Let mean follow pull, late by lag.
      for i in 0..pulls.high:
        let
          at = if is_back: pulls.high - i else: i
          step = if not is_back: steps[at] elif at < pulls.high: steps[at+1] else: 0.0
        mean = mean + (pulls[at] - mean) * (1.0 - exp(-step / LAG))
        pulls[at] = mean


func solved(rows: array[3, Vector], right: Vector): Vector =
  ## Solve three equations, whose rows caller keeps from lying in one plane.
  let whole = dot(rows[0], cross(rows[1], rows[2]))
  (cross(rows[1], rows[2]) * right.x + cross(rows[2], rows[0]) * right.y +
    cross(rows[0], rows[1]) * right.z) * (1.0 / whole)


func rested(run: Run, spread: float): Stillness =
  ## Read drift where limb rested most, and how far that may be off, which is `Inf` for none.
  ##   Chip of limb that rests says its drift alone, about upright too, which weight never tells.
  ##   What varies in turn meanwhile is what limb did, so mean of turn may be off by as much.
  ##     So may it by what weight moved by, since weight moves in axes of limb that turns evenly.
  ##   Cost: limb that turns evenly about upright reads as rest, where `REST_MOST` lets it pass.
  ##     Nothing in sensor tells one from other, and limb that truly rests varies less, so it wins.
  result.spread = Inf
  var
    first = 0
    lasted: float
    sums: array[Instrument, Vector]
    squares: array[Instrument, float]
  template weigh(i: int; sign: float) =
    ## Put reading into sums, or take it out of them.
    for instrument in Instrument:
      let read = run.reads[i][instrument]
      sums[instrument] = sums[instrument] + read * (sign * run.steps[i])
      squares[instrument] += sign * dot(read, read) * run.steps[i]
    lasted += sign * run.steps[i]
  for i in 0..run.reads.high:
    weigh(i, 1.0)
    while lasted - run.steps[first] >= REST_LEAST:
      weigh(first, -1.0)
      inc first
    if lasted < REST_LEAST: continue
    let turn = sums[Instrument.Turn] * (1.0 / lasted)
    if norm(turn) > REST_MOST * spread: continue
    var varied: array[Instrument, float]
    for instrument in Instrument:
      let mean = sums[instrument] * (1.0 / lasted)
      varied[instrument] = sqrt(max(squares[instrument] / lasted - dot(mean, mean), 0.0))
    # Weight that goes evenly by some angle varies by that angle over root of twelve.
    let doubt = max(SWAY, hypot(
      varied[Instrument.Turn], varied[Instrument.Pull] / WEIGHT * sqrt(12.0) / lasted))
    if doubt < result.spread: result = Stillness(drift: turn, spread: doubt)


func strayed(
  attitudes: openArray[Attitude]; steps: openArray[float]; drift: Vector; spread: float;
  rest: Stillness
): Vector =
  ## Find what drift still lacks: turn of chip that would hold weight where it is.
  ##   Weight that chip turns away goes by turn across it, added up over time.
  ##     So its place less that sum stays, and least squares over each window tell turn.
  ##   Drift is near nought beforehand, by `spread`, and near what limb at rest said.
  let
    (hold_nought, hold_rest) = (WANDER / (spread * spread), WANDER / (rest.spread * rest.spread))
    hold = hold_nought + hold_rest
  var
    rows: array[3, Vector] = [(hold, 0.0, 0.0), (0.0, hold, 0.0), (0.0, 0.0, hold)]
    right = rest.drift * hold_rest - drift * hold
    first = 0
    up_first = UP
  while first <= attitudes.high:
    var
      last = first
      lasted = steps[first]
    while last < attitudes.high and lasted < WINDOW:
      inc last
      lasted += steps[last]
    if lasted == 0.0: break  # One sample alone says nothing of drift.

    # Add up what each axis of chip would have done to weight: first for means, then about them.
    var
      sum_mean: array[3, Vector]
      up_mean: Vector
      up_last = up_first
    for is_known in [false, true]:
      var sum: array[3, Vector]
      up_last = up_first
      for i in first..last:
        up_last = attitudes[i].pull.unit.get(up_last)  # Limb that falls feels no weight.
        for k in 0..2: sum[k] = sum[k] + cross(attitudes[i].axes[k], up_last) * steps[i]
        if not is_known:
          up_mean = up_mean + up_last * (steps[i] / lasted)
          for k in 0..2: sum_mean[k] = sum_mean[k] + sum[k] * (steps[i] / lasted)
          continue
        let
          up = up_last - up_mean
          (a, b, c) = (sum[0] - sum_mean[0], sum[1] - sum_mean[1], sum[2] - sum_mean[2])
        for (k, own) in [(0, a), (1, b), (2, c)]:
          rows[k] = rows[k] + (dot(own, a), dot(own, b), dot(own, c)) * steps[i]
        right = right + (dot(a, up), dot(b, up), dot(c, up)) * steps[i]
    (first, up_first) = (last + 1, up_last)
  solved(rows, right)


func stretched(run: Run; spread: float; rest: Stillness): Stretch =
  ## Follow sensor through readings that nothing broke, and stand it upright at each.
  const own: array[3, Vector] = [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)]
  var
    attitudes = newSeq[Attitude](run.reads.len)
    pulls = newSeq[Vector](run.reads.len)
  for round in 0..ROUNDS_DRIFT:
    # Follow turn alone, less drift found so far, and take mean of pull in room that gives.
    var attitude = Attitude(axes: own)
    for i, read in run.reads:
      if i > 0:
        let turn = attitude.way(read[Instrument.Turn] - result.drift)
        attitude = attitude.turnedBy(turn * run.steps[i])
      attitudes[i] = attitude
      pulls[i] = attitude.way(read[Instrument.Pull])
    pulls.smooth run.steps
    for i, pull in pulls: attitudes[i].pull = pull
    if round < ROUNDS_DRIFT:
      result.drift = result.drift + attitudes.strayed(run.steps, result.drift, spread, rest)

  # Stand room of turn upright at each moment, by least turn, so that heading takes none.
  var lean = own
  for attitude in attitudes.mitems:
    template leant(v: Vector): Vector = lean[0] * v.x + lean[1] * v.y + lean[2] * v.z
      ## Turn way in room of turn to one that stands upright.
    let up = leant(attitude.pull).unit
    if up.isSome:  # Limb that falls feels no weight, so sensor stays as it leant before.
      for k in 0..2: lean[k] = lean[k].carried(up.get, UP)
    for k in 0..2: attitude.axes[k] = leant(attitude.axes[k])
    attitude.pull = leant(attitude.pull)
  result.attitudes = attitudes
  result.first = run.first


func runs(motion: Stream[Instrument, 3]): seq[Run] =
  ## Split readings of stream where it breaks, or where chip gave no turn for as long as that.
  ##   Turn that is missing for less keeps its last reading.
  ##   Cost: pull that is missing keeps its last one however long, and sensor leans on it meanwhile.
  var
    run: Run
    felt: array[Instrument, Option[Vector]]
    turned_at: Tick
  template close(next: int) =
    ## Keep readings that end here, unless nothing in them tells upright, and begin anew.
    if felt[Instrument.Pull].isSome and run.reads.len > 0: result.add run
    run = Run(first: next)
    reset felt
  for i in 0..<motion.len:
    let
      sample = motion[i]
      is_turn_told = sample.row[Instrument.Turn].isSome
    if i > 0 and motion.gap < sample.at - motion[i-1].at: close(i)
    if is_turn_told: turned_at = sample.at
    elif run.reads.len == 0 or motion.gap < sample.at - turned_at:
      close(i + 1)
      continue
    let felt_before = felt[Instrument.Pull]
    for instrument in Instrument:
      if sample.row[instrument].isNone: continue
      let value = sample.row[instrument].get.value
      felt[instrument] = some((float(value[0]), float(value[1]), float(value[2])))
    let pull = felt[Instrument.Pull]
    if felt_before.isNone and pull.isSome:  # Readings before first pull take it.
      for read in run.reads.mitems: read[Instrument.Pull] = pull.get
    run.reads.add [
      Instrument.Pull: pull.get((0.0, 0.0, 0.0)),
      Instrument.Turn: felt[Instrument.Turn].get,
    ]
    run.steps.add if run.steps.len == 0: 0.0 else: (sample.at - motion[i-1].at).toSeconds
  close(motion.len)


func stretches*(motion: Stream[Instrument, 3]; spread = DRIFT): seq[Stretch] =
  ## Follow sensor through whole dance, once dance is over.
  ##   Break longer than stream is read across starts new stretch: nobody knows how sensor turned.
  ##     Each stretch has heading of its own, as each sensor has.
  ##     Chip stays same through each break, so best rest of any stretch serves them all.
  ##     Turn that chip had no number for breaks it too, once that lasts longer than stream spans.
  ##   Stretch in which no pull was read is left out, since nothing tells its upright.
  ##   With `spread`, caller says how far drift of chip may be off, in radians per second.
  doAssert spread in SPREADS, &"Spread of drift must be in `{SPREADS}`; got `{spread}`."
  let runs = motion.runs
  var rest = Stillness(spread: Inf)
  for run in runs:
    let found = run.rested(spread)
    if found.spread < rest.spread: rest = found
  for run in runs: result.add run.stretched(spread, rest)



#[ Sensor and Film ]#

func headed*(way: Vector, heading: Radians): Vector = way.spun(UP, heading)
  ## Turn way in room of sensor to room of session.


func next(stretch: Stretch, motion: Stream[Instrument, 3], at: Tick): int =
  ## Find place of first reading of stretch that came past moment; one past its last where none did.
  var high = stretch.first + stretch.attitudes.len
  result = stretch.first
  while result < high:
    let middle = (result + high) div 2
    if at < motion[middle].at: high = middle else: result = middle + 1


func stood*(stretch: Stretch, motion: Stream[Instrument, 3], at: Tick): Option[Attitude] =
  ## Read how sensor stood at moment, by reading nearest to it; none outside of stretch.
  ##   Cost: limb that turns 700 degrees per second is up to 2 degrees off its nearest reading.
  let (first, next) = (stretch.first, stretch.next(motion, at))
  if next == first: return none(Attitude)
  if next == first + stretch.attitudes.len:
    return if motion[next-1].at == at: some(stretch.attitudes[^1]) else: none(Attitude)
  let is_nearer = motion[next].at - at < at - motion[next-1].at
  some(stretch.attitudes[(if is_nearer: next else: next - 1) - first])


func bend*(
  stretch: Stretch; motion: Stream[Instrument, 3]; at: Tick; step: Span
): Option[Vector] =
  ## Say how far way of sensor bends about moment, in room of sensor (`headed`).
  ##   That is its place one step before and one step after, less twice its place then.
  ##   Pull less weight says how speed changes, and it is added up twice, nearer moments for more.
  ##     So nobody has to know place or speed, and nothing drifts on from one moment to next.
  ##   Moment is told by clock of sensor.
  ##   None where stretch does not hold both steps whole, and where chip gave no pull for longer
  ##       than stream spans: limb that jolts past range of chip gives none just then.
  ##   Cost: lean of one degree puts it off by 1.7 mm over steps of tenth of second.
  ##   Cost: readings that lie further apart round off jolt, by 2 mm at most where they lie 48 ms.
  doAssert step > Span(0), &"Step must take time; got `{step.toSeconds}` s."
  let
    (first, last) = (stretch.first, stretch.first + stretch.attitudes.len - 1)
    (start, finish) = (at + Span(-int64(step)), at + step)
  if start < motion[first].at or motion[last].at < finish: return none(Vector)

  # Add up from reading to reading, each weighed by how near it is to end of its step.
  var
    sum, before: Vector
    at_before = start
  for i in stretch.next(motion, start)..last:
    let sample = motion[i]
    if finish <= sample.at: break
    if sample.row[Instrument.Pull].isNone: continue
    if motion.gap < sample.at - at_before: return none(Vector)
    let
      value = sample.row[Instrument.Pull].get.value
      pull = stretch.attitudes[i-first].way(
        (float(value[0]), float(value[1]), float(value[2])))
      left = step.toSeconds - abs((sample.at - at).toSeconds)
      now = (pull - UP * WEIGHT) * left
    sum = sum + (before + now) * (0.5 * (sample.at - at_before).toSeconds)
    (before, at_before) = (now, sample.at)
  if at_before == start or motion.gap < finish - at_before: return none(Vector)
  some(sum + before * (0.5 * (finish - at_before).toSeconds))


func limb*(attitude: Attitude, mount: Mount): Vector =
  ## Say which way limb runs in room of session.
  attitude.way(mount.along).headed(mount.heading)


func fitted*(attitudes: openArray[Attitude], limbs: openArray[Option[Vector]]): Option[Mount] =
  ## Find how sensor lies on limb and which way it faces, off ways of limb that film gave.
  ##   Each moment has one attitude and one way, and none where film did not see limb.
  ##   Way that film got wrong counts less in each round, as one that points toward it for away.
  ##   None where film leaves heading open, as for limb that hangs upright all time.
  doAssert attitudes.len == limbs.len, "Each moment must have attitude and way."
  var mount: Mount
  for round in 0..<ROUNDS:
    # Gather ways of limb in axes of sensor, in parts that heading weighs: cosine, sine and rest.
    var
      parts: array[3, Vector]
      whole = 0.0
    for i in 0..<limbs.len:
      if limbs[i].isNone: continue
      let
        way = limbs[i].get
        miss = if round == 0: 1.0 else: distance(attitudes[i].limb(mount), way)
        weight = 1.0 / max(miss, MISS_LEAST)
      whole += weight
      for part, v in [(way.x, way.y, 0.0), (way.y, -way.x, 0.0), (0.0, 0.0, way.z)]:
        let axes = attitudes[i].axes
        parts[part] = parts[part] + (dot(axes[0], v), dot(axes[1], v), dot(axes[2], v)) * weight

    # Take heading under which one lay on limb serves all moments best.
    var least, most = -1.0
    for i in 0..<HEADINGS:
      let
        heading = Radians(TAU * float(i) / HEADINGS)
        sum = parts[0] * cos(heading) + parts[1] * sin(heading) + parts[2]
        gain = norm(sum)
      if least < 0.0 or gain < least: least = gain
      if gain > most: (most, mount) = (gain, Mount(along: sum, heading: heading))
    if most - least <= HEADING_LEAST * whole: return none(Mount)
    mount.along = mount.along.unit.get  # Guarded: sum is longer than least of all.
  some(mount)
