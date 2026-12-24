## Hold that clips are spoiled within their bounds, and that each way of spoiling comes.
##   Laws reach parts of `clips.nim` one by one, since whole clip mixes them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, sequtils, unittest]

import ../../app/teaching/clips {.all.}
import ../../src/tsicrepu
from ../../src/tsicrepu/spectra {.all.} import POWER_LEAST


const  #  Fix samples.
  DRAWS = 200  ## Count draws of each law.
  SEED = 919  ## Fix seed, so each run draws same ones.
  LENGTH = RATE div 2  ## Fix samples of voice, which is white noise here.
  STEPS = 4  ## Fix steps of spectrum.
  HEIGHT_PEAK = 20.0'f32  ## Fix height of band that stands out, far above any colour.
  BAND_PEAK = 40  ## Name that band, in middle.


func power(samples: openArray[float32]): float =
  ## Give mean power.
  for sample in samples: result += float(sample)^2 / float(samples.len)


func spectrumFlat(value: float32): Spectrum =
  ## Make spectrum whose bands all have same height.
  Spectrum(values: newSeqWith(STEPS * BANDS, value))



suite "Internal: Clips":
  setup:
    var state = initRand(SEED)
    let voice = newSeqWith(LENGTH, float32(state.gauss(sigma = 0.1)))


  test "Noise stays below voice, by decibels of its bounds":
    var heights: seq[float]
    for _ in 1..DRAWS:
      var samples = voice
      samples.addNoise(state)
      let added = toSeq(0..<LENGTH).mapIt(samples[it] - voice[it])
      heights.add 10 * log10(voice.power / added.power)
    check heights.min in DECIBELS_NOISE.a - 0.1 .. DECIBELS_NOISE.a + 2
    check heights.max in DECIBELS_NOISE.b - 2 .. DECIBELS_NOISE.b + 0.1


  test "Echo stays below voice, and comes after it":
    var shares: seq[float]
    for _ in 1 .. DRAWS div 10:
      var samples = voice
      samples.echo(state)
      check samples[0..<8] == voice[0..<8]  # No wall stands nearer.
      let added = toSeq(0..<LENGTH).mapIt(samples[it] - voice[it])
      shares.add sqrt(added.power / voice.power)
    check shares.max < 1.2 * SHARE_ROOM.b  # Echoes of one noise can add up slightly.
    check shares.min < SHARE_ROOM.b / 2


  test "Voice tract moves peak to both sides, within its bounds":
    var places: seq[int]
    for _ in 1..DRAWS:
      var spectrum = spectrumFlat(0)
      for step in 0..<STEPS: spectrum.values[step*BANDS+BAND_PEAK] = HEIGHT_PEAK
      spectrum.recolour(state)
      if spectrum.values.max > HEIGHT_PEAK / 4: places.add spectrum.values.maxIndex
    check places.len > DRAWS * 9 div 10  # Hole takes peak in rest.
    for place in places: check place in 36..44
    check places.min < BAND_PEAK - 1
    check places.max > BAND_PEAK + 1


  test "Some clips lose high bands, and some lose bands between":
    var count_cut, count_hole = 0
    for _ in 1..DRAWS:
      var spectrum = spectrumFlat(HEIGHT_PEAK)
      spectrum.recolour(state)
      let first = spectrum.values[0..<BANDS]
      count_cut += ord(first[^1] == float32(ln(POWER_LEAST)))
      count_hole += ord(first.count(HEIGHT_PEAK) >= WIDTH_HOLE.a)
    check abs(count_cut / DRAWS - CHANCE_CUT) < 0.1
    check abs(count_hole / DRAWS - CHANCE_HOLE) < 0.1


  test "Whole clip keeps its length and changes its height":
    for _ in 1 .. DRAWS div 10:
      let samples = voice.spoil(state)
      check samples.len == LENGTH
      check samples != voice
