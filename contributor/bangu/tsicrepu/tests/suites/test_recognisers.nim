## Hold that recogniser which cannot open says why, on machine with neither library nor model.
##   Real model hears recorded speech in `tests/measured/hear_recordings.nim`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, tempfiles, unittest]

import ../../src/tsicrepu


proc symbolsWritten(content: string): string =
  ## Write list of symbols, and give its path; caller removes it.
  let (file, path) = createTempFile("tsicrepu_", ".txt")
  file.write content
  file.close
  path



suite "Internal: Recogniser":
  test "File that is no ONNX Runtime is refused by its name":
    let path_symbols = symbolsWritten("<blk> 0\na 1\n")
    defer: removeFile(path_symbols)
    for (path, expected) in {
      "no_such_library.so": "should load from `no_such_library.so`",
      "libm.so.6": "should be ONNX Runtime; got `libm.so.6`",
    }:
      try:
        discard initRecogniser(path, "no_model.onnx", path_symbols)
        fail()
      except OSError as error: check expected in error.msg


  test "List that holds no symbols in order of their places is refused":
    for content in ["", "a", "a 1\n", "<blk> 0\na 0\n"]:
      let path_symbols = symbolsWritten(content)
      defer: removeFile(path_symbols)
      try:
        discard initRecogniser("no_such_library.so", "no_model.onnx", path_symbols)
        fail()
      except OSError as error: check "ymbol" in error.msg
    expect IOError:
      discard initRecogniser("no_such_library.so", "no_model.onnx", "no_symbols.txt")


  test "Recording too short for one frame of model gives none":
    for count in [0, 80, STEP, WINDOW, 1_000]:
      let spectrum = Wave(samples: newSeq[float32](count)).toSpectrum
      check Recogniser().hear(spectrum).len == 0  # Asks nothing of model, which is not open.


  test "Real model hears recorded speech":
    # Skipped: runner does not run verb `measure` until #1588 (`PROVENANCE.md`, Tests).
    skip()
