## Write what judge found in reading of passage, for speaker who hears it and reads again.
##   Each sentence stands once, with its slips in order of time.
##     Sentence with wrong sound, or with too few clear ones, is one to read again.
##     Sentence with wrong stress alone still teaches, so speaker practises it and may read on.
##   Word that lacks vowel names no stress, since speaker mostly left such word out.
##     Its other vowel then stands in audio of other word, whose stress it would take.
##   Text is for person alone, so no program reads it but its suite.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, options, sequtils, strformat, strutils]

import ./[passage, phrases, readings, repeats, slips, slips_stress, splices, texts]


func spellTime(milliseconds: int): string =
  ## Spell time as minutes and seconds.
  let seconds = milliseconds div 1_000
  &"{seconds div 60}:{seconds mod 60:02}"

func spellShare(share: float): string = &"{int(round(100 * share))}% of its sounds are clear"
  ## Spell share of clear sounds.

func spellSound(reading: int): string =
  ## Spell sound that was heard, which lojban can lack.
  if reading.letter.len > 0: &"`{reading.letter}`" else: "sound that lojban lacks"


func explain(slip: Slip; said: seq[Said]; words: seq[string]): string =
  ## Say what was heard, in place of what, and in which word of sentence.
  let
    at = min(slip.at, said.high)
    word = words[said[at].word]
  result = &"`{word}`: "
  result.add case slip.fault
    of Fault.Extra:
      let place = if slip.at > said.high: "after" else: "before"
      &"{slip.reading.spellSound} was heard {place} `{said[at].reading.letter}`"
    of Fault.Missing: &"`{said[at].reading.letter}` was not heard"
    of Fault.Swapped:
      &"{slip.reading.spellSound} was heard in place of `{said[at].reading.letter}`"


func explain(slip: SlipStress; said: seq[Said]; words: seq[string]): string =
  ## Say which syllable of word took stress, in place of which one.
  let
    word = words[said[slip.at].word]
    first = said.mapIt(it.word).find(said[slip.at].word)
    (heard, right) = (word.toSyllables(slip.at - first), word.toSyllables(slip.at_rule - first))
  &"`{word}`: stress was heard as `{heard}`, in place of `{right}`"


func isWhole(said: seq[Said]; word: int; slips: seq[Slip]): bool =
  ## Say whether speaker said each vowel of long word of sentence.
  not slips.anyIt(it.fault == Fault.Missing and said[it.at].word == word and
    said[it.at].is_stressed.isSome)


func spellRepeats*(reading: Reading): string =
  ## Name words that were cut out of reading, since speaker said them at other time of it too.
  ##   Later saying also wins over one that is better by little, and reader learns that.
  let words = PASSAGE[reading.span].text.words
  for repeat in reading.repeats:
    let reason =
      if repeat.weight > 0: "since it is better at " & repeat.time_kept.spellTime
      elif repeat.weight < 0: "though it was a little better than at " & repeat.time_kept.spellTime
      else: "though it was as good as at " & repeat.time_kept.spellTime
    result.add &"  {repeat.time.spellTime}  `{words[repeat.words].join(\" \")}` is cut, {reason}.\n"


func toReport*(splices: openArray[Splice]; span: Slice[int]): string =
  ## Say what became of each recording of few words, in reading of these sentences.
  ##   Times are those of joined reading.
  ##   Slip in recording says why its word is not taken, so speaker can read it once more.
  let
    sentences = PASSAGE[span].mapIt(it.text.toSaid)
    said = sentences.joinSaid
    words = PASSAGE[span].text.words
  for i, splice in splices:
    let taken = words[splice.taken].join(" ")
    result.add &"Recording {i + 1} of few words: "
    if splice.words.len == 0: result.add "holds no word of reading.\n"
    elif splice.taken.len > 0:
      var place, first = 0  # Finds sentence that holds first word that is taken.
      while first + sentences[place][^1].word < splice.taken.a:
        first += sentences[place][^1].word + 1
        inc place
      result.add &"`{taken}` now stands in {(span.a + place).spellPlace}, at " &
        &"{splice.time.spellTime}" &
        (if splice.weight > 0: ".\n" else: ", though old one was as good.\n")
    elif splice.slips.len > 0: result.add "went wrong too, so nothing of it is used.\n"
    else: result.add &"`{words[splice.words].join(\" \")}` is better in reading.\n"
    for slip in splice.slips: result.add &"  {slip.explain(said, words)}\n"


func toReport*(reading: Reading, take: Take): string =
  ## Write what reading holds, what was cut out of it, and what to read again or to practise.
  ##   Take too unclear to judge gives its reason alone.
  if not take.isClear:
    return take.share_clear.spellShare &
        ", which is too few to judge it: noise, echo or distance can hide the rest.\n"
  let
    span = reading.span
    sentences = PASSAGE[span].mapIt(it.text.toSaid)
    slips_stress = reading.scores.findSlipsStress(reading.stresses, sentences)
  result = &"File holds {span.spellSpan}.\n{take.share_clear.spellShare}.\n"
  result.add reading.spellRepeats

  # Name slips under sentence of each.
  var count, count_stress = 0  # Count sentences to read again, and words with wrong stress.
  for i, sentence in take.sentences:
    let
      (place, text) = ((span.a + i).spellPlace, PASSAGE[span.a+i].text)
      words = text.words
    var lines: seq[tuple[time: int, line: string]]
    for slip in sentence.slips: lines.add (slip.time, slip.explain(sentences[i], words))
    for slip in slips_stress[i]:
      if not sentences[i].isWhole(sentences[i][slip.at].word, sentence.slips): continue
      lines.add (slip.time, slip.explain(sentences[i], words))
      inc count_stress
    if sentence.slips.len > 0 or not sentence.isClear:
      inc count
      result.add &"Read {place} again: {text}\n"
    elif lines.len > 0: result.add &"Practise the stress of {place}: {text}\n"
    if not sentence.isClear: result.add &"  {sentence.share_clear.spellShare}.\n"
    for (time, line) in lines.sortedByIt(it.time):
      result.add &"  {reading.toWhole(time).spellTime}  {line}\n"

  # Count what to do, and name what to practise first.
  let count_long = sentences.concat.countIt(it.is_stressed == some(true))
  result.add &"{count} of {span.len} parts to read again.\n"
  result.add &"The stress fell on another vowel in {count_stress} of {count_long} long words.\n"
  for habit in take.habits(sentences):
    result.add &"`{habit.letter}` went wrong in {habit.slips} of its {habit.count} places: " &
      "practise it first.\n"
