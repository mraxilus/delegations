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
  CHANCE_CLEAR = 0.9'f32  ## Fix chance of what is said, whose rest is silence.


func toShares(reading: int): Shares =
  ## Give chances of one frame that says reading, or silence.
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
    frames.add newSeqWith(state.rand(FRAMES_SILENCE), SILENCE.toShares)
  result.scores = frames.toScores


func other(sounds: seq[int]; at: int; state: var Rand): int =
  ## Draw plain letter that differs from sound and from both neighbours.
  while true:
    let sound = state.rand(Sound.B..Sound.Z)
    result = Phone(role: Role.Plain, sound: sound).reading
    if result notin sounds[max(0, at-1)..min(sounds.high, at+1)]: return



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
      check found[0].fault == Fault.Swapped
      check (found[0].at, found[0].reading) == (at, said[at])


  test "Sound that is missing is named":
    for utterance in utterances:
      let
        at = state.rand(1..utterance.sounds.high)
        sounds = utterance.sounds
      if sounds[at].letter in [sounds[at-1].letter, sounds[min(sounds.high, at+1)].letter]: continue
      let found = speak(sounds[0..<at] & sounds[at+1..^1], state).scores.findSlips(sounds)
      check found.len == 1
      check (found[0].fault, found[0].at) == (Fault.Missing, at)


  test "Sound that text lacks is named before next one":
    for utterance in utterances:
      let
        at = state.rand(utterance.sounds.len)
        extra = utterance.sounds.other(min(at, utterance.sounds.high), state)
      if at > 0 and utterance.sounds[at-1] == extra: continue  # One long sound says both.
      let
        said = utterance.sounds[0..<at] & extra & utterance.sounds[at..^1]
        found = said.speak(state).scores.findSlips(utterance.sounds)
      check found.len == 1
      check (found[0].fault, found[0].at, found[0].reading) == (Fault.Extra, at, extra)


  test "Speech too short for its text is one slip":
    let sounds = "coi munje".toSaid.mapIt(it.reading)
    check newSeqWith(3, SILENCE.toShares).toScores.findSlips(sounds).len == 1
    check newSeq[Shares]().toScores.findSlips(sounds).len == 1


  test "File gives sentence that it holds, or all of them":
    let sentences = PASSAGE.mapIt(it.text.toSaid.mapIt(it.reading))
    check sentences.concat.speak(state).scores.findSentences(sentences) == 0..sentences.high
    for i in 1..sentences.high:
      check sentences[i].speak(state).scores.findSentences(sentences) == i..i
