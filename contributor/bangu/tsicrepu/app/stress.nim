## Fit part of model that tells stress to voices whose stress is known (`tools/speech.nim`).
##   `nim r tools/build.nim stress` prepares voices, then runs this in release mode.
##   It prints how well part tells stress of voices that taught nothing, beside where it is said.
##     Words that take stress on any vowel show whether part hears it, or knows place in word.
##   File holds part alone, in binary form of ONNX, and build script turns it into text.
##   Exit: 0 done, 1 file or model would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, os, sequtils, strformat]

import protobuf_serialization

import ../src/tsicrepu
import ../src/tsicrepu/[recognisers, runtimes]
import ./saves
import ./teaching/[corpora, stresses]


const  #  Fix how speech is heard, and which chances are printed.
  THREADS_STRESS = 4  ## Fix threads of model, as `THREADS_PREPARE` of `prepare.nim`.
  CHANCES_PRINTED = [0.5, 0.6, 0.7]
    ## List chances from which vowel counts as stressed: `STRESS_CLEAR`, and one on each side of it.


proc hearVowels(model: Model; phones: seq[Phone]; path: string): seq[Vowel] =
  ## Give vowels of each speech in file.
  for speech in path.readSpeeches:
    let
      spectrum = Wave(samples: speech.cut(0, speech.samples.len div 2)).toSpectrum
      count = [int64(spectrum.steps)]
      outputs = model.run(
        [
          spectrum.values.toInput("x", [1, spectrum.steps, BANDS]),
          count.toInput("x_lens", [1]),
        ],
        ["log_probs", NAME_LAYER]
      )
    result.add outputs[0].toShares(phones).toVowels(
      outputs[1].values, speech.sounds.mapIt(int(it)), speech.stresses.mapIt(it == 1))


proc main(): int =
  ## Fit part to vowels of taught voices, print how well it does on held ones, and write it.
  if paramCount() != 5:
    stderr.writeLine "Usage: stress <library> <model> <symbols> <folder> <file>"
    return 2
  let
    (folder, path) = (paramStr(4), paramStr(5))
    path_open = folder / ("open-" & $getCurrentProcessId() & ".onnx")
  try:
    # Open model with its layer as output, from file beside prepared voices.
    defer: removeFile(path_open)
    copyFile(paramStr(2), path_open)
    let file = open(path_open, fmAppend)
    file.write cast[string](Protobuf.encode(partLayer()))
    file.close
    let
      model = initModel(paramStr(1), path_open, THREADS_STRESS)
      phones = paramStr(3).readFile.toPhones
    var vowels: seq[Vowel]
    for one in toSeq(walkFiles(folder / "taught" / "*.binpb")).sorted:
      vowels.add model.hearVowels(phones, one)
    let
      held = model.hearVowels(phones, folder / "held.binpb")
      curve = vowels.fit
    echo &"{vowels.len} vowels teach, and {held.len} other ones test."
    for least in CHANCES_PRINTED:
      var counts, found: array[bool, int]
      for vowel in held:
        inc counts[vowel.is_stressed]
        found[vowel.is_stressed] += ord(curve.chance(vowel) >= least)
      echo &"From {least} on: {found[true]} of {counts[true]} stressed vowels, and ",
        &"{found[false]} of {counts[false]} others."
    path.save Protobuf.encode(curve.toPart)
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1
  0


when isMainModule:
  quit main()
