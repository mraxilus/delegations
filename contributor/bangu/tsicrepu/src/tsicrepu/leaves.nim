## Gather sounds heard into leaves: syllables, missing syllables and pauses.
##   Authority is `The Complete Lojban Language` (CLL), 3.3 and 3.9.
##   Leaves hold what was heard, and mark what was not heard clearly: no word and no correction.
##     Sound nobody can make out stays unclear, and other projects of `bangu` fill it.
##       Its likeliest sound stands between marks, as `¿e?`, since Architect ruled so (#918D9).
##       So reader never takes guess for clear sound, and may drop it.
##     Wrong sound stays wrong too: parser marks it, and arborist mends tree.
##   Leaf settles once next nucleus or pause comes, since consonants before it may close syllable.
##     Leaf that settled never changes, so live reader takes each as it comes.
##     Cost: each syllable waits for next one, or for pause.
##   Unclear sound makes its syllable missing, and clear sounds around it stay in its letters.
##     Listener often tells vowel from consonant where it cannot tell which one.
##       So unclear vowel is nucleus, and unclear consonant stands beside one.
##     Pair with unclear consonant opens next syllable, since nothing says that it may not.
##   Syllable holds chance of its stress, as Architect ruled (#919D6), so that arborist may move it.
##     It is capital whole where chance reaches `STRESS_CLEAR`, as 3.1 finds easiest to read.
##     Nucleus alone shows stress, clear or not, so syllable that lacks one holds no chance.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, sequtils, strutils]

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
    stress*: Option[Percent]  ## Give chance that speaker stressed nucleus, where audio tells.
    case is_clear*: bool
    of true: sound*: Sound
    of false:
      chances*: Chances  ## Give chance of each reason that sound is unclear.
      guess*: Option[Sound]
        ## Name likeliest sound, which is often wrong; none where that is glottal stop.
      as_nucleus*: bool  ## Take sound as vowel, which makes syllable, and as consonant else.

  KindLeaf* {.pure.} = enum  ## Define kinds of leaf.
    Syllable, Missing, Pause

  Leaf* = object  ## Define one leaf of tree: letters, place in text, and time in audio.
    kind*: KindLeaf
    letters*: string  ## Spell sounds of leaf, each unclear one between its marks (`spell`).
    start*, finish*: int  ## Give bytes of text that leaf spans, as parser counts them.
    time_start*, time_finish*: Moment
    stress*: Option[Percent]  ## Give chance of stress, where syllable has nucleus that tells.
    chances*: Chances  ## Give chance of each reason, for missing syllable alone.

  Collector* = object  ## Define gatherer of one speech, open until `finish` closes it.
    heards: seq[Heard]  ## Keep sounds of syllable that has not settled.
    kind_prev: KindLeaf = KindLeaf.Pause  ## Keep kind of leaf before next one.
    at: int = 0  ## Count bytes of text given before.
    time_finish: Moment = Moment(0)  ## Keep time where last sound finished.

const  #  Fix how letters show what is unclear, and what is stressed.
  MARK_UNCLEAR* = '?'  ## Mark unclear sound in letters; CLL gives it no sound (3.1).
  MARK_GUESS* = "¿"  ## Open guess of unclear sound, which `MARK_UNCLEAR` closes (#918D9).
  SOUNDS_MOST = 20  ## Bound sounds that wait for next vowel; words hold far fewer (3.7).
  STRESS_CLEAR* = Percent(60)
    ## Fix least chance of stress that makes capitals (`PROVENANCE.md`, Stress).


func `==`*(a, b: Moment): bool {.borrow.}
func `$`*(moment: Moment): string {.borrow.}


func toChances*(weights: array[Reason, float]): Chances =
  ## Convert weights to whole percents, 100 in all; weights should hold some above 0.
  ##   Percents lost to rounding go to reasons that lost most of one.
  let total = weights.sum
  doAssert total > 0, "Some reason should have weight; got `" & $weights & "`."
  var lost: array[Reason, float]
  for reason in Reason:
    let share = 100 * weights[reason] / total
    result[reason] = int(share)
    lost[reason] = share - float(int(share))
  while result.sum < 100:
    let most = Reason(lost.maxIndex)
    inc result[most]
    lost[most] = 0

func isStressed*(heard: Heard): bool = heard.stress.get(Percent(0)) >= STRESS_CLEAR
  ## Tell whether stress of sound is clear.


func isNucleus*(heard: Heard): bool =
  ## Tell whether sound makes syllable: vowel or diphthong, made out or not.
  ##   Exported for `hearing.nim` and `tests/suites/speaker.nim`: both give stress to nuclei alone.
  if heard.is_clear: heard.sound in SOUNDS_NUCLEUS else: heard.as_nucleus

func isApostrophe(heard: Heard): bool = heard.is_clear and heard.sound == Sound.Apostrophe
  ## Tell whether sound is clear apostrophe.


func countCoda(cluster: openArray[Heard]): int =
  ## Count sounds between two nuclei that close syllable before them (3.9).
  ##   Apostrophe is syllable break itself, so it opens next syllable.
  ##   Pair opens next syllable whole where it may open word, and is divided otherwise.
  ##   Triple is divided between first and second.
  ##   Longer cluster has no rule in 3.9, and stands in names alone.
  ##     Next syllable then takes longest tail whose every pair may open word.

  func isInitial(a, b: Heard): bool =
    ## Tell whether pair may open word; unclear sound of pair rules nothing out.
    not a.is_clear or not b.is_clear or isPairInitial(($a.sound)[0], ($b.sound)[0])

  for i, heard in cluster:
    if heard.isApostrophe: return i
  case cluster.len
  of 0, 1: result = 0
  of 2: result = if isInitial(cluster[0], cluster[1]): 0 else: 1
  of 3: result = 1
  else:
    result = cluster.high
    while result > 0 and isInitial(cluster[result-1], cluster[result]): dec result


func spell(heards: openArray[Heard]): string =
  ## Spell sounds of one syllable, and guess of each unclear one between marks, as `¿e?`.
  ##   Neighbours share one pair of marks, as `¿dj?`, since reader takes each letter for sound.
  ##     Two whose letters meet as diphthong stand apart, as `¿a?¿i?` and `¿ia?¿i?` (3.5).
  ##   Unclear sound with no guess is `?` alone.
  var prev = ""  # Letters of guess that last mark closes, right before sound.
  for heard in heards:
    if heard.is_clear:
      result.add $heard.sound
      prev = ""
      continue
    let guess = if heard.guess.isSome: $heard.guess.get else: ""
    if guess.len > 0:
      let is_shared = prev.len > 0 and not SOUNDS_DIPHTHONG.anyIt($it == prev[^1] & guess[0])
      if is_shared: result.setLen(result.len - 1) else: result.add MARK_GUESS
      result.add guess
    result.add MARK_UNCLEAR
    prev = guess


func settle(collector: var Collector, count: int): Leaf =
  ## Settle first sounds kept as one leaf, at its place in text.
  ##   Comma parts it from syllable before (3.3), but apostrophe parts two syllables itself (3.9).
  let heards = collector.heards[0..<count]
  collector.heards = collector.heards[count..^1]
  result = Leaf(
    kind: if heards.allIt(it.is_clear): KindLeaf.Syllable else: KindLeaf.Missing,
    letters: heards.spell,
    time_start: heards[0].time_start,
    time_finish: heards[^1].time_finish
  )
  var weights: array[Reason, float]
  for heard in heards:
    if not heard.is_clear:
      for reason in Reason: weights[reason] += float(heard.chances[reason])
    if heard.isNucleus: result.stress = heard.stress  # Syllable has one nucleus at most.
  if result.kind == KindLeaf.Missing: result.chances = weights.toChances
  if heards.anyIt(it.isNucleus and it.isStressed): result.letters = result.letters.toUpperAscii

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
  ##   Sounds with no vowel after them settle by `SOUNDS_MOST`, so storage stays bounded.
  if not heard.is_clear:
    doAssert heard.chances.sum == 100,
      "Chances of unclear sound should be 100 in all; got `" & $heard.chances.sum & "`."
    doAssert heard.guess != some(Sound.Pause),
      "Guess should be no pause, since its period in text would claim one."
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
      let coda = collector.heards[nuclei[0]+1..^1].countCoda
      result.add collector.settle(nuclei[0] + 1 + coda)
  collector.heards.add heard
  if collector.heards.len == SOUNDS_MOST: result.add collector.settle(SOUNDS_MOST)


func pause*(collector: var Collector): seq[Leaf] =
  ## Close speech with pause, since silence follows last sound (3.3).
  ##   Speech with no sound gives no leaf, and next speech stands behind this one in text.
  if collector.heards.len == 0 and collector.at == 0: return
  let time = collector.time_finish
  collector.gather(
    Heard(is_clear: true, sound: Sound.Pause, time_start: time, time_finish: time)
  )


func finish*(collector: var Collector): seq[Leaf] =
  ## Close last speech with pause, i.e. `pause`; collector is then as new.
  result = collector.pause
  collector = Collector()


func toLeaves*(heards: openArray[Heard]): seq[Leaf] =
  ## Convert whole speech to leaves, i.e. each `gather`, then `finish`.
  var collector = Collector()
  for heard in heards: result.add collector.gather(heard)
  result.add collector.finish
