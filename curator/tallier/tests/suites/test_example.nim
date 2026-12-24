## Test that example of `README.md` runs as it stands there, since importer copies it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[macros, options, os, strutils, unittest]

import ../../src/tallier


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


var CALLS = 0  ## Count routines of importer that example ran, global since they stand for work.


proc draw() = inc CALLS
  ## Stand for drawing of importer.
proc undo() = inc CALLS
  ## Stand for act of importer.


suite "Internal: Example":
  test "example of README runs, and reads frame that it closed":
    # Found by reviewer on 2026-12-24: it closed no frame, so its last lines raised.
    const objects = 7
    runExample()
    check CALLS == 2
    check frame.rows[Stage.Classified].calls == objects
    check frame.rows[Stage.Draw].calls == 1
