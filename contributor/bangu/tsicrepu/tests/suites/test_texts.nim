## Hold that text reads as sounds that speaker of suites gives it (3.4, 3.5).
##   That speaker is written apart, and names each diphthong as one sound (`speaker.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils, unittest]

import ../../app/teaching/[passage, readings, texts]
import ../../src/tsicrepu
import ./speaker
from ./words import CMAVO, GISMU


const OPENING = {Sound.Ia..Sound.Uy}  ## List diphthongs whose glide comes first (3.4).


func readingsSpoken(word: string): seq[int] =
  ## Give readings of sounds that speaker of suites makes.
  for heard in word.toHeards:
    let letters = ($heard.sound).mapIt(parseEnum[Sound]($it))
    for i, letter in letters:
      let is_glide = letters.len == 2 and (i == 0) == (heard.sound in OPENING)
      result.add Phone(role: Role.Plain, sound: letter).reading +
          (if is_glide: Phone(role: Role.Glide, sound: letter).reading -
            Phone(role: Role.Plain, sound: letter).reading else: 0)



suite "Internal: Texts":
  test "Each word of parser and of passage reads as speaker says it":
    for word in GISMU & CMAVO & PASSAGE.text.words:
      checkpoint word
      check word.toUnits.mapIt(it.readings).concat == word.replace(".", "").readingsSpoken


  test "Units of word spell it whole":
    for word in GISMU & CMAVO & PASSAGE.text.words:
      check word.toUnits.mapIt(it.letters).join == word


  test "Capital, period and comma change no sound":
    check "LOJban.".toSaid == "lojban".toSaid
    check "mi,KLA,ma".toUnits == "miklama".toUnits


  test "Each sound knows its word":
    let said = "coi .ui mi".toSaid
    check said.mapIt(it.word) == @[0, 0, 0, 1, 1, 2, 2]


  test "Rule of 3.9 stresses vowel before last one of long word, and says nothing of others":
    for (text, vowels) in [
      ("klama", @[true, false]),
      ("cicyractu", @[false, true, false]),  # Syllable that holds `y` counts for nothing.
      ("xagrai", @[true, false]),  # Diphthong is one vowel.
      ("spageti", @[false, true, false]),  # Borrowed word follows rule too.
      ("KLAma", @[true, false]),  # Capital is no other letter.
      ("mi lojban .y'y. loda", @[]),  # Short word and name take stress anywhere.
    ]:
      checkpoint text
      let said = text.toSaid.filterIt(it.is_stressed.isSome)
      check said.mapIt(it.is_stressed.get) == vowels
      check said.allIt(it.reading.letter in ["a", "e", "i", "o", "u"])


  test "Joined texts keep stress of each sound, and count words on":
    let said = ["coi klama".toSaid, "gerku".toSaid].joinSaid
    check said == "coi klama gerku".toSaid


  test "Words of text, each as text of its own, join to same text":
    for text in ["coi", "lo klama cu xagrai", PASSAGE.text]:
      let said = text.toSaid
      check said.splitSaid.joinSaid == said
      check said.splitSaid == text.words.mapIt(it.toSaid)
      check said.spansWord.mapIt(it.len).foldl(a + b) == said.len


  test "Syllables of word spell it whole, and one that holds vowel stands in capitals":
    for (word, at, syllables) in [
      ("cifylisri", 5, "ci,fy,LI,sri"),  # Pair that may open word opens syllable (3.9).
      ("cakyrespa", 1, "CA,ky,re,spa"),
      ("nafxu'a", 4, "naf,XU'a"),
      ("xagrai", 5, "xa,GRAI"),  # Glide of diphthong stands in its syllable too.
      (".ue", 1, "UE"),
      ("kiau", 2, "KIA,u"),  # Glide takes vowel after it, and rest stands apart (3.5).
      ("klama", 0, "kla,ma"),  # Consonant takes no stress.
    ]:
      check word.toSyllables(at) == syllables
    for word in GISMU & CMAVO & PASSAGE.text.words:
      checkpoint word
      let said = word.toSaid
      for at in 0..said.high:
        let syllables = word.toSyllables(at)
        check syllables.replace(",", "").toLowerAscii == word.replace(".", "")
