## Hide menu that covers page, by marked routine, while pointer stands over it.
##   `suite_guards_page.nim` writes page that holds menu, and routines that show it and hide it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/asyncjs

import ../../src/tallier/probes


proc showMenu() {.importjs: "globalThis.showMenu(@)".}
  ## Show menu, whose text field takes focus.

proc hideMenu() {.importjs: "globalThis.hideMenu(@)".}
  ## Hide it, so pointer stands over text below it.

proc hideCounted() {.apart.} = hideMenu()
  ## Hide it inside count.

proc passNothing() {.apart.} = discard
  ## Do nothing, right after menu was hidden outside any count.


proc main() {.async.} =
  ## Hide menu in turns inside count and outside it, each time once browser drew it.
  await sendMouse(Move, 10, 10)
  for _ in 1..3:
    showMenu()
    await awaitPage(proc(): bool = true)
    hideCounted()
    showMenu()
    await awaitPage(proc(): bool = true)
    hideMenu()
    passNothing()


when isMainModule: followProgram main()
