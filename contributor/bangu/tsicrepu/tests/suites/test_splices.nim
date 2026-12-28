## Hold that words read again alone take place of same words of reading, where they are better.
##   Speech is chances made for each law (`reader.nim`).
##   Real judge heard synthetic voices read words again (`PROVENANCE.md`, Words read again).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, sequtils, unittest]

import ../../app/teaching/[alignments, readings, sentences, slips, splices, texts]
import ../../app/teaching/repeats {.all.}  # Law of weight reads `WEIGHT_LATER`.
import ../../src/tsicrepu
import ./[reader, recorder]


const  #  Fix samples.
  SPEECHES = 300  ## Count random speeches that each law takes.
  SPEECHES_LEAST = 200  ## Fix least of them that law should hold for, so guard passes enough.
  SEED = 919  ## Fix seed, so each run makes same speeches.
  SHARE_KEPT = 0.02
    ## Bound share of slips that stay: short wrong sound beside cut can look like silence there.
  SHARE_QUIET = 0.25  ## Fix height of voice in recording of few words, beside that of reading.
  SAMPLES_SOFT = RATE div 100  ## Fix samples over which sound rises beside cut, i.e. 10 ms.
  TOLERANCE = 0.1  ## Bound share by which height of joined words can stand off that of reading.

type Again = object
  ## Define text, and words of it that speaker reads again alone.
  said: seq[Said]
  sounds: seq[int]
  words: Slice[int]
  span: Slice[int]  ## Give sounds of these words.


func other(sounds: openArray[int]; state: var Rand): int =
  ## Draw plain letter that differs from each of these sounds.
  while true:
    result = Phone(role: Role.Plain, sound: state.rand(Sound.B..Sound.Z)).reading
    if result notin sounds: return


func again(utterance: Utterance, state: var Rand): Again =
  ## Choose one word of sentence or some, which speaker reads again.
  result.said = utterance.text.toSaid
  result.sounds = utterance.sounds
  let
    spans = result.said.spansWord
    first = state.rand(spans.high)
  result.words = first..min(spans.high, first + state.rand(2))
  result.span = spans[result.words.a].a..spans[result.words.b].b


func spoil(sounds: seq[int]; at: int; state: var Rand): seq[int] =
  ## Say other sound in this place, which none beside it is.
  result = sounds
  result[at] = other(sounds[max(0, at-1)..min(at+1, sounds.high)], state)


func isAlone(sounds: seq[int]; at: int): bool =
  ## Say whether sound differs from both beside it, since one long sound says two that are same.
  ##   Glide and vowel of one letter are same too (`toScores`).
  let beside = sounds[max(0, at-1)..<at] & sounds[at+1..min(at+1, sounds.high)]
  sounds[at].letter notin beside.mapIt(it.letter)


func join(scores, scores_few: Scores; splice: Splice): Scores =
  ## Give scores of joined reading.
  scores[splice.before] & scores_few[splice.own] & scores[splice.after]


func splice(again: Again; sounds, sounds_few: seq[int]): tuple[splice: Splice, scores: Scores] =
  ## Say reading and then these words alone, and give joined scores.
  let
    scores = sounds.speak.scores
    scores_few = sounds_few.speak(take = 1).scores
  result.splice = scores.findSplice(scores_few, again.said, again.words)
  result.scores =
    if result.splice.taken.len == 0: scores else: scores.join(scores_few, result.splice)



suite "Internal: Splices":
  setup:
    var state = initRand(SEED)
    let utterances = newSeqWith(SPEECHES, state.utter)
    var count, count_kept = 0  # Counts speeches that law held for, and those whose slip stays.


  test "Recording says which words of text it holds, also where it holds them twice":
    for utterance in utterances:
      let
        again = utterance.again(state)
        words = again.said.splitSaid
        own = again.sounds[again.span]
      for few in [own.speak, speak(own & own)]:
        let found = few.scores.findSentences(words)
        check words[found].concat.mapIt(it.reading) == own


  test "Sound that went wrong in reading is right once its words are read again":
    for utterance in utterances:
      let
        again = utterance.again(state)
        at = state.rand(again.span)
      if not again.sounds.isAlone(at): continue
      inc count
      let
        (splice, scores) = again.splice(again.sounds.spoil(at, state), again.sounds[again.span])
      check again.said[at].word in splice.taken
      count_kept += ord(scores.findSlips(again.sounds).len > 0)
    check count > SPEECHES_LEAST
    check float(count_kept) <= SHARE_KEPT * float(count)


  test "Word that speaker left out stands in its place once it is read again":
    for utterance in utterances:
      let
        again = utterance.again(state)
        word = state.rand(again.words)
        rest = toSeq(again.said.low..again.said.high).filterIt(again.said[it].word != word)
      if 2 * rest.len < again.said.len: continue  # Else speech is too short for whole text.
      inc count
      let (splice, scores) = again.splice(
        rest.mapIt(again.sounds[it]), again.sounds[again.span])
      check word in splice.taken
      count_kept += ord(scores.findSlips(again.sounds).len > 0)
    check count > SPEECHES_LEAST
    check float(count_kept) <= SHARE_KEPT * float(count)


  test "Words that are right in both come from recording, since speaker chose to read them again":
    for utterance in utterances:
      let
        again = utterance.again(state)
        (splice, scores) = again.splice(again.sounds, again.sounds[again.span])
      check splice.taken.len == again.words.len
      check splice.weight > WEIGHT_LATER * float(again.words.len - 1)  # Both say each word alike.
      count_kept += ord(scores.findSlips(again.sounds).len > 0)
    check float(count_kept) <= SHARE_KEPT * SPEECHES


  test "Reading keeps its words where recording says them worse":
    for utterance in utterances:
      let
        again = utterance.again(state)
        at = state.rand(again.span)
      if not again.sounds.isAlone(at): continue
      let
        few = again.sounds.spoil(at, state)[again.span]
        (splice, scores) = again.splice(again.sounds, few)
      if again.words.len == 1:
        inc count
        check splice.taken.len == 0
        check splice.weight == 0
      check again.said[at].word notin splice.taken
      count_kept += ord(scores.findSlips(again.sounds).len > 0)
    check count > SPEECHES_LEAST div 4
    check float(count_kept) <= SHARE_KEPT * SPEECHES


  test "Words that text holds twice go where reading said them worst":
    let
      said = "lo gerku cu viska lo mlatu gi'e viska lo cipni".toSaid
      sounds = said.mapIt(it.reading)
      spans = said.spansWord
    for (words, places) in [(0..0, @[0, 4, 8]), (3..4, @[3, 7])]:
      for place in places:
        let
          at = spans[place].b
          scores = sounds.spoil(at, state).speak.scores
          few = sounds[spans[words.a].a..spans[words.b].b].speak.scores
          splice = scores.findSplice(few, said, words)
        check splice.words == place..place+words.len-1
        check place in splice.taken


  test "Silence, and recording shorter than its words, change nothing":
    let
      said = "coi munje".toSaid
      scores = said.mapIt(it.reading).speak.scores
    for few in [newSeqWith(50, SILENCE.toShares).toScores, newSeqWith(3, SILENCE.toShares).toScores,
        newSeq[Shares]().toScores]:
      check scores.findSplice(few, said, 0..1).taken.len == 0
      check few.findSplice(scores, said, 0..1).taken.len in [0, 2]  # Reading itself can be empty.


  test "Joined reading holds words at its own level, with no click, and hears itself again":
    for utterance in utterances[0..<30]:
      let again = utterance.again(state)
      if again.words.a == 0 or again.words.b == again.said[^1].word: continue
      inc count
      let
        spoiled = again.sounds.spoil(state.rand(again.span), state).speak
        few = again.sounds[again.span].speak(take = 1)
        splice = spoiled.scores.findSplice(few.scores, again.said, again.words)
        joined = spoiled.frames[splice.before] & few.frames[splice.own] &
            spoiled.frames[splice.after]
      var
        recordings: array[2, Recording]
        hearings = @[spoiled.frames, few.frames, joined]
        heard = 0  # Counts hearings.
      recordings[0].record(spoiled.frames.len, HEIGHT, state)
      recordings[1].record(few.frames.len, HEIGHT * SHARE_QUIET, state)
      for at, shares in hearings[2].mpairs: shares.stress = float32(at / joined.len)
      proc hear(spectrum: Spectrum): seq[Shares] =
        ## Give chances of reading, of few words, and of joined reading, in this order.
        result = hearings[heard]
        inc heard
      var reading = recordings[0].wave.hearBest(hear, @[again.said])
      if reading.repeats.len > 0: continue  # Sound that was spoiled can look like word said twice.
      check reading.splice(recordings[1].wave, hear, again.said).taken == splice.taken
      check heard == 3
      check reading.stresses == hearings[2].mapIt(it.stress)
      check reading.toWhole(1_000) == 1_000  # Times are those of joined reading.

      # Read level inside words, and at each side of both cuts.
      let
        samples = reading.wave.samples
        opens = SAMPLES_AHEAD + splice.before.len * SAMPLES_FRAME
        closes = opens + splice.own.len * SAMPLES_FRAME
        inside = samples[opens+SAMPLES_SOFT..<closes-SAMPLES_SOFT]
        level = sqrt(inside.mapIt(float(it) * float(it)).sum / float(inside.len))
      check abs(level * sqrt(2.0) - HEIGHT) < TOLERANCE * HEIGHT
      for joint in [opens, closes]:
        for distance in 0..<SAMPLES_SOFT:
          for at in [joint - 1 - distance, joint + distance]:
            check abs(samples[at]) <= 1.1 * HEIGHT * float(distance + 1) / SAMPLES_SOFT
    check count > 5
