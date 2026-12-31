## Hold how part scrolls under finger, as page of Chromium 159 does on Linux.
##   Playwright sent touches with these times and places to page of 800 by 900 pixels, 2026-12-31.
##     Each run was sent three times, and part ended within one pixel of same place each time.
##   Not covered yet: frames between, wheel and keys, and run that starts before last one ended.

{.experimental: "strictFuncs".}

import std/[strformat, unittest]

import ../../src/glazier/scrolls


const  #  Hold what finger did in each run, and how far part had gone at its end.
  SECONDS_MOVE = 0.016  ## Send place of finger this often.
  TOP = 30_000.0  ## Let part stand here first, far from both ends.
  HEIGHT = 900.0  ## Give window height of page.
  RUNS = [
    (speed: 300.0, count: 14, rest: 0.004, way: 71.5),
    (speed: 1000.0, count: 12, rest: 0.004, way: 374.0),
    (speed: 3000.0, count: 8, rest: 0.004, way: 2093.5),
    (speed: 9000.0, count: 5, rest: 0.004, way: 3477.0),
    (speed: -1500.0, count: 10, rest: 0.004, way: -662.0),
    (speed: 1500.0, count: 8, rest: 0.120, way: 189.0),
    (speed: 1500.0, count: 8, rest: 0.060, way: 614.0),
    (speed: 60.0, count: 30, rest: 0.004, way: 15.0),
  ]
    ## List speed of finger up screen, count of its moves, how long it rested before it lifted, and
    ##     way of part.
  PIXELS_APART = 1.0  ## Let end stand this far apart, since page has whole pixels.



suite "Internal: Finger on Part That Scrolls":
  test "a part ends where the page of the browser ended, for each speed of the finger":
    for (speed, count, rest, way) in RUNS:
      var scroll: Scroll
      scroll.rest(TOP)
      scroll.land(1, 200.0, 0.0, 0.0)
      var now = 0.0
      for i in 1..count:
        now = float(i) * SECONDS_MOVE
        scroll.move(1, 200.0, -speed * now, now)
        discard scroll.step(now, 0.0, 2.0 * TOP)
      check not scroll.lift(1, HEIGHT, now + rest)
      for i in 1..200: discard scroll.step(now + rest + float(i) / 60.0, 0.0, 2.0 * TOP)
      let done = scroll.step(now + 10.0, 0.0, 2.0 * TOP) - TOP
      checkpoint &"{speed} px/s: {done:.1f} for {way}"
      check abs(done - way) <= PIXELS_APART and not scroll.isMoving
