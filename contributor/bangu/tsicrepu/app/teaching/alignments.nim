## Find where each sound of known text stands in speech, and which sound was said in its place.
##   Model gives chance of each reading in each frame, and text gives readings in their order.
##     Best path through both puts each sound at its frames, with silence between (`align`).
##   Sound that was misread is then one whose own chance is far below that of some other sound,
##       between its two neighbours (`rivals`).
##     Weight of that is natural logarithm of how much likelier other sound makes same audio.
##   Path takes silence and glottal stop alike, since speaker may pause at any word.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, sequtils]

import ../../src/tsicrepu
from ../../src/tsicrepu/hearing import CHANCE_CLEAR
import ./readings


const  #  Fix bounds of path.
  CHANCE_LEAST = 1e-4  ## Fix least chance of reading, so no single frame decides alone.
  SCORE_CLEAR = float32(ln(CHANCE_CLEAR))  ## Fix least score of sound that listener would write.
  SCORE_SAID = float32(ln(0.5))  ## Fix least score at which sound was said, whatever stands beside.
  REACH = 25  ## Bound frames beside sound that its rivals may stand in, i.e. 0.5 s.
  SILENCE* = 0  ## Name reading that no sound has.

type  #  Define frames as path reads them, and what it finds.
  Scores* = seq[array[READINGS, float32]]  ## Define logarithm of chance of each reading, by frame.

  Alignment* = object  ## Define best path of text through speech.
    places*: seq[Slice[int]]  ## Give frames of each sound; empty where speech is too short.
    score*: float = -Inf  ## Give logarithm of its chance, to compare texts of same speech.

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


func findSentences*(scores: Scores, sentences: openArray[seq[int]]): Slice[int] =
  ## Give run of sentences that speech holds, i.e. one whose path is best of all.
  ##   Path may open before any sentence and end after any, so one walk compares each run.
  ##   Speech that says nothing gives some run too, so caller should ask how clear it is.
  if scores.len == 0: return 0..sentences.high
  let
    sounds = sentences.concat
    states = 2 * sounds.len + 1
  var
    best = newSeqWith(states, -Inf)
    first = newSeq[int](states)  # Sentence that best path into each state opens with.
    open = 0  # Counts sounds before sentence.
  for i, sentence in sentences:
    best[2*open] = scores[0][SILENCE]
    best[2*open+1] = scores[0][sounds[open]]
    first[2*open] = i
    first[2*open+1] = i
    open += sentence.len
  for frame in 1..<scores.len:
    for state in countdown(states - 1, 0):
      let step = best.climb(sounds, state)
      first[state] = first[state-step]
      best[state] = best[state-step] + scores[frame][sounds.reading(state)]

  # Compare ends, each at last sound of sentence or in silence after it.
  var highest = -Inf
  open = 0
  for i, sentence in sentences:
    open += sentence.len
    for state in [2*open-1, 2*open]:
      if best[state] > highest: (result, highest) = (first[state]..i, best[state])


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
  if span.anyIt(scores[it][sounds[at]] >= SCORE_SAID): return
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

  for is_vowel in [false, true]: result.weigh Phone(role: Role.Foreign, is_vowel: is_vowel)
  for sound in Sound:
    if sound notin SOUNDS_DIPHTHONG + {Sound.Pause}:
      result.weigh Phone(role: Role.Plain, sound: sound)


func shareClear*(scores: Scores; places: openArray[Slice[int]]; sounds: openArray[int]): float =
  ## Give share of sounds of text that speech says clearly, i.e. as listener would write them.
  if places.len == 0: return 0
  var count = 0
  for i, place in places: count += ord(place.anyIt(scores[it][sounds[i]] >= SCORE_CLEAR))
  count / places.len
