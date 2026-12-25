## Run `Timings` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import tallier
import ./fixtures
import ../../src/pga_visualiser/timings



suite "Timings":
  test "placing an object charges its time to the placing side, whichever way it leaves":
    # As found by library-share study (repository issue 553):
    #   With every object of demo placed, placing side read 0.000 ms of 5.0 ms.
    #     It read so as each answer returned inside `timed`.
    #   Domain is every exit of placing:
    #     Point at place and on horizon.
    #     Line through place and across sky.
    #     Plane on place and everywhere.
    #     No geometry at all.
    #   Each from clear totals, so exit never charged reads exactly zero.
    #   Each placed `SAMPLES` times, so clock of either backend ticks within it.
    let exits = [
      ("point at a place", POINTS[0], Case.PointAt),
      ("point on the horizon", ⊖LINES[0], Case.PointToward),
      ("line through a place", LINES[0], Case.LineThrough),
      ("line across the sky", ⊖PLANES[0], Case.LineAcross),
      ("plane on a place", PLANES[0], Case.PlaneOn),
      ("plane everywhere", ⊖(POINTS[10] ∧ PLANES[0]), Case.PlaneEverywhere),
      ("no geometry", 1.0 + POINTS[0], Case.Nothing),
    ]
    setTallying(true)
    for (exit, geometry, expected) in exits:
      checkpoint exit
      openFrameTimings()
      var placed = Placement()
      for _ in 0..<SAMPLES:
        placed.placeInto(geometry, none(Position))
      check placed.kind == expected
      check spentOn(Side.Placing) > 0.0


  test "a timed stretch that leaves before its end fails to build":
    # Leaving skips closing clock read, so stretch is never charged, and nothing says so.
    check not compiles(block:
      proc leaving() =
        ## Leave timed stretch by `return`, which build refuses.
        timed(Side.Placing): return
      leaving())
    check not compiles(block:
      proc leaving() =
        ## Leave timed stretch by `break` of loop outside it, which build refuses.
        for index in 0..<2:
          timed(Side.Placing): break
      leaving())
    check not compiles(block:
      proc leaving() =
        ## Leave timed stretch by `break` of block outside it, which build refuses.
        block outer:
          timed(Side.Placing):
            for index in 0..<2: break outer
      leaving())
    # Stretch may still leave block or loop of its own.
    check compiles(block:
      proc staying() =
        ## Leave block and loop of its own inside timed stretch, which build allows.
        timed(Side.Placing):
          block answered:
            for index in 0..<2: continue
            break answered
      staying())


  test "stages stand in list as tree, each one right under stage that holds it":
    # Panel lists stages in this order and indents by depth, so rows read as tree only then.
    for stage in Stage:
      let above = stage.parent
      if above.isNone:
        check stage.depth == 0
        continue
      check stage.depth == above.get.depth + 1
      check above.get < stage
      for between in Stage:
        if above.get < between and between < stage: check between.depth > above.get.depth


  test "walk over objects opens and closes one stage for each run of a kind, and counts objects":
    # Runs of one, two and three objects, then kind that emits nothing between two runs.
    const
      kinds = [
        Case.PointAt, Case.PointToward, Case.LineThrough, Case.PointAt, Case.PointAt,
        Case.PointAt, Case.Nothing, Case.PointAt, Case.PlaneOn, Case.PlaneEverywhere,
      ]
      (objects_points, runs_points) = (6, 3)
    # Limit under any time counts each stretch that closed, whatever clock read.
    TALLY_FRAME.start(ms_limit = -1.0, is_counting = false)
    TALLY_FRAME.frame()
    var open = none(Stage)
    for kind in kinds: open.turnTo(kind.toStage)
    open.turnTo(none(Stage))
    check open.isNone
    TALLY_FRAME.frame()
    let reading = TALLY_FRAME.reading(Unit.Frame)
    TALLY_FRAME.stop()
    check reading.isSome
    let rows = reading.get.rows
    # Each object counts once, whether it opened stage or found it open.
    check rows[Stage.Points].calls == objects_points
    # Stage closes once for each run: more would read clock for each object, none leaves it open.
    check rows[Stage.Points].calls_over == runs_points
    for stage in [Stage.Lines, Stage.Planes, Stage.Sky]:
      check rows[stage].calls == 1
      check rows[stage].calls_over == 1


  test "short mean covers the newest frames that fill its span, and one frame at least":
    check framesRecent(newSeq[float]()) == 1
    check framesRecent([250.0]) == 1
    # Four frames of 50 ms fill 200 ms, and older ones stay out.
    check framesRecent([50.0, 50.0, 50.0, 50.0, 50.0, 50.0, 50.0, 50.0, 50.0, 50.0]) == 4
    # Newest one stands last, so slow old frame takes no place of quick new ones.
    check framesRecent([900.0, 60.0, 60.0]) == 3
    check framesRecent([60.0, 60.0, 900.0]) == 1
    # Ring that spans less than that counts whole.
    check framesRecent([8.0, 8.0, 8.0]) == 3


  test "slowest frame names each stage of a tenth of the program's own part, largest first":
    # Wait for display is most of calm frame, so share of whole frame would hide every stage.
    var milliseconds: array[Stage, float]
    milliseconds[Stage.Build] = 3.0
    milliseconds[Stage.Place] = 2.0  # Stands in time of `Build`, so it adds nothing.
    milliseconds[Stage.Hover] = 0.9
    milliseconds[Stage.Upload] = 1.0  # Holds tenth exactly.
    milliseconds[Stage.Ui] = 5.0
    milliseconds[Stage.Overlay] = 0.1
    milliseconds[Stage.Swap] = 90.0
    check milliseconds.millisecondsOwn =~ 10.0
    check milliseconds.stagesNamed == @[Stage.Ui, Stage.Build, Stage.Upload]

    # Frame that took no time names no stage, though each holds tenth of nothing.
    check default(array[Stage, float]).stagesNamed == newSeq[Stage]()
