## Derive sizes and places of window, in pixels of layout, in those of screen, and in units of SDL3.
##   Person sets scale of screen in system, as 150% on small and dense one.
##     Pixel of layout is what page calls `px`, and is as many of screen as that scale says.
##     SDL3 counts window in units of its own: pixels of screen on Windows and X11, else points.
##   Arithmetic alone stands here, so suite holds it with no window; `windows.nim` asks system.

{.experimental: "strictFuncs".}

import std/[math, options]


type  #  Define size and box, both in whole units but for box of layout.
  Extent* = tuple[width, height: int]  ## Define size of window or of what it shows.
  Frame* = tuple[x, y, width, height: int]  ## Define box on screen, in units of SDL3.
  FrameLaid* = tuple[x, y, width, height: float]  ## Define box in window, in pixels of layout.


func sizeLaid*(drawn: Extent, scale: float): Extent =
  ## Give whole pixels of layout that size in pixels of screen holds, one each way at least.
  ##   Window that is minimised can report no size at all.
  (max(int(round(float(drawn.width) / scale)), 1), max(int(round(float(drawn.height) / scale)), 1))


func sizeScaled*(size: Extent, factor: float): Extent =
  ## Grow size by factor, with half of one going up, as browser does.
  (int(round(float(size.width) * factor)), int(round(float(size.height) * factor)))


func sizeRescaled*(size: Extent; scale_prev, scale: float): Extent =
  ## Carry size from one scale to next one through whole pixels of layout.
  ##   Growing it by share of both alone would drift by one pixel for each odd size.
  size.sizeLaid(scale_prev).sizeScaled(scale)

when not defined(js):
  func rounded(value: float): float = float(float32(value))
    ## Give value that 32 bits hold, nearest to this one.
else:
  func rounded(value: float): float {.importjs: "Math.fround(#)".}
    ## Give value that 32 bits hold; Nim keeps `float32` of page in 64 bits, unrounded.


func frameDrawn*(frame: FrameLaid, scale: float): Frame =
  ## Give pixels of screen that box of window takes, as browser does for box of page.
  ##   Browser holds each number in 32 bits and cuts it to 64ths of pixel (`LayoutUnit`).
  ##   Each edge is then rounded by itself, with half going up (`SnapSizeToPixel`).
  ##     So box shares its edge with neighbour, and its size can vary by one.
  ##   Size that comes to nothing so is one where it holds more than 4 of 64, as thin line does.
  ##     Size below zero stays below, and nobody draws it.
  ##   Number past 8 million pixels is cut to that, so place and size add up in 32 bits of page.
  ##     Browser cuts it at four times as many, and no window shows either.
  ##   Box with number that is none has no place, so it takes no pixel.
  const (parts, parts_least, parts_most) = (64, 4, float(1 shl 29))
  let sum = abs(frame.x) + abs(frame.y) + abs(frame.width) + abs(frame.height)
  if not (sum < Inf): return

  func cut(at: float): int =
    ## Give number in 64ths of pixel of screen, cut towards zero.
    int(clamp(rounded(at * scale) * float(parts), -parts_most, parts_most))

  func whole(place: int): int = floorDiv(place + parts div 2, parts)
    ## Round place to pixel.

  func size(place, length: int): int =
    ## Give pixels between edge at place and other one.
    result = whole(place + length) - place.whole
    if result == 0 and abs(length) > parts_least: result = length.sgn

  let (x, y) = (frame.x.cut, frame.y.cut)
  (x.whole, y.whole, x.size(frame.width.cut), y.size(frame.height.cut))


func within*(frame: FrameLaid; x, y: float): Option[tuple[x, y: float]] =
  ## Give place from upper left corner of box, in pixels of layout; none where it stands outside.
  ##   Pointer and finger ask alike. Edge between two boxes belongs to right or lower one.
  let place = (x - frame.x, y - frame.y)
  if place[0] >= 0 and place[1] >= 0 and place[0] < frame.width and place[1] < frame.height:
    result = some((x: place[0], y: place[1]))


func middle*(frame: Frame): tuple[x, y: int] =
  ## Find middle of box.
  (frame.x + frame.width div 2, frame.y + frame.height div 2)


func sizeCut*(size: Extent, room: Frame): Extent =
  ## Cut size to room of screen, or keep it where system tells no room.
  if room.width <= 0 or room.height <= 0: return size
  (min(size.width, room.width), min(size.height, room.height))


func standing*(size: Extent, about: tuple[x, y: int], room: Frame): Frame =
  ## Stand window of this size about that place, cut to room of screen and moved into it.
  ##   So window ends whole on one screen, and its new size never gives it scale of another.
  let (width, height) = size.sizeCut(room)
  (
    clamp(about.x - width div 2, room.x, room.x + room.width - width),
    clamp(about.y - height div 2, room.y, room.y + room.height - height),
    width,
    height,
  )
