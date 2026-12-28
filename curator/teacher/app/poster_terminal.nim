## Write one picture as poster from terminal: `poster_terminal <picture> <file>`.
##   Each core draws one part, and sum of their counts is poster (`posters.nim`).
##     Pool of threads is that of `knoller`, which holds one for each tool of repository (II.8).
##       It is folder of clone that holds tallier too (`nim.cfg`).
##   File is PPM, i.e. three numbers of head and three bytes for each pixel, which needs no codec.
##     Cost: file of 2,048 by 2,048 pixels takes 12.6 MB, where page writes PNG of 3.1 MB at most.
##   Picture is first one of its work, as page opens on it, since nobody moves it here.
##   Exit: 0 done, 1 where file cannot be written, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[cpuinfo, os, strformat, strutils]

import knoller/pools

import ../src/works
import ../src/works/posters

const USAGE = "Usage: poster_terminal <attractor|julia|lace> <file.ppm>\n"
  ## Hold text printed on usage error.

var STUDIO_POSTER: Studio  ## Hold works in global, since their size would cross stack.


proc drawn(scene: Scene): seq[uint32] =
  ## Give colours of poster, drawn on each core at once.
  let
    cores = max(countProcessors(), 1)  # Count is 0 where system does not tell it.
    counts = scene.toParts(cores).mapParallel(countCells)
  var whole = counts[0]
  for part in 1..counts.high: whole.merge(counts[part])
  scene.toPixels(whole)


proc writePicture(path: string, pixels: openArray[uint32]) =
  ## Write square picture as PPM: head, then red, green and blue of each pixel.
  var bytes = newString(3 * pixels.len)
  for i, pixel in pixels:
    for light in 0..2: bytes[3*i+light] = char(pixel shr (8 * light) and 0xff)
  writeFile(path, &"P6\n{SIDE_POSTER} {SIDE_POSTER}\n255\n{bytes}")


proc main(): int =
  ## Draw picture that person names, and write it to file that they name.
  let names = commandLineParams()
  if names.len == 2:
    for work in WorkDrawn.low..WorkDrawn.high:
      if cmpIgnoreCase($work, names[0]) != 0: continue
      STUDIO_POSTER.prepare
      STUDIO_POSTER.draw(work, 0, [], Form.Lean, false)
      try: names[1].writePicture(STUDIO_POSTER.toScene(work).drawn)
      except IOError as e:
        stderr.writeLine e.msg
        return 1
      return 0
  stderr.write USAGE
  2


when isMainModule:
  quit main()
