## Make speech ready that `teach` learns from: open recordings, synthetic voices, or speaker.
##   Published model hears each recording of people whole, and its chances teach.
##   Kokoro says random sentences of lojban, and their text teaches.
##     It says some for stress too, where half of long words take it on any vowel (`stress.nim`).
##   Speaker reads passage, and its text teaches where judge finds no slip (#919D14).
##     Word that speaker said again teaches at its best alone (`repeats.nim`).
##     Newest right reading of sentence counts most, and each older one half as much as next.
##     Some sentences teach nothing, so that course can test how well it hears speaker.
##   Exit: 0 done, 1 file or model would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, os, random, sequtils, strformat, strutils]

import ../src/tsicrepu
import ../src/tsicrepu/runtimes
import ./teaching/[corpora, marks, passage, phrases, repeats, sentences, texts, voices]


const  #  Bound recordings, and name usage.
  SECONDS_MOST = 20  ## Bound recording, since memory of model grows with square of its length.
  THREADS_PREPARE = 4  ## Fix threads of model.
  CHANCE_MOVED = 0.5  ## Fix how often long word takes stress on any vowel, where stress teaches.
    ##   Rule of 3.9 alone would teach place in word, and learner puts stress elsewhere.
  USAGE = "Usage: prepare people <library> <model> <symbols> <folder> <file>\n" &
      "       prepare speaker <library> <model> <symbols> <folder> <file.wav>...\n" &
      "       prepare stress <library> <kokoro> <seed> <sentences> <file> <voice>...\n" &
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


proc prepareVoices(
  library, kokoro: string; seed, count: int; file: string; paths: seq[string]; chance_moved: float
) =
  ## Say random sentences with voices, and write their samples with their sounds and stresses.
  let
    model = initModel(library, kokoro, THREADS_PREPARE)
    styles = paths.mapIt(it.toStyle)
  var
    state = initRand(seed)
    speeches: seq[Speech]
  for _ in 1..count:
    let utterance = state.utter(chance_moved)
    speeches.add model.say(utterance.symbols, styles, state).toSpeech(
      utterance.sounds, utterance.stresses)
  speeches.write(file)


proc prepareSpeaker(library, model, symbols, folder: string; paths: seq[string]) =
  ## Write phrases of readings, oldest first, by age of each: `0.binpb` holds newest ones.
  ##   Newest reading of each held sentence stands in `held.binpb`.
  refuseSpeaker(model)
  let
    recogniser = initRecogniser(library, model, symbols, THREADS_PREPARE)
    texts = PASSAGE.mapIt(it.text.toSaid)
  proc hear(spectrum: Spectrum): seq[Shares] = recogniser.hear(spectrum)
    ## Give chances of one window through model.
  var readings = newSeq[seq[seq[Speech]]](PASSAGE.len)  # Right readings of each sentence.
  for path in paths:
    let
      reading = readFile(path).toWave.hearBest(hear, texts)
      take = reading.scores.toTake(texts[reading.span])
    if not take.isClear:
      echo &"`{path.extractFilename}` teaches nothing, since too few of its sounds are clear."
      continue
    for i, sentence in take.sentences:
      let own = reading.span.a + i
      if sentence.phrases.len == 0:
        let reason =
          if sentence.slips.len > 0: "it holds slip"
          elif not sentence.isClear: "too few of its sounds are clear"
          else: "other sound follows it"
        echo &"`{path.extractFilename}`: {own.spellPlace} teaches nothing, since {reason}."
        continue
      readings[own].add sentence.phrases.mapIt(it.samples(reading.wave).toSpeech(it.readings))

  # Write file of each age, and one of sentences that test course.
  let (ages, held) = readings.toAges
  if ages.len == 0 or held.len == 0:
    raise newException(ValueError, "Readings should hold right sentences; got too few.")
  for age, speeches in ages: speeches.write(folder / ($age & ".binpb"))
  held.write(folder / "held.binpb")
  echo &"{readings.countIt(it.len > 0)} of {PASSAGE.len} sentences have right reading."


proc main(): int =
  ## Dispatch kind of speech named as first argument.
  let arguments = commandLineParams()
  try:
    if arguments.len == 6 and arguments[0] == "people":
      preparePeople(arguments[1], arguments[2], arguments[3], arguments[4], arguments[5])
      return 0
    if arguments.len > 6 and arguments[0] in ["voices", "stress"]:
      let chance_moved = if arguments[0] == "stress": CHANCE_MOVED else: 0
      prepareVoices(arguments[1], arguments[2], arguments[3].parseInt, arguments[4].parseInt,
        arguments[5], arguments[6..^1], chance_moved)
      return 0
    if arguments.len > 5 and arguments[0] == "speaker":
      prepareSpeaker(arguments[1], arguments[2], arguments[3], arguments[4], arguments[5..^1])
      return 0
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1
  stderr.write USAGE
  2


when isMainModule:
  quit main()
