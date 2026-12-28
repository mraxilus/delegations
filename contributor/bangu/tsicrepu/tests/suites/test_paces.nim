## Hold that page takes pace that its machine keeps up with, and jumps between none.
##   Time comes from suite, so no clock is read (IX.12).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, unittest]

import ../../app/page/paces
import ../../src/tsicrepu


const  #  Fix machines that laws are held over.
  SEED = 2057  ## Fix seed of times.
  MILLISECONDS_MOST = 2_000  ## Fix slowest machine, whose window lasts four times its speech.
  WINDOWS = 1_000  ## Count windows of each machine, i.e. 8 min of speech at quick pace.
  SHARE_VARIED = 0.14  ## Fix how much time of window varies around that of its machine.
  CHANGES_LOADED = 27
    ## Fix changes in those windows of machine that quick pace itself makes slow.
    ##   Its 14 falls take 3 windows each, and its 13 ways back 6, 12, 24, 48 and then 96, so last
    ##       change comes at window 996. It would change 333 times if each way back took 3.


func pace(pacer: Pacer): Pace = pacer.pace(0)
  ## Give pace that machine keeps up with, i.e. that of speech of which none waits.



suite "Internal: Paces":
  test "Machine whose speed stays changes pace once at most, though its times vary":
    var random = initRand(SEED)
    for middle in 1..MILLISECONDS_MOST:
      var
        pacer = initPacer(float(middle))
        changes = 0
      for _ in 1..WINDOWS:
        let before = pacer.pace
        pacer.weigh(float(middle) * random.rand(1 - SHARE_VARIED .. 1 + SHARE_VARIED))
        if pacer.pace != before: inc changes
      checkpoint $middle
      check changes <= 1
      if float(middle) * (1 + SHARE_VARIED) <= MILLISECONDS_QUICK: check pacer.pace == Pace.Quick
      if float(middle) * (1 - SHARE_VARIED) > MILLISECONDS_STEADY: check pacer.pace == Pace.Steady


  test "Machine that looked slow at first goes to quick pace, and back once it gets slow":
    var pacer = initPacer(MILLISECONDS_QUICK + 1)
    check pacer.pace == Pace.Steady
    for falls in 0 .. FALLS_MOST + 2:
      for (milliseconds, pace, windows) in [
        (MILLISECONDS_QUICK, Pace.Quick, WINDOWS_CHANGE shl min(falls, FALLS_MOST)),
        (MILLISECONDS_STEADY + 1, Pace.Steady, WINDOWS_CHANGE),
      ]:
        for _ in 1..<windows:
          pacer.weigh milliseconds
          check pacer.pace != pace
        pacer.weigh milliseconds
        check pacer.pace == pace


  test "Machine that quick pace itself makes slow rests at steady one":
    var
      pacer = initPacer(MILLISECONDS_QUICK)
      changes = 0
    for _ in 1..WINDOWS:
      let before = pacer.pace
      pacer.weigh(if before == Pace.Quick: MILLISECONDS_STEADY + 1 else: MILLISECONDS_QUICK)
      if pacer.pace != before: inc changes
    check changes == CHANGES_LOADED


  test "Windows that wait for other work move nothing while other ones stand between them":
    for (start, other) in {
      MILLISECONDS_QUICK: 10 * MILLISECONDS_STEADY, 10 * MILLISECONDS_STEADY: MILLISECONDS_QUICK,
    }:
      var pacer = initPacer(start)
      let pace = pacer.pace
      for window in 1..WINDOWS:
        pacer.weigh(if window mod WINDOWS_CHANGE == 0: start else: other)
        check pacer.pace == pace


  test "Speech that waited takes steady pace on each machine until it caught up":
    for milliseconds in [MILLISECONDS_QUICK, MILLISECONDS_STEADY]:
      let pacer = initPacer(milliseconds)
      check pacer.pace(SECONDS_BEHIND) == pacer.pace
      check pacer.pace(SECONDS_BEHIND + 0.01) == Pace.Steady
