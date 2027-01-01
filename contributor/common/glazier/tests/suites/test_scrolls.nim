## Hold how part scrolls under wheel, key and finger, as page of Chromium does on Linux.
##   Frames of wheel and keys come from Chromium 161, under wheel that `xdotool` turned, and keys
##       that Playwright pressed, 2026-12-28. Those of finger come from Chromium 159, whose touches
##       Playwright sent with these times and places, 2026-12-31.
##   Script of page reads place of its own frame, and compositor moves part between two of them.
##     So start of each run is fitted, and how far frame may stand apart is own to each run.
##   Runs where wheel or key meets finger come from window of Chromium 159, 2026-12-31.
##   Not covered: touch on real screen, and Windows, whose rules were read in source alone.

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, strformat, unittest]

import ../../src/glazier/scrolls


type  #  Define what browser was told, and what it drew.
  Glided = object  ## Define run of wheel or keys.
    name: string
    mover: Mover
    apart_most: float  ## Bound how far any frame may stand apart, in pixels.
    asked: seq[(float, float)]  ## List start of each glide, in milliseconds, and its way.
    frames: seq[(float, float)]  ## List moment of each frame, and place of part in it.

  Act {.pure.} = enum  ## Define what finger, wheel or keyboard did.
    Land, Move, Lift, Cancel, Turn, Press,

  Touch = tuple[moment: float, act: Act, up, across: float]
    ## Define one act: its moment in milliseconds, and how far finger was from where it landed.
    ##   Turn of wheel and press of key hold instead how far each sends part.

  Run = object  ## Define run of finger.
    name: string
    touches: seq[Touch]
    late: float  ## Hold milliseconds from moment that frame shows to its own.
    apart_most: float
    frames: seq[(float, float)]


func drag(
  ways: openArray[float],
  across: openArray[float] = [],
  rest = 4.0,
  span = 16.0,
  i_pause = -1,
  pause = 0.0,
): seq[Touch] =
  ## Give finger that goes so many pixels up screen, and across it, in each span of milliseconds.
  ##   It waits before one of its moves for `pause`, and before it lifts for `rest`.
  result.add (0.0, Act.Land, 0.0, 0.0)
  var now, up, aside = 0.0
  for i, way in ways:
    now += span + (if i == i_pause: pause else: 0.0)
    up += way
    if i < across.len: aside += across[i]
    result.add (now, Act.Move, up, aside)
  result.add (now + rest, Act.Lift, up, aside)


func line(
  speed: float, count: int, rest = 4.0, span = 16.0, i_pause = -1, pause = 0.0
): seq[Touch] =
  ## Give finger that goes at one speed, in pixels in second, for this many moves.
  let ways = newSeqWith(count, speed * span / 1000.0)
  ways.drag(rest = rest, span = span, i_pause = i_pause, pause = pause)


func askew(count: int; up, across: float): seq[Touch] =
  ## Give finger that goes so many pixels up and across in each move.
  newSeqWith(count, up).drag newSeqWith(count, across)


func veering(): seq[Touch] =
  ## Give finger that goes up first, and then further across than up.
  drag(@[30.0, 30.0] & newSeqWith(8, 20.0), @[0.0, 0.0] & newSeqWith(8, 50.0))


func slanting(): seq[Touch] =
  ## Give finger that goes bit further across than up, and yet scrolls.
  askew(8, 32.0, 38.0)


func stopping(): seq[Touch] =
  ## Give finger that all but stops on its way up, and goes on across.
  ##   Parabola through its places falls at last one, so page lets part run back.
  drag([40.0, 40.0, 1.0, 1.0], [30.0, 30.0, 30.0, 30.0])


func resting(count: int; up, rest: float): seq[Touch] =
  ## Give finger that goes so many pixels up in each move, and rests so long before it lifts.
  newSeqWith(count, up).drag(rest = rest)


func hesitant(speed: float): seq[Touch] =
  ## Give finger that leaves its place at this speed for four moves, and is fast after that.
  drag(@[20.0] & newSeqWith(4, speed * 0.016) & newSeqWith(6, 32.0))


func late(touches: seq[Touch], moment: float): seq[Touch] =
  ## Give same touches from this moment on.
  for touch in touches: result.add (touch.moment + moment, touch.act, touch.up, touch.across)


const  #  Hold runs of browser, and how runs of our own are drawn.
  GLIDES = @[  #!fix off
    Glided(
      name: "one turn of wheel",
      mover: Mover.Wheel,
      apart_most: 0.6,
      asked: @[(-0.8, 120.0)],
      frames: @[
        (-0.1, 0.0), (16.6, 2.0), (33.3, 7.0), (49.9, 16.0), (66.6, 28.0), (83.3, 44.0),
        (100.0, 61.0), (116.6, 78.0), (133.3, 93.0), (149.9, 105.0), (166.6, 114.0),
        (183.3, 119.0), (200.0, 120.0), (216.6, 120.0),
      ],
    ),
    Glided(
      name: "five turns, each before last one ended",
      mover: Mover.Wheel,
      apart_most: 0.6,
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
    Glided(
      name: "turn back",
      mover: Mover.Wheel,
      apart_most: 1.9,
      asked: @[(-12.0, 120.0), (168.0, -120.0)],
      frames: @[
        (-5.8, 0.0), (10.9, 2.0), (27.6, 8.0), (44.3, 18.0), (60.9, 32.0), (77.6, 48.0),
        (94.2, 67.0), (110.9, 84.0), (127.6, 99.0), (144.3, 110.0), (160.9, 117.0),
        (177.5, 120.0), (194.3, 119.0), (210.9, 113.0), (227.6, 104.0), (244.3, 90.0),
        (261.0, 73.0), (277.6, 55.0), (294.2, 37.0), (310.9, 22.0), (327.6, 11.0),
        (344.3, 4.0), (360.9, 0.0), (377.5, 0.0),
      ],
    ),
    Glided(
      name: "two presses of arrow",
      mover: Mover.Key,
      apart_most: 0.6,
      asked: @[(0.2, 40.0), (53.5, 40.0)],
      frames: @[
        (7.3, 0.0), (24.0, 2.0), (40.6, 6.0), (57.2, 12.0), (73.9, 20.0), (90.6, 29.0),
        (107.3, 40.0), (123.9, 51.0), (140.6, 62.0), (157.3, 71.0), (173.9, 76.0),
        (190.6, 79.0), (207.2, 80.0), (223.9, 80.0),
      ],
    ),
  ]  #!fix on
    ## List runs of wheel and keys, i.e. frames of `contributor/ronri/pga_visualiser`.
  RUNS = @[  #!fix off
    Run(
      name: "finger at 1,000 px in second",
      touches: line(1000.0, 12),
      late: 16.7,
      apart_most: 0.8,
      frames: @[
        (26.9, 0.0), (93.5, 57.0), (160.2, 121.0), (226.8, 203.0), (293.5, 257.0),
        (360.1, 299.0), (426.8, 331.0), (493.5, 354.0), (560.1, 368.0), (626.8, 374.0),
        (643.5, 374.0),
      ],
    ),
    Run(
      name: "finger at 9,000 px in second",
      touches: line(9000.0, 5),
      late: 0.0,
      apart_most: 0.8,
      frames: @[
        (74.6, 489.0), (257.9, 1864.0), (441.3, 2470.0), (624.6, 2847.0), (807.9, 3091.0),
        (991.2, 3252.0), (1174.5, 3355.0), (1357.9, 3418.0), (1541.1, 3454.0), (1724.5, 3471.0),
        (1907.9, 3476.0), (1941.2, 3477.0),
      ],
    ),
    Run(
      name: "finger that goes down",
      touches: line(-1500.0, 10),
      late: 16.7,
      apart_most: 1.3,
      frames: @[
        (18.7, 0.0), (102.0, -93.0), (185.4, -251.0), (268.7, -359.0), (352.0, -447.0),
        (435.4, -518.0), (518.7, -574.0), (602.0, -616.0), (685.4, -644.0), (768.7, -659.0),
        (818.7, -662.0),
      ],
    ),
    Run(
      name: "finger that rests before it lifts",
      touches: line(1500.0, 8, rest = 60.0),
      late: 0.0,
      apart_most: 1.6,
      frames: @[
        (25.3, 0.0), (108.7, 117.0), (191.9, 213.0), (275.3, 319.0), (358.5, 406.0),
        (442.0, 476.0), (525.2, 530.0), (608.6, 571.0), (691.9, 598.0), (775.2, 612.0),
        (825.2, 614.0),
      ],
    ),
    Run(
      name: "finger that turns back",
      touches: drag([30.0, 30.0, 30.0, 30.0, -20.0, -25.0, -25.0]),
      late: 16.7,
      apart_most: 0.8,
      frames: @[
        (8.5, 0.0), (25.2, 0.0), (41.9, 15.0), (58.6, 60.0), (75.2, 90.0), (91.9, 120.0),
        (108.6, 75.0), (125.2, 48.0), (141.9, 23.0), (158.5, 23.0),
      ],
    ),
    Run(
      name: "finger that slows down",
      touches: drag([40.0, 40.0, 35.0, 30.0, 23.0, 14.0, 6.0]),
      late: 16.7,
      apart_most: 0.8,
      frames: @[
        (7.5, 0.0), (24.1, 0.0), (40.7, 25.0), (57.5, 85.0), (74.1, 118.0), (90.8, 145.0),
        (107.4, 165.0), (124.1, 174.0), (140.8, 183.0), (157.4, 186.0), (174.1, 189.0),
        (190.8, 191.0), (207.4, 193.0), (224.1, 194.0), (240.7, 194.0),
      ],
    ),
    Run(
      name: "finger that goes up, and then further across",
      touches: veering(),
      late: 16.0,
      apart_most: 0.9,
      frames: @[
        (4.7, 0.0), (71.3, 75.0), (138.0, 155.0), (204.6, 229.0), (271.3, 259.0),
        (338.0, 288.0), (404.6, 314.0), (471.3, 338.0), (538.0, 360.0), (604.6, 380.0),
        (671.3, 399.0), (737.9, 416.0), (804.6, 431.0), (871.2, 445.0), (937.9, 458.0),
        (1004.6, 469.0), (1071.3, 479.0), (1137.9, 487.0), (1204.6, 495.0), (1271.2, 500.0),
        (1337.9, 505.0), (1404.6, 508.0), (1471.2, 510.0),
      ],
    ),
    Run(
      name: "second finger, before part stands",
      touches: line(2000.0, 8) & line(2000.0, 8).late(282.0),
      late: 16.7,
      apart_most: 0.8,
      frames: @[
        (95.8, 129.0), (312.5, 542.0), (529.1, 1187.0), (745.8, 1889.0), (962.4, 2461.0),
        (1179.1, 2921.0), (1395.7, 3280.0), (1612.4, 3545.0), (1829.1, 3721.0),
        (2045.7, 3810.0), (2162.4, 3822.0),
      ],
    ),
    Run(
      name: "second finger at once",
      touches: line(2000.0, 8) & line(2500.0, 5).late(192.0),
      late: 16.7,
      apart_most: 4.7,
      frames: @[
        (83.4, 129.0), (300.1, 651.0), (516.8, 1522.0), (733.4, 2249.0), (950.1, 2853.0),
        (1166.7, 3348.0), (1383.4, 3744.0), (1600.0, 4046.0), (1816.7, 4258.0),
        (2033.4, 4383.0), (2250.1, 4423.0),
      ],
    ),
    Run(
      name: "two fingers that go up and across, the second before part stands",
      touches: slanting() & slanting().late(282.0),
      late: 16.0,
      apart_most: 3.4,
      frames: @[
        (-4.3, 0.0), (228.9, 394.0), (479.0, 943.0), (745.6, 1719.0), (995.6, 2314.0),
        (1245.6, 2799.0), (1478.9, 3159.0), (1728.9, 3453.0), (1962.3, 3644.0), (2212.2, 3762.0),
        (2412.3, 3794.0),
      ],
    ),
  ]  #!fix on
    ## List runs of finger, each with every tenth of its frames or so.
  SLOWING = [32.0, 32.0, 32.0, 32.0, 32.0, 32.0, 8.0, 8.0, 8.0]
    ## Hold pixels of finger that is fast first, and slow after it paused.
  ENDS = @[
    ("pause of 38 ms", SLOWING.drag(i_pause = 6, pause = 22.0), 209.0),
    ("pause of 42 ms", SLOWING.drag(i_pause = 6, pause = 26.0), 256.0),
    ("moves 25 ms apart", line(1000.0, 10, span = 25.0), 424.0),
    ("moves 18 ms apart", line(1000.0, 10, span = 18.0), 362.0),
    ("moves 10 ms apart", line(1000.0, 10, span = 10.0), 279.0),
    ("28 px in second", line(28.0, 60), 12.0),
    ("33 px in second", line(33.0, 60), 17.0),
    ("rest of 70 ms", line(1000.0, 8, rest = 70.0), 310.0),
    ("rest of 90 ms", line(1000.0, 8, rest = 90.0), 121.0),
    ("across", askew(8, 10.0, 20.0), 0.0),
    ("across, then up", drag(@[0.0, 0.0, 0.0] & newSeqWith(5, 30.0), [20.0, 20.0, 20.0]), 0.0),
    ("across by 1.2 of its way up", askew(8, 10.0, 12.0), 149.0),
    ("across by 1.3 of its way up", askew(8, 10.0, 13.0), 0.0),
    ("up by 1.3 of its way across", askew(8, 13.0, 10.0), 223.0),
    ("stop while it goes across", stopping(), -34.0),
  ]
    ## List more runs of finger, and way of part at end of each, which two rounds gave alike.
  ENDS_SECOND = @[
    ("330 px in second", line(330.0, 10).late(232.0), 517.5),
    ("370 px in second", line(370.0, 10).late(232.0), 1572.0),
    ("rest of 30 ms", line(2000.0, 8, i_pause = 0, pause = 30.0).late(282.0), 3808.5),
    ("rest of 60 ms", line(2000.0, 8, i_pause = 0, pause = 60.0).late(282.0), 1541.5),
    ("other way", line(-2000.0, 8).late(282.0), -475.0),
    ("stop while it goes across", stopping().late(232.0), 426.0),
    ("run that is just fast enough", line(2000.0, 8).late(780.0), 4254.0),
    ("run that is too slow by then", line(2000.0, 8).late(860.0), 2010.5),
    ("120 px in second at first", hesitant(120.0).late(232.0), 1442.5),
    ("180 px in second at first", hesitant(180.0).late(232.0), 3710.5),
  ]
    ## List second fingers that land on part that runs from 2,000 px in second, with same way.
    ##   Way is middle of two rounds, up to 21 px apart by frame in which finger landed.
  ENDS_MIXED = @[
    (
      "wheel, then finger that rests before it scrolls",
      @[(0.0, Act.Land, 0.0, 0.0), (100.0, Act.Turn, 120.0, 0.0)] &
      resting(10, 20.0, 440.0).late(300.0)[1..^1],
      false,
      (315.0, 315.0),
      0.1
    ),
    (
      "wheel while finger scrolls",
      resting(10, 20.0, 540.0)[0..^2] &
      @[(300.0, Act.Turn, 120.0, 0.0), (700.0, Act.Lift, 200.0, 0.0)],
      false,
      (195.0, 195.0),
      0.1
    ),
    (
      "wheel in midst of long drag, which runs on",
      line(1875.0, 20)[0..6] & (100.0, Act.Turn, 120.0, 0.0) & line(1875.0, 20)[7..^1],
      false,
      (1264.0, 1264.0),
      0.6
    ),
    (
      "wheel while part runs on",
      line(2000.0, 8) & (400.0, Act.Turn, 120.0, 0.0),
      false,
      (1013.0, 1013.0),
      0.6
    ),
    (
      "arrow key while part runs on",
      line(2000.0, 8) & (400.0, Act.Press, 40.0, 0.0),
      false,
      (698.0, 699.0),
      20.0
    ),
    (
      "arrow key while finger rests",
      @[
        (0.0, Act.Land, 0.0, 0.0), (100.0, Act.Press, 40.0, 0.0), (500.0, Act.Lift, 0.0, 0.0)
      ],
      true,
      (40.0, 40.0),
      0.1
    ),
    (
      "arrow key between two halves of one drag",
      resting(8, 20.0, 0.0)[0..^2] & (400.0, Act.Press, 40.0, 0.0) &
      resting(16, 20.0, 372.0).late(572.0)[9..^1],
      false,
      (355.0, 355.0),
      0.1
    ),
    (
      "arrow key while finger scrolls",
      resting(26, 16.0, 0.0)[0..12] & (200.0, Act.Press, 40.0, 0.0) &
      resting(26, 16.0, 284.0)[13..^1],
      false,
      (273.0, 289.0),
      0.1
    ),
    (
      "finger that begins to scroll in midst of glide",
      @[(0.0, Act.Turn, 120.0, 0.0)] & resting(10, 20.0, 300.0).late(60.0),
      false,
      (239.0, 243.0),
      18.0
    ),
    (
      "tap while part glides",
      @[
        (0.0, Act.Turn, 480.0, 0.0), (60.0, Act.Land, 0.0, 0.0), (120.0, Act.Lift, 0.0, 0.0)
      ],
      true,
      (480.0, 480.0),
      0.1
    ),
    (
      "finger that system takes back",
      line(2000.0, 8)[0..^2] & (132.0, Act.Cancel, 0.0, 0.0),
      false,
      (257.0, 257.0),
      0.1
    ),
  ]
    ## List runs where one act meets another, whether finger pressed, lowest and highest end of
    ##     page, and how far ours may stand past them.
    ##   Page gave five rounds of glide and of key while finger scrolls, and two or three of others.
    ##   Where one act cuts what other does, end stands apart by way of one frame of it.
  ENDS_BOTH = @[
    ("across", askew(8, 0.0, -30.0), 0.0, 904.0),
    ("across, and a bit up", askew(8, 10.0, -30.0), 0.0, 905.0),
    ("up as far as across", askew(8, 25.0, -25.0), 663.0, 663.0),
    ("up, and a bit across", askew(8, 30.0, -10.0), 905.0, 0.0),
    ("up", askew(8, 30.0, 0.0), 904.0, 0.0),
  ]
    ## List fingers on part of page that scrolls both ways, and way of it down and right at end.
  PIXELS_END = 0.6  ## Let end of run stand this far apart, since page has whole pixels.
  PIXELS_LANDED = 22.0  ## Let ends differ by so much, as run goes in one frame of second finger.
  PHASES = [0.0, 0.25, 0.5, 0.75]  ## Let first frame come at these shares of one frame.
  TOP = 30_000.0  ## Let part stand here first, far from both ends.
  MOST = 60_000.0
  HEIGHT = 900.0  ## Give window height of page.
  SEED = 2104
  COUNT_GLIDES = 2_000  ## Try this many glides, each asked up to four times.
  COUNT_FINGERS = 2_000  ## Try this many fingers.
  SECONDS_FRAME = 1.0 / 60.0
  PIXELS_SAME = 1e-6
  PIXELS_SWING_MOST = 0.3
    ## Let fast glide swing past its goal by so much: law of browser does, by 0.25 at most over
    ##     200,000 glides, and part stands on whole pixels.


proc feed(scroll: var Scroll, touch: Touch): bool {.discardable.} =
  ## Give act to part, and tell whether it was tap.
  let (now, x, y) = (touch.moment / 1000.0, 200.0 + touch.across, -touch.up)
  case touch.act
  of Act.Land: scroll.land(1, x, y, now)
  of Act.Move: scroll.move(1, x, y, now)
  of Act.Lift: return scroll.lift(1, HEIGHT, now)
  of Act.Cancel: return scroll.lift(1, HEIGHT, now, is_cancelled = true)
  of Act.Turn: scroll.ask(scroll.goal + touch.up, Mover.Wheel)
  of Act.Press: scroll.ask(scroll.goal + touch.up, Mover.Key)


proc play(scroll: var Scroll; touches: seq[Touch]; rate, phase: float): (float, bool) =
  ## Give acts at so many frames in second, first of them at this share of frame.
  ##   Gives moment of last frame, and whether any act was tap.
  var i = 0
  result[0] = phase / rate
  while i < touches.len:
    while i < touches.len and touches[i].moment / 1000.0 <= result[0]:
      if scroll.feed(touches[i]): result[1] = true
      inc i
    discard scroll.step(result[0], 0.0, MOST)
    result[0] += 1.0 / rate


proc settle(scroll: var Scroll, now: float, least = 0.0, most: float = MOST): float =
  ## Draw frames until part stands, and say where; three seconds are more than any run takes.
  for i in 1..180:
    result = scroll.step(now + float(i) * SECONDS_FRAME, least, most)
    check result in least..max(least, most)
  check not scroll.isMoving



suite "Internal: Wheel and Keys":
  test "a part stands where the browser drew it, in each frame of each run":
    for run in GLIDES:
      var
        scroll: Scroll
        count_asked = 0
      for (moment, place) in run.frames:
        while count_asked < run.asked.len and run.asked[count_asked][0] <= moment:
          let (start, way) = run.asked[count_asked]
          scroll.ask(scroll.goal + way, run.mover)
          discard scroll.step(start / 1000.0, 0.0, MOST)
          inc count_asked
        let found = scroll.step(moment / 1000.0, 0.0, MOST)
        checkpoint(&"{run.name} at {moment}: {found:.2f} for {place}")
        check abs(found - place) <= run.apart_most
      check count_asked == run.asked.len


  test "a key goes as far as in the browser":
    check PIXELS_ARROW == 40.0 and SHARE_PAGE == 0.875  # `cc/input/scroll_utils.h`.


  test "a part that is asked where it stands, or a hair from it, stands there":
    for way in [0.0, 0.004, -0.004]:
      var scroll: Scroll
      scroll.rest(TOP)
      scroll.ask(TOP + way, Mover.Wheel)
      check scroll.step(1.0, 0.0, MOST) == TOP + way and not scroll.isMoving


  test "one turn of the wheel goes as far as in the browser of the same system":
    check none(uint32).pixelsTurn(700.0) == 120.0  # Linux has no such setting.
    # Windows, unless person sets it.
    check abs(some(3'u32).pixelsTurn(700.0) - 100.0) < PIXELS_SAME
    check abs(some(6'u32).pixelsTurn(700.0) - 200.0) < PIXELS_SAME
    check some(0'u32).pixelsTurn(700.0) == 0.0
    check some(LINES_PAGE).pixelsTurn(700.0) == 612.5  # One page, as page key goes.


  test "a part sets out at the frame after it was asked, and rests at its goal":
    var scroll: Scroll
    scroll.rest(300.0)
    check not scroll.isMoving
    scroll.ask(420.0, Mover.Wheel)
    check scroll.isMoving and scroll.goal == 420.0
    check scroll.step(5.0, 0.0, MOST) == 300.0
    check scroll.step(5.0 + SECONDS_FRAME, 0.0, MOST) > 300.0
    check scroll.step(6.0, 0.0, MOST) == 420.0
    check not scroll.isMoving
    check scroll.step(7.0, 0.0, MOST) == 420.0  # Rests there.


  test "a glide lands where it was asked last, and turns only where it is asked back":
    var
      random = initRand(SEED)
      count_steady = 0
    for _ in 1..COUNT_GLIDES:
      var
        scroll: Scroll
        now = 0.0
        place = 1000.0
      scroll.rest(place)
      let
        mover = if random.rand(1.0) < 0.5: Mover.Wheel else: Mover.Key
        is_steady = random.rand(1.0) < 0.5
      for _ in 0..random.rand(3):
        let way = random.rand(1.0..600.0)
        scroll.ask(scroll.goal + (if is_steady or random.rand(1.0) < 0.5: way else: -way), mover)
        for _ in 0..random.rand(6):
          let before = place
          now += SECONDS_FRAME
          place = scroll.step(now, -MOST, MOST)
          if is_steady: check place >= before - PIXELS_SWING_MOST
      if is_steady: inc count_steady
      let goal = scroll.goal
      for i in 1..30: place = scroll.step(now + float(i) * SECONDS_FRAME, -MOST, MOST)
      check abs(place - goal) < PIXELS_SAME and not scroll.isMoving
    check count_steady > COUNT_GLIDES div 3


  test "a new aim leaves a part its speed":
    # Compare way of one short span before aim with way of same span after it.
    #   Skip aim within two pixels, since law bounds slope there and lets speed go.
    const seconds_short = 1e-5
    var
      random = initRand(SEED)
      count_held = 0
    for _ in 1..COUNT_GLIDES:
      var scroll: Scroll
      scroll.rest(TOP)
      scroll.ask(TOP + random.rand(60.0..600.0), Mover.Wheel)
      discard scroll.step(0.0, 0.0, MOST)
      let
        now = random.rand(0.02..0.08)
        first = scroll.step(now, 0.0, MOST)
        second = scroll.step(now + seconds_short, 0.0, MOST)
      scroll.ask(scroll.goal + random.rand(-900.0..900.0), Mover.Wheel)
      if abs(scroll.goal - second) < 2.0: continue
      inc count_held
      let
        third = scroll.step(now + seconds_short, 0.0, MOST)
        fourth = scroll.step(now + 2.0 * seconds_short, 0.0, MOST)
      check second == third
      check abs((fourth - third) - (second - first)) < 0.01 * abs(second - first) + PIXELS_SAME
    check count_held > COUNT_GLIDES * 9 div 10


  test "the same goal again changes nothing, as each notch asks at the end of a part":
    var scroll, other: Scroll
    for one in [addr scroll, addr other]: one[].ask(120.0, Mover.Wheel)
    for i in 1..20:
      scroll.ask(500.0, Mover.Wheel)  # Part ends at 120, so no notch sends it further.
      let now = float(i) * SECONDS_FRAME
      check scroll.step(now, 0.0, 120.0) == other.step(now, 0.0, 120.0)
    check not other.isMoving


  test "a fast glide that is nearly there takes two and a half times its way at its speed":
    # Leave short way at high speed, so bound of time rules and not pixels of way.
    const (seconds_short, seconds_set) = (1e-5, 0.06)
    var scroll: Scroll
    scroll.ask(480.0, Mover.Wheel)
    discard scroll.step(0.0, 0.0, MOST)
    let
      first = scroll.step(seconds_set, 0.0, MOST)
      now = seconds_set + seconds_short
      second = scroll.step(now, 0.0, MOST)
      speed = (second - first) / seconds_short
      way = 40.0
      whole = 2.5 * way / speed
    scroll.ask(second + way, Mover.Wheel)
    discard scroll.step(now, 0.0, MOST)
    check whole < 0.05  # Far under time that way of 40 pixels takes from rest.
    check scroll.step(now + 0.99 * whole, 0.0, MOST) != second + way
    check scroll.step(now + 1.01 * whole, 0.0, MOST) == second + way


  test "a turn back counts at once, though the part was sent past its end, or its end came nearer":
    var scroll: Scroll
    scroll.rest(1000.0)
    for _ in 1..5: scroll.ask(scroll.goal + 120.0, Mover.Wheel)
    check scroll.step(0.0, 0.0, 1300.0) == 1000.0 and scroll.goal == 1300.0
    # Content becomes shorter while part glides, so part stands at new end, and no longer moves.
    check scroll.step(0.12, 0.0, 1010.0) == 1010.0
    check scroll.goal == 1010.0 and not scroll.isMoving
    scroll.ask(scroll.goal - 120.0, Mover.Wheel)
    check scroll.settle(0.2, most = 1010.0) == 890.0
    # Two turns of one frame, one past end and one back.
    scroll.rest(1010.0)
    discard scroll.step(4.0, 0.0, 1010.0)
    scroll.ask(scroll.goal + 120.0, Mover.Wheel)
    scroll.ask(scroll.goal - 120.0, Mover.Wheel)
    check scroll.settle(4.0, most = 1010.0) == 890.0


  test "a part goes to a new end that the same frame gives it":
    for should_rest in [false, true]:
      var scroll: Scroll
      discard scroll.step(0.0, 0.0, 100.0)
      if should_rest: scroll.rest(400.0) else: scroll.ask(700.0, Mover.Key)
      let goal = if should_rest: 400.0 else: 700.0
      if should_rest: check scroll.goal == goal
      check scroll.settle(0.1, most = 700.0) == goal


  test "a part that is shorter than its place stands at its first place":
    # Such part has its last place before its first, as program works out where nothing is hidden.
    for least in [0.0, 40.0]:
      for mover in Mover:
        var scroll: Scroll
        scroll.rest(least)
        scroll.ask(least + 120.0, mover)
        check scroll.settle(0.0, least = least, most = least - 300.0) == least
      var scroll: Scroll
      scroll.rest(least)
      for touch in line(2000.0, 8): scroll.feed(touch)
      check scroll.settle(0.13, least = least, most = least - 300.0) == least


  test "a part sent past either end slows before it, as one that is sent just there":
    for (aim, goal) in [(-1000.0, 40.0), (5000.0, 900.0)]:
      var scroll, other: Scroll
      for one in [addr scroll, addr other]: one[].rest(500.0)
      scroll.ask(aim, Mover.Key)
      other.ask(goal, Mover.Key)
      for i in 0..12:
        let now = float(i) * SECONDS_FRAME
        check scroll.step(now, 40.0, 900.0) == other.step(now, 40.0, 900.0)
      check scroll.goal == goal and not scroll.isMoving


  test "a part that the program set stays there, whatever moved it before":
    for mover in Mover:
      for count_frames in 0..3:
        var scroll: Scroll
        scroll.rest(1000.0)
        scroll.ask(1480.0, mover)
        for i in 1..count_frames: discard scroll.step(float(i) * SECONDS_FRAME, 0.0, MOST)
        scroll.rest(300.0)
        check not scroll.isMoving and scroll.goal == 300.0
        check scroll.settle(0.1) == 300.0
    # Finger moved part and lifted, or let it run on, and no frame showed that yet.
    for rest in [4.0, 100.0]:
      var scroll: Scroll
      scroll.rest(1000.0)
      for touch in resting(8, 32.0, rest): scroll.feed(touch)
      check scroll.isMoving
      scroll.rest(300.0)
      check not scroll.isMoving and scroll.settle(0.3) == 300.0


  test "a run of the wheel stays with the part that it began over":
    var turns: Turns
    check turns.isOfPart(1.0, 50.0, 50.0, 0, is_taken = false)
    check turns.isOfPart(1.4, 50.0, 50.0, 0, is_taken = true)  # Field came under pointer.
    check turns.isOfPart(1.89, 59.0, 50.0, 0, is_taken = true)  # Each turn holds run on.
    check not turns.isOfPart(1.9, 60.0, 50.0, 0, is_taken = true)  # Pointer moved ten pixels.
    check turns.isOfPart(1.95, 60.0, 50.0, 0, is_taken = false)  # Over field, each turn asks.
    check not turns.isOfPart(2.0, 60.0, 50.0, 1, is_taken = true)  # Another key is held.
    check turns.isOfPart(2.1, 60.0, 50.0, 1, is_taken = false)
    check not turns.isOfPart(2.61, 60.0, 50.0, 1, is_taken = true)  # Wheel had rested.


  test "a glide to the very top lands there, however far rows above it grow":
    var scroll: Scroll
    scroll.rest(5000.0)
    scroll.ask(0.0, Mover.Key)
    for i in 1..4: discard scroll.step(float(i) * SECONDS_FRAME, 0.0, MOST)
    scroll.shift(426.0)
    check scroll.goal == 0.0
    check scroll.settle(0.1) == 0.0


  test "a glide that is shifted keeps its speed, and lands as far on":
    var scroll, other: Scroll
    for one in [addr scroll, addr other]: one[].ask(240.0, Mover.Wheel)
    for i in 1..5:
      let now = float(i) * SECONDS_FRAME
      check scroll.step(now, 0.0, MOST) == other.step(now, 0.0, MOST)
    other.shift(37.0)
    for i in 6..25:
      let now = float(i) * SECONDS_FRAME
      check abs(scroll.step(now, 0.0, MOST) + 37.0 - other.step(now, 0.0, MOST)) < PIXELS_SAME


  test "a part that rows push on goes with them, at rest, as it runs and under a finger":
    for touches in [@[], line(2000.0, 8), line(2000.0, 8)[0..5]]:
      var scroll, other: Scroll
      for one in [addr scroll, addr other]:
        one[].rest(1000.0)
        for touch in touches: one[].feed(touch)
        discard one[].step(0.14, 0.0, 9000.0)
      other.shift(37.0)
      check abs(other.goal - scroll.goal - 37.0) < PIXELS_SAME
      for i in 1..180:
        let now = 0.14 + float(i) * SECONDS_FRAME
        check abs(scroll.step(now, 0.0, 9000.0) + 37.0 - other.step(now, 0.0, 9037.0)) < PIXELS_SAME


  test "a part at its end is asked on from there after rows push it on":
    var scroll: Scroll
    scroll.rest(1000.0)
    discard scroll.step(0.0, 0.0, 1000.0)
    scroll.shift(400.0)
    check scroll.goal == 1400.0


  test "a goal that no frame has taken up yet is shifted too":
    var scroll: Scroll
    scroll.ask(120.0, Mover.Wheel)
    scroll.shift(37.0)
    check scroll.goal == 157.0
    check scroll.settle(0.0) == 157.0



suite "Internal: Finger":
  test "a part stands where the browser drew it, in each frame of each run":
    for run in RUNS:
      var
        scroll: Scroll
        count = 0
        now = run.frames[0][0] - run.late - 4000.0 * SECONDS_FRAME  # Four frames before first.
        shown: array[3, float]  # Newest first, since page can show finger two frames late.
      scroll.rest(TOP)
      for (moment, way) in run.frames:
        # Draw each frame up to this one, as window does.
        let
          span = moment - run.late - now
          count_frames = max(int(round(span / 1000.0 / SECONDS_FRAME)), 1)
        for i in 1..count_frames:
          let drawn = now + span * float(i) / float(count_frames)
          while count < run.touches.len and run.touches[count].moment <= drawn:
            check not scroll.feed(run.touches[count])
            inc count
          let before = shown  # Compiler fills array in place, so it cannot read itself.
          shown = [scroll.step(drawn / 1000.0, 0.0, MOST) - TOP, before[0], before[1]]
        now = moment - run.late
        checkpoint(&"{run.name} at {moment}: {shown[0]:.2f} for {way}")
        var apart = abs(shown[0] - way)
        if count < run.touches.len:
          for other in shown: apart = min(apart, abs(other - way))
        check apart <= run.apart_most
      check count == run.touches.len


  test "a part ends where it did in the browser, on either side of each rule":
    for (name, touches, way) in ENDS:
      var scroll: Scroll
      scroll.rest(TOP)
      for touch in touches:
        # Show each move in frame before next one, so lift finds last move that no frame showed.
        if touch.act == Act.Move: discard scroll.step(touch.moment / 1000.0, 0.0, MOST)
        check not scroll.feed(touch)
      let found = scroll.settle(touches[^1].moment / 1000.0) - TOP
      checkpoint(&"{name}: {found:.2f} for {way}")
      check abs(found - way) <= PIXELS_END


  test "a second finger adds the speed of the run that it stopped, by the rules of the browser":
    for (name, touches, way) in ENDS_SECOND:
      var ends: seq[float]
      for phase in PHASES:
        var scroll: Scroll
        scroll.rest(TOP)
        let (now, _) = scroll.play(line(2000.0, 8) & touches, 60.0, phase)
        ends.add scroll.settle(now) - TOP
      checkpoint(&"{name}: {ends} for {way}")
      # Browser is among ours, which differ by moment of frame in which finger landed.
      check way in ends.min..ends.max and ends.max - ends.min < PIXELS_LANDED


  test "a stopped run is forgotten after 50 ms, or once the finger goes the other way":
    proc wayTo(touches: seq[Touch], is_second: bool): float =
      ## Say how far part goes under finger, with run before it or from rest.
      var scroll: Scroll
      scroll.rest(TOP)
      if is_second:
        for touch in line(2000.0, 8): scroll.feed(touch)
      let place = scroll.step(0.282, 0.0, MOST)
      for touch in touches.late(282.0):
        scroll.feed(touch)
        if touch.act == Act.Land: check scroll.step(0.282, 0.0, MOST) == place
      scroll.settle(1.0) - place
    # First move comes at 49 ms and at 51 ms, and one that turns back comes after 16 ms.
    let
      soon = line(2000.0, 8, i_pause = 0, pause = 33.0)
      late = line(2000.0, 8, i_pause = 0, pause = 35.0)
      turning = drag(@[-40.0, 60.0] & newSeqWith(6, 32.0))
    check soon.wayTo(true) > soon.wayTo(false) + 1000.0
    for touches in [late, turning]:
      check abs(touches.wayTo(true) - touches.wayTo(false)) < PIXELS_SAME


  test "two parts scroll both ways, where one of them is given each place the other way round":
    for (name, touches, way_down, way_right) in ENDS_BOTH:
      var ends: array[2, float]  # Way down, then way right.
      for i, way in ends.mpairs:
        var scroll: Scroll
        scroll.rest(TOP)
        for touch in touches:
          let now = touch.moment / 1000.0
          if touch.act == Act.Move: discard scroll.step(now, 0.0, MOST)
          let turned = (touch.moment, touch.act, -touch.across, -touch.up)
          scroll.feed(if i == 0: touch else: turned)
        way = scroll.settle(touches[^1].moment / 1000.0) - TOP
      checkpoint(&"{name}: {ends} for {way_down} and {way_right}")
      check abs(ends[0] - way_down) <= PIXELS_END and abs(ends[1] - way_right) <= PIXELS_END


  test "two moves of one moment give no speed, and no end that is no number":
    for moments in [[0.016, 0.016], [0.0, 0.0]]:
      var scroll: Scroll
      scroll.rest(TOP)
      scroll.land(1, 0.0, 0.0, 0.0)
      for i, moment in moments: scroll.move(1, 0.0, -20.0 * float(i + 1), moment)
      check not scroll.lift(1, HEIGHT, 0.02)
      check abs(scroll.step(0.03, 0.0, MOST) - TOP - 25.0) < PIXELS_SAME  # 40 pixels less slop.
      check not scroll.isMoving


  test "a finger that jumps far down at once scrolls, though it went further across":
    for (down, is_moving) in [(29.0, false), (32.0, true)]:
      var scroll: Scroll
      scroll.rest(TOP)
      scroll.land(1, 0.0, 0.0, 0.0)
      scroll.move(1, 45.0, down, 0.01)
      check (scroll.step(0.02, 0.0, MOST) != TOP) == is_moving


  test "a finger faster than any that the browser knows is as fast as its fastest":
    var tops: seq[float]
    for speed in [17_500.0, 40_000.0]:
      var scroll: Scroll
      scroll.rest(TOP)
      for touch in line(speed, 4): scroll.feed(touch)
      let place = scroll.step(0.080, -1e6, 1e6)
      tops.add scroll.step(0.5, -1e6, 1e6) - place
    check abs(tops[0] - tops[1]) < PIXELS_SAME


  test "a finger that leaves its place by 15 pixels at most is a tap, and moves nothing":
    # Browser took 15.05 for tap and 15.1 for scroll, however long finger rested, 2026-12-31.
    for (way, is_tap) in [(0.0, true), (14.9, true), (15.0, true), (15.1, false), (40.0, false)]:
      for direction in 0..<12:
        var scroll: Scroll
        scroll.rest(TOP)
        let angle = float(direction) * PI / 6.0
        scroll.land(4, 100.0, 300.0, 1.0)
        scroll.move(4, 100.0 + way * cos(angle), 300.0 + way * sin(angle), 1.01)
        let is_sideways = abs(cos(angle)) > 1.25 * abs(sin(angle))
        check (scroll.step(1.02, 0.0, MOST) == TOP) == (is_tap or is_sideways)
        check scroll.lift(4, HEIGHT, 3.0) == is_tap


  test "a finger that lands on a part that runs stops it at the next frame, and presses nothing":
    for is_scrolling in [true, false]:
      var scroll: Scroll
      scroll.rest(TOP)
      for touch in line(2000.0, 8): scroll.feed(touch)
      let before = scroll.step(0.3, 0.0, MOST)
      check scroll.isMoving
      scroll.land(1, 200.0, 0.0, 0.31, is_scrolling)
      # Browser too lets part go on until next frame.
      let place = scroll.step(0.3 + SECONDS_FRAME, 0.0, MOST)
      check place > before and not scroll.isMoving
      check not scroll.lift(1, HEIGHT, 0.4)
      check scroll.settle(0.4) == place
      # Next one finds part at rest, so it is tap again.
      scroll.land(1, 200.0, 0.0, 5.0, is_scrolling)
      check scroll.lift(1, HEIGHT, 5.1)


  test "a part goes where it did in the browser, where wheel, key and finger meet on it":
    for (name, touches, is_tap, ends, apart) in ENDS_MIXED:
      for rate in [60.0, 144.0]:
        for phase in PHASES:
          var scroll: Scroll
          scroll.rest(TOP)
          let
            (now, found_tap) = scroll.play(touches, rate, phase)
            found = scroll.settle(now) - TOP
          checkpoint(&"{name}, {rate} frames, {phase}: {found:.2f} for {ends}")
          check found in ends[0] - apart .. ends[1] + apart
          check found_tap == is_tap


  test "a part that no finger holds stops at either end":
    for (top, speed, aim) in [(TOP, 9000.0, TOP + 500.0), (400.0, -9000.0, 0.0)]:
      var scroll: Scroll
      scroll.rest(top)
      for touch in line(speed, 4): scroll.feed(touch)
      var now = 0.1
      while scroll.step(now, 0.0, TOP + 500.0) != aim:
        now += SECONDS_FRAME
        check now < 1.0
      check scroll.step(now + SECONDS_FRAME, 0.0, TOP + 500.0) == aim and not scroll.isMoving


  test "a part follows one finger alone, and only where it stands on a part that scrolls":
    var scroll: Scroll
    scroll.rest(TOP)
    scroll.land(1, 0.0, 500.0, 0.0)
    scroll.land(2, 0.0, 100.0, 0.01)
    scroll.move(2, 0.0, 400.0, 0.02)
    check scroll.step(0.02, 0.0, MOST) == TOP
    check not scroll.lift(2, HEIGHT, 0.03)
    scroll.move(1, 0.0, 440.0, 0.03)
    check scroll.step(0.03, 0.0, MOST) > TOP
    check not scroll.lift(1, HEIGHT, 1.0)
    let place = scroll.settle(1.0)
    scroll.land(3, 0.0, 500.0, 5.0, is_scrolling = false)
    scroll.move(3, 0.0, 400.0, 5.01)
    scroll.move(3, 0.0, 300.0, 5.02)
    check not scroll.lift(3, HEIGHT, 5.03)
    check scroll.settle(5.03) == place


  test "a finger that the system takes back presses nothing, and leaves the part where it is":
    for ways in [@[0.0], @[60.0, 60.0, 60.0]]:
      for is_drawn in [false, true]:
        var scroll: Scroll
        scroll.rest(TOP)
        for touch in ways.drag[0..^2]:
          scroll.feed(touch)
          if is_drawn: discard scroll.step(touch.moment / 1000.0, 0.0, MOST)
        check not scroll.lift(1, HEIGHT, 0.06, is_cancelled = true)
        let place = scroll.settle(0.06)
        if ways.len == 1: check place == TOP
        elif not is_drawn: check abs(place - TOP - 165.0) < PIXELS_SAME  # Way less slop.
        else: check place - TOP in 165.0 .. 165.0 + 0.5 * 60.0  # Last frame drew it ahead.


  test "a finger that leaves its place and comes back is no tap":
    var scroll: Scroll
    scroll.rest(TOP)
    scroll.land(1, 0.0, 100.0, 0.0)
    scroll.move(1, 0.0, 60.0, 0.02)
    scroll.move(1, 0.0, 100.0, 0.04)
    check not scroll.lift(1, HEIGHT, 1.0)


  test "two fingers press nothing, whichever lifts first":
    for order in [[1, 2], [2, 1]]:
      var scroll: Scroll
      scroll.land(1, 0.0, 100.0, 0.0)
      scroll.land(2, 100.0, 100.0, 0.03)
      for finger in order: check not scroll.lift(finger, HEIGHT, 0.1)
      # Next finger is alone again.
      scroll.land(3, 0.0, 100.0, 1.0)
      check scroll.lift(3, HEIGHT, 1.1)


  test "a finger that presses harder where it stands moves nothing, and keeps its speed":
    # Touch screen tells of each change of pressure as move, so such move comes at any time.
    let plain = line(2000.0, 8) & line(2000.0, 8).late(282.0)
    var pressing: seq[Touch]
    for touch in plain:
      pressing.add touch
      if touch.act == Act.Move: pressing.add (touch.moment + 4.0, Act.Move, touch.up, touch.across)
    pressing.add (0.0, Act.Land, 0.0, 0.0)
    discard pressing.pop
    var ends: seq[float]
    for touches in [plain, pressing]:
      var scroll: Scroll
      scroll.rest(TOP)
      let (now, _) = scroll.play(touches, 60.0, 0.0)
      ends.add scroll.settle(now)
    check abs(ends[0] - ends[1]) < PIXELS_SAME


  test "a part past which a finger went on follows it back at once":
    var scroll: Scroll
    scroll.rest(200.0)
    let
      touches = drag(newSeqWith(20, -30.0) & newSeqWith(10, 30.0), rest = 420.0)
      (now, _) = scroll.play(touches, 60.0, 0.0)
    check abs(scroll.settle(now) - 330.0) <= PIXELS_END  # As in browser.


  test "a window has to draw while a finger moves the part, and once more after it lifts":
    var scroll: Scroll
    scroll.rest(TOP)
    scroll.land(1, 0.0, 100.0, 0.0)
    check not scroll.isMoving
    scroll.move(1, 0.0, 90.0, 0.01)
    check not scroll.isMoving  # It is no scroll yet.
    scroll.move(1, 0.0, 0.0, 0.02)
    check scroll.isMoving
    check abs(scroll.step(0.03, 0.0, MOST) - TOP - 85.0) < PIXELS_SAME
    check not scroll.isMoving
    scroll.move(1, 0.0, -10.0, 0.2)
    check not scroll.lift(1, HEIGHT, 0.4)
    check scroll.isMoving and abs(scroll.goal - TOP - 95.0) < PIXELS_SAME
    check abs(scroll.step(0.4, 0.0, MOST) - TOP - 95.0) < PIXELS_SAME
    check not scroll.isMoving


  test "a part runs no further than three heights of the window, and no longer than two seconds":
    var random = initRand(SEED)
    for _ in 1..COUNT_FINGERS:
      var
        scroll: Scroll
        ways: seq[float]
      let speed = random.rand(-20_000.0..20_000.0)
      for _ in 1..random.rand(2..20): ways.add speed * 0.016 * random.rand(0.5..1.5)
      scroll.rest(TOP)
      for touch in ways.drag: scroll.feed(touch)
      let
        now = 16.0 * float(ways.len) / 1000.0
        place = scroll.step(now + 0.004, -1e6, 1e6)
        last = scroll.step(now + 2.01, -1e6, 1e6)
      check abs(last - place) <= 3.0 * HEIGHT and not scroll.isMoving
      if ways[^1] != 0.0 and last != place: check (last - place) * ways.sum > 0.0


  test "a key counts from where a part that runs is, and not from where it would end":
    var scroll: Scroll
    scroll.rest(TOP)
    for touch in line(2000.0, 8): scroll.feed(touch)
    let place = scroll.step(0.3, 0.0, MOST)
    check scroll.isMoving and scroll.goal == place


  test "what a key cuts goes on until the next frame, as on the page":
    var scroll: Scroll
    scroll.rest(TOP)
    for touch in line(2000.0, 8): scroll.feed(touch)
    let place = scroll.step(0.3, 0.0, MOST)
    scroll.ask(place + 400.0, Mover.Key)
    let next = scroll.step(0.3 + SECONDS_FRAME, 0.0, MOST)
    check next in place + 10.0 .. place + 40.0  # Part went over 1,000 pixels in second.
    check scroll.settle(0.3 + SECONDS_FRAME) == place + 400.0


  test "a finger that starts to scroll drops a turn of the wheel that no frame took up":
    var scroll: Scroll
    scroll.rest(TOP)
    scroll.land(1, 0.0, 100.0, 0.0)
    scroll.ask(TOP + 120.0, Mover.Wheel)
    scroll.move(1, 0.0, 70.0, 0.01)
    check scroll.settle(0.0) == TOP + 15.0


  test "a part whose end comes nearer still runs on from it, where its run leads away":
    var scroll: Scroll
    scroll.rest(TOP)
    for touch in line(-2000.0, 8): scroll.feed(touch)
    let end_nearer = scroll.step(0.2, 0.0, MOST) - 100.0
    check scroll.step(0.22, 0.0, end_nearer) == end_nearer and scroll.isMoving
    check scroll.settle(0.22, most = end_nearer) < end_nearer - 100.0


  test "a finger that lifts while a key has the part lets nothing run":
    var scroll: Scroll
    scroll.rest(TOP)
    let touches = line(2000.0, 8)
    for touch in touches[0..^2]:
      discard scroll.step(touch.moment / 1000.0, 0.0, MOST)
      scroll.feed(touch)
    let place = scroll.step(0.13, 0.0, MOST)
    scroll.ask(scroll.goal + 40.0, Mover.Key)
    check not scroll.lift(1, HEIGHT, 0.132)
    check scroll.settle(0.13) == place + 40.0
