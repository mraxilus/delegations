## Make speech ready that `teach` learns from: open recordings of people, or synthetic voices.
##   Published model hears each recording of people whole, and its chances teach.
##   Kokoro says random sentences of lojban, and their text teaches.
##   Exit: 0 done, 1 file or model would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, os, random, sequtils, strutils]

import ../src/tsicrepu
import ../src/tsicrepu/runtimes
import ./teaching/[corpora, sentences, voices]


const  #  Bound recordings, and name usage.
  SECONDS_MOST = 20  ## Bound recording, since memory of model grows with square of its length.
  THREADS_PREPARE = 4  ## Fix threads of model.
  USAGE = "Usage: prepare people <library> <model> <symbols> <folder> <file>\n" &
      "       prepare voices <library> <kokoro> <seed> <sentences> <file> <voice>...\n"


proc preparePeople(library, model, symbols, folder, file: string) =
  ## Write samples of each recording under folder, with chances that model hears in it.
  let recogniser = initRecogniser(library, model, symbols, THREADS_PREPARE)
  proc hear(spectrum: Spectrum): seq[Shares] = recogniser.hear(spectrum)
    ## Give chances of recording through model.
  var speeches: seq[Speech]
  for path in toSeq(walkDirRec(folder)).sorted:
    if not path.endsWith(".wav"): continue
    let wave = readFile(path).toWave
    if wave.samples.len > SECONDS_MOST * RATE: continue
    speeches.add wave.samples.toSpeech(wave.toSpectrum.hearWhole(hear))
  speeches.write(file)


proc prepareVoices(library, kokoro: string; seed, count: int; file: string; paths: seq[string]) =
  ## Say random sentences with voices, and write their samples with their sounds.
  let
    model = initModel(library, kokoro, THREADS_PREPARE)
    styles = paths.mapIt(it.toStyle)
  var
    state = initRand(seed)
    speeches: seq[Speech]
  for _ in 1..count:
    let utterance = state.utter
    speeches.add model.say(utterance.symbols, styles, state).toSpeech(utterance.sounds)
  speeches.write(file)


proc main(): int =
  ## Dispatch kind of speech named as first argument.
  let arguments = commandLineParams()
  try:
    if arguments.len == 6 and arguments[0] == "people":
      preparePeople(arguments[1], arguments[2], arguments[3], arguments[4], arguments[5])
      return 0
    if arguments.len > 6 and arguments[0] == "voices":
      prepareVoices(arguments[1], arguments[2], arguments[3].parseInt, arguments[4].parseInt,
        arguments[5], arguments[6..^1])
      return 0
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1
  stderr.write USAGE
  2


when isMainModule:
  quit main()
