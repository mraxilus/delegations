## Hold that recogniser which cannot open says why, on machine with neither library nor model.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[strutils, unittest]

import ../../src/tsicrepu



suite "Internal: Recogniser":
  test "File that is no ONNX Runtime is refused by its name":
    for (path, expected) in {
      "no_such_library.so": "should load from `no_such_library.so`",
      "libm.so.6": "should be ONNX Runtime; got `libm.so.6`",
    }:
      try:
        discard initRecogniser(path, "no_model.onnx", "no_symbols.txt")
        fail()
      except OSError as error: check expected in error.msg


  test "Recording too short for one frame of model gives none":
    for count in [0, 80, STEP, WINDOW, 1_000]:
      let spectrum = Wave(samples: newSeq[float32](count)).toSpectrum
      check Recogniser().hear(spectrum).len == 0  # Asks nothing of model, which is not open.


  test "Real model hears recorded speech":
    # Skipped: model has 131 MB, and only `drive` fetches files (`PROVENANCE.md`, Open questions).
    skip()
