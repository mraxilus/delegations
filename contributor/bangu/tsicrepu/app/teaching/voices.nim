## Say sentences with synthetic voices of Kokoro, so that sounds of each recording are known.
##   Kokoro is model under Apache 2.0, and Architect ruled that its speech may teach (#919D12).
##   It takes symbols by number, style of one voice, and speed.
##     Style of voice stands in file, one row for each count of symbols.
##   Two voices blend into one that nobody else has, so few files give many speakers.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, tables, unicode]

import ../../src/tsicrepu
import ../../src/tsicrepu/runtimes


const  #  Fix what model takes.
  RATE_VOICE = 24_000  ## Fix samples each second that model gives.
  WIDTH_STYLE = 256  ## Fix numbers of one row of style.
  CHANCE_BLEND = 0.5  ## Fix how often two voices blend; guess, so real voices come as often.
  SHARE_BLEND = 0.3..0.7  ## Bound share of first voice in blend, so blend is no copy of either.
  SPEED = 0.75..1.3
    ## Bound speed, whose usual one is 1; guess at slow learner and quick speaker.
  NUMBERS = {
    ",": 3, ".": 4, " ": 16, "a": 43, "b": 44, "d": 46, "e": 47, "f": 48, "h": 50, "i": 51,
    "j": 52, "k": 53, "l": 54, "m": 55, "n": 56, "o": 57, "p": 58, "r": 60, "s": 61, "t": 62,
    "u": 63, "v": 64, "w": 65, "x": 66, "z": 68, "ɑ": 69, "ɔ": 76, "ə": 83, "ɛ": 86, "ɡ": 92,
    "ɪ": 102, "ŋ": 112, "ɹ": 123, "ɾ": 125, "ʁ": 128, "ʂ": 130, "ʃ": 131, "ʊ": 135, "ʒ": 147,
    "ˈ": 156,
  }.toTable
    ## Give number of each symbol, as `config.json` of Kokoro 82M does.

type  #  Define voices.
  Style* = seq[float32]  ## Define style of one voice, one row after other.


proc toStyle*(path: string): Style =
  ## Read style of voice from its file.
  let bytes = readFile(path)
  result = newSeq[float32](bytes.len div sizeof(float32))
  if result.len > 0: copyMem(addr result[0], addr bytes[0], result.len * sizeof(float32))
  if result.len == 0 or result.len mod WIDTH_STYLE != 0:
    raise newException(ValueError, "Voice should be rows of style; got `" & path & "`.")


proc say*(model: Model; symbols: string; styles: seq[Style]; state: var Rand): seq[float32] =
  ## Say symbols with random voice, or with blend of two, at random speed.
  let
    numbers = @[0'i64] & symbols.toRunes.mapIt(int64(NUMBERS[$it])) & 0
    share = if state.rand(1.0) < CHANCE_BLEND: state.rand(SHARE_BLEND) else: 1.0
    (a, b) = (state.sample(styles), state.sample(styles))
    first = (numbers.len - 2) * WIDTH_STYLE
    speed = [float32(state.rand(SPEED))]
  var style: array[WIDTH_STYLE, float32]
  for i in 0..<WIDTH_STYLE: style[i] = float32(share * a[first+i] + (1 - share) * b[first+i])
  model.run(
    [
      numbers.toInput("input_ids", [1, numbers.len]),
      style.toInput("style", [1, WIDTH_STYLE]),
      speed.toInput("speed", [1]),
    ],
    ["waveform"]
  )[0].values.resample(RATE_VOICE)
