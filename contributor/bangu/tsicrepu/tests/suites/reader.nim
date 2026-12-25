## Make chances of speech that says given sounds, so that laws know what reader said and when.
##   Each sound is some frames of it, with silence around, as model gives them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[hashes, random, sequtils]

import ../../app/teaching/[alignments, readings]
import ../../src/tsicrepu


const  #  Fix form of speech.
  FRAMES_SOUND = 2..4  ## Bound frames of one sound; extra one of single frame has no weight.
  FRAMES_SILENCE = 1..6  ## Bound frames of silence after sound, so that same sounds stay apart.
  FRAMES_PAUSE = 20..100  ## Bound frames of pause, which one silence in ten is, i.e. 0.4 to 2 s.
  CHANCE_SAID = 0.9'f32  ## Fix chance of what is said, whose rest is silence.

type Speech* = object
  ## Define speech with what it says.
  frames*: seq[Shares]
  scores*: Scores
  places*: seq[Slice[int]]  ## Give frames of each sound.


func toShares*(reading: int): Shares =
  ## Give chances of one frame that says reading, or silence.
  for is_vowel in [false, true]:
    if Phone(role: Role.Foreign, is_vowel: is_vowel).reading == reading:
      result.foreign[is_vowel] = CHANCE_SAID
  for sound in Sound:
    if Phone(role: Role.Plain, sound: sound).reading == reading: result.plain[sound] = CHANCE_SAID
    if Phone(role: Role.Glide, sound: sound).reading == reading: result.glide[sound] = CHANCE_SAID
  result.silent = if reading == SILENCE: 1 else: 1 - CHANCE_SAID


func speak*(sounds: seq[int], take = 0): Speech =
  ## Make speech that says sounds, with other lengths in each take.
  var state = initRand(hash((take, sounds)))
  result.frames = newSeqWith(state.rand(FRAMES_SILENCE), SILENCE.toShares)
  for sound in sounds:
    let count = state.rand(FRAMES_SOUND)
    result.places.add result.frames.len..result.frames.len+count-1
    result.frames.add newSeqWith(count, sound.toShares)
    let is_pause = state.rand(9) == 0
    result.frames.add newSeqWith(
      state.rand(if is_pause: FRAMES_PAUSE else: FRAMES_SILENCE), SILENCE.toShares)
  result.scores = result.frames.toScores
