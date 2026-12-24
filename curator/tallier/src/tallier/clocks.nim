## Read clock that every figure of time comes from, and smallest step it takes.
##   Page reads `performance.now`, and compiled program reads monotonic clock of system.
##   Step matters since figure under one step reads 0, as 15 of 16 rows of one panel did in
##       Firefox, whose clock steps 1 ms (#724).
##   Suites move clock by hand under `-d:tallier.is_clock_simulated=true` (IX.12).
##     So law of times holds on slow machine too, and no suite waits.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/options


const  #  Choose clock, and bound reads that search for its step.
  IS_CLOCK_SIMULATED* {.define: "tallier.is_clock_simulated".} = false
    ## Say whether suite moves clock, in place of real one.
  READS_STEP = 200_000
    ## Bound reads that search for step, since stopped clock of driven page never moves.
  STEPS_READ = 4  ## Count steps read, of which smallest one stands.


when IS_CLOCK_SIMULATED:
  var MS_SIMULATED* = 0.0
    ## Hold time of simulated clock, which suite moves; mutable and global since clock is one.

  proc nowMilliseconds*(): float = MS_SIMULATED
    ## Read clock that suite moves.
elif defined(js):
  proc nowMilliseconds*(): float {.importjs: "performance.now()", sideEffect.}
    ## Read monotonic clock of page.
else:
  import std/monotimes

  proc nowMilliseconds*(): float = float(getMonoTime().ticks) / 1_000_000.0
    ## Read monotonic clock of process.


proc readStep*(): Option[float] =
  ## Read smallest step that clock takes, none where it never moved.
  ##   Costs few steps of clock, i.e. 4 ms where it steps 1 ms, so start reads it once alone.
  var
    last = nowMilliseconds()
    steps = 0
  for _ in 1..READS_STEP:
    let now = nowMilliseconds()
    if now == last: continue
    if result.isNone or now - last < result.get: result = some(now - last)
    last = now
    inc steps
    if steps == STEPS_READ: break
