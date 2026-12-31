## Cut excerpt of speech that card plays: one syllable, with audio around it, loud enough to hear.
##   Syllable alone sets gain, and louder audio around it is held under same peak.
##     So soft syllable beside loud one is heard too. Cost: person hears them as equally loud.
##   Samples come as list, so suite holds excerpt with no browser (`suites/test_excerpts.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../../src/tsicrepu


type Excerpt* = object  ## Define which samples of speech card plays, first to last.
  around*: Slice[int]  ## Bound all of them.
  own*: Slice[int]  ## Bound those of syllable.


const
  SECONDS_AROUND* = 0.25
    ## Fix audio before syllable, and after it, where speech holds that much.
    ##   In synthetic speech, voice starts up to 0.08 s before first syllable that listener gives.
    ##     Rest is choice, so that syllable sounds in its place.
  SECONDS_FADE* = 0.02  ## Fix how long excerpt takes to rise, and to fall, since step there clicks.
  PEAK* = 0.9  ## Fix loudest sample of syllable, of 1, since page asks for microphone without gain.
  GAIN_MOST* = 100.0
    ## Fix most that audio is raised, i.e. syllable whose loudest sample is 0.009 reaches peak.
    ##   Cost: noise comes up too, so noise whose loudest sample is 0.003 plays at 0.3.
  SECONDS_STEP = 0.01  ## Fix how often gain changes around syllable.


func countSamples(time: Moment; rate, added: int): int =
  ## Count samples from start of speech to time, with so many thousandths of sample added.
  ##   Whole seconds go apart, since product of time and rate leaves `int` of page after 45 s.
  int(time) div 1_000 * rate + (int(time) mod 1_000 * rate + added) div 1_000


func excerpt*(start, finish: Moment; rate, count: int): Excerpt =
  ## Bound syllable and audio around it, in speech of so many samples, which holds one at least.
  let
    around = int(SECONDS_AROUND * float(rate))
    first = clamp(start.countSamples(rate, 0), 0, count - 1)
    last = clamp(finish.countSamples(rate, 999) - 1, first, count - 1)
  Excerpt(own: first..last, around: max(0, first - around)..min(count - 1, last + around))


func loudest(samples: seq[float32], part: Slice[int]): float =
  ## Give size of loudest sample in part, some of which can lie outside samples.
  for i in max(0, part.a)..min(samples.high, part.b): result = max(result, abs(float(samples[i])))


func sounding*(samples: seq[float32]; cut: Excerpt; rate: int): seq[float32] =
  ## Raise samples of excerpt so that loudest one of syllable reaches peak, and no other passes it.
  let
    own = cut.own.a - cut.around.a .. cut.own.b - cut.around.a
    step = max(1, int(SECONDS_STEP * float(rate)))
    fade = SECONDS_FADE * float(rate)
    gain_own = min(GAIN_MOST, PEAK / samples.loudest(own))  # Silence gives infinite second one.

  # Fix gain of each step, low enough for steps beside it too, since gain moves between them.
  var gains = newSeqOfCap[float](samples.len div step + 1)
  for i in 0 .. samples.high div step:
    gains.add min(gain_own, PEAK / samples.loudest(step*(i-1) ..< step*(i+2)))

  # Move gain in line from middle of one step to middle of next, and fade both ends.
  result = newSeqOfCap[float32](samples.len)
  for i, sample in samples:
    let
      at = clamp((float(i) + 0.5) / float(step) - 0.5, 0.0, float(gains.high))
      before = int(at)
      part = at - float(before)
      gain = gains[before] * (1 - part) + gains[min(before + 1, gains.high)] * part
      edge = min(1.0, float(min(i, samples.high - i)) / fade)
    result.add float32(float(sample) * gain * edge)
