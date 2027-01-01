## Say how chips of phone carry it from one moment to next, by its turn and its pull alone.
##
##   |---------|--------------------------------------------------------------------------|
##   | Code    | Meaning                                                                  |
##   |---------|--------------------------------------------------------------------------|
##   | Felt    | turn and pull of phone at even steps, so moments are found by counting   |
##   | Carry   | how phone turned, sped up and went between two moments, in its own axes  |
##   | carry   | carry between two moments, less what chips add of their own              |
##   | slopes  | how carry moves with what chips add, so solver need not add up again     |
##   | stirred | for how long phone did not lie still, within span                        |
##   |---------|--------------------------------------------------------------------------|
##
##   Phone that lies still turns by nought, so what its chip reads then is what chip adds.
##     That is taken off all readings, straight between such times (`addeds`, `lessen`).
##     Cost: phone that turns evenly for minutes, by less than `ADDED_MOST`, passes for one that
##         lies still, and its turn for what chip adds.
##     Chip reads same where phone slides evenly, so film alone tells that (`rooms.rests`).
##   Carry holds weight in it, since chip cannot tell weight from speed that changes.
##     It stands in axes that phone had at first moment, so nobody has to know those.
##     Room then takes it as it is: `place + speed * time + weight * time² / 2 + axes * way`.
##   Way drifts off fast: over first real recording, by 5 cm in 2 s and 24 cm in 4 s at median.
##     Measured 2026-12-31 against film, over spans within which film saw its room.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[axes, streams]
from ./lenses import median
from ./motions import Instrument

export axes, streams, motions.Instrument


type  #  Define what phone felt, and where that carries it.
  Felt* = object  ## Define what phone felt at even steps. Moments are seconds of session.
    start: float
    reads: seq[array[Instrument, Vector]]
    waits: seq[Slice[float]]  ## Hold each time through which chip said nothing for `WAIT` or more.
    calms: seq[bool]  ## Say of each `CALM` seconds whether phone lay still.

  Added = tuple[at: float, turn: Vector]
    ## Define what chip adds to turn, at so many seconds from its first reading.

  Carry* = object  ## Define how phone moved between two moments, in axes that it had at first.
    axes*: Axes
    speed*: Vector  ## Hold how much faster it got, weight and all.
    way*: Vector  ## Hold how far it went beside speed that it had, weight and all.
    is_resting*: bool
      ## Say whether phone rested all that while, and nothing showed where; `rooms.rests` says so.

  Bias* = array[Instrument, Vector]  ## Define what each chip adds to what it reads.

  Slopes* = array[Instrument, array[3, Carry]]
    ## Define how carry moves with each axis of bias; `axes` holds turn in its first vector.

const
  STEP = 0.001  ## Read chips so many seconds apart: phone gives 500 readings in second at most.
  WAIT = 0.05  ## Keep silence of chip from so many seconds on: phone reads it every 0.01 at least.
  NUDGE = 1e-4  ## Move bias by so much to read slope.
  CALM = 0.5
    ## Say for so many seconds at once whether phone lay still: hand sways on within as many.
  CALM_SWAY = (turn: 0.002, way: 0.003)
    ## Let phone that lies still sway by so many radians and metres, as on table beside dancers.
    ##   Picture of 960 points then moves by two of them, and hand sways by many times as much.
  ADDED_MOST = 0.05
    ## Let chip add so many radians per second: one that nobody set right adds some 0.02.
  CALM_TURN = 0.01
    ## Let turn of phone that lies still be so far from what chip adds then, in radians per second.
    ##   What it adds moves by tenth of that in minute, and phone on tripod turns by more.
  CALMS_LOT = 20  ## Learn what chip adds off so many such times, as mean of 10 s is sure to 1e-4.
  CALMS_LEAST = 4  ## Learn nothing where phone lay still through fewer of them: hand rests too.
  CALMS_NEAR = 6  ## Look so many of those lots to each side, so still minute outweighs slow turn.


func silence*(felt: Felt, span: Slice[float]): float =
  ## Get longest time within span through which chip said nothing; nought where none was long.
  for wait in felt.waits: result = max(result, min(wait.b, span.b) - max(wait.a, span.a))


func turnsSteady(felt: Felt): seq[Option[Vector]] =
  ## Read mean turn of each `CALM` seconds through which phone swayed little, and none of others.
  ##   Chip that fell silent says nothing of them. Linear in readings.
  let each = int(CALM / STEP)
  result.setLen felt.reads.len div each
  for k, mean in result.mpairs:
    let from_start = felt.start + float(k) * CALM
    if felt.silence(from_start .. from_start + CALM) > 0.0: continue
    var turn, pull, turned, speed, way: Vector
    for i in k * each ..< (k + 1) * each:
      turn = turn + felt.reads[i][Instrument.Turn] * (1.0 / float(each))
      pull = pull + felt.reads[i][Instrument.Pull] * (1.0 / float(each))
    var is_steady = norm(turn) < ADDED_MOST
    for i in k * each ..< (k + 1) * each:
      if not is_steady: break
      turned = turned + (felt.reads[i][Instrument.Turn] - turn) * STEP
      speed = speed + (felt.reads[i][Instrument.Pull] - pull) * STEP
      way = way + speed * STEP
      is_steady = norm(turned) < CALM_SWAY.turn and norm(way) < CALM_SWAY.way
    if is_steady: mean = some(turn)


func middle(turns: openArray[Option[Vector]]): Option[Vector] =
  ## Find middle of those turns that are there, along each axis; none where they are few.
  var parts: array[3, seq[float]]
  for turn in turns:
    if turn.isNone: continue
    for k, value in [turn.get.x, turn.get.y, turn.get.z]: parts[k].add value
  if parts[0].len >= CALMS_LEAST: some((parts[0].median, parts[1].median, parts[2].median))
  else: none(Vector)


func addeds(turns: openArray[Option[Vector]]; calms: var seq[bool]): seq[Added] =
  ## Say when phone lay still, and what its chip added then, lot by lot.
  ##   Phone that lies still turns by nought, so what its chip reads is what chip adds.
  calms = newSeq[bool](turns.len)
  const aside = CALMS_NEAR * CALMS_LOT
  for lot in 0..turns.high div CALMS_LOT:
    let
      own = lot * CALMS_LOT .. min((lot + 1) * CALMS_LOT, turns.len) - 1
      usual = turns[max(own.a - aside, 0)..min(own.b + aside, turns.high)].middle
    if usual.isNone: continue
    var
      count, at = 0.0
      sum: Vector
    for k in own:
      calms[k] = turns[k].isSome and norm(turns[k].get - usual.get) < CALM_TURN
      if not calms[k]: continue
      (count, at, sum) = (count + 1.0, at + (float(k) + 0.5) * CALM, sum + turns[k].get)
    if count >= float(CALMS_LEAST): result.add (at / count, sum * (1.0 / count))


func lessen(felt: var Felt, addeds: openArray[Added]) =
  ## Take what chip adds off each turn, straight between times at which that is known.
  if addeds.len == 0: return
  var next = 0
  for i, read in felt.reads.mpairs:
    let at = float(i) * STEP
    while next < addeds.high and addeds[next].at < at: inc next
    let
      (before, after) = (addeds[max(next - 1, 0)], addeds[next])
      share = if after.at == before.at: 1.0
              else: clamp((at - before.at) / (after.at - before.at), 0.0, 1.0)
    read[Instrument.Turn] =
      read[Instrument.Turn] - before.turn * (1.0 - share) - after.turn * share


func initFelt*(motion: Stream[Instrument, 3]): Felt =
  ## Read chips of phone at even steps, straight between readings; empty where either is silent.
  ##   Linear in readings.
  var
    ats: array[Instrument, seq[float]]
    values: array[Instrument, seq[Vector]]
  for i in 0..<motion.len:
    let sample = motion[i]
    for instrument in Instrument:
      if sample.row[instrument].isNone: continue
      let value = sample.row[instrument].get.value
      ats[instrument].add toSeconds(motion.clock.toSession(sample.at) - Instant(0))
      values[instrument].add (float(value[0]), float(value[1]), float(value[2]))
  var (first, last) = (-Inf, Inf)
  for instrument in Instrument:
    if ats[instrument].len < 2: return
    (first, last) = (max(first, ats[instrument][0]), min(last, ats[instrument][^1]))
  if last <= first: return

  # Keep each silence, since it is filled with straight line below.
  for instrument in Instrument:
    for i in 1..ats[instrument].high:
      let wait = ats[instrument][i-1]..ats[instrument][i]
      if wait.b - wait.a >= WAIT: result.waits.add wait

  # Walk both lists once, beside steps.
  result.start = first
  result.reads = newSeq[array[Instrument, Vector]](int((last - first) / STEP) + 1)
  for instrument in Instrument:
    var next = 1
    template at(i: int): float = ats[instrument][i]
      ## Read moment of reading.
    for k in 0..result.reads.high:
      let moment = first + float(k) * STEP
      while next < ats[instrument].high and at(next) < moment: inc next
      let share = clamp((moment - at(next - 1)) / (at(next) - at(next - 1)), 0.0, 1.0)
      result.reads[k][instrument] =
        values[instrument][next-1] * (1.0 - share) + values[instrument][next] * share
  result.lessen result.turnsSteady.addeds(result.calms)


func isEmpty*(felt: Felt): bool = felt.reads.len == 0
  ## Say whether phone felt nothing.

func span*(felt: Felt): Slice[float] = felt.start .. felt.start + float(felt.reads.high) * STEP
  ## Read moments between which phone felt something.


func stirred*(felt: Felt, span: Slice[float]): float =
  ## Get for how many seconds within span phone did not lie still, each `CALM` of them as whole.
  ##   Phone is taken to stir where nothing says that it did not.
  for k in int(floor((span.a - felt.start) / CALM))..int(floor((span.b - felt.start) / CALM)):
    if k in 0..felt.calms.high and felt.calms[k]: continue
    let first = felt.start + float(k) * CALM
    result += max(min(first + CALM, span.b) - max(first, span.a), 0.0)


func index(felt: Felt, at: float): int =
  ## Find step nearest to moment, or first or last one where phone felt nothing then.
  clamp(int(round((at - felt.start) / STEP)), 0, felt.reads.high)


func read*(felt: Felt, instrument: Instrument, at: float): Vector =
  ## Read what one chip felt at moment.
  felt.reads[felt.index(at)][instrument]


func carry*(felt: Felt; first, last: float; bias: Bias): Carry =
  ## Add up what chips felt from one moment to later one, less what they add of their own.
  ##   Linear in time between them.
  result.axes = AXES_ROOM
  for k in felt.index(first)..<felt.index(last):
    let push = result.axes.outward(felt.reads[k][Instrument.Pull] - bias[Instrument.Pull])
    result.way = result.way + result.speed * STEP + push * (0.5 * STEP * STEP)
    result.speed = result.speed + push * STEP
    result.axes =
      result.axes * toAxes((felt.reads[k][Instrument.Turn] - bias[Instrument.Turn]) * STEP)


func slopes*(felt: Felt; first, last: float; bias: Bias; carry: Carry): Slopes =
  ## Read how carry moves with bias, by nudging each axis of it.
  for instrument in Instrument:
    for axis in 0..2:
      var nudged = bias
      nudged[instrument] = nudged[instrument] + AXES_ROOM[axis] * NUDGE
      let other = felt.carry(first, last, nudged)
      result[instrument][axis] = Carry(
        axes: [(carry.axes.flipped * other.axes).toTurn * (1.0 / NUDGE), default(Vector),
          default(Vector)],
        speed: (other.speed - carry.speed) * (1.0 / NUDGE),
        way: (other.way - carry.way) * (1.0 / NUDGE))
