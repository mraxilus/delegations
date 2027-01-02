## Hold that network which learns is that of its file, and that its slopes are true ones.
##   Model runs here twice: through ONNX Runtime, and step by step (`app/teaching/`).
##     Speech is random, since both should agree on any speech.
##   Slope of loss is compared with what small move along it does to loss.
##   Subcommand `teach` runs this before each course, and `drive` runs it on each change.
##   Exit: 0 each law held, 1 one failed, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, os, random, sequtils]

import protobuf_serialization

import ../../app/teaching/[corpora, courses, networks, readings, tensors]
import ../../src/tsicrepu
import ../../src/tsicrepu/recognisers
from ../../app/teaching/networks_schema as schema import nil


const  #  Fix samples and bounds, which are above what was measured on 2026-12-24.
  SEED = 919  ## Fix seed of speech.
  CLIPS = 2  ## Count clips of each kind.
  GAP_MOST = 0.002  ## Bound gap between chances of both ways; each was within 0.0004.
  MOVE = 2e-4  ## Fix length of move along slope.
  GAP_SLOPE_MOST = 0.05  ## Bound relative gap between slope and what move does.
  STEPS_COURSE = 3  ## Count steps of course that should lower its loss.
  SOUNDS_CLIP = 40  ## Count sounds of clip of voices.
  THREADS_MEASURE = 2  ## Fix threads, as runner has few.


func speech(steps: int; state: var Rand): Spectrum =
  ## Make random speech: noise whose pitch and height wander.
  var
    samples = newSeq[float32](steps * STEP)
    (value, height, smoothness) = (0.0, 0.1, 0.5)
  for i in 0..<samples.len:
    if i mod (5 * STEP) == 0: (height, smoothness) = (state.rand(0.0..0.3), state.rand(0.0..0.95))
    value = smoothness * value + state.gauss
    samples[i] = float32(height * value)
  Wave(samples: samples).toSpectrum


func clipPeople(state: var Rand): Clip =
  ## Make clip whose chances are random, two readings to each frame.
  result.spectrum = speech(STEPS_PEOPLE, state)
  result.chances = newSeq[float32](((STEPS_PEOPLE - STEPS_HEARD) div STEPS_FRAME + 1) * READINGS)
  for first in countup(0, result.chances.high, READINGS):
    result.chances[first+state.rand(READINGS - 1)] += 200
    result.chances[first+state.rand(READINGS - 1)] += 55


func clipVoices(state: var Rand): Clip =
  ## Make clip whose sounds are random vowels.
  result.spectrum = speech(STEPS_VOICES, state)
  for _ in 1..SOUNDS_CLIP:
    result.sounds.add Phone(role: Role.Plain, sound: state.rand(Sound.A..Sound.Y)).reading


proc main(): int =
  ## Check each law on model that arguments name, and print what was measured.
  if paramCount() != 5:
    stderr.writeLine "Usage: teach_network <library> <model> <symbols> <network> <file>"
    return 2
  setThreads(THREADS_MEASURE)
  let
    (library, model, symbols) = (paramStr(1), paramStr(2), paramStr(3))
    (network, path) = (paramStr(4), paramStr(5))  # Network is model with no part of stress.
    phones = symbols.readFile.toPhones
    recogniser = initRecogniser(library, model, symbols)
  var
    state = initRand(SEED)
    course = initCourse(network, phones)
    is_held = true

  proc confirm(is_true: bool, law: string) =
    ## Print law with whether it held.
    echo (if is_true: "held    " else: "FAILED  "), law
    is_held = is_held and is_true

  # Compare chances of both ways, on two sizes of input.
  for steps in [STEPS_PEOPLE, STEPS_VOICES]:
    let
      spectrum = speech(steps, state)
      scores = course.network.run(spectrum.values.toTensor([1, steps, BANDS]))
      shares = recogniser.hear(spectrum)
    var gap = 0.0
    for frame in 0..<shares.len:
      var own: Shares
      for i, phone in phones: own.add(phone, exp(scores.place[frame*phones.len+i]))
      for (a, b) in zip(own.flat, shares[frame].flat): gap = max(gap, abs(a - b))
    confirm(gap <= GAP_MOST and scores.size(1) == shares.len,
      "Chances of " & $shares.len & " frames agree; widest gap is " & $gap & ".")

  # Write network that did not move, whose file should give its weights back.
  course.network.write(path)
  let again = initNetwork(path)
  var count = 0
  for (a, b) in zip(course.network.weights, again.weights):
    if a.name == b.name and a.numbers.toOpenArray == b.numbers.toOpenArray: inc count
  confirm(count == course.network.weights.len and count == again.weights.len,
    "File gives " & $count & " arrays of weights back.")
  confirm(toSeq(walkFiles(path.parentDir / "glazier_*.part")).len == 0,
    "No part of file stays beside it.")
  confirm((try: (course.network.write("/dev/full"); false) except IOError: true),
    "Network that full disk does not take is no silent loss.")

  # Drop numbers of one array, as file that keeps them elsewhere does.
  var file = Protobuf.decode(cast[seq[byte]](readFile(path)), schema.Network)
  for tensor in file.graph.initializer.mitems:
    if tensor.name == again.weights[0].name: tensor.raw_data.reset
  writeFile(path, Protobuf.encode(file))
  confirm((try: (discard initNetwork(path); false) except ValueError: true),
    "File whose array holds no bytes is refused.")

  # Compare slope of each loss with what move along it does, on both sides of weights.
  let
    clips_people = newSeqWith(CLIPS, clipPeople(state))
    clips_voices = newSeqWith(CLIPS, clipVoices(state))
  for (name, loss) in {
    "people": (proc (): Tensor = course.lossPeople(clips_people, FRAMES_JUDGED)),
    "voices": (proc (): Tensor = course.lossVoices(clips_voices)),
  }:
    loss().trace
    let slopes = course.network.weights.mapIt(
      if it.numbers.slope.isEmpty: newSeq[float32](it.numbers.len)
      else: @(it.numbers.slope.toOpenArray))
    var square = 0.0
    for slope in slopes:
      for number in slope: square += float(number)^2

    proc shift(distance: float) =
      ## Move weights along slope.
      for (weight, slope) in zip(course.network.weights, slopes):
        for i in 0..<slope.len:
          weight.numbers.place[i] += float32(distance / sqrt(square) * float(slope[i]))

    shift(MOVE)
    let high = loss().number
    shift(-2 * MOVE)
    let low = loss().number
    shift(MOVE)
    let
      found = (high - low) / (2 * MOVE)
      gap = abs(found - sqrt(square)) / sqrt(square)
    confirm(gap <= GAP_SLOPE_MOST, "Slope of loss of " & name & " is " & $sqrt(square) &
      ", and move finds " & $found & ".")
    for weight in course.network.weights: weight.numbers.forget

  # Give slope that is no number, which should move nothing.
  let first = course.network.weights[0].numbers
  for slope in [NaN, Inf]:
    course.lossVoices(clips_voices).trace
    let weights = @(first.toOpenArray)
    first.slope.place[0] = slope
    course.move(STEPS_COURSE)
    confirm(first.toOpenArray == weights and first.slope.isEmpty,
      "Slope " & $slope & " moves no weight.")
  confirm(course.skipped == 2, "Course counts steps that it left out.")

  # Teach few steps, which should lower loss that they follow.
  let before = course.lossVoices(clips_voices).number
  for _ in 1..STEPS_COURSE:
    course.lossVoices(clips_voices).trace
    course.move(STEPS_COURSE)
  let after = course.lossVoices(clips_voices).number
  confirm(after < before, "Loss goes from " & $before & " to " & $after & ".")
  if is_held: 0 else: 1


when isMainModule:
  quit main()
