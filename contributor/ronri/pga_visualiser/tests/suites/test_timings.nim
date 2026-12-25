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


  test "walk over objects opens each stage once for each run of one kind, and counts each object":
    # Runs of one, two and three objects, then kind that emits nothing between two runs.
    const kinds = [
      Case.PointAt, Case.PointToward, Case.LineThrough, Case.PointAt, Case.PointAt,
      Case.PointAt, Case.Nothing, Case.PointAt, Case.PlaneOn, Case.PlaneEverywhere,
    ]
    TALLY_FRAME.start(is_counting = false)
    TALLY_FRAME.frame()
    var open = none(Stage)
    for kind in kinds: open.turnTo(kind.toStage)
    open.turnTo(none(Stage))
    check open.isNone
    TALLY_FRAME.frame()
    let reading = TALLY_FRAME.reading(Unit.Frame)
    TALLY_FRAME.stop()
    check reading.isSome
    # Each object counts once, whether it opened stage or found it open.
    check reading.get.rows[Stage.Points].calls == 6
    check reading.get.rows[Stage.Lines].calls == 1
    check reading.get.rows[Stage.Planes].calls == 1
    check reading.get.rows[Stage.Sky].calls == 1
    check reading.get.rows[Stage.Selected].calls == 0
    # Nothing that walk opened is left open: later work falls in no stage.
    check reading.get.rows[Stage.Scene].calls == 0


  test "short mean covers one frame at least, and never more than tally keeps":
    TALLY_FRAME.start(is_counting = false)
    check framesRecent() == 1
    for _ in 0..3: TALLY_FRAME.frame()
    check framesRecent() in 1..3
    TALLY_FRAME.stop()
