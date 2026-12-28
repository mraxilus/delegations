## Hold probes that wait for page between their calls, as `suite_guards_page.nim` counts them.
##   Page asks its worker for rows once its button is pressed, and draws them in frame after answer.
##   `-d:is_never` waits for what never comes, and `-d:is_raising` ends in error after its wait.
##   `-d:is_doubting` raises as page is asked.
##   `-d:is_alone` keeps its promises from guard.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, dom]

import ../../src/tallier/probes


const ANSWERS = 3  ## Count answers that program waits for, one after another.


proc answers(): int {.importjs: "(globalThis.ANSWERS ?? 0)@".}
  ## Read how many answers came to page.

proc answered(): Future[void] {.importjs: "globalThis.answered(@)".}
  ## Give promise of page itself, which its next answer settles.

proc askSize() {.importjs: "globalThis.askSize(@)".}
  ## Ask page to watch size of its text, which its observer tells as time goes on.

proc isSized(): bool {.importjs: "globalThis.IS_SIZED@".}
  ## Tell whether that observer told size.

proc now(): float {.importjs: "performance.now()@".}
  ## Read clock of page, which stands still while program waits.

proc pressButton() {.apart.} = document.querySelector("button").click()
  ## Press button that asks worker.

proc drawAnswer() {.apart.} = passTime(16)
  ## Draw rows of answer that came.


proc step() {.async.} = discard
  ## Wait for nothing, as routine does that calls no page.


proc awaitAnswer(number: int) {.async.} =
  ## Wait in routine of its own, twice at once, as larger program does.
  proc isAnswered(): bool =
    ## Tell whether that answer came.
    when defined(is_doubting): raise newException(ValueError, "Question raised.")
    answers() == number and not defined(is_never)

  let answer = awaitPage(isAnswered)
  await awaitPage(proc (): bool = true)
  await answer
  doAssert answers() == number, "Wait must end once its own answer came, and not with other one."


proc drawLate() {.apart.} = passTime(16)
  ## Draw nothing more, in program that starts as first one ends.

proc drawLater() {.async.} =
  ## Wait once more, then draw.
  await awaitPage(proc (): bool = true)
  drawLate()


proc main() {.async.} =
  ## Press button, wait for its answer, and draw that, so often.
  await step()
  askSize()
  await awaitPage(proc (): bool = true)
  doAssert isSized(), "Wait must end after next picture, with which observers of page run."
  for number in 1..ANSWERS:
    pressButton()
    let started = now()
    if number == 2: await answered()
    else: await awaitAnswer(number)
    doAssert now() == started, "Clock of page must stand still while program waits."
    drawAnswer()
  when not defined(is_alone): followProgram drawLater()
  when defined(is_raising): raise newException(ValueError, "Probe raised after its wait.")


when isMainModule:
  when defined(is_alone): discard main()
  else: followProgram main()
