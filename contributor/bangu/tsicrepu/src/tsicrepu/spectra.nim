## Convert wave to spectrum that recogniser hears, i.e. loudness of each pitch band over time.
##   Steps are those of filter banks of Kaldi, since recogniser learned from them.
##     They are constants of recogniser, so no caller sets any.
##     So bank here is held to figures of `kaldi-native-fbank` (`suites/test_spectra.nim`).
##   One step takes `WINDOW` samples around its centre, and mirrors samples past either end.
##     It then removes mean, lifts high pitch, narrows both sides, and takes power by pitch.
##   Bands stand at even distance in mel, as ear parts pitch.
##   Transform is plain radix 2: cost of whole second is far below that of recogniser.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/math

import ./waves


const  #  Fix form of filter bank, as recogniser learned from it.
  BANDS* = 80  ## Fix count of pitch bands.
  POINTS = 512  ## Fix points of transform, i.e. least power of two that holds `WINDOW`.
  PITCH_LOW = 20.0  ## Fix lowest pitch that any band hears, in Hz.
  PITCH_HIGH = RATE / 2 - 400  ## Fix highest pitch that any band hears, in Hz.
  NARROWING = 0.85  ## Fix power of Hann window, which Kaldi calls `povey`.
  POWER_LEAST = 1.1920929e-07  ## Fix least power of band, since silence has no logarithm.

static:
  doAssert POINTS >= WINDOW, "Transform should hold window; got `" & $POINTS & "` points."

type  #  Define values before and after filter bank.
  Spectrum* = object  ## Define logarithm of power in each band, step after step.
    values*: seq[float32]  ## Hold `BANDS` values of each step, one step after other.

  Frame = array[POINTS, float]  ## Define values of one step, before or after transform.

func steps*(spectrum: Spectrum): int = spectrum.values.len div BANDS
  ## Count steps of 10 ms.

func toMel(pitch: float): float {.compileTime.} = 1127 * ln(1 + pitch / 700)
  ## Convert pitch in Hz to mel, by which ear parts it.


func constructNarrowing(): array[WINDOW, float] {.compileTime.} =
  ## Construct weight of each sample of window, which falls to nothing at both ends.
  for i in 0..<WINDOW: result[i] = pow(0.5 - 0.5 * cos(2 * PI * float(i) / (WINDOW - 1)), NARROWING)


func constructBands(): array[BANDS, array[POINTS div 2, float]] {.compileTime.} =
  ## Construct weight that each band gives each point of transform: triangle over its neighbours.
  let
    (low, high) = (PITCH_LOW.toMel, PITCH_HIGH.toMel)
    width = (high - low) / (BANDS + 1)
  for band in 0..<BANDS:
    let left = low + float(band) * width
    for point in 0 ..< POINTS div 2:
      let distance = (toMel(float(point) * RATE / POINTS) - left) / width
      if distance > 0 and distance < 2:
        result[band][point] = if distance <= 1: distance else: 2 - distance


func constructTurns(): array[POINTS div 2, tuple[real, imaginary: float]] {.compileTime.} =
  ## Construct each turn of circle that transform takes, i.e. e^(-2πi k / `POINTS`).
  for k in 0 ..< POINTS div 2:
    let angle = -2 * PI * float(k) / POINTS
    result[k] = (cos(angle), sin(angle))


const  #  Hold weights that never change, so no run derives them.
  TURNS = constructTurns()  ## Turn points of transform.
  WEIGHTS_WINDOW = constructNarrowing()  ## Weigh each sample of window.
  WEIGHTS_BAND = constructBands()  ## Weigh each point of transform in each band.


func transform*(real, imaginary: var Frame) =
  ## Transform points in place, i.e. discrete Fourier transform by radix 2.
  var j = 0
  for i in 1..<POINTS:
    var bit = POINTS shr 1
    while (j and bit) != 0:
      j = j xor bit
      bit = bit shr 1
    j = j or bit
    if i < j:
      swap(real[i], real[j])
      swap(imaginary[i], imaginary[j])

  # Join halves of each length, from pairs to whole.
  var length = 2
  while length <= POINTS:
    for start in countup(0, POINTS - 1, length):
      for k in 0 ..< length div 2:
        let
          turn = TURNS[k*(POINTS div length)]
          (a, b) = (start + k, start + k + length div 2)
          turned_real = real[b] * turn.real - imaginary[b] * turn.imaginary
          turned_imaginary = real[b] * turn.imaginary + imaginary[b] * turn.real
        (real[b], imaginary[b]) = (real[a] - turned_real, imaginary[a] - turned_imaginary)
        (real[a], imaginary[a]) = (real[a] + turned_real, imaginary[a] + turned_imaginary)
    length *= 2


func toSpectrum*(wave: Wave): Spectrum =
  ## Convert wave to logarithm of power in each band, for each step of 10 ms.
  ##   Work is one transform for each step, and result alone is allocated.
  let
    count = (wave.samples.len + STEP div 2) div STEP
    last = wave.samples.high
  result.values = newSeq[float32](count * BANDS)
  for step in 0..<count:
    var real, imaginary: Frame

    # Take samples around centre of step, mirrored past either end.
    for i in 0..<WINDOW:
      var at = step * STEP + STEP div 2 - WINDOW div 2 + i
      while at < 0 or at > last: at = if at < 0: -at - 1 else: 2 * last + 1 - at
      real[i] = float(wave.samples[at])

    # Remove mean, lift high pitch and narrow ends, from last sample to first.
    var mean = 0.0
    for i in 0..<WINDOW: mean += real[i] / WINDOW
    for i in countdown(WINDOW - 1, 0):
      real[i] = (real[i] - mean - float(LIFT) * (real[max(0, i-1)] - mean)) * WEIGHTS_WINDOW[i]

    # Sum power of each band.
    transform(real, imaginary)
    for band in 0..<BANDS:
      var power = 0.0
      for point in 0 ..< POINTS div 2:
        if WEIGHTS_BAND[band][point] > 0:
          power += WEIGHTS_BAND[band][point] * (real[point]^2 + imaginary[point]^2)
      result.values[step*BANDS+band] = float32(ln(max(power, POWER_LEAST)))
