## Scroll page by key and by finger, and choose from its list, as `suite_guards_page.nim` writes it.
##   Each act must end with its input, so nothing of it falls into next count.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, dom]

import ../../src/tallier/probes


const (STEPS, PIXELS, PICTURES) = (10, 40, 20)
  ## Count moves of finger with pixels of each, and pictures over which page must then stand still.


proc scrolled(): float {.importjs: "scrollY@".}
  ## Tell how far page scrolled.


proc requireStill(before: float) {.async.} =
  ## Raise where page stands as before, or where it still scrolls after its input.
  let at = scrolled()
  for _ in 1..PICTURES: await awaitPage(proc (): bool = true)
  doAssert at > before and scrolled() == at,
    "Page must scroll within its input; got `" & $before & "`, `" & $at & "`, then `" &
      $scrolled() & "`."


proc main() {.async.} =
  ## Scroll by key, then by finger, then choose second line of list.
  var before = scrolled()
  probePage turnPage: await sendKey("PageDown")
  await requireStill(before)
  before = scrolled()
  probePage dragPage:
    await sendTouch(Press, [(200.0, 700.0)])
    for step in 1..STEPS: await sendTouch(Move, [(200.0, 700 - float(PIXELS * step))])
    await sendTouch(Release, [])
  await requireStill(before)
  # Browser takes first half of one step to tell drag from tap.
  let moved = scrolled() - before
  doAssert moved in float(PIXELS * STEPS - PIXELS div 2)..float(PIXELS * STEPS),
    "Page must follow finger; got `" & $moved & "`."
  probePage chooseLine:
    await sendMouse(Press, 20, 10)
    await sendMouse(Release, 20, 10)
    await sendKey("ArrowDown")
    await sendKey("Enter")
  let chosen = $document.querySelector("select").value
  doAssert chosen == "second", "Key must choose line; got `" & chosen & "`."


when isMainModule: followProgram main()
