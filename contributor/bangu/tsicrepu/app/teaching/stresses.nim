## Fit part of model that tells stress to what network holds where each vowel stands.
##   Network learned sounds alone, yet its middle layer tells stressed vowel from other one.
##     So one weight for each number of that layer is enough, and logistic curve over their sum.
##     Loudness alone told far less, as did first and last layers (`PROVENANCE.md`, Stress).
##   Part is few steps of ONNX that read that layer, and build script puts them behind model.
##     ONNX is format of Protocol Buffers, which joins two messages where their bytes meet.
##     So file of model stays as store holds it, and part stands in repository as text.
##   Weights are least of convex loss, so any start gives same ones, and no course is needed.
##     Newton finds them in few steps: each one solves for curve that touches loss there.
##     Cost: time grows with square of layer, i.e. some seconds for 10,000 vowels.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, sequtils]

import ../../src/tsicrepu
import ./[alignments, readings]
from ./networks_schema as schema import nil


const  #  Fix names of arrays, and how weights are held back.
  NAME_INSIDE = "/encoder/3/out_combiner/Add_output_0"
    ## Name array of network that tells stress best, by frame, speech and place.
  NAME_LAYER* = "layer"  ## Name output that gives that array in 32 bits.
  NAME_STRESS = "stress"  ## Name output that gives chance of stress in each frame.
  KIND_REAL = 1  ## Name kind of numbers of 32 bits, by its code in ONNX.
  KIND_SETTING = 2  ## Name kind of setting that is whole number, by its code in ONNX.
  HOLD = 0.01
    ## Fix weight of square of weights beside loss, so no number of layer rules alone.
    ##   Guess: 512 weights learn from 9,813 vowels, so little holds them back.
  STEPS_MOST = 30  ## Bound steps of Newton; some eight suffice.
  STEP_LEAST = 1e-7  ## Fix greatest move of weight that ends them.
  SPREAD_LEAST = 1e-6  ## Fix least spread that divides, for number that never changes.

type  #  Define what teaches, and what it gives.
  Vowel* = object  ## Define one vowel that voice said.
    numbers*: seq[float32]  ## Hold what layer gives in frame where vowel is clearest.
    is_stressed*: bool

  Curve* = object  ## Define curve that gives chance of stress.
    weights*: seq[float32]  ## Give weight of each number of layer.
    offset*: float32  ## Give log odds where layer gives nothing.



#[ Vowels ]#

func toVowels*(
  frames: seq[Shares]; layer: openArray[float32]; sounds: seq[int]; stresses: seq[bool]
): seq[Vowel] =
  ## Give each full vowel of speech, but `y`, with what layer holds where it is clearest.
  ##   Text gives sounds in their order, and best path finds frames of each.
  ##   Vowel that listener would not write teaches nothing, since voice may have said other one.
  doAssert stresses.len == sounds.len, "Each sound should say whether it is stressed."
  let
    places = frames.toScores.align(sounds).places
    width = layer.len div max(1, frames.len)
  for i, place in places:
    for sound in SOUNDS_VOWEL - SOUNDS_WEAK:
      if sounds[i] != Phone(role: Role.Plain, sound: sound).reading: continue
      let
        shares = place.mapIt(frames[it].plain[sound])
        frame = place.a + shares.maxIndex
      if shares.max < CHANCE_CLEAR: continue
      result.add Vowel(
        numbers: @(layer.toOpenArray(frame * width, (frame + 1) * width - 1)),
        is_stressed: stresses[i]
      )



#[ Curve ]#

func odds(curve: Curve, vowel: Vowel): float =
  ## Give log odds that vowel is stressed.
  result = curve.offset
  for i, number in vowel.numbers: result += curve.weights[i] * number

func chance*(curve: Curve, vowel: Vowel): float = 1 / (1 + exp(-curve.odds(vowel)))
  ## Give chance that vowel is stressed.


func solve(matrix: var seq[seq[float]]; right: seq[float]): seq[float] =
  ## Solve equations whose matrix is symmetric and positive, by factors of Cholesky.
  ##   Lower half alone is read, and factor stands there after.
  result = right
  for i in 0..matrix.high:
    for j in 0..i:
      var rest = matrix[i][j]
      for k in 0..<j: rest -= matrix[i][k] * matrix[j][k]
      matrix[i][j] = if i == j: sqrt(rest) else: rest / matrix[j][j]
  for i in 0..matrix.high:
    for k in 0..<i: result[i] -= matrix[i][k] * result[k]
    result[i] = result[i] / matrix[i][i]
  for i in countdown(matrix.high, 0):
    for k in i+1..matrix.high: result[i] -= matrix[k][i] * result[k]
    result[i] = result[i] / matrix[i][i]


func fit*(vowels: seq[Vowel]): Curve =
  ## Find curve that gives vowels their stress best, with its weights held back.
  ##   Each number of layer is first brought to middle 0 and spread 1, so hold weighs all alike.
  doAssert vowels.len > 0, "Some vowel should teach."
  let width = vowels[0].numbers.len
  var middles, spreads = newSeq[float](width)
  for vowel in vowels:
    for i, number in vowel.numbers: middles[i] += float(number) / float(vowels.len)
  for vowel in vowels:
    for i, number in vowel.numbers: spreads[i] += (float(number) - middles[i])^2 / float(vowels.len)
  for spread in spreads.mitems: spread = max(SPREAD_LEAST, sqrt(spread))

  # Move weights to least loss of curve that touches loss at them, until they stay.
  #   Last place of each row is 1, so its weight is offset, which nothing holds back.
  var
    rows = newSeqWith(vowels.len, newSeq[float](width + 1))
    weights = newSeq[float](width + 1)
  for at, vowel in vowels:
    for i, number in vowel.numbers: rows[at][i] = (float(number) - middles[i]) / spreads[i]
    rows[at][width] = 1
  for _ in 1..STEPS_MOST:
    var
      slope = newSeq[float](width + 1)
      bend = newSeqWith(width + 1, newSeq[float](width + 1))
    for at, row in rows:
      var odds = 0.0
      for i, number in row: odds += weights[i] * number
      let
        chance = 1 / (1 + exp(-odds))
        miss = (chance - float(vowels[at].is_stressed)) / float(rows.len)
        weight = chance * (1 - chance) / float(rows.len)
      for i, number in row:
        slope[i] += miss * number
        let scaled = weight * number
        for j in 0..i: bend[i][j] += scaled * row[j]
    for i in 0..<width:
      slope[i] += 2 * HOLD * weights[i]
      bend[i][i] += 2 * HOLD
    bend[width][width] += SPREAD_LEAST
    let move = bend.solve(slope)
    var most = 0.0
    for i, one in move:
      weights[i] -= one
      most = max(most, abs(one))
    if most < STEP_LEAST: break

  # Bring weights back to numbers as layer gives them.
  result.offset = float32(weights[width])
  for i in 0..<width:
    result.weights.add float32(weights[i] / spreads[i])
    result.offset -= float32(weights[i] * middles[i] / spreads[i])



#[ Part ]#

func initNode(operation, output: string; inputs: varargs[string]): schema.Node =
  ## Name one step of part, by array that it makes.
  schema.Node(input: @inputs, output: @[output], name: output, op_type: operation)


func partLayer*(): schema.Network =
  ## Give part that makes output of layer, so that vowels can be read from it.
  var node = initNode("Cast", NAME_LAYER, NAME_INSIDE)
  node.attribute.add schema.Attribute(name: "to", i: KIND_REAL, `type`: KIND_SETTING)
  let output = schema.Value(
    name: NAME_LAYER,
    `type`: schema.Kind(tensor_type: schema.KindTensor(elem_type: KIND_REAL,
      shape: schema.Shape(dim: @["frame", "speech", "place"].mapIt(
        schema.Dimension(dim_param: it)))))
  )
  schema.Network(graph: schema.Graph(node: @[node], output: @[output]))


func toPart*(curve: Curve): schema.Network =
  ## Give part that makes output of stress, i.e. curve over layer.
  ##   Each name opens with that of output, so none meets name of network.
  func toTensor(numbers: seq[float32]; name: string; dimensions: seq[int64]): schema.Tensor =
    ## Name numbers of part, which stand as numbers and not as bytes, so person can read them.
    schema.Tensor(dims: dimensions, data_type: KIND_REAL, float_data: numbers, name: name)

  result = partLayer()
  let cast_name = NAME_STRESS & ".layer"
  result.graph.node[0].output = @[cast_name]
  result.graph.node[0].name = cast_name
  result.graph.node.add [
    initNode("MatMul", NAME_STRESS & ".sum", cast_name, NAME_STRESS & ".weights"),
    initNode("Add", NAME_STRESS & ".odds", NAME_STRESS & ".sum", NAME_STRESS & ".offset"),
    initNode("Sigmoid", NAME_STRESS, NAME_STRESS & ".odds"),
  ]
  result.graph.initializer = @[
    curve.weights.toTensor(NAME_STRESS & ".weights", @[int64(curve.weights.len), 1]),
    @[curve.offset].toTensor(NAME_STRESS & ".offset", @[1'i64]),
  ]
  result.graph.output[0].name = NAME_STRESS
