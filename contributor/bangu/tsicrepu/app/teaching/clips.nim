## Draw clips of prepared speech, and spoil them as rooms, microphones and voices would.
##   Network then hears each clip once in each form, so it learns sounds and not recordings.
##   Each clip of speech has form that live listener gives: length and place of window.
##   All chance comes from one seeded state, so same seed draws same clips.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random]

import ../../src/tsicrepu
import ../../src/tsicrepu/spectra {.all.}


const  #  Bound each way of spoiling, as trial of 2026-12-24 did.
  # Each bound is guess at rooms, microphones and voices that person may have.
  #   One course took them all, so nothing tells what single one gives (`PROVENANCE.md`, Teaching).
  #   Narrower one teaches less of real rooms, and wider one hides sounds that nobody could hear.
  CHANCE_ROOM = 0.5  ## Fix share of clips that room echoes in.
  TAPS_ROOM = 2_000  ## Fix echoes each second, enough that ear hears no single one.
  LENGTH_ROOM = RATE div 4  ## Fix samples that echo lasts.
  SECONDS_ROOM = 0.08..0.5  ## Bound time in which echo falls by 60 dB.
  SHARE_ROOM = 0.1..0.9  ## Bound height of echo beside voice.
  CHANCE_NOISE = 0.7  ## Fix share of clips with noise.
  DECIBELS_NOISE = 3.0..40.0  ## Bound how far voice stands above noise.
  DECIBELS_LEVEL = -26.0..6.0  ## Bound change of height.
  SCALE_TRACT = 0.9..1.12  ## Bound how voice tract stretches pitch bands.
  SPREAD_COLOUR = 1.0  ## Fix spread of colour of microphone, as natural logarithm of power.
  KNOTS_COLOUR = 5  ## Fix points between which colour goes straight, i.e. each 20 bands.
  CHANCE_CUT = 0.25  ## Fix share of clips that lose high bands, as telephone cuts them.
  BANDS_CUT = 50..BANDS-1  ## Bound first band that cut takes; telephone ends at 57, i.e. 3,400 Hz.
  CHANCE_HOLE = 0.3  ## Fix share of clips that lose some neighbour bands.
  WIDTH_HOLE = 2..8  ## Bound bands of hole.


func echo(samples: var seq[float32], state: var Rand) =
  ## Add echoes of room: single ones at random places, whose height falls with time.
  ##   Few echoes serve as well as each sample would, and cost far less.
  let
    seconds = state.rand(SECONDS_ROOM)
    count = TAPS_ROOM * LENGTH_ROOM div RATE
    start = state.rand(8..60)  # First echo comes from nearest wall.
    dry = samples
  var
    taps = newSeq[(int, float32)](count)
    power = 0.0
  for tap in taps.mitems:
    let
      place = state.rand(start..<LENGTH_ROOM)
      height = exp(-6.9 * float(place) / (seconds * RATE)) * (if state.rand(1) == 0: 1.0 else: -1.0)
    tap = (place, float32(height))
    power += height * height
  let share = float32(state.rand(SHARE_ROOM) / sqrt(power))
  for (place, height) in taps:
    let gain = share * height
    for i in place..<samples.len: samples[i] += gain * dry[i-place]


func addNoise(samples: var seq[float32], state: var Rand) =
  ## Add noise, from hiss to rumble, at some height below voice.
  let
    decibels = state.rand(DECIBELS_NOISE)
    smoothness = state.rand(0.0..0.98)  # Each value keeps this share of one before it.
  var
    noise = newSeq[float32](samples.len)
    value, power_noise, power = 0.0
  for i in 0..<samples.len:
    value = smoothness * value + state.gauss
    noise[i] = float32(value)
    power_noise += value * value
    power += float(samples[i])^2
  let gain = float32(sqrt(max(power, 1e-6) / power_noise) * pow(10.0, -decibels / 20))
  for i in 0..<samples.len: samples[i] += gain * noise[i]


func spoil*(samples: seq[float32], state: var Rand): seq[float32] =
  ## Give clip as room and microphone would, at some other height.
  result = samples
  if state.rand(1.0) < CHANCE_ROOM: result.echo(state)
  if state.rand(1.0) < CHANCE_NOISE: result.addNoise(state)
  let gain = float32(pow(10.0, state.rand(DECIBELS_LEVEL) / 20))
  for sample in result.mitems: sample *= gain


func recolour*(spectrum: var Spectrum, state: var Rand) =
  ## Give spectrum of other voice and other microphone: bands stretched, coloured and lost.
  let
    scale = state.rand(SCALE_TRACT)
    cut = if state.rand(1.0) < CHANCE_CUT: state.rand(BANDS_CUT) else: BANDS
    width = if state.rand(1.0) < CHANCE_HOLE: state.rand(WIDTH_HOLE) else: 0
    hole = state.rand(0 ..< BANDS - WIDTH_HOLE.b)
  var
    knots: array[KNOTS_COLOUR, float]
    colour: array[BANDS, float32]
    mean = 0.0
  for knot in knots.mitems: knot = state.gauss(sigma = SPREAD_COLOUR)
  for band in 0..<BANDS:
    let
      place = float(band) * (KNOTS_COLOUR - 1) / (BANDS - 1)
      i = min(int(place), KNOTS_COLOUR - 2)
    colour[band] = float32(knots[i] + (knots[i+1] - knots[i]) * (place - float(i)))
  for value in spectrum.values: mean += float(value) / float(spectrum.values.len)
  for step in 0..<spectrum.steps:
    var old: array[BANDS, float32]
    copyMem(addr old[0], addr spectrum.values[step*BANDS], sizeof(old))
    for band in 0..<BANDS:
      let
        place = clamp(float(band) * scale + (1 - scale) * 8, 0, BANDS - 1.001)
        (i, rest) = (int(place), float32(place - floor(place)))
        value = old[i] * (1 - rest) + old[i+1] * rest + colour[band]
      spectrum.values[step*BANDS+band] =
        if band >= cut: float32(ln(POWER_LEAST))
        elif band >= hole and band < hole + width: float32(mean)
        else: max(value, float32(ln(POWER_LEAST)))
