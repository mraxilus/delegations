## Start tally in guarded page, whose clock stands still, and count reads of that clock.
##   Program raises where start searches for step that nobody finds, so guard then gives no counts.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/options

import ../../src/tallier
import ../../src/tallier/probes


type Stage {.pure.} = enum Only
  ## Define stage of tally.


const
  READS_MOST = 1_000  ## Bound reads of clock in one start, as `curator/teacher` asked for (#2254).
  STARTS = 4  ## Count starts, with times alone and with counts by turns.

var TALLY: Tally[Stage]  ## Hold tally of page; global, as importer holds its own.


proc countReads() {.importjs: """
(() => {
  const { now } = Performance.prototype;
  globalThis.READS = 0;
  Performance.prototype.now = function () { globalThis.READS += 1; return now.call(this); };
})()""".}
  ## Count each read of clock from now on.


proc takeReads(): int {.importjs: "((reads) => { globalThis.READS = 0; return reads; })(READS@)".}
  ## Give reads of clock since last call.


proc startTally(is_counting: bool) {.apart.} =
  ## Start tally and open its first frame, as press that opens panel does.
  TALLY.start(is_counting = is_counting)
  TALLY.frame


proc main() =
  ## Start tally for first time, then again, as page that clears its figures does.
  countReads()
  for number in 1..STARTS:
    startTally(is_counting = number mod 2 == 0)
    let reads = takeReads()
    doAssert reads in 1..<READS_MOST,
      "Start must read clock that guard holds few times; got `" & $reads & "`."
    doAssert TALLY.instrument.ms_step.isNone and TALLY.instrument.ms_stage.isNone
    TALLY.stop


main()
