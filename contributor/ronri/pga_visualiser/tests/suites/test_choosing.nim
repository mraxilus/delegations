## Hold list that field opens: its keys, its pointer and its place (`src/desktop/choosing.nim`).
##
## Authority is Chromium 161, by files that header of that module names. Rules were tried there on
##   real keys and mouse on 2026-12-31, and each value here is one that browser gave.

{.experimental: "strictFuncs".}

import std/[options, unittest]

when not defined(js):
  import ../../src/desktop/choosing


  const INKS = [cstring"Rose", "Copper", "Olive", "Jade", "Cobalt"]


  suite "Choosing":
    test "a key moves the choice by its own step, and stops at either end":
      for count in [1, 2, 5, 30]:
        for index in 0..<count:
          for is_open in [false, true]:
            let page = if is_open: 19 else: 3
            check index.step(count, Step.Up, is_open) == max(index - 1, 0)
            check index.step(count, Step.Down, is_open) == min(index + 1, count - 1)
            check index.step(count, Step.PageUp, is_open) == max(index - page, 0)
            check index.step(count, Step.PageDown, is_open) == min(index + page, count - 1)
            check index.step(count, Step.Home, is_open) == 0
            check index.step(count, Step.End, is_open) == count - 1


    test "a key across moves the choice of a shut list, and nothing in an open one":
      for index in 0..4:
        check index.step(5, Step.Left, is_open = false) == max(index - 1, 0)
        check index.step(5, Step.Right, is_open = false) == min(index + 1, 4)
        check index.step(5, Step.Left, is_open = true) == index
        check index.step(5, Step.Right, is_open = true) == index


    test "letters within a second join, and the first one typed again goes on":
      var typed = Letters()
      check typed.find('c', now = 1.0, index = 1, INKS) == 4  # Goes past choice that stands.
      check typed.find('c', now = 1.2, index = 4, INKS) == 1
      check typed.find('o', now = 1.4, index = 1, INKS) == 1  # No entry begins with `cco`.
      check typed.find('c', now = 3.0, index = 0, INKS) == 1
      check typed.find('o', now = 3.2, index = 1, INKS) == 1  # `co` holds choice that has it.
      check typed.find('b', now = 3.4, index = 1, INKS) == 4
      check typed.find('J', now = 9.0, index = 4, INKS) == 3  # Case is one.
      check typed.find('x', now = 19.0, index = 3, INKS) == 3
      # Letters past what is kept, and list with no entry, move nothing.
      for count in 0..99: check typed.find('z', now = 20.0, index = 2, INKS) == 2
      var blank = Letters()
      check blank.find('a', now = 0.0, index = 0, []) == 0


    test "keys move what the field shows, and the pointer what is lit alone":
      var choosing = initChoosing(0, is_pointed = true)
      choosing.moveTo(1)
      check (choosing.lit, choosing.shown) == (1, 1)
      choosing.point(some(3), is_moved = true, is_pressed = false)
      check (choosing.lit, choosing.shown) == (3, 1)
      # Key goes on from what pointer lit.
      choosing.moveTo(choosing.lit.step(5, Step.Down, is_open = true))
      check (choosing.lit, choosing.shown) == (4, 4)


    test "the pointer lights an entry as it comes onto it, and never by resting there":
      var choosing = initChoosing(0, is_pointed = true)
      choosing.point(some(2), is_moved = true, is_pressed = false)
      choosing.moveTo(4)  # List scrolls, so another entry comes under pointer.
      choosing.point(some(3), is_moved = false, is_pressed = false)
      check choosing.lit == 4
      choosing.point(some(2), is_moved = true, is_pressed = false)
      check choosing.lit == 4  # It was over that one before.
      choosing.point(some(2), is_moved = false, is_pressed = true)
      check choosing.lit == 2
      # What was lit stays so as pointer leaves list, and coming back lights anew.
      choosing.moveTo(0)
      choosing.point(none(int), is_moved = true, is_pressed = false)
      check choosing.lit == 0
      choosing.point(some(2), is_moved = true, is_pressed = false)
      check choosing.lit == 2


    test "the field lets go of the keyboard where the pointer opened its list and changed it":
      for is_pointed in [false, true]:
        for taken in 0..4:
          check initChoosing(2, is_pointed).isLettingGo(2, taken) == (is_pointed and taken != 2)


    test "the list stands under its field, and over it where more room is there":
      # Field spans 224 to 254, and five entries of 24 stand under it.
      check place(224.0, 254.0, 120.0, 24.0, 2.0, 900.0) == (254.0, 122.0)
      check place(224.0, 254.0, 120.0, 24.0, 2.0, 376.0) == (254.0, 122.0)  # It fits just so.
      check place(224.0, 254.0, 120.0, 24.0, 2.0, 375.0) == (102.0, 122.0)
      check place(24.0, 54.0, 120.0, 24.0, 2.0, 100.0) == (54.0, 46.0)  # Less room is over it.
      check place(60.0, 90.0, 120.0, 24.0, 2.0, 100.0) == (0.0, 60.0)
      # It shows twenty rows at most.
      check place(8.0, 38.0, 720.0, 24.0, 2.0, 900.0) == (38.0, 482.0)
