## Run `Exceedance` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import std/sequtils

import ./fixtures
import ../../src/pga_visualiser/[exceedance, timings]

const  #  Fix frames that suite draws, and widths it places reference lines in.
  WIDTH_PLOT = 410.0  ## Stand for window's panel, about width of page's drawer too.
  WIDTHS_LABEL = [18.0, 18.0, 18.0, 24.0, 24.0, 30.0, 30.0, 36.0]
    ## Give wider label of each line, in order of `LINES_REFERENCE`.
  WIDTH_RULES = 24.0  ## Give widest label of rules, which stand at left edge.

func sharesCounted(times: openArray[float]): array[BUCKETS, float] =
  ## Count share of frames at duration of each bucket or over, as tally does.
  for bucket, duration in DURATIONS:
    result[bucket] = float(times.countIt(it >= duration)) / float(times.len)



suite "Exceedance":
  test "reference lines rise in duration, and each band closes at one of them":
    for index in 1..LINES_REFERENCE.high:
      check LINES_REFERENCE[index].milliseconds > LINES_REFERENCE[index-1].milliseconds
    # Band of duration just under line is band that line closes, and line itself opens next.
    for index, line in LINES_REFERENCE:
      check speedAt(line.milliseconds - 0.01) == line.speed
      let after = if index < LINES_REFERENCE.high: LINES_REFERENCE[index+1].speed else: Speed.Poor
      check speedAt(line.milliseconds) == after
    check speedAt(0.0) == Speed.Fast
    check speedAt(5000.0) == Speed.Poor
    # Frame at floor of project is good no more, and one at its fast line is fast no more.
    check speedAt(1000.0 / RATE_FRAME_LEAST) == Speed.Fair
    check speedAt(1000.0 / RATE_FRAME_FAST) == Speed.Good


  test "curve spans fastest frame to slowest, and no frame gives it no span":
    let empty: array[BUCKETS, float] = default(array[BUCKETS, float])
    check span(empty).isNone
    check tail(empty) == 0.0
    let shares = sharesCounted([4.2, 8.1, 8.4, 33.6])
    # Shares hold every frame up to 4.0 ms, and one of four up to 33.5.
    check span(shares) == some((first: 8, last: 67))
    check shares[8] == 1.0
    check shares[9] == 0.75
    # One frame alone spans one bucket, and slowest bucket holds frame past last line.
    check span(sharesCounted([16.0])) == some((first: 32, last: 32))
    check span(sharesCounted([5000.0])).get.last == BUCKETS - 1


  test "tail is duration that one frame in hundred reaches":
    var times = newSeqWith(990, 8.0)
    for _ in 0..<10: times.add 40.0
    check tail(sharesCounted(times)) == 40.0  # Ten of thousand is one in hundred.
    times[^1] = 8.0
    check tail(sharesCounted(times)) == 8.0  # Nine are fewer.


  test "axis takes its first extent at once, waits, then glides without passing it":
    # Clock of scripted run opens at zero, so first ease there counts as any other.
    var opened = Axis()
    opened.ease(40.0, 0.0)
    opened.ease(200.0, 0.0)
    opened.ease(200.0, 500.0)
    check opened.milliseconds in 40.0..200.0 and opened.milliseconds > 40.0

    var axis = Axis()
    axis.ease(40.0, 1000.0)
    check axis.milliseconds == 40.0
    check not axis.is_gliding
    # Difference inside deadband never starts wait.
    axis.ease(40.5, 1016.0)
    check axis.since_restless.isNone
    check axis.milliseconds == 40.0
    # Spike that goes away within wait leaves axis where it stood.
    axis.ease(200.0, 1032.0)
    axis.ease(200.0, 1332.0)
    check axis.milliseconds == 40.0
    axis.ease(40.0, 1348.0)
    check axis.since_restless.isNone
    # One that stays moves it, each step nearer, and it stops inside deadband.
    var
      now = 2000.0
      before = axis.milliseconds
      frames_glided = 0
    axis.ease(200.0, now)
    while now < 6000.0:
      now += 16.0
      axis.ease(200.0, now)
      check axis.milliseconds in before..200.0
      if axis.is_gliding: inc frames_glided
      # No frame takes tenth of way that is left, so change reads as glide and no jump.
      check axis.milliseconds - before <= 0.1 * (200.0 - before)
      before = axis.milliseconds
    check frames_glided > 0
    check not axis.is_gliding
    check abs(axis.milliseconds - 200.0) <= 0.02 * axis.milliseconds


  test "axis holds slowest frame, and never closes in on fast ones":
    check extentWanted(0) == MILLISECONDS_AXIS_LEAST
    check extentWanted(BUCKETS - 1) >= 1000.0
    for bucket in 0..<BUCKETS:
      check extentWanted(bucket) >= float(bucket + 1) * MILLISECONDS_BUCKET
    # Line of 30 stands on narrowest axis, with room beside it.
    check 1000.0 / 30.0 < MILLISECONDS_AXIS_LEAST


  test "each scale rises from foot to top, and log scale spends third of plot on each decade":
    for is_logarithmic in [false, true]:
      check heightAt(0.0, is_logarithmic) == 0.0
      check abs(heightAt(1.0, is_logarithmic) - 1.0) < 1e-9
      var before = 0.0
      for step in 1..200:
        let height = heightAt(float(step) / 200.0, is_logarithmic)
        check height > before or height == 1.0
        before = height
      # Each rule stands on plot, in rising order, and foot alone goes without label.
      var above = -1.0
      for rule in rules(is_logarithmic):
        let height = heightAt(rule.share, is_logarithmic)
        check height > above and height <= 1.0 + 1e-9
        check (rule.label.len == 0) == (rule.share == 0.0)
        above = height
      check abs(above - 1.0) < 1e-9
    for (share, height) in [(0.9, 1.0 / 3.0), (0.99, 2.0 / 3.0), (0.999, 1.0)]:
      check abs(heightAt(share, is_logarithmic = true) - height) < 1e-9


  test "reference line gives way to slower one and to labels of rules, and none is drawn off plot":
    # Walk extents from narrowest axis to widest, since each crowds lines another way.
    for step in 0..200:
      let
        extent = MILLISECONDS_AXIS_LEAST + 5.0 * float(step)
        placed = place(WIDTHS_LABEL, WIDTH_PLOT, extent, WIDTH_RULES)
      var
        x_before = -Inf
        slowest_reached = -1
      for index, line in LINES_REFERENCE:
        if line.milliseconds <= extent: slowest_reached = index
        if not placed[index].is_shown: continue
        check line.milliseconds <= extent
        check placed[index].x in 0.0..WIDTH_PLOT+0.5
        let
          reach = WIDTHS_LABEL[index] + PIXELS_HALO
          ink_left = if placed[index].is_label_left: placed[index].x - reach else: placed[index].x
        check ink_left > x_before
        check ink_left > WIDTH_RULES
        x_before = if placed[index].is_label_left: placed[index].x else: placed[index].x + reach
      # Slowest line that axis reaches always stands.
      check placed[slowest_reached].is_shown
    # Every line up to 30 stands on narrowest axis, as healthy session shows.
    let healthy = place(WIDTHS_LABEL, WIDTH_PLOT, MILLISECONDS_AXIS_LEAST, WIDTH_RULES)
    check healthy.mapIt(it.is_shown) == [true, true, true, true, false, false, false, false]


  test "label of reference line at right edge stands left of it":
    let placed = place(WIDTHS_LABEL, WIDTH_PLOT, 1000.0 / 15.0, WIDTH_RULES)
    check placed[4].is_shown and placed[4].is_label_left
    check placed[3].is_shown and not placed[3].is_label_left
