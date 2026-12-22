## Play whole dance from its score: where couple stand, which hands hold, and how high.
##
##   Score says what teacher would count out, and never how arm bends.
##     Bodies come as stations through time, and hands as holds from one time to another.
##   Whole dance is one band (`band`), so hand sets off for its next hold before that hold begins.
##     Rejected: play each figure by itself and join them.  Arms then stop at every join.
##   Couple are solved in own frame: lead at origin, follow ahead along y.
##     Where that frame stands in room is `Station`, and nothing solved depends on it.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[ask, band, braid, figure, free, settle, trace]


type  #  Define score and dance played from it.
  Station* = object  ## Define where couple stand at one moment.
    lead*: tuple[x, y: float]  ## Hold place of lead in room.
    axis*: float  ## Hold direction from lead to follow, anticlockwise from x of room.
    apart*: float
    turned*: array[Dancer, float]  ## Hold turn of each from Face-to-face, whole turns kept.

  Key* = tuple[time: float, station: Station]  ## Define station that is written down.

  Held* = object  ## Define one hold, from one time to another, and height it is kept at.
    link*: Side  ## Name hand of lead.
    hand*: Side  ## Name hand of follow.
    time_from*, time_to*: float

  Rested* = object  ## Define one hand on partner's body, from one time to another.
    arm*: Arm
    site*: Site
    time_from*, time_to*: float

  Lift* = object  ## Define height asked of one connection from some time on.
    link*: Side
    time*: float
    height*: float

  Score* = object  ## Define dance as it is written down.
    rate*: float  ## Hold stations for each second.
    stature*: array[Dancer, float]
    stations*: seq[Station]
    helds*: seq[Held]
    resteds*: seq[Rested]
    lifts*: seq[Lift]

  Dance* = object  ## Define dance as played: pose of each moment, and what it wears and is asked.
    score*: Score
    figures*: seq[Figure]  ## Hold couple in each contact dance passes through.
    worn*: seq[int]  ## Name figure of each moment.
    guides*: seq[Guide]
    poses*: seq[Pose]
    gap*: float  ## Hold least gap anywhere, between moments too.
    blocked*: seq[int]  ## List moments reached only through something.
    strained*: seq[int]  ## List moments where some limit gives more than it may.

const  #  Set how hands come together and part, and how band runs.
  REACH_BY = 0.60  ## Set off for next hold this many seconds before it begins.
  PART_BY = 0.25  ## Let hands that part touch for this long.
  MEETING_FIRM = 6.0  ## Weigh two hands apart as they meet, for each metre.
  LIFT_BY = 0.30  ## Change height over this many seconds.
  PULL_LIFT = 1.2  ## Weigh grip off its height, for each metre.
  PULL_SEAT = 0.4  ## Weigh grip aside of where hands are kept, for each metre.
  ASIDE_SEAT = 0.25  ## Keep joined hands of opposite names this far to their side.
  AWAY_FROM = degToRad(35.0)  ## Start hands over dancer who turns from this far away.
  AWAY_TO = degToRad(90.0)  ## Bring them there from this far away.
  CREST = 1.84  ## Carry hands over head at this height, for dancer of `HUMAN` size.
  HIGH_FROM = 1.44  ## Take connection held from here up as one that goes over heads.
  HIGH_BY = 0.30  ## Take it so for this many seconds about.
  SOWN = 4  ## Start from so many ways to lay first hold out.
  SPEED_EASE* = 0.06  ## Weigh speed of each point, for each metre in second.


func stations*(keys: openArray[Key], rate: float): seq[Station] =
  ## Fill in every station between those written down, bodies easing out of one and into next.
  ##   Keys come in order of time, and first is at nought.
  let count = int(round(keys[^1].time * rate))
  var k = 0
  for i in 0..count:
    let time = float(i) / rate
    while k < keys.high - 1 and keys[k+1].time <= time: inc k
    let
      (a, z) = (keys[k].station, keys[min(k + 1, keys.high)].station)
      span = max(1e-9, keys[min(k + 1, keys.high)].time - keys[k].time)
      share = smooth((time - keys[k].time) / span)
    template between(first, last: float): float = first * (1.0 - share) + last * share
      ## Go part way from one value to other.
    result.add Station(
      lead: (between(a.lead.x, z.lead.x), between(a.lead.y, z.lead.y)),
      axis: between(a.axis, z.axis),
      apart: between(a.apart, z.apart),
      turned: [
        between(a.turned[Dancer.Lead], z.turned[Dancer.Lead]),
        between(a.turned[Dancer.Follow], z.turned[Dancer.Follow]),
      ],
    )


func held(score: Score, link: Side, time: float): Option[Side] =
  ## Read which hand of follow this hand of lead holds at one time.
  for held in score.helds:
    if held.link == link and time >= held.time_from and time < held.time_to: return some(held.hand)


func contact*(
  score: Score, time: float
): tuple[contact: Contact, meeting: array[Side, float], landing: array[Arm, float]] =
  ## Read what every hand does at one time, and how firmly those about to meet are drawn together.
  for link in Side: result.contact.hold[link] = score.held(link, time)
  for held in score.helds:
    let
      before = held.time_from - time
      after = time - held.time_to
    if before > 0.0 and before <= REACH_BY:
      # Draw hand that is free alone; hand that still holds comes when it parts.
      let near = 1.0 - before / REACH_BY
      result.contact.meets[held.link] = some(held.hand)
      result.meeting[held.link] = MEETING_FIRM * near * near
    elif after >= 0.0 and after <= PART_BY: result.contact.parted[held.link] = some(held.hand)
  for rested in score.resteds:
    let before = rested.time_from - time
    if before <= 0.0 and time < rested.time_to:
      result.contact.rests[rested.arm] = some(rested.site)
    elif before > 0.0 and before <= REACH_BY:
      let near = 1.0 - before / REACH_BY
      result.contact.lands[rested.arm] = some(rested.site)
      result.landing[rested.arm] = MEETING_FIRM * near * near


func lift(score: Score, link: Side, time: float): Option[float] =
  ## Read height asked of one connection, going from one to next smoothly.
  var before, after: Option[Lift]
  for lift in score.lifts:
    if lift.link != link: continue
    if lift.time <= time and (before.isNone or lift.time > before.get.time): before = some(lift)
    if lift.time > time and (after.isNone or lift.time < after.get.time): after = some(lift)
  if before.isNone and after.isNone: return none(float)
  if before.isNone: return some(after.get.height)
  if after.isNone: return some(before.get.height)
  let share = clamp(1.0 - (after.get.time - time) / LIFT_BY, 0.0, 1.0)
  some(before.get.height * (1.0 - share) + after.get.height * share)


func isHigh(score: Score, link: Side, time: float): bool =
  ## Say whether connection is held high about now, so that it clears heads.
  for lift in score.lifts:
    if lift.link == link and lift.height >= HIGH_FROM and
        abs(lift.time - time) <= HIGH_BY: return true
  score.lift(link, time).get(0.0) >= HIGH_FROM


func guide(score: Score, i: int): tuple[guide: Guide, contact: Contact] =
  ## Lay out what is asked at one moment of score.
  let
    time = float(i) / score.rate
    station = score.stations[i]
    (contact, meeting, landing) = score.contact(time)
  result.contact = contact
  result.guide = Guide(
    turned: station.turned,
    apart: station.apart,
    is_placed: true,
    is_dancing: true,
    meeting: meeting,
    landing: landing,
  )
  for link in Side:
    result.guide.floor[link] = 0.3
    result.guide.ceiling[link] = 2.2
    if contact.hold[link].isNone: continue

    # Draw hands between couple; hand held high goes over whoever has turned away.
    let
      hand = if link == Side.Left: -1.0 else: 1.0
      aside = if contact.hold[link] == some(link): 0.0 else: ASIDE_SEAT * hand
      over = smooth((station.turned.away - AWAY_FROM) / (AWAY_TO - AWAY_FROM))
      is_follow = abs(wrapped(station.turned[Dancer.Follow])) >
        abs(wrapped(station.turned[Dancer.Lead]))
      turner = if is_follow: Dancer.Follow else: Dancer.Lead
      crown = if is_follow: 0.9 * station.apart else: 0.1 * station.apart
      crest = CREST * score.stature[turner]
      lift = score.lift(link, time).get(1.15)
      is_high = score.isHigh(link, time)
      middle = 0.53 * station.apart
    result.guide.pull_up[link] = PULL_LIFT
    if is_high:
      result.guide.seat[link] = (
        aside * (1.0 - over),
        middle * (1.0 - over) + crown * over,
        max(lift, lift * (1.0 - over) + crest * over),
      )
      result.guide.floor[link] = 0.3 * (1.0 - over) + (crest - 0.06) * over
      result.guide.pull[link] = PULL_SEAT
    else:
      result.guide.seat[link] = (aside, middle, lift)
      result.guide.pull[link] = PULL_SEAT * (1.0 - over)


func figure*(dance: Dance, i: int): Figure = dance.figures[dance.worn[i]]
  ## Read couple in contact they are in at one moment.


proc play*(score: Score, steps_most = 40): Dance =
  ## Settle whole dance: joined arms first, then free arms round them, then all as one band.
  result.score = score
  var
    contacts: seq[Contact]
    moments: seq[Moment]
    band = Band(
      pull: SPEED_EASE * score.rate, is_free_first: true, is_free_last: true, is_guarded: true)
    desk: Desk

  # Lay out what each moment asks, and one figure for each contact.
  for i in 0..<score.stations.len:
    let (guide, contact) = score.guide(i)
    var worn = contacts.find(contact)
    if worn < 0:
      contacts.add contact
      band.figures.add initFigure(contact, score.stature)
      worn = contacts.high
    moments.add Moment(guide: guide, worn: worn)

  # Take trunks and joined arms through, by easiest of several ways.
  let ask = Ask(hold: contacts[0].hold, turned: moments[0].guide.turned)
  var sowns: seq[Sown]
  for n in 0..<SOWN: sowns.add Sown(at: 0, pose: laid(ask, layout(ask, n)))
  var poses = desk.trace(band.figures, moments, sowns, int(round(TRY_SECONDS * score.rate)))

  # Lead free arms round: each in turn past those already led, then each again past all.
  let room = int(round(ROOM_SECONDS * score.rate))
  var later = {Arm.low .. Arm.high}
  for arm in Arm:
    later.excl arm
    poses.route(band.figures, moments, arm, later, room)
  for arm in Arm: poses.route(band.figures, moments, arm, {}, room)

  # Relax all of it at once, and say what is left that touches or strains.
  for i, moment in moments: band.lay(moment.guide, poses[i], moment.worn)
  discard band.relax(steps_most)
  result.figures = band.figures
  result.worn = band.worn
  result.guides = band.guides
  result.poses = band.poses
  result.gap = Inf
  for i in 0..<moments.len:
    if band.broken(i).amount > 1.0: result.strained.add i
    if i == 0: continue
    let clearance = band.clearance(i)
    result.gap = min(result.gap, clearance.gap)
    if not clearance.is_clear: result.blocked.add i
