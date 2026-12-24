## Hold that phrases of reading say its text whole, and that slip keeps sentence from teaching.
##   Speech holds sentences of passage, and its chances are made (`reader.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, unittest]

import ../../app/teaching/[alignments, passage, phrases, readings, texts]
import ../../src/tsicrepu
import ./reader


const  #  Fix samples.
  SEED = 919  ## Fix seed, so each run makes same speeches.
  READINGS_RANDOM = 5  ## Count random readings that each law takes.
  SENTENCES = 1..6  ## Name sentences of passage that laws read, since cost grows with square.
  FRAMES_MOST = 300  ## Bound frames of phrase that holds two words or more, from sound to sound.



suite "Internal: Phrases":
  setup:
    let
      sentences = PASSAGE[SENTENCES].mapIt(it.text.toSaid)
      texts = sentences.mapIt(it.mapIt(it.reading))


  test "Phrases of right reading say each sentence whole, in order, and never overlap":
    for take in 1..READINGS_RANDOM:
      let reading = texts.concat.speak(take).scores.toReading(sentences)
      check reading.isClear
      check reading.sentences.len == sentences.len
      var last = -1
      for i, sentence in reading.sentences:
        check sentence.slips.len == 0
        check sentence.phrases.mapIt(it.readings).concat == texts[i]
        for phrase in sentence.phrases:
          check phrase.frames.a >= last  # Neighbours can share frame between them.
          last = phrase.frames.b


  test "Phrase is short, and holds whole words":
    let speech = texts.concat.speak
    var at = 0
    for i, sentence in speech.scores.toReading(sentences).sentences:
      var own = 0
      for phrase in sentence.phrases:
        let count = phrase.readings.len
        if own > 0: check sentences[i][own].word != sentences[i][own-1].word
        if sentences[i][own].word != sentences[i][own+count-1].word:
          check speech.places[at+count-1].b - speech.places[at].a < FRAMES_MOST
        check phrase.frames.a <= speech.places[at].a
        check phrase.frames.b >= speech.places[at+count-1].b
        at += count
        own += count


  test "Sentence with slip gives no phrase, and each other one gives all":
    for i in 0..sentences.high:
      var
        said = texts
        at = said[i].len div 2
      while said[i][at].letter in [said[i][at-1].letter, said[i][at+1].letter]:
        inc at  # One long sound says both.
      said[i].delete(at)
      let reading = said.concat.speak.scores.toReading(sentences)
      for j, sentence in reading.sentences:
        check (sentence.phrases.len == 0) == (i == j)
        check (sentence.slips.len > 0) == (i == j)


  test "Sound between two sentences keeps both from teaching, and is named in later one":
    let extra = Phone(role: Role.Plain, sound: Sound.X).reading
    for i in 1..sentences.len:
      if extra in [texts[i-1][^1], texts[min(i, texts.high)][0]]: continue
      let
        said = concat(texts[0..<i].concat, @[extra], texts[i..^1].concat)
        reading = said.speak.scores.toReading(sentences)
        named = min(i, sentences.high)  # Sound after whole text is named in last sentence.
      for j, sentence in reading.sentences:
        check (sentence.phrases.len == 0) == (j in [i-1, i])
        check (sentence.slips.len > 0) == (j == named)


  test "Sound that speaker never says is habit, and no other one is":
    let
      reading = texts.concat.filterIt(it.letter != "r").speak.scores.toReading(sentences)
      habits = reading.habits(sentences)
    check habits.mapIt(it.letter) == @["r"]
    check habits[0].count == texts.concat.countIt(it.letter == "r")
    check habits[0].slips == habits[0].count


  test "Reading with few clear sounds is not judged":
    var
      frames = texts.concat.speak.frames
      state = initRand(SEED)
    for shares in frames.mitems:
      if state.rand(1.0) < 0.9: shares = SILENCE.toShares
    check not frames.toScores.toReading(sentences).isClear
