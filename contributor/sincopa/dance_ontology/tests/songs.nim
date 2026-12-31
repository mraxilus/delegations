## Draw made-up songs for laws, and take them through ear of phone and ear of band.
##
##   Song is strokes near beats of one tempo, so few of its moments look alike by chance.
##   Laws of matching (`suites/test_sounds`) and of whole take (`suites/test_takes`) hear it.
##     Library draws none, so it sits beside them (Article IX.11), and is no suite itself.
##   Each law seeds generator of its own and hands it over, so nothing here draws without seed.

{.experimental: "strictFuncs".}

import std/[math, sequtils]
from std/random import gauss, rand, Rand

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
