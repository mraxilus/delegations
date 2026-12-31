## Move weights of network step by step, so that it learns from clips by two losses.
##
##   |-----------------|-------------------------------------|--------------------------------|
##   | Speech          | What teaches                        | Loss                           |
##   |-----------------|-------------------------------------|--------------------------------|
##   | people, in open | chances that published model gives  | distance of chances in each    |
##   | recordings      | frame of whole recording            | frame, i.e. Kullback-Leibler   |
##   | synthetic voice | sounds of random lojban, in order   | each alignment of sounds       |
##   |-----------------|-------------------------------------|--------------------------------|
##
##   Clip of people is as long as window of live listener.
##     So network learns to hear in window what it hears in whole recording.
##     Frames that live listener judges count more (`WEIGHT_JUDGED`).
##   Steps are those of Adam, with slopes bounded, and with mean of weights over last steps.
##     That mean is what file gets, since single steps shake.
##   Cost: five numbers for each weight, i.e. 1.3 GB for 64 million weights, beside library.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, sequtils]

import ../../src/tsicrepu
import ./[corpora, networks, readings, tensors]


{.passC: "-fopenmp".}
{.passL: "-fopenmp".}

const  #  Fix how weights move, as trial of 2026-12-24 did.
  # Nobody tried others, and loss still fell at end of course, so others can be better.
  #   Greater step can lose what model learned from 17,132 h of speech, and smaller one learns less.
  RATE_LEARNING = 5e-5  ## Fix greatest step of weight.
  STEPS_WARM = 100  ## Fix steps over which rate grows from nothing.
  RATE_LAST = 0.05  ## Fix share of rate that is left at last step.
  DECAY_SLOPE = 0.9  ## Fix share of mean slope that each step keeps.
  DECAY_SQUARE = 0.98  ## Fix share of mean square of slope that each step keeps.
  FLOOR_SQUARE = 1e-8  ## Fix least spread of slope that divides.
  SLOPE_MOST = 1.0  ## Bound length of slope over all weights.
  DECAY_MEAN = 0.99  ## Fix share of mean weight that each late step keeps, i.e. mean of 100 steps.
  WEIGHT_JUDGED = 3.0
    ## Fix how much more frames count that live listener judges, since no other ones reach person.
  CHANCE_LEAST = 1e-6  ## Fix least chance that has logarithm.

type  #  Define course and batches that it takes.
  Course* = object  ## Define network that learns, with what moves its weights.
    network*: Network
    readings: Tensor  ## Say which symbols each reading adds up.
    slopes, squares, means: seq[seq[float32]]  ## Keep mean slope, its square and mean weight.
    steps: int
    skipped*: int  ## Count steps left out, since slope was no number.


proc initCourse*(path_network: string, phones: seq[Phone]): Course =
  ## Open course on network whose symbols say `phones`, in their order.
  result.network = initNetwork(path_network)
  var table = newSeq[float32](phones.len * READINGS)
  for i, phone in phones: table[i*READINGS+phone.reading] = 1
  result.readings = table.toTensor([phones.len, READINGS])
  for weight in result.network.weights:
    result.slopes.add newSeq[float32](weight.numbers.len)
    result.squares.add newSeq[float32](weight.numbers.len)
    result.means.add toSeq(weight.numbers.place.toOpenArray(0, weight.numbers.len - 1))


proc hear(course: var Course, clips: seq[Clip]): Tensor =
  ## Give logarithm of chance of each reading, by clip and frame; clips are of one length.
  let
    values = clips.mapIt(it.spectrum.values).concat
    scores = course.network.run(values.toTensor([clips.len, clips[0].spectrum.steps, BANDS]))
  scores.exponential.multiplyMatrix(course.readings).atLeast(CHANCE_LEAST).logarithm


proc lossPeople*(course: var Course; clips: seq[Clip]; judged: Slice[int]): Tensor =
  ## Give mean distance of chances from those of published model, over frames by their weight.
  ##   Frames in `judged` are those that live listener judges.
  let
    scores = course.hear(clips)
    frames = scores.size(1)
  var
    targets = newSeq[float32](clips.len * frames * READINGS)
    weights = newSeqWith(frames, 1.0)
    sum_known = 0.0  # Adds what distance is made of beside scores, so it is zero at best.
  for frame in judged: weights[frame] = WEIGHT_JUDGED
  let total = weights.sum * float(clips.len)
  for i, clip in clips:
    for frame in 0..<frames:
      let
        chances = clip.chances[frame*READINGS ..< (frame+1)*READINGS]
        weight = weights[frame] / (total * chances.sum)
      for j, chance in chances:
        targets[(i*frames+frame)*READINGS+j] = float32(chance * weight)
        if chance > 0: sum_known += chance * weight * ln(chance / chances.sum)
  let crossed = (targets.toTensor([clips.len, frames, READINGS]) * scores).sum(
    [0, 1, 2].lend, false)
  [float32(sum_known)].toTensor([]) - crossed


proc lossVoices*(course: var Course, clips: seq[Clip]): Tensor =
  ## Give minus logarithm of chance of sounds in their order, for each frame.
  let
    scores = course.hear(clips)
    frames = scores.size(1)
    sounds = clips.mapIt(it.sounds).concat
    loss = scores.permute([1, 0, 2].lend).lossAlignment(
      sounds.toTensor([sounds.len]),
      newSeqWith(clips.len, frames).lend,
      clips.mapIt(it.sounds.len).lend
    )
  loss * (1 / float(clips.len * frames))


proc place(numbers: var seq[float32]): ptr UncheckedArray[float32] =
  ## Give place of numbers that stand in one run, for loop that threads share.
  cast[ptr UncheckedArray[float32]](addr numbers[0])


func rate(course: Course, count: int): float =
  ## Give rate of next step, which grows, then falls along half of cosine.
  let done = min(1.0, course.steps / count)
  RATE_LEARNING * min(1.0, (course.steps + 1) / STEPS_WARM) *
      (RATE_LAST + (1 - RATE_LAST) * 0.5 * (1 + cos(PI * done)))


proc move*(course: var Course, count: int) =
  ## Move each weight by slope kept, as one of `count` steps, then drop slope.
  ##   Cost: each weight is read and written once, in one run of memory; nothing is allocated.
  ##   Slope that is no number would spread to each weight, so such step moves none.
  let rate = course.rate(count)
  var square = 0.0
  for weight in course.network.weights:
    if weight.numbers.slope.isEmpty: continue
    let slope = weight.numbers.slope.place
    var sum = 0'f32
    for i in 0..<weight.numbers.len: sum += slope[i] * slope[i]
    square += float(sum)
  if square.classify notin {fcNormal, fcSubnormal, fcZero}:
    inc course.skipped
    for weight in course.network.weights: weight.numbers.forget
    return
  inc course.steps
  let
    bound = float32(min(1.0, SLOPE_MOST / (sqrt(square) + 1e-6)))
    correction = float32(1 / (1 - pow(DECAY_SLOPE, float(course.steps))))
    correction_square = float32(1 / (1 - pow(DECAY_SQUARE, float(course.steps))))
    keep_mean = float32(min(DECAY_MEAN, course.steps / (course.steps + 9)))
  for at, weight in course.network.weights:
    if weight.numbers.slope.isEmpty: continue
    let
      (numbers, slope) = (weight.numbers.place, weight.numbers.slope.place)
      (slopes, squares, means) = (
        course.slopes[at].place, course.squares[at].place, course.means[at].place)
    for i in 0 || (weight.numbers.len - 1):  # Threads share loop, and no two touch same weight.
      let one = slope[i] * bound
      slopes[i] += (one - slopes[i]) * float32(1 - DECAY_SLOPE)
      squares[i] += (one * one - squares[i]) * float32(1 - DECAY_SQUARE)
      numbers[i] -= float32(rate) * slopes[i] * correction /
          (sqrt(squares[i] * correction_square) + float32(FLOOR_SQUARE))
      means[i] += (numbers[i] - means[i]) * (1 - keep_mean)
    weight.numbers.forget


proc swapMeans*(course: var Course) =
  ## Put mean weights in place of weights, or put weights back.
  for at, weight in course.network.weights:
    let numbers = weight.numbers.place
    for i in 0..<weight.numbers.len: swap(numbers[i], course.means[at][i])
