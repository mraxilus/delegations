## Run `Timings` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import tallier
import ./fixtures
import ../../src/pga_visualiser/timings



suite "Timings":
  test "placing an object charges its time to the placing side, whichever way it leaves":
    # As found by library-share study (repository issue 553):
    #   With every object of demo placed, placing side read 0.000 ms of 5.0 ms.
    #     It read so as each answer returned past closing read of clock.
    #   Domain is every exit of placing:
    #     Point at place and on horizon.
    #     Line through place and across sky.
    #     Plane on place and everywhere.
    #     No geometry at all.
    #   Limit under any time counts each stretch that closed, whatever clock read.
    let exits = [
      ("point at a place", POINTS[0], Case.PointAt),
      ("point on the horizon", ⊖LINES[0], Case.PointToward),
      ("line through a place", LINES[0], Case.LineThrough),
      ("line across the sky", ⊖PLANES[0], Case.LineAcross),
      ("plane on a place", PLANES[0], Case.PlaneOn),
      ("plane everywhere", ⊖(POINTS[10] ∧ PLANES[0]), Case.PlaneEverywhere),
      ("no geometry", 1.0 + POINTS[0], Case.Nothing),
    ]
    for (exit, geometry, expected) in exits:
      checkpoint exit
      TALLY_SIDE.start(ms_limit = -1.0, is_counting = false)
      TALLY_SIDE.frame()
      var placed = Placement()
      for _ in 0..<SAMPLES:
        placed.placeInto(geometry, none(Position))
      TALLY_SIDE.frame()
      let reading = TALLY_SIDE.reading(Unit.Frame)
      TALLY_SIDE.stop()
      check placed.kind == expected
      check reading.isSome
      check reading.get.rows[Side.Placing].calls_over == SAMPLES
      check reading.get.rows[Side.Emitting].calls == 0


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


  test "each front-end lists the stage above each stage that it lists, and each stage has one":
    check STAGES_PAGE + STAGES_WINDOW == {Stage.low..Stage.high}
    for stages in [STAGES_PAGE, STAGES_WINDOW]:
      for stage in stages:
        if stage.parent.isSome: check stage.parent.get in stages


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
    for kind in kinds: open.turnTo(LUT_STAGE_BY_CASE[kind])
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


  test "an act keeps its newest time while the panel is open, and a shut panel forgets it":
    # Fault: act that ran with panel shut, or in opening before, stood in row of this one.
    check MILLISECONDS_ACT == default(array[Act, Option[float]])
    beginAct(Act.Undo)
    finishAct(Act.Undo)
    check MILLISECONDS_ACT[Act.Undo].isNone  # Nobody reads, so nothing is timed.
    measureActs(true)
    for act in Act: check MILLISECONDS_ACT[act].isNone
    finishAct(Act.Load)
    check MILLISECONDS_ACT[Act.Load].isNone  # None of that kind runs.
    # Press came long before its handler, and act takes that wait in.
    const wait = 1.0e6  # Longer than whole run, in ms, so no slow machine reaches it.
    beginAct(Act.Undo, ms_from = nowMilliseconds() - wait)
    finishAct(Act.Undo)
    check MILLISECONDS_ACT[Act.Undo].get >= wait
    # Newest one stands, and other kind that overlaps it keeps its own.
    beginAct(Act.List)
    beginAct(Act.Undo)
    finishAct(Act.Undo)
    check MILLISECONDS_ACT[Act.Undo].get < wait
    finishAct(Act.List)
    check MILLISECONDS_ACT[Act.List].isSome
    check MILLISECONDS_ACT[Act.Save].isNone
    measureActs(false)
    for act in Act: check MILLISECONDS_ACT[act].isNone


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
