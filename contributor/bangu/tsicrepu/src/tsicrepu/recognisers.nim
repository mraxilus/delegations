## Run model that gives chance of each phonetic symbol over time.
##   Model is ZIPA small, network that hears sounds of any language and knows no word (#919D1).
##     Verb `teach` taught it lojban in short window (`app/teach.nim`), and form of its file stayed.
##     Cost: nothing here explains its weights, against II.8.
##     Every other module takes `Shares`, so other model can stand in for it.
##   ONNX Runtime runs it (`runtimes.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, strutils]

import ./[phones, runtimes, spectra]


const STEPS_HEARD* = 9
  ## Fix steps of spectrum that model needs for one frame; for `listening.nim`.

type  #  Define what hears.
  Recogniser* = object  ## Define open model with what its symbols say.
    model: Model
    phones: seq[Phone]  ## Give what each symbol of model says, in order of its output.


proc toPhones*(path_symbols: string): seq[Phone] =
  ## Read list of symbols of model as what each one says; raise `OSError` where it is none.
  ##   List holds one symbol to line, then its place in output; `IOError` where it cannot be read.
  for line in path_symbols.lines:
    let parts = line.rsplit(' ', maxsplit = 1)
    if parts.len != 2 or parts[1] != $result.len:
      raise newException(OSError, "Symbol should stand at line of its place; got `" & line & "`.")
    result.add parts[0].toPhone
  if result.len == 0:
    raise newException(OSError, "List should hold symbols; got none from `" & path_symbols & "`.")


proc initRecogniser*(
  path_library, path_model, path_symbols: string; threads = THREADS
): Recogniser =
  ## Open library, model and list of its symbols; raise `OSError` where one is not as expected.
  ##   Order of symbols is order of output.
  Recogniser(phones: path_symbols.toPhones, model: initModel(path_library, path_model, threads))


proc hear*(recogniser: Recogniser, spectrum: Spectrum): seq[Shares] =
  ## Give chance of each reading in each frame of 20 ms; none for less than `STEPS_HEARD`.
  ##   Raise `OSError` where model fails, or gives shares of other symbols than its list holds.
  if spectrum.steps < STEPS_HEARD: return
  let
    count = [int64(spectrum.steps)]
    scores = recogniser.model.run(
      [
        spectrum.values.toInput("x", [1, spectrum.steps, BANDS]),
        count.toInput("x_lens", [1]),
      ],
      "log_probs"
    )
  if scores.shape[2] != recogniser.phones.len:
    raise newException(OSError, "Model should give share for each of `" & $recogniser.phones.len &
      "` symbols; got `" & $scores.shape[2] & "`.")

  # Sum shares of symbols that say one thing.
  result = newSeq[Shares](scores.shape[1])
  for frame in 0..<result.len:
    for i, phone in recogniser.phones:
      result[frame].add(phone, exp(scores.values[frame*recogniser.phones.len+i]))
