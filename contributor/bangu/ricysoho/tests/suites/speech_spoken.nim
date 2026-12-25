## tavla lo jboselci'a ta'i lo nu da'i la tsicrepu cu ciska lo se tirna
##   .i lo cipra pe lo pezli pe lo nu tavla cu tcidu le se tavla
##   .i ro brivla cu basna le slaka poi lidne le romoi slaka to `CLL 3.9` toi
##   .i lo denpa cu zvati lo stuzi poi `CLL 4.9` cu nitcu lo denpa bu'u ke'a
##
## ni'o lo korbi be lo slaka cu mapti `CLL 3.9`
##   .i pa zunsna cu krasi lo bavla'i slaka
##   .i lo zunsna remei cu krasi lo bavla'i slaka va'o lo nu le remei cu ka'e krasi lo valsi
##   .i lo zunsna cimei cu se fendi ba le pamoi zunsna
##
## ni'o jdima fa lo nu le se tavla cu prane
##   .i no sance cu jitfa
##   .i lo nu basna cu drani ro roi
##   .i lo fatci nu tavla cu frica le re da

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import ../../src/ricysoho/[clusters, forms, prose, speech, stream, tanru]


type  # lo klesi pe lo se tavla
  WordSpoken* = object
    ## pa valsi poi lo tavla cu bacru ke'a
    text*: string
    leaves*: Slice[int]  ## lo namcu pe ro slaka pe le valsi
    is_clear*: bool  ## lo du'u ro sance pe le valsi cu klina

  Spoken* = object
    ## lo se tavla pe pa selci'a
    text*: string  ## lo selci'a poi ro pezli cu zvati ke'a
    leaves*: seq[LeafSpeech]
    words*: seq[WordSpoken]


const  # lo stodi pe lo se tavla
  MILLISECONDS_SYLLABLE = 200  ## lo temci pe ro slaka
  VOWELS_SPOKEN = {'a', 'e', 'i', 'o', 'u', 'y'}
  GUESSES_VOWEL = "aeiou"  ## lo smadi be lo karsna
  GUESSES_CONSONANT = "bdgklmnst"  ## lo smadi be lo zunsna
  REASONS: seq[ReasonSpeech] = @[("savru", 60), ("smaji", 40)]  ## lo krinu pe ro claxu slaka


func startsSyllables(letters: string, nuclei: openArray[Slice[int]]): seq[int] =
  ## dunda lo stuzi poi ro slaka cu krasi bu'u ke'a to `CLL 3.9` toi
  result.add 0
  for k in 1 ..< nuclei.len:
    let
      # lo zunsna poi zvati lo jbini be re karsna
      (first, last) = (nuclei[k - 1].b + 1, nuclei[k].a)
      apostrophe = letters.find('\'', first, last)
      count = last - first
    result.add:
      if apostrophe >= 0 and apostrophe < last: apostrophe
      elif count < 2: first
      elif count == 2: first + ord(not isPairInitial(letters[first], letters[first + 1]))
      elif count == 3: first + 1
      else: last - 1


func addStretch[R](
    spoken: var Spoken, words: openArray[Occurrence], rate: float, rng: var R
) =
  ## jmina lo slaka pe lo valsi poi no denpa cu zvati lo jbini be ke'a
  ##   .i `rate` jdice lo cumki be lo nu pa sance cu na klina
  mixin rand, sample
  var
    letters = ""
    nuclei: seq[Slice[int]]
    stressed: seq[int]  # lo karsna poi se basna
    spans: seq[Slice[int]]  # lo lerfu pe ro valsi
  for word in words:
    var counted: seq[int]
    for nucleus in word.text.nuclei(word.reading.kind, word.breaks):
      nuclei.add nucleus.a + letters.len .. nucleus.b + letters.len
      if word.text[nucleus.a] != 'y': counted.add nuclei.high
    let is_stressing = word.reading.kind in {Kind.Gismu, Kind.Lujvo, Kind.Fuhivla} or
      (word.reading.kind == Kind.Cmene and counted.len > 1)
    if is_stressing: stressed.add counted[^2]
    spans.add letters.len ..< letters.len + word.text.len
    letters.add word.text
  let starts = letters.startsSyllables(nuclei)
  var are_clear = newSeqWith(words.len, true)
  for k in 0 ..< starts.len:
    let finish = (if k < starts.high: starts[k + 1] else: letters.len)
    var
      leaf = LeafSpeech(
        kind: KindSpeech.Syllable, stress: some(ChanceSpeech(if k in stressed: 90 else: 10)),
        time_start: TimeSpeech(spoken.leaves.len * MILLISECONDS_SYLLABLE),
        time_finish: TimeSpeech((spoken.leaves.len + 1) * MILLISECONDS_SYLLABLE),
      )
      at = starts[k]
    while at < finish:
      let
        is_vowel = letters[at] in VOWELS_SPOKEN
        size = (if at == nuclei[k].a: nuclei[k].len else: 1)
      if rng.rand(1.0) >= rate: leaf.letters.add letters[at ..< at + size]
      else:
        # lo xadba be lo claxu sance cu ponse lo smadi
        let guess = $rng.sample(if is_vowel: GUESSES_VOWEL else: GUESSES_CONSONANT)
        leaf.letters.add (if rng.rand(1) == 0: "¿" & guess & "?" else: "?")
        leaf.kind = KindSpeech.Missing
        leaf.reasons = REASONS
        for w in 0 ..< spans.len:
          if at in spans[w]: are_clear[w] = false
      at += size
    if k in stressed: leaf.letters = leaf.letters.toUpperAscii
    spoken.leaves.add leaf
  let base = spoken.leaves.len - starts.len
  for w in 0 ..< words.len:
    let inside = toSeq(0 ..< starts.len).filterIt(starts[it] in spans[w])
    spoken.words.add WordSpoken(
      text: words[w].text, leaves: base + inside[0] .. base + inside[^1], is_clear: are_clear[w],
    )


func speak*[R](text: string, rate: float, rng: var R): Option[Spoken] =
  ## tavla pa selci'a
  ##   .i no da va'o lo nu le genturfa'i cu to'e curmi le selci'a kei .a lo nu le selci'a cu vasru
  ##       lo na'e lojbo .a lo namcu lerfu
  ##   .i pilno lo cupra be lo cunyna'u be'o poi `std/random` dunda ke'a le cipra
  let reading = text.readText
  if not reading.is_read or reading.occurrences.len == 0: return
  if reading.occurrences.anyIt(not it.reading.is_word or it.sign.isSome): return
  var
    spoken: Spoken
    first = 0
  for w in 1 .. reading.occurrences.len:
    if w < reading.occurrences.len and reading.occurrences[w].pause == Pause.Absent: continue
    spoken.addStretch(reading.occurrences[first ..< w], rate, rng)
    let time = TimeSpeech(spoken.leaves.len * MILLISECONDS_SYLLABLE)
    spoken.leaves.add LeafSpeech(
      kind: KindSpeech.Pause, letters: ".", time_start: time, time_finish: time,
    )
    first = w
  spoken.leaves = spoken.text.addLeaves(spoken.leaves)
  some(spoken)
