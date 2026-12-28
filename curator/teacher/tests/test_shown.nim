discard """
action: run
targets: "c js"
cmd: "nim $target --hints:off -d:testing $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Hold each sentence of page that counts, at none, one, two and more than thousand (XIII.4).
##   Suite of page compares what it shows with same routines, so wrong word there passes it.
##     So words stand here once more, as person should read them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[strutils, unittest]

import ../app/shown


type Sentence = tuple  ## Define routine that counts, and what person reads at each of `COUNTS`.
  shown: proc (count: int): string {.nimcall.}
  words: array[4, string]

const
  COUNTS = [0, 1, 2, 1_234]  ## Hold counts that each sentence is read at.
  SENTENCES: array[9, Sentence] = [
    (
      proc (count: int): string = Language.English.plantedShown(count),
      [
        "None. The frame does each piece of its work once.",
        "1 fault in each frame.",
        "2 faults in each frame. Together they can cost more than their sum.",
        "1,234 faults in each frame. Together they can cost more than their sum.",
      ],
    ),
    (
      proc (count: int): string = Language.English.runsShown(count),
      ["0 runs", "1 run", "2 runs", "1,234 runs"],
    ),
    (
      proc (count: int): string = Language.English.copiesShown(count, 8 * count),
      ["0 copies, 0 B", "1 copy, 8 B", "2 copies, 16 B", "1,234 copies, 9.9 kB"],
    ),
    (
      proc (count: int): string = Language.English.arraysShown(count, 8_000 * count),
      ["0 new arrays, 0 B", "1 new array, 8.0 kB", "2 new arrays, 16.0 kB",
        "1,234 new arrays, 9.9 MB"],
    ),
    (
      proc (count: int): string = Language.English.elementsShown(count),
      ["0 new elements", "1 new element", "2 new elements", "1,234 new elements"],
    ),
    (
      proc (count: int): string = Language.English.sizesShown(count),
      ["0 sizes read", "1 size read", "2 sizes read", "1,234 sizes read"],
    ),
    (
      proc (count: int): string = Language.English.fewShown(count),
      ["0 frames so far", "1 frame so far", "2 frames so far", "1,234 frames so far"],
    ),
    (
      proc (count: int): string = Language.English.spanShown(count),
      ["last 0 frames", "last frame", "last 2 frames", "last 1,234 frames"],
    ),
    (
      proc (count: int): string = Language.English.slowShown(1.5, count),
      ["1 in 100 takes 1.5 ms, of 0 frames", "1 in 100 takes 1.5 ms, of 1 frame",
        "1 in 100 takes 1.5 ms, of 2 frames", "1 in 100 takes 1.5 ms, of 1,234 frames"],
    ),
  ]



suite "Shown":
  test "each sentence that counts takes right form of its noun, and groups its digits":
    for (shown, words) in SENTENCES:
      for i, count in COUNTS:
        check shown(count).replace("\u00a0", " ") == words[i]  # Space before unit never breaks.
