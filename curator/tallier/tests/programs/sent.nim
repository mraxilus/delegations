## Send input of person to page that `suite_guards_page.nim` writes: mouse, two fingers and keys.
##   `-d:is_unnamed` sends key that has no name here.
##   `-d:is_alone` keeps its promise from guard.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, dom]

import ../../src/tallier/probes


const (TURNS, STEPS) = (2, 10)  ## Count turns of each gesture, and moves of mouse in each.


proc main() {.async.} =
  ## Drag, pinch, type and move focus.
  when defined(is_unnamed): await sendKey("Fn")
  await sendMouse(Move, 100, 100)  # With no button down, so page makes nothing.
  for _ in 1..TURNS:
    probePage dragMouse:
      await sendMouse(Press, 100, 100)
      for step in 1..STEPS: await sendMouse(Move, 100 + 50 * float(step), 100)
      await sendMouse(Release, 600, 100)
    probePage pinchFingers:
      await sendTouch(Press, [(100.0, 100.0), (300.0, 300.0)])
      for step in 1..3:
        let moved = 20 * float(step)
        await sendTouch(Move, [(100 + moved, 100 + moved), (300 - moved, 300 - moved)])
      await sendTouch(Release, [])
  document.querySelector("#first").focus()
  for key in ["a", "b", "1", " ", "Backspace"]: await sendKey(key)
  await sendKey("C", is_shifted = true)
  let typed = $document.querySelector("#first").value
  doAssert typed == "ab1C", "Key must type itself; got `" & typed & "`."
  probePage moveFocus: await sendKey("Tab")
  probePage moveFocusBack: await sendKey("Tab", is_shifted = true)


when isMainModule:
  when defined(is_alone): discard main()
  else: followProgram main()
