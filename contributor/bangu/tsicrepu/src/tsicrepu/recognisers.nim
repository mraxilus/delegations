## Run model that gives chance of each phonetic symbol over time.
##   Model is ZIPA small, network that hears sounds of any language and knows no word (#919D1).
##     `teach` taught it lojban in short window (`app/teach.nim`), and form of its file stayed.
##     Cost: nothing here explains its weights, against II.8.
##     Every other module takes `Shares`, so other model can stand in for it.
##   Small part beside it reads stress from what its middle holds (`app/teaching/stresses.nim`).
##     Build script joins both into one file, so model here gives two outputs.
##   ONNX Runtime runs it, as library of machine (`runtimes.nim`) or on page (`runtimes_page.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, strutils]

import ./[phones, spectra]
when defined(js): import ./runtimes_page
else: import ./runtimes


const STEPS_HEARD* = 9
  ## Fix steps of spectrum that model needs for one frame; for `listening.nim`.

type  #  Define what hears.
  Recogniser* = object  ## Define open model with what its symbols say.
    model: Model
    phones: seq[Phone]  ## Give what each symbol of model says, in order of its output.


func toPhones*(symbols: string): seq[Phone] =
  ## Read list of symbols of model as what each one says; raise `OSError` where it is none.
  ##   List holds one symbol to line, then its place in output.
  for line in symbols.strip(leading = false).splitLines:
    let parts = line.rsplit(' ', maxsplit = 1)
    if parts.len != 2 or parts[1] != $result.len:
      raise newException(OSError, "Symbol should stand at line of its place; got `" & line & "`.")
    result.add parts[0].toPhone


func initRecogniser*(model: sink Model, symbols: string): Recogniser =
  ## Give open model list of its symbols, whose order is order of its output.
  Recogniser(phones: symbols.toPhones, model: model)


when not defined(js):
  proc initRecogniser*(
    path_library, path_model, path_symbols: string; threads = THREADS
  ): Recogniser =
    ## Open library, model and list of its symbols; raise `OSError` where one is not as expected.
    ##   Raise `IOError` where list cannot be read.
    let phones = path_symbols.readFile.toPhones
    Recogniser(phones: phones, model: initModel(path_library, path_model, threads))


func toShares*(scores: Output, phones: seq[Phone]): seq[Shares] =
  ## Add chances of symbols that say one thing, in each frame; for `app/stress.nim` too.
  ##   Raise `OSError` where model gives chances of other symbols than its list holds.
  if scores.shape[2] != phones.len:
    raise newException(OSError, "Model should give share for each of `" & $phones.len &
      "` symbols; got `" & $scores.shape[2] & "`.")
  result = newSeq[Shares](scores.shape[1])
  for frame in 0..<result.len:
    for i, phone in phones: result[frame].add(phone, exp(scores.values[frame*phones.len+i]))


proc hear*(recogniser: Recogniser, spectrum: Spectrum): seq[Shares] =
  ## Give chance of each reading and of stress in each frame of 20 ms; none below `STEPS_HEARD`.
  ##   Raise `OSError` where model fails, or gives no stress for some frame.
  if spectrum.steps < STEPS_HEARD: return
  let
    count = [int64(spectrum.steps)]
    outputs = recogniser.model.run(
      [
        spectrum.values.toInput("x", [1, spectrum.steps, BANDS]),
        count.toInput("x_lens", [1]),
      ],
      ["log_probs", "stress"]
    )
    stresses = outputs[1].values
  result = outputs[0].toShares(recogniser.phones)
  if stresses.len != result.len:
    raise newException(OSError, "Model should give stress for each of `" & $result.len &
      "` frames; got `" & $stresses.len & "`.")
  for frame, stress in stresses: result[frame].stress = stress
