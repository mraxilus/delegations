## Hold that phrases of reading say its text whole, and that slip keeps sentence from teaching.
##   Speech holds sentences of passage, and its chances are made (`reader.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, unittest]

import ../../app/teaching/[alignments, passage, phrases, readings, texts]
import ../../src/tsicrepu
import ./[reader, recorder]


const  #  Fix samples.
  SEED = 919  ## Fix seed, so each run makes same speeches.
  TAKES_RANDOM = 5  ## Count random takes that each law takes.
  SENTENCES = 1..6  ## Name sentences of passage that laws read, since cost grows with square.
  CHANCE_MUMBLED = 0.6  ## Fix chance of each mumbled sound, beside silence alone.
  FRAMES_MOST = 300  ## Bound frames of phrase that holds two words or more, from sound to sound.



suite "Internal: Phrases":
  setup:
    let
      sentences = PASSAGE[SENTENCES].mapIt(it.text.toSaid)
      texts = sentences.mapIt(it.mapIt(it.reading))


  test "Phrases of right take say each sentence whole, in order, and never overlap":
    for count in 1..TAKES_RANDOM:
      let take = texts.concat.speak(count).scores.toTake(sentences)
      check take.isClear
      check take.sentences.len == sentences.len
      var last = -1
      for i, sentence in take.sentences:
        check sentence.slips.len == 0
        check sentence.phrases.mapIt(it.readings).concat == texts[i]
        for phrase in sentence.phrases:
          check phrase.frames.a >= last  # Neighbours can share frame between them.
          last = phrase.frames.b


  test "Phrase is short, and holds whole words":
    let speech = texts.concat.speak
    var at = 0
    for i, sentence in speech.scores.toTake(sentences).sentences:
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
      let take = said.concat.speak.scores.toTake(sentences)
      for j, sentence in take.sentences:
        check (sentence.phrases.len == 0) == (i == j)
        check (sentence.slips.len > 0) == (i == j)


  test "Sound between two sentences keeps both from teaching, and is named in later one":
    let extra = Phone(role: Role.Plain, sound: Sound.X).reading
    for i in 1..sentences.len:
      if extra in [texts[i-1][^1], texts[min(i, texts.high)][0]]: continue
      let
        said = concat(texts[0..<i].concat, @[extra], texts[i..^1].concat)
        take = said.speak.scores.toTake(sentences)
        named = min(i, sentences.high)  # Sound after whole text is named in last sentence.
      for j, sentence in take.sentences:
        check (sentence.phrases.len == 0) == (j in [i-1, i])
        check (sentence.slips.len > 0) == (j == named)


  test "Sound that speaker never says is habit, and no other one is":
    let
      take = texts.concat.filterIt(it.letter != "r").speak.scores.toTake(sentences)
      habits = take.habits(sentences)
    check habits.mapIt(it.letter) == @["r"]
    check habits[0].count == texts.concat.countIt(it.letter == "r")
    check habits[0].slips == habits[0].count


  test "Sentence that speaker mumbled teaches nothing, though rest of take is clear":
    for i in 0..sentences.high:
      let speech = texts.concat.speak
      var
        frames = speech.frames
        first = texts[0..<i].concat.len
      for place in speech.places[first..<first+texts[i].len]:
        for at in place:  # Sound stays likeliest, yet listener would mark it.
          for shares in [addr frames[at].plain, addr frames[at].glide]:
            for chance in shares[].mitems: chance *= CHANCE_MUMBLED
          frames[at].silent = 1 - CHANCE_MUMBLED
      let take = frames.toScores.toTake(sentences)
      check take.isClear
      for j, sentence in take.sentences:
        check sentence.slips.len == 0
        check sentence.isClear == (i != j)
        check (sentence.phrases.len == 0) == (i == j)


  test "Phrase takes audio of its own frames":
    var
      state = initRand(SEED)
      recording = Recording()
    recording.record(FRAMES_PAUSE, 0, state)
    recording.record(FRAMES_SOUND, HEIGHT, state)
    recording.record(FRAMES_PAUSE, 0, state)
    let
      voice = FRAMES_PAUSE..FRAMES_PAUSE+FRAMES_SOUND-1
      samples = Phrase(frames: voice).samples(recording.wave)
      first = SAMPLES_AHEAD + FRAMES_PAUSE * SAMPLES_FRAME
    check samples == recording.wave.samples[first..<first+FRAMES_SOUND*SAMPLES_FRAME]
    let whole = Phrase(frames: 0..recording.frames.high+10).samples(recording.wave)
    check whole == recording.wave.samples[SAMPLES_AHEAD..^1]  # Edge past audio adds none.


  test "Take with few clear sounds is not judged":
    var
      frames = texts.concat.speak.frames
      state = initRand(SEED)
    for shares in frames.mitems:
      if state.rand(1.0) < 0.9: shares = SILENCE.toShares
    check not frames.toScores.toTake(sentences).isClear
