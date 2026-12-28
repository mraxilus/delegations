## Hold excerpt that card plays to its laws, over seeded speech of each rate that browsers give.
##   Fault as found by hand on page, on 2026-12-25: syllable played far too quiet, and was cut at
##       both of its ends. First repair raised whole excerpt, so soft syllable beside loud one
##       still played quiet; `Jbo-xu_do_se_glibau` holds one, `gli` before `BAU`.
##   `tests/browser/suite_speech.nim` holds same excerpt in page.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, unittest]

import ../../app/page/excerpts
import ../../src/tsicrepu
import ./speaker


const  #  Fix speech that laws are held over.
  SEED = 1837  ## Fix seed of each corpus.
  CASES = SAMPLES div 10  ## Count excerpts of each law, each of which holds some 20,000 samples.
  RATES_HEARD = [16_000, 44_100, 48_000]  ## List rates of recording, and of microphones.
  SECONDS_LATE = [30, 44, 45, 134, 135, 3_600, 44_000]
    ## List lengths of speech before syllable; page counts samples in 32 bits (`Wave`), so speech at
    ##   48,000 can last 44,739 s there.
  NEAR = 1e-6  ## Fix how far sample of 32 bits may lie from its law.

static: doAssert CASES > 10, "Each law should hold over some cases; got `" & $CASES & "`."


proc sampleSpeech(random: var Rand; count: int; level: float): seq[float32] =
  ## Give voiced speech as noise, whose level is that of its loudest sample at most.
  for _ in 0..<count: result.add float32(random.rand(-level..level))

func sounding(samples: seq[float32]; own: Slice[int]; rate: int): seq[float32] =
  ## Raise samples that are whole excerpt, with syllable at own part.
  samples.sounding(Excerpt(around: 0..samples.high, own: own), rate)

func loudest(samples: openArray[float32]): float =
  ## Give size of loudest sample.
  for sample in samples: result = max(result, abs(float(sample)))



suite "Internal: Excerpts":
  setup:
    var random = initRand(SEED)


  test "Excerpt holds its syllable, and quarter of second on each side that speech holds":
    for rate in RATES_HEARD:
      let count = 3 * rate + 7
      for (start, finish) in {
        0: 160, 100: 260, 1_000: 1_160, 2_700: 2_990, 2_990: 3_500, 9_000: 9_100
      }:
        checkpoint $rate & " " & $start
        let
          cut = excerpt(Moment(start), Moment(finish), rate, count)
          around = rate div 4
        check 0 <= cut.around.a and cut.around.a <= cut.own.a
        check cut.own.a <= cut.own.b and cut.own.b <= cut.around.b and cut.around.b < count
        check cut.own.a - cut.around.a == min(around, cut.own.a)
        check cut.around.b - cut.own.b == min(around, count - 1 - cut.own.b)
        if finish <= 3_000:
          check cut.own.a == start * rate div 1_000
          check abs(cut.own.len - (finish - start) * rate div 1_000) <= 1


  test "Excerpt moves with its syllable, however late that comes":
    # Fault that it pins: product of time and rate left 32 bits of page after 45 s at 48,000.
    for rate in RATES_HEARD:
      for seconds in SECONDS_LATE:
        checkpoint $rate & " " & $seconds
        let
          count = 3 * rate
          near = excerpt(Moment(1_234), Moment(1_457), rate, count)
          late = excerpt(Moment(1_000*seconds + 1_234), Moment(1_000*seconds + 1_457), rate,
            seconds * rate + count)
        check late.own.a - seconds * rate == near.own.a
        check late.own.b - seconds * rate == near.own.b
        check late.around.a - seconds * rate == near.around.a
        check late.around.b - seconds * rate == near.around.b


  test "Syllable reaches peak whatever its level is, and louder audio around it stays under peak":
    for _ in 1..CASES:
      let
        rate = random.sample(RATES_HEARD)
        level = random.rand(2 * PEAK / GAIN_MOST .. 1.0)
        own = random.sampleSpeech(random.rand(rate div 10 .. rate div 3), level)
        sides = [random.sampleSpeech(rate div 4, random.rand(1.0)),
          random.sampleSpeech(rate div 4, random.rand(1.0))]
        part = sides[0].len ..< sides[0].len + own.len
        heard = sounding(sides[0] & own & sides[1], part, rate)
      check heard.len == sides[0].len + own.len + sides[1].len
      check heard.loudest <= PEAK + NEAR
      check heard[part].loudest >= 0.97 * PEAK  # Louder audio beside it can lower its edge alone.


  test "Noise that lies under every voice is raised by most gain, and no more":
    for _ in 1..CASES:
      let
        rate = random.sample(RATES_HEARD)
        level = random.rand(0.5 * PEAK / GAIN_MOST)
        samples = random.sampleSpeech(rate, level)
        heard = samples.sounding(rate div 4 .. rate div 2, rate)
      check heard.loudest <= level * GAIN_MOST + NEAR


  test "Excerpt starts and ends softly, and keeps sign of each sample":
    for _ in 1..CASES:
      let
        rate = random.sample(RATES_HEARD)
        samples = random.sampleSpeech(rate div 2, 1.0)
        heard = samples.sounding(rate div 8 .. rate div 4, rate)
        fade = SECONDS_FADE * float(rate)
      check heard[0] == 0 and heard[^1] == 0
      for i in 0..<heard.len:
        let most = PEAK * float(min(i, heard.high - i)) / fade + NEAR
        if abs(float(heard[i])) > most or float(heard[i]) * float(samples[i]) < 0:
          checkpoint "sample " & $i
          fail()
          break


  test "Silence stays silent, and shortest speech plays":
    for count in [1, 2, 3, 100, 16_000]:
      checkpoint $count
      let heard = newSeq[float32](count).sounding(0..<count, 16_000)
      check heard == newSeq[float32](count)
      check @[float32(0.5)].cycle(count).sounding(0..<count, 16_000).loudest <= PEAK + NEAR
