## Hold that long word stressed on other vowel is found, and that no other word is.
##   Speech is chances made for each law (`reader.nim`).
##   Real judge hears synthetic voices, whose counts stand in `PROVENANCE.md`, Slips.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, unittest]

import ../../app/teaching/[alignments, sentences, slips_stress, texts]
import ./reader


const  #  Fix samples, and chances that model gives.
  SPEECHES = 300  ## Count random speeches that each law takes.
  WORDS_LEAST = 200  ## Fix least long words that law should hold for, so guard passes enough.
  SEED = 919  ## Fix seed, so each run makes same speeches.
  CHANCE_STRESSED = 0.9'f32  ## Fix chance of stress on vowel that voice stresses.
  CHANCE_OTHER = 0.1'f32  ## Fix it on every other vowel, and where no vowel stands.
  SHARE_SOFT = 0.7'f32
    ## Fix share of its chance that sound keeps where it is less clear, and still beats silence.


func stressed(speech: Speech, chances: openArray[float32]): seq[float32] =
  ## Give chance of stress in each frame, where text gives one for each sound.
  result = newSeqWith(speech.frames.len, CHANCE_OTHER)
  for i, place in speech.places:
    for frame in place: result[frame] = chances[i]


func toChances(stresses: seq[bool]): seq[float32] =
  ## Give chance that model gives each sound, which voice stresses or not.
  stresses.mapIt(if it: CHANCE_STRESSED else: CHANCE_OTHER)


func expected(said: seq[Said], stresses: seq[bool]): seq[(int, int)] =
  ## Give vowel that voice stressed, and vowel of rule, where those differ.
  ##   Each long word has one stressed vowel here, and glide of diphthong is no vowel.
  for at_rule, sound in said:
    if sound.is_stressed != some(true) or stresses[at_rule]: continue
    for at, other in said:
      if other.word == sound.word and other.is_stressed.isSome and stresses[at]:
        result.add (at, at_rule)



suite "Internal: Slips of stress":
  setup:
    var
      state = initRand(SEED)
      count = 0  # Counts long words that law held for.


  test "Voice that follows rule of 3.9 has none, whichever short words it stresses":
    for _ in 1..SPEECHES:
      let
        utterance = state.utter
        speech = utterance.sounds.speak
        said = utterance.text.toSaid
      count += said.countIt(it.is_stressed == some(true))
      check speech.scores.findSlipsStress(
        speech.stressed(utterance.stresses.toChances), [said])[0].len == 0
    check count > WORDS_LEAST


  test "Each long word stressed on other vowel is named, with both vowels and its time":
    for _ in 1..SPEECHES:
      let
        utterance = state.utter(chance_moved = 1)
        speech = utterance.sounds.speak
        said = utterance.text.toSaid
        slips = speech.scores.findSlipsStress(
          speech.stressed(utterance.stresses.toChances), [said])[0]
        words = said.expected(utterance.stresses)
      count += words.len
      check slips.mapIt((it.at, it.at_rule)) == words
      for slip in slips:
        check slip.time == speech.places[said.mapIt(it.word).find(said[slip.at].word)].a * 20
    check count > WORDS_LEAST


  test "Each slip stands in its own sentence, and counts sounds from there":
    for _ in 1..SPEECHES div 10:
      let
        utterances = newSeqWith(3, state.utter(chance_moved = 1))
        sentences = utterances.mapIt(it.text.toSaid)
        speech = utterances.mapIt(it.sounds).concat.speak
        slips = speech.scores.findSlipsStress(
          speech.stressed(utterances.mapIt(it.stresses).concat.toChances), sentences)
      check slips.len == sentences.len
      var open = 0  # Counts sounds before sentence.
      for i, sentence in sentences:
        check slips[i].mapIt((it.at, it.at_rule)) == sentence.expected(utterances[i].stresses)
        for slip in slips[i]:
          let first = sentence.mapIt(it.word).find(sentence[slip.at].word)
          check slip.time == speech.places[open+first].a * 20
        open += sentence.len


  test "Word takes no stress of word beside it":
    let
      said = "klama gerku".toSaid
      speech = said.mapIt(it.reading).speak
    for (at, at_rule) in [(4, 2), (9, 6)]:  # Voice stresses last vowel of one word, and no other.
      var chances = newSeqWith(said.len, CHANCE_OTHER)
      chances[at] = CHANCE_STRESSED
      let slips = speech.scores.findSlipsStress(speech.stressed(chances), [said])[0]
      check slips.mapIt((it.at, it.at_rule)) == [(at, at_rule)]


  test "Word whose vowels are stressed alike has none, be all stressed or none":
    for chance in [CHANCE_STRESSED, CHANCE_OTHER]:
      for _ in 1..SPEECHES div 2:
        let
          utterance = state.utter
          speech = utterance.sounds.speak
          stresses = speech.stressed(newSeqWith(utterance.sounds.len, chance))
        check speech.scores.findSlipsStress(stresses, [utterance.text.toSaid])[0].len == 0


  test "Other vowel is named only where it is stressed itself, and far more surely":
    let
      said = "klama".toSaid
      speech = said.mapIt(it.reading).speak
    for (rule, other, is_named) in [
      (0.1'f32, 0.9'f32, true),
      (0.05'f32, 0.49'f32, false),  # Nobody knows that this one is stressed.
      (0.05'f32, 0.51'f32, true),
      (0.2'f32, 0.62'f32, false),  # Log odds differ by 1.88, and by 2.09 below.
      (0.2'f32, 0.67'f32, true),
      (0'f32, 1'f32, true),  # Certain chance has no logarithm of its odds.
      (1'f32, 0'f32, false),
      (1'f32, 1'f32, false),
    ]:
      checkpoint $rule & " beside " & $other
      let found = speech.scores.findSlipsStress(
        speech.stressed([CHANCE_OTHER, CHANCE_OTHER, rule, CHANCE_OTHER, other]), [said])
      check found[0].len == ord(is_named)


  test "Stress is that of frame where vowel is clearest":
    let said = "klama".toSaid
    for take in 1..SPEECHES div 10:
      let
        speech = said.mapIt(it.reading).speak(take)
        clear = speech.places.mapIt(state.rand(it))
      var
        frames = speech.frames
        stresses = newSeqWith(frames.len, CHANCE_OTHER)
      for i, place in speech.places:
        for at in place:
          stresses[at] = CHANCE_STRESSED  # Each less clear frame would tell otherwise.
          if at == clear[i]: continue
          for chance in frames[at].plain.mitems: chance *= SHARE_SOFT
          frames[at].silent = 1 - SHARE_SOFT
      stresses[clear[2]] = CHANCE_OTHER
      let slips = frames.toScores.findSlipsStress(stresses, [said])[0]
      check slips.mapIt((it.at, it.at_rule)) == [(4, 2)]


  test "Speech too short for its text has none":
    let said = "klama".toSaid
    for count in [0, 3]:
      let
        scores = newSeqWith(count, SILENCE.toShares).toScores
        slips = scores.findSlipsStress(newSeq[float32](count), [said, said])
      check slips == newSeq[seq[SlipStress]](2)
