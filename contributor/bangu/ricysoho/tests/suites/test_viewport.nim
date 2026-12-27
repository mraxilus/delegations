## cipra le nu smadi le pagbu be le se viska to `viewport.nim` toi
##   .i `browser/suite_side.nim` cu cipra `fit` ne'i lo samtci pe lo papri

{.experimental: "strictFuncs".}

import std/[options, unittest]

import ../../src/ricysoho/viewport


const
  HEIGHTS = [320.0, 568.0, 844.0, 1080.0]  ## le ni clani be so'o canko
  SCALES = [1.0, 1.067, 2.0, 5.0]
    ## lo ni pa papri cu se barda pixra
    ##   .i le samtci pe `iOS` cu pilno `1.067` ca lo nu pa dacti poi se ciska cu ponse `15px`
  STEPS = 40  ## lo te kancu be lo pagbu be ro ni clani



suite "Internal: View above a keyboard":
  test "Sidebar takes what a keyboard leaves, at each zoom, and the whole page without one":
    for most in HEIGHTS:
      for scale in SCALES:
        for step in 1 .. STEPS:
          checkpoint $(most, scale, step)
          let
            share = float(step) / float(STEPS)
            seen: Place = (13.0, share * most / scale)
            view = View(width: 390, height: most, seen: seen, scale: scale)
          # pa jbobatke cu gapru su'o le mumoi pagbu
          if share <= 0.8: check view.placeFree(most) == some(seen)  # `placeFree`
          if share >= 0.9: check view.placeFree(most).isNone


  test "Page that hears nothing of a keyboard leaves half of itself to it, while a person types":
    for most in HEIGHTS:
      for share in [0.55, 0.8, 0.9, 1.0]:
        checkpoint $(most, share)
        let
          seen: Place = (0.0, share * most)
          view = View(width: 390, height: most, seen: seen, scale: 1.0, is_guessing: true)
        # pa ni clani poi le samtci cu cusku cu jinga pa nu smadi
        check view.placeFree(most) == some(if share <= 0.8: seen else: (0.0, 0.5 * most))


  test "Largest height stays while a keyboard is open, and starts anew at each width":
    func grown(sizes: openArray[(float, float)]): float =
      ## le traji ni clani ba lo nu le papri cu cpacu ro se barda
      var largest: Largest
      for (width, height) in sizes: largest.grow(View(width: width, height: height))
      largest.height
    check grown([(390.0, 844.0)]) == 844
    check grown([(390.0, 844.0), (390.0, 450.0)]) == 844  # le sruri papri cu galfi le ni clani
    check grown([(390.0, 844.0), (844.0, 390.0)]) == 390  # le fonxa cu se carna
    check grown([(390.0, 844.0), (390.0, 450.0), (844.0, 200.0)]) == 390  # `grow`
    check grown([(1280.0, 800.0), (1000.0, 700.0)]) == 700  # pa canko na se carna
