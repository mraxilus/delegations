## Hold arithmetic by which window takes its size and stands on its screen.
##   Rooms of screens and sizes are made up, over scales that systems offer.
##   Suite runs in C and as script, since each holds number of 32 bits in its own way.
##   Not covered here: size that system grants, which `tests/window` asks for.

{.experimental: "strictFuncs".}

import std/unittest

import ../../src/glazier/extents
import ./canvases_page


const  #  Fix screens and scales that window is stood on.
  ROOMS: array[4, Frame] = [
    (0, 0, 1920, 1040), (0, 28, 1440, 872), (-1080, -300, 1080, 1880), (1920, 0, 3840, 2100),
  ]  ## Hold wide one, small one, upright one left of first, and dense one right of it.
  SCALES = [1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
  SIZES: array[4, Extent] = [(1440, 900), (320, 480), (997, 613), (5000, 4000)]



suite "Internal: Extents":
  test "a window stands whole in the room of its screen, and as large as asked where it fits":
    for room in ROOMS:
      for size in SIZES:
        for about in [room.middle, (room.x - 500, room.y + 90), (room.x + room.width, 0)]:
          let frame = size.standing(about, room)
          check frame.x >= room.x and frame.y >= room.y
          check frame.x + frame.width <= room.x + room.width
          check frame.y + frame.height <= room.y + room.height
          check frame.width == min(size.width, room.width)
          check frame.height == min(size.height, room.height)


  test "a window that fits keeps its middle, so its new size leaves it on its screen":
    let (room, about) = (ROOMS[0], (960, 520))
    var fitting = 0
    for size in SIZES:
      if size.width > room.width or size.height > room.height: continue
      let middle = size.standing(about, room).middle
      check abs(middle.x - about[0]) <= 1 and abs(middle.y - about[1]) <= 1
      inc fitting
    check fitting == 3


  test "a size of layout survives the way to a screen of each scale and back":
    for scale in SCALES:
      for size in SIZES: check size.sizeScaled(scale).sizeLaid(scale) == size


  test "a window that meets one scale after other never drifts from its size of layout":
    var passed = 0
    for width in 200..700:
      let size: Extent = (width, 900 - width)
      for scale_first in SCALES:
        var (drawn, scale_prev) = (size.sizeScaled(scale_first), scale_first)
        for scale in SCALES:
          drawn = drawn.sizeRescaled(scale_prev, scale)
          scale_prev = scale
          if drawn == size.sizeScaled(scale): inc passed
    check passed == 501 * SCALES.len * SCALES.len


  test "a least size asks for no more than the room there, and is whole where no room is told":
    for room in ROOMS:
      for size in SIZES:
        check size.sizeCut(room) == (min(size.width, room.width), min(size.height, room.height))
    for size in SIZES: check size.sizeCut((0, 0, 0, 0)) == size


  test "a box ends on the pixels of the screen where a browser ends that of a page":
    for (scale, laid, drawn) in BOXES_PAGE:
      let frame = laid.frameDrawn(scale)
      if drawn == (0, 0, 0, 0): check frame.width == 0 or frame.height == 0
      else: check frame == drawn


  test "a box that is turned round is drawn by nobody, and keeps its size of nothing":
    for size in [-0.4, -3.0]:
      check (10.0, 10.0, size, 5.0).frameDrawn(1.0).width < 0
      check (10.0, 10.0, 5.0, size).frameDrawn(1.0).height < 0


  test "boxes that share an edge leave no gap and cover nothing twice, where the scale is whole":
    # At other scale, browser cuts place and width to 64ths by themselves, so both can part.
    for scale in [1.0, 2.0, 3.0]:
      for k in 0..<200:
        let
          x = -40.0 + float(k) / 8.0
          left = (x, 0.0, 12.5, 9.0).frameDrawn(scale)
        check left.x + left.width == (x + 12.5, 0.0, 30.25, 9.0).frameDrawn(scale).x


  test "half a pixel goes up, as a browser takes it":
    check (3, 5).sizeScaled(1.5) == (5, 8)  # That is 4.5 and 7.5.
    check (1, 2).sizeScaled(1.25) == (1, 3)  # That is 1.25 and 2.5.


  test "a window that is minimised has one pixel to lay out":
    for scale in SCALES: check (0, 0).sizeLaid(scale) == (1, 1)
