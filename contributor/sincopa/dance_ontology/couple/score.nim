## Write whole dance down: where couple stand, which hands hold, and where arms go.
##
##   Score says what teacher would count out, and never how arm bends.
##     Bodies come as stations through time, and hands as holds from one time to another.
##     Way is given to arm only where holds and heights leave it open, as arm behind back.
##   Couple are solved in own frame: lead at origin, follow ahead along y.
##     Where that frame stands in room is `Station`, and nothing solved depends on it.
##   `guide` turns score into what solver is asked at each moment.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector
import ./[ask, braid, figure]


type  #  Define score.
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

  Stop* = tuple[time: float, carry: Carry]  ## Define place arm is at one time.

  Kept* = object  ## Define way one arm is taken, free or joined, from its first stop to its last.
    arm*: Arm
    stops*: seq[Stop]  ## List places in order of time.
    firm*: float  ## Hold how firmly it is taken there, as `FIRM_CARRY` is.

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
    kepts*: seq[Kept]
    lifts*: seq[Lift]

const  #  Set how hands come together and part.
  REACH_BY = 0.50  ## Set off for next hold this many seconds before it begins.
  PART_BY = 0.25  ## Let hands that part touch for this long.
  MEETING_FIRM = 6.0
    ## Weigh two hands apart as they meet, for each metre.
    ##   It grows by cube of how near time is, so arm keeps to its own way until late.
  KEPT_BY = 0.25  ## Bring arm to its first stop, and let it go from last, over this many seconds.
  LIFT_BY = 0.30  ## Change height over this many seconds.
  PULL_LIFT = 1.2  ## Weigh grip off its height, for each metre.
  PULL_SEAT = 0.4  ## Weigh grip aside of where hands are kept, for each metre.
  ASIDE_SEAT = 0.25  ## Keep joined hands of opposite names this far to their side.
  AWAY_FROM = degToRad(35.0)  ## Start hands over dancer who turns from this far away.
  AWAY_TO = degToRad(90.0)  ## Bring them there from this far away.
  CREST = 1.84  ## Carry hands over head at this height, for dancer of `HUMAN` size.
  HIGH_FROM = 1.44  ## Take connection held from here up as one that goes over heads.
  HIGH_BY = 0.30  ## Take it so for this many seconds about.


func carryTo*(wrist: Vector, hint = ELBOW_HANGS): Carry =
  ## Keep wrist at one place from its shoulder: out, ahead and up, with elbow on side of `hint`.
  (elbowLaid((0.0, 0.0, 0.0), wrist, hint), wrist)


func at(kept: Kept, time: float): Carry =
  ## Read where arm is on its way at one time: at first stop before it, and at last one after.
  result = kept.stops[0].carry
  for k in 1..<kept.stops.len:
    let (last, next) = (kept.stops[k-1], kept.stops[k])
    if time <= last.time: return
    result = between(
      last.carry, next.carry, min(1.0, (time - last.time) / max(1e-9, next.time - last.time)))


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
  ##   Where one hand has two holds near, nearer one counts.
  var
    nears: array[Side, float]
    fars: array[Side, float] = [PART_BY, PART_BY]
  for link in Side: result.contact.hold[link] = score.held(link, time)
  for held in score.helds:
    let
      before = held.time_from - time
      after = time - held.time_to
    if before > 0.0 and before <= REACH_BY:
      # Draw hand that is free alone; hand that still holds comes when it parts.
      let near = 1.0 - before / REACH_BY
      if near < nears[held.link]: continue
      nears[held.link] = near
      result.contact.meets[held.link] = some(held.hand)
      result.meeting[held.link] = MEETING_FIRM * near * near * near
    elif after >= 0.0 and after <= fars[held.link]:
      fars[held.link] = after
      result.contact.parted[held.link] = some(held.hand)
  for rested in score.resteds:
    let before = rested.time_from - time
    if before <= 0.0 and time < rested.time_to:
      result.contact.rests[rested.arm] = some(rested.site)
    elif before > 0.0 and before <= REACH_BY:
      let near = 1.0 - before / REACH_BY
      result.contact.lands[rested.arm] = some(rested.site)
      result.landing[rested.arm] = MEETING_FIRM * near * near * near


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


func guide*(score: Score, i: int): tuple[guide: Guide, contact: Contact] =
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
    meeting: meeting,
    landing: landing,
  )

  # Take each arm where score has it, easing there and back.
  var led: array[Arm, float]
  for arm in Arm:
    result.guide.carry[arm] = CARRY_DANCE
    result.guide.firm_carry[arm] = if contact.isFree(arm): FIRM_CARRY else: 0.0
    for kept in score.kepts:
      if kept.arm != arm: continue
      let share = smooth((time - kept.stops[0].time) / KEPT_BY + 1.0) *
        smooth((kept.stops[^1].time - time) / KEPT_BY + 1.0)
      result.guide.carry[arm] = between(result.guide.carry[arm], kept.at(time), share)
      result.guide.firm_carry[arm] =
        result.guide.firm_carry[arm] * (1.0 - share) + kept.firm * share
      led[arm] = max(led[arm], share)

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

    # Leave grip to arm that score takes somewhere itself.
    let own = 1.0 - max(
      led[arm(Dancer.Lead, link)], led[arm(Dancer.Follow, contact.hold[link].get)])
    result.guide.floor[link] = 0.3 * (1.0 - own) + result.guide.floor[link] * own
    result.guide.pull[link] *= own
    result.guide.pull_up[link] *= own
