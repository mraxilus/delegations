## Read clock of processor, so each time is given at one clock whatever clock ran it.
##   Cloud host steps clock of its cores as it likes, e.g. from 3.88 to 3.58 GHz on host that timed
##     baselines (2027-01-01). Step that falls between two builds reads as change of 8%.
##     So each round counts cycles, and its time is that count at `CLOCK_TIMES`.
##   Most loops take same cycles at every clock, and few do not (2027-01-01).
##     At rga4d and cga5d, 41 loops met two clocks over 300 runs. In cycles, 31 of them moved by 2%
##       or less, and 1 did in wall time. Worst read ×0.89 at slower clock, and why is not known.
##     So evaluation compares runs at one clock alone, where enough are (`evaluations.nim`).
##   Clock is read by chain of multiplies. Each waits for one before it, so chain of known length
##     takes known count of cycles, and its time gives clock.
##     Plain Nim reads same clock as same chain in assembly, within 0.1% (2027-01-01).
##     Rejected: counter of cycles of processor, since cloud host gives its guests none.
##
##   Cost: time here is not wall time. Record keeps clock it read, so reader can turn one to other.
##   Cost: work that waits for memory past core's own caches takes fewer cycles at slower clock.
##     So its time here would read too short. Pools fit in second cache (`kinds.nim`).
##   Cost: multiply that took other than three cycles would scale each clock by same factor.
##     So ratio of two times holds on every processor, and time itself on those of three cycles.

{.experimental: "strictFuncs".}

import std/[monotimes, times]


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


var CHAIN: uint64
  ## Hold last product of chain, mutable so compiler can neither drop chain nor work it out.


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
