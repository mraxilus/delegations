## Run model of any file through ONNX Runtime, C library that loads when model opens.
##   Nothing links against library, so suites build and run where neither it nor any model is.
##   Library gives table of functions, and `Slot` names place of each one used here.
##     Places are those of `onnxruntime_c_api.h`, release 1.32.0, read by script on 2026-12-22.
##     Table only grows at its end, so later release keeps them.
##     Rejected: header itself through `importc`, since each build would then need it.
##     Cost: no compiler checks type of call, so verb `drive` runs real model on 17 recordings.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[dynlib, sequtils]


const  #  Fix numbers that library agrees on.
  VERSION_TABLE = 32  ## Fix version of table asked for, i.e. that of release 1.32.
  SEVERITY_ERROR = 3  ## Fix least severity that library logs, since models warn of their own form.
  THREADS* = 2
    ## Fix threads that model runs on, unless caller gives other count.
    ##   Window of live speech takes 0.08 s of each 0.48 s with them, and rest of machine is free.

type  #  Define what crosses to library, and what holds it open.
  Slot = enum  ## Define place of each function in table of library.
    GetErrorMessage = 2
    CreateEnv = 3
    CreateSession = 7
    Run = 9
    CreateSessionOptions = 10
    SetIntraOpNumThreads = 24
    CreateTensorWithDataAsOrtValue = 49
    GetTensorMutableData = 51
    GetDimensionsCount = 61
    GetDimensions = 62
    GetTensorTypeAndShape = 65
    CreateCpuMemoryInfo = 69
    ReleaseEnv = 92
    ReleaseStatus = 93
    ReleaseMemoryInfo = 94
    ReleaseSession = 95
    ReleaseValue = 96
    ReleaseTensorTypeAndShapeInfo = 99
    ReleaseSessionOptions = 100

  Element {.pure.} = enum  ## Define kinds of number that models take, by their codes in library.
    Real = 1  ## Name floating number of 32 bits.
    Integer = 7  ## Name whole number of 64 bits.

  Table = ptr UncheckedArray[pointer]  ## Define table of functions that library gives.

  Base = object  ## Define what library exports: way to its table, and its version.
    get_table: proc (version: uint32): Table {.cdecl.}
    get_version: proc (): cstring {.cdecl.}

  Release = proc (thing: pointer) {.cdecl, raises: [].}
    ## Define function that frees one thing of library.

  Input* = object  ## Define one array on its way to model, which reads it while one run lasts.
    name: string
    shape: seq[int64]
    element: Element
    first: pointer
    bytes: int

  Output* = object  ## Define one array that model gave.
    values*: seq[float32]
    shape*: seq[int]

  Model* = object  ## Define open model with its library, closed when it leaves scope.
    library: LibHandle
    table: Table
    environment, options, session, memory: pointer


proc `=copy`*(target: var Model, source: Model) {.error:
  "Pass model itself, since each copy would free same one."
.}


proc `=destroy`*(model: Model) =
  ## Free model before library that made it.
  for (slot, thing) in {
    ReleaseMemoryInfo: model.memory,
    ReleaseSession: model.session,
    ReleaseSessionOptions: model.options,
    ReleaseEnv: model.environment,
  }:
    if thing != nil: cast[Release](model.table[slot.ord])(thing)
  if model.library != nil: model.library.unloadLib


proc confirm(table: Table, status: pointer) =
  ## Raise `OSError` with message of library where call failed.
  if status == nil: return
  let message = $cast[proc (status: pointer): cstring {.cdecl.}](
    table[GetErrorMessage.ord])(status)
  cast[Release](table[ReleaseStatus.ord])(status)
  raise newException(OSError, "ONNX Runtime should run model; got `" & message & "`.")


proc initModel*(path_library, path_model: string, threads = THREADS): Model =
  ## Open library and model; raise `OSError` where one is not as expected.

  # Open library, and take its table of functions.
  result.library = path_library.loadLib
  if result.library == nil:
    raise newException(OSError, "ONNX Runtime should load from `" & path_library & "`.")
  let get_base = cast[proc (): ptr Base {.cdecl.}](result.library.symAddr("OrtGetApiBase"))
  if get_base == nil:
    raise newException(OSError, "Library should be ONNX Runtime; got `" & path_library & "`.")
  result.table = get_base().get_table(VERSION_TABLE)
  if result.table == nil:
    raise newException(OSError, "ONNX Runtime should be release 1.32 or later; got `" &
      $get_base().get_version() & "`.")

  # Open model on few threads.
  let table = result.table
  table.confirm cast[proc (level: cint, name: cstring, made: ptr pointer): pointer {.cdecl.}](
    table[CreateEnv.ord])(SEVERITY_ERROR, "tsicrepu", addr result.environment)
  table.confirm cast[proc (made: ptr pointer): pointer {.cdecl.}](
    table[CreateSessionOptions.ord])(addr result.options)
  table.confirm cast[proc (options: pointer, count: cint): pointer {.cdecl.}](
    table[SetIntraOpNumThreads.ord])(result.options, cint(threads))
  table.confirm cast[proc (environment: pointer, path: cstring, options: pointer,
      made: ptr pointer): pointer {.cdecl.}](
    table[CreateSession.ord])(
      result.environment, cstring(path_model), result.options, addr result.session)
  table.confirm cast[proc (allocator, kind: cint; made: ptr pointer): pointer {.cdecl.}](
    table[CreateCpuMemoryInfo.ord])(0, 0, addr result.memory)


func toInput*[T: float32 | int64](
  values: openArray[T], name: string, shape: openArray[int]
): Input =
  ## Name array for model, which reads it where it stands, so caller keeps it until run ends.
  doAssert values.len > 0, "Model should get numbers; got none for `" & name & "`."
  Input(
    name: name,
    shape: shape.mapIt(int64(it)),
    element: when T is float32: Element.Real else: Element.Integer,
    first: addr values[0],
    bytes: values.len * sizeof(T)
  )


proc read(table: Table, tensor: pointer): Output =
  ## Copy array that model gave, with its shape.
  var
    shape: pointer
    count: csize_t
    data: ptr UncheckedArray[float32]
  defer:
    if shape != nil: cast[Release](table[ReleaseTensorTypeAndShapeInfo.ord])(shape)
  table.confirm cast[proc (value: pointer, made: ptr pointer): pointer {.cdecl.}](
    table[GetTensorTypeAndShape.ord])(tensor, addr shape)
  table.confirm cast[proc (shape: pointer, count: ptr csize_t): pointer {.cdecl.}](
    table[GetDimensionsCount.ord])(shape, addr count)
  var sizes = newSeq[int64](int(count))
  table.confirm cast[proc (shape: pointer, sizes: ptr int64, count: csize_t): pointer {.cdecl.}](
    table[GetDimensions.ord])(shape, addr sizes[0], count)
  table.confirm cast[proc (value: pointer, data: ptr ptr UncheckedArray[float32]): pointer {.
      cdecl.}](table[GetTensorMutableData.ord])(tensor, addr data)
  result.shape = sizes.mapIt(int(it))
  result.values = @(data.toOpenArray(0, result.shape.foldl(a * b, 1) - 1))


proc run*(model: Model, inputs: openArray[Input], names: openArray[string]): seq[Output] =
  ## Give each named output of model, whose numbers are floating; raise `OSError` where it fails.
  let table = model.table
  var tensors, made: seq[pointer]
  defer:
    for value in tensors & made:
      if value != nil: cast[Release](table[ReleaseValue.ord])(value)
  tensors = newSeq[pointer](inputs.len)
  made = newSeq[pointer](names.len)

  # Hand each input to model without copy, since it only reads them.
  for i, input in inputs:
    table.confirm cast[proc (memory, data: pointer; size: csize_t; shape: ptr int64;
        dimensions: csize_t; kind: cint; made: ptr pointer): pointer {.cdecl.}](
      table[CreateTensorWithDataAsOrtValue.ord])(
        model.memory, input.first, csize_t(input.bytes), addr input.shape[0],
        csize_t(input.shape.len), cint(input.element.ord), addr tensors[i])

  # Run model, then read what it gave.
  let
    names_input = inputs.mapIt(cstring(it.name))
    names_output = names.mapIt(cstring(it))
  table.confirm cast[proc (session, options: pointer; names_input: ptr cstring;
      inputs: ptr pointer; count_input: csize_t; names_output: ptr cstring;
      count_output: csize_t; outputs: ptr pointer): pointer {.cdecl.}](
    table[Run.ord])(model.session, nil, addr names_input[0], addr tensors[0],
      csize_t(inputs.len), addr names_output[0], csize_t(names.len), addr made[0])
  for tensor in made: result.add table.read(tensor)
