## Run model of any file through ONNX Runtime on page, as WebAssembly that worker loads.
##   Twin of `runtimes.nim`, whose names it keeps, so `recognisers.nim` takes either (II.9).
##     Copies nothing but those names, since memory of WebAssembly stands apart from that of Nim.
##   Library is WebAssembly of package `onnxruntime-web`, which `webassembly.nim` opens.
##     Rest of package is script that checks and converts arrays, and nothing here needs it.
##     Cost: calls are those that package makes for itself, so new release can change them.
##       No compiler checks them either, so subcommand `drive` hears recordings through them.
##   Each call returns once its work is done, so worker waits, and page that shows it never does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi, sequtils]

import ./webassembly


type  #  Define what crosses to library, and what holds it open.
  Element {.pure.} = enum  ## Define kinds of number that models take, by their codes in library.
    Real = 1  ## Name floating number of 32 bits.
    Integer = 7  ## Name whole number of 64 bits.

  PartModel* = object  ## Define one part of model, since host of page bounds size of each file.
    address*: cstring
    skip*: int  ## Count bytes of file before those of model.
    bytes*: int

  Input* = object  ## Define one array on its way to model.
    name: string
    shape: seq[int]
    element: Element
    numbers: JsObject  ## Hold typed array of numbers.

  Output* = object  ## Define one array that model gave.
    values*: seq[float32]
    shape*: seq[int]

  Model* = object  ## Define open model with its library, held until worker ends.
    library: JsObject
    session: int

const WORD = 4  ## Fix bytes of address and of whole number in memory of library.



#[ Memory of library ]#

proc allocate(library: JsObject, bytes: int): int {.importjs: "#._malloc(#)".}
  ## Take bytes of memory of library, and give their address.
proc release(library: JsObject, address: int) {.importjs: "#._free(#)".}
  ## Give memory back.
proc allocateText(library: JsObject, text: cstring): int {.importjs: """((library, text) => {
  const bytes = new TextEncoder().encode(text + '\0'), address = library._malloc(bytes.length);
  library.HEAPU8.set(bytes, address);
  return address;
})(#, #)""".}
  ## Write text into memory of library, and give its address.
proc write(library, numbers: JsObject; address: int) {.importjs:
  "#.HEAPU8.set((n => new Uint8Array(n.buffer, n.byteOffset, n.byteLength))(#), #)".}
  ## Copy bytes of typed array into memory of library.
proc writeWords(library: JsObject, words: seq[int], address: int) {.importjs:
  "#.HEAPU32.set(#, # >> 2)".}
  ## Write whole numbers or addresses into memory of library.
proc readWords(library: JsObject, address, count: int): seq[int] {.importjs:
  "Array.from(((library, at, count) => library.HEAPU32.subarray(at, at + count))(#, # >> 2, #))".}
  ## Read whole numbers or addresses from memory of library.
proc readReals(library: JsObject, address, count: int): seq[float32] {.importjs:
  "new Float32Array(#.HEAPU8.buffer, #, #).slice()".}
  ## Copy floating numbers out of memory of library, since next call can move it.



#[ Calls of library ]#

proc callInit(library: JsObject): int {.importjs: "#._OrtInit(1, 3)".}
  ## Start library on one thread, which logs errors alone, since models warn of their own form.
proc callOptions(library: JsObject): int {.importjs:
  "#._OrtCreateSessionOptions(99, true, true, 0, false, 0, 0, 3, 0, 0)".}
  ## Make options of model: each rewrite that makes it faster, and errors alone in log.
proc callSession(library: JsObject; address, bytes, options: int): int {.importjs:
  "#._OrtCreateSession(#, #, #)".}
  ## Open model that stands in memory.
proc callTensor(library: JsObject; element, address, bytes, shape, dimensions: int): int {.
  importjs: "#._OrtCreateTensor(#, #, #, #, #, 1)".}
  ## Name array that stands in memory.
proc callRun(
  library: JsObject; session, names, inputs, count, names_output, count_output, outputs: int
): int {.importjs: "#._OrtRun(#, #, #, #, #, #, #, 0)".}
  ## Run model.
proc callData(library: JsObject; tensor, element, address, shape, dimensions: int): int {.
  importjs: "#._OrtGetTensorData(#, #, #, #, #)".}
  ## Give where numbers and shape of array stand.
proc callFree(library: JsObject, address: int): int {.importjs: "#._OrtFree(#)".}
  ## Free what library took for caller, as shape of array.
proc callRelease(library: JsObject, tensor: int) {.importjs: "#._OrtReleaseTensor(#)".}
  ## Free array that library made or named.
proc callError(library: JsObject): cstring {.importjs: """(library => {
  const place = library._malloc(8);
  library._OrtGetLastError(place, place + 4);
  const first = library.HEAPU32[place + 4 >> 2], after = library.HEAPU8.indexOf(0, first);
  return new TextDecoder().decode(library.HEAPU8.slice(first, after));
})(#)""".}
  ## Give message of last call that failed.


proc confirm(library: JsObject, is_done: bool) =
  ## Raise `OSError` with message of library where call failed.
  if not is_done:
    raise newException(OSError, "ONNX Runtime should run model; got `" & $library.callError & "`.")



#[ Model ]#

proc loadPart(
  library: JsObject; address: cstring; skip, place, bytes: int; report: proc (bytes: int)
): Future[void] {.importjs: """(async (library, address, skip, place, bytes, report) => {
  const answer = await fetch(address);
  if (!answer.ok) throw new Error(
    'Part of model should load from `' + address + '`; got status `' + answer.status + '`.');
  let count = -skip;
  for (const reader = answer.body.getReader(); ;) {
    const {done, value} = await reader.read();
    if (done) break;
    const held = value.subarray(Math.max(0, -count));
    if (count + value.length <= bytes) library.HEAPU8.set(held, place + Math.max(0, count));
    count += value.length;
    report(held.length);
  }
  if (count !== bytes) throw new Error(
    'Part of model should hold `' + bytes + '` bytes; got `' + count + '`.');
})(#, #, #, #, #, #)""".}
  ## Load part of model straight into memory of library, and report bytes as they come.


proc initModel*(
  library: cstring, parts: seq[PartModel], report: proc (bytes: int)
): Future[Model] {.async.} =
  ## Open library and model from addresses; raise where one is not as expected.
  let loaded = await openLibrary(library)
  report loaded.bytes.to(int)
  loaded.confirm loaded.callInit == 0
  let options = loaded.callOptions
  loaded.confirm options != 0

  # Bring parts together in memory of library, which then reads model from there.
  let
    bytes = parts.foldl(a + b.bytes, 0)
    address = loaded.allocate(bytes)
  var place = address
  for part in parts:
    await loaded.loadPart(part.address, part.skip, place, part.bytes, report)
    place += part.bytes
  let session = loaded.callSession(address, bytes, options)
  loaded.confirm session != 0
  loaded.release address  # Library copied what it keeps.
  return Model(library: loaded, session: session)


proc toReals(values: openArray[float32]): JsObject {.importjs: "Float32Array.from(#)".}
  ## Convert numbers to typed array.
proc toIntegers(values: openArray[int64]): JsObject {.importjs: "BigInt64Array.from(#, BigInt)".}
  ## Convert whole numbers of 64 bits to typed array.
proc countBytes(numbers: JsObject): int {.importjs: "#.byteLength".}
  ## Count bytes of typed array.


func toInput*[T: float32 | int64](
  values: openArray[T], name: string, shape: openArray[int]
): Input =
  ## Name array for model.
  doAssert values.len > 0, "Model should get numbers; got none for `" & name & "`."
  {.cast(noSideEffect).}:  # Typed array is copy, and nothing else sees it.
    Input(
      name: name,
      shape: @shape,
      element: when T is float32: Element.Real else: Element.Integer,
      numbers: when T is float32: values.toReals else: values.toIntegers
    )


proc read(library: JsObject; tensor, facts: int): Output =
  ## Copy array that model gave, with its shape; library writes its four facts at `facts`.
  library.confirm library.callData(
    tensor, facts, facts + WORD, facts + 2 * WORD, facts + 3 * WORD
  ) == 0
  let found = library.readWords(facts, 4)
  result.shape = library.readWords(found[2], found[3])
  library.confirm library.callFree(found[2]) == 0
  result.values = library.readReals(found[1], result.shape.foldl(a * b, 1))


proc run*(model: Model, inputs: openArray[Input], names: openArray[string]): seq[Output] =
  ## Give each named output of model, whose numbers are floating; raise `OSError` where it fails.
  let library = model.library
  var addresses, tensors, names_input, names_output: seq[int]
  defer:
    for tensor in tensors: library.callRelease(tensor)
    for address in addresses & names_input & names_output: library.release(address)

  # Copy each input into memory of library, and name it there.
  for input in inputs:
    let
      bytes = input.numbers.countBytes
      address = library.allocate(bytes)
      shape = library.allocate(input.shape.len * WORD)
    addresses.add [address, shape]
    names_input.add library.allocateText(cstring(input.name))
    library.write(input.numbers, address)
    library.writeWords(input.shape, shape)
    let tensor = library.callTensor(input.element.ord, address, bytes, shape, input.shape.len)
    library.confirm tensor != 0
    tensors.add tensor

  # Run model; `table` holds names and inputs, names and places of outputs, then facts of one.
  for name in names: names_output.add library.allocateText(cstring(name))
  let
    (count, count_output) = (inputs.len, names.len)
    table = library.allocate((2 * count + 2 * count_output + 4) * WORD)
    place_names = table + 2 * count * WORD
    place_outputs = place_names + count_output * WORD
    facts = place_outputs + count_output * WORD
  addresses.add table
  library.writeWords(
    names_input & tensors & names_output & newSeqWith(count_output, 0), table)
  library.confirm library.callRun(
    model.session, table, table + count * WORD, count, place_names, count_output, place_outputs
  ) == 0
  let made = library.readWords(place_outputs, count_output)
  tensors.add made
  for tensor in made: result.add library.read(tensor, facts)
