## Hold that part which tells stress is fitted to its vowels, and that its text gives it back.
##   Vowels here are random numbers that follow known curve, so no model is needed.
##   Subcommand `drive` runs real part behind real model, and counts stress of recordings by people.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, os, random, sequtils, strutils, tempfiles, unittest]
from std/posix import getrlimit, RLimit, setrlimit, SIG_IGN, SIGXFSZ, signal

import protobuf_serialization

import ../../app/teaching/[readings, stresses]
import ../../src/tsicrepu
import ../../tools/parts
from ../../app/teaching/networks_schema as schema import nil


const  #  Fix random vowels, and form of part in repository.
  SEED = 919  ## Fix seed.
  VOWELS = 3_000  ## Count vowels that teach.
  WIDTH = 6  ## Fix numbers of each one.
  WIDTH_MODEL = 512  ## Fix numbers that layer of real model gives.
  MOVE = 0.05  ## Fix move of weight that should make loss greater.
  HOLD = 0.01  ## Fix how much square of weights counts beside loss, as fit has it.
  FRAMES_EACH = 3  ## Count frames of each sound.
  WEIGHTS = [2.0, -1.0, 0.5, 0.0, 0.02, 0.0]  ## Fix curve that random vowels follow.
  BYTES_MODEL = 10_000  ## Count bytes of file that stands for model; part has fewer.
  BYTES_LEFT = 100  ## Count bytes that disk still takes after model, i.e. less than part has.

let RLIMIT_FSIZE {.header: "<sys/resource.h>", importc.}: cint  ## Name limit on size of file.


func loss(curve: Curve, vowels: seq[Vowel]): float =
  ## Give loss that fit makes least; numbers of vowels have middle 0 and spread 1 here.
  for vowel in vowels:
    let chance = curve.chance(vowel)
    result -= ln(if vowel.is_stressed: chance else: 1 - chance) / float(vowels.len)
  for weight in curve.weights: result += HOLD * weight^2


func normal(vowels: seq[Vowel]): seq[Vowel] =
  ## Bring each number to middle 0 and spread 1 over all vowels.
  result = vowels
  for i in 0..<WIDTH:
    let
      numbers = vowels.mapIt(float(it.numbers[i]))
      middle = numbers.sum / float(vowels.len)
      spread = sqrt(numbers.mapIt((it - middle)^2).sum / float(vowels.len))
    for vowel in result.mitems: vowel.numbers[i] = float32((vowel.numbers[i] - middle) / spread)


template withLimit(bytes: int, body: untyped) =
  ## Run body while system refuses each byte of file past limit, as disk does that gets full.
  ##   Only root can make such disk, and programs that body starts keep limit too.
  ##   Signal that would end process then is ignored, so each call answers with its error.
  var was, limited: RLimit
  doAssert getrlimit(RLIMIT_FSIZE, was) == 0
  let handler = signal(SIGXFSZ, SIG_IGN)
  limited = was
  limited.rlim_cur = bytes
  doAssert setrlimit(RLIMIT_FSIZE, limited) == 0
  try: body
  finally:
    doAssert setrlimit(RLIMIT_FSIZE, was) == 0
    discard signal(SIGXFSZ, handler)



suite "Internal: Stresses":
  setup:
    # Draw vowels whose stress follows curve; last number says nothing, and one is large.
    var
      state = initRand(SEED)
      vowels: seq[Vowel]
    for _ in 1..VOWELS:
      var
        numbers = newSeq[float32](WIDTH)
        odds = -0.5
      for i in 0..<WIDTH:
        numbers[i] = float32(if i == 4: 40 + 50 * state.gauss else: state.gauss)
        odds += WEIGHTS[i] * numbers[i]
      vowels.add Vowel(numbers: numbers, is_stressed: state.rand(1.0) < 1 / (1 + exp(-odds)))


  test "Fit gives curve of least loss, which no move of one weight betters":
    let
      evened = vowels.normal
      curve = evened.fit
      least = curve.loss(evened)
    for i in 0..<WIDTH:
      for move in [-MOVE, MOVE]:
        var other = curve
        other.weights[i] += float32(move)
        check other.loss(evened) > least
    for move in [-MOVE, MOVE]:
      var other = curve
      other.offset += float32(move)
      check other.loss(evened) > least


  test "Curve gives same chances for numbers as layer gives them and as fit evens them":
    let (curve, curve_evened, evened) = (vowels.fit, vowels.normal.fit, vowels.normal)
    for i, vowel in vowels: check abs(curve.chance(vowel) - curve_evened.chance(evened[i])) < 1e-3
    let stressed = float(vowels.countIt(it.is_stressed))
    check abs(vowels.mapIt(curve.chance(it)).sum - stressed) < 0.1  # Nothing holds offset back.


  test "Curve tells stress of vowels that taught nothing, whatever size their numbers have":
    let curve = vowels[0 ..< VOWELS div 2].fit
    var hits, count = 0
    for vowel in vowels[VOWELS div 2 .. ^1]:
      let chance = curve.chance(vowel)
      if chance in 0.2..0.8: continue
      inc count
      hits += ord((chance > 0.5) == vowel.is_stressed)
    check count > VOWELS div 5
    check float(hits) / float(count) > 0.85


  test "Each full vowel gives numbers of frame where it is clearest, and no other sound does":
    let
      plain = [Sound.M, Sound.A, Sound.L, Sound.Y, Sound.S, Sound.E].mapIt(
        Phone(role: Role.Plain, sound: it).reading)
      sounds = plain & Phone(role: Role.Glide, sound: Sound.I).reading & plain[0..1]
      stresses = @[false, true, false, true, false, false, false, false, false]
    var
      frames: seq[Shares]
      layer: seq[float32]
    for i, sound in [Sound.M, Sound.A, Sound.L, Sound.Y, Sound.S, Sound.E, Sound.I, Sound.M,
        Sound.A]:
      for frame in 0..<FRAMES_EACH:
        var shares = Shares(silent: 0.05)
        let chance =
          if i == 8: 0.6  # Vowel that listener would not write.
          elif frame == i mod FRAMES_EACH: 0.95 else: 0.8
        if i == 6: shares.glide[sound] = chance else: shares.plain[sound] = chance
        layer.add [float32(frames.len), float32(-frames.len)]
        frames.add shares
    let found = frames.toVowels(layer, sounds, stresses)
    check found.mapIt(it.is_stressed) == @[true, false]
    check found.mapIt(it.numbers) == @[@[4'f32, -4], @[17'f32, -17]]


  test "Part gives its curve back from its bytes, under names that no network has":
    let
      curve = vowels.fit
      part = Protobuf.decode(Protobuf.encode(curve.toPart), schema.Network)
    check part.graph.initializer[0].float_data == curve.weights
    check part.graph.initializer[1].float_data == @[curve.offset]
    check part.graph.output.mapIt(it.name) == @["stress"]
    for node in part.graph.node: check node.output[0].startsWith("stress")


  test "Text in repository is part of form that fit gives, for layer of model":
    let (file, path) = createTempFile("tsicrepu_", ".binpb")
    file.close
    defer: removeFile(path)
    let directory = createTempDir("tsicrepu_", "")
    defer: removeDir(directory)
    writeFile(path, "")  # Empty message, so whole file is part alone.
    let whole = path.completeModel(directory)
    check whole.isSome
    let
      part = Protobuf.decode(cast[seq[byte]](readFile(whole.get)), schema.Network)
      curve = Curve(
        weights: part.graph.initializer[0].float_data,
        offset: part.graph.initializer[1].float_data[0]
      )
    check curve.weights.len == WIDTH_MODEL
    check curve.toPart == part


  test "File of both is model, then part, and no file of other part stays beside it":
    let directory = createTempDir("tsicrepu_", "")
    defer: removeDir(directory)
    for name in ["a", "b"]: writeFile(directory / name, name)
    writeFile(directory / "c-0123456789abcdef.onnx", "")  # Digest of other part closes name.
    let paths = ["a", "b", "a"].mapIt((directory / it).completeModel(directory / "").get)
    check paths[0] == paths[2] and paths[0] != paths[1]
    let (first, second) = (readFile(paths[0]), readFile(paths[1]))
    check first[0] == 'a' and second[0] == 'b' and first[1..^1] == second[1..^1]
    check toSeq(walkDir(directory)).len == 4


  test "File of both that disk does not take whole never serves, and next run makes it":
    let directory = createTempDir("tsicrepu_", "")
    defer: removeDir(directory)
    let model = directory / "a"
    writeFile(model, "a".repeat(BYTES_MODEL))
    var whole: Option[string]
    withLimit(BYTES_MODEL + BYTES_LEFT): whole = model.completeModel(directory)
    check whole.isNone
    check toSeq(walkDir(directory)).len == 1
    check model.completeModel(directory).isSome  # So limit alone stopped first run.


  test "File of both that lacks its end is made anew":
    let directory = createTempDir("tsicrepu_", "")
    defer: removeDir(directory)
    let model = directory / "a"
    writeFile(model, "a".repeat(BYTES_MODEL))
    let
      path = model.completeModel(directory).get
      whole = readFile(path)
    writeFile(path, whole[0..<BYTES_MODEL])
    check model.completeModel(directory) == some(path)
    check readFile(path) == whole


  test "Text of part that disk does not take whole leaves old one":
    let directory = createTempDir("tsicrepu_", "")
    defer: removeDir(directory)
    writeFile(directory / "empty", "")
    let
      part = (directory / "empty").completeModel(directory).get
      path = directory / "stress.txtpb"
      text = readFile(PATH_PART)
    var is_written = true
    writeFile(path, "old")
    withLimit(text.len - 1): is_written = part.writePart(path)  # Header alone comes on top of text.
    check not is_written
    check readFile(path) == "old"
    check part.writePart(path)
    check readFile(path) == text
