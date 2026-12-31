## Count load of page beside one press of its button, as `suite_guards_page.nim` writes that page.
##   `-d:is_pressing` counts press alone, so test sees that count of load moves no other.
##   `-d:is_waiting` hands guard promise beside it, so program is one that waits.
##   `-d:is_twice` asks for load twice, and `-d:is_nested` asks inside other count.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, dom]

import ../../src/tallier/probes


proc pressButton() {.apart.} = document.querySelector("button").click()
  ## Press button, before program asks for load that ended long ago.


proc main() =
  ## Press, then ask for load.
  pressButton()
  when defined(is_nested):
    probePage askPage: probeLoad openPage
  elif not defined(is_pressing): probeLoad openPage
  when defined(is_twice): probeLoad openAgain


proc wait() {.async.} = await awaitPage(proc (): bool = true)
  ## Wait for one picture.


when isMainModule:
  main()
  when defined(is_waiting): followProgram wait()
