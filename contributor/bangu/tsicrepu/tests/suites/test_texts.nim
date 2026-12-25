## Hold that text reads as sounds that speaker of suites gives it (3.4, 3.5).
##   That speaker is written apart, and names each diphthong as one sound (`speaker.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils, unittest]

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
