## Draw one frame of each work, with faults that build names, for inspection to count.
##   Inspection runs program once and to its end, so faults are define, and each set is one build.
##   Each routine names its module, so one program holds every work, and reader tells them apart.
##   `../test_works_inspected.nim` works out steps of same frame, so its time and query stand there
##       too.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strutils

import ../../src/works


const  #  Fix faults that each work takes, and count of texts; sheet and points have their own.
  FAULTS_DRAWN {.define: "works.faults".} = ""  ## Name faults, with `+` between two; none is lean.
  TEXTS_DRAWN {.define: "works.texts".} = TEXTS_LIVE


var STUDIO_FRAME: Studio  ## Hold works in global, since their size would cross stack.


proc main() =
  ## Draw one frame of each work, from its opening on.
  var faults: Faults
  for name in FAULTS_DRAWN.split('+'):
    if name.len > 0: faults.incl parseEnum[Fault](name)
  STUDIO_FRAME.prepare
  for work in WorkDrawn.low..WorkDrawn.high: STUDIO_FRAME.draw(work, 1 / 60, [], faults, false)
  when not defined(js):  # Program in terminal alone searches texts.
    var texts = initTexts(TEXTS_DRAWN)
    texts.draw(["rose"], faults)

when isMainModule: main()
