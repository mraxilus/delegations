## Hold probes that guard counts in page of `acted.nim`, with flags that spoil them in one way each.
##   `-d:is_idle` leaves marked routine uncalled, `-d:is_nested` calls one inside other.
##   `-d:is_raising` ends in error, and `-d:is_bare` marks nothing.
##   `-d:is_late` draws one frame once message came, which is after program ended.
##   `-d:is_async` marks routine that waits for page, and so does `-d:is_waiting`, by other order.
##   `-d:is_endless` never ends, for test that stops it, and `-d:is_greedy` takes memory until its
##       page is gone.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/dom

import ../../src/tallier/probes

proc drawFrame() {.apart.} = passTime(16)
  ## Draw one frame, as each 16 milliseconds do.

proc pressButton() {.apart.} = document.querySelector("button").click()
  ## Press button that adds row.

when defined(is_idle):
  proc neverRun() {.apart.} = passTime(1)
    ## Stand marked, with nobody to call it.


when defined(is_async) or defined(is_waiting):
  import std/asyncjs

  when defined(is_async):
    proc drawLater() {.apart, async.} = drawFrame()
      ## Draw frame in routine that can wait.
  else:
    proc drawLater() {.async, apart.} = drawFrame()
      ## Draw frame in same routine, whose marks stand other way round.


when defined(is_nested):
  proc drawTwice() {.apart.} =
    ## Draw two frames, each by routine that is marked too.
    for _ in 0..<2: drawFrame()


proc awaitMessage(work: proc ()) {.importjs:
    "((work) => { const { port1, port2 } = new MessageChannel(); port1.onmessage = work; " &
    "port2.postMessage(0); })(#)".}
  ## Do work once message came, as program does that awaits page.


proc main() =
  ## Draw frames that person sees, then press button.
  when not defined(is_bare):
    for _ in 0..<11: drawFrame()
    for _ in 0..<3: pressButton()
  when defined(is_idle):
    if document.body == nil: neverRun()
  when defined(is_nested): drawTwice()
  when defined(is_async) or defined(is_waiting): discard drawLater()
  when defined(is_late): awaitMessage(drawFrame)
  when defined(is_endless):
    while true: passTime(16)
  when defined(is_greedy):
    var lists: seq[seq[int]]
    while true: lists.add newSeq[int](100_000)
  when defined(is_raising): raise newException(ValueError, "Probe raised on purpose.")


when isMainModule: main()
