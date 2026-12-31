## Hold one count between two moments, in which page gets its answer and draws it in same turn.
##   Page is busy from press of its button until it drew, as `suite_guards_page.nim` writes it.
##   `-d:is_nested` presses by marked routine, inside count that is open.
##   `-d:is_twice` opens one count twice, before first one ended.
##   `-d:is_open` ends program while count is open, and `-d:is_late` opens one after its end.
##   `-d:is_alone` starts helper that waits, and that nobody follows.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, dom]

import ../../src/tallier/probes


const ANSWERS = 4  ## Count answers that program waits for, one after another.


proc pressButton() = document.querySelector("button").click()
  ## Press button that asks worker.

proc pressMarked() {.apart.} = pressButton()
  ## Press it as probe of its own.

proc drawMore() {.apart.} =
  ## Draw by script of program itself, once no count of page is open.
  document.body.appendChild(document.createElement("p"))

proc drawOwn() = document.body.appendChild(document.createElement("p"))
  ## Draw by script of program inside count of page, whose block takes name of this routine.

proc passTurn(): Future[void] {.importjs: "scheduler.postTask(() => {}@)".}
  ## Give promise that browser settles once script of program ended.

proc isBusy(): bool =
  ## Tell whether page waits for its answer.
  document.querySelector("button").getAttribute("aria-busy") == "true"


proc leaveEarly() =
  ## Leave block of count in each way that language has; count closes each time.
  for turn in 1..3:
    try:
      probePage leaveBlock:
        if turn == 1: continue
        if turn == 2: raise newException(ValueError, "Left block.")
        return
    except ValueError: discard


proc passNever(): Future[void] {.importjs: "new Promise(() => {}@)".}
  ## Give promise that nothing settles.

proc holdCount() {.async.} =
  ## Hold count open over one picture of browser, or for good.
  probePage askPage:
    when defined(is_open): await passNever() else: await awaitPage(proc (): bool = true)


proc main() {.async.} =
  ## Count each answer from press to drawing.
  for _ in 1..ANSWERS:
    probePage drawAnswer:
      when defined(is_nested): pressMarked() else: pressButton()
      await awaitPage(proc (): bool = not isBusy())
  drawMore()
  probePage drawOwn: drawOwn()
  leaveEarly()
  when defined(is_twice):
    followProgram holdCount()
    followProgram holdCount()
  when defined(is_open) or defined(is_alone): discard holdCount()


proc drawLate() {.async.} =
  ## Open count in later turn, of which guard hears nothing.
  await passTurn()
  probePage drawAnswer: pressButton()


when isMainModule:
  when defined(is_late): discard drawLate()
  else: followProgram main()
