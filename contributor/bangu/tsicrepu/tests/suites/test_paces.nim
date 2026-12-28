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



suite "Internal: Paces":
  test "Machine of one speed takes one pace, and keeps it though its times vary":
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


  test "Machine whose first window was slow goes to quick pace, and back once it gets slow":
    var pacer = initPacer(MILLISECONDS_QUICK + 1)
    check pacer.pace == Pace.Steady
    for (milliseconds, pace) in {
      MILLISECONDS_QUICK: Pace.Quick, MILLISECONDS_STEADY + 1: Pace.Steady,
      MILLISECONDS_QUICK: Pace.Quick,
    }:
      for _ in 1..<WINDOWS_CHANGE:
        pacer.weigh milliseconds
        check pacer.pace != pace
      pacer.weigh milliseconds
      check pacer.pace == pace


  test "Windows that wait for other work move nothing while other ones stand between them":
    for (start, other) in {
      MILLISECONDS_QUICK: 10 * MILLISECONDS_STEADY, 10 * MILLISECONDS_STEADY: MILLISECONDS_QUICK,
    }:
      var pacer = initPacer(start)
      let pace = pacer.pace
      for window in 1..WINDOWS:
        pacer.weigh(if window mod WINDOWS_CHANGE == 0: start else: other)
        check pacer.pace == pace
