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
##     Across gap, it carries phone from one side alone, so that side alone says how sure place is.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./rooms

export rooms


type Walk* = object  ## Define where phone was at one moment, and how far off that may be.
  phone*: Moment
  unsure*: float  ## Hold it in metres, as one spread; endless where no film tells place.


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


func isLoose(room: Room, i: int): bool = i < room.loose.len and room.loose[i]
  ## Say whether chip alone ties moment to rest; nobody said so of room that is not tied yet.


func waits(room: Room): tuple[since, until: seq[float]] =
  ## Say how long chip alone carries phone to each moment from last one that film tells, and from
  ##     next one back.
  ##   Nought where film tells moment itself, and endless where chip carries none into it.
  let count = room.moments.len
  (result.since, result.until) = (newSeq[float](count), newSeq[float](count))
  for i in 0..<count:
    if not room.isLoose(i): continue
    result.since[i] =
      if i > 0 and isCarried(room.moments[i-1], room.moments[i]):
        result.since[i-1] + room.moments[i].at - room.moments[i-1].at
      else: Inf
  for i in countdown(count - 1, 0):
    if not room.isLoose(i): continue
    result.until[i] =
      if i < count - 1 and isCarried(room.moments[i], room.moments[i+1]):
        result.until[i+1] + room.moments[i+1].at - room.moments[i].at
      else: Inf


func unsure(waits: varargs[float]): float =
  ## Say how far place may be off that chip carried for so long from each side.
  ##   Both sides carry phone, so nearer one counts for more.
  var known = 0.0
  for seconds in waits:
    if seconds < Inf: known += 1.0 / max(drift(seconds) * drift(seconds), SURE * SURE)
  if known == 0.0: Inf else: sqrt(1.0 / known)


func walked*(room: Room; felt: Felt; ats: openArray[float]): seq[Option[Walk]] =
  ## Find phone at each moment, and how far off it may be; moments come in order.
  ##   Linear in moments of room and of walk, and in time between those of room.
  let
    bias = room.bias
    waits = room.waits
  var i = -1  # Hold solved moment that is last before this one.
  for at in ats:
    result.add none(Walk)
    if at notin felt.span or room.moments.len == 0: continue
    while i < room.moments.high and room.moments[i+1].at <= at: inc i

    # Say how long chip carried phone from each side; neither side where room ends there.
    let
      (is_first, is_last) = (i < 0, i == room.moments.high)
      since = if is_first: Inf else: at - room.moments[i].at
      until = if is_last: Inf else: room.moments[i+1].at - at
      since_told = if is_first: Inf else: since + waits.since[i]
      until_told = if is_last: Inf else: until + waits.until[i+1]
    if is_first or is_last or not isCarried(room.moments[i], room.moments[i+1]):
      # Nothing says what chip is off by here, so side that film tells better carries phone alone.
      #   Film that is loose tells nothing, so it carries phone only where other side does not
      #       either, and place is endlessly unsure there.
      if since_told <= until_told and not is_first and since <= REACH:
        result[^1] = some(Walk(
          phone: room.moments[i].carried(felt.carry(room.moments[i].at, at, bias), at),
          unsure: unsure(since_told)))
      elif until_told <= since_told and not is_last and until <= REACH:
        result[^1] = some(Walk(
          phone: room.moments[i+1].carriedBack(felt.carry(at, room.moments[i+1].at, bias), at),
          unsure: unsure(until_told)))
      continue

    # Share out what chip is off at next moment.
    let
      (before, after) = (room.moments[i], room.moments[i+1])
      span = after.at - before.at
      whole = before.carried(felt.carry(before.at, after.at, bias), after.at)
      (off_place, off_speed) = (after.place - whole.place, after.speed - whole.speed)
      off_turn = (whole.axes.flipped * after.axes).toTurn
      u = since / span
    var phone = before.carried(felt.carry(before.at, at, bias), at)
    phone.place = phone.place + off_place * (u * u * (3.0 - 2.0 * u)) +
      off_speed * (span * u * u * (u - 1.0))
    phone.speed = phone.speed + off_place * (6.0 * u * (1.0 - u) / span) +
      off_speed * (u * (3.0 * u - 2.0))
    phone.axes = phone.axes * toAxes(off_turn * u)
    result[^1] = some(Walk(phone: phone, unsure: unsure(since_told, until_told)))
