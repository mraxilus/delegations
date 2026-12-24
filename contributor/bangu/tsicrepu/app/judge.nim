## Judge reading of passage, and name each sentence to read again, with what was heard in it.
##   File holds whole passage, or one sentence of it that was read again.
##   `nim r tools/build.nim judge <file>` fetches model and runs this, in release mode.
##   Nothing of reading is kept.
##   Exit: 0 done, 1 file or model would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, os, sequtils, strformat, strutils]

import ../src/tsicrepu
import ./teaching/[alignments, passage, phrases, readings, slips, texts]


func spellTime(milliseconds: int): string =
  ## Spell time as minutes and seconds.
  let seconds = milliseconds div 1_000
  &"{seconds div 60}:{seconds mod 60:02}"


func explain(slip: Slip, said: seq[Said], words: seq[string]): string =
  ## Say what was heard, in place of what, in which word.
  let
    at = min(slip.at, said.high)
    word = words[said[at].word]
  result = &"  {slip.time.spellTime}  `{word}`: "
  result.add case slip.fault
    of Fault.Extra:
      let place = if slip.at > said.high: "after" else: "before"
      &"`{slip.reading.letter}` was heard {place} `{said[at].reading.letter}`"
    of Fault.Missing: &"`{said[at].reading.letter}` was not heard"
    of Fault.Swapped:
      &"`{slip.reading.letter}` was heard in place of `{said[at].reading.letter}`"


proc main(): int =
  ## Print slips of reading that last argument names, sentence by sentence.
  ##   Others name library, model and list of its symbols.
  if paramCount() != 4:
    stderr.writeLine "Usage: judge <library> <model> <symbols> <file.wav>"
    return 2
  try:
    let
      recogniser = initRecogniser(paramStr(1), paramStr(2), paramStr(3))
      wave = readFile(paramStr(4)).toWave
    proc hear(spectrum: Spectrum): seq[Shares] = recogniser.hear(spectrum)
      ## Give chances of one window through model.
    let
      scores = wave.toSpectrum.hearWhole(hear).toScores
      sentences = PASSAGE.mapIt(it.text.toSaid)
      span = scores.findSentences(sentences.mapIt(it.mapIt(it.reading)))
      reading = scores.toReading(sentences[span])
    echo if span.len == 1: &"File holds sentence {span.a + 1}."
      else: &"File holds all {span.len} sentences."
    echo &"{int(round(100 * reading.share_clear))}% of its sounds are clear."
    if not reading.isClear:
      echo "Too few are clear to judge it: noise, echo or distance can hide the rest."
      return 0

    # Name slips under sentence of each.
    var count = 0
    for i, sentence in reading.sentences:
      if sentence.slips.len == 0: continue
      inc count
      let own = span.a + i
      echo &"Read sentence {own + 1} again: {PASSAGE[own].text}"
      for slip in sentence.slips: echo slip.explain(sentences[own], PASSAGE[own].text.words)
    echo &"{count} of {span.len} sentences to read again."
    for habit in reading.habits(sentences[span]):
      echo &"`{habit.letter}` went wrong in {habit.slips} of its {habit.count} places: ",
        "practise it first."
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1


when isMainModule:
  quit main()
