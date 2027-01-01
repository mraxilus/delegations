## Say how chips of phone carry it from one moment to next, by its turn and its pull alone.
##
##   |---------|--------------------------------------------------------------------------|
##   | Code    | Meaning                                                                  |
##   |---------|--------------------------------------------------------------------------|
##   | Felt    | turn and pull of phone at even steps, so moments are found by counting   |
##   | Carry   | how phone turned, sped up and went between two moments, in its own axes  |
##   | carry   | carry between two moments, less what chips add of their own              |
##   | slopes  | how carry moves with what chips add, so solver need not add up again     |
##   |---------|--------------------------------------------------------------------------|
##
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

  Carry* = object  ## Define how phone moved between two moments, in axes that it had at first.
    axes*: Axes
    speed*: Vector  ## Hold how much faster it got, weight and all.
    way*: Vector  ## Hold how far it went beside speed that it had, weight and all.

  Bias* = array[Instrument, Vector]  ## Define what each chip adds to what it reads.

  Slopes* = array[Instrument, array[3, Carry]]
    ## Define how carry moves with each axis of bias; `axes` holds turn in its first vector.

const
  STEP = 0.001  ## Read chips so many seconds apart: phone gives 500 readings in second at most.
  WAIT = 0.05  ## Keep silence of chip from so many seconds on: phone reads it every 0.01 at least.
  NUDGE = 1e-4  ## Move bias by so much to read slope.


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


func isEmpty*(felt: Felt): bool = felt.reads.len == 0
  ## Say whether phone felt nothing.

func span*(felt: Felt): Slice[float] = felt.start .. felt.start + float(felt.reads.high) * STEP
  ## Read moments between which phone felt something.


func silence*(felt: Felt, span: Slice[float]): float =
  ## Get longest time within span through which chip said nothing; nought where none was long.
  for wait in felt.waits: result = max(result, min(wait.b, span.b) - max(wait.a, span.a))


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
