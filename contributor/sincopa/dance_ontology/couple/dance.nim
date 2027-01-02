## Play whole dance from its score: joined arms, then free arms round them, then all as one band.
##
##   Whole dance is one band (`band`), so hand sets off for its next hold before that hold begins.
##     Rejected: play each figure by itself and join them.  Arms then stop at every join.
##   Where something still meets, that stretch alone is played again, both its ends held.
##     So what is clear stays as it is, and each try can only better dance.
##     Score moves as little as will do, within `Slack`: how far off it may have been read.
##       Dance read by eye has no truth finer than that.
##       Stops of arm yield first, then places where hands rest or meet, then bodies, then chance.
##       Mend counts only once score alone gives it again (`isSure`), at cost of one more play.
##   Two parts that pass through each other between two moments are each easy at both.
##     So nothing in band pulls them back, and side is picked here, by pushing them apart.
##     Rejected: move score at random until they miss.  One try in some fifteen did.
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

  Stretch = object  ## Define what one stretch of dance was, so that try can be taken back.
    span: Span
    score: Score
    worn: seq[int]
    guides: seq[Guide]
    poses: seq[Pose]
    misses: seq[Miss]
    gaps, speeds: seq[float]
    is_clear: seq[bool]

  Shove = array[Arm, Carry]  ## Define how far elbow and wrist of each arm are moved, in room.

  Sway = object  ## Define how far bodies move at most: each facing, and where follow stands.
    turned: array[Dancer, float]
    axis, apart: float

  Meeting = tuple[pair: Pair, side: Vector]
    ## Define two parts that meet, and on which side of second first is to stand.

  Parting = object  ## Define arms under way out of each other, over one stretch.
    span: Span
    is_held_first, is_held_last: bool
    movers: set[Arm]  ## Name arms that may move.
    meetings: seq[Meeting]  ## List what met so far; first is what stretch is parted for.
    shoves: seq[Shove]
    figures: seq[Figure]  ## Hold couple as shoved, at each moment.
    is_clear: seq[bool]  ## Say of each moment whether stretch from last one is proved clear.
    is_stale: seq[bool]  ## Say of each moment whether it was shoved since it was placed.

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
  SURE = 0.9
    ## Let limit give up to this share of what it may where stretch is played by itself.
    ##   Whole play settles it little otherwise: limit that held there broke by 7% (2026-12-25).
  TRIES = 40  ## Play one stretch again so often at most.
  NARROW_SECONDS = 0.4  ## Play again this long either side of one meeting that is parted.
  MEETINGS_MOST = 6  ## Bound meetings parted on one stretch, one after other.
  TURNS_PART = 40  ## Push so often at most, to part one meeting.
  STEP_PUSH = 0.005  ## Push parts that meet this far apart at first; later pushes are longer.
  STEP_LONGER = 0.1  ## Make each push longer than last one, by this share of first.
  FADE_PUSH = 0.025  ## Let shove fall by this much from moment to moment, in metres.
  NEAR_PUSH = 0.03  ## Take parts nearer than this, on wrong side of each other, as past.
  SHARE_ELBOW = 0.4  ## Take elbow along with its wrist by this share.
  OPPOSED = -0.5  ## Take two sides as opposed where cosine between them is less than this.
  SWAYS = [0.1, 0.25, 0.5, 1.0]  ## Move bodies by these shares of slack, to part what meets.
  YIELDS = [0.25, 0.5, 1.0]
    ## Let score go these shares of way to where limits leave arms, one after other.
    ##   Rejected: play stretch again by score as it stands.  Its held ends can bring it out clean,
    ##       but score then never changes, and whole dance played by it breaks there each time.
  HALVINGS_TRIM = 3  ## Halve what bodies were moved by so often, to find how little is enough.
  RADIUS_SLID = 0.15  ## Count slide round trunk as this far from its middle, in metres.
  RADIUS_ROUND = 0.08  ## Count slide round shoulder or arm as this far from its middle, in metres.
  YIELD_SECONDS = 0.2  ## Let score yield little by little over this long, from either end.
  WIDE_SECONDS = 0.7  ## Play again this long either side of what meets.
  CLUSTER_SECONDS = 0.4  ## Take what meets this near together as one.
  ROUNDS = 3  ## Look over whole dance so many times.
  WEIGHT_BLOCKED = 10  ## Count moment that meets something as so many that break limit.
  SPEED_MOST* = 13.0
    ## Bound how fast elbow or wrist goes, in metres in second.
    ##   Fastest of couple captured in salsa went 12.3, and hand that snaps round arm goes past 20.
    ##   Couple is that of CMU, whose terms nobody read at their source yet (`PROVENANCE.md`).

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


func overrun*(dance: Dance): seq[int] =
  ## List moments where some limit gives more than it may.
  for i, miss in dance.misses:
    if miss.amount > 1.0: result.add i


func hasty*(dance: Dance): seq[int] =
  ## List moments some arm comes to faster than dancers go.
  for i, speed in dance.speeds:
    if speed > SPEED_MOST: result.add i


func uneasy(dance: Dance, span: Span): int =
  ## Count what is wrong on one stretch: limit counts more as it gives more, up to meeting.
  ##   Rejected: count each broken limit as one.  Limit that gave 29 times too much then beat arm
  ##       that touches, and repair ended there.
  for i in span.first..span.last:
    if not dance.is_clear[i]: result += WEIGHT_BLOCKED
    if dance.speeds[i] > SPEED_MOST: inc result
    if dance.misses[i].amount > 1.0:
      result += min(WEIGHT_BLOCKED, int(ceil(dance.misses[i].amount - 1.0)))


func toRoom(station: Station, v: Vector): Vector =
  ## Read point of couple in room.
  let
    turn = station.axis - 0.5 * PI
    (c, s) = (cos(turn), sin(turn))
  (station.lead.x + v.x * c - v.y * s, station.lead.y + v.x * s + v.y * c, v.z)


proc prove(dance: var Dance, i: int) =
  ## Prove stretch from last moment to this one clear, or note that it is not, and time it.
  ##   No stretch leads to first moment, so that one is proved against itself.
  if i > dance.poses.high: return
  let clearance = clearance(dance.placed(max(0, i - 1)), dance.placed(i))
  dance.gaps[i] = clearance.gap
  dance.is_clear[i] = clearance.is_clear
  dance.speeds[i] = 0.0
  if i == 0: return
  for arm in Arm:
    for at in [arm.elbow, arm.wrist]:
      let
        before = dance.score.stations[i-1].toRoom(dance.poses[i-1].point(at))
        after = dance.score.stations[i].toRoom(dance.poses[i].point(at))
      dance.speeds[i] = max(dance.speeds[i], distance(before, after) * dance.score.rate)


proc mend(desk: var Desk; dance: var Dance; span: Span; is_held_first, is_held_last: bool) =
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
    let ask = Ask(hold: figures[moments[0].worn].hold, turned: moments[0].guide.turned)
    for n in 0..<SOWN_FIRST: sowns.add Sown(at: 0, pose: laid(ask, layout(ask, n)))
  if is_held_last:
    sowns.add Sown(at: moments.high, pose: dance.poses[span.last], is_held: true)
  result = desk.trace(figures, moments, sowns, int(round(TRY_SECONDS * rate)))

  # Lead free arms round: each in turn past those already led, then each again past all.
  result.ease(figures, moments, is_held_first, is_held_last, rate)
  var later = {Arm.low..Arm.high}
  for arm in Arm:
    later.excl arm
    result.route(figures, moments, arm, later, is_held_first, is_held_last, rate)
  for arm in Arm:
    result.route(figures, moments, arm, {}, is_held_first, is_held_last, rate)


proc relaxInBouts(band: var Band) =
  ## Relax band by some steps at time, and stop once nothing is wrong or last ones changed nothing.
  ##   Most stretches that come out clean are clean after two bouts.
  var blocked_last, broken_last = Inf
  for _ in 1 .. STEPS_DANCE div STEPS_BOUT:
    let broken = band.relax(STEPS_BOUT).broken
    var blocked = 0.0
    for i in 1..<band.poses.len:
      if not band.isClear(i): blocked += 1.0
    if blocked == 0.0 and broken < BROKEN_DONE: return
    if blocked >= blocked_last and broken > BROKEN_LESS * broken_last: return
    (blocked_last, broken_last) = (blocked, broken)


proc perform(
  desk: var Desk;
  dance: var Dance;
  span: Span;
  is_held_first, is_held_last: bool;
  starts: seq[Pose] = @[];
) =
  ## Play one stretch of dance by its score; end that is held stays as it stands.
  ##   Band starts from `starts`, one pose for each moment, or from score where there are none.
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
  var poses = starts
  if poses.len > 0: discard
  elif is_led:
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


func swell(time, first, middle, last: float): float =
  ## Read how much of move is felt at one time: all of it at middle, and none at ends.
  if time <= first or time >= last: 0.0
  elif time < middle: smooth((time - first) / (middle - first))
  else: smooth((last - time) / (last - middle))

func bounded(value, at, slack: float): float = clamp(value, at - slack, at + slack)
  ## Keep value within slack of what was read.


func bounded(place, was: Vector; slack: float): Vector =
  ## Keep place within slack of where it was read, along each axis.
  (
    bounded(place.x, was.x, slack),
    bounded(place.y, was.y, slack),
    bounded(place.z, was.z, slack),
  )


func moved(score, read: Score; slack: Slack; span: Span; middle: float; by: Sway): Score =
  ## Move bodies on one stretch, most at `middle`, and leave both ends as they are.
  ##   However often they are moved, nothing leaves what was read by more than slack.
  result = score
  let (first, last) = (float(span.first) / score.rate, float(span.last) / score.rate)
  for i in span.first..span.last:
    let share = swell(float(i) / score.rate, first, middle, last)
    template station: untyped = result.stations[i]
      ## Alias station that moves.
    template was: untyped = read.stations[i]
      ## Alias station as it was read.
    let axis_last = station.axis
    station.axis = bounded(axis_last + by.axis * share, was.axis, slack.turn)
    for who in Dancer:
      # Bound facing, which is what was read; turn off Face-to-face follows from it and from axis.
      let facing = station.turned[who] + axis_last + by.turned[who] * share
      station.turned[who] =
        bounded(facing, was.turned[who] + was.axis, slack.turn) - station.axis
    station.apart = bounded(station.apart + by.apart * share, was.apart, slack.apart)


func nudged(
  score, read: Score; slack: Slack; share_slack: float; span: Span; generator: var Rand
): Score =
  ## Move what score has on one stretch by share of slack, and leave both ends as they are.
  ##   However often it is moved, nothing leaves what was read by more than slack.
  let
    (first, last) = (float(span.first) / score.rate, float(span.last) / score.rate)
    middle = first + (last - first) * generator.rand(0.3..0.7)
    turn = share_slack * slack.turn
    lead = generator.rand(-1.0..1.0) * turn
    follow = generator.rand(-1.0..1.0) * turn
    axis = generator.rand(-1.0..1.0) * turn
    apart = generator.rand(-0.5..1.0) * share_slack * slack.apart
  result = score.moved(
    read, slack, span, middle, Sway(turned: [lead, follow], axis: axis, apart: apart))

  func share(time: float): float = swell(time, first, middle, last)
    ## Read how much of nudge is felt at one time.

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
        was = read.kepts[k].stops[n].carry
        wrist = bounded(stop.carry.wrist + way * by, was.wrist, slack.place)
        elbow = stop.carry.elbow + (wrist - stop.carry.wrist)
      stop.carry = (bounded(elbow, was.elbow, slack.place), wrist)


func taken(dance: Dance, span: Span): Stretch =
  ## Take down one stretch of dance as it is, and moment after it, whose stretch it ends too.
  let all = span.first..min(span.last + 1, dance.poses.high)
  Stretch(
    span: span,
    score: dance.score,
    worn: dance.worn[all],
    guides: dance.guides[all],
    poses: dance.poses[all],
    misses: dance.misses[all],
    gaps: dance.gaps[all],
    speeds: dance.speeds[all],
    is_clear: dance.is_clear[all],
  )


func put(dance: var Dance, stretch: Stretch) =
  ## Put one stretch of dance back as it was taken down.
  dance.score = stretch.score
  for k in 0..<stretch.poses.len:
    let i = stretch.span.first + k
    dance.worn[i] = stretch.worn[k]
    dance.guides[i] = stretch.guides[k]
    dance.poses[i] = stretch.poses[k]
    dance.misses[i] = stretch.misses[k]
    dance.gaps[i] = stretch.gaps[k]
    dance.speeds[i] = stretch.speeds[k]
    dance.is_clear[i] = stretch.is_clear[k]


func around(dance: Dance, span: Span, seconds: float): Span =
  ## Take stretch this much wider either way, within dance.
  let by = int(seconds * dance.score.rate)
  (max(0, span.first - by), min(dance.poses.high, span.last + by))

func within(span, wide: Span): Span = (max(span.first, wide.first), min(span.last, wide.last))
  ## Keep stretch inside wider one, which is all that `Stretch` can put back.


proc replay(desk: var Desk, dance: var Dance, span: Span, starts: seq[Pose] = @[]) =
  ## Play one stretch again, each end of it held unless dance itself ends there.
  desk.perform(dance, span, span.first > 0, span.last < dance.poses.high, starts)


func spots(dance: Dance, within: Span): seq[Span] =
  ## List where something is wrong, near things together.
  let cluster = int(CLUSTER_SECONDS * dance.score.rate)
  for i in max(0, within.first)..min(dance.poses.high, within.last):
    if dance.uneasy((i, i)) == 0: continue
    if result.len > 0 and i - result[^1].last <= cluster: result[^1].last = i
    else: result.add (i, i)


proc performed*(score: Score): Dance =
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
  var desk: Desk
  desk.perform(result, (0, count - 1), is_held_first = false, is_held_last = false)


proc play*(score: Score): Dance =
  ## Play whole dance once, then each stretch that breaks limit once by itself.
  ##   One pass over whole dance settles each stretch less closely than pass over it alone.
  ##     Without it, moved dances took over 12 rounds of repair, and with it 4 (2026-12-25).
  ##   Cost: nothing where first pass is clean.
  result = score.performed
  var desk: Desk
  for spot in result.spots((0, result.poses.high)):
    let
      span = result.around(spot, WIDE_SECONDS)
      (was, uneasy_was) = (result.taken(span), result.uneasy(span))
    desk.replay(result, span)
    if result.uneasy(span) >= uneasy_was: result.put(was)


func shifted(pose: Pose, figure: Figure, shove: Shove): Pose =
  ## Move each arm by its shove, and grip along with hand of lead that holds it.
  result = pose
  for arm in Arm:
    result.setPoint(arm.elbow, pose.point(arm.elbow) + shove[arm].elbow)
    result.setPoint(arm.wrist, pose.point(arm.wrist) + shove[arm].wrist)
  for link in Side:
    if figure.hold[link].isNone: continue
    result.setPoint(link.grip, pose.point(link.grip) + shove[arm(Dancer.Lead, link)].wrist)


func partner(figure: Figure, arm: Arm): Option[Arm] =
  ## Name arm whose hand this arm holds.
  let link = figure.hold.link(arm)
  if link.isNone: return
  some(
    if arm.dancer == Dancer.Follow: arm(Dancer.Lead, link.get)
    else: arm(Dancer.Follow, figure.hold[link.get].get))


func push(parting: var Parting, k: int, meeting: Meeting, by: float) =
  ## Push two parts further apart at one moment; end of stretch that is held stays.
  if (k == 0 and parting.is_held_first) or
      (k == parting.shoves.high and parting.is_held_last): return

  template figure: untyped = parting.figures[k]
    ## Alias couple at this moment, since `let` of object copies it.

  let (_, share_a, share_z, _) = figure.between(meeting.pair)
  for (at, share, sign) in [(meeting.pair.a, share_a, 1.0), (meeting.pair.z, share_z, -1.0)]:
    if figure.capsules[at].arm.isNone or figure.capsules[at].arm.get notin parting.movers: continue
    let
      arm = figure.capsules[at].arm.get
      way = meeting.side * (by * sign)
      share_elbow =
        case figure.capsules[at].part
        of Part.Upper: 1.0
        of Part.Fore: max(SHARE_ELBOW, 1.0 - share)
        else: SHARE_ELBOW
      other = figure.partner(arm)
    parting.shoves[k][arm].wrist = parting.shoves[k][arm].wrist + way
    parting.shoves[k][arm].elbow = parting.shoves[k][arm].elbow + way * share_elbow
    if other.isSome:
      template partnered: untyped = parting.shoves[k][other.get]
        ## Alias shove of arm that goes along, since both hands are one point.
      partnered.wrist = partnered.wrist + way
      partnered.elbow = partnered.elbow + way * SHARE_ELBOW
  parting.is_stale[k] = true


func spread(parting: var Parting) =
  ## Draw each moment after one beside it that is shoved further, so that shove fades either way.

  func drawn(here: var Vector, beside: Vector): bool =
    ## Draw one place to within `FADE_PUSH` of place beside it, and say whether it moved.
    let
      apart = beside - here
      length = norm(apart)
    if length <= FADE_PUSH or norm(beside) <= norm(here): return false
    here = here + apart * (1.0 - FADE_PUSH / length)
    true

  template follow(k, beside: int) =
    ## Draw both places of each arm at one moment.
    for arm in Arm:
      if parting.shoves[k][arm].elbow.drawn(parting.shoves[beside][arm].elbow):
        parting.is_stale[k] = true
      if parting.shoves[k][arm].wrist.drawn(parting.shoves[beside][arm].wrist):
        parting.is_stale[k] = true

  for k in 1..<parting.shoves.len: follow(k, k - 1)
  for k in countdown(parting.shoves.high - 1, 0): follow(k, k + 1)


func isPast(parting: Parting, k: int): bool =
  ## Say whether first two parts are near, and on wrong side of each other, where arms are shoved.
  ##   Moment next to one that is shoved counts too, so that side is held until parts leave.
  let (gap, _, _, away) = parting.figures[k].between(parting.meetings[0].pair)
  if gap >= NEAR_PUSH or dot(away, parting.meetings[0].side) >= 0.0: return false
  for beside in max(0, k - 1)..min(parting.shoves.high, k + 1):
    if parting.shoves[beside] != default(Shove): return true


func meet(parting: var Parting, k: int): Option[Meeting] =
  ## Name what meets on way to one moment, and side it is parted to, or nothing where it is clear.
  let met = clearance(parting.figures[k-1], parting.figures[k])
  if met.is_clear: return
  let pair = met.pair.get
  for meeting in parting.meetings:
    if meeting.pair.a == pair.a and meeting.pair.z == pair.z: return some(meeting)

  # Keep two arms on one side of each other, whichever links of them meet.
  let first = parting.meetings[0]

  func isSameArm(a, z: int): bool = a < LINKS and z < LINKS and a div SPOTS_ARM == z div SPOTS_ARM
    ## Say whether two capsules are of one arm.

  # Take side of first meeting for same two arms, and side between both moments for any other.
  var side = first.side
  if not (pair.a.isSameArm(first.pair.a) and pair.z.isSameArm(first.pair.z)):
    let before = parting.figures[k-1].between(pair).away
    side = (before + parting.figures[k].between(pair).away).unit.get(before)
  parting.meetings.add (pair, side)
  some(parting.meetings[^1])


func parted(dance: Dance, span: Span, meeting: Meeting, movers: set[Arm]): seq[Shove] =
  ## Push arms little by little until nothing meets on stretch, or give nothing where none does.
  ##   Band has no way out where two parts pass through each other between two moments.
  ##     Each moment is easy by itself there, so nothing pulls either.
  ##     So side is picked here, and pushes go to moments either side of what meets.
  ##   Only proofs are asked, and nothing is solved, so this costs about tenth of one more play.
  let count = span.last - span.first + 1
  var parting = Parting(
    span: span,
    is_held_first: span.first > 0,
    is_held_last: span.last < dance.poses.high,
    movers: movers,
    meetings: @[meeting],
    shoves: newSeq[Shove](count),
    figures: newSeq[Figure](count),
    is_clear: dance.is_clear[span.first..span.last],
    is_stale: newSeq[bool](count),
  )
  parting.is_clear[0] = true  # Stretch that leads here is no part of this one.
  for k in 0..<count: parting.figures[k] = dance.placed(span.first + k)

  # Push little by little, and prove again what each push moved.
  for turn in 0..<TURNS_PART:
    # Push at both moments of each stretch that is not clear, and wherever parts are past.
    let by = STEP_PUSH * (1.0 + STEP_LONGER * float(turn))
    var is_done = true
    for k in 1..<count:
      if parting.is_clear[k]: continue
      let met = parting.meet(k)
      if met.isNone: continue
      parting.push(k - 1, met.get, by)
      parting.push(k, met.get, by)
    for k in 0..<count:
      if not parting.isPast(k): continue
      is_done = false
      parting.push(k, parting.meetings[0], by)

    # Give up where shove reaches end that is held, since arm would jump there.
    parting.spread
    if (parting.is_held_first and parting.shoves[0] != default(Shove)) or
        (parting.is_held_last and parting.shoves[^1] != default(Shove)): return

    # Place each moment that moved, and prove stretches either side of it again.
    for k in 0..<count:
      if not parting.is_stale[k]: continue
      let i = span.first + k
      parting.figures[k].place(
        dance.guides[i].turned, dance.guides[i].stoops,
        dance.poses[i].shifted(parting.figures[k], parting.shoves[k]))
    for k in 1..<count:
      if parting.is_stale[k] or parting.is_stale[k-1]:
        parting.is_clear[k] = clearance(parting.figures[k-1], parting.figures[k]).is_clear
      if not parting.is_clear[k]: is_done = false
    for is_stale in parting.is_stale.mitems: is_stale = false
    if is_done: return parting.shoves


func ways(dance: Dance, i: int): seq[tuple[meeting: Meeting, movers: set[Arm]]] =
  ## List ways to part what meets on way to one moment: to which side, and which arms move.
  ##   Side between sides of both moments comes first, unless parts change sides there.
  let
    (before, after) = (dance.placed(i - 1), dance.placed(i))
    met = clearance(before, after).pair
  if met.isNone: return
  let
    (first, last) = (before.between(met.get).away, after.between(met.get).away)
    middle = (first + last).unit
  var
    sides = @[first, last]
    movers: seq[set[Arm]]
  if middle.isSome and dot(first, last) > OPPOSED: sides.insert(middle.get, 0)
  for at in [met.get.a, met.get.z]:
    if before.capsules[at].arm.isSome: movers.add {before.capsules[at].arm.get}
  if movers.len == 2: movers.insert(movers[0] + movers[1], 0)
  for side in sides:
    for arms in movers: result.add ((met.get, side), arms)


func written(score, read: Score; slack: Slack; span: Span; shoves: seq[Shove]): Score =
  ## Write shoves into way that score takes each arm, within slack of what was read.
  result = score
  for n, kept in result.kepts.mpairs:
    let
      arm = kept.arm
      size = score.stature[arm.dancer]
    for m, stop in kept.stops.mpairs:
      let i = int(round(stop.time * score.rate))
      if i <= span.first or i >= span.last: continue

      # Take furthest shove between stops either side, since shove can rise and fade between two.
      let
        since = if m == 0: i else: int(round(kept.stops[m-1].time * score.rate)) + 1
        until = if m == kept.stops.high: i else: int(round(kept.stops[m+1].time * score.rate)) - 1
      var shove: Carry
      for k in max(span.first, since)..min(span.last, until):
        if norm(shoves[k-span.first][arm].wrist) > norm(shove.wrist):
          shove = shoves[k-span.first][arm]
      if norm(shove.wrist) == 0.0: continue

      # Read it as chest sees it, since stop is told so.
      let
        station = score.stations[i]
        was = read.kepts[n].stops[m].carry
      var pose: Pose
      pose[APART] = station.apart
      for who in Dancer: pose[who.waist] = station.waists[who]
      let chest = pose.chest(arm.dancer, station.turned, station.stoops, size)
      func toOwn(by: Vector): Vector =
        ## Read shove out, ahead and up, for `HUMAN` size.
        (dot(by, chest.right) * arm.hand, dot(by, chest.fore), dot(by, chest.up)) * (1.0 / size)
      stop.carry = (
        bounded(stop.carry.elbow + shove.elbow.toOwn, was.elbow, slack.place),
        bounded(stop.carry.wrist + shove.wrist.toOwn, was.wrist, slack.place),
      )


proc part(desk: var Desk; dance: var Dance; read: Score; slack: Slack; near, span: Span) =
  ## Push apart what meets on one stretch, one meeting after other, and play round each again.
  ##   Ways go from least that moves to most, and first that leaves nothing wrong is taken.
  for _ in 1..MEETINGS_MOST:
    # Find next meeting, and leave where there is none.
    var i = max(1, near.first)
    while i <= near.last and dance.is_clear[i]: inc i
    if i > near.last: return
    let
      was = dance.taken(span)
      uneasy_was = dance.uneasy(span)
    var
      best = was
      uneasy_best = uneasy_was

    template attempt(body: untyped) =
      ## Try one way, and keep it aside where it is best so far; stop search where all is well.
      body
      let uneasy = dance.uneasy(span)
      if uneasy < uneasy_best: (best, uneasy_best) = (dance.taken(span), uneasy)
      if dance.uneasy(near) == 0 and uneasy < uneasy_was: break search
      dance.put(was)

    # Try each way to part it, until one leaves nothing wrong here.
    block search:
      let narrow = dance.around((i, i), NARROW_SECONDS).within(span)
      for (meeting, movers) in dance.ways(i):
        let shoves = dance.parted(narrow, meeting, movers)
        if shoves.len == 0: continue

        # Try what score gives by itself first: played whole, it is likelier to come out so.
        attempt:
          dance.score = dance.score.written(read, slack, narrow, shoves)
          desk.replay(dance, narrow)
        attempt:
          var starts: seq[Pose]
          for k, shove in shoves:
            starts.add dance.poses[narrow.first+k].shifted(dance.figure(narrow.first + k), shove)
          dance.score = dance.score.written(read, slack, narrow, shoves)
          desk.replay(dance, narrow, starts)
    dance.put(best)
    if uneasy_best == uneasy_was: return


func toCarry(figure: Figure, arm: Arm): Carry =
  ## Read arm of couple as placed off its shoulder: out, ahead and up, for `HUMAN` size.
  let
    chest = figure.chests[arm.dancer]
    shoulder = figure.spots[figure.capsules[SPOTS_ARM*ord(arm)].a].at

  func toOwn(at: Vector): Vector =
    ## Read one point as chest sees it.
    let v = (at - shoulder) * (1.0 / figure.stature[arm.dancer])
    (dot(v, chest.right) * arm.hand, dot(v, chest.fore), dot(v, chest.up))

  (figure.elbow(arm).toOwn, figure.wrist(arm).toOwn)


func slid(place, was: Place; figure: Figure; arm: Arm; share, slack: float): Place =
  ## Slide place where hand rests to where its arm can reach, within slack of `was`.
  ##   Links of arm that is asked too far are stretched, each by little: sum of that is what lacks.
  ##   On shoulder or arm, hand goes round it, and along it too on arm.
  result = place
  let
    bearer = if place.is_own == (arm.dancer == Dancer.Lead): Dancer.Lead else: Dancer.Follow
    (chest, size) = (figure.chests[bearer], figure.stature[bearer])
    size_arm = figure.stature[arm.dancer]
    tip = figure.tip(arm).at
  var pull: Vector
  for (at, back, least, most) in [
    (tip, figure.wrist(arm), DEPTH_LEAST, DEPTH_MOST),
    (figure.wrist(arm), figure.elbow(arm), FORE, FORE),
    (figure.elbow(arm), figure.spots[SPOTS_ARM*ord(arm)].at, UPPER, UPPER),
  ]:
    let long = norm(back - at)
    if long < 1e-9: continue
    pull = pull + (back - at) * ((long - clamp(long, least * size_arm, most * size_arm)) / long)

  # Go round shoulder or arm by what of pull lies across it, and along arm by rest.
  if place.limb.isSome or place.shoulder.isSome:
    let side = if place.limb.isSome: place.limb.get.side else: place.shoulder.get
    var across = pull * share
    if place.limb.isSome:
      let
        base = SPOTS_ARM * ord(arm(bearer, side)) + ord(place.limb.get.along >= 1.0)
        link = figure.spots[base+1].at - figure.spots[base].at
        by = dot(across, link) / dot(link, link)
        (along, along_was) = (place.limb.get.along, was.limb.get.along)
      across = across - link * by
      result.limb = some((side, clamp(bounded(along + by, along_was, slack / UPPER), 0.0, 2.0)))
    let
      hand = if side == Side.Left: -1.0 else: 1.0
      by: Vector = (dot(across, chest.right) * hand, dot(across, chest.fore), dot(across, chest.up))
      way = (place.way + by * (1.0 / (RADIUS_ROUND * size))).unit.get(place.way)
    result.way = bounded(way, was.way, slack / RADIUS_ROUND)
    return

  # Read pull round trunk and up it, as chest sees it.
  let
    (last, next) = (chest.toOwn(tip, size), chest.toOwn(tip + pull * share, size))
    turned = arctan2(-next.x, next.y) - arctan2(-last.x, last.y)
    by = turned - 2.0 * PI * round(turned / (2.0 * PI))
  result.bearing = bounded(place.bearing + by, was.bearing, slack / RADIUS_SLID)
  result.height = bounded(place.height + next.z - last.z, was.height, slack)


func yielded(dance: Dance, read: Score, slack: Slack, span: Span, share: float): Score =
  ## Let score go part way to where dance has each arm on one stretch, within slack.
  result = dance.score
  let fade = YIELD_SECONDS * result.rate
  for n, rested in result.resteds.mpairs:
    for m, stop in rested.stops.mpairs:
      let i = int(round(stop.time * result.rate))
      if i <= span.first or i >= span.last: continue
      let figure = dance.placed(i)
      if figure.contact.rests[rested.arm].isNone: continue
      stop.place = stop.place.slid(
        read.resteds[n].stops[m].place, figure, rested.arm, share, slack.place)
  for n, met in result.mets.mpairs:
    for m, stop in met.stops.mpairs:
      let i = int(round(stop.time * result.rate))
      if i <= span.first or i >= span.last: continue
      if dance.placed(i).contact.hold[met.link].isNone: continue
      let share_here = share * smooth(min(1.0, float(min(i - span.first, span.last - i)) / fade))
      stop.place = bounded(
        stop.place * (1.0 - share_here) + dance.poses[i].point(met.link.grip) * share_here,
        read.mets[n].stops[m].place, slack.place)
  for n, kept in result.kepts.mpairs:
    for m, stop in kept.stops.mpairs:
      let i = int(round(stop.time * result.rate))
      if i <= span.first or i >= span.last: continue
      let
        share_here = share * smooth(min(1.0, float(min(i - span.first, span.last - i)) / fade))
        carry = between(stop.carry, dance.placed(i).toCarry(kept.arm), share_here)
        was = read.kepts[n].stops[m].carry
      stop.carry = (
        bounded(carry.elbow, was.elbow, slack.place), bounded(carry.wrist, was.wrist, slack.place))


proc ease(desk: var Desk; dance: var Dance; read: Score; slack: Slack; near, span: Span) =
  ## Let score yield to where limits leave arms, where it pulls some past them.
  if dance.uneasy(near) >= WEIGHT_BLOCKED: return
  let
    narrow = dance.around(near, YIELD_SECONDS).within(span)
    was = dance.taken(span)
  var
    best = was
    uneasy_best = dance.uneasy(span)
  for share in YIELDS:
    # Start from where arms are, and then from score: each finds way where other is caught.
    for is_warm in [true, false]:
      if dance.uneasy(near) == 0: break
      dance.put(was)
      dance.score = dance.yielded(read, slack, narrow, share)
      desk.replay(dance, narrow, if is_warm: dance.poses[narrow.first..narrow.last] else: @[])
      if dance.uneasy(span) < uneasy_best:
        (best, uneasy_best) = (dance.taken(span), dance.uneasy(span))
  dance.put(best)


func between(a, z: Score; share: float): Score =
  ## Go part way from one score to other that says same things at other times and places.

  func mix(a, z: float): float = a * (1.0 - share) + z * share
    ## Go part way from one number to other.

  result = z
  for i, station in result.stations.mpairs:
    station.axis = mix(a.stations[i].axis, station.axis)
    station.apart = mix(a.stations[i].apart, station.apart)
    for who in Dancer: station.turned[who] = mix(a.stations[i].turned[who], station.turned[who])
  for k, held in result.helds.mpairs:
    held.time_from = mix(a.helds[k].time_from, held.time_from)
    held.time_to = mix(a.helds[k].time_to, held.time_to)
  for k, rested in result.resteds.mpairs:
    for n, stop in rested.stops.mpairs:
      let was = a.resteds[k].stops[n]
      stop.time = mix(was.time, stop.time)
      stop.place.bearing = mix(was.place.bearing, stop.place.bearing)
      stop.place.height = mix(was.place.height, stop.place.height)
      stop.place.way = was.place.way * (1.0 - share) + stop.place.way * share
      if stop.place.limb.isSome and was.place.limb.isSome:
        let (side, along) = stop.place.limb.get
        stop.place.limb = some((side, mix(was.place.limb.get.along, along)))
  for k, met in result.mets.mpairs:
    for n, stop in met.stops.mpairs:
      stop.place = a.mets[k].stops[n].place * (1.0 - share) + stop.place * share
  for k, kept in result.kepts.mpairs:
    for n, stop in kept.stops.mpairs:
      let was = a.kepts[k].stops[n].carry
      stop.carry = (
        was.elbow * (1.0 - share) + stop.carry.elbow * share,
        was.wrist * (1.0 - share) + stop.carry.wrist * share)


func missWorst(dance: Dance, near: Span): float =
  ## Find share of its give that limit gives at most, near one spot.
  for i in near.first..near.last: result = max(result, dance.misses[i].amount)


proc trim(desk: var Desk, dance: var Dance, was: Stretch, near, span: Span) =
  ## Take back as much of repair as can be, so that score stays near what was read.
  ##   What is left keeps reserve that `isSure` asks for, since whole play settles it less closely.
  ##   Share is halved between least that is known to do and most that is known not to.
  ##     Cost: one more play of stretch for each halving, on spots alone that needed bodies moved.
  let
    whole = dance.score
    uneasy_whole = dance.uneasy(span)
  var
    (short, enough) = (0.0, 1.0)
    best = dance.taken(span)
  for _ in 1..HALVINGS_TRIM:
    let share = 0.5 * (short + enough)
    dance.put(was)
    dance.score = between(was.score, whole, share)
    if dance.score.isWhole: desk.replay(dance, span)
    let is_enough =
      dance.score.isWhole and dance.uneasy(span) <= uneasy_whole and dance.missWorst(near) < SURE
    if is_enough: (enough, best) = (share, dance.taken(span))
    else: short = share
  dance.put(best)


func sway(dance: Dance, slack: Slack, i: int, meeting: Meeting): Sway =
  ## Find which way bodies part what meets on way to one moment, up to slack at most.
  ##   Each end of part goes with body that carries it, so gap has slope by each facing and by place
  ##       of follow.
  ##     Hand that rests on partner goes with partner, and not with its own arm.
  ##     Reading that opens gap most for its slack is moved whole slack, and others less.
  let
    figure = dance.placed(i)
    (_, share_a, share_z, _) = figure.between(meeting.pair)
  var slopes: Sway
  for (at, share, sign) in [(meeting.pair.a, share_a, 1.0), (meeting.pair.z, share_z, -1.0)]:
    template capsule: untyped = figure.capsules[at]
      ## Alias part, since `let` of object copies it.
    for (k, weight) in [(capsule.a, sign * (1.0 - share)), (capsule.z, sign * share)]:
      let
        bearer = figure.spots[k].dancer
        off = figure.spots[k].at - dance.poses[i].foot(bearer)
        way = meeting.side * weight
      slopes.turned[bearer] += way.y * off.x - way.x * off.y
      if bearer == Dancer.Follow:
        # Couple frame turns with axis: follow goes aside, against `x` as axis turns anticlockwise.
        slopes.axis -= way.x * dance.score.stations[i].apart
        slopes.apart += way.y
  let gains = [
    slopes.turned[Dancer.Lead] * slack.turn, slopes.turned[Dancer.Follow] * slack.turn,
    slopes.axis * slack.turn, slopes.apart * slack.apart,
  ]
  let most = max([abs(gains[0]), abs(gains[1]), abs(gains[2]), abs(gains[3]), 1e-9])
  Sway(
    turned: [gains[0] / most * slack.turn, gains[1] / most * slack.turn],
    axis: gains[2] / most * slack.turn,
    apart: gains[3] / most * slack.apart,
  )


func swayed(dance: Dance; read: Score; slack: Slack; near, span: Span): seq[Score] =
  ## List scores whose bodies part first meeting of stretch, to each side of it.
  ##   Two arms of one dancer give none, since body carries both alike.
  var i = max(1, near.first)
  while i <= near.last and dance.is_clear[i]: inc i
  if i > near.last: return
  var meetings: seq[Meeting]
  let figure = dance.figure(i)
  for (meeting, _) in dance.ways(i):
    if figure.capsules[meeting.pair.a].dancer == figure.capsules[meeting.pair.z].dancer: return
    if meetings.len == 0 or meetings[^1].side != meeting.side: meetings.add meeting
  for share in SWAYS:
    for meeting in meetings:
      var by = dance.sway(slack, i, meeting)
      for who in Dancer: by.turned[who] *= share
      by.axis *= share
      by.apart *= share
      result.add dance.score.moved(read, slack, span, float(i) / read.rate, by)


proc isSure(desk: var Desk; dance: var Dance; near, span: Span): bool =
  ## Say whether score alone gives stretch that nothing is wrong in, and leave it so where it does.
  ##   Repair can start from where arms are, and whole play never does.
  ##     So score that is mended warm alone breaks again as dance is next played.
  ##   Cost: one more play of stretch for each spot that is mended.
  if dance.uneasy(near) > 0: return false
  let (warm, uneasy_warm) = (dance.taken(span), dance.uneasy(span))
  desk.replay(dance, span)
  let is_eased = dance.uneasy(near) == 0 and dance.uneasy(span) <= uneasy_warm
  if is_eased and dance.missWorst(near) < SURE: return true
  dance.put(warm)
  false


proc bettered*(
  dance: Dance, slack = SLACK_READ, read = dance.score, within: Span = (0, int.high)
): Dance =
  ## Play again each stretch where something meets or overruns limit, within slack, until none is.
  ##   Slack is off `read`: dance that is played and repaired over and over names its first score.
  ##     Without it, each round has slack of its own, and score drifts off what was read.
  ##   Only what is wrong `within` these moments is mended, so spots far apart can go side by side.
  ##   Each fault is mended by what shows its cause, and only what is left is sought at random.
  ##     What meets is parted (`part`), and what overruns limit lets score yield (`ease`).
  ##     Then bodies move as their slopes have it (`swayed`), and at last all moves at random.
  result = dance
  var
    generator = initRand(1)
    desk: Desk
  for _ in 1..ROUNDS:
    let spots = result.spots(within)
    if spots.len == 0: return

    # Mend each spot by itself, by what shows its cause.
    for spot in spots:
      let
        span = result.around(spot, WIDE_SECONDS)
        near = result.around(spot, 0.5 * CLUSTER_SECONDS)
        was = result.taken(span)
        swayed = result.swayed(read, slack, near, span)
      desk.part(result, read, slack, near, span)
      desk.ease(result, read, slack, near, span)
      var is_sure = desk.isSure(result, near, span)

      # Move bodies as slopes have it, then all at random.
      #   Each moves score further than last, so that dance stays as near what was read as it can.
      #   Each try sets off from dance as it stood before this spot.
      #     Rejected: set off from best try so far.  Its arms can be caught where none gets out.
      for n in 1 .. swayed.len + TRIES:
        if is_sure: break
        let
          best = result.taken(span)
          uneasy_best = result.uneasy(span)
        result.put(was)
        if n > swayed.len:
          let share = float(n - swayed.len) / float(TRIES)
          result.score = result.score.nudged(read, slack, share, span, generator)
        else: result.score = swayed[n-1]
        if result.score.isWhole:
          desk.replay(result, span)
          desk.part(result, read, slack, near, span)
          desk.ease(result, read, slack, near, span)
          is_sure = desk.isSure(result, near, span)
        if is_sure: desk.trim(result, was, near, span)
        elif result.uneasy(span) >= uneasy_best: result.put(best)
