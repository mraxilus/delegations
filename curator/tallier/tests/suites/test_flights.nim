## Test that program and tally each do their work while exception flies, and that it arrives.
##   Nim holds exception in flag, and leaves routine after each call that finds flag set.
##     It shelters `finally` that can raise from that flag, and no destructor of item in list.
##     So each deed stands in destructor of such item, which dies as its list does.
##   Page has no such flag, and no destructor under Node, so this suite is native alone.

{.experimental: "strictFuncs".}

import std/[options, unittest]

import ../../src/tallier/[clocks, measures, readings, tallies]
import ./works


type  #  TODO: Document.
  Stage {.pure.} = enum Work  ## Define stage of suite.

  Deed {.pure.} = enum  ## Define what destructor does with tally.
    Nothing, Stage, StageRaising, Run, Batch, Act, ByHand, Opening, Named, Frame, Sum, Start, Stop

  Held = object  ## Define item that does one deed as it dies.
    deed: Deed

var  #  Hold tally of suite, and what its destructor did, global since destructor takes no more.
  TALLY_FLIGHT: Tally[Stage]
  WORKED = 0  ## Count work of program that ran: in deed, or after it where Nim lets it.


proc work() {.noinline.} =
  ## Do work of program that Nim cannot trust to raise nothing.
  inc WORKED


proc `=destroy`(held: Held) {.raises: [].} =
  ## Do deed of item.
  case held.deed
  of Deed.Nothing: discard
  of Deed.Stage:
    TALLY_FLIGHT.stage(Stage.Work):
      inc WORKED
  of Deed.StageRaising:
    TALLY_FLIGHT.stage(Stage.Work):
      work()
  of Deed.Run:
    TALLY_FLIGHT.run:
      inc WORKED
  of Deed.Batch:
    TALLY_FLIGHT.batch(Stage.Work, 1):
      inc WORKED
  of Deed.Act:
    TALLY_FLIGHT.act(Stage.Work):
      inc WORKED
  of Deed.ByHand:
    TALLY_FLIGHT.enter(Stage.Work)
    TALLY_FLIGHT.count(Stage.Work)
    TALLY_FLIGHT.leave(Stage.Work)
    inc WORKED
  of Deed.Opening:
    let opening = TALLY_FLIGHT.begin(Stage.Work)
    TALLY_FLIGHT.finish(opening)
    inc WORKED
  of Deed.Named:
    TALLY_FLIGHT.begin(Stage.Work)
    TALLY_FLIGHT.finish(Stage.Work)
    inc WORKED
  of Deed.Frame:
    TALLY_FLIGHT.frame
    TALLY_FLIGHT.skipFrame
    inc WORKED
  of Deed.Sum:  # Nim leaves after sum, as after each `try`, so nothing here can use it.
    inc WORKED
    discard TALLY_FLIGHT.mean(Unit.Run, Measure.Time)
    discard TALLY_FLIGHT.reading(Unit.Run)
  of Deed.Start:
    TALLY_FLIGHT.start
    inc WORKED
  of Deed.Stop:
    TALLY_FLIGHT.stop
    inc WORKED


proc hold(deed: Deed, is_raising: bool) {.noinline.} =
  ## End list whose item does that deed, while exception flies or while none does.
  var held = newSeq[Held](1)
  held[0].deed = deed
  if is_raising: raise newException(ValueError, "Suite has exception fly.")


proc isArriving(deed: Deed, is_raising: bool): bool =
  ## Tell whether exception reaches caller, as item with that deed dies.
  try: hold(deed, is_raising)
  except ValueError: return true



suite "Internal: Flights":
  setup:
    MS_SIMULATED = 0.0
    TALLY_FLIGHT.stop
    TALLY_FLIGHT.start
    WORKED = 0


  test "exception arrives, and deed does its work, whether tally measures or not":
    # Found by reviewer on 2026-12-28: sum in destructor ended flight, and its caller went on.
    for is_measuring in [false, true]:
      for deed in Deed:
        for is_raising in [false, true]:
          checkpoint $deed & ", measuring " & $is_measuring & ", raising " & $is_raising
          if is_measuring: TALLY_FLIGHT.start else: TALLY_FLIGHT.stop
          WORKED = 0
          check deed.isArriving(is_raising) == is_raising
          check WORKED == (if deed == Deed.Nothing: 0 else: 1)
          check TALLY_FLIGHT.isMeasuring == (
            case deed
            of Deed.Start: true
            of Deed.Stop: false
            else: is_measuring)


  test "each unit and stage that opens in flight closes there, and holds no later work":
    # Found by reviewer on 2026-12-28: stage stayed open, and took 50 ms of other work.
    for deed in [Deed.Stage, Deed.StageRaising, Deed.Run, Deed.Batch, Deed.Act, Deed.ByHand,
        Deed.Opening, Deed.Named]:
      checkpoint $deed
      TALLY_FLIGHT.stop
      TALLY_FLIGHT.start
      let unit =
        case deed
        of Deed.Run: some(Unit.Run)
        of Deed.Batch: some(Unit.Call)
        of Deed.Act, Deed.Opening, Deed.Named: some(Unit.Act)
        else: none(Unit)
      TALLY_FLIGHT.frame
      check deed.isArriving(is_raising = true)
      if unit.isSome: check TALLY_FLIGHT.len(unit.get) == 1
      MS_SIMULATED += 50.0
      TALLY_FLIGHT.frame
      let reading = TALLY_FLIGHT.reading(Unit.Frame).get
      check reading.whole[Measure.Time] == some(50.0)
      check reading.rest(Measure.Time) == some(50.0)
      check reading.rows[Stage.Work].calls == (
        case deed
        of Deed.Stage, Deed.StageRaising, Deed.Batch, Deed.Act: 1
        of Deed.ByHand: 2  # entered once, and counted once
        else: 0)


  test "counts go on after each deed that ran in flight":
    for deed in Deed:
      checkpoint $deed
      TALLY_FLIGHT.stop
      TALLY_FLIGHT.start
      check deed.isArriving(is_raising = true)
      TALLY_FLIGHT.start  # Deed can have stopped it, and else it goes on.
      TALLY_FLIGHT.act(Stage.Work): copyOnce()
      check TALLY_FLIGHT.reading(Unit.Act).get.whole[Measure.Copies] == some(1.0)
