## Hold that passage has each pair of sounds that word of lojban can hold, and no idle sentence.
##   Pairs come from CLL and from parser, never from passage, so one that it lacks shows here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, sets, strutils, tables, unittest]

import ricysoho
import ricysoho/samples
import ../../app/teaching/[passage, texts]
import ../../src/tsicrepu
import ./[pairs, scorer, speaker]


const  #  Fix letters of each kind, and count of pairs.
  VOWELS = "aeiouy"
  CONSONANTS = "bcdfgjklmnprstvxz"  ## List consonants of 3.1 but `'`, which joins two vowels.
  DIPHTHONGS =
      ["ai", "ei", "oi", "au", "ia", "ie", "ii", "io", "iu", "ua", "ue", "ui", "uo", "uu"]
    ## List diphthongs of 3.4, but `iy` and `uy`, which only names hold.
  PAIRS = 423  ## Count pairs that words can hold.


func pairsPermitted(): HashSet[string] =
  ## List each pair of sounds that word can hold.
  for consonant in CONSONANTS:
    for vowel in VOWELS:
      result.incl consonant & vowel
      result.incl vowel & consonant
    for other in CONSONANTS:
      if isPairPermissible(consonant, other): result.incl consonant & other  # 3.6
  for vowel in VOWELS[0..^2]:
    for other in VOWELS[0..^2]: result.incl vowel & "'" & other  # 3.5
  result.incl "y'y"  # 3.5, i.e. name of `'` itself.
  for diphthong in DIPHTHONGS: result.incl diphthong  # 3.4

func pairs(text: string): HashSet[string] =
  ## List each pair of sounds that words of text hold.
  for word in text.words:
    for place in word.placesPair: result.incl word[place]



suite "Internal: Passage":
  test "Passage after title is tale that lojban projects share, word for word":
    check PASSAGE[1..^1].text.splitWhitespace == TEXT_TALE.splitWhitespace


  test "Passage holds each pair of sounds that word can hold, and no other":
    let permitted = pairsPermitted()
    check permitted.len == PAIRS
    check permitted - PASSAGE.text.pairs == initHashSet[string]()
    check PASSAGE.text.pairs - permitted == initHashSet[string]()


  test "Each sentence after title holds pair that no other one holds":
    for i, sentence in PASSAGE:
      if i == 0: continue  # Title names story, and is there for sense alone.
      checkpoint sentence.text
      let rest = PASSAGE[0..<i] & PASSAGE[i+1..^1]
      check sentence.text.pairs - rest.text.pairs != initHashSet[string]()


  test "Printed passage gives place, text and meaning of each sentence":
    let lines = PASSAGE.toPage.splitLines
    check lines.len == 4 * PASSAGE.len  # Three lines of each, then empty one.
    for at, sentence in PASSAGE:
      check lines[4*at ..< 4*at+4] ==
          @[at.spellPlace, "  " & sentence.text, "  " & sentence.meaning, ""]
      check sentence.meaning.len > 0


  test "Title stands before sentence 1, in each span of places":
    let last = PASSAGE.high
    for (span, words) in {
      0..0: "title",
      1..1: "sentence 1",
      5..5: "sentence 5",
      0..1: "title and sentence 1",
      0..4: "title and sentences 1 to 4",
      3..last: "sentences 3 to " & $last,
      1..last: "all " & $last & " sentences",
      0..last: "title and all " & $last & " sentences",
    }:
      check span.spellSpan == words


  test "Parser reads each sentence, and whole passage":
    for sentence in PASSAGE:
      checkpoint sentence.text
      check sentence.text.readText.is_read
    check PASSAGE.text.readText.is_read


  test "Each word stands in lists of parser, or is built from words that do":
    for word in PASSAGE.text.words:
      checkpoint word
      let reading = word.readWord
      check reading.is_word
      if reading.is_word:
        check reading.selmaho.isSome or reading.tanru.parts.allIt(it.is_listed)


  test "Passage read without error is right in each pair":
    let heard = PASSAGE.text.toHeards.toLeaves.toText
    check heard.score(PASSAGE.text)[Right] == PASSAGE.text.letters.len
    for pair, score in heard.scorePairs(PASSAGE.text):
      checkpoint pair
      check score.right == score.said


  test "Sound that is not right spoils pairs that hold it, and no other pair":
    for (heard, spoiled) in {
      "mi na jimpe": @[],
      "mi na jim?e": @["mp", "pe"],
      "mi na jinpe": @["im", "mp"],
      "mi a jimpe": @["na"],
      "?mi na jimpe": @[],
    }:
      checkpoint heard
      let scores = heard.scorePairs("mi na jimpe")
      check toSeq(scores.keys) == ["mi", "na", "ji", "im", "mp", "pe"]
      for pair, score in scores: check (score.right < score.said) == (pair in spoiled)


  test "Pair counts each time that it is said":
    let scores = scorePairs("co'o co?o", "co'o co'o")
    check scores["co"] == PairScore(right: 2, said: 2)
    check scores["o'o"] == PairScore(right: 1, said: 2)
