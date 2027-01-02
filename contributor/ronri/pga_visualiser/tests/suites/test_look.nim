## Run `Look` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../src/pga_visualiser/look


const  #  Hold what Chromium 161 on Linux gave page, read on 2026-12-27, for each scale of screen.
  SCALES = [1.0, 1.25, 1.5, 2.0]
  HEIGHTS_PAGE = [
    (face: Face.Interface, size: 9.5, heights: [13.0, 16.0, 19.0, 26.0]),
    (Face.Interface, 10.0, [14.0, 17.0, 20.0, 27.0]),
    (Face.Interface, 10.5, [14.0, 18.0, 22.0, 28.0]),
    (Face.Interface, 11.0, [15.0, 19.0, 23.0, 30.0]),
    (Face.Interface, 11.5, [15.0, 19.0, 23.0, 32.0]),
    (Face.Strong, 12.0, [17.0, 20.0, 24.0, 33.0]),
    (Face.Strong, 12.5, [17.0, 22.0, 25.0, 34.0]),
    (Face.Title, 13.0, [18.0, 22.0, 27.0, 36.0]),
    (Face.Interface, 19.0, [26.0, 32.0, 38.0, 52.0]),
    (Face.Mono, 9.0, [10.0, 12.0, 15.0, 20.0]),
    (Face.Mono, 9.5, [11.0, 13.0, 16.0, 21.0]),
    (Face.Mono, 10.5, [11.0, 15.0, 17.0, 23.0]),
    (Face.Mono, 11.5, [12.0, 16.0, 19.0, 26.0]),
    (Face.Mono, 12.5, [14.0, 17.0, 21.0, 28.0]),
  ]
    ## Hold height of each line of letters, in pixels of screen.
  SIZES_CUT_PAGE = [
    (size: 10.5, units: 839), (11.0, 880), (11.5, 919), (12.0, 960), (12.5, 999), (13.0, 1040),
  ]
    ## Hold size that page drew letters at where scale is 1.25, in 1/64 pixel of screen.
    ##   Read off width of long lines, whose advances are linear in it.
  SCROLLS_PAGE = [
    (view: 375.0, content: 375.484375, most: 0.0), (375.0, 375.5, 1.0),
    (375.4, 375.484375, 0.0), (375.4, 375.5, 1.0), (375.5, 376.484375, 0.0), (375.5, 376.5, 1.0),
    (375.75, 376.484375, 0.0), (375.75, 376.5, 1.0),
  ]
    ## Hold how far part scrolled by its content and its view, in pixels of screen.
    ##   Read on 2027-01-01 on page of its own: same at 1, 1.25 and 1.5, wherever part stood.


template withScale(scale: float; body: untyped) =
  ## Run body at this scale of screen, and leave scale as other suites need it.
  setScaleScreen(scale)
  body
  setScaleScreen(1.0)


func isWhole(length: float): bool = abs(length - round(length)) < 1e-6
  ## Tell whether length is whole number, but for what sums of thirds leave.



suite "Look":
  test "each line of letters is as tall as page has it, at each scale of screen":
    for index, scale in SCALES:
      withScale scale:
        for (face, size, heights) in HEIGHTS_PAGE:
          check abs(Look(face: face, size: size).height * scale - heights[index]) < 1e-6


  test "letters are drawn at size that page draws them at":
    for (size, units) in SIZES_CUT_PAGE:
      withScale 1.25: check abs(size.sizeDrawn * 1.25 * 64.0 - float(units)) < 1e-6
      # Other scales leave whole hundredths of pixel, so nothing is cut away there.
      for scale in [1.0, 1.5, 2.0]:
        withScale scale: check abs(size.sizeDrawn - size) < 1e-6


  test "border takes whole pixels of screen, and one at least":
    for (scale, pixels) in [
      (1.0, 1.0), (1.25, 1.0), (1.5, 1.0), (1.75, 1.0), (2.0, 2.0), (2.5, 2.0), (3.0, 3.0),
    ]:
      withScale scale: check abs(border() * scale - pixels) < 1e-6


  test "each measure of each look is whole pixels of screen where browser rounds it":
    var count = 0
    for scale in SCALES:
      withScale scale:
        for control in Control:
          let look = LUT_LOOK_BY_CONTROL[control]
          if look.size == 0.0: continue
          for length in [look.ascent, look.ascentCross, look.height, look.dropCross, look.leading]:
            check isWhole(length * scale)
            inc count
          # Line that holds cross reaches as far over baseline at least, and lower under it.
          check look.ascentCross >= look.ascent and look.dropCross >= 0.0
          check look.heightBasis >= look.height
    check count >= 5 * 4 * 30


  test "letters stand in middle of their line, and hang over tight one evenly":
    let (tight, plain) = (Look(size: 17.0, line: 1.0), Look(size: 12.5))
    withScale 1.5:
      # Page has mark of menu at 28.75 pixels of screen, in square of 34 that starts at 21.
      check abs((14.0 + tight.insetLine(34.0)) * 1.5 - 28.75) < 1e-6
      check plain.leading == 0.0
      check abs(plain.insetLine(plain.height)) < 1e-9


  test "part scrolls by its content less its view, each in whole pixels of screen":
    for scale in [1.0, 1.25, 1.5]:
      withScale scale:
        for (view, content, most) in SCROLLS_PAGE:
          check abs(scrollMost(content / scale, view / scale) * scale - most) < 1e-6
        check scrollMost(100.0, 300.0) == 0.0


  test "half pixel of screen goes up, though sum of thirds falls short of it":
    withScale 1.5:
      check abs(roundScreen(277.0 - 1e-6) * 1.5 - 416.0) < 1e-6
      check abs(ceilScreen(1.1) * 1.5 - 2.0) < 1e-6
      check unitsLayout() == 96.0
