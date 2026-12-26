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
    stoops*: Stoops  ## Hold how far each bends.
    waists*: array[Dancer, float]  ## Hold how far each chest turns on its hips.

  Key* = tuple[time: float, station: Station]  ## Define station that is written down.

  Grasp* {.pure.} = enum  ## Define how two hands hold: fingers in fingers, or palm to palm.
    Hooked, Palm

  Held* = object  ## Define one hold, from one time to another.
    link*: Side  ## Name hand of lead.
    hand*: Side  ## Name hand of follow.
    time_from*, time_to*: float
    palms*: seq[Slice[float]]  ## List stretches where palm lies on palm; elsewhere fingers hook.

  Place* = object  ## Define place on dancer: on trunk, on top of one shoulder, or on one arm.
    bearing*: float  ## Hold way round trunk, anticlockwise from straight ahead.
    height*: float
    shoulder*: Option[Side]
    limb*: Option[Limb]
    way*: Vector
      ## Hold which side of arm or shoulder is touched: out, ahead and up, as its chest sees it.
    is_own*: bool  ## Say whether hand lies on its own dancer, as one that combs hair does.

  Touch* = tuple[time: float, place: Place]  ## Define place hand is laid on at one time.

  Rested* = object  ## Define one hand laid on body, sliding from place to place.
    arm*: Arm
    stops*: seq[Touch]  ## List places in order of time: hand lands at first, and leaves from last.

  Seat* = tuple[time: float, who: Dancer, place: Place, off: float]
    ## Define place joined hands are kept at one time, this far off skin of one dancer.

  Seated* = object  ## Define joined hands kept against body, from first seat to last.
    link*: Side  ## Name hand of lead.
    stops*: seq[Seat]  ## List seats in order of time.

  Meet* = tuple[time: float, place: Vector]
    ## Define place where joined hands meet at one time, in frame of couple.

  Met* = object  ## Define where joined hands meet, from first place to last.
    link*: Side  ## Name hand of lead.
    stops*: seq[Meet]  ## List places in order of time.

  Stop* = tuple[time: float, carry: Carry]  ## Define place arm is at one time.

  Kept* = object  ## Define way one arm is taken, free or joined, from its first stop to its last.
    arm*: Arm
    stops*: seq[Stop]  ## List places in order of time.
    firm*: float  ## Hold how firmly it is taken there, as `FIRM_CARRY` is.

  Point* = tuple[time: float, way: Vector]
    ## Define way hand points from its wrist at one time, as own chest sees it: out, ahead, up.
    ##   Link of leg takes same form, as own hips see it.

  Striding* = object  ## Define how one link of leg points, from first way to last.
    who*: Dancer
    side*: Side
    bone*: Bone
    stops*: seq[Point]  ## List ways in order of time, as hips see them: out, ahead and up.

  Pointed* = object  ## Define how one hand points wherever it is free, from first way to last.
    arm*: Arm
    stops*: seq[Point]  ## List ways in order of time.

  Leaned* = object  ## Define forearm or heel of hand that lies on trunk of partner for some time.
    arm*: Arm
    part*: Lower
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
    seateds*: seq[Seated]
    mets*: seq[Met]
    kepts*: seq[Kept]
    pointeds*: seq[Pointed]
    stridings*: seq[Striding]
    leaneds*: seq[Leaned]
    lifts*: seq[Lift]

const  #  Set how hands come together and part.
  DEPTHS: array[Grasp, float] = [DEPTH, 0.095]  ## Set how far past its wrist each hand is held.
  DEPTH_LAID* = 0.10  ## Lay hand on body so far past its wrist; `map` lays hands so too.
  FIRM_WAIST_LED = 3.0
    ## Weigh waist so where score takes every arm: each is told from chest, so chest must stand.
  FIRM_SEAT = 3.0  ## Weigh joined hands off their seat, for each metre.
  FIRM_MET = 10.0  ## Weigh joined hands off place where score has them meet, for each metre.
  FIRM_LAID* = 20.0
    ## Weigh held hand off skin that it rests on, for each metre: no air shows (`map.fold` too).
  FIRM_LEANED = 20.0  ## Weigh forearm off trunk that it lies on, for each metre.
  LEAN_BY = 0.1  ## Bring forearm onto trunk, and let it go, over this many seconds.
  SEAT_BY = 0.12  ## Bring joined hands to first seat, and away from last, over this many seconds.
  STEP_BEARING = degToRad(2.0)  ## Slide hand round trunk by this much at time, so sites are few.
  STEP_HEIGHT = 0.005
  STEP_ALONG = 0.02  ## Slide hand along arm by this share of link at time: 6 mm.
  STEP_WAY = 0.04  ## Turn it about arm by this much of unit at time: 3 mm at skin.
  REACH_BY = 0.50  ## Set off for next hold this many seconds before it begins.
  REACH_LED = 0.12  ## Set off so late where score itself says where hand goes until then.
  PART_BY = 0.25  ## Let hands that part touch for this long, and hand that leaves skin.
  MEETING_FIRM = 6.0
    ## Weigh two hands apart as they meet, for each metre.
    ##   It grows by cube of how near time is, so arm keeps to its own way until late.
  KEPT_BY = 0.25  ## Bring arm to its first stop, and let it go from last, over this many seconds.
  LIFT_BY = 0.30  ## Change height over this many seconds at most, right before next one is due.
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


func initPlace*(bearing, height: float): Place = Place(bearing: bearing, height: height)
  ## Name place on trunk.


func initPlace*(shoulder: Side, way: Vector = (0.0, 0.0, 1.0)): Place =
  ## Name place on shoulder, on side of it that faces `way`: its top, where nothing else is said.
  Place(shoulder: some(shoulder), way: way)


func initPlace*(limb: Limb, way: Vector): Place = Place(limb: some(limb), way: way)
  ## Name place on arm: how far along it, and which side of it.


func own*(place: Place): Place =
  ## Name same place on dancer whose hand it is.
  result = place
  result.is_own = true


func site(place: Place): Site =
  ## Find place on skin.
  result =
    if place.shoulder.isSome: initSite(place.shoulder.get, place.way)
    elif place.limb.isSome: initSite(place.limb.get, place.way)
    else: initSite(place.bearing, place.height)
  if place.is_own: result = result.ownSite


func isAlong(a, z: Place): bool =
  ## Say whether hand may slide from one place to other: both on one trunk, shoulder or arm.
  if a.is_own != z.is_own or a.shoulder != z.shoulder: return false
  if a.limb.isNone or z.limb.isNone: return a.limb.isNone and z.limb.isNone
  a.limb.get.side == z.limb.get.side


func at(rested: Rested, time: float): Site =
  ## Read where hand is laid at one time: at first stop before it, and at last one after.
  ##   Hand slides only along trunk or along one arm, and lies still before it goes elsewhere.
  var place = rested.stops[0].place
  for k in 1..<rested.stops.len:
    let (last, next) = (rested.stops[k-1], rested.stops[k])
    if time <= last.time: break
    let share = min(1.0, (time - last.time) / max(1e-9, next.time - last.time))
    place = if share < 1.0: last.place else: next.place
    if not isAlong(last.place, next.place): continue
    place.bearing = last.place.bearing * (1.0 - share) + next.place.bearing * share
    place.height = last.place.height * (1.0 - share) + next.place.height * share
    place.way = last.place.way * (1.0 - share) + next.place.way * share
    if place.limb.isNone: continue
    let (along_last, along_next) = (last.place.limb.get.along, next.place.limb.get.along)
    place.limb = some((place.limb.get.side, along_last * (1.0 - share) + along_next * share))

  # Lay hand on few places, since each one is figure of its own.
  if place.limb.isSome:
    let (side, along) = place.limb.get
    place.limb = some((side, round(along / STEP_ALONG) * STEP_ALONG))
  if place.limb.isSome or place.shoulder.isSome:
    place.way = (
      round(place.way.x / STEP_WAY) * STEP_WAY, round(place.way.y / STEP_WAY) * STEP_WAY,
      round(place.way.z / STEP_WAY) * STEP_WAY)
  else:
    place.bearing = round(place.bearing / STEP_BEARING) * STEP_BEARING
    place.height = round(place.height / STEP_HEIGHT) * STEP_HEIGHT
  place.site


func chest(station: Station, who: Dancer, size: float): Frame =
  ## Find axes of chest of one dancer, with waist as asked.
  let foot: Vector = (0.0, station.apart * float(ord(who)), 0.0)
  initFrame(station.turned.heading(who), station.waists[who], size, station.stoops[who], foot)


func at(seated: Seated; score: Score; station: Station; time: float): Vector =
  ## Read where joined hands are kept at one time, in frame of couple.
  func toCouple(seat: Seat): Vector =
    ## Place seat as its dancer stands now.
    let
      (size, site) = (score.stature[seat.who], seat.place.site)
      chest = station.chest(seat.who, size)
      on = if site.isOnHead: chest.head(station.stoops[seat.who], size) else: chest
    on.toRoom(site.skin(seat.off), size)
  result = seated.stops[0].toCouple
  for k in 1..<seated.stops.len:
    let (last, next) = (seated.stops[k-1], seated.stops[k])
    if time <= last.time: return
    let share = min(1.0, (time - last.time) / max(1e-9, next.time - last.time))
    result = last.toCouple * (1.0 - share) + next.toCouple * share


func at(met: Met, time: float): Vector =
  ## Read where joined hands meet at one time: at first place before it, and at last one after.
  result = met.stops[0].place
  for k in 1..<met.stops.len:
    let (last, next) = (met.stops[k-1], met.stops[k])
    if time <= last.time: return
    let share = min(1.0, (time - last.time) / max(1e-9, next.time - last.time))
    result = last.place * (1.0 - share) + next.place * share


func at(kept: Kept, time: float): Carry =
  ## Read where arm is on its way at one time: at first stop before it, and at last one after.
  var k = 0
  while k < kept.stops.high and time > kept.stops[k].time: inc k
  if k == 0: return kept.stops[0].carry
  let (last, next) = (kept.stops[k-1], kept.stops[k])
  between(last.carry, next.carry, min(1.0, (time - last.time) / max(1e-9, next.time - last.time)))


func at(stops: seq[Point], time: float): Vector =
  ## Read way that is pointed at one time, as one unit: nought before first way and after last.
  if time < stops[0].time or time > stops[^1].time: return
  var k = 1
  while k < stops.high and stops[k].time <= time: inc k
  let
    (last, next) = (stops[k-1], stops[k])
    share = clamp((time - last.time) / max(1e-9, next.time - last.time), 0.0, 1.0)
  (last.way * (1.0 - share) + next.way * share).unit.get((0.0, 0.0, 0.0))


func stations*(keys: openArray[Key], rate: float): seq[Station] =
  ## Fill in every station between those written down, bodies easing out of one and into next.
  ##   Keys come in order of time, and first is at nought.
  doAssert keys.len > 0 and keys[0].time == 0.0, "First key of stations has to be at nought."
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
      stoops: [
        between(a.stoops[Dancer.Lead], z.stoops[Dancer.Lead], share),
        between(a.stoops[Dancer.Follow], z.stoops[Dancer.Follow], share),
      ],
      waists: [
        between(a.waists[Dancer.Lead], z.waists[Dancer.Lead]),
        between(a.waists[Dancer.Follow], z.waists[Dancer.Follow]),
      ],
    )


func isInOrder[T](stops: seq[T]): bool =
  ## Say whether there is stop, and each comes no earlier than one before it.
  result = stops.len > 0
  for k in 1..<stops.len:
    if stops[k].time < stops[k-1].time: return false


func isWhole*(score: Score): bool =
  ## Say whether score can be played: stops in order, and each hand in one hold at time.
  ##   Two joined hands are one point, so hand in two holds would stand in two places.
  ##   No hand rests on its own arm, and joined hands are kept off trunk alone.
  ##   Leg is told by thigh and shin both or by neither, since one alone hangs off nothing.
  if score.stations.len == 0: return false
  for rested in score.resteds:
    if not rested.stops.isInOrder: return false
    for (_, place) in rested.stops:
      let is_self = place.is_own and place.limb.isSome and place.limb.get.side == rested.arm.side
      if is_self: return false
  for seated in score.seateds:
    if not seated.stops.isInOrder: return false
    for stop in seated.stops:
      if stop.place.limb.isSome or stop.place.is_own: return false
  for met in score.mets:
    if not met.stops.isInOrder: return false
  for kept in score.kepts:
    if not kept.stops.isInOrder: return false
  for pointed in score.pointeds:
    if not pointed.stops.isInOrder: return false
  var sides: array[Dancer, array[Bone, set[Side]]]
  for striding in score.stridings:
    if not striding.stops.isInOrder: return false
    sides[striding.who][striding.bone].incl striding.side
  for of_bone in sides:
    if of_bone[Bone.Thigh] != of_bone[Bone.Shin]: return false
  for leaned in score.leaneds:
    if leaned.time_to <= leaned.time_from: return false
  for i, a in score.helds:
    if a.time_to <= a.time_from: return false
    for z in score.helds[i+1..^1]:
      let is_shared = a.link == z.link or a.hand == z.hand
      if is_shared and a.time_from < z.time_to and z.time_from < a.time_to: return false
  true


func grasp*(held: Held, time: float): Grasp =
  ## Read how two hands hold at one time.
  for palm in held.palms:
    if time in palm: return Grasp.Palm


func held(score: Score, link: Side, time: float): Option[Side] =
  ## Read which hand of follow this hand of lead holds at one time.
  for held in score.helds:
    if held.link == link and time >= held.time_from and time < held.time_to: return some(held.hand)


func contact*(
  score: Score, time: float
): tuple[contact: Contact, meeting: array[Side, float], landing: array[Arm, float]] =
  ## Read what every hand does at one time, and how near those about to meet or land are to it.
  ##   Nearness goes from nought, `REACH_BY` before, to one.
  ##     Of two holds or two landings, nearer one counts.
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
      result.meeting[held.link] = near
    elif after >= 0.0 and after <= fars[held.link]:
      fars[held.link] = after
      result.contact.parted[held.link] = some(held.hand)
  for rested in score.resteds:
    let before = rested.stops[0].time - time
    if before <= 0.0 and time < rested.stops[^1].time:
      result.contact.rests[rested.arm] = some(rested.at(time))
    elif before > 0.0 and before <= REACH_BY:
      let near = 1.0 - before / REACH_BY
      if near < result.landing[rested.arm]: continue
      result.contact.lands[rested.arm] = some(rested.at(time))
      result.landing[rested.arm] = near
    elif time - rested.stops[^1].time in 0.0..PART_BY and
        result.contact.lands[rested.arm].isNone:
      # Hand that just left skin may still be as near to it, and nothing draws it there.
      result.contact.lands[rested.arm] = some(rested.at(rested.stops[^1].time))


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
  let
    span = min(LIFT_BY, after.get.time - before.get.time)
    share = clamp(1.0 - (after.get.time - time) / span, 0.0, 1.0)
  some(before.get.height * (1.0 - share) + after.get.height * share)


func isHigh(score: Score, link: Side, time: float): bool =
  ## Say whether connection is held high about now, so that it clears heads.
  for lift in score.lifts:
    if lift.link == link and lift.height >= HIGH_FROM and
        abs(lift.time - time) <= HIGH_BY: return true
  score.lift(link, time).get(0.0) >= HIGH_FROM


func isLed*(score: Score, first, last: int): bool =
  ## Say whether score takes every arm itself, all through these moments.
  for arm in Arm:
    var is_led = false
    for kept in score.kepts:
      if kept.arm == arm and kept.stops[0].time <= float(first) / score.rate and
          kept.stops[^1].time >= float(last) / score.rate: is_led = true
    if not is_led: return false
  true


func drawn(near, led: float): float =
  ## Weigh how firmly hand is drawn to where it meets or lands, as nearness and score have it.
  ##   Rejected: draw hand that score leads as early as any.  It then never goes where score says.
  let
    reach = REACH_BY * (1.0 - led) + REACH_LED * led
    late = max(0.0, 1.0 - (1.0 - near) * REACH_BY / reach)
  MEETING_FIRM * late * late * late


func guide*(score: Score, i: int): tuple[guide: Guide, contact: Contact] =
  ## Lay out what is asked at one moment of score.
  ##   Kept whole past sixty lines: it fills one guide, field by field, from one station.
  let
    time = float(i) / score.rate
    station = score.stations[i]
    (contact, meeting, landing) = score.contact(time)
  result.contact = contact
  result.guide = Guide(
    turned: station.turned,
    stoops: station.stoops,
    waists: station.waists,
    firm_waist: if score.isLed(i, i): FIRM_WAIST_LED else: FIRM_WAIST,
    apart: station.apart,
    is_placed: true,
  )
  for pointed in score.pointeds:
    result.guide.stoops[pointed.arm.dancer].palms[pointed.arm.side] = pointed.stops.at(time)
  for striding in score.stridings:
    result.guide.stoops[striding.who].legs[striding.side][striding.bone] = striding.stops.at(time)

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
      result.guide.told[arm] = max(result.guide.told[arm], share)

  # Draw hands to where they next meet or land, as late as score leads them there.
  #   Hand that is held as it rests stays drawn there, since hold and not rest ends it.
  for arm in Arm:
    let is_laid = contact.rests[arm].isSome and contact.hold.link(arm).isSome
    result.guide.landing[arm] = if is_laid: FIRM_LAID else: drawn(landing[arm], led[arm])
  for leaned in score.leaneds:
    let share = smooth((time - leaned.time_from) / LEAN_BY + 1.0) *
      smooth((leaned.time_to - time) / LEAN_BY + 1.0)
    result.guide.leaning[leaned.arm][leaned.part] =
      max(result.guide.leaning[leaned.arm][leaned.part], FIRM_LEANED * share)
  for link in Side:
    if contact.meets[link].isNone: continue
    let led_most =
      max(led[arm(Dancer.Lead, link)], led[arm(Dancer.Follow, contact.meets[link].get)])
    result.guide.meeting[link] = drawn(meeting[link], led_most)

  # Say how deep each hand holds.
  for arm in Arm:
    result.guide.depth[arm] = if contact.rests[arm].isSome: DEPTH_LAID else: DEPTH
  for held in score.helds:
    if time < held.time_from or time >= held.time_to: continue
    for arm in [arm(Dancer.Lead, held.link), arm(Dancer.Follow, held.hand)]:
      result.guide.depth[arm] = DEPTHS[held.grasp(time)]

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
      size = score.stature[turner]
      crown = station.chest(turner, size).toRoom((0.0, 0.0, CREST), size)
      near = (if is_follow: -0.1 else: 0.1) * station.apart
      crest = crown.z
      lift = score.lift(link, time).get(1.15)
      is_high = score.isHigh(link, time)
      middle = 0.53 * station.apart
    result.guide.pull_up[link] = PULL_LIFT
    if is_high:
      result.guide.seat[link] = (
        aside * (1.0 - over) + crown.x * over,
        middle * (1.0 - over) + (crown.y + near) * over,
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

    # Keep joined hands against body where score has them there.
    for seated in score.seateds:
      if seated.link != link: continue
      let share = smooth((time - seated.stops[0].time) / SEAT_BY + 1.0) *
        smooth((seated.stops[^1].time - time) / SEAT_BY + 1.0)
      if share == 0.0: continue
      result.guide.seat[link] =
        result.guide.seat[link] * (1.0 - share) + seated.at(score, station, time) * share
      result.guide.floor[link] = 0.3 * share + result.guide.floor[link] * (1.0 - share)
      result.guide.pull[link] = result.guide.pull[link] * (1.0 - share) + FIRM_SEAT * share
      result.guide.pull_up[link] = result.guide.pull_up[link] * (1.0 - share) + FIRM_SEAT * share

    # Keep joined hands where score has them meet, for wrists alone leave open how hands lie.
    for met in score.mets:
      if met.link != link or time < met.stops[0].time or time > met.stops[^1].time: continue
      result.guide.seat[link] = met.at(time)
      result.guide.floor[link] = 0.3
      result.guide.pull[link] = FIRM_MET
      result.guide.pull_up[link] = FIRM_MET


func laid*(score: Score, i: int): Pose =
  ## Lay couple where score has them at one moment: each arm on its way, and grips between hands.
  ##   Grip goes where score has hands meet, if it says.
  let
    time = float(i) / score.rate
    station = score.stations[i]
  result[APART] = station.apart
  for who in Dancer: result[who.waist] = station.waists[who]
  var tips: array[Arm, Vector]
  for kept in score.kepts:
    if time < kept.stops[0].time or time > kept.stops[^1].time: continue
    let
      (arm, carry) = (kept.arm, kept.at(time))
      size = score.stature[arm.dancer]
      chest = result.chest(arm.dancer, station.turned, station.stoops, size)
    func toRoom(place: Vector): Vector =
      ## Read place off shoulder in room.
      (chest.right * (place.x * arm.hand) + chest.fore * place.y + chest.up * place.z) * size

    # Find shoulder first, since it rides with elbow that is told from it.
    let
      rest = chest.toRoom((OUT_SHOULDER * arm.hand, 0.0, UP_SHOULDER), size)
      ridden = carry.elbow.toRoom + chest.up * (UPPER * size)
      shoulder = rest + ridden * (SHARE_GIRDLE / (1.0 - SHARE_GIRDLE))
      (elbow, wrist) = (shoulder + carry.elbow.toRoom, shoulder + carry.wrist.toRoom)
    result.setPoint(arm.elbow, elbow)
    result.setPoint(arm.wrist, wrist)
    tips[arm] = wrist + (wrist - elbow).unit.get((0.0, 0.0, -1.0)) * (DEPTH * size)
  for link in Side:
    let
      lead = arm(Dancer.Lead, link)
      hand = score.held(link, time)
    var at =
      if hand.isNone: tips[lead] else: (tips[lead] + tips[arm(Dancer.Follow, hand.get)]) * 0.5
    for met in score.mets:
      if met.link == link and time >= met.stops[0].time and time <= met.stops[^1].time:
        at = met.at(time)
    result.setPoint(link.grip, at)
