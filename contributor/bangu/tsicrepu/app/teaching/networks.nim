## Run network of published model step by step through `tensors.nim`, so its weights can learn.
##   File is graph of ONNX: steps, each of which names arrays that it reads and makes.
##     So no code here knows how network is built, and own copy of its form is not needed.
##     Cost: nothing here explains network either (Article II.8).
##   Network learns in 32 bits, while file holds 16, so it opens with weights rounded to 16.
##     Its own chances then move by at most 0.0075 (`PROVENANCE.md`, Tests).
##   Most steps reckon shapes, which size of input settles.
##     First run of each size keeps what they gave, and later ones take only steps that sound or
##         weight reaches (`Plan`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, os, sequtils, sets, strutils, tables]

import protobuf_serialization

import ./[halves, tensors]
from ./networks_schema as schema import nil


const  #  Fix names of file, and which of its arrays learn.
  NAME_INPUT = "x"  ## Name spectra, by speech, step and band.
  NAME_LENGTHS = "x_lens"  ## Name count of steps in each speech.
  NAME_OUTPUT = "log_probs"  ## Name logarithm of chances, by speech, frame and symbol.
  KIND_HALF = 10  ## Name kind of numbers of 16 bits, by its code in ONNX.
  LENGTH_LEARNING = 65  ## Fix least numbers of nameless array that learns; shorter ones are bounds.

type  #  Define network as steps that name their arrays.
  Operation {.pure.} = enum  ## Define kinds of step, each by its name in ONNX.
    Abs, Add, Cast, Concat, ConstantOfShape, Conv, Div, Equal, Exp, Expand, Gather, GatherElements,
    GreaterOrEqual, Identity, Log, LogSoftmax, MatMul, Max, Mul, Neg, Pow, Range, ReduceMax,
    ReduceMean, ReduceSum, Reshape, Shape, Sigmoid, Slice, Softmax, Squeeze, Sub, Tanh, Tile,
    Transpose, Unsqueeze, Where

  Step = object  ## Define one step with settings that file gives it.
    operation: Operation
    settings: Table[string, seq[int]]  ## Hold each setting of whole numbers, one alone as list.
    value: Tensor  ## Hold setting that is array, or nothing.
    inputs: seq[string]
    output: string

  Plan = object  ## Define what one size of input needs.
    steps: seq[Step]  ## List steps that sound or weight reaches.
    held: Table[string, Tensor]  ## Hold each other array that those steps read.
    last: Table[string, int]  ## Give last step that reads each array, after which it goes.

  Weight* = object  ## Define array of network that learns.
    name*: string
    numbers*: Tensor

  Network* = object  ## Define network with its weights and its plans.
    file: schema.Network
    weights*: seq[Weight]
    fixed: Table[string, Tensor]
    plans: Table[array[2, int], Plan]



#[ Numbers of File ]#

func toTensor(tensor: schema.Tensor): Tensor =
  ## Read array of file, whose numbers stand as bytes, least one first.
  let shape = tensor.dims.mapIt(int(it))
  template numbers(T: typedesc): seq[T] =
    ## Read bytes as numbers of one kind.
    var read = newSeq[T](tensor.raw_data.len div sizeof(T))
    if read.len > 0: copyMem(addr read[0], addr tensor.raw_data[0], tensor.raw_data.len)
    read
  if 0 in shape: return tensors.zeros(shape.lend)
  if tensor.raw_data.len == 0:
    raise newException(ValueError,
      "Array should keep its numbers as raw bytes; got none for `" & tensor.name & "`.")
  case tensor.data_type
  of 1: numbers(float32).toTensor(shape)
  of 6: numbers(int32).mapIt(int(it)).toTensor(shape)
  of 7: numbers(int64).mapIt(int(it)).toTensor(shape)
  of 9: numbers(bool).mapIt(int(it)).toTensor(shape).to(Element.Truth)
  of KIND_HALF: numbers(uint16).mapIt(it.toFloat32).toTensor(shape)
  else:
    raise newException(ValueError, "Array should hold numbers of known kind; got `" &
      $tensor.data_type & "` for `" & tensor.name & "`.")



#[ Steps ]#

func toElement(kind: int): Element =
  ## Read kind of number by its code in ONNX.
  case kind
  of 1, KIND_HALF: Element.Real
  of 6, 7: Element.Integer
  of 9: Element.Truth
  else: raise newException(ValueError, "Kind of number should be known; got `" & $kind & "`.")


func setting(step: Step, name: string, default: openArray[int]): seq[int] =
  ## Give setting of step, or what ONNX takes where file is silent.
  step.settings.getOrDefault(name, @default)


func countPlaces(start, finish, stride: int): seq[int] =
  ## List places from start to before finish, forward or backward.
  if stride > 0: toSeq(countup(start, finish - 1, stride))
  else: toSeq(countdown(start, finish + 1, -stride))


func slice(a, starts, finishes, dimensions, strides: Tensor): Tensor =
  ## Take run of places along each listed dimension, counted from its end where negative.
  result = a
  for i, dimension in dimensions.toWholes:
    let
      length = a.size(dimension)
      stride = strides.toWholes[i]
      (low, high) = if stride > 0: (0, length) else: (-1, length - 1)

    func bound(place: int): int = clamp(if place < 0: place + length else: place, low, high)
      ## Keep place inside dimension, or right past its end.

    let (start, finish) = (starts.toWholes[i].bound, finishes.toWholes[i].bound)
    if stride == 1: result = result.narrow(dimension, start, max(0, finish - start))
    else:
      let places = countPlaces(start, finish, stride)
      result = result.selectEach(dimension, places.toTensor([places.len]))


func gatherPlaces(a, places: Tensor, dimension: int): Tensor =
  ## Take each place that array of any shape names along dimension, whose shape stands in its place.
  let dimension = if dimension < 0: dimension + a.dimensions else: dimension
  if places.dimensions == 0: return a.select(dimension, places.toWholes[0])
  let shape = a.shape
  a.selectEach(dimension, places.wrap(shape[dimension])).reshape(
    (shape[0..<dimension] & places.shape & shape[dimension+1..^1]).lend)


func apply(step: Step, inputs: seq[Tensor]): Tensor =
  ## Make array of one step.
  template input(i: int): Tensor = inputs[i]
    ## Shorten name of one array that step reads.

  template listed(name: string, i: int): seq[int] =
    ## Give list from setting, or from array where newer ONNX hands it so.
    (if inputs.len > i and not inputs[i].isEmpty: inputs[i].toWholes else: step.setting(name, []))

  case step.operation
  of Operation.Abs: input(0).magnitude
  of Operation.Add: input(0) + input(1)
  of Operation.Cast: input(0).to(step.setting("to", [])[0].toElement)
  of Operation.Concat: inputs.lend.join(step.setting("axis", [])[0])
  of Operation.ConstantOfShape:
    let none: seq[int] = @[]
    step.value.reshape(none.lend).expand(input(0).toWholes.lend)
  of Operation.Conv:
    let
      count = input(1).dimensions - 2
      sides = step.setting("pads", newSeqWith(2 * count, 0))
    var a = input(0)
    if sides.anyIt(it != 0):
      var pairs: seq[int]  # Library wants last dimension first, and both its sides together.
      for i in countdown(count - 1, 0): pairs.add [sides[i], sides[i+count]]
      a = a.pad(pairs.lend)
    a.convolve(
      input(1),
      if inputs.len > 2: input(2) else: Tensor(),
      step.setting("strides", newSeqWith(count, 1)).lend,
      step.setting("dilations", newSeqWith(count, 1)).lend,
      step.setting("group", [1])[0]
    )
  of Operation.Div: input(0) / input(1)
  of Operation.Equal: input(0).isEqual(input(1))
  of Operation.Exp: input(0).exponential
  of Operation.Expand: input(0).expand(input(1).toWholes.lend)
  of Operation.Gather: input(0).gatherPlaces(input(1), step.setting("axis", [0])[0])
  of Operation.GatherElements: input(0).gather(step.setting("axis", [0])[0], input(1))
  of Operation.GreaterOrEqual: input(0).isAtLeast(input(1))
  of Operation.Identity: input(0)
  of Operation.Log: input(0).logarithm
  of Operation.LogSoftmax: input(0).softmaxLogarithm(step.setting("axis", [-1])[0])
  of Operation.MatMul: input(0).multiplyMatrix(input(1))
  of Operation.Max: inputs.foldl(a.greater(b))
  of Operation.Mul: input(0) * input(1)
  of Operation.Neg: -input(0)
  of Operation.Pow: input(0) ^ input(1)
  of Operation.Range:
    let
      (start, finish, stride) = (input(0).toWholes[0], input(1).toWholes[0], input(2).toWholes[0])
      numbers = countPlaces(start, finish, stride)
    numbers.toTensor([numbers.len])
  of Operation.ReduceMax, Operation.ReduceMean, Operation.ReduceSum:
    let
      named = listed("axes", 1)
      dimensions = if named.len > 0: named else: toSeq(0..<input(0).dimensions)
      should_keep = step.setting("keepdims", [1])[0] == 1
    case step.operation
    of Operation.ReduceMax: input(0).greatest(dimensions.lend, should_keep)
    of Operation.ReduceMean: input(0).mean(dimensions.lend, should_keep)
    else: input(0).sum(dimensions.lend, should_keep)
  of Operation.Reshape:
    let shape = input(0).shape
    var lengths = input(1).toWholes
    for i, length in lengths:
      if length == 0: lengths[i] = shape[i]  # ONNX keeps length of input so.
    input(0).reshape(lengths.lend)
  of Operation.Shape: input(0).shape.toTensor([input(0).dimensions])
  of Operation.Sigmoid: input(0).sigmoid
  of Operation.Slice:
    let
      count = input(1).len
      dimensions = if inputs.len > 3: input(3) else: toSeq(0..<count).toTensor([count])
      strides = if inputs.len > 4: input(4) else: newSeqWith(count, 1).toTensor([count])
    input(0).slice(input(1), input(2), dimensions, strides)
  of Operation.Softmax: input(0).softmax(step.setting("axis", [-1])[0])
  of Operation.Squeeze:
    let count = input(0).dimensions
    listed("axes", 1).mapIt(if it < 0: it + count else: it).sorted(Descending).foldl(
      a.squeeze(b), input(0))
  of Operation.Sub: input(0) - input(1)
  of Operation.Tanh: input(0).tangentHyperbolic
  of Operation.Tile: input(0).repeat(input(1).toWholes.lend)
  of Operation.Transpose:
    input(0).permute(step.setting("perm", toSeq(countdown(input(0).dimensions - 1, 0))).lend)
  of Operation.Unsqueeze:
    let count = input(0).dimensions + listed("axes", 1).len
    listed("axes", 1).mapIt(if it < 0: it + count else: it).sorted.foldl(a.unsqueeze(b), input(0))
  of Operation.Where: input(0).choose(input(1), input(2))



#[ Network ]#

proc read(bytes: seq[byte], T: typedesc): T =
  ## Read message of file; raise `ValueError` where bytes hold none.
  try: Protobuf.decode(bytes, T)
  except SerializationError as error:
    raise newException(ValueError, "File should be network of ONNX; got `" & error.msg & "`.")


proc initNetwork*(path: string): Network =
  ## Open network of file, whose long arrays and named ones learn.
  result.file = cast[seq[byte]](readFile(path)).read(schema.Network)
  for tensor in result.file.graph.initializer:
    let numbers = tensor.toTensor
    if numbers.len >= LENGTH_LEARNING or '.' in tensor.name:
      numbers.learn
      result.weights.add Weight(name: tensor.name, numbers: numbers)
    else: result.fixed[tensor.name] = numbers


proc toStep(node: schema.Node): Step =
  ## Read one step of file.
  result = Step(
    operation: parseEnum[Operation](node.op_type), inputs: node.input, output: node.output[0]
  )
  for attribute in node.attribute:
    case attribute.`type`
    of 2: result.settings[attribute.name] = @[int(attribute.i)]
    of 4: result.value = attribute.t.toTensor
    of 7: result.settings[attribute.name] = attribute.ints.mapIt(int(it))
    else:
      raise newException(ValueError, "Setting should be numbers or array; got `" & attribute.name &
        "` of `" & node.name & "`.")


proc plan(network: Network, spectra: Tensor): Plan =
  ## Run network once, and part steps that sound or weight reaches from those that size settles.
  var
    arrays = network.fixed
    reached = [NAME_INPUT].toHashSet  # Names of arrays that sound or weight reaches.
    steps: seq[Step]
  for weight in network.weights:
    arrays[weight.name] = weight.numbers
    reached.incl weight.name
  arrays[NAME_INPUT] = spectra
  arrays[NAME_LENGTHS] = newSeqWith(spectra.size(0), spectra.size(1)).toTensor([spectra.size(0)])

  proc run(nodes: seq[schema.Node]) =
    ## Run steps in order, and those of branch that condition picks.
    for node in nodes:
      if node.op_type == "Constant":
        arrays[node.output[0]] = node.attribute[0].t.toTensor
        continue
      if node.op_type == "If":
        doAssert node.input[0] notin reached, "Size alone should pick branch."
        let
          name = if arrays[node.input[0]].toWholes[0] == 1: "then_branch" else: "else_branch"
          branch = node.attribute.filterIt(it.name == name)[0].g.read(schema.Graph)
        run(branch.node)
        for i, output in node.output:
          let step = Step(
            operation: Operation.Identity, inputs: @[branch.output[i].name], output: output
          )
          arrays[output] = arrays[step.inputs[0]]
          if step.inputs[0] in reached:
            steps.add step
            reached.incl output
        continue
      let step = node.toStep
      arrays[step.output] = step.apply(step.inputs.mapIt(arrays.getOrDefault(it)))
      if step.operation != Operation.Shape and step.inputs.anyIt(it in reached):
        steps.add step
        reached.incl step.output

  trackSlopes(false)
  run(network.file.graph.node)
  trackSlopes(true)

  # Keep arrays that those steps read and no step of theirs makes.
  for i, step in steps:
    for name in step.inputs:
      result.last[name] = i
      if name.len > 0 and name notin reached: result.held[name] = arrays[name]
  result.steps = steps


proc run*(network: var Network, spectra: Tensor): Tensor =
  ## Give logarithm of chance of each symbol, by speech, frame and symbol.
  ##   Spectra stand by speech, step and band, and speeches are of one length.
  let key = [spectra.size(0), spectra.size(1)]
  if key notin network.plans: network.plans[key] = network.plan(spectra)
  template plan: untyped = network.plans[key]
    ## Alias plan, since `let` would copy its tables.
  var arrays = {NAME_INPUT: spectra}.toTable
  for weight in network.weights: arrays[weight.name] = weight.numbers
  for i, step in plan.steps:
    arrays[step.output] = step.apply(
      step.inputs.mapIt(if it in arrays: arrays[it] else: plan.held.getOrDefault(it)))
    for name in step.inputs:
      if plan.last[name] == i: arrays.del name
  arrays[NAME_OUTPUT]


proc write*(network: Network, path: string) =
  ## Write file of network with weights as they are now, each in width that file gave it.
  ##   Last file stands until new one is whole, so stopped course keeps it.
  var file = network.file
  let numbers = network.weights.mapIt((it.name, it.numbers)).toTable
  for tensor in file.graph.initializer.mitems:
    if tensor.name notin numbers: continue
    tensor.raw_data =
      numbers[tensor.name].toOpenArray.toBytes(is_half = tensor.data_type == KIND_HALF)
  let part = path & ".part"
  writeFile(part, Protobuf.encode(file))
  moveFile(part, path)
