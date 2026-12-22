## Run published model that gives chance of each phonetic symbol over time.
##   Model is ZIPA small, network that hears sounds of any language and knows no word.
##     Architect ruled that published model hears first (#919D1).
##     Cost: nothing here explains its weights, against II.8.
##     Every other module takes `Shares`, so own model can stand in for it later.
##   ONNX Runtime runs it: C library, loaded when recogniser opens, so nothing links against it.
##     So library builds and suites run where neither library nor model is.
##   Library gives table of functions, and `Slot` names place of each one used here.
##     Places are those of `onnxruntime_c_api.h`, release 1.32.0, read by script on 2026-12-22.
##     Table only grows at its end, so later release keeps them.
##     Rejected: header itself through `importc`, since each build would then need it.
##     Cost: no compiler checks type of call, and no suite runs real model yet (#1588).
##       They were run by hand alone, on 17 recordings, on 2026-12-22.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[dynlib, math, strutils]

import ./[phones, spectra]


const  #  Fix numbers that library and model agree on.
  VERSION_TABLE = 32  ## Fix version of table asked for, i.e. that of release 1.32.
  SEVERITY_ERROR = 3  ## Fix least severity that library logs, since model warns of its own form.
  KIND_FLOAT = 1  ## Name kind of tensor of `float32`.
  KIND_INTEGER = 7  ## Name kind of tensor of `int64`.
  STEPS_HEARD* = 9  ## Fix steps of spectrum that model needs for one frame; for `listening.nim`.
  THREADS* = 2  ## Fix threads that model runs on, unless caller gives other count.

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

  Table = ptr UncheckedArray[pointer]  ## Define table of functions that library gives.

  Base = object  ## Define what library exports: way to its table, and its version.
    get_table: proc (version: uint32): Table {.cdecl.}
    get_version: proc (): cstring {.cdecl.}

  Release = proc (thing: pointer) {.cdecl, raises: [].}
    ## Define function that frees one thing of library.

  Recogniser* = object  ## Define open model with its library, closed when it leaves scope.
    library: LibHandle
    table: Table
    environment, options, session, memory: pointer
    phones: seq[Phone]  ## Give what each symbol of model says, in order of its output.


proc `=copy`*(target: var Recogniser, source: Recogniser) {.error:
  "Pass recogniser itself, since each copy would free same model."
.}


proc `=destroy`*(recogniser: Recogniser) =
  ## Free model before library that made it.
  for (slot, thing) in {
    ReleaseMemoryInfo: recogniser.memory,
    ReleaseSession: recogniser.session,
    ReleaseSessionOptions: recogniser.options,
    ReleaseEnv: recogniser.environment,
  }:
    if thing != nil: cast[Release](recogniser.table[slot.ord])(thing)
  `=destroy`(recogniser.phones)
  if recogniser.library != nil: recogniser.library.unloadLib


proc confirm(table: Table, status: pointer) =
  ## Raise `OSError` with message of library where call failed.
  if status == nil: return
  let message = $cast[proc (status: pointer): cstring {.cdecl.}](
    table[GetErrorMessage.ord])(status)
  cast[Release](table[ReleaseStatus.ord])(status)
  raise newException(OSError, "ONNX Runtime should run model; got `" & message & "`.")


proc initRecogniser*(
  path_library, path_model, path_symbols: string; threads = THREADS
): Recogniser =
  ## Open library, model and list of its symbols; raise `OSError` where one is not as expected.
  ##   List holds one symbol to line, then its place in output; `IOError` where it cannot be read.

  # Read symbols, whose order is order of output.
  for line in path_symbols.lines:
    let parts = line.rsplit(' ', maxsplit = 1)
    if parts.len != 2 or parts[1] != $result.phones.len:
      raise newException(OSError, "Symbol should stand at line of its place; got `" & line & "`.")
    result.phones.add parts[0].toPhone
  if result.phones.len == 0:
    raise newException(OSError, "List should hold symbols; got none from `" & path_symbols & "`.")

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


proc hear*(recogniser: Recogniser, spectrum: Spectrum): seq[Shares] =
  ## Give chance of each reading in each frame of 20 ms; none for less than `STEPS_HEARD`.
  ##   Raise `OSError` where model fails, or gives shares of other symbols than its list holds.
  if spectrum.steps < STEPS_HEARD: return
  let table = recogniser.table
  var
    count = int64(spectrum.steps)
    shape_values = [1'i64, count, BANDS]
    shape_count = [1'i64]
    tensors: array[4, pointer]  # Two inputs, then two outputs.
    shape: pointer

  # Hand both inputs to model without copy, since it only reads them.
  let create_tensor = cast[proc (memory, data: pointer; size: csize_t; shape: ptr int64;
      dimensions: csize_t; kind: cint; made: ptr pointer): pointer {.cdecl.}](
    table[CreateTensorWithDataAsOrtValue.ord])
  defer:
    for value in tensors:
      if value != nil: cast[Release](table[ReleaseValue.ord])(value)
    if shape != nil: cast[Release](table[ReleaseTensorTypeAndShapeInfo.ord])(shape)
  table.confirm create_tensor(recogniser.memory, addr spectrum.values[0],
    csize_t(4 * spectrum.values.len), addr shape_values[0], 3, KIND_FLOAT, addr tensors[0])
  table.confirm create_tensor(recogniser.memory, addr count, 8, addr shape_count[0], 1,
    KIND_INTEGER, addr tensors[1])

  # Run model, then read size of what it gave.
  let
    names_input = [cstring("x"), "x_lens"]
    names_output = [cstring("log_probs"), "log_probs_len"]
  table.confirm cast[proc (session, options: pointer; names_input: ptr cstring;
      inputs: ptr pointer; count_input: csize_t; names_output: ptr cstring;
      count_output: csize_t; outputs: ptr pointer): pointer {.cdecl.}](
    table[Run.ord])(recogniser.session, nil, addr names_input[0], addr tensors[0], 2,
      addr names_output[0], 2, addr tensors[2])
  var
    sizes: array[3, int64]
    data: ptr UncheckedArray[float32]
  table.confirm cast[proc (value: pointer, made: ptr pointer): pointer {.cdecl.}](
    table[GetTensorTypeAndShape.ord])(tensors[2], addr shape)
  table.confirm cast[proc (shape: pointer, sizes: ptr int64, count: csize_t): pointer {.cdecl.}](
    table[GetDimensions.ord])(shape, addr sizes[0], 3)
  if sizes[2] != recogniser.phones.len:
    raise newException(OSError, "Model should give share for each of `" & $recogniser.phones.len &
      "` symbols; got `" & $sizes[2] & "`.")
  table.confirm cast[proc (value: pointer, data: ptr ptr UncheckedArray[float32]): pointer {.
      cdecl.}](table[GetTensorMutableData.ord])(tensors[2], addr data)

  # Sum shares of symbols that say one thing.
  result = newSeq[Shares](sizes[1])
  for frame in 0..<result.len:
    for i, phone in recogniser.phones:
      result[frame].add(phone, exp(data[frame*recogniser.phones.len+i]))
