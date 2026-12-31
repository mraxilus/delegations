## Make chances of speech that says given sounds, so that laws know what reader said and when.
##   Each sound is some frames of it, with silence around, as model gives them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[hashes, random, sequtils]

import ../../app/teaching/[alignments, readings, texts]
import ../../src/tsicrepu


const  #  Fix form of speech.
  FRAMES_SOUND = 2..4  ## Bound frames of one sound; extra one of single frame has no weight.
  FRAMES_SILENCE = 1..6  ## Bound frames of silence after sound, so that same sounds stay apart.
  FRAMES_PAUSE = 20..100  ## Bound frames of pause, which one silence in ten is, i.e. 0.4 to 2 s.
  FRAMES_LONG* = 40  ## Fix frames of long pause.
  CHANCE_SAID* = 0.9'f32  ## Fix chance of what is said, whose rest is silence.

type  #  Define speech, and words of text that speaker says more than once.
  Speech* = object  ## Define speech with what it says.
    frames*: seq[Shares]
    scores*: Scores
    places*: seq[Slice[int]]  ## Give frames of each sound.

  Again* = object  ## Define text, and words of it that speaker says again.
    said*: seq[Said]
    sounds*: seq[int]
    words*: Slice[int]
    span*: Slice[int]  ## Give sounds of these words.


func toShares*(reading: int): Shares =
  ## Give chances of one frame that says reading, or silence.
  for kind in Foreign:
    if Phone(role: Role.Foreign, kind: kind).reading == reading:
      result.foreign[kind] = CHANCE_SAID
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


func speakClosely*(parts: varargs[seq[int]]): Speech =
  ## Make speech whose sounds follow each other at once, with long pause after each part.
  for part in parts:
    for i, sound in part:
      if i > 0 and part[i-1] == sound: result.frames.add SILENCE.toShares  # Else both are one.
      result.places.add result.frames.len..result.frames.len+2
      result.frames.add newSeqWith(3, sound.toShares)
    result.frames.add newSeqWith(FRAMES_LONG, SILENCE.toShares)
  result.scores = result.frames.toScores


func other*(sounds: openArray[int]; state: var Rand): int =
  ## Draw plain letter that differs from each of these sounds.
  while true:
    result = Phone(role: Role.Plain, sound: state.rand(Sound.B..Sound.Z)).reading
    if result notin sounds: return
