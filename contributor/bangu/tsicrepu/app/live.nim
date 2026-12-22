## Listen to speech while its audio arrives on input, and print each syllable as it settles.
##   Input is `RATE` samples each second, one channel, each of 16 bits, lowest byte first.
##   NIF of parser goes to output, one leaf to line, and text of same leaves to error stream.
##   `nim r tools/build.nim live` fetches model, and gives audio of microphone.
##   Interrupt from keyboard also stops what gives audio, so listener ends as input does.
##   Exit: 0 done, 1 model would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/os

import ../src/tsicrepu


proc print(leaves: openArray[Leaf], at: var int) =
  ## Print leaves at once, and count bytes of their text in `at`.
  if leaves.len == 0: return
  let text = leaves.toText(at)
  at += text.len
  stderr.write text
  stderr.flushFile
  for leaf in leaves: stdout.write leaf.toNif
  stdout.flushFile


proc main(): int =
  ## Print leaves of input until it ends.
  ##   Arguments name library, model and list of its symbols.
  if paramCount() != 3:
    stderr.writeLine "Usage: live <library> <model> <symbols> < <samples>"
    return 2
  setControlCHook(proc () {.noconv.} = discard)
  try:
    let recogniser = initRecogniser(paramStr(1), paramStr(2), paramStr(3))
    proc hear(spectrum: Spectrum): seq[Shares] = recogniser.hear(spectrum)
      ## Give chances of one window through model.
    var
      listener = Listener()
      bytes: array[2*STEPS_FRAME*STEP, char]  # One frame of 20 ms, so little waits here.
      at = 0
    stdout.write HEADER
    while true:
      let count = stdin.readChars(bytes)
      listener.listen(bytes.toOpenArray(0, count - 1).toSamples, hear).print(at)
      if count < bytes.len: break
    listener.finish(hear).print(at)
    stderr.writeLine ""
  except IOError, OSError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1


when isMainModule:
  quit main()
