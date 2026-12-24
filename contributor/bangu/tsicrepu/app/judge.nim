## Judge reading of passage, and name each sentence to read again, with what was heard in it.
##   File holds whole passage, or one sentence of it that was read again.
##   `nim r tools/build.nim judge <file>` fetches model and runs this, in release mode.
##   Nothing of reading is kept once run ends.
##   Exit: 0 done, 1 file or model would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, sequtils, strformat, strutils]

import ../src/tsicrepu
import ./teaching/[alignments, passage, readings, slips, texts]


func spellTime(milliseconds: int): string =
  ## Spell time as minutes and seconds.
  let seconds = milliseconds div 1_000
  &"{seconds div 60}:{seconds mod 60:02}"


func spellSpan(span: Slice[int]): string =
  ## Spell which sentences of passage file holds.
  if span.len == PASSAGE.len: &"all {span.len} sentences"
  elif span.len == 1: &"sentence {span.a + 1}"
  else: &"sentences {span.a + 1} to {span.b + 1}"


func spellSound(reading: int): string =
  ## Spell sound that was heard, which lojban can lack.
  if reading.letter.len > 0: &"`{reading.letter}`" else: "sound that lojban lacks"


func explain(slip: Slip, said: seq[Said], words: seq[string]): string =
  ## Say what was heard, in place of what, in which word.
  let
    at = min(slip.at, said.high)
    word = words[said[at].word]
  result = &"  {slip.time.spellTime}  `{word}`: "
  result.add case slip.fault
    of Fault.Extra: &"{slip.reading.spellSound} was heard before `{said[at].reading.letter}`"
    of Fault.Missing: &"`{said[at].reading.letter}` was not heard"
    of Fault.Swapped:
      &"{slip.reading.spellSound} was heard in place of `{said[at].reading.letter}`"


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
      found = scores.findSlips(sentences[span].concat.mapIt(it.reading))
    echo &"File holds {span.spellSpan}."

    # Name slips under sentence of each.
    var
      first = 0  # Sounds of sentences before.
      count = 0
    for i in span:
      let own = found.filterIt(it.at >= first and it.at < first + sentences[i].len)
      if own.len > 0:
        inc count
        echo &"Read sentence {i + 1} again: {PASSAGE[i].text}"
        for slip in own:
          var placed = slip
          placed.at -= first
          echo placed.explain(sentences[i], PASSAGE[i].text.words)
      first += sentences[i].len
    echo &"{count} of {span.len} sentences to read again."
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1


when isMainModule:
  quit main()
