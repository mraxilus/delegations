## Play whole dance from its score: joined arms, then free arms round them, then all as one band.
##
##   Whole dance is one band (`band`), so hand sets off for its next hold before that hold begins.
##     Rejected: play each figure by itself and join them.  Arms then stop at every join.
##   Where something still meets, that stretch alone is played again, both its ends held.
##     So what is clear stays as it is, and each try can only better dance.
##     Score moves little on each try, within `Slack`: how far off it may have been read.
##       Dance read by eye has no truth finer than that, and one try in few finds way through.
##     Rejected: play whole dance again.  Stretch far off then falls out otherwise, and may meet.

{.experimental: "strictFuncs".}

import std/[math, options, random]

import ../simulation/vector
import ./[ask, band, braid, clear, figure, free, score, settle, trace]
export score


type  #  Define dance as played, and how far score may move.
  Miss = tuple[amount: float, worst: Limit]
    ## Define worst miss of any limit at one moment, in units of its give, and which limit it is.

  Dance* = object  ## Define dance as played: pose of each moment, what it wears and is asked.
    score*: Score
    figures*: seq[Figure]  ## Hold couple in each contact dance passes through.
    worn*: seq[int]  ## Name figure of each moment.
    guides*: seq[Guide]
    poses*: seq[Pose]
    misses*: seq[Miss]
    gaps*: seq[float]  ## Hold least gap on stretch from last moment to each.
    is_clear*: seq[bool]  ## Say of each moment whether stretch from last one is proved clear.
    speeds*: seq[float]  ## Hold how fast fastest elbow or wrist comes to each moment, over floor.

  Slack* = object  ## Define how far each reading of score may be off.
    time*: float  ## Bound seconds hold starts or ends early or late.
    turn*: float  ## Bound facing of each dancer, and direction between them, each in radians.
    apart*: float
    place*: float  ## Bound how far arm is from its stop, along each axis, in metres.

  Span = tuple[first, last: int]  ## Define moments played together, both ends in.

const  #  Set how band runs, and how dance is mended.
  SOWN_FIRST = 4  ## Start from so many ways to lay first hold out.
  SPEED_EASE* = 0.10  ## Weigh speed of each point, for each metre in second.
  SPEED_LED = 0.02
    ## Weigh it so where score takes every arm itself: heavier, it rounds off what was read.
  STEPS_DANCE = 40
  MENDS = 2  ## Go over moments that break limit so many times.
  KEEPING_MEND = 2.0  ## Keep moment near where band left it by this weight.
  SLACK_READ* = Slack(time: 0.03, turn: degToRad(10.0), apart: 0.08, place: 0.05)
    ## Set slack of score that is read by eye off video: contacts at each frame, bodies at some.
  STEPS_BOUT = 6  ## Relax stretch played again by this many steps, then look whether it is done.
  BROKEN_DONE = 0.9  ## Take stretch as done where no limit gives more than this share of its give.
  BROKEN_LESS = 0.97  ## Go on only where last bout left less broken than this share.
  TRIES = 40  ## Play one stretch again so often at most.
  WIDE_SECONDS = 0.7  ## Play again this long either side of what meets.
  CLUSTER_SECONDS = 0.4  ## Take what meets this near together as one.
  ROUNDS = 3  ## Look over whole dance so many times.
  WEIGHT_BLOCKED = 10  ## Count moment that meets something as so many that break limit.
  SPEED_MOST* = 13.0
    ## Bound how fast elbow or wrist goes, in metres in second.
    ##   Fastest of couple captured in salsa went 12.3, and hand that snaps round arm goes past 20.


func figure*(dance: Dance, i: int): Figure = dance.figures[dance.worn[i]]
  ## Read couple in contact they are in at one moment.


func placed*(dance: Dance, i: int): Figure =
  ## Place couple as they stand at one moment.
  result = dance.figure(i)
  result.place(dance.guides[i].turned, dance.guides[i].stoops, dance.poses[i])


func gap*(dance: Dance): float = min(dance.gaps)
  ## Read least gap anywhere, between moments too.


func blocked*(dance: Dance): seq[int] =
  ## List moments reached only through something.
  for i, is_clear in dance.is_clear:
    if not is_clear: result.add i


func strained*(dance: Dance): seq[int] =
  ## List moments where some limit gives more than it may.
  for i, miss in dance.misses:
    if miss.amount > 1.0: result.add i


func hasty*(dance: Dance): seq[int] =
  ## List moments some arm comes to faster than dancers go.
  for i, speed in dance.speeds:
    if speed > SPEED_MOST: result.add i


func uneasy(dance: Dance, span: Span): int =
  ## Count what is wrong on one stretch.
  for i in span.first..span.last:
    if not dance.is_clear[i]: result += WEIGHT_BLOCKED
    if dance.speeds[i] > SPEED_MOST: inc result
    if dance.misses[i].amount > 1.0: inc result


func toRoom(station: Station, v: Vector): Vector =
  ## Read point of couple in room.
  let
    turn = station.axis - 0.5 * PI
    (c, s) = (cos(turn), sin(turn))
  (station.lead.x + v.x * c - v.y * s, station.lead.y + v.x * s + v.y * c, v.z)


proc prove(dance: var Dance, i: int) =
  ## Prove stretch from last moment to this one clear, or note that it is not, and time it.
  if i == 0 or i > dance.poses.high: return
  let clearance = clearance(dance.placed(i - 1), dance.placed(i))
  dance.gaps[i] = clearance.gap
  dance.is_clear[i] = clearance.is_clear
  dance.speeds[i] = 0.0
  for arm in Arm:
    for at in [arm.elbow, arm.wrist]:
      let
        before = dance.score.stations[i-1].toRoom(dance.poses[i-1].point(at))
        after = dance.score.stations[i].toRoom(dance.poses[i].point(at))
      dance.speeds[i] = max(dance.speeds[i], distance(before, after) * dance.score.rate)


proc mend(
  desk: var Desk; dance: var Dance; span: Span; is_held_first, is_held_last: bool
) =
  ## Settle by itself each moment that breaks limit, near where band left it; held end stays.
  ##   Hand that crosses other arm fast is pulled by both neighbours, and its links run long.
  ##   Moment is kept only where stretch either side of it stays as clear as it was.
  for _ in 1..MENDS:
    for i in span.first..span.last:
      if dance.misses[i].amount <= 1.0: continue
      if (i == span.first and is_held_first) or (i == span.last and is_held_last): continue
      let
        next = min(i + 1, dance.poses.high)
        kept = dance.poses[i]
        was_clear = [dance.is_clear[i], dance.is_clear[next]]
      var figure = dance.figure(i)
      dance.poses[i] = desk.settle(figure, dance.guides[i], kept, kept, KEEPING_MEND).pose
      dance.prove(i)
      dance.prove(next)
      if desk.miss.amount < dance.misses[i].amount and
          (dance.is_clear[i] or not was_clear[0]) and (dance.is_clear[next] or not was_clear[1]):
        dance.misses[i] = desk.miss
        continue
      dance.poses[i] = kept
      dance.prove(i)
      dance.prove(next)


proc found(
  desk: var Desk;
  dance: Dance;
  figures: var seq[Figure];
  moments: seq[Moment];
  span: Span;
  is_held_first, is_held_last: bool;
): seq[Pose] =
  ## Find way through one stretch: trunks and joined arms by easiest of several, then free arms.
  let rate = dance.score.rate
  var sowns: seq[Sown]
  if is_held_first: sowns.add Sown(at: 0, pose: dance.poses[span.first], is_held: true)
  else:
    let ask = Ask(
      hold: figures[moments[0].worn].hold, turned: moments[0].guide.turned)
    for n in 0..<SOWN_FIRST: sowns.add Sown(at: 0, pose: laid(ask, layout(ask, n)))
  if is_held_last:
    sowns.add Sown(at: moments.high, pose: dance.poses[span.last], is_held: true)
  result = desk.trace(figures, moments, sowns, int(round(TRY_SECONDS * rate)))

  # Lead free arms round: each in turn past those already led, then each again past all.
  result.ease(figures, moments, is_held_first, is_held_last, rate)
  var later = {Arm.low .. Arm.high}
  for arm in Arm:
    later.excl arm
    result.route(figures, moments, arm, later, is_held_first, is_held_last, rate)
  for arm in Arm:
    result.route(figures, moments, arm, {}, is_held_first, is_held_last, rate)


proc relaxInBouts(band: var Band) =
  ## Relax band by some steps at time, and stop once nothing is wrong or last ones changed nothing.
  ##   Most stretches that come out clean are clean after two bouts.
  var blocked_last, broken_last = Inf
  for _ in 1..STEPS_DANCE div STEPS_BOUT:
    let broken = band.relax(STEPS_BOUT).broken
    var blocked = 0.0
    for i in 1..<band.poses.len:
      if not band.clearance(i).is_clear: blocked += 1.0
    if blocked == 0.0 and broken < BROKEN_DONE: return
    if blocked >= blocked_last and broken > BROKEN_LESS * broken_last: return
    (blocked_last, broken_last) = (blocked, broken)


proc perform(
  desk: var Desk;
  dance: var Dance;
  span: Span;
  is_held_first, is_held_last: bool;
) =
  ## Play one stretch of dance by its score; end that is held stays as it stands.
  let
    rate = dance.score.rate
    is_led = dance.score.isLed(span.first, span.last)
  var
    band = Band(
      pull: (if is_led: SPEED_LED else: SPEED_EASE) * rate,
      is_free_first: not is_held_first,
      is_free_last: not is_held_last,
      is_guarded: true,
    )
    moments: seq[Moment]
    worns: seq[int]  # Name figure of dance that each figure of band is.

  # Lay out what each moment asks, and one figure for each contact.
  #   Band gets figures of this stretch alone: whole dance has hundreds, and each is 20 kB.
  #   Walk is by index, since `pairs` copies each figure that it yields.
  for i in span.first..span.last:
    let (guide, contact) = dance.score.guide(i)
    var worn = dance.figures.high
    while worn >= 0 and dance.figures[worn].contact != contact: dec worn
    if worn < 0:
      dance.figures.add initFigure(contact, dance.score.stature)
      worn = dance.figures.high
    if worn notin worns:
      worns.add worn
      band.figures.add dance.figures[worn]
    moments.add Moment(guide: guide, worn: worns.find(worn))

  # Lay couple where score has them, or find way through where it leaves any arm free.
  var poses: seq[Pose]
  if is_led:
    for i in span.first..span.last: poses.add dance.score.laid(i)
    if is_held_first: poses[0] = dance.poses[span.first]
    if is_held_last: poses[^1] = dance.poses[span.last]
  else: poses = desk.found(dance, band.figures, moments, span, is_held_first, is_held_last)

  # Relax all of it at once, then settle by itself each moment that still breaks limit.
  for i, moment in moments: band.lay(moment.guide, poses[i], moment.worn)
  if span.first == 0 and span.last == dance.poses.high: discard band.relax(STEPS_DANCE)
  else: band.relaxInBouts
  for k in 0..<moments.len:
    let i = span.first + k
    dance.worn[i] = worns[band.worn[k]]
    dance.guides[i] = band.guides[k]
    dance.poses[i] = band.poses[k]
    dance.misses[i] = band.broken(k)
  for i in span.first .. span.last + 1: dance.prove(i)
  desk.mend(dance, span, is_held_first, is_held_last)


proc play*(score: Score): Dance =
  ## Play whole dance once, as score has it.
  doAssert score.isWhole, "Score needs station, stops in order, and each hand in one hold at time."
  let count = score.stations.len
  result = Dance(
    score: score,
    worn: newSeq[int](count),
    guides: newSeq[Guide](count),
    poses: newSeq[Pose](count),
    misses: newSeq[Miss](count),
    gaps: newSeq[float](count),
    is_clear: newSeq[bool](count),
    speeds: newSeq[float](count),
  )
  result.gaps[0] = Inf
  result.is_clear[0] = true
  var desk: Desk
  desk.perform(result, (0, count - 1), is_held_first = false, is_held_last = false)

  # Prove first moment against itself, since no stretch leads to it.
  let first = result.placed(0)
  (result.gaps[0], result.is_clear[0]) = block:
    let clearance = clearance(first, first)
    (clearance.gap, clearance.is_clear)


func nudged(
  score, read: Score; slack: Slack; share_slack: float; span: Span; generator: var Rand
): Score =
  ## Move what score has on one stretch by share of slack, and leave both ends as they are.
  ##   However often it is moved, nothing leaves what was read by more than slack.
  result = score
  let
    (first, last) = (float(span.first) / score.rate, float(span.last) / score.rate)
    middle = first + (last - first) * generator.rand(0.3..0.7)
    turn = share_slack * slack.turn
    lead = generator.rand(-1.0..1.0) * turn
    follow = generator.rand(-1.0..1.0) * turn
    axis = generator.rand(-1.0..1.0) * turn
    apart = generator.rand(-0.5..1.0) * share_slack * slack.apart

  func share(time: float): float =
    ## Read how much of nudge is felt at one time: all of it at middle, and none at ends.
    if time <= first or time >= last: 0.0
    elif time < middle: smooth((time - first) / (middle - first))
    else: smooth((last - time) / (last - middle))

  func bounded(value, at, slack: float): float = clamp(value, at - slack, at + slack)
    ## Keep value within slack of what was read.
  for i in span.first..span.last:
    let share = share(float(i) / score.rate)
    template station: untyped = result.stations[i]
      ## Alias station that moves.
    template was: untyped = read.stations[i]
      ## Alias station as it was read.
    let axis_last = station.axis
    station.axis = bounded(axis_last + axis * share, was.axis, slack.turn)
    for (who, by) in [(Dancer.Lead, lead), (Dancer.Follow, follow)]:
      # Bound facing, which is what was read; turn off Face-to-face follows from it and from axis.
      let facing = station.turned[who] + axis_last + by * share
      station.turned[who] =
        bounded(facing, was.turned[who] + was.axis, slack.turn) - station.axis
    station.apart = bounded(station.apart + apart * share, was.apart, slack.apart)

  var shifts: seq[tuple[time, by: float]]  # Marks read at one time move as one, as in swap.
  template nudge(mark: var float, was: float) =
    ## Move start or end of contact.
    var share_moved = Inf
    for shift in shifts:
      if shift.time == was: share_moved = shift.by
    if share_moved == Inf:
      share_moved = generator.rand(-1.0..1.0)
      shifts.add (was, share_moved)
    mark = bounded(mark + share_slack * slack.time * share(was) * share_moved, was, slack.time)
  for k, held in result.helds.mpairs:
    nudge(held.time_from, read.helds[k].time_from)
    nudge(held.time_to, read.helds[k].time_to)
  for k, rested in result.resteds.mpairs:
    for n, stop in rested.stops.mpairs: nudge(stop.time, read.resteds[k].stops[n].time)
  for k, kept in result.kepts.mpairs:
    # Move arm one way over whole stretch: moved each its own way, its readings jerk it about.
    let way: Vector =
      (generator.rand(-1.0..1.0), generator.rand(-1.0..1.0), generator.rand(-1.0..1.0))
    for n, stop in kept.stops.mpairs:
      let
        by = share_slack * slack.place * share(stop.time)
        was = read.kepts[k].stops[n].carry.wrist
        moved: Vector = (
          bounded(stop.carry.wrist.x + by * way.x, was.x, slack.place),
          bounded(stop.carry.wrist.y + by * way.y, was.y, slack.place),
          bounded(stop.carry.wrist.z + by * way.z, was.z, slack.place),
        )
      stop.carry = (stop.carry.elbow + (moved - stop.carry.wrist), moved)


proc bettered*(dance: Dance, slack = SLACK_READ): Dance =
  ## Play again each stretch where something meets or strains, within slack, until none is left.
  result = dance
  var
    generator = initRand(1)
    desk: Desk
  let
    rate = dance.score.rate
    wide = int(WIDE_SECONDS * rate)
    cluster = int(CLUSTER_SECONDS * rate)
  for _ in 1..ROUNDS:
    # List what is wrong, near things together.
    var spots: seq[Span]
    for i in 0..<result.poses.len:
      if result.uneasy((i, i)) == 0: continue
      if spots.len > 0 and i - spots[^1].last <= cluster: spots[^1].last = i
      else: spots.add (i, i)
    if spots.len == 0: return

    for spot in spots:
      let span = (first: max(0, spot.first - wide), last: min(result.poses.high, spot.last + wide))
      for n in 1..TRIES:
        # Try score as it stands first, since held ends alone may already show way, then move it
        #   little by little further, so that dance stays as near what was read as it can.
        var tried = result
        if n > 1:
          tried.score =
            tried.score.nudged(dance.score, slack, float(n) / float(TRIES), span, generator)
        if not tried.score.isWhole: continue
        desk.perform(tried, span, span.first > 0, span.last < result.poses.high)
        if tried.uneasy(span) < result.uneasy(span): result = tried
        if result.uneasy(span) == 0: break
