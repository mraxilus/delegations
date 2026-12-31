## Test what module of probes refuses where no guard of page builds program.

{.experimental: "strictFuncs".}

import std/unittest

import ../../src/tallier/probes



suite "Internal: Probes":
  test "routine that page alone can run is refused, with probe of any program beside it":
    check compiles(block: probe addOne: discard 1 + 1)
    check not compiles(block: probePage addOne: discard 1 + 1)
    check not compiles(block: probeLoad openPage)
    check not compiles(passTime(16))
    check not compiles(awaitPage(proc (): bool = true))
    check not compiles(followProgram(0))
    check not compiles(sendMouse(Press, 1, 1))
    check not compiles(sendTouch(Release, []))
    check not compiles(sendWheel(1, 1, 100))
    check not compiles(sendKey("Tab"))
    check not compiles(sendKey(Press, "Tab"))
