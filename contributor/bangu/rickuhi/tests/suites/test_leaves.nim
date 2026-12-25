## Hold what tree of guessed words keeps of speech.
##   No authority numbers these laws, so suites take names of behaviour.
##   Leaves are made here from text of `speaker.nim`, with time and chance that count up.
##     Cost: no leaf here is one that `tsicrepu` wrote, and `PROVENANCE.md` gives run on those.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils, unittest]

import ricysoho

import ../../src/rickuhi
import ./speaker


const  #  Fix leaves, and floors of what they reach.
  MILLISECONDS = 100  ## Give each syllable as long.
  SHARE_PASSAGES = 3  ## Take one speech of as many, since search of each takes tenth of second.
  COUNT_LEAVES_LEAST = 800  ## Require as many syllables under words; run gave 856.
  COUNT_CLEAR_LEAST = 700  ## Require as many words of clear speech; run gave 761.


func toLeaves(heard: string): seq[LeafSpeech] =
  ## Cut text heard into leaves, as `tsicrepu` cuts it: at comma, at pause and before clear `'`.
  for piece in heard.multiReplace((".", ",.,"), ("?'", "?,'")).split(','):
    if piece.len == 0: continue
    let at = result.len
    result.add LeafSpeech(
      kind:
        if piece == ".": KindSpeech.Pause
        elif '?' in piece: KindSpeech.Missing
        else: KindSpeech.Syllable,
      letters: piece, time_start: TimeSpeech(at * MILLISECONDS),
      time_finish: TimeSpeech((at + 1) * MILLISECONDS),
      stress: if piece == ".": none(ChanceSpeech) else: some(ChanceSpeech(at mod 101)),
      reasons: if '?' in piece: @[("Blend", ChanceSpeech(100))] else: @[]
    )


func placed(leaves: openArray[LeafSpeech]): seq[LeafSpeech] =
  ## Give leaves that parser keeps, since it drops pause right after other one.
  var heard = ""
  heard.addLeaves(leaves)


func bare(leaf: LeafSpeech): LeafSpeech =
  ## Give leaf without its bytes.
  result = leaf
  (result.start, result.finish) = (0, 0)


func letters(reading: ReadingMarked): seq[tuple[word: string, heard: seq[string]]] =
  ## List each word beside letters of its syllables, pauses left out.
  for at, occurrence in reading.occurrences:
    let leaves = reading.leaves[reading.spanLeaves(at)].filterIt(it.kind != KindSpeech.Pause)
    result.add (occurrence.text, leaves.mapIt(it.letters.toLowerAscii))



let  #  Hold speech and its guesses once, since search is slow part of suite.
  HABITS = texts(["CLL", "Wikipedia"]).initHabits
  LEAVES = block:
    var kept: seq[seq[LeafSpeech]]
    for at, speech in speeches(is_blurred = true, is_guessed = true):
      if at mod SHARE_PASSAGES == 0: kept.add speech.heard.toLeaves
    kept
  GUESSES = LEAVES.mapIt(HABITS.guesses(it))
  READINGS = block:
    var kept: seq[ReadingMarked]
    for at, leaves in LEAVES: kept.add leaves.mend(GUESSES[at])
    kept



suite "Tree of speech":
  test "Leaves give guesses of text that parser writes of them":
    for at, leaves in LEAVES:
      var heard = ""
      discard heard.addLeaves(leaves)
      check GUESSES[at] == HABITS.guesses(heard)


  test "Leaves of live speech can stop before sentence ends":
    let
      habits = initHabits(["mi klama li", "do klama li", "lo zarci"])
      leaves = "mi,KLA,ma,l?".toLeaves
    check habits.guesses(leaves, is_live = true)[^1].word == "li"
    check habits.guesses(leaves)[^1].word != "li"


  test "Tree reads guessed words, and nothing else":
    for at, reading in READINGS:
      check reading.occurrences.mapIt(it.text) == GUESSES[at].mapIt(it.word)
      var alone = reading
      alone.leaves = @[]
      check alone.toNif == GUESSES[at].toText.readTextMarked.toNif


  test "Each syllable stays as heard, once and in order, with bytes of its word":
    var count = 0
    for at, reading in READINGS:
      check reading.leaves.mapIt(it.bare) == LEAVES[at].placed.mapIt(it.bare)
      count += reading.leaves.len
      let text = GUESSES[at].toText
      for word, occurrence in reading.occurrences:
        for number in reading.spanLeaves(word):
          let leaf = reading.leaves[number]
          check text[leaf.start..<leaf.finish] == occurrence.text
      # Tree itself holds each of them, under some word.
      var held = 0
      for word in 0..reading.occurrences.high: held += reading.spanLeaves(word).len
      check held == reading.leaves.len
    checkpoint $count
    check count >= COUNT_LEAVES_LEAST


  test "Syllable stands under word that explains most of it":
    for at, reading in READINGS:
      let (leaves, guesses) = (LEAVES[at].placed, GUESSES[at])
      for word in 0..reading.occurrences.high:
        for number in reading.spanLeaves(word):
          let
            leaf = leaves[number]
            shares = guesses.mapIt((it.span.a..it.span.b).countIt(it in leaf.start..<leaf.finish))
          if shares.max > 0: check word == shares.maxIndex


  test "Clear speech gives each word its own syllables":
    var count = 0
    for (words, heard) in speeches(is_blurred = false):
      let
        leaves = heard.toLeaves
        guesses = HABITS.guesses(leaves)
      if guesses.mapIt(it.word) != words: continue
      for (word, letters) in leaves.mend(guesses).letters:
        check letters.join == word
        inc count
    check count >= COUNT_CLEAR_LEAST


  test "Syllable that two words share goes to one that explains more of it":
    for (heard, words) in [
      ("las,TU,zi", @[("la", @["las"]), ("stuzi", @["tu", "zi"])]),
      ("na,¿dj?im,pe", @[("na", @["na"]), ("jimpe", @["¿dj?im", "pe"])])
    ]:
      let
        leaves = heard.toLeaves
        guesses = initHabits(["na jimpe", "la stuzi"]).guesses(leaves)
      check leaves.mend(guesses).letters == words
    # Guess can hold sound that its word lacks, as search leaves edge between words open.
    let guesses = @[
      Guess(word: "na", span: 0..5, chance: 99), Guess(word: "jimpe", span: 6..12, chance: 99)
    ]
    check "na,¿dj?im,pe".toLeaves.mend(guesses).letters[1].heard == @["¿dj?im", "pe"]


  test "Pause, and syllable that no word explains, go to word before them":
    let
      leaves = ".mi,?,KLA,ma.do.".toLeaves
      guesses = @[
        Guess(word: "mi", span: 1..2, chance: 99), Guess(word: "klama", span: 6..11, chance: 99),
        Guess(word: "do", span: 13..14, chance: 99)
      ]
      reading = leaves.mend(guesses)
    check toSeq(0..2).mapIt(reading.leaves[reading.spanLeaves(it)].mapIt(it.letters)) ==
        @[@[".", "mi", "?"], @["KLA", "ma", "."], @["do", "."]]


  test "Word whose sounds were all lost holds no syllable":
    let
      leaves = "mi,KLA,ma".toLeaves
      guesses = @[
        Guess(word: "mi", span: 0..1, chance: 99), Guess(word: "ca", span: 3..2, chance: 9),
        Guess(word: "klama", span: 3..8, chance: 99)
      ]
    check leaves.mend(guesses).letters ==
        @[("mi", @["mi"]), ("ca", newSeq[string]()), ("klama", @["kla", "ma"])]


  test "Quotation holds syllables of each word in it":
    let
      leaves = "la'o,gy,mi,KLA,ma,gy".toLeaves
      guesses = @[
        Guess(word: "la'o", span: 0..3, chance: 99), Guess(word: "gy", span: 5..6, chance: 99),
        Guess(word: "mi", span: 8..9, chance: 99), Guess(word: "klama", span: 11..16, chance: 99),
        Guess(word: "gy", span: 18..19, chance: 99)
      ]
      reading = leaves.mend(guesses)
      text = guesses.toText
    check reading.occurrences.len < guesses.len
    check reading.leaves.mapIt(text[it.start..<it.finish]) ==
        @["la'o", "gy", "mi", "klama", "klama", "gy"]
    check toSeq(0..reading.occurrences.high).mapIt(reading.spanLeaves(it).len).foldl(a + b) ==
        reading.leaves.len


  test "Speech without word gives tree without leaf":
    for heard in ["", ".", "?"]:
      let reading = heard.toLeaves.mend([])
      check reading.occurrences.len == 0
      check reading.leaves.len == 0


  test "Repairs and antecedents pass over syllables":
    for at, reading in READINGS:
      let text = GUESSES[at].toText
      check text.faults(reading.toNif) == text.faults(text.readTextMarked.toNif)
      check reading.toNif.references == text.readTextMarked.toNif.references
