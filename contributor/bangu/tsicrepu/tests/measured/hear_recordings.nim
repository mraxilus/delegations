## Measure how well real model hears each recording of archive, and hold count of right sounds.
##   `nim r tools/build.nim measure` fetches model and archive, and runs this in release mode.
##   Each recording is heard twice from one wave: whole, and through listener to live speech.
##     Listener takes its samples as fast as it can, so no clock decides any count (IX.12).
##     Cost: verb `live` lets `ffmpeg` change rate, which stays out here and moves counts by up to 3.
##   Counts of all recordings are held on both sides, within `BAND` of `EXPECTED`.
##     So better hearing fails too, until this file and `PROVENANCE.md`, Figures, both say so.
##   Cost: bounds of hearing were chosen on same recordings, so this holds no other voice.
##   Cost: pause, stress and edges of syllables are printed and never held (`suites/scorer.nim`).
##   Exit: 0 each count held, 1 count or file is wrong, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os]

import ../../src/tsicrepu
import ../../tools/recordings
import ../suites/scorer

type Way = enum Whole = "whole", Live = "live"  ## Define how recording reaches recogniser.

const  #  Fix counts that hearing gives, and how far another machine may stand from them.
  EXPECTED: array[Way, Score] = [
    Whole: [Right: 611, 83, 9, 14, 2, 26],
    Live: [Right: 528, 166, 13, 10, 3, 36],
  ]
    ## Give count of each outcome over all recordings, as verb gave them on 2026-12-22.
  BAND = 2
    ## Bound how far each count may stand from its place.
    ##   ONNX Runtime picks its code by processor, so chance near bound can fall on other side.
    ##   Same model in full precision moved chances by up to 0.0075, and no count, on 2026-12-23.
    ##   Change of rate by `ffmpeg` moved one count by 3, and stays out of this measure.
    ##     Band stays below that, since at 3 late end of live window would pass (`PROVENANCE.md`).


proc main(): int =
  ## Measure recordings, print counts of each origin, and hold counts of all.
  ##   Arguments name library, model, list of its symbols, and folder of recordings as WAV.
  if paramCount() != 4:
    stderr.writeLine "Usage: hear_recordings <library> <model> <symbols> <folder>"
    return 2
  var scores: array[Way, array[Origin, Score]]
  try:
    let recogniser = initRecogniser(paramStr(1), paramStr(2), paramStr(3))
    proc hear(spectrum: Spectrum): seq[Shares] = recogniser.hear(spectrum)
      ## Give chances of one window through model.
    for recording in RECORDINGS:
      var wave = readFile(paramStr(4) / (recording.file & ".wav")).toWave
      if recording.end_text.isSome: wave.samples.setLen(recording.end_text.get * RATE div 1_000)
      var listener = Listener()
      let
        leaves: array[Way, seq[Leaf]] = [
          Whole: hear(wave.toSpectrum).toHeards(wave).toLeaves,
          Live: listener.listen(wave.samples, hear) & listener.finish(hear),
        ]
      for way in Way:
        echo way, "\t", recording.file, "\t", leaves[way].toText
        scores[way][recording.origin] += score(leaves[way].toText, recording.text)
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1

  # Print each count, then hold those of all recordings together.
  for way in Way:
    var all: Score
    for origin, score in scores[way]:
      all += score
      echo way, "\t", origin, "\t", score.toLine
    echo way, "\tall\t", all.toLine
    for outcome, count in all:
      if abs(count - EXPECTED[way][outcome]) > BAND:
        stderr.writeLine "Sounds `" & $outcome & "` should count `" & $EXPECTED[way][outcome] &
            "` where recordings are heard " & $way & ", give or take `" & $BAND & "`; got `" &
            $count & "`."
        result = 1


when isMainModule:
  quit main()
