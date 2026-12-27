## Judge reading of passage, and name each sentence to read again, with what was heard in it.
##   File holds whole passage, or one sentence of it that was read again.
##   Long word whose stress fell on other vowel is named too (`teaching/reports.nim`).
##   Word that speaker said again counts once, at its best, and others are cut (`repeats.nim`).
##     Second file takes reading without them, raised to full level, so that speaker hears it.
##   `nim r tools/build.nim judge <file> [<best>]` fetches model and runs this, in release mode.
##   Nothing else of reading is kept once run ends.
##   Exit: 0 done, 1 file or model would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, sequtils, strformat]

import ../src/tsicrepu
import ./teaching/[marks, passage, phrases, repeats, reports, texts]


const HEIGHT_BEST = 0.9'f32  ## Fix height of loudest sample in file that speaker hears.


func amplify(wave: Wave): Wave =
  ## Raise wave until its loudest sample stands right under full height, however quiet it was.
  let top = wave.samples.foldl(max(a, abs(b)), 0'f32)
  if top == 0: return wave
  Wave(samples: wave.samples.mapIt(it * HEIGHT_BEST / top))


proc main(): int =
  ## Print slips of reading that last argument names, sentence by sentence.
  ##   Others name library, model and list of its symbols; fifth one names file for best repeats.
  if paramCount() notin 4..5:
    stderr.writeLine "Usage: judge <library> <model> <symbols> <file.wav> [<best.wav>]"
    return 2
  if paramCount() == 5 and fileExists(paramStr(5)):
    stderr.writeLine &"File for best repeats should be new; got `{paramStr(5)}`."
    return 1  # Reading itself could stand there, and nobody can say it again.
  try:
    refuseSpeaker(paramStr(2))
    let
      recogniser = initRecogniser(paramStr(1), paramStr(2), paramStr(3))
      wave = readFile(paramStr(4)).toWave
    proc hear(spectrum: Spectrum): seq[Shares] = recogniser.hear(spectrum)
      ## Give chances of one window through model.
    let
      sentences = PASSAGE.mapIt(it.text.toSaid)
      reading = wave.hearBest(hear, sentences)
      take = reading.scores.toTake(sentences[reading.span])
      has_best = paramCount() == 5
    stdout.write reading.toReport(take)
    if has_best and take.isClear: writeFile(paramStr(5), reading.wave.amplify.toFile)
    elif has_best: echo &"So `{paramStr(5)}` is not written."
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1


when isMainModule:
  quit main()
