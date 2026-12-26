## Write `couple/passages.json`: half turns and changes of height, joined at one pose of each state.
##   Instrument run, and not build: it makes map, and joins each passage, some minutes in all.
##     It reads `couple/rises.json`, so it runs after `rises` where that file changes.
##   Laws of `tests/test_passages.nim` prove each passage as file keeps it.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strformat]

import ../couple/[join, map, passages, rise, states]


const COUPLE = currentSourcePath.parentDir / ".." / "couple"  ## Locate folder of both files.


proc main() =
  ## Make map, join its passages, and write them.
  let passages = joined(surveyed(states.states()), readRises(readFile(COUPLE / "rises.json")))
  writeFile(COUPLE / "passages.json", passages.toJson)
  echo &"{passages.stations.len} stations, ",
    &"{passages.ways.countIt(it.kind == Kind.Turn)} half turns, ",
    &"{passages.ways.countIt(it.kind == Kind.Rise)} changes of height"


when isMainModule: main()
