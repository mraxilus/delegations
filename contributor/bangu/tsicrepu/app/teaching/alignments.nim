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


func align*(scores: Scores, sounds: openArray[int]): Alignment =
  ## Give best path of text through speech.
  ##   Path goes from silence to sound to silence, and may skip silence between other sounds.
  ##   Cost: one number and one byte for each frame and each state, i.e. 51 MB for passage.
  result = Alignment()  # Return alone fills zeros, and score 0 would be best one of all.
  let states = 2 * sounds.len + 1
  if scores.len < sounds.len or sounds.len == 0: return
  func reading(sounds: openArray[int], state: int): int =
    ## Give reading of state, which is silence at even ones.
    if state mod 2 == 0: SILENCE else: sounds[state div 2]

  var
    best = newSeqWith(states, -Inf)
    steps = newSeqWith(scores.len, newSeq[uint8](states))  # States that path came up by.
  best[0] = scores[0][SILENCE]
  best[1] = scores[0][sounds[0]]
  for frame in 1..<scores.len:
    for state in countdown(states - 1, 0):  # Downward, so each state reads frame before.
      var step = 0
      if state > 0 and best[state-1] > best[state]: step = 1
      let is_skipping = state mod 2 == 1 and state > 1 and
          sounds[state div 2] != sounds[state div 2 - 1]
      if is_skipping and best[state-2] > best[state-step]: step = 2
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
  ##   Place past last sound asks what follows whole text.
  let span = max(
    if at > 0: places[at-1].b + 1 else: 0, if at <= places.high: places[at].a - REACH else: 0
  )..(if at <= places.high: places[at].a - 1 else: min(scores.high, places[^1].b + REACH))
  result = Rival(reading: SILENCE, weight: 0)
  if span.len == 0: return
  let silent = scores.score(span, SILENCE)
  for sound in Sound:
    if sound in SOUNDS_DIPHTHONG or sound == Sound.Pause: continue
    let
      reading = Phone(role: Role.Plain, sound: sound).reading
      weight = scores.score(span, reading) - silent
    if weight > result.weight: result = Rival(reading: reading, weight: weight)


func shareClear*(scores: Scores; places: openArray[Slice[int]]; sounds: openArray[int]): float =
  ## Give share of sounds of text that speech says clearly, i.e. as listener would write them.
  if places.len == 0: return 0
  var count = 0
  for i, place in places: count += ord(place.anyIt(scores[it][sounds[i]] >= SCORE_CLEAR))
  count / places.len
