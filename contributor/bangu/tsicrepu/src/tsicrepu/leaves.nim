## Gather sounds heard into leaves: syllables, missing syllables and pauses.
##   Authority is `The Complete Lojban Language` (CLL), 3.3 and 3.9.
##   Leaves hold what was heard and nothing else: no word, no guess and no correction.
##     Sound nobody can make out stays unclear, and other projects of `bangu` fill it.
##     So wrong sound stays wrong too: parser marks it, and arborist mends tree.
##   Leaf settles once next nucleus or pause comes, since consonants before it may close syllable.
##     Leaf that settled never changes, so live reader takes each as it comes.
##     Cost: each syllable waits for next one, or for pause.
##   Unclear sound counts as nucleus, so it makes syllable that is missing.
##     Clear consonants around it stay in its letters, by rules of any syllable.
##     Cost: consonant nobody made out counts as one syllable too many.
##   Stressed syllable is capital whole, as 3.1 finds easiest to read.
##     Stress of unclear nucleus is lost, since nothing here holds it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, sequtils, strutils]

from ricysoho import isPairInitial  # Parser holds table of 3.7, so nothing here copies it.
import ./sounds


type  #  Define what is heard, and what is gathered from it.
  Moment* = distinct int  ## Define time in milliseconds from start of audio, apart from byte.

  Reason* {.pure.} = enum  ## Define causes that can hide sound from listener.
    Blend  ## Name sound between two sounds of lojban.
    Cut  ## Name audio that lost part of sound.
    Foreign  ## Name sound that lojban lacks.
    Noise  ## Name other sound over voice.
    Quiet  ## Name voice too quiet to make out.

  Percent* = range[0..100]  ## Define chance in whole percent, since reader of NIF reads integers.
  Chances* = array[Reason, Percent]  ## Define chance of each reason, 100 in all.

  Heard* = object  ## Define one sound as heard, clear or not.
    time_start*, time_finish*: Moment
    case is_clear*: bool
    of true:
      sound*: Sound
      is_stressed*: bool  ## Tell whether speaker stressed it; only nucleus shows stress.
    of false:
      chances*: Chances  ## Give chance of each reason that sound is unclear.

  KindLeaf* {.pure.} = enum  ## Define kinds of leaf.
    Syllable, Missing, Pause

  Leaf* = object  ## Define one leaf of tree: letters, place in text, and time in audio.
    kind*: KindLeaf
    letters*: string  ## Spell sounds of leaf, with `MARK_UNCLEAR` for unclear one.
    start*, finish*: int  ## Give bytes of text that leaf spans, as parser counts them.
    time_start*, time_finish*: Moment
    chances*: Chances  ## Give chance of each reason, for missing syllable alone.

  Collector* = object  ## Define gatherer of one speech, open until `finish` closes it.
    heards: seq[Heard]  ## Keep sounds of syllable that has not settled.
    kind_prev: KindLeaf = KindLeaf.Pause  ## Keep kind of leaf before next one.
    at: int = 0  ## Count bytes of text given before.
    time_finish: Moment = Moment(0)  ## Keep time where last sound finished.

const MARK_UNCLEAR* = '?'  ## Mark unclear sound in letters; CLL gives it no sound (3.1).


func `==`*(a, b: Moment): bool {.borrow.}
func `$`*(moment: Moment): string {.borrow.}


func isNucleus(heard: Heard): bool = not heard.is_clear or heard.sound in SOUNDS_NUCLEUS
  ## Tell whether sound makes syllable: vowel, diphthong, or sound nobody made out.


func countCoda(cluster: openArray[Sound]): int =
  ## Count sounds between two nuclei that close syllable before them (3.9).
  ##   Apostrophe is syllable break itself, so it opens next syllable.
  ##   Pair opens next syllable whole where it may open word, and is divided otherwise.
  ##   Triple is divided between first and second.
  ##   Longer cluster has no rule in 3.9, and stands in names alone.
  ##     Next syllable then takes longest tail whose every pair may open word.
  func isInitial(a, b: Sound): bool = isPairInitial(($a)[0], ($b)[0])

  let at_apostrophe = cluster.find(Sound.Apostrophe)
  if at_apostrophe >= 0: return at_apostrophe
  case cluster.len
  of 0, 1: result = 0
  of 2: result = if isInitial(cluster[0], cluster[1]): 0 else: 1
  of 3: result = 1
  else:
    result = cluster.high
    while result > 0 and isInitial(cluster[result-1], cluster[result]): dec result


func settle(collector: var Collector, count: int): Leaf =
  ## Settle first sounds kept as one leaf, at its place in text.
  ##   Comma parts it from syllable before (3.3), but apostrophe parts two syllables itself (3.9).
  let heards = collector.heards[0..<count]
  collector.heards = collector.heards[count..^1]
  result = Leaf(
    kind: if heards.allIt(it.is_clear): KindLeaf.Syllable else: KindLeaf.Missing,
    time_start: heards[0].time_start,
    time_finish: heards[^1].time_finish
  )
  for heard in heards:
    if heard.is_clear: result.letters.add $heard.sound
    else:
      result.letters.add MARK_UNCLEAR
      result.chances = heard.chances
  if heards.anyIt(it.is_clear and it.is_stressed and it.sound in SOUNDS_NUCLEUS):
    result.letters = result.letters.toUpperAscii

  # Give leaf its place after comma, where one stands.
  let is_parted = collector.kind_prev != KindLeaf.Pause and
      not result.letters.startsWith($Sound.Apostrophe)
  result.start = collector.at + ord(is_parted)
  result.finish = result.start + result.letters.len
  collector.at = result.finish
  collector.kind_prev = result.kind


func gather*(collector: var Collector, heard: Heard): seq[Leaf] =
  ## Gather one sound, and give each leaf that it settles.
  ##   Pause settles syllable before it, and gives leaf of its own.
  ##   Pause right after pause gives none, since period has no length (3.3).
  if not heard.is_clear:
    doAssert heard.chances.sum == 100,
      "Chances of unclear sound should be 100 in all; got `" & $heard.chances.sum & "`."
  collector.time_finish = heard.time_finish
  if heard.is_clear and heard.sound == Sound.Pause:
    if collector.heards.len > 0: result.add collector.settle(collector.heards.len)
    if collector.at > 0 and collector.kind_prev == KindLeaf.Pause: return
    result.add Leaf(
      kind: KindLeaf.Pause,
      letters: $Sound.Pause,
      start: collector.at,
      finish: collector.at + 1,
      time_start: heard.time_start,
      time_finish: heard.time_finish
    )
    inc collector.at
    collector.kind_prev = KindLeaf.Pause
    return

  # Settle syllable before new nucleus, with consonants that close it.
  if heard.isNucleus:
    let nuclei = toSeq(collector.heards.low..collector.heards.high).filterIt(
      collector.heards[it].isNucleus
    )
    if nuclei.len > 0:
      let cluster = collector.heards[nuclei[0]+1..^1].mapIt(it.sound)
      result.add collector.settle(nuclei[0] + 1 + cluster.countCoda)
  collector.heards.add heard


func finish*(collector: var Collector): seq[Leaf] =
  ## Close speech with pause, since silence follows last sound (3.3).
  ##   Speech with no sound gives no leaf, and collector is then as new.
  if collector.heards.len > 0 or collector.at > 0:
    let time = collector.time_finish
    result = collector.gather(
      Heard(is_clear: true, sound: Sound.Pause, time_start: time, time_finish: time)
    )
  collector = Collector()


func toLeaves*(heards: openArray[Heard]): seq[Leaf] =
  ## Convert whole speech to leaves, i.e. each `gather`, then `finish`.
  var collector = Collector()
  for heard in heards: result.add collector.gather(heard)
  result.add collector.finish
