## Hold how window's parts glide under wheel and keys, as page's do (`src/desktop/glide.nim`).
##
## Authority is Chromium 161 on Linux, whose scroller was recorded frame by frame on 2026-12-28,
##     under wheel that `xdotool` turned and keys that Playwright pressed.
##   Script of page reads place of its own frame, and compositor moves part between two of them.
##     So start of each glide is fitted, to tenth of millisecond, and stands beside its way.
##   Same offset moves by up to third of frame within one run, and part does 1 pixel in 1 ms.
##     So run of `turn back` stands apart by more than others, and bound is own to each.

{.experimental: "strictFuncs".}

import std/[options, random, strformat, unittest]

when not defined(js):
  import ../../src/desktop/glide


  type Run = object  ## Define one run of browser: what it was asked, and what it drew.
    name: string
    mover: Mover
    apart_most: float  ## Bound how far any frame may stand apart, in pixels.
    asked: seq[(float, float)]  ## List start of each glide, in milliseconds, and its way.
    frames: seq[(float, float)]  ## List moment of each frame, and place of part in it.

  const
    RUNS = @[  #!fix off
      Run(
        name: "one turn of wheel", mover: Mover.Wheel, apart_most: 0.6,
        asked: @[(-0.8, 120.0)],
        frames: @[
          (-0.1, 0.0), (16.6, 2.0), (33.3, 7.0), (49.9, 16.0), (66.6, 28.0), (83.3, 44.0),
          (100.0, 61.0), (116.6, 78.0), (133.3, 93.0), (149.9, 105.0), (166.6, 114.0),
          (183.3, 119.0), (200.0, 120.0), (216.6, 120.0),
        ],
      ),
      Run(
        name: "five turns, each before last one ended", mover: Mover.Wheel, apart_most: 0.6,
        asked: @[(-3.8, 120.0), (126.5, 120.0), (253.2, 120.0), (379.5, 120.0), (507.2, 120.0)],
        frames: @[
          (-3.0, 0.0), (13.6, 2.0), (30.4, 7.0), (47.0, 16.0), (63.7, 28.0), (80.3, 44.0),
          (97.0, 61.0), (113.7, 78.0), (130.4, 93.0), (147.0, 109.0), (163.7, 126.0),
          (180.3, 144.0), (197.0, 163.0), (213.7, 182.0), (230.3, 199.0), (247.0, 214.0),
          (263.7, 226.0), (280.3, 240.0), (297.0, 256.0), (313.6, 272.0), (330.4, 290.0),
          (347.0, 308.0), (363.6, 324.0), (380.3, 337.0), (397.0, 350.0), (413.7, 365.0),
          (430.4, 382.0), (447.0, 399.0), (463.6, 417.0), (480.3, 435.0), (497.0, 450.0),
          (513.7, 463.0), (530.3, 476.0), (547.0, 491.0), (563.6, 508.0), (580.3, 526.0),
          (597.0, 543.0), (613.7, 560.0), (630.3, 574.0), (647.0, 585.0), (663.7, 593.0),
          (680.4, 598.0), (697.0, 600.0), (713.7, 600.0),
        ],
      ),
      Run(
        name: "turn back", mover: Mover.Wheel, apart_most: 1.9,
        asked: @[(-12.0, 120.0), (168.0, -120.0)],
        frames: @[
          (-5.8, 0.0), (10.9, 2.0), (27.6, 8.0), (44.3, 18.0), (60.9, 32.0), (77.6, 48.0),
          (94.2, 67.0), (110.9, 84.0), (127.6, 99.0), (144.3, 110.0), (160.9, 117.0),
          (177.5, 120.0), (194.3, 119.0), (210.9, 113.0), (227.6, 104.0), (244.3, 90.0),
          (261.0, 73.0), (277.6, 55.0), (294.2, 37.0), (310.9, 22.0), (327.6, 11.0),
          (344.3, 4.0), (360.9, 0.0), (377.5, 0.0),
        ],
      ),
      Run(
        name: "two presses of arrow", mover: Mover.Key, apart_most: 0.6,
        asked: @[(0.2, 40.0), (53.5, 40.0)],
        frames: @[
          (7.3, 0.0), (24.0, 2.0), (40.6, 6.0), (57.2, 12.0), (73.9, 20.0), (90.6, 29.0),
          (107.3, 40.0), (123.9, 51.0), (140.6, 62.0), (157.3, 71.0), (173.9, 76.0),
          (190.6, 79.0), (207.2, 80.0), (223.9, 80.0),
        ],
      ),
    ]  #!fix on
    SEED = 2104
    COUNT_GLIDES = 2_000  ## Try this many glides, each asked up to four times.
    SECONDS_FRAME = 1.0 / 60.0
    PIXELS_SAME = 1e-6
    PIXELS_SWING_MOST = 0.3
      ## Let fast glide swing past its goal by so much: law of browser does, by 0.25 at most over
      ##   200,000 glides, and part stands on whole pixels.


  suite "Glide":
    test "a part stands where the browser drew it, in each frame of each run":
      for run in RUNS:
        var
          glide = Glide()
          (now, count_asked) = (run.asked[0][0], 0)
        for (moment, place) in run.frames:
          while count_asked < run.asked.len and run.asked[count_asked][0] <= moment:
            let (start, way) = run.asked[count_asked]
            discard glide.step((start - now) / 1000.0)
            glide.ask(glide.goal + way, run.mover)
            discard glide.step(0.0)
            (now, count_asked) = (start, count_asked + 1)
          let found = glide.step((moment - now) / 1000.0)
          now = moment
          checkpoint(&"{run.name} at {moment}: {found:.2f} for {place}")
          check abs(found - place) <= run.apart_most
        check count_asked == run.asked.len


    test "one turn of the wheel goes as far as in the browser of the same system":
      check none(int).pixelsTurn(700.0) == 120.0  # Linux has no such setting.
      check abs(some(3).pixelsTurn(700.0) - 100.0) < PIXELS_SAME  # Windows, unless person sets it.
      check abs(some(6).pixelsTurn(700.0) - 200.0) < PIXELS_SAME
      check some(0).pixelsTurn(700.0) == 0.0
      check some(LINES_PAGE).pixelsTurn(700.0) == 612.5  # One page, as page key goes.


    test "a part sets out at the frame after it was asked, and rests at its goal":
      var glide = Glide()
      glide.rest(300.0)
      check not glide.isGliding
      glide.ask(420.0, Mover.Wheel)
      check glide.isGliding and glide.goal == 420.0
      check glide.step(SECONDS_FRAME) == 300.0
      check glide.step(SECONDS_FRAME) > 300.0
      check glide.step(1.0) == 420.0
      check not glide.isGliding
      check glide.step(1.0) == 420.0  # Rests there.


    test "a glide lands where it was asked last, and turns only where it is asked back":
      var
        random = initRand(SEED)
        count_steady = 0
      for _ in 1..COUNT_GLIDES:
        var glide = Glide()
        glide.rest(1000.0)
        let
          mover = if random.rand(1.0) < 0.5: Mover.Wheel else: Mover.Key
          is_steady = random.rand(1.0) < 0.5
        var place = 1000.0
        for _ in 0..random.rand(3):
          let way = random.rand(1.0..600.0)
          glide.ask(glide.goal + (if is_steady or random.rand(1.0) < 0.5: way else: -way), mover)
          for _ in 0..random.rand(6):
            let before = place
            place = glide.step(SECONDS_FRAME)
            if is_steady: check place >= before - PIXELS_SWING_MOST
        if is_steady: inc count_steady
        let goal = glide.goal
        for _ in 1..30: place = glide.step(SECONDS_FRAME)
        check place == goal and not glide.isGliding
      check count_steady > COUNT_GLIDES div 3


    test "a new aim leaves a part its speed":
      # Compare way of one short span before aim with way of same span after it.
      #   Skip aim within two pixels, since law bounds slope there and lets speed go.
      const seconds_short = 1e-5
      var
        random = initRand(SEED)
        count_held = 0
      for _ in 1..COUNT_GLIDES:
        var glide = Glide()
        glide.ask(random.rand(60.0..600.0), Mover.Wheel)
        discard glide.step(0.0)
        let
          first = glide.step(random.rand(0.02..0.08))
          second = glide.step(seconds_short)
        glide.ask(glide.goal + random.rand(-900.0..900.0), Mover.Wheel)
        if abs(glide.goal - second) < 2.0: continue
        inc count_held
        let
          third = glide.step(0.0)
          fourth = glide.step(seconds_short)
        check second == third
        check abs((fourth - third) - (second - first)) < 0.01 * abs(second - first) + PIXELS_SAME
      check count_held > COUNT_GLIDES * 9 div 10


    test "the same goal again changes nothing, as each notch asks at the end of a part":
      var (glide, other) = (Glide(), Glide())
      for one in [addr glide, addr other]: one[].ask(120.0, Mover.Wheel)
      for _ in 1..20:
        glide.ask(120.0, Mover.Wheel)
        check glide.step(SECONDS_FRAME) == other.step(SECONDS_FRAME)
      check not other.isGliding


    test "a fast glide that is nearly there takes two and a half times its way at its speed":
      # Leave short way at high speed, so bound of time rules and not pixels of way.
      const (seconds_short, seconds_set) = (1e-5, 0.06)
      var glide = Glide()
      glide.ask(480.0, Mover.Wheel)
      discard glide.step(0.0)
      let
        first = glide.step(seconds_set)
        second = glide.step(seconds_short)
        speed = (second - first) / seconds_short
        way = 40.0
      glide.ask(second + way, Mover.Wheel)
      discard glide.step(0.0)
      let whole = 2.5 * way / speed
      check whole < 0.05  # Far under time that way of 40 pixels takes from rest.
      check glide.step(0.99 * whole) != second + way
      check glide.step(0.02 * whole) == second + way


    test "a run of the wheel stays with the part that it began over":
      var run = TurnRun()
      check run.isOfPanel(1.0, 50.0, 50.0, 0, is_field = false)
      check run.isOfPanel(1.4, 50.0, 50.0, 0, is_field = true)  # Field came under pointer.
      check run.isOfPanel(1.89, 59.0, 50.0, 0, is_field = true)  # Each turn holds run on.
      check not run.isOfPanel(1.9, 60.0, 50.0, 0, is_field = true)  # Pointer moved ten pixels.
      check run.isOfPanel(1.95, 60.0, 50.0, 0, is_field = false)  # Run over field asks each time.
      check not run.isOfPanel(2.0, 60.0, 50.0, 1, is_field = true)  # Another key is held.
      check run.isOfPanel(2.1, 60.0, 50.0, 1, is_field = false)
      check not run.isOfPanel(2.61, 60.0, 50.0, 1, is_field = true)  # Wheel had rested.


    test "a glide to the very top lands there, however far rows above it grow":
      var glide = Glide()
      glide.rest(5000.0)
      glide.ask(0.0, Mover.Key)
      for _ in 1..4: discard glide.step(SECONDS_FRAME)
      glide.shift(426.0)
      check glide.goal == 0.0
      for _ in 1..20: discard glide.step(SECONDS_FRAME)
      check glide.step(SECONDS_FRAME) == 0.0


    test "a glide that is shifted keeps its speed, and lands as far on":
      var (glide, other) = (Glide(), Glide())
      for one in [addr glide, addr other]: one[].ask(240.0, Mover.Wheel)
      for _ in 1..5: check glide.step(SECONDS_FRAME) == other.step(SECONDS_FRAME)
      other.shift(37.0)
      for _ in 1..20:
        check abs(glide.step(SECONDS_FRAME) + 37.0 - other.step(SECONDS_FRAME)) < PIXELS_SAME


    test "a goal that no frame has taken up yet is shifted too":
      var glide = Glide()
      glide.ask(120.0, Mover.Wheel)
      glide.shift(37.0)
      check glide.goal == 157.0
      for _ in 1..30: discard glide.step(SECONDS_FRAME)
      check glide.step(SECONDS_FRAME) == 157.0
