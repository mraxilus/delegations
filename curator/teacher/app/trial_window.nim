## Try window with nobody at it: hold what card drew against what studio gave, and print both.
##   Runner starts program so on Windows (GUIDE.md, How to run programs on Windows).
##     Person can do so too, where picture looks wrong, and send lines that it prints.
##   Window smooths picture between four pixels as it grows or shrinks, and so does this module.
##     So trial holds at each scale of screen. Suite of window asks same routine.
##   Cost: picture that card draws and system never shows passes, since no program reads screen.
##   Cost: window that is smaller than program asked for passes, and so do its title and its keys.
##     Trial reads size of window as system gives it, and tries picture alone.
##   Cost: system may keep no pixels where other window covers this one, so trial could then report
##       picture that is right. Nobody met that.

{.experimental: "strictFuncs".}

import std/math

import glazier/windows
import glazier/opengl as gl

import ../src/works
import ./panel_window


type Apart* = tuple[inside, beside: int]
  ## Define count of pixels that differ, in square of picture and on ground between it and panel.

const  #  Fix trial, and how near its picture card has to come.
  TRIAL* = "--try"  ## Name option that asks for trial.
  FRAMES_TRIED* = 30  ## Count frames before trial looks; attractor has its whole figure by then.
  SECONDS_TRIED* = 1 / 60  ## Move picture by this in each of them.
  LIGHT_APART_MOST = 2
    ## Bound how far light of pixel stands from that of studio, of 255.
    ##   Card cuts place between two pixels to 256ths, and rounds twice.
  ALIKE*: Apart = (inside: 0, beside: 0)  ## Hold count where window shows picture as drawn.


func smoothed(pixels: Pixels; x, y, side: int): array[3, float] =
  ## Give three lights of pixel of square with so many pixels to side, between four of picture.
  let
    (across, down) = (
      (float(x) + 0.5) * SIDE / float(side) - 0.5, (float(y) + 0.5) * SIDE / float(side) - 0.5,
    )
    (column, row) = (int(floor(across)), int(floor(down)))
    (share_across, share_down) = (across - float(column), down - float(row))
  for (step_across, step_down, share) in [
    (0, 0, (1 - share_across) * (1 - share_down)), (1, 0, share_across * (1 - share_down)),
    (0, 1, (1 - share_across) * share_down), (1, 1, share_across * share_down),
  ]:
    let pixel = pixels[
      clamp(row + step_down, 0, SIDE - 1)*SIDE+clamp(column + step_across, 0, SIDE - 1)
    ]
    for light in 0..2: result[light] += share * float(pixel shr (8 * light) and 0xff)


proc pixelsDrawn(window: Window): seq[uint32] =
  ## Read frame that card drew last, first row at top, each pixel with red in its lowest byte.
  let (width, height) = window.sizeDrawn
  var rows = newSeq[uint32](width * height)
  gl.readPixels(0, 0, int32(width), int32(height), gl.RGBA, gl.UNSIGNED_BYTE, addr rows[0])
  for row in countdown(height - 1, 0): result.add rows[row*width..<(row+1)*width]


proc apart*(window: Window, sheet: Sheet): Apart =
  ## Count where last frame parts from sheet, in square of picture and on ground around it.
  ##   Square ends on whole pixels of screen, by rule of glazier.
  let
    (width, scale) = (window.sizeDrawn.width, window.scale)
    placed = window.sizeLaid.place
    side = int(placed.picture.width * scale)
    (right, foot) = (placed.room.width * scale, placed.room.height * scale)
    (left, top) = (int(placed.picture.x * scale), int(placed.picture.y * scale))
  for i, pixel in window.pixelsDrawn:
    if float(i mod width) >= right or float(i div width) >= foot: continue
    let (x, y) = (i mod width - left, i div width - top)
    if x in 0..<side and y in 0..<side:
      let lights = sheet.pixels.smoothed(x, y, side)
      for light in 0..2:
        if abs(float(pixel shr (8 * light) and 0xff) - lights[light]) <= LIGHT_APART_MOST: continue
        inc result.inside
        break
    elif x notin -1..side or y notin -1..side:  # Edge of odd window falls between two pixels.
      if pixel != sheet.palette[0]: inc result.beside


proc isAsDrawn*(window: Window, name: string, sheet: Sheet): bool =
  ## Print whether card drew sheet, and tell so.
  let apart = window.apart(sheet)
  result = apart == ALIKE
  if result: echo name, ": window shows it as it was drawn."
  else:
    echo name, ": ", apart.inside, " pixels of square and ", apart.beside,
      " of ground beside it are others."
