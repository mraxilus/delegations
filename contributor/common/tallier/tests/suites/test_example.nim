## Test that example of `README.md` runs as it stands there, since importer copies it.

{.experimental: "strictFuncs".}

import std/[macros, options, os, strutils, unittest]

import ../../src/tallier
import ../../src/tallier/[clocks, probes]


const README = staticRead(currentSourcePath().parentDir.parentDir.parentDir / "README.md")
  ## Hold text of `README.md` as suite was built.


macro runExample(): untyped =
  ## Emit first block of Nim in `README.md`, without its imports, which stand above.
  const mark = "```nim\n"
  let
    first = README.find(mark) + mark.len
    lines = README[first..<README.find("```", first)].splitLines
  doAssert lines[0] == "import std/options" and lines[1] == "import tallier",
    "Example must open with its two imports; got `" & lines[0] & "` and `" & lines[1] & "`."
  parseStmt(lines[2..^1].join("\n"))


macro runLibrary(): untyped =
  ## Emit block of Nim in `README.md` that times operations of library, without its import.
  const mark = "import tallier/probes\n\ntype Operation "
  let first = README.find(mark)
  doAssert first >= 0, "README must hold example of library; got none that opens `" & mark & "`."
  parseStmt(README[first+"import tallier/probes\n".len ..< README.find("```", first)])


var
  CALLS = 0  ## Count routines of importer that example ran, global since they stand for work.
  CALLS_WEDGE = 0  ## Count calls of operation that example of library times.


proc draw() = inc CALLS
  ## Stand for drawing of importer.
proc undo() = inc CALLS
  ## Stand for act of importer.
func `∧`(a, b: float): float =
  ## Stand for operation of library.
  {.cast(noSideEffect).}:
    inc CALLS_WEDGE
    MS_SIMULATED += 0.5
  a * b
func unitize(a: float): float =
  ## Stand for operation that takes longer.
  {.cast(noSideEffect).}: MS_SIMULATED += 2.0
  a


suite "Internal: Example":
  test "example of README runs, and reads frame that it closed":
    # Found by reviewer on 2026-12-24: it closed no frame, so its last lines raised.
    const objects = 7
    runExample()
    check CALLS == 2
    check frame.rows[Stage.Classified].calls == objects
    check frame.rows[Stage.Draw].calls == 1


  test "example of library runs each batch, and reads one operation alone":
    MS_SIMULATED = 0.0
    runLibrary()
    check CALLS_WEDGE == 31 * 1000
    check ms_wedge == 0.5
    check TALLY_LIBRARY.median(Unit.Call, Operation.Unitize, Measure.Time) == some(2_000.0)
    check not TALLY_LIBRARY.isMeasuring
