## Draw one frame of each work, in form that build names, for inspection to count.
##   Inspection runs program once and to its end, so form is define, and each form is one build.
##   Each routine names its module, so one program holds every work, and reader tells them apart.
##   `../test_works_inspected.nim` works out steps of same frame, so its time and query stand there
##       too.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strutils

import ../../src/works


const  #  Fix form that each work takes, and count of texts; sheet and points have their own.
  FORM_DRAWN {.define: "works.form".} = "Lean"
  TEXTS_DRAWN {.define: "works.texts".} = TEXTS_LIVE


var STUDIO_FRAME: Studio  ## Hold works in global, since their size would cross stack.


proc main() =
  ## Draw one frame of each work, from its opening on.
  const form = parseEnum[Form](FORM_DRAWN)
  STUDIO_FRAME.prepare
  for work in WorkDrawn.low..WorkDrawn.high: STUDIO_FRAME.draw(work, 1 / 60, [], form, false)
  when not defined(js):  # Program in terminal alone searches texts.
    var texts = initTexts(TEXTS_DRAWN)
    texts.draw(["rose"], form)

when isMainModule: main()
