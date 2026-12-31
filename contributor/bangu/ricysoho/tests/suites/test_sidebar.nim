## cipra lo nu smadi le stuzi be le se vasru be le mlana to `sidebar.nim` toi
##   .i `browser/suite_side.nim` cu cipra `fitSide` .e `toggleSide` ne'i lo samtci pe lo papri

{.experimental: "strictFuncs".}

import std/[options, unittest]

import ../../src/ricysoho/sidebar


const
  HEIGHTS = [320.0, 568.0, 844.0, 1080.0]  ## le ni clani be so'o canko
  SCALES = [1.0, 1.067, 2.0, 5.0]
    ## lo ni pa papri cu se barda pixra
    ##   .i le samtci pe `iOS` cu pilno `1.067` ca lo nu pa dacti poi se ciska cu ponse `15px`
  STEPS = 40  ## lo te kancu be lo pagbu be ro ni clani


func fitted(most: float): Fitting = result.grow(View(width: 390, height: most))
  ## le se morji be pa papri poi le traji ni clani be ke'a cu du `most`


suite "Internal: View above a keyboard":
  test "Card takes what a keyboard leaves, at each zoom, and the whole page without one":
    for most in HEIGHTS:
      for scale in SCALES:
        for step in 1 .. STEPS:
          checkpoint $(most, scale, step)
          let
            share = float(step) / float(STEPS)
            view = View(width: 390, height: most, seen: (13.0, share * most / scale), scale: scale)
            place = most.fitted.placeFree(view)
          # pa jbobatke cu gapru su'o le mumoi pagbu
          if share <= 0.8:
            check place == some((13.0, max(0.0, most - 13 - share * most / scale)))
          if share >= 0.9: check place.isNone


  test "Page that hears nothing of a keyboard leaves half of itself to it, while a person types":
    for most in HEIGHTS:
      for share in [0.55, 0.8, 0.9, 1.0]:
        checkpoint $(most, share)
        let
          height = share * most
          view = View(width: 390, height: height, seen: (0.0, height), scale: 1.0,
              is_guessing: true)
        # pa ni clani poi le samtci cu cusku cu jinga pa nu smadi
        check most.fitted.placeFree(view) ==
          some((0.0, if share <= 0.8: 0.0 else: height - 0.5 * most))


  test "Largest height stays while a keyboard is open, and each width keeps its own":
    func placed(sizes: openArray[(float, float)]): Option[Place] =
      ## le stuzi be le se vasru ba lo nu le papri cu cpacu ro se barda
      var fitting: Fitting
      for (width, height) in sizes:
        let view = View(width: width, height: height, seen: (0.0, height), scale: 1.0)
        fitting.grow(view)
        result = fitting.placeFree(view)
    let (whole, covered) = (none(Place), some((0.0, 0.0)))
    check placed([(390.0, 844.0)]) == whole
    check placed([(390.0, 844.0), (390.0, 450.0)]) == covered  # le sruri papri cu galfi le ni clani
    check placed([(390.0, 844.0), (844.0, 390.0)]) == whole  # le fonxa cu se carna
    check placed([(390.0, 844.0), (390.0, 450.0), (844.0, 200.0)]) == covered  # `grow`
    check placed([(390.0, 844.0), (844.0, 340.0), (390.0, 700.0)]) == covered  # `poses`
    check placed([(1280.0, 800.0), (1000.0, 650.0)]) == whole  # pa canko na se carna


  test "Touch tells how far the page moved up, and a page at another width is read anew":
    var fitting: Fitting
    let
      portrait = View(width: 390, height: 844, seen: (0.0, 844.0), scale: 1, is_guessing: true)
      landscape = View(width: 844, height: 390, seen: (0.0, 390.0), scale: 1, is_guessing: true)
    fitting.grow(portrait)
    fitting.readCorner((0.0, 100.0), is_guessing = false)
    fitting.readCorner((0.0, 40.0), is_guessing = true)
    check fitting.placeFree(portrait) == some((60.0, 422.0 - 60))
    fitting.grow(landscape)
    # le bartu papri cu ka'e muvdu le papri pu lo nu le degji cu pencu ri
    fitting.readCorner((0.0, 20.0), is_guessing = true)
    check fitting.placeFree(landscape) == some((0.0, 195.0))
    fitting.readCorner((0.0, 50.0), is_guessing = true)
    fitting.readCorner((0.0, 20.0), is_guessing = true)
    check fitting.placeFree(landscape) == some((30.0, 165.0))
    # le fonxa cu xruti
    #   .i le pu stuzi cu se morji
    fitting.grow(portrait)
    fitting.readCorner((0.0, 60.0), is_guessing = true)
    check fitting.placeFree(portrait) == some((40.0, 422.0 - 40))
