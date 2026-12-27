## Hold that word which speaker says again counts once, at its best, and that nothing else is cut.
##   Speech is chances made for each law (`reader.nim`).
##   Real judge heard synthetic voices say words again (`PROVENANCE.md`, Repeats).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, strutils, unittest]

import ../../app/teaching/[alignments, passage, readings, repeats, sentences, slips, texts]
import ../../src/tsicrepu
import ./[reader, recorder]


const  #  Fix samples.
  SPEECHES = 300  ## Count random speeches that each law takes.
  SPEECHES_LEAST = 200  ## Fix least of them that law should hold for, so guard passes enough.
  SOUNDS_LEAST = 5
    ## Fix least sounds said again where one saying is wrong or broken off.
    ##   Fewer can cost less as extra sounds than going back does (`PROVENANCE.md`, Repeats).
  SEED = 919  ## Fix seed, so each run makes same speeches.
  SHARE_KEPT = 0.01
    ## Bound share of slips that stay: short wrong sound beside cut can look like silence there.
  SHARE_SOFT = 0.6'f32  ## Fix chance of soft sound, beside silence alone.
  FRAMES_EARLY = 2  ## Bound frames by which joined sound can stand off its place in whole reading.

  FRAMES_KEPT = 10  ## Fix frames of long pause that stay beside cut, i.e. 0.2 s.
  FRAMES_LONG = 40  ## Fix frames of long pause.
  SAMPLES_SOFT = RATE div 100  ## Fix samples over which sound rises beside cut, i.e. 10 ms.

type Again = object
  ## Define text, and words of it that speaker says twice.
  said: seq[Said]
  sounds: seq[int]
  words: Slice[int]
  span: Slice[int]  ## Give sounds of these words.


func toShares(letter: char): Shares =
  ## Give chances of one frame that says letter softly.
  result = Phone(role: Role.Plain, sound: parseEnum[Sound]($letter)).reading.toShares
  for chance in result.plain.mitems: chance *= SHARE_SOFT
  result.silent = 1 - SHARE_SOFT


func other(sounds: openArray[int]; state: var Rand): int =
  ## Draw plain letter that differs from each of these sounds.
  while true:
    result = Phone(role: Role.Plain, sound: state.rand(Sound.B..Sound.Z)).reading
    if result notin sounds: return


func again(utterance: Utterance, state: var Rand): Again =
  ## Choose words of sentence that speaker says again.
  result.said = utterance.text.toSaid
  result.sounds = utterance.sounds
  let last = state.rand(result.said[^1].word)
  result.words = state.rand(max(0, last - 2)..last)..last
  let places = toSeq(result.said.low..result.said.high).filterIt(
    result.said[it].word in result.words)
  result.span = places[0]..places[^1]


func speakClosely(parts: varargs[seq[int]]): Speech =
  ## Make speech whose sounds follow each other at once, with long pause after each part.
  for part in parts:
    for i, sound in part:
      if i > 0 and part[i-1] == sound: result.frames.add SILENCE.toShares  # Else both are one.
      result.places.add result.frames.len..result.frames.len+2
      result.frames.add newSeqWith(3, sound.toShares)
    result.frames.add newSeqWith(FRAMES_LONG, SILENCE.toShares)
  result.scores = result.frames.toScores


func keep(scores: Scores, said: seq[Said]): tuple[scores: Scores, repeats: seq[Repeat]] =
  ## Give scores of frames that stay, and what falls out.
  let (kept, repeats) = scores.keepBest(said)
  for frames in kept: result.scores.add scores[frames]
  result.repeats = repeats



suite "Internal: Repeats":
  setup:
    var state = initRand(SEED)
    let utterances = newSeqWith(SPEECHES, state.utter)
    var count = 0  # Counts speeches that law held for.


  test "Right reading is one pass, whose sounds stand where they were said":
    for utterance in utterances:
      let
        speech = utterance.sounds.speak
        said = utterance.text.toSaid
        passes = speech.scores.findPasses(said)
      check passes.len == 1
      check (passes[0].first, passes[0].places) == (0, speech.places)
      check speech.scores.keepBest(said).kept == @[0..speech.scores.high]
      check speech.scores.keepBest(said).repeats.len == 0


  test "Words said twice stay once, as they were said later":
    for utterance in utterances:
      let
        again = utterance.again(state)
        speech = speak(again.sounds[0..again.span.b] & again.sounds[again.span.a..^1])
        (scores, repeats) = speech.scores.keep(again.said)
      check repeats.len == 1
      check repeats[0].words.len == again.words.len
      check repeats[0].time < repeats[0].time_kept
      check scores.findSlips(again.sounds).len == 0


  test "Words said again after slip in them hold none, wherever slip stood":
    var count_kept = 0  # Counts slips that stay in reading, where judge still names them.
    for utterance in utterances:
      let again = utterance.again(state)
      if again.span.len < SOUNDS_LEAST: continue
      for is_later in [false, true]:  # Speaker can also spoil word that was right at first.
        let
          at = state.rand(again.span)
          near = again.sounds[max(0, at-1)..<at] &
              again.sounds[at+1..min(at+1, again.sounds.high)]
          own = again.sounds[at]
        if own in near: continue  # One long sound says both.
        inc count
        var parts = [again.sounds[0..again.span.b], again.sounds[again.span.a..^1]]
        parts[ord(is_later)][if is_later: at - again.span.a else: at] = other(near & own, state)
        let (scores, repeats) = speak(parts[0] & parts[1]).scores.keep(again.said)
        check repeats.len > 0
        count_kept += ord(scores.findSlips(again.sounds).len > 0)
    check count > SPEECHES_LEAST
    check float(count_kept) <= SHARE_KEPT * float(count)


  test "Word that speaker broke off and said again stays whole":
    for utterance in utterances:
      let again = utterance.again(state)
      if again.span.len <= SOUNDS_LEAST: continue
      inc count
      let
        broken = state.rand(again.span.a+SOUNDS_LEAST-1..again.span.b-1)
        speech = speak(again.sounds[0..broken] & again.sounds[again.span.a..^1])
        (scores, repeats) = speech.scores.keep(again.said)
      check repeats.len == 1
      check scores.findSlips(again.sounds).len == 0
    check count > SPEECHES_LEAST div 2


  test "Soft start and end of words beside cut stay, though path gave them no frame":
    let soft = '\''.toShares  # Holds sound that is barely likelier than silence.
    for utterance in utterances:
      let again = utterance.again(state)
      if again.span.len < SOUNDS_LEAST or again.span.a == 0: continue
      inc count
      let
        speech = speak(again.sounds[0..again.span.b] & again.sounds[again.span.a..^1])
        (last, open) = (speech.places[again.span.a-1].b, speech.places[again.span.b+1].a)
      var frames = speech.frames
      frames.insert(soft, open)
      frames.insert(soft, last + 1)
      let kept = frames.toScores.keepBest(again.said).kept
      check kept.len == 2
      check kept[0].b >= last + 1
      check kept[1].a <= open + 1
    check count > SPEECHES_LEAST div 2


  test "Words said with no quiet between them are cut at their sounds, and pause stays short":
    for utterance in utterances:
      let again = utterance.again(state)
      if again.span.len < SOUNDS_LEAST or again.span.a == 0: continue
      inc count
      let
        speech = speakClosely(again.sounds[0..again.span.b], again.sounds[again.span.a..^1])
        kept = speech.scores.keepBest(again.said).kept
      check kept.len == 2
      check kept[0] == 0..speech.places[again.span.a-1].b
      check kept[1].a == speech.places[again.span.b+1].a - FRAMES_KEPT
    check count > SPEECHES_LEAST div 2


  test "File gives run of sentences that it holds, though speaker went back in them":
    let
      sentences = PASSAGE.mapIt(it.text.toSaid)
      sounds = sentences.mapIt(it.mapIt(it.reading))
    check sounds.concat.speak.scores.findSentences(sentences) == 0..sentences.high
    for (i, j) in [(0, 0), (0, 1), (0, 11), (3, 3), (5, 8), (20, 28), (28, 28)]:
      let own = sounds[i..j].concat
      check own.speak.scores.findSentences(sentences) == i..j
      check speak(own & own).scores.findSentences(sentences) == i..j
      check speak(own[0..^3] & own[own.len div 2..^1]).scores.findSentences(sentences) == i..j

    # Speaker can also go back past sentence that opened file, whose run then opens earlier.
    #   Sentence that is said before that and never again stands in no run.
    check speak(sounds[5] & sounds[4] & sounds[5]).scores.findSentences(sentences) == 4..5
    for (first, later) in [(5, 4), (6, 4), (28, 1)]:
      check speak(sounds[first] & sounds[later]).scores.findSentences(sentences) == later..later


  test "File gives run of sentences that it holds, though its last word went wrong":
    let
      sentences = PASSAGE.mapIt(it.text.toSaid)
      sounds = sentences.mapIt(it.mapIt(it.reading))
    for (i, j) in [(0, 0), (0, 3), (3, 3), (5, 8), (26, 28), (28, 28)]:
      let
        own = sounds[i..j].concat
        last = sentences[j].filterIt(it.word == sentences[j][^1].word).mapIt(it.reading)
        before = own[0..<own.len-last.len]
        wrong = newSeqWith(last.len, other(last, state))
      check before.speak.scores.findSentences(sentences) == i..j  # Speaker left last word out.
      check speak(before & wrong).scores.findSentences(sentences) == i..j


  test "Joined reading holds audio of frames that stay, and tells their time in whole one":
    for utterance in utterances[0..<30]:
      let again = utterance.again(state)
      if again.span.len < SOUNDS_LEAST: continue
      inc count
      let
        speech = speak(again.sounds[0..again.span.b] & again.sounds[again.span.a..^1])
        kept = speech.scores.keepBest(again.said).kept
      var whole = speech.frames
      for at, shares in whole.mpairs: shares.stress = float32(at / speech.frames.len)
      let frames = @[whole, kept.mapIt(whole[it]).concat]
      var
        recording = Recording()
        heard = 0  # Counts hearings.
      recording.record(speech.frames.len, HEIGHT, state)
      proc hear(spectrum: Spectrum): seq[Shares] =
        ## Give chances of whole reading, then of frames that stay, whose count audio should have.
        result = frames[heard]
        check abs(spectrum.steps div STEPS_FRAME - result.len) <= FRAMES_EARLY
        inc heard
      let reading = recording.wave.hearBest(hear, @[again.said])
      check heard == 2
      check reading.wave.samples.len ==
        recording.wave.samples.len - (speech.frames.len - frames[1].len) * SAMPLES_FRAME
      check reading.repeats.len == 1
      check reading.stresses == frames[1].mapIt(it.stress)
      if kept[0].a == 0:
        let joint = SAMPLES_AHEAD + kept[0].len * SAMPLES_FRAME
        for distance in 0..<SAMPLES_SOFT:  # Sound rises from nothing at each side of cut.
          for at in [joint - 1 - distance, joint + distance]:
            check abs(reading.wave.samples[at]) <= HEIGHT * float(distance + 1) / SAMPLES_SOFT

      # Find each sound of joined reading at its own time in whole one.
      let
        places = reading.scores.align(again.sounds).places
        places_whole = speech.places[0..<again.span.a] &
            speech.places[again.span.b+1..^1]  # Later words stay.
      for i, place in places:
        check reading.toWhole(place.a * 20) == places_whole[i].a * 20
    check count > 15


  test "Speech with no pass stays whole":
    let said = "coi munje".toSaid
    check newSeqWith(3, SILENCE.toShares).toScores.keepBest(said).kept == @[0..2]
    check newSeq[Shares]().toScores.keepBest(said).repeats.len == 0
