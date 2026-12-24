## Hold that each slip of reader is found at its place, and that right reading has none.
##   Speech is chances made for each law (`reader.nim`).
##   Real judge hears synthetic voices, whose counts stand in `PROVENANCE.md`, Slips.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, unittest]

import ../../app/teaching/[alignments, passage, readings, sentences, slips, texts]
import ../../src/tsicrepu
import ./reader


const  #  Fix samples.
  SPEECHES = 300  ## Count random speeches that each law takes.
  SEED = 919  ## Fix seed, so each run makes same speeches.


func other(sounds: seq[int]; at: int; state: var Rand): int =
  ## Draw plain letter that differs from sound and from both neighbours.
  while true:
    let sound = state.rand(Sound.B..Sound.Z)
    result = Phone(role: Role.Plain, sound: sound).reading
    if result notin sounds[max(0, at-1)..min(sounds.high, at+1)]: return


func run(sounds: seq[int], at: int): Slice[int] =
  ## Give places of same letter around sound, as in `ii`, where one said sound can serve each.
  ##   Other sound said for one of them can look extra beside rest, and nothing in speech tells.
  result = at..at
  while result.a > 0 and sounds[result.a-1].letter == sounds[at].letter: dec result.a
  while result.b < sounds.high and sounds[result.b+1].letter == sounds[at].letter: inc result.b



suite "Internal: Slips":
  setup:
    var state = initRand(SEED)
    let utterances = newSeqWith(SPEECHES, state.utter).filterIt(it.sounds.len >= 3)


  test "Each sound stands at its own frames, and right reading has no slip":
    for utterance in utterances:
      let speech = utterance.sounds.speak
      check speech.scores.align(utterance.sounds).places == speech.places
      check speech.scores.findSlips(utterance.sounds).len == 0
      check speech.scores.shareClear(speech.places, utterance.sounds) == 1


  test "Sound swapped for other one is named, with what was heard":
    for utterance in utterances:
      let at = state.rand(utterance.sounds.high)
      var said = utterance.sounds
      said[at] = utterance.sounds.other(at, state)
      let found = said.speak.scores.findSlips(utterance.sounds)
      check found.len == 1
      check found[0].reading == said[at]
      let run = utterance.sounds.run(at)
      if run.len == 1: check (found[0].fault, found[0].at) == (Fault.Swapped, at)
      else: check found[0].fault != Fault.Missing and found[0].at in run.a..run.b+1


  test "Sound that is missing is named":
    for utterance in utterances:
      let
        at = state.rand(1..utterance.sounds.high)
        sounds = utterance.sounds
      if sounds[at].letter in [sounds[at-1].letter, sounds[min(sounds.high, at+1)].letter]: continue
      let found = speak(sounds[0..<at] & sounds[at+1..^1]).scores.findSlips(sounds)
      check found.len == 1
      check (found[0].fault, found[0].at) == (Fault.Missing, at)


  test "Sound that text lacks is named before next one, however long speaker pauses there":
    for utterance in utterances:
      let
        at = state.rand(1..utterance.sounds.high)
        extra = utterance.sounds.other(at, state)
      if utterance.sounds[at-1] == extra: continue  # One long sound says both.
      let
        said = utterance.sounds[0..<at] & extra & utterance.sounds[at..^1]
        found = said.speak.scores.findSlips(utterance.sounds)
      check found.len == 1
      check (found[0].fault, found[0].at, found[0].reading) == (Fault.Extra, at, extra)


  test "Sound outside text is named where it stands near, since no phrase takes audio past that":
    let silence = SILENCE.toShares
    for utterance in utterances:
      let
        speech = utterance.sounds.speak
        extra = utterance.sounds.other(0, state)
        own = speech.scores[speech.places[0].a..speech.places[^1].b]
        wide = [2, 10, 20, 30, 60][state.rand(4)]  # Counts frames of silence between.
        said = newSeqWith(3, extra.toShares).toScores
        gap = newSeqWith(wide, silence).toScores
      if extra == utterance.sounds[^1]: continue
      for (scores, at) in [(said & gap & own, 0), (own & gap & said, utterance.sounds.len)]:
        let found = scores.findSlips(utterance.sounds)
        if wide > 25: check found.len == 0
        else: check found.mapIt((it.fault, it.at, it.reading)) == [(Fault.Extra, at, extra)]


  test "Sound that lojban lacks is slip where text has none, and no slip in place of one":
    for utterance in utterances:
      let
        at = state.rand(1..utterance.sounds.high)
        foreign = Phone(role: Role.Foreign, is_vowel: state.rand(1) == 0).reading
        extra = utterance.sounds[0..<at] & foreign & utterance.sounds[at..^1]
        found = extra.speak.scores.findSlips(utterance.sounds)
      check found.mapIt((it.fault, it.at, it.reading)) == [(Fault.Extra, at, foreign)]
      var swapped = utterance.sounds
      swapped[at] = foreign
      check swapped.speak.scores.findSlips(utterance.sounds).allIt(it.fault != Fault.Swapped)


  test "Speech too short for its text is one slip":
    let sounds = "coi munje".toSaid.mapIt(it.reading)
    check newSeqWith(3, SILENCE.toShares).toScores.findSlips(sounds).len == 1
    check newSeq[Shares]().toScores.findSlips(sounds).len == 1


  test "File gives run of sentences that it holds":
    let sentences = PASSAGE.mapIt(it.text.toSaid.mapIt(it.reading))
    check sentences.concat.speak.scores.findSentences(sentences) == 0..sentences.high
    for (i, j) in [(0, 0), (0, 1), (0, 11), (3, 3), (5, 8), (20, 28), (28, 28)]:
      check sentences[i..j].concat.speak.scores.findSentences(sentences) == i..j
