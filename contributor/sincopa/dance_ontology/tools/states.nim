## Write `couple/states.md`: what couple model says of each state that couple can hold.
##   Instrument run, and not build: it stands each state and walks each half turn between them.
##     Law of `tests/test_states.nim` asks same map live, and holds this file to it.

{.experimental: "strictFuncs".}

import std/os

import ../couple/[map, states]


const PATH = currentSourcePath.parentDir / ".." / "couple" / "states.md"  ## Locate report.


proc main() =
  ## Make map, and write it.
  let map = surveyed(states.states())
  writeFile(PATH, map.report(map.layings, map.foldings))


when isMainModule: main()
