## Send input of person to page that `suite_guards_page.nim` writes: mouse, two fingers and keys.
##   `-d:is_unnamed` sends key that has no name here, and `-d:is_nowhere` moves mouse to no place.
##   `-d:is_outside` presses beside window by mouse, and `-d:is_beside` by finger.
##   `-d:is_held` presses again with no release.
##   `-d:is_telling` ends by error that gives title of page, which keeps what page heard.
##   `-d:is_reaching` asks browser for what is no input.
##   `-d:is_alone` keeps its promise from guard.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, dom]

import ../../src/tallier/probes


const (TURNS, STEPS) = (2, 10)  ## Count turns of each gesture, and moves of mouse in each.


proc askVersion(): Future[void] {.importjs: "tallierSend('Browser.getVersion', {}@)".}
  ## Ask browser for what is no input.


proc main() {.async.} =
  ## Drag, pinch, press, tap, type and move focus.
  when defined(is_unnamed): await sendKey("Fn")
  when defined(is_nowhere): await sendMouse(Move, NaN, 0)
  when defined(is_outside): await sendMouse(Press, 50, 5_000)
  when defined(is_beside): await sendTouch(Press, [(100.0, 100.0), (-1.0, 100.0)])
  when defined(is_held):
    await sendMouse(Press, 100, 100)
    await sendMouse(Press, 100, 100, Right)
  when defined(is_reaching): await askVersion()
  await sendMouse(Move, 300, 100)  # With no button down, so page makes nothing.
  for _ in 1..TURNS:
    probePage dragMouse:
      await sendMouse(Press, 100, 100)
      for step in 1..STEPS: await sendMouse(Move, 100 + 50 * float(step), 100)
      await sendMouse(Release, 600, 100)
    probePage pinchFingers:
      await sendTouch(Press, [(100.0, 50.0), (300.0, 150.0)])
      for step in 1..3:
        let moved = 10 * float(step)
        await sendTouch(Move, [(100 + moved, 50 + moved), (300 - moved, 150 - moved)])
      await sendTouch(Release, [])
    probePage clickMouse:
      await sendMouse(Move, 40, 240)
      await sendMouse(Press, 40, 240)
      await sendMouse(Release, 40, 240)
    await sendMouse(Move, 300, 100)
  probePage dragRight:  # Page makes as many nodes for each move as number of button says.
    await sendMouse(Press, 100, 100, Right)
    for step in 1..STEPS: await sendMouse(Move, 100 + 50 * float(step), 100)
    await sendMouse(Release, 600, 100)
  probePage turnWheel:
    await sendWheel(100, 100, 120)
    await sendWheel(100, 100, -120)
  for _ in 1..TURNS:
    probePage tapFinger:
      await sendTouch(Press, [(240.0, 240.0)])
      await sendTouch(Release, [])
  document.querySelector("#first").focus()
  await awaitPage(proc (): bool = true)  # Browser tells of new focus by itself.
  for key in ["a", "b", "1", " ", "Backspace", "Enter"]: await sendKey(key)
  probePage typeCapital: await sendKey("c", is_shifted = true)
  let typed = $document.querySelector("#first").value
  doAssert typed == "ab1\nC", "Key must type itself; got `" & typed & "`."
  await sendKey(Press, "w")
  probePage holdKey: document.querySelector("#tap").click()
  await sendKey(Release, "w")
  probePage letKey: document.querySelector("#tap").click()
  probePage moveFocus: await sendKey("Tab")
  probePage moveFocusBack: await sendKey("Tab", is_shifted = true)
  when defined(is_telling): raise newException(ValueError, $document.title)


when isMainModule:
  when defined(is_alone): discard main()
  else: followProgram main()
