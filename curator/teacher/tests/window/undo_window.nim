## Hold that person undoes and redoes each pick of window, by keys that page takes too.

{.experimental: "strictFuncs".}

import std/unittest

import glazier/sdl3 except Event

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
