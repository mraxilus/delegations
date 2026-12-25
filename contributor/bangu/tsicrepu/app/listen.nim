## Listen to one recorded WAV file, and print its syllables in NIF of parser.
##   Text of same syllables goes to error stream, so NIF alone fills output.
##   `nim r tools/build.nim listen <file>` fetches model and runs this, in release mode.
##     Reason: spectrum of 61 s took 0.14 s so (1 thread, 2026-12-24).
##       Model took 2.8 s for it (2 threads, 2026-12-22).
##   Exit: 0 done, 1 file or model would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/os

import ../src/tsicrepu


proc main(): int =
  ## Print leaves of file that last argument names.
  ##   Others name library, model and list of its symbols.
  if paramCount() != 4:
    stderr.writeLine "Usage: listen <library> <model> <symbols> <file.wav>"
    return 2
  try:
    let recogniser = initRecogniser(paramStr(1), paramStr(2), paramStr(3))
    proc hear(spectrum: Spectrum): seq[Shares] = recogniser.hear(spectrum)
      ## Give chances of one window through model.
    let
      wave = readFile(paramStr(4)).toWave
      leaves = wave.toSpectrum.hearWhole(hear).toHeards(wave).toLeaves
    stderr.writeLine leaves.toText
    stdout.write leaves.toNif
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1


when isMainModule:
  quit main()
