## Put words that speaker read again alone in place of same words of whole reading.
##   Speaker need not read whole sentence again where few words of it went wrong (#919).
##     Recording of few words says which ones it holds, by its best path (`findSentences`).
##     Where text holds same words twice, those that speaker said worst are meant.
##   Each word is weighed in both, as word that was said again in one reading is (`repeats.nim`).
##     Run of words that gains most is taken, so each recording brings two cuts at most.
##       Cost: word that was better in reading falls out where words on both sides of it gain more.
##     Share of clear sounds decides nothing here, since word of two sounds has none, half or all.
##   Words come at level of whole reading, since speaker can sit nearer to microphone now.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, sequtils]

import ../../src/tsicrepu
import ./[alignments, phrases, texts]
import ./repeats {.all.}


const NONE = 0 .. -1  ## Hold run of nothing.

type Splice* = object
  ## Define what became of one recording of few words.
  words*: Slice[int]  ## Give words of text that it holds.
  taken*: Slice[int]  ## Give those that stand in reading now; empty where none is better.
  weight*: float
    ## Say how much better those are than old ones, as natural logarithm, with `WEIGHT_LATER` for
    ##   each word; 0 where none is taken.
    ##   Model weighs both, and it can take wrong word for right one (`PROVENANCE.md`).
  before*, own*, after*: Slice[int]
    ## Give frames that stay: of reading before words, of recording, and of reading after words.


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


func findRun(gains: openArray[float]): tuple[run: Slice[int], weight: float] =
  ## Give run whose sum is greatest, or empty one of weight 0 where no gain is above 0.
  result.run = NONE
  var
    sum = 0.0
    first = 0
  for i, gain in gains:
    if sum <= 0: (sum, first) = (0.0, i)
    sum += gain
    if sum > result.weight: result = (first..i, sum)


func findSplice*(scores, scores_few: Scores; said: openArray[Said]; span: Slice[int]): Splice =
  ## Give frames of reading and of recording that holds few words, i.e. those in `span` of text.
  ##   Speech too short for its words gives none.
  let words = said.spansWord
  result = Splice(words: span, taken: NONE, before: NONE, own: NONE, after: NONE)
  if scores.len < said.len or scores_few.len < words[span.b].b - words[span.a].a + 1: return
  let
    readings = said.mapIt(it.reading)
    path_whole = scores.align(readings)
    whole = Pass(first: 0, places: path_whole.places)
    place = scores.findPlace(whole, said, span)
    sounds = words[place.a].a..words[place.b].b
    few = Pass(
      first: sounds.a, places: scores_few.align(readings[sounds]).places)
    gains = place.toSeq.mapIt(
      scores.weigh(whole, said, words[it]) - scores_few.weigh(few, said, words[it]) + WEIGHT_LATER)
    (run, weight) = gains.findRun
  (result.words, result.weight) = (place, weight)
  if run.len == 0: return
  result.taken = place.a+run.a..place.a+run.b

  # Cut recording in quiet beside words, where its other sounds fall out.
  let
    (first, last) = (words[result.taken.a].a, words[result.taken.b].b)
    (at, finish) = (first - few.first, last - few.first)
    opening = if at > 0: few.places[at-1].b else: -1
    closing = if finish < few.places.high: few.places[finish+1].a else: scores_few.len
  result.own = scores_few.edge(few.places[at].a, -1, opening)..
    scores_few.edge(few.places[finish].b, 1, closing)

  # Cut reading there too, by path of text without each of these words that speaker left out.
  #   Path of whole text would put their sounds into words beside them.
  var
    path = path_whole
    ats = toSeq(said.low..said.high)  # Give place in text of each sound of path.
  for word in result.taken:
    let
      ats_rest = ats.filterIt(it notin words[word])
      path_rest = scores.align(ats_rest.mapIt(readings[it]))
    if path_rest.score > path.score: (path, ats) = (path_rest, ats_rest)
  if first > 0:
    let other = if first < ats.len: path.places[first].a else: scores.len
    result.before = 0..scores.edge(path.places[first-1].b, 1, other)
  if last < said.high:
    let
      next = ats.find(last + 1)
      other = if next > 0: path.places[next-1].b else: -1
    result.after = scores.edge(path.places[next].a, -1, other)..scores.high


func height(wave: Wave, places: openArray[Slice[int]]): float =
  ## Give height of voice in frames of sounds, as root of mean square.
  let samples = places.mapIt(Phrase(frames: it).samples(wave)).concat
  sqrt(samples.mapIt(float(it) * float(it)).sum / float(max(1, samples.len)))


proc splice*(reading: var Reading; wave: Wave; hear: Hear; said: seq[Said]): Splice =
  ## Put words of this recording into reading of text, where they are better, and say which ones.
  ##   Recording of noise, or of other words, changes nothing, since its words weigh much.
  ##   Cost: model hears recording, then joined reading whole.
  let few = wave.hearBest(hear, said.splitSaid)
  result = reading.scores.findSplice(few.scores, said, few.span)
  if result.taken.len == 0: return

  # Raise words to level of reading, then join parts.
  let
    sounds = said.mapIt(it.reading)
    words = said.spansWord
    level = reading.wave.height(reading.scores.align(sounds).places)
    level_few = few.wave.height(few.scores.align(
      sounds[words[result.words.a].a..words[result.words.b].b]).places)
    share = float32(if level_few > 0: level / level_few else: 1)
  var joined: Wave
  if result.before.len > 0: joined.samples.add reading.wave.cut(result.before, true, false)
  joined.samples.add few.wave.cut(result.own, result.before.len == 0, false).mapIt(it * share)
  if result.after.len > 0: joined.samples.add reading.wave.cut(result.after, false, true)
  reading.renew(joined, hear)
