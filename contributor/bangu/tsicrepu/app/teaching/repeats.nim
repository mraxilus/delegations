## Keep best of each word that speaker said again, and cut others out of reading.
##   Speaker who hears own slip goes back and says word again, so reading holds both (#919).
##     Each pass through text is found by its best path (`findPasses`).
##     Word is then weighed in each pass, by how far its sounds stand from text.
##   Cuts fall between words, and what stays keeps its order in time.
##     Cost: word of earlier pass never follows one of later pass, though both were best.
##     Speaker who says word again only once text is done leaves it out of its place, so it is slip.
##   Choice weighs no stress, so later pass wins unless earlier one is clearly better.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, sequtils]

import ../../src/tsicrepu
import ../../src/tsicrepu/hearing {.all.}
import ./[alignments, texts]


const  #  Fix choice of passes, and form of cuts.
  WEIGHT_LATER = 2.0
    ## Fix weight by which word should be better than each later saying of it.
    ##   Speaker had reason to go back, which model may not hear.
  FRAMES_EDGE = 10
    ## Bound frames that stay at each side of cut, where model hears no sound, i.e. 0.2 s.
    ##   Those can still hold voice, since model names each sound in few of its frames.
  SAMPLES_FADE = RATE div 100  ## Fix samples over which sound fades at each side of cut.

type  #  Define reading without its worse repeats.
  Repeat* = object  ## Define words that were cut, since they were said again.
    words*: Slice[int]
    time*, time_kept*: int  ## Give millisecond of cut words, and of those that stay in place.
    weight*: float
      ## Say how much better words that stay fit text, as natural logarithm (`weigh`).
      ##   It is 0 or less where cut ones were as good, and later ones won as speaker chose them.
      ##   Word that speaker broke off is worse than any whole one, i.e. by `Inf`.

  Reading* = object  ## Define reading as model heard it, without what was cut.
    wave*: Wave
    scores*: Scores
    stresses*: seq[float32]  ## Give chance of stress in each frame.
    span*: Slice[int]  ## Give sentences that it holds.
    repeats*: seq[Repeat]
    kept: seq[Slice[int]]  ## Give frames of whole reading that stay.


func weigh(scores: Scores; pass: Pass; said: openArray[Said]; word: Slice[int]): float =
  ## Say how far word of pass stands from text, as natural logarithm.
  ##   Each sound counts at its clearest frame, and each sound that text lacks inside word too.
  ##   Word that speaker broke off there stands farthest of all.
  if word.b >= pass.first + pass.places.len: return Inf
  for at in word:
    var best = -Inf
    for frame in pass.places[at-pass.first]: best = max(best, scores[frame][said[at].reading])
    result -= best
    if at > word.a: result += scores.extra(pass.places, at - pass.first).weight


func choose(scores: Scores; passes: seq[Pass]; said: openArray[Said]; words: seq[Slice[int]]):
    seq[int] =
  ## Give pass that each word is taken from, whose order is that of time.
  ##   Next pass opens no later than word after last whole one of pass, so some choice exists.
  var
    best = newSeqWith(passes.len, 0.0)  # Weight of best choice so far that ends in each pass.
    sources = newSeqWith(words.len, newSeq[int](passes.len))
  for i, word in words:
    var (lowest, source) = (Inf, 0)
    let
      before = best
      holders = toSeq(0..passes.high).filterIt(
        word.a >= passes[it].first and word.b < passes[it].first + passes[it].places.len)
    for p, pass in passes:
      if before[p] < lowest: (lowest, source) = (before[p], p)
      sources[i][p] = source
      best[p] =
        if p notin holders: Inf
        else:
          lowest + scores.weigh(pass, said, word) + WEIGHT_LATER * float(holders.countIt(it > p))
  result = newSeq[int](words.len)
  var pass = best.minIndex
  for i in countdown(words.high, 0):
    result[i] = pass
    pass = sources[i][pass]


func cut(wave: Wave; frames: Slice[int]; is_first, is_last: bool): seq[float32] =
  ## Take samples of frames, and fade at each cut so that it gives no click.
  ##   First ones keep audio before them, and last ones keep all audio after them.
  ##   `splices.nim` takes frames of two waves by it.
  let
    ahead = if is_first: 0 else: STEPS_AHEAD  # First frame judges audio after these steps.
    first = (ahead + frames.a * STEPS_FRAME) * STEP
    finish =
      if is_last: wave.samples.len else: (STEPS_AHEAD + (frames.b + 1) * STEPS_FRAME) * STEP
  result = wave.samples[first..<finish]
  for place in 0..<min(SAMPLES_FADE, result.len):
    let share = float32(place / SAMPLES_FADE)
    if frames.a > 0: result[place] *= share
    if not is_last: result[^(place+1)] *= share


func join(wave: Wave; kept: seq[Slice[int]]; count: int): Wave =
  ## Join samples of frames that stay, of so many.
  for i, frames in kept: result.samples.add wave.cut(frames, i == 0, frames.b == count - 1)


func edge(scores: Scores; sound, step, other: int): int =
  ## Give last frame that stays, going by `step` from sound that stays to other that falls out.
  ##   Sound can reach past frames that path gave it, as soft `x` does, until model hears none.
  ##   Sound said wrong stands off its place in text, so other one can come before its frame.
  ##   `splices.nim` cuts by it too.
  var last = sound
  while last + step != other and not scores.isQuiet(last + step): last += step
  var next = last + step
  while next != other and scores.isQuiet(next): next += step
  last + step * min(FRAMES_EDGE, (abs(next - last) - 1) div 2)


func keepBest*(scores: Scores; said: openArray[Said]):
    tuple[kept: seq[Slice[int]], repeats: seq[Repeat]] =
  ## Give frames that hold each word once, as speaker said it best, and what falls out.
  let passes = scores.findPasses(said)
  if passes.len < 2: return (@[0..scores.high], @[])
  let
    words = said.spansWord
    chosen = scores.choose(passes, said, words)

  func time(pass, word: int): int =
    ## Give millisecond where word of pass starts.
    passes[pass].places[words[word].a-passes[pass].first].a * MILLISECONDS_FRAME

  func opening(word: int): int =
    ## Give first frame that stays before word whose pass opens here.
    let
      p = chosen[word]
      at = words[word].a - passes[p].first
      other = if at > 0: passes[p].places[at-1].b else: passes[p-1].places[^1].b
    scores.edge(passes[p].places[at].a, -1, other)

  func closing(word: int): int =
    ## Give last frame that stays after word whose pass closes here.
    let
      p = chosen[word]
      at = words[word].b - passes[p].first
      other = if at < passes[p].places.high: passes[p].places[at+1].a else: passes[p+1].places[0].a
    scores.edge(passes[p].places[at].b, 1, other)

  var first = if chosen[0] == 0: 0 else: opening(0)
  for i in 1..words.high:
    if chosen[i] == chosen[i-1]: continue
    result.kept.add first..closing(i - 1)
    first = opening(i)
  result.kept.add first..(
    if chosen[^1] == passes.high: scores.high else: closing(words.high))

  # Name words of each pass that fall out, one run at once.
  for p, pass in passes:
    var runs: seq[Slice[int]]
    for i, word in words:
      if chosen[i] == p or word.a notin pass.first ..< pass.first + pass.places.len: continue
      if runs.len > 0 and runs[^1].b == i - 1: runs[^1].b = i
      else: runs.add i..i
    for run in runs:
      result.repeats.add Repeat(
        words: run,
        time: time(p, run.a),
        time_kept: time(chosen[run.a], run.a),
        weight: run.mapIt(
          scores.weigh(pass, said, words[it]) - scores.weigh(passes[chosen[it]], said, words[it])
        ).sum
      )


proc take(reading: var Reading; wave: Wave; hear: Hear) =
  ## Let reading hold this wave, and what model hears in it.
  let frames = wave.toSpectrum.hearWhole(hear)
  reading.wave = wave
  reading.scores = frames.toScores
  reading.stresses = frames.mapIt(it.stress)


proc renew(reading: var Reading; wave: Wave; hear: Hear) =
  ## Let reading of same text hold other wave whole, whose times are its own from now on.
  ##   What was cut from wave before has no time there; `splices.nim` calls it.
  reading.take(wave, hear)
  reading.kept = @[0..reading.scores.high]
  reading.repeats = @[]


proc hearBest*(wave: Wave; hear: Hear; sentences: seq[seq[Said]]): Reading =
  ## Keep best of each word in reading that holds any run of sentences, as model hears it.
  ##   Model hears joined reading once more, since sounds at each cut have other neighbours there.
  result.take(wave, hear)
  result.span = result.scores.findSentences(sentences)
  (result.kept, result.repeats) = result.scores.keepBest(sentences[result.span].joinSaid)
  if result.repeats.len == 0: return
  result.take(wave.join(result.kept, result.scores.len), hear)


func toWhole*(reading: Reading, time: int): int =
  ## Give millisecond of whole reading that joined one has at this time.
  var joined = 0  # Gives millisecond of joined reading where frames open.
  for frames in reading.kept:
    if time >= joined: result = time - joined + frames.a * MILLISECONDS_FRAME
    joined += frames.len * MILLISECONDS_FRAME
