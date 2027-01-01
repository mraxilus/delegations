## Say where phone was at any moment, between and round pictures that room was solved for.
##
##   |---------|--------------------------------------------------------------------------|
##   | Code    | Meaning                                                                  |
##   |---------|--------------------------------------------------------------------------|
##   | walked  | phone at each of given moments, or none where nothing tells              |
##   | drift   | how far chip alone may be off after so many seconds                      |
##   | unsure  | how far place may be off at moment, in metres: one spread                |
##   |---------|--------------------------------------------------------------------------|
##
##   Chip carries phone from solved moment to next one, and what it is off there is shared out.
##     Share is curve that begins and ends with no jolt, so speed stays whole as well.
##   Before first moment and after last one, and across long gap, chip alone carries phone.
##     It is left alone for `REACH` seconds at most, since it is metres off soon after.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./rooms

export rooms


const
  REACH* = 8.0  ## Let chip alone carry phone for so many seconds, and no longer.
  DRIFT = (share: 0.012, power: 1.85)
    ## Take chip alone as off by `share * seconds^power` metres at median.
    ##   Median of distance is 1.5 spreads of each axis, so what counts it as one spread of axis
    ##       errs to unsure side.
    ##   Measured 2026-12-31 on first real recording: 1 cm after 1 s, 24 after 4 s, 43 after 7 s.
  SURE = 0.01  ## Take place that film tells as off by so many metres.


func drift*(seconds: float): float = DRIFT.share * pow(max(seconds, 0.0), DRIFT.power)
  ## Say how far chip alone may be off after so many seconds, in metres.


func carried(moment: Moment; carry: Carry; at: float): Moment =
  ## Go on from moment as chip felt.
  let step = at - moment.at
  Moment(
    take: moment.take, at: at,
    place: moment.place + moment.speed * step + DOWN * (0.5 * step * step) +
      moment.axes.outward(carry.way),
    speed: moment.speed + DOWN * step + moment.axes.outward(carry.speed),
    axes: moment.axes * carry.axes)


func carriedBack(moment: Moment; carry: Carry; at: float): Moment =
  ## Go back from moment to earlier one, from which chip carried phone so.
  let
    step = moment.at - at
    axes = moment.axes * carry.axes.flipped
    speed = moment.speed - DOWN * step - axes.outward(carry.speed)
  Moment(
    take: moment.take, at: at, axes: axes, speed: speed,
    place: moment.place - speed * step - DOWN * (0.5 * step * step) - axes.outward(carry.way))


func walked*(room: Room; felt: Felt; ats: openArray[float]): seq[Option[Moment]] =
  ## Find phone at each moment; moments come in order.
  ##   Linear in time between first and last one, where moments lie near each other.
  let bias = room.bias
  var i = -1  # Hold solved moment that is last before this one.
  for at in ats:
    if at notin felt.span or room.moments.len == 0:
      result.add none(Moment)
      continue
    while i < room.moments.high and room.moments[i+1].at <= at: inc i
    if i < 0:
      let first = room.moments[0]
      result.add if first.at - at > REACH: none(Moment)
                 else: some(first.carriedBack(felt.carry(at, first.at, bias), at))
      continue
    let before = room.moments[i]
    if i == room.moments.high:
      result.add if at - before.at > REACH: none(Moment)
                 else: some(before.carried(felt.carry(before.at, at, bias), at))
      continue

    # Share out what chip is off at next moment.
    let
      after = room.moments[i+1]
      span = after.at - before.at
    if span > CARRIED_MOST:
      # No film says what chip is off by here, so nearer one carries phone for as long as it may.
      let (since, until) = (at - before.at, after.at - at)
      result.add if min(since, until) > REACH: none(Moment)
                 elif since <= until: some(before.carried(felt.carry(before.at, at, bias), at))
                 else: some(after.carriedBack(felt.carry(at, after.at, bias), at))
      continue
    let
      here = felt.carry(before.at, at, bias)
      whole = before.carried(felt.carry(before.at, after.at, bias), after.at)
      (off_place, off_speed) = (after.place - whole.place, after.speed - whole.speed)
      off_turn = (whole.axes.flipped * after.axes).toTurn
      u = (at - before.at) / span
    var moment = before.carried(here, at)
    moment.place = moment.place + off_place * (u * u * (3.0 - 2.0 * u)) +
      off_speed * (span * u * u * (u - 1.0))
    moment.speed = moment.speed + off_place * (6.0 * u * (1.0 - u) / span) +
      off_speed * (u * (3.0 * u - 2.0))
    moment.axes = moment.axes * toAxes(off_turn * u)
    result.add some(moment)


func unsure*(room: Room, at: float): float =
  ## Say how far place may be off at moment, off nearest moments that film tells on each side.
  ##   Both sides carry phone, so nearer one counts for more.
  ##   Moment that is loose tells nothing here, since chip alone carried its film there.
  var (before, after) = (Inf, Inf)
  for i, moment in room.moments:
    if i < room.loose.len and room.loose[i]: continue
    if moment.at <= at: before = min(before, at - moment.at)
    if moment.at >= at: after = min(after, moment.at - at)
  var known = 0.0
  for seconds in [before, after]:
    if seconds < Inf: known += 1.0 / max(drift(seconds) * drift(seconds), SURE * SURE)
  if known == 0.0: Inf else: sqrt(1.0 / known)
