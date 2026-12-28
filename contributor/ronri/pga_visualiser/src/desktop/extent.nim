## Derive size and place of window, in units that SDL counts in and in pixels of layout.
##
## Arithmetic alone stands here, apart from SDL, so suite holds it without window (`test_extent`).
##   `screen.nim` reads what it needs off window, and asks for what comes out.
##
## Desktop-only; unreachable from browser build.

{.experimental: "strictFuncs".}

import std/math


type
  Extent* = tuple[width, height: int]  ## Define size of window or of its picture.
  Frame* = tuple[x, y, width, height: int]  ## Define box on screen, in units that SDL counts in.


func sizeLaid*(drawn: Extent, scale: float): Extent =
  ## Convert size in pixels of screen to whole pixels of layout.
  ##   Window that is minimised can report no size, and view has one pixel at least.
  (max(int(round(float(drawn.width) / scale)), 1), max(int(round(float(drawn.height) / scale)), 1))


func sizeScaled*(size: Extent, factor: float): Extent =
  ## Grow size by factor, half of one going up as in browsers.
  (int(floor(float(size.width) * factor + 0.5)), int(floor(float(size.height) * factor + 0.5)))


func middle*(frame: Frame): tuple[x, y: int] =
  ## Find middle of box.
  (frame.x + frame.width div 2, frame.y + frame.height div 2)


func standing*(size: Extent; about: tuple[x, y: int]; room: Frame): Frame =
  ## Stand window of this size about its middle, cut to room of screen and moved into it.
  ##   So window ends whole on one screen, and never changes scale by being sized for it.
  let (width, height) = (min(size.width, room.width), min(size.height, room.height))
  (
    clamp(about.x - width div 2, room.x, room.x + room.width - width),
    clamp(about.y - height div 2, room.y, room.y + room.height - height),
    width,
    height,
  )
