## Find long word whose stress speaker put on other vowel than rule does (`texts.nim`).
##   Other vowel should be stressed itself, and by far more surely than vowel of rule.
##     So voice that stresses no vowel of word, or two alike, has no slip.
##   Sound that was swapped or lost is matter of `slips.nim`, and its vowel still takes part here.
##     Word that speaker left out can so take false name, which `reports.nim` drops.
##   Such word still teaches its sounds, since course learns no stress from speaker.
##   Bounds come from synthetic voices, on 2026-12-26 (`PROVENANCE.md`, Slips).
##     Cost: one wrong stress in three is missed, and some right word is named.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, sequtils]

import ./[alignments, texts]


const  #  Fix bounds that name slip.
  WEIGHT_STRESS = 2.0  ## Fix least weight of other vowel beside that of rule.
  ODDS_STRESSED = 0.0  ## Fix least log odds of stress on other vowel, i.e. chance of one in two.

type SlipStress* = object
  ## Define long word of sentence whose stress fell on other vowel.
  at*, at_rule*: int  ## Give sound of sentence that took stress, and one that rule stresses.
  weight*: float  ## Say by how much log odds of stress on one top those on other.
  time*: int  ## Give millisecond of speech where word starts.


func odds(chance: float): float = ln(chance / (1 - chance))
  ## Give log odds of chance, which are infinite where it is certain.
  ##   Two certain ones differ by no number, which tops no bound, so such word is no slip.


func findSlipsStress*(
  scores: Scores; stresses: openArray[float32]; sentences: openArray[seq[Said]]
): seq[seq[SlipStress]] =
  ## Find each long word whose stress fell on other vowel, sentence by sentence.
  ##   Speech holds these sentences, all of them in order.
  ##   Chance of stress in each frame stands in `stresses`.
  ##     That of vowel is one of frame where vowel is clearest, as part of model learned it.
  ##   Speech too short for its text gives none, since `findSlips` tells of that.
  let
    said = sentences.joinSaid
    places = scores.align(said.mapIt(it.reading)).places
  result.setLen(sentences.len)
  if places.len == 0: return

  # Read stress of each vowel that rule names, where vowel is clearest.
  var odds_stress = newSeq[float](said.len)
  for at, sound in said:
    if sound.is_stressed.isNone: continue
    let clearest = places[at].a + places[at].mapIt(scores[it][sound.reading]).maxIndex
    odds_stress[at] = float(stresses[clearest]).odds

  # Find vowel of each long word that tops one that rule stresses.
  var open = 0  # Counts sounds before sentence.
  for i, sentence in sentences:
    for at_rule, sound in sentence:
      if sound.is_stressed != some(true): continue
      var
        slip = SlipStress(at_rule: at_rule)
        highest = -Inf
      for at, other in sentence:
        if other.word != sound.word or other.is_stressed != some(false): continue
        if odds_stress[open+at] > highest: (slip.at, highest) = (at, odds_stress[open+at])
      if highest < ODDS_STRESSED: continue
      slip.weight = highest - odds_stress[open+at_rule]
      slip.time = places[open+sentence.mapIt(it.word).find(sound.word)].a * MILLISECONDS_FRAME
      if slip.weight > WEIGHT_STRESS: result[i].add slip
    open += sentence.len
