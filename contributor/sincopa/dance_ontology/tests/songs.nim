## Draw made-up songs for laws, and take them through ear of phone and ear of band.
##
##   Song is strokes near beats of one tempo, so few of its moments look alike by chance.
##   Laws of matching (`suites/test_sounds`) and of whole take (`suites/test_takes`) hear it.
##     Laws of notes (`suites/test_notes`) hear one that has tune.
##     Library draws none, so it sits beside them (Article IX.11), and is no suite itself.
##   Each law seeds generator of its own and hands it over, so nothing here draws without seed.

{.experimental: "strictFuncs".}

import std/[complex, math, sequtils]
from std/random import gauss, rand, Rand, sample

from ../capture/packets import loudness


const RATE* = 8_000  ## Take so many samples of song each second.


type Song* = seq[float]  ## Define sound as numbers, before any ear took it.


func drawn*(rng: var Rand; seconds: float): Song =
  ## Draw song: strokes that begin at once and fade, near beats of one tempo.
  result = newSeq[float](int(seconds * RATE))
  let beat = rng.rand(0.28..0.40)
  var at = 0.0
  while at < seconds:
    let
      first = int((at + rng.gauss(0.0, 0.008)) * RATE)
      loud = pow(10.0, rng.rand(2.2..3.6))
      fades = rng.rand(0.02..0.15) * RATE
    for i in 0 ..< int(4.0 * fades):
      if first + i in 0..result.high:
        result[first+i] += loud * exp(-float(i) / fades) * rng.gauss(0.0, 1.0)
    at += beat * float(rng.rand(1..4)) / 4.0


func sung*(rng: var Rand; seconds: float): Song =
  ## Draw song that has tune: two voices, each tone with three overtones, near beats of one tempo.
  ##   Song of strokes alone has no pitch, so nothing that goes by notes can tell it.
  const scale = [0, 2, 3, 5, 7, 8, 10]
  result = newSeq[float](int(seconds * RATE))
  let (beat, low) = (rng.rand(0.28..0.40), rng.rand(100.0..160.0))
  for voice in 0..1:
    var at = 0.0
    while at < seconds:
      let
        tone = rng.sample(scale) + 12 * (voice + rng.rand(1))
        hertz = low * pow(2.0, float(tone) / 12.0)
        first = int(at * RATE)
        loud = rng.rand(300.0..900.0)
        fades = rng.rand(0.05..0.2) * RATE
      for k in 1..4:
        # Turn wave on and let it fade by same step each sample, since sine of each costs much.
        let step = rect(exp(-1.0 / fades), 2.0 * PI * hertz * float(k) / RATE)
        var wave = complex(loud / float(k))
        for i in first..min(result.high, first + int(4.0 * fades)):
          result[i] += wave.im
          wave *= step
      at += beat * float(rng.rand(1..4)) / 2.0


func pocket*(song: Song; rng: var Rand; starts, seconds, drift, rubs: float): seq[int16] =
  ## Take part of song through cloth of pocket, to phone that runs slow by drift.
  ##   Cloth takes high tones off: 9 dB at 600 Hz, and more above it.
  ##   With `rubs`, it rubs so many times as loud as song.
  const share = 1.0 - exp(-2.0 * PI * 600.0 / RATE)
  var
    heard, rubbed = newSeq[float](int(seconds * RATE))
    (first, second, low, loud) = (0.0, 0.0, 0.0, 0.0)
  for i in 0..heard.high:
    let
      at = (starts + float(i) / RATE * (1.0 + drift)) * RATE
      k = int(at)
    first += share * (song[k] + (song[k+1] - song[k]) * (at - float(k)) - first)
    second += share * (first - second)
    heard[i] = second
    if i mod (RATE div 5) == 0: loud = rng.rand(1.0)  # Rub changes five times each second.
    low += 0.2 * (loud * rng.gauss(0.0, 1.0) - low)
    rubbed[i] = low
  func size(sound: seq[float]): float = sqrt(sound.mapIt(it * it).sum / float(sound.len))
  let (gain, by) = (300.0 / heard.size, 300.0 * rubs / rubbed.size)
  for i in 0..heard.high:
    result.add int16(clamp(heard[i] * gain + rubbed[i] * by, -32768.0, 32767.0))


func film*(song: Song, rng: var Rand): seq[int16] =
  ## Take song through ear of phone.
  song.mapIt(int16(clamp(it + rng.gauss(0.0, 5.0), -32768.0, 32767.0)))


func levels*(song: Song; rng: var Rand; starts, drift, rubs: float; most = 0.6): seq[byte] =
  ## Take song through band that woke so many seconds after it began, and runs slow by drift.
  ##   Band says how loud each hundredth of second was, until second before song ends.
  ##   With `rubs`, cloth rubs on it so often each second.
  ##   With `most`, band hears no more than this share of song.
  let
    count = int((float(song.len) / RATE - starts - 1.0) * 100.0)
    gain = rng.rand(most / 6.0 .. most)
  var rubbed = newSeq[float](count)
  for _ in 0 ..< int(rubs * float(count) / 100.0):
    let (first, lasts, loud) = (rng.rand(count - 1), rng.rand(5..40), rng.rand(200.0..2000.0))
    for i in first ..< min(count, first + lasts): rubbed[i] = loud
  for i in 0..<count:
    var samples: array[RATE div 100, int16]
    let first = (starts + float(i) * 0.01 * (1.0 + drift)) * RATE
    for k in 0..samples.high:
      let heard = song[int(first)+k] * gain + rubbed[i] * rng.gauss(0.0, 1.0)
      samples[k] = int16(clamp(heard + rng.gauss(0.0, 5.0), -32768.0, 32767.0))
    result.add samples.loudness
