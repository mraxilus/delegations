## Read clock of processor, so each time is given at one clock whatever clock ran it.
##   Clock follows code. On host that timed baselines, transform of P13 at rga4d runs at 3.58 GHz,
##     and transform of library at 3.88. Heavy loop lowers clock about 66 µs after it starts, and
##     clock stays low to end of window of 4.2 ms (medians, 2027-01-01).
##     So light loop right after heavy one runs at clock of heavy one. Where build moves that end,
##       other loop reads as change of 8%.
##     Host moves clock of whole runs too, from 3.88 to 4.08 GHz.
##   Two rules keep both out of time of loop:
##     - Core rests before each measurand, until clock is back (`restClock`).
##     - Each round counts cycles, and its time is that count at `CLOCK_TIMES`.
##   Most loops take same cycles at every clock, and few do not (2027-01-01).
##     At rga4d and cga5d, 41 loops met two clocks over 300 runs. In cycles, 31 of them moved by 2%
##       or less, and 1 did in wall time. Worst read ×0.89 at slower clock, and why is not known.
##     So evaluation compares runs at one clock alone, where enough are (`evaluations.nim`).
##   Clock is read by chain of multiplies. Each waits for one before it, so chain of known length
##     takes known count of cycles, and its time gives clock.
##     Plain Nim reads same clock as same chain in assembly, within 0.1% (2027-01-01).
##     Rejected: counter of cycles of processor, since cloud host gives its guests none.
##
##   Cost: time here is not wall time. So code that lowers its own clock reads faster here than it
##     runs. Record keeps clock it read, so reader can turn one to other.
##   Cost: work that waits for memory past core's own caches takes fewer cycles at slower clock.
##     So its time here would read too short. Pools fit in second cache (`kinds.nim`).
##   Cost: multiply that took other than three cycles would scale each clock by same factor.
##     So ratio of two times holds on every processor, and time itself on those of three cycles.

{.experimental: "strictFuncs".}

import std/[monotimes, times]

from ./report import median


const  # Fix clock of every time, and length of chain that reads clock.
  CLOCK_TIMES* = 4.0
    ## Give clock every time is stated at, in cycles per nanosecond, i.e. 4 GHz.
    ##   Reader then turns time into cycles in head, since 1 ns is 4 cycles.
    ##     Host of baselines runs from 3.5 to 4.1 GHz, so time stays near wall time there.
  STEPS_CHAIN = 4_000
    ## Count multiplies of chain: 12 000 cycles, i.e. 3 µs.
    ##   Reading clock twice adds about 20 ns, so chain reads 0.5% low, and 1 000 steps 2%
    ##     (2027-01-01). Each reading is low alike, so no ratio moves.
  CYCLES_MULTIPLY = 3
    ## Count cycles that multiply of 64-bit integers keeps next one waiting, on x86-64.
  (READINGS_LEAST, READINGS_MOST) = (100, 1_700)
    ## Count readings of clock that rest takes at least and at most, i.e. 0.3 and 5 ms at 4 GHz.
    ##   Loop that lowers clock does so within 0.11 ms in 90% of trials. So 0.3 ms of high clock
    ##     shows that loop before lowered none.
    ##   Low clock lasts 4.2 ms at most, so 5 ms outlasts it.
  CLOCK_APART* = 0.02
    ## Bound share by which clocks of two readings differ and still read as one clock.
    ##   Clock steps by 0.1 GHz or more, i.e. by 2.5% or more, and reading of one clock
    ##     moves by 0.3% (2027-01-01).


var  # Hold last product of chain and clock of rested core, mutable since each reading moves them.
  CHAIN: uint64  ## Hold last product, so compiler can neither drop chain nor work it out.
  CLOCK_RESTED = Inf  ## Hold clock that rested core read last; no reading reaches it at start.


func nsSteady*(ns, clock: float): float {.inline.} = ns * clock / CLOCK_TIMES
  ## State time that ran at clock as time of same cycles at `CLOCK_TIMES`.


func roundsSteady*[N: static int](
  ns: array[N, float], readings: array[N + 1, float]
): tuple[ns, clocks: array[N, float]] =
  ## State time of each round at `CLOCK_TIMES`, and give clock it ran at.
  ##   Clock is read before first round and after each one, and higher of readings beside round
  ##     stands. Interrupt makes reading low and never high. Low clock would make its round read
  ##     short, as minimum over rounds keeps.
  for r in 0..<N:
    result.clocks[r] = max(readings[r], readings[r+1])
    result.ns[r] = ns[r].nsSteady(result.clocks[r])


proc readClock*(): float =
  ## Read clock of core this runs on, in cycles per nanosecond.
  ##   Interrupt lengthens chain and never shortens it, so reading errs low alone.
  var product = CHAIN or 3  # Odd, so no product falls to zero.
  let started = getMonoTime()
  for _ in 1..STEPS_CHAIN: product = product * product
  CHAIN = product
  float(STEPS_CHAIN * CYCLES_MULTIPLY) / float((getMonoTime() - started).inNanoseconds)


proc rest(read: proc (): float, clock_rested: var float): int =
  ## Read clock until it stands at clock of rested core, and count readings.
  ##   One low reading alone is interrupt, and two in row are low clock.
  ##   Where limit comes first, core has rested all that it needs. So clock of its last readings is
  ##     clock that next rest waits for. First rest finds clock of host so.
  ##   Else that clock only rises. So burst of host that outlasts limit lowers it for one rest, and
  ##     not for all that follow.
  var
    count_high, count_low = 0
    readings: array[READINGS_LEAST, float]  # Last ones, as ring.
  while result < READINGS_MOST and count_high < READINGS_LEAST:
    let reading = read()
    readings[result mod READINGS_LEAST] = reading
    inc result
    count_low = if reading < clock_rested * (1.0 - CLOCK_APART): count_low + 1 else: 0
    count_high = if count_low > 1: 0 else: count_high + 1
  clock_rested =
    if count_high < READINGS_LEAST: readings.median
    else: max(clock_rested, readings.median)


proc restClock*() = discard rest(readClock, CLOCK_RESTED)
  ## Run light code alone until clock that loop before lowered is back.
