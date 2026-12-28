## Find where each sound of known text stands in speech, and which sound was said in its place.
##   Model gives chance of each reading in each frame, and text gives readings in their order.
##     Best path through both puts each sound at its frames, with silence between (`align`).
##   Sound that was misread is then one whose own chance is far below that of some other sound,
##       between its two neighbours (`rivals`).
##     Weight of that is natural logarithm of how much likelier other sound makes same audio.
##   Path takes silence and glottal stop alike, since speaker may pause at any word.
##   Speaker can also go back to some word and say it again, whatever was said of it before.
##     Path then climbs text in several passes (`findPasses`), and `repeats.nim` keeps best ones.
##     Cost: each frame reads each state once more.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, sequtils]

import ../../src/tsicrepu
from ../../src/tsicrepu/hearing import CHANCE_CLEAR, CHANCE_SAID
import ./[readings, texts]


const  #  Fix bounds of path.
  CHANCE_LEAST = 1e-4
    ## Fix least chance of reading, so no single frame decides alone.
    ##   Its logarithm is -9.2, so one frame costs path that much at most.
  SCORE_CLEAR = float32(ln(CHANCE_CLEAR))  ## Fix least score of sound that listener would write.
  SCORE_SAID* = float32(ln(CHANCE_SAID))
    ## Fix least score at which sound was said, whatever stands beside.
  COST_REPEAT = 2.0
    ## Fix weight that going back to word has to overcome (`PROVENANCE.md`, Repeats).
    ##   More loses short words, and at 1 some right reading looked said twice.
  COST_BROKEN = 1.0
    ## Fix further weight where speaker breaks word off, so whole word wins where both fit alike.
  REACH = 25
    ## Bound frames beside first and last sound that rivals may stand in, i.e. 0.5 s.
    ##   No clip that teaches takes more audio there.
  RESTART = uint8.high  ## Name step that comes from later state, where speaker went back.
  SILENCE* = 0  ## Name reading that no sound has.
  MILLISECONDS_FRAME* = 20  ## Fix time of one frame.

type  #  Define frames as path reads them, and what it finds.
  Scores* = seq[array[READINGS, float32]]  ## Define logarithm of chance of each reading, by frame.

  Alignment* = object  ## Define best path of text through speech.
    places*: seq[Slice[int]]  ## Give frames of each sound; empty where speech is too short.
    score*: float = -Inf  ## Give logarithm of its chance, to compare texts of same speech.

  Pass* = object  ## Define run of text that speaker said in one go, from word that opens it.
    first*: int  ## Count sounds of text before it.
    places*: seq[Slice[int]]  ## Give frames of each of its sounds.

  Walk = object  ## Define best paths into each state so far, where speaker can go back.
    best: seq[float]  ## Give score of best path into each state.
    steps: seq[uint8]  ## Count states that path came up by, or say that it went back.
    first: seq[int]  ## Give first sentence that path into each state holds.
    last: seq[int]  ## Give last one that it said, since it last went back to start of sentence.
    opens: seq[int]  ## Give sound that opens each word.
    sentences: seq[int]  ## Give sentence of each word.
    owners: seq[int]  ## Give sentence of each sound.
    costs: seq[float]  ## Give weight of going back after each count of sounds.
    sources: seq[int32]  ## Give state that path left, where it goes back to each word.

  Rival* = object  ## Define sound that speech holds in place of one of text, or nothing there.
    reading*: int  ## Name reading, or silence where sound is missing.
    weight*: float  ## Say how much likelier it is than sound of text, as natural logarithm.


func toScores*(frames: openArray[Shares]): Scores =
  ## Convert chances to scores, where glide and full vowel of one letter count as one.
  ##   Speaker may say either one, and text does not say which one is wrong.
  let pause = Phone(role: Role.Plain, sound: Sound.Pause).reading
  for shares in frames:
    var chances = shares.flat
    chances[SILENCE] += chances[pause]
    chances[pause] = 0
    for sound in [Sound.I, Sound.U]:
      let (plain, glide) = (
        Phone(role: Role.Plain, sound: sound).reading,
        Phone(role: Role.Glide, sound: sound).reading)
      chances[plain] += chances[glide]
      chances[glide] = chances[plain]
    var scores: array[READINGS, float32]
    for i, chance in chances: scores[i] = float32(ln(max(chance, CHANCE_LEAST)))
    result.add scores


func reading(sounds: openArray[int], state: int): int =
  ## Give reading of state of path, which is silence at even ones, and sound at each odd one.
  if state mod 2 == 0: SILENCE else: sounds[state div 2]


func climb(best: openArray[float]; sounds: openArray[int]; state: int): int =
  ## Say how many states below this one best path into it stood, one frame before.
  ##   Path goes from silence to sound to silence, and may skip silence between other sounds.
  if state > 0 and best[state-1] > best[state]: result = 1
  let is_skipping = state mod 2 == 1 and state > 1 and
      sounds[state div 2] != sounds[state div 2 - 1]
  if is_skipping and best[state-2] > best[state-result]: result = 2


func align*(scores: Scores, sounds: openArray[int]): Alignment =
  ## Give best path of text through speech.
  ##   Cost: one byte for each frame and each state, i.e. 51 MB for passage.
  result = Alignment()  # Return alone fills zeros, and score 0 would be best one of all.
  let states = 2 * sounds.len + 1
  if scores.len < sounds.len or sounds.len == 0: return
  var
    best = newSeqWith(states, -Inf)
    steps = newSeqWith(scores.len, newSeq[uint8](states))  # States that path came up by.
  best[0] = scores[0][SILENCE]
  best[1] = scores[0][sounds[0]]
  for frame in 1..<scores.len:
    for state in countdown(states - 1, 0):  # Downward, so each state reads frame before.
      let step = best.climb(sounds, state)
      steps[frame][state] = uint8(step)
      best[state] = best[state-step] + scores[frame][sounds.reading(state)]

  # Walk path back from its better end.
  var state = if best[states-1] >= best[states-2]: states - 1 else: states - 2
  if best[state] == -Inf: return
  result = Alignment(places: sounds.mapIt(scores.len .. -1), score: best[state])
  for frame in countdown(scores.high, 0):
    if state mod 2 == 1:
      result.places[state div 2].a = min(result.places[state div 2].a, frame)
      result.places[state div 2].b = max(result.places[state div 2].b, frame)
    state -= int(steps[frame][state])


func initWalk(sentences: openArray[seq[Said]]): Walk =
  ## Open walk of sentences, where no path entered any state yet.
  let
    said = sentences.joinSaid
    states = 2 * said.len + 1
  result = Walk(
    best: newSeqWith(states, -Inf),
    steps: newSeq[uint8](states),
    first: newSeq[int](states),
    last: newSeq[int](states)
  )
  for i, sentence in sentences:
    result.sentences.add newSeqWith(sentence[^1].word + 1, i)
    result.owners.add newSeqWith(sentence.len, i)
  result.costs = newSeqWith(said.len + 1, COST_REPEAT + COST_BROKEN)
  result.costs[^1] = COST_REPEAT
  for i, sound in said:
    if i > 0 and sound.word == said[i-1].word: continue
    result.opens.add i
    result.costs[i] = COST_REPEAT
  result.sources = newSeq[int32](result.opens.len)


func advance(walk: var Walk; sounds: openArray[int]; scores: array[READINGS, float32]) =
  ## Take each path on by one frame.
  # Find best state past each word, from which speaker goes back to silence before that word.
  var
    tops = newSeq[float](walk.opens.len)
    (top, source) = (-Inf, 0)
    state = walk.best.high
  for word in countdown(walk.opens.high, 0):
    while state > 2 * walk.opens[word]:
      for own in [state, state - 1]:  # Silence after sound, then sound itself.
        let score = walk.best[own] - walk.costs[state div 2]
        if score > top: (top, source) = (score, own)
      state -= 2
    (tops[word], walk.sources[word]) = (top, int32(source))

  # Climb, then go back where that is better than waiting before word.
  let (first, last) = (walk.first, walk.last)
  for state in countdown(walk.best.high, 0):  # Downward, so each state reads frame before.
    let step = walk.best.climb(sounds, state)
    walk.steps[state] = uint8(step)
    walk.best[state] = walk.best[state-step] + scores[sounds.reading(state)]
    walk.first[state] = first[state-step]
    walk.last[state] = last[state-step]
    if state mod 2 == 1: walk.last[state] = max(walk.last[state], walk.owners[state div 2])
  for word, open in walk.opens:
    let
      score = tops[word] + scores[SILENCE]
      sentence = walk.sentences[word]
      is_opening = word == 0 or walk.sentences[word-1] < sentence
    if score <= walk.best[2*open]: continue
    if sentence < first[walk.sources[word]] and not is_opening:
      continue  # Run would hold sentence whose start nobody said.
    walk.best[2*open] = score
    walk.steps[2*open] = RESTART
    walk.first[2*open] = min(first[walk.sources[word]], sentence)
    walk.last[2*open] = if is_opening: sentence else: last[walk.sources[word]]


func findPasses*(scores: Scores, said: openArray[Said]): seq[Pass] =
  ## Give passes of speaker through text, in order of time; right reading has one alone.
  ##   Last pass ends with text, so words said again after its end are no pass.
  ##   Speech too short for text gives none.
  ##   Cost: one byte for each frame and state, and four for each frame and word.
  if scores.len < said.len or said.len == 0: return
  let sounds = said.mapIt(it.reading)
  var
    walk = initWalk([@said])
    steps = newSeq[seq[uint8]](scores.len)
    sources = newSeq[seq[int32]](scores.len)
  walk.best[0] = scores[0][SILENCE]
  walk.best[1] = scores[0][sounds[0]]
  for frame in 1..<scores.len:
    walk.advance(sounds, scores[frame])
    steps[frame] = walk.steps
    sources[frame] = walk.sources

  # Walk path back from its better end, and open pass where speaker went back.
  var state = walk.best.high
  if walk.best[state-1] > walk.best[state]: dec state
  if walk.best[state] == -Inf: return
  var pass = Pass()  # Holds places in reverse, until it is whole.
  for frame in countdown(scores.high, 0):
    if state mod 2 == 1:
      let sound = state div 2
      if pass.places.len == 0 or sound != pass.first: pass.places.add frame..frame
      pass.places[^1].a = frame
      pass.first = sound
    if frame == 0: break
    if steps[frame][state] == RESTART:
      pass.places.reverse
      result.add pass
      pass = Pass()
      state = sources[frame][walk.opens.find(state div 2)]
    else: state -= int(steps[frame][state])
  pass.places.reverse
  result.add pass
  result.reverse


func findSentences*(scores: Scores, sentences: openArray[seq[Said]]): Slice[int] =
  ## Give run of sentences that speech holds, i.e. one whose path is best of all.
  ##   Path may open before any sentence and end after any, so one walk compares each run.
  ##   Speaker may go back to any word of run, or to start of sentence before it.
  ##   Sentence that is said before run and never again is in no run, so caller hears nothing of it.
  ##   Speech that says nothing gives some run too, so caller should ask how clear it is.
  if scores.len == 0: return 0..sentences.high
  let sounds = sentences.joinSaid.mapIt(it.reading)
  var
    walk = initWalk(sentences)
    ends = newSeqWith(sentences.len, (score: -Inf, first: 0))  # Best path that ends after each.
    closes: seq[int]  # Gives state of last sound of each sentence.
    open = 0  # Counts sounds before sentence.
  for i, sentence in sentences:
    walk.best[2*open] = scores[0][SILENCE]
    walk.best[2*open+1] = scores[0][sounds[open]]
    for state in [2*open, 2*open+1]: (walk.first[state], walk.last[state]) = (i, i)
    open += sentence.len
    closes.add 2 * open - 1

  # Let path end after sentence that it said, i.e. in its last sound or in silence after that.
  #   Silence before next sentence is no such end, since path can go back there and say nothing.
  #   Nor is sentence whose last word path went back to, once it had reached later one.
  #     Speaker who slips at end of file would else seem to stop at earlier sentence.
  for frame in 0..scores.high:
    if frame > 0: walk.advance(sounds, scores[frame])
    for i, state in closes:
      ends[i].score += scores[frame][SILENCE]
      if walk.last[state] == i: ends[i] = max(ends[i], (walk.best[state], walk.first[state]))
  let last = ends.mapIt(it.score).maxIndex
  ends[last].first..last


func isQuiet*(scores: Scores, frame: int): bool = scores[frame][SILENCE] >= SCORE_SAID
  ## Say whether frame holds silence, whatever sound path puts there.


func isSaid*(scores: Scores; place: Slice[int]; reading: int): bool =
  ## Say whether some frame of place holds this reading, whatever stands beside.
  place.anyIt(scores[it][reading] >= SCORE_SAID)


func score(scores: Scores; span: Slice[int]; reading: int): float =
  ## Give best score of one reading in span, with silence on both sides, or of silence alone.
  var before, during, after = -Inf
  before = 0
  for frame in span:
    let (own, silent) = (scores[frame][reading], scores[frame][SILENCE])
    after = max(after, during) + silent
    during = max(during, before) + own
    before += silent
  if reading == SILENCE: before else: max(during, after)


func rival*(scores: Scores; places: openArray[Slice[int]]; sounds: openArray[int]; at: int): Rival =
  ## Give what stands in place of one sound, between its neighbours: other sound, or silence.
  ##   Weight is 0 where sound itself was said there, so sound beside it is no rival.
  ##   Rival that is same as neighbour is that neighbour, whose frames path gave to missing sound.
  ##   Foreign sound is no rival, since speaker with accent still means sound of text.
  let span = max(
    places[at].a - REACH, if at > 0: places[at-1].b + 1 else: 0
  )..min(
    places[at].b + REACH, if at < places.high: places[at+1].a - 1 else: scores.high)
  result = Rival(reading: SILENCE, weight: 0)
  if scores.isSaid(span, sounds[at]): return
  let own = scores.score(span, sounds[at])
  result.weight = scores.score(span, SILENCE) - own
  for sound in Sound:
    if sound in SOUNDS_DIPHTHONG or sound == Sound.Pause: continue
    let
      reading = Phone(role: Role.Plain, sound: sound).reading
      weight = scores.score(span, reading) - own
    if weight > result.weight: result = Rival(reading: reading, weight: weight)
  for neighbour in [at - 1, at + 1]:
    if neighbour in sounds.low..sounds.high and sounds[neighbour].letter == result.reading.letter:
      result.reading = SILENCE


func extra*(scores: Scores; places: openArray[Slice[int]]; at: int): Rival =
  ## Give strongest sound that speech holds right before sound of text, where text has none.
  ##   Whole gap between two sounds counts, however long speaker paused there.
  ##     Before first sound and after last one, only `REACH` frames do, since no phrase takes more.
  ##   Place past last sound asks what follows whole text.
  ##   Sound that lojban lacks is extra too, since it stands in place of none here.
  let span =
    if at == 0: max(0, places[0].a - REACH)..places[0].a-1
    elif at <= places.high: places[at-1].b+1..places[at].a-1
    else: places[^1].b+1..min(scores.high, places[^1].b + REACH)
  result = Rival(reading: SILENCE, weight: 0)
  if span.len == 0: return
  let silent = scores.score(span, SILENCE)

  func weigh(rival: var Rival, phone: Phone) =
    ## Keep phone where it is likelier than what was found so far.
    let weight = scores.score(span, phone.reading) - silent
    if weight > rival.weight: rival = Rival(reading: phone.reading, weight: weight)

  for kind in Foreign: result.weigh Phone(role: Role.Foreign, kind: kind)
  for sound in Sound:
    if sound notin SOUNDS_DIPHTHONG + {Sound.Pause}:
      result.weigh Phone(role: Role.Plain, sound: sound)


func shareClear*(scores: Scores; places: openArray[Slice[int]]; sounds: openArray[int]): float =
  ## Give share of sounds of text that speech says clearly, i.e. as listener would write them.
  if places.len == 0: return 0
  var count = 0
  for i, place in places: count += ord(place.anyIt(scores[it][sounds[i]] >= SCORE_CLEAR))
  count / places.len
