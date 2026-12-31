## Test shown words: each text in English says what `GLOSSARY.md` calls thing.

{.experimental: "strictFuncs".}

import std/[strutils, unittest]

import ./shown
import ../../src/tailor


const
  RETIRED = ["act", "acts", "hand", "hands", "media", "medium", "part", "parts"]
    #  List words that glossary avoids, and that no text here needs in plain sense but those below.
    #    `go` is left out, since arrows and lines go somewhere too; drive holds `activation`.
  PLAIN = ["A line under each part", "What each bar says of its part"]
    #  List texts of sample settings, which speak of parts of sentence.


suite "Internal: Shown words":
  test "no text says word that glossary avoids":
    var count = 0
    for words in textsShown():
      let text = words[Language.English]
      checkpoint text
      var bare = text
      for plain in PLAIN: bare = bare.replace(plain, "")
      for word in bare.toLowerAscii.split(AllChars - Letters):
        check word notin RETIRED
        inc count
    check count > 500  # Texts are read, and list is not empty.
