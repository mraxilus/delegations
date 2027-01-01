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
##     That is taken off all readings, straight between such times (`calmed`).
##     Cost: phone that turns evenly, by less than `CALM_TURN`, passes for one that lies still.
##   Carry holds weight in it, since chip cannot tell weight from speed that changes.
##     It stands in axes that phone had at first moment, so nobody has to know those.
##     Room then takes it as it is: `place + speed * time + weight * time² / 2 + axes * way`.
##   Way drifts off fast: over first real recording, by 5 cm in 2 s and 24 cm in 4 s at median.
##     Measured 2026-12-31 against film, over spans within which film saw its room.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[axes, streams]
from ./motions import Instrument

export axes, streams, motions.Instrument


type  #  Define what phone felt, and where that carries it.
  Felt* = object  ## Define what phone felt at even steps. Moments are seconds of session.
    start: float
    reads: seq[array[Instrument, Vector]]
    waits: seq[Slice[float]]  ## Hold each time through which chip said nothing for `WAIT` or more.
    calms: seq[bool]  ## Say of each `CALM` seconds whether phone lay still.

  Carry* = object  ## Define how phone moved between two moments, in axes that it had at first.
    axes*: Axes
    speed*: Vector  ## Hold how much faster it got, weight and all.
    way*: Vector  ## Hold how far it went beside speed that it had, weight and all.
    is_calm*: bool  ## Say whether phone lay still all that while.

  Bias* = array[Instrument, Vector]  ## Define what each chip adds to what it reads.

  Slopes* = array[Instrument, array[3, Carry]]
    ## Define how carry moves with each axis of bias; `axes` holds turn in its first vector.

const
  STEP = 0.001  ## Read chips so many seconds apart: phone gives 500 readings in second at most.
  WAIT = 0.05  ## Keep silence of chip from so many seconds on: phone reads it every 0.01 at least.
  NUDGE = 1e-4  ## Move bias by so much to read slope.
  CALM = 0.5  ## Say for so many seconds at once whether phone lay still.
  CALM_TURN = 0.01  ## Let chip of phone that lies still add so many radians per second.
  CALM_SWAY = (turn: 0.002, way: 0.003)
    ## Let phone that lies still sway by so many radians and metres, as on table beside dancers.
    ##   Picture of 960 points then moves by two of them, and hand sways by many times as much.
  CALMS_LEAST = 4  ## Learn what chip adds off so many such times in row, or more.
  CALMS_MOST = 20  ## Learn it anew after so many.


func calmed(felt: var Felt) =
  ## Say when phone lay still, and take off its turn what chip read then.
  ##   Linear in readings.
  let
    each = int(CALM / STEP)
    count = felt.reads.len div each
  var turns = newSeq[Vector](count)  # Hold mean turn of each time.
  for k in 0..<count:
    var pull, turned, speed, way: Vector
    for i in k * each ..< (k + 1) * each:
      turns[k] = turns[k] + felt.reads[i][Instrument.Turn] * (1.0 / float(each))
      pull = pull + felt.reads[i][Instrument.Pull] * (1.0 / float(each))
    var is_calm = norm(turns[k]) < CALM_TURN
    for i in k * each ..< (k + 1) * each:
      if not is_calm: break
      turned = turned + (felt.reads[i][Instrument.Turn] - turns[k]) * STEP
      speed = speed + (felt.reads[i][Instrument.Pull] - pull) * STEP
      way = way + speed * STEP
      is_calm = norm(turned) < CALM_SWAY.turn and norm(way) < CALM_SWAY.way
    felt.calms.add is_calm

  # Learn what chip adds from each run of them, piece by piece.
  var
    knots: seq[tuple[at: int, adds: Vector]]  # Hold place among readings.
    first = 0
  for k in 0..count:
    if k < count and felt.calms[k] and k - first < CALMS_MOST: continue
    if k - first >= CALMS_LEAST:
      var mean: Vector
      for i in first..<k: mean = mean + turns[i] * (1.0 / float(k - first))
      knots.add ((first + k) * each div 2, mean)
    first = if k < count and felt.calms[k]: k else: k + 1
  if knots.len == 0: return

  # Take it off all readings, straight between those.
  var next = 0
  for i, read in felt.reads.mpairs:
    while next < knots.high and knots[next].at < i: inc next
    let
      (before, after) = (knots[max(next - 1, 0)], knots[next])
      share = if after.at == before.at: 1.0
              else: clamp(float(i - before.at) / float(after.at - before.at), 0.0, 1.0)
    read[Instrument.Turn] =
      read[Instrument.Turn] - before.adds * (1.0 - share) - after.adds * share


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
  result.calmed


func isEmpty*(felt: Felt): bool = felt.reads.len == 0
  ## Say whether phone felt nothing.

func span*(felt: Felt): Slice[float] = felt.start .. felt.start + float(felt.reads.high) * STEP
  ## Read moments between which phone felt something.


func silence*(felt: Felt, span: Slice[float]): float =
  ## Get longest time within span through which chip said nothing; nought where none was long.
  for wait in felt.waits: result = max(result, min(wait.b, span.b) - max(wait.a, span.a))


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
  result.is_calm = felt.stirred(first..last) == 0.0  # Exact: each time adds nought.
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
