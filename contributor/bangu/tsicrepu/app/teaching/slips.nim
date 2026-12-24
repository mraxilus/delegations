## Find where speaker said something else than text has, so that no model learns it.
##   Slip is sound swapped or missing, or sound that text lacks, and each one has weight.
##     Weight is logarithm of how much likelier slip makes audio than text does.
##   Judge is model that never learned from speaker, since such model could learn habit as right.
##   Bounds come from synthetic voices, on 2026-12-24 (`PROVENANCE.md`, Slips).
##     Cost: some right sentences are named too, so speaker hears them again and decides.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/sequtils

import ./alignments


const  #  Fix weight that names slip.
  WEIGHT_SWAPPED = 4.0  ## Fix least weight of sound swapped or missing.
  WEIGHT_EXTRA = 4.0  ## Fix least weight of sound that text lacks.
  MILLISECONDS_FRAME = 20  ## Fix time of one frame.

type  #  Define slips, and part of text that speech holds.
  Fault* {.pure.} = enum  ## Define what speaker did.
    Extra  ## Name sound that text lacks.
    Missing  ## Name sound of text that speech lacks.
    Swapped  ## Name other sound in place of that of text.

  Slip* = object  ## Define one slip.
    fault*: Fault
    at*: int  ## Count sounds of text before it.
    reading*: int  ## Name what was heard, where that is sound.
    weight*: float
    time*: int  ## Give millisecond of speech where it stands.


func findSlips*(scores: Scores, readings: openArray[int]): seq[Slip] =
  ## Find each slip of speech that says these readings, in order of text.
  ##   Speech too short for its text gives one slip, whose weight is infinite.
  ##   Where text says one sound twice, sound swapped for one of them can be named extra.
  let places = scores.align(readings).places
  if places.len == 0: return @[Slip(fault: Fault.Missing, weight: Inf)]
  var swaps = newSeq[Rival](readings.len)
  for at in 0..readings.high: swaps[at] = scores.rival(places, readings, at)

  func isSwap(at, reading: int): bool =
    ## Say whether sound at place gave way to reading, whose other frames then look extra.
    at in 0..swaps.high and swaps[at].weight > WEIGHT_SWAPPED and swaps[at].reading == reading

  for at in 0..readings.len:
    let extra = scores.extra(places, at)
    if extra.weight > WEIGHT_EXTRA and not isSwap(at - 1, extra.reading) and
        not isSwap(at, extra.reading):
      result.add Slip(
        fault: Fault.Extra, at: at, reading: extra.reading, weight: extra.weight,
        time: (if at < readings.len: places[at].a else: places[^1].b) * MILLISECONDS_FRAME
      )
    if at < readings.len and swaps[at].weight > WEIGHT_SWAPPED:
      result.add Slip(
        fault: if swaps[at].reading == SILENCE: Fault.Missing else: Fault.Swapped,
        at: at, reading: swaps[at].reading, weight: swaps[at].weight,
        time: places[at].a * MILLISECONDS_FRAME
      )


func findSentences*(scores: Scores, sentences: seq[seq[int]]): Slice[int] =
  ## Give sentences that speech holds: all of them, or single one that fits it best.
  ##   Path of each text covers same frames, so text with best path is one that was read.
  result = 0..sentences.high
  var best = scores.align(sentences.concat).score
  for i, sentence in sentences:
    let score = scores.align(sentence).score
    if score > best: (result, best) = (i..i, score)
