## Measure how well real model hears each recording of archive, and how late each syllable comes.
##   `nim r tools/build.nim drive` fetches model and archive, and runs this in release mode.
##   Each recording is heard three times from one wave: whole, then live at each pace.
##     Live, samples come in pieces, as from microphone, though as fast as listener takes them.
##       So delay counts audio after end of syllable, and no clock decides any count (IX.12).
##     Cost: person waits longer, by time of model, which panel of page and `PROVENANCE.md` give.
##     Cost: `live` has `ffmpeg` change rate, which stays out here and moves counts by up to 3.
##   Each count of all recordings is held exactly, and so are each delay and each run of model.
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

import std/[algorithm, options, os]

import ../../src/tsicrepu
import ../../tools/recordings
import ../suites/scorer

type  #  Define what is measured.
  Way = enum  ## Define how recording reaches recogniser.
    Whole = "whole", Live = "live", Steady = "live, steady"

  Delay = enum  ## Define which of all syllables delay is of; person notices slowest one first.
    Slowest = "slowest", NineInTen = "nine in ten", Middle = "middle"

const  #  Fix counts that hearing gives.
  MILLISECONDS_PIECE = 40  ## Fix audio of each piece, as `ffmpeg` gives it to subcommand `live`.
  DELAYS: array[Pace, array[Delay, int]] = [
    Pace.Quick: [Slowest: 1_370, NineInTen: 1_030, Middle: 810],
    Pace.Steady: [Slowest: 1_650, NineInTen: 1_430, Middle: 1_060],
  ]
    ## Give milliseconds of audio between end of syllable and its leaf, as subcommand gave them on
    ##     2026-12-28; each lies up to one piece above least delay that listener allows.
  RUNS: array[Way, int] = [Whole: 17, Live: 302, Steady: 155]
    ## Give how often model runs over all recordings, as subcommand gave it on 2026-12-28.
    ##   Model takes most of time, so run that adds no sound costs person most (VII.14).
  EXPECTED: array[Way, Score] = [
    Whole: [Right: 644, 49, 9, 15, 3, 6],
    Live: [Right: 593, 102, 10, 12, 0, 18],
    Steady: [Right: 595, 100, 7, 15, 0, 18],
  ]
    ## Give count of each outcome over all recordings, as subcommand gave them on 2026-12-25.
  GUESSED: array[Way, int] = [Whole: 32, Live: 60, Steady: 62]
    ## Give count of marks whose guess names sound said, as subcommand gave it on 2026-12-25.
  STRESSED: array[Way, array[bool, int]] = [Whole: [2, 58], Live: [2, 59], Steady: [2, 60]]
    ## Give count of vowels of long words in capitals, where rule stresses none, then where it does.
    ##   Subcommand gave them on 2026-12-26, of 71 and of 65 such vowels.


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
    delays: array[Pace, seq[int]]
    runs: array[Way, int]
    way_heard: Way
  try:
    let recogniser = initRecogniser(paramStr(1), paramStr(2), paramStr(3))
    proc hear(spectrum: Spectrum): seq[Shares] =
      ## Give chances of one window through model, and count its run.
      inc runs[way_heard]
      recogniser.hear(spectrum)
    for recording in RECORDINGS:
      var wave = readFile(paramStr(4) / (recording.file & ".wav")).toWave
      if recording.end_text.isSome: wave.samples.setLen(recording.end_text.get * RATE div 1_000)
      proc hearLive(pace: Pace): seq[Leaf] =
        ## Give leaves of recording that comes as live speech, and note delay of each syllable.
        ##   Leaf that end of recording settles has no delay, since audio stands still then.
        const count = MILLISECONDS_PIECE * RATE div 1_000
        var listener = Listener(pace: pace)
        for at in countup(0, wave.samples.high, count):
          let after = min(wave.samples.len, at + count)
          for leaf in listener.listen(wave.samples.toOpenArray(at, after - 1), hear):
            result.add leaf
            if leaf.kind != KindLeaf.Pause:
              delays[pace].add after div (RATE div 1_000) - int(leaf.time_finish)
        result.add listener.finish(hear)
      for way in Way:
        way_heard = way
        let text = toText(
          case way
          of Whole: wave.toSpectrum.hearWhole(hear).toHeards(wave).toLeaves
          of Live: hearLive(Pace.Quick)
          of Steady: hearLive(Pace.Steady)
        )
        echo way, "\t", recording.file, "\t", text
        scores[way][recording.origin] += score(text, recording.text)
        counts_guessed[way] += guessed(text, recording.text)
        counts_stressed[way] += stresses(text, recording.text)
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
      counts_stressed[way].toLine, "; ", runs[way], " runs of model"
    if runs[way] != RUNS[way]:
      stderr.writeLine "Model should run `", RUNS[way], "` times where recordings are heard ", way,
        "; got `", runs[way], "`."
      result = 1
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

  # Print delays, slowest first, and hold each one.
  for pace, all in delays.mpairs:
    all.sort
    let got: array[Delay, int] = [
      Slowest: all[^1], NineInTen: all[all.len*9 div 10], Middle: all[all.len div 2]
    ]
    for delay in Delay:
      echo pace, "\tdelay\t", delay, " of ", all.len, "\t", got[delay], " ms"
      if got[delay] != DELAYS[pace][delay]:
        stderr.writeLine "Delay `", delay, "` should be `", DELAYS[pace][delay],
          "` ms of audio at pace `", pace, "`; got `", got[delay], "`."
        result = 1


when isMainModule:
  quit main()
