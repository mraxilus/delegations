## Read clock that every figure of time comes from, its smallest step, and clock of processor.
##   Page reads `performance.now`, and compiled program reads monotonic clock of system.
##   Step matters since figure under one step reads 0, as 15 of 16 rows of one panel did in
##       Firefox, whose clock steps 1 ms (#724).
##   Clock of processor runs while any thread of program works, once for each that does.
##     So it tells work from wait, and one thread from many: curator/knoller asked for it (#1698).
##     Rejected: `cpuTime` of `std/times`, which reads thread that asks alone.
##     Cost: kernel sums threads at each read, so one took 0.16 us, against 0.02 us of clock.
##     Linux alone gives it here, since page has no such clock, and nobody ran other systems.
##   Suites move clock by hand under `-d:tallier.is_clock_simulated=true` (IX.12).
##     So law of times holds on slow machine too, and no suite waits.

{.experimental: "strictFuncs".}

import std/options


const  #  Choose clock, and bound reads that search for its step.
  IS_CLOCK_SIMULATED* {.define: "tallier.is_clock_simulated".} = false
    ## Say whether suite moves clock, in place of real one.
  READS_STEP = 200_000
    ## Bound reads that search for step, since stopped clock of driven page never moves.
  STEPS_READ = 4
    ## Count steps read, of which smallest one stands.
    ##   Step reads too long where system takes program off its processor, which four in row hardly
    ##       meet. More of them would hold start longer, as each takes 1 ms in Firefox.
  HAS_PROCESSOR* = defined(linux) and not defined(js)
    ## Say whether target gives time of processor.


when IS_CLOCK_SIMULATED:
  var  #  Hold times of simulated clocks, which suite moves; mutable and global since clocks are.
    MS_SIMULATED* = 0.0
    MS_PROCESSOR_SIMULATED* = 0.0

  proc nowMilliseconds*(): float = MS_SIMULATED
    ## Read clock that suite moves.


  proc nowProcessor*(): float = MS_PROCESSOR_SIMULATED
    ## Read clock of processor that suite moves.
elif defined(js):
  proc nowMilliseconds*(): float {.importjs: "performance.now()", sideEffect.}
    ## Read monotonic clock of page.


  proc isHeld(): bool {.importjs: "(typeof tallierPass === 'function')", sideEffect.}
    ## Tell whether guard holds clock of page, and moves it by that routine alone (`browsers.nim`).
else:
  import std/monotimes

  proc nowMilliseconds*(): float = float(getMonoTime().ticks) / 1_000_000.0
    ## Read monotonic clock of process.


  when HAS_PROCESSOR:
    import std/posix

    proc nowProcessor*(): float =
      ## Read time that processor spent on each thread of program, those that ended too.
      ##   Program that this one started has clock of its own, so wait for it reads as wait.
      var time {.noinit.}: Timespec
      discard clock_gettime(CLOCK_PROCESS_CPUTIME_ID, time)
      float(time.tv_sec) * 1000.0 + float(time.tv_nsec) / 1_000_000.0


proc readStep*(): Option[float] =
  ## Read smallest step that clock takes, none where it never moved.
  ##   Costs few steps of clock, i.e. 4 ms where it steps 1 ms, so start reads it once alone.
  ##   Clock that guard holds never moves, so no read looks for its step there (#2254).
  when defined(js) and not IS_CLOCK_SIMULATED:
    if isHeld(): return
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
