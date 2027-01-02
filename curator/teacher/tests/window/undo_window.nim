## Hold that person undoes and redoes each pick of window, by keys and buttons that page has too.

{.experimental: "strictFuncs".}

import std/[sequtils, unittest]

import glazier/sdl3 except Event

import ../../app/[timeline, undo_window]
import ./acts


proc testUndo*(bench: var Bench) =
  ## Hold steps, over picks by key and by wheel.
  test "undo and redo give each pick again, by each key that editors use":
    for (undo, redo, held, held_redo) in [
      (Scancode.KeyZ, Scancode.KeyY, MODIFIER_CONTROL, MODIFIER_CONTROL),
      (Scancode.KeyZ, Scancode.KeyZ, MODIFIER_CONTROL, MODIFIER_CONTROL or MODIFIER_SHIFT),
      (Scancode.KeyZ, Scancode.KeyZ, MODIFIER_COMMAND, MODIFIER_COMMAND or MODIFIER_SHIFT),
    ]:
      bench.press(Scancode.Digit1)
      bench.turnWheel(2)
      bench.step
      let first = PICKED.now
      bench.press(Scancode.Digit2)
      bench.turnWheel(1)
      bench.turnWheel(3)
      bench.step
      let last = PICKED.now
      check last.work == Work.Julia and last != first
      bench.press(undo, held)  # Turns of wheel are one step.
      bench.step
      check PICKED.work == Work.Julia and PICKED.turn == first.turns[Work.Julia]
      bench.press(undo, held)
      bench.step
      check PICKED.now == first
      bench.press(redo, held_redo)
      bench.press(redo, held_redo)
      bench.step
      check PICKED.now == last
      bench.press(redo, held_redo)  # Nothing stands past last step.
      bench.step
      check PICKED.now == last


  test "key with no Ctrl, and one with Alt too, go over no step":
    bench.press(Scancode.Digit3)
    bench.step
    let picks = PICKED.now
    for held in [0'u16, MODIFIER_SHIFT, MODIFIER_CONTROL or MODIFIER_ALT]:
      bench.press(Scancode.KeyZ, held)
      bench.step
      check PICKED.now == picks


  test "buttons go over steps as keys do, and each drag of slider is one":
    bench.openAnew
    let
      frame = bench.frame("turn")
      y = frame.middle.y
    var steps = @[PICKED.now]
    for (first, last) in [(60.0, 200.0), (250.0, 90.0)]:
      bench.holdButton(frame.x + first, y)
      for share in [0.3, 0.6, 1.0]:
        bench.movePointer(frame.x + first + share * (last - first), y)
        bench.step
      bench.holdButton(frame.x + last, y, is_down = false)
      bench.step(frames = 2)
      steps.add PICKED.now
    bench.click("picture", ord(Work.Lace))
    steps.add PICKED.now
    check steps.deduplicate.len == 4
    for way in Way:
      let order = (if way == Way.Undo: @[2, 1, 0, 0] else: @[1, 2, 3, 3])  # Button rests at end.
      for at in order:
        bench.click("undo", ord(way))
        check PICKED.now == steps[at]
    bench.openAnew


  test "button takes back turn of wheel, which no step holds yet, and redo then rests":
    bench.turnWheel(3)
    bench.step(frames = 2)
    check Way.Undo.isOpen and not Way.Redo.isOpen
    bench.click("undo", ord(Way.Undo))
    check PICKED.turn == 0 and Way.Redo.isOpen and not Way.Undo.isOpen
    bench.turnWheel(1)
    bench.step(frames = 2)
    check Way.Undo.isOpen and not Way.Redo.isOpen


  test "key that person holds at slider is one step, and each press of it is one":
    bench.openAnew
    for count in 1..3: bench.press(Scancode.Tab)  # Languages, pictures, slider.
    bench.step(frames = 2)
    var steps = @[PICKED.turn]
    for repeats in [8, 0]:
      for count in 0..repeats:
        bench.hold(Scancode.ArrowRight, is_repeated = count > 0)
        bench.step
      bench.letGo(Scancode.ArrowRight)
      bench.step(frames = 2)
      steps.add PICKED.turn
    check abs(steps[1] - 0.045) < 1e-9 and abs(steps[2] - 0.05) < 1e-9
    for at in [1, 0]:
      bench.click("undo", ord(Way.Undo))
      check PICKED.turn == steps[at]
    bench.openAnew
