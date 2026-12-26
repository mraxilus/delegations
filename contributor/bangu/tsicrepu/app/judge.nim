## Judge reading of passage, and name each sentence to read again, with what was heard in it.
##   File holds whole passage, or one sentence of it that was read again.
##   Long word whose stress fell on other vowel is named too, though its sentence still teaches.
##   Word that speaker said again counts once, at its best, and others are cut (`repeats.nim`).
##     Second file takes reading without them, raised to full level, so that speaker hears it.
##   `nim r tools/build.nim judge <file> [<best>]` fetches model and runs this, in release mode.
##   Nothing else of reading is kept once run ends.
##   Exit: 0 done, 1 file or model would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, options, os, sequtils, strformat, strutils]

import ../src/tsicrepu
import ./teaching/[marks, passage, phrases, readings, repeats, slips, slips_stress, texts]


const HEIGHT_BEST = 0.9'f32  ## Fix height of loudest sample in file that speaker hears.


func spellTime(milliseconds: int): string =
  ## Spell time as minutes and seconds.
  let seconds = milliseconds div 1_000
  &"{seconds div 60}:{seconds mod 60:02}"


func spellSound(reading: int): string =
  ## Spell sound that was heard, which lojban can lack.
  if reading.letter.len > 0: &"`{reading.letter}`" else: "sound that lojban lacks"


func explain(slip: Slip; said: seq[Said]; words: seq[string]; time: int): string =
  ## Say what was heard, in place of what, in which word, and when.
  let
    at = min(slip.at, said.high)
    word = words[said[at].word]
  result = &"  {time.spellTime}  `{word}`: "
  result.add case slip.fault
    of Fault.Extra:
      let place = if slip.at > said.high: "after" else: "before"
      &"{slip.reading.spellSound} was heard {place} `{said[at].reading.letter}`"
    of Fault.Missing: &"`{said[at].reading.letter}` was not heard"
    of Fault.Swapped:
      &"{slip.reading.spellSound} was heard in place of `{said[at].reading.letter}`"


func explain(slip: SlipStress; said: seq[Said]; words: seq[string]; time: int): string =
  ## Say which vowel took stress, in place of which one, and when.
  let
    word = words[slip.word]
    first = said.findIt(it.word == slip.word)
    (right, heard) = (word.toSyllables(slip.at_rule - first), word.toSyllables(slip.at - first))
  &"  {time.spellTime}  `{word}`: `{heard}` was heard in place of `{right}`"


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
      span = reading.span
      take = reading.scores.toTake(sentences[span])
    let has_best = paramCount() == 5
    if not take.isClear:
      echo &"{int(round(100 * take.share_clear))}% of its sounds are clear, which is too few to ",
        "judge it: noise, echo or distance can hide the rest."
      if has_best: echo &"So `{paramStr(5)}` is not written."
      return 0
    echo &"File holds {span.spellSpan}."
    echo &"{int(round(100 * take.share_clear))}% of its sounds are clear."
    let words = PASSAGE[span].text.words
    for repeat in reading.repeats:
      let said = words[repeat.words].join(" ")
      echo &"  {repeat.time.spellTime}  `{said}` is cut, since it is better at ",
        &"{repeat.time_kept.spellTime}."

    # Name slips under sentence of each, in order of time.
    let
      said = sentences[span].joinSaid
      slips_stress = reading.scores.findSlipsStress(reading.stresses, said)
    var
      count = 0  # Counts sentences to read again.
      word = 0  # Counts words before sentence.
    for i, sentence in take.sentences:
      let
        own = span.a + i
        text = PASSAGE[own].text
        is_right = sentence.slips.len == 0 and sentence.isClear
      var lines: seq[tuple[time: int, line: string]]
      for slip in sentence.slips:
        let time = reading.toWhole(slip.time)
        lines.add (time, slip.explain(sentences[own], text.words, time))
      for slip in slips_stress:
        if slip.word notin word .. word + sentences[own][^1].word: continue
        let time = reading.toWhole(slip.time)
        lines.add (time, slip.explain(said, words, time))
      word += sentences[own][^1].word + 1
      if is_right and lines.len == 0: continue
      count += ord(not is_right)
      echo(
        if is_right: &"Practise the stress of {own.spellPlace}: {text}"
        else: &"Read {own.spellPlace} again: {text}"
      )
      if not sentence.isClear:
        echo &"  {int(round(100 * sentence.share_clear))}% of its sounds are clear."
      for (_, line) in lines.sortedByIt(it.time): echo line
    echo &"{count} of {span.len} parts to read again."
    echo &"The stress fell on another vowel in {slips_stress.len} of ",
      &"{said.countIt(it.is_stressed == some(true))} long words."
    for habit in take.habits(sentences[span]):
      echo &"`{habit.letter}` went wrong in {habit.slips} of its {habit.count} places: ",
        "practise it first."
    if has_best: writeFile(paramStr(5), reading.wave.amplify.toFile)
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1


when isMainModule:
  quit main()
