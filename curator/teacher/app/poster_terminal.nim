## Write one picture as poster from terminal: `poster_terminal <picture> <file>`.
##   Each core draws one part, and sum of their counts is poster (`posters.nim`).
##     Pool of threads is that of `knoller`, which holds one for each tool of repository (II.8).
##       It is folder of clone that holds tallier too (`nim.cfg`).
##   File is PNG, as that which page saves, and glazier writes it.
##     Cost: program links zlib, and one core packs whole file.
##   Picture is first one of its work, as page opens on it, since nobody moves it here.
##   Exit: 0 done, 1 where file cannot be written, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[cpuinfo, options, os, oserrors, strformat, strutils]

import glazier/pictures
import knoller/pools

import ../src/works
import ../src/works/posters

const USAGE = "Usage: poster_terminal <attractor|julia|lace> <file.png>\n"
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


proc main(): int =
  ## Draw picture that person names, and write it to file that they name.
  let names = commandLineParams()
  if names.len == 2:
    for work in WorkDrawn.low..WorkDrawn.high:
      if cmpIgnoreCase($work, names[0]) != 0: continue
      STUDIO_POSTER.prepare
      STUDIO_POSTER.draw(work, 0, [], {}, false)
      let failure = writePng(names[1], SIDE_POSTER, SIDE_POSTER, STUDIO_POSTER.toScene(work).drawn)
      if failure.isNone: return 0
      stderr.writeLine &"Poster should be written to `{names[1]}`; got `{osErrorMsg(failure.get)}`."
      return 1
  stderr.write USAGE
  2


when isMainModule:
  quit main()
