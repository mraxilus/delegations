## Put words that speaker read again alone in place of same words of whole reading.
##   Speaker need not read whole sentence again where few words of it went wrong (#919).
##     Recording of few words says which ones it holds, by its best path (`findSentences`).
##     Where text holds same words twice, those that speaker said worst are meant.
##   Only word that recording holds with no slip can be taken, by bounds of judge (`slips.nim`).
##     So silence and noise change nothing, and other words seldom do.
##     Cost: one right word in ten looks wrong there, and speaker reads it once more.
##   Each such word is weighed in both, as word said again in one reading is (`repeats.nim`).
##     Run of words that gains most is taken, so each recording brings two cuts at most.
##       Cost: word that was better in reading falls out where words on both sides of it gain more.
##   Words come at level of words beside them, since speaker can sit nearer to microphone now.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, sequtils]

import ../../src/tsicrepu
import ./[alignments, phrases, readings, slips, texts]
import ./repeats {.all.}


const  #  Fix silence around recording, and reach of path at cut.
  NONE* = 0 .. -1  ## Hold run of nothing.
  SAMPLES_AROUND = RATE div 5
    ## Fix silence at each side of recording, i.e. 0.2 s, as `FRAMES_EDGE` keeps beside cut.
    ##   Voice can stand in first frame of file that speaker trimmed.
  WORDS_BESIDE = 3
    ## Fix words at each side of join whose path is found again, and whose level counts.
    ##   Path of whole passage takes 51 MB (`align`), and each word taken would ask for one.
    ##   One word can lose sounds to its neighbour, and two more hold path in place.

type Splice* = object
  ## Define what became of one recording of few words.
  words*: Slice[int]  ## Give words of text that it was read for; empty where it holds none.
  slips*: seq[Slip]  ## Give slips in it, counted from first sound of text.
  taken*: Slice[int]  ## Give those that stand in reading now; empty where none does.
  weight*: float
    ## Say how much better those are than old ones, as natural logarithm; below 0 where worse.
    ##   Model weighs both, and it can take wrong word for right one (`PROVENANCE.md`).
  time*: int  ## Give millisecond of joined reading where they start.
  before*, own*, after*: Slice[int]
    ## Give frames that stay: of reading before words, of recording, and of reading after words.
  beside, voiced: seq[Slice[int]]
    ## Give frames of sounds whose level counts: of words beside join, and of recording.


func findPlace(scores: Scores; pass: Pass; said: openArray[Said]; span: Slice[int]): Slice[int] =
  ## Give words that sound as these ones do, and that pass says worst.
  let
    words = said.spansWord
    parts = said.splitSaid.mapIt(it.mapIt(it.reading))
  var worst = -Inf
  for first in 0..words.high-(span.len-1):
    let place = first..first+span.len-1
    if parts[place] != parts[span]: continue
    let weight = place.toSeq.mapIt(scores.weigh(pass, said, words[it])).sum
    if weight > worst: (worst, result) = (weight, place)


func findRun(gains: openArray[float]): Slice[int] =
  ## Give run whose sum is greatest, or empty one where no gain is above 0.
  result = NONE
  var
    best, sum = 0.0
    first = 0
  for i, gain in gains:
    if sum <= 0: (sum, first) = (0.0, i)
    sum += gain
    if sum > best: (best, result) = (sum, first..i)


func findOther(scores: Scores; sound, step, bound, reading: int): int =
  ## Give first frame past sound, going by `step`, that holds other sound, or `bound`.
  result = sound + step
  while result != bound:
    let frame = scores[result]
    if toSeq(0..<READINGS).anyIt(
      frame[it] >= SCORE_SAID and it != SILENCE and it.letter != reading.letter): return
    result += step


func settle(scores: Scores; start, step, sound, reading: int): int =
  ## Give last frame of sound beside cut, going by `step` from `start`, i.e. from sound before it.
  ##   Path can put it on same sound of word that falls out, which is as clear there.
  result = start
  while result != sound and scores[result][reading] < SCORE_SAID: result += step
  while result != sound and scores[result+step][reading] >= SCORE_SAID: result += step


func edge(scores: Scores; sound, step, bound, reading: int): int =
  ## Give last frame that stays beside sound of this reading, going by `step` to `bound`.
  ##   Word said wrong stands off its place in path, so its clear sounds bound cut too.
  scores.edge(sound, step, scores.findOther(sound, step, bound, reading))


func cutBeside(
  splice: var Splice; scores: Scores; readings: seq[int]; words, places: seq[Slice[int]]
) =
  ## Cut reading beside words that are taken, by path of text without those that it lacks.
  ##   Path of whole text would put sounds of word that speaker left out into words beside it.
  let
    (first, last) = (words[splice.taken.a].a, words[splice.taken.b].b)
    near = max(0, splice.taken.a - WORDS_BESIDE)..min(words.high, splice.taken.b + WORDS_BESIDE)
    opening = if near.a == 0: 0 else: places[words[near.a].a].a  # First frame of these words.
    part = scores[
      opening..(if near.b == words.high: scores.high else: places[words[near.b].b].b)]
  var
    ats = toSeq(words[near.a].a..words[near.b].b)  # Gives place in text of each sound of path.
    path = part.align(ats.mapIt(readings[it]))
  for word in splice.taken:
    let
      ats_rest = ats.filterIt(it notin words[word])
      path_rest = part.align(ats_rest.mapIt(readings[it]))
    if path_rest.score > path.score: (path, ats) = (path_rest, ats_rest)

  # Keep quiet beside words that stay.
  let next = ats.find(last + 1)  # Counts sounds of path before first one after words.
  if first > 0:
    let
      at = ats.find(first - 1)
      bound = if at < ats.high: path.places[at+1].a else: part.len
      start = if at > 0: path.places[at-1].b + 1 else: 0
      sound = part.settle(start, 1, path.places[at].b, readings[first-1])
    splice.before = 0..opening+part.edge(sound, 1, bound, readings[first-1])
  if last < readings.high:
    let
      bound = if next > 0: path.places[next-1].b else: -1
      start = if next < ats.high: path.places[next+1].a - 1 else: part.high
      sound = part.settle(start, -1, path.places[next].a, readings[last+1])
    splice.after = opening + part.edge(sound, -1, bound, readings[last+1]) .. scores.high

  # Part them in middle where neither quiet nor clear sound stands between.
  if splice.before.len > 0 and splice.after.len > 0 and splice.before.b >= splice.after.a:
    let (sound, sound_next) = (path.places[next-1].b, path.places[next].a)
    splice.before.b = opening + (sound + sound_next) div 2
    splice.after.a = splice.before.b + 1
  for i, at in ats:
    if at notin first..last:
      splice.beside.add path.places[i].a + opening .. path.places[i].b + opening
  if splice.beside.len == 0: splice.beside = places[first..last]


func findSplice*(scores, scores_few: Scores; said: openArray[Said]; span: Slice[int]): Splice =
  ## Give frames of reading and of recording that holds few words, i.e. those in `span` of text.
  ##   Speech too short for its words gives none.
  let words = said.spansWord
  result = Splice(words: NONE, taken: NONE, before: NONE, own: NONE, after: NONE)
  if scores.len < said.len or scores_few.len < words[span.b].b - words[span.a].a + 1: return
  let
    readings = said.mapIt(it.reading)
    whole = Pass(first: 0, places: scores.align(readings).places)
    place = scores.findPlace(whole, said, span)
    sounds = words[place.a].a..words[place.b].b
    few = Pass(first: sounds.a, places: scores_few.align(readings[sounds]).places)
    is_said = place.mapIt(words[it].anyIt(
      scores_few.isSaid(few.places[it-few.first], readings[it])))  # Tells of each word.
  if true notin is_said: return
  result.words = place
  result.slips = scores_few.findSlips(readings[sounds])
  for slip in result.slips.mitems: slip.at += few.first

  # Weigh each word that recording holds with no slip, and take best run.
  let wrong = result.slips.mapIt(said[min(it.at, sounds.b)].word)
  var gains: seq[float]
  for i, word in place.toSeq:
    gains.add(
      if not is_said[i] or word in wrong: -Inf
      else: scores.weigh(whole, said, words[word]) - scores_few.weigh(few, said, words[word]))
  let run = gains.mapIt(it + WEIGHT_LATER).findRun
  if run.len == 0: return
  result.taken = place.a+run.a..place.a+run.b
  result.weight = gains[run].sum

  # Cut recording in quiet beside words, where its other sounds fall out, then cut reading.
  let
    (first, last) = (words[result.taken.a].a, words[result.taken.b].b)
    (at, finish) = (first - few.first, last - few.first)
    opening = if at > 0: few.places[at-1].b else: -1
    closing = if finish < few.places.high: few.places[finish+1].a else: scores_few.len
  result.own = scores_few.edge(few.places[at].a, -1, opening, readings[first])..
    scores_few.edge(few.places[finish].b, 1, closing, readings[last])
  result.voiced = few.places[at..finish]
  result.cutBeside(scores, readings, words, whole.places)


func surround(wave: Wave): Wave =
  ## Put silence around recording, and fade its ends so that they give no click.
  result = wave
  for place in 0..<min(SAMPLES_FADE, wave.samples.len):
    let share = float32(place / SAMPLES_FADE)
    result.samples[place] *= share
    result.samples[^(place+1)] *= share
  let quiet = newSeq[float32](SAMPLES_AROUND)
  result.samples = quiet & result.samples & quiet


func height(wave: Wave, places: openArray[Slice[int]]): float =
  ## Give height of voice in frames of sounds, as root of mean square.
  let samples = places.mapIt(Phrase(frames: it).samples(wave)).concat
  sqrt(samples.mapIt(float(it) * float(it)).sum / float(max(1, samples.len)))


func join(wave, few: Wave; splice: Splice): Wave =
  ## Put words of recording into wave, at level of words beside them.
  let
    level = few.height(splice.voiced)
    share = float32(if level > 0: wave.height(splice.beside) / level else: 1)
  if splice.before.len > 0: result.samples.add wave.cut(splice.before, true, false)
  result.samples.add few.cut(splice.own, splice.before.len == 0, false).mapIt(it * share)
  if splice.after.len > 0: result.samples.add wave.cut(splice.after, false, true)


proc splice*(reading: var Reading; waves: openArray[Wave]; hear: Hear; said: seq[Said]):
    seq[Splice] =
  ## Put words of these recordings into reading of text, one after other, and say which ones.
  ##   Later one can take place of earlier one, as reading that speaker gave last.
  ##   Cost: model hears each recording, then joined reading once.
  ##     Each recording also takes path through whole text, and short one for each word taken.
  var (wave, scores) = (reading.wave, reading.scores)
  for recording in waves:
    let few = recording.surround.hearBest(hear, said.splitSaid)
    result.add scores.findSplice(few.scores, said, few.span)
    if result[^1].taken.len == 0: continue
    wave = wave.join(few.wave, result[^1])
    scores = scores[result[^1].before] & few.scores[result[^1].own] & scores[result[^1].after]
  if result.allIt(it.taken.len == 0): return
  reading.renew(wave, hear)

  # Tell where words start, since later join can move earlier one.
  let
    words = said.spansWord
    places = reading.scores.align(said.mapIt(it.reading)).places
  for own in result.mitems:
    if own.taken.len > 0 and places.len > 0:
      own.time = places[words[own.taken.a].a].a * MILLISECONDS_FRAME
