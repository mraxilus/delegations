## Measure how well real model hears one reading of passage, pair of sounds by pair.
##   `nim r tools/build.nim score <file>` runs this in release mode, once for each of two models.
##     Published one never changes, and taught one is what `live` uses.
##     Window and rules of this code move counts too, so score two readings by one version of it.
##     Both need same words too: shared tale can change, and older reading then fails where it did.
##   Reading is heard twice from one wave: whole, and through listener to live speech.
##   It holds no count, since reading may be private and stand in no store (#919D13).
##   Exit: 0 done, 1 file or model would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, tables]

import ../../app/teaching/passage
import ../../src/tsicrepu
import ../suites/[pairs, scorer]


proc printCounts(way, heard: string) =
  ## Print count of sounds, count of pairs, and each pair that failed.
  var
    count_right = 0  # Pairs whose sounds were right each time.
    failed: array[bool, seq[string]]  # Pairs right sometimes at `true`, and never else.
  let scores = heard.scorePairs(PASSAGE.text)
  for pair, score in scores:
    if score.right == score.said: inc count_right
    else: failed[score.right > 0].add pair
  echo way, "\t", heard.score(PASSAGE.text).toLine
  echo way, "\t", scores.len, " pairs, ", count_right, " right each time"
  echo way, "\t", failed[true].len, " right sometimes: ", failed[true].join(" ")
  echo way, "\t", failed[false].len, " never right: ", failed[false].join(" ")


proc main(): int =
  ## Print what became of passage in reading that last argument names.
  ##   Others name library, model and list of its symbols.
  if paramCount() != 4:
    stderr.writeLine "Usage: hear_passage <library> <model> <symbols> <file.wav>"
    return 2
  try:
    let
      recogniser = initRecogniser(paramStr(1), paramStr(2), paramStr(3))
      wave = readFile(paramStr(4)).toWave
    proc hear(spectrum: Spectrum): seq[Shares] = recogniser.hear(spectrum)
      ## Give chances of one window through model.
    var listener = Listener()
    printCounts("whole", wave.toSpectrum.hearWhole(hear).toHeards(wave).toLeaves.toText)
    printCounts("live", (listener.listen(wave.samples, hear) & listener.finish(hear)).toText)
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1


when isMainModule:
  quit main()
