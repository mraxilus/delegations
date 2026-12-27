## Measure how well real model hears each recording of archive, and hold count of right sounds.
##   `nim r tools/build.nim drive` fetches model and archive, and runs this in release mode.
##   Each recording is heard three times from one wave: whole, then live at each pace.
##     Listener takes its samples as fast as it can, so no clock decides any count (IX.12).
##     Cost: verb `live` has `ffmpeg` change rate, which stays out here and moves counts by up to 3.
##   Each count of all recordings is held exactly.
##     So better hearing fails too, until this file and `PROVENANCE.md`, Figures, both say so.
##     No letter moved on processors tried by 2026-12-25 (`PROVENANCE.md`, Tests).
##     Cost: nothing pins `ffmpeg`, so its next release can move count with no fault here.
##   Cost: bounds of hearing were chosen on same recordings, so this holds no other voice.
##   Stress is held for vowels of long words, where rule of 3.9 tells it (`suites/scorer.nim`).
##   Cost: pause, edges of syllables and stress of short words are printed and never held.
##   Exit: 0 each count held, 1 count or file is wrong, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os]

import ../../src/tsicrepu
import ../../tools/recordings
import ../suites/scorer

type Way = enum  ## Define how recording reaches recogniser.
  Whole = "whole", Live = "live", Steady = "live, steady"

const  #  Fix counts that hearing gives.
  EXPECTED: array[Way, Score] = [
    Whole: [Right: 644, 49, 9, 15, 3, 6],
    Live: [Right: 593, 102, 10, 12, 0, 18],
    Steady: [Right: 595, 100, 7, 15, 0, 18],
  ]
    ## Give count of each outcome over all recordings, as verb gave them on 2026-12-25.
  GUESSED: array[Way, int] = [Whole: 32, Live: 60, Steady: 62]
    ## Give count of marks whose guess names sound said, as verb gave it on 2026-12-25.
  STRESSED: array[Way, array[bool, int]] = [Whole: [2, 58], Live: [2, 59], Steady: [2, 60]]
    ## Give count of vowels of long words in capitals, where rule stresses none, then where it does.
    ##   Verb gave them on 2026-12-26, of 71 and of 65 such vowels.


proc main(): int =
  ## Measure recordings, print counts of each origin, and hold counts of all.
  ##   Arguments name library, model, list of its symbols, and folder of recordings as WAV.
  if paramCount() != 4:
    stderr.writeLine "Usage: hear_recordings <library> <model> <symbols> <folder>"
    return 2
  var
    scores: array[Way, array[Origin, Score]]
    counts_guessed: array[Way, int]
    counts_stressed: array[Way, Stresses]
  try:
    let recogniser = initRecogniser(paramStr(1), paramStr(2), paramStr(3))
    proc hear(spectrum: Spectrum): seq[Shares] = recogniser.hear(spectrum)
      ## Give chances of one window through model.
    for recording in RECORDINGS:
      var wave = readFile(paramStr(4) / (recording.file & ".wav")).toWave
      if recording.end_text.isSome: wave.samples.setLen(recording.end_text.get * RATE div 1_000)
      proc hearLive(pace: Pace): seq[Leaf] =
        ## Give leaves of recording that comes as live speech.
        var listener = Listener(pace: pace)
        listener.listen(wave.samples, hear) & listener.finish(hear)
      let leaves: array[Way, seq[Leaf]] = [
        Whole: wave.toSpectrum.hearWhole(hear).toHeards(wave).toLeaves,
        Live: hearLive(Pace.Quick),
        Steady: hearLive(Pace.Steady),
      ]
      for way in Way:
        echo way, "\t", recording.file, "\t", leaves[way].toText
        scores[way][recording.origin] += score(leaves[way].toText, recording.text)
        counts_guessed[way] += guessed(leaves[way].toText, recording.text)
        counts_stressed[way] += stresses(leaves[way].toText, recording.text)
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1

  # Print each count, then hold those of all recordings together.
  for way in Way:
    var all: Score
    for origin, score in scores[way]:
      all += score
      echo way, "\t", origin, "\t", score.toLine
    echo way, "\tall\t", all.toLine, "; ", counts_guessed[way], " of marks guessed right; ",
      counts_stressed[way].toLine
    for outcome, count in all:
      if count != EXPECTED[way][outcome]:
        stderr.writeLine "Sounds `" & $outcome & "` should count `" & $EXPECTED[way][outcome] &
            "` where recordings are heard " & $way & "; got `" & $count & "`."
        result = 1
    if counts_guessed[way] != GUESSED[way]:
      stderr.writeLine "Guesses that are right should count `", GUESSED[way],
        "` where recordings are heard ", way, "; got `", counts_guessed[way], "`."
      result = 1
    if counts_stressed[way].written != STRESSED[way]:
      stderr.writeLine "Vowels in capitals should count `", STRESSED[way],
        "` where recordings are heard ", way, "; got `", counts_stressed[way].written, "`."
      result = 1


when isMainModule:
  quit main()
