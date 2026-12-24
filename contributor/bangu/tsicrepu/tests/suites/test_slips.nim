## Hold that each slip of reader is found at its place, and that right reading has none.
##   Speech is chances made for each law: each sound is some frames of it, with silence around.
##   Real judge hears synthetic voices, whose counts stand in `PROVENANCE.md`, Slips.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, unittest]

import ../../app/teaching/[alignments, passage, readings, sentences, slips, texts]
import ../../src/tsicrepu


const  #  Fix samples and form of speech.
  SPEECHES = 300  ## Count random speeches that each law takes.
  SEED = 919  ## Fix seed, so each run makes same speeches.
  FRAMES_SOUND = 2..4  ## Bound frames of one sound; extra one of single frame has no weight.
  FRAMES_SILENCE = 1..6  ## Bound frames of silence after sound, so that same sounds stay apart.
  FRAMES_PAUSE = 20..100  ## Bound frames of pause, which one silence in ten is, i.e. 0.4 to 2 s.
  CHANCE_CLEAR = 0.9'f32  ## Fix chance of what is said, whose rest is silence.


func toShares(reading: int): Shares =
  ## Give chances of one frame that says reading, or silence.
  for is_vowel in [false, true]:
    if Phone(role: Role.Foreign, is_vowel: is_vowel).reading == reading:
      result.foreign[is_vowel] = CHANCE_CLEAR
  for sound in Sound:
    if Phone(role: Role.Plain, sound: sound).reading == reading: result.plain[sound] = CHANCE_CLEAR
    if Phone(role: Role.Glide, sound: sound).reading == reading: result.glide[sound] = CHANCE_CLEAR
  result.silent = if reading == SILENCE: 1 else: 1 - CHANCE_CLEAR


func speak(sounds: seq[int]; state: var Rand): tuple[scores: Scores, places: seq[Slice[int]]] =
  ## Make speech that says sounds, and give frames of each one.
  var frames = newSeqWith(state.rand(FRAMES_SILENCE), SILENCE.toShares)
  for sound in sounds:
    let count = state.rand(FRAMES_SOUND)
    result.places.add frames.len..frames.len+count-1
    frames.add newSeqWith(count, sound.toShares)
    let is_pause = state.rand(9) == 0
    frames.add newSeqWith(
      state.rand(if is_pause: FRAMES_PAUSE else: FRAMES_SILENCE), SILENCE.toShares)
  result.scores = frames.toScores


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
      let (scores, places) = utterance.sounds.speak(state)
      check scores.align(utterance.sounds).places == places
      check scores.findSlips(utterance.sounds).len == 0


  test "Sound swapped for other one is named, with what was heard":
    for utterance in utterances:
      let at = state.rand(utterance.sounds.high)
      var said = utterance.sounds
      said[at] = utterance.sounds.other(at, state)
      let
        (scores, places) = said.speak(state)
        found = scores.findSlips(utterance.sounds)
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
      let found = speak(sounds[0..<at] & sounds[at+1..^1], state).scores.findSlips(sounds)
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
        found = said.speak(state).scores.findSlips(utterance.sounds)
      check found.len == 1
      check (found[0].fault, found[0].at, found[0].reading) == (Fault.Extra, at, extra)


  test "Sound outside text is named where it stands near, since no phrase takes audio past that":
    let silence = SILENCE.toShares
    for utterance in utterances:
      let
        (scores, places) = utterance.sounds.speak(state)
        extra = utterance.sounds.other(0, state)
        own = scores[places[0].a..places[^1].b]
        wide = [2, 10, 20, 30, 60][state.rand(4)]  # Counts frames of silence between.
        said = newSeqWith(3, extra.toShares).toScores
        gap = newSeqWith(wide, silence).toScores
      if extra == utterance.sounds[^1]: continue
      for (speech, at) in [(said & gap & own, 0), (own & gap & said, utterance.sounds.len)]:
        let found = speech.findSlips(utterance.sounds)
        if wide > 25: check found.len == 0
        else: check found.mapIt((it.fault, it.at, it.reading)) == [(Fault.Extra, at, extra)]


  test "Sound that lojban lacks is slip where text has none, and no slip in place of one":
    for utterance in utterances:
      let
        at = state.rand(1..utterance.sounds.high)
        foreign = Phone(role: Role.Foreign, is_vowel: state.rand(1) == 0).reading
        extra = utterance.sounds[0..<at] & foreign & utterance.sounds[at..^1]
        found = extra.speak(state).scores.findSlips(utterance.sounds)
      check found.mapIt((it.fault, it.at, it.reading)) == [(Fault.Extra, at, foreign)]
      var swapped = utterance.sounds
      swapped[at] = foreign
      check swapped.speak(state).scores.findSlips(utterance.sounds).allIt(it.fault != Fault.Swapped)


  test "Speech too short for its text is one slip":
    let sounds = "coi munje".toSaid.mapIt(it.reading)
    check newSeqWith(3, SILENCE.toShares).toScores.findSlips(sounds).len == 1
    check newSeq[Shares]().toScores.findSlips(sounds).len == 1


  test "File gives run of sentences that it holds":
    let sentences = PASSAGE.mapIt(it.text.toSaid.mapIt(it.reading))
    check sentences.concat.speak(state).scores.findSentences(sentences) == 0..sentences.high
    for (i, j) in [(0, 0), (0, 1), (0, 11), (3, 3), (5, 8), (20, 28), (28, 28)]:
      check sentences[i..j].concat.speak(state).scores.findSentences(sentences) == i..j
