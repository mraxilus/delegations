## Hold spectrum to its definition, and to filter bank that recogniser learned from.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, sequtils, unittest]

import ../../src/tsicrepu
import ../../src/tsicrepu/spectra  # Suite reaches `transform`, which umbrella keeps inside.


const FIGURES_KALDI = {
  0: [-2.5071, -1.7694, 2.6835, 4.5949, 5.4309, 6.6714],
  3: [-2.6656, -3.7730, 1.9659, 3.2309, 6.1287, 7.4592],
  5: [-3.8622, -2.6952, 2.2416, 4.7641, 6.1288, 7.6517],
}
  ## List values that `kaldi-native-fbank` 1.24.0 gives for `waveFixed`, on 2026-12-22.
  ##   Row is step, and its columns are bands 0, 1, 20, 40, 60 and 79.
  ##   Its options are those of recogniser: 80 bands to 400 Hz below top, no dither, mirrored ends.


func waveFixed(): Wave =
  ## Make wave of whole numbers, so any tool can make same one.
  for i in 0..<1000: result.samples.add float32(((i * i * 7 + i * 13) mod 2001 - 1000) / 1000)



suite "Internal: Spectra":
  test "Transform is sum that defines it":
    var
      state = initRand(0)
      real, imaginary: array[512, float]
    for i in 0..511: (real[i], imaginary[i]) = (state.rand(1.0), state.rand(1.0))
    let (real_given, imaginary_given) = (real, imaginary)
    transform(real, imaginary)
    for k in countup(0, 511, 7):
      var sum_real, sum_imaginary = 0.0
      for i in 0..511:
        let angle = -2 * PI * float(i * k mod 512) / 512
        sum_real += real_given[i] * cos(angle) - imaginary_given[i] * sin(angle)
        sum_imaginary += real_given[i] * sin(angle) + imaginary_given[i] * cos(angle)
      check abs(real[k] - sum_real) < 1e-9 and abs(imaginary[k] - sum_imaginary) < 1e-9


  test "Bank gives values of Kaldi":
    let spectrum = waveFixed().toSpectrum
    check spectrum.steps == 6
    for (step, values) in FIGURES_KALDI:
      for i, band in [0, 1, 20, 40, 60, 79]:
        check abs(spectrum.values[step*BANDS+band] - values[i]) < 0.001


  test "Higher tone is loudest in higher band":
    var bands: seq[int]
    for pitch in [200.0, 400.0, 800.0, 1_600.0, 3_200.0, 6_400.0]:
      let
        samples = toSeq(0..<RATE).mapIt(float32(sin(2 * PI * pitch * float(it) / RATE)))
        spectrum = Wave(samples: samples).toSpectrum
      bands.add spectrum.values[50*BANDS..<51*BANDS].maxIndex
    for i in 1..bands.high: check bands[i] > bands[i-1]


  test "Each 10 ms has one step, and wave of no sample has none":
    for count in [0, 1, 79, 80, 160, 1_000, RATE]:
      check Wave(samples: newSeq[float32](count)).toSpectrum.steps == (count + STEP div 2) div STEP
