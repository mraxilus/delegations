## Hold scripts of letters to `Scripts.txt` of Unicode 18.0.0.

{.experimental: "strictFuncs".}

import std/[options, strutils, unicode, unittest]

import ../../src/glazier/scripts

const DIGEST = 0xe8324f48a58f8216'u64
  ## Hold FNV-1a of 64 bits over every code, each times eight with rank of its script added.
  ##   Rank is zero for sign and mark, and counts on for other script, Latin, Greek and Cyrillic.
  ##   Script outside repository read file by fontTools 4, and gave code that nobody assigned what
  ##       stands on both sides of it, or zero where those differ.



suite "Internal: Scripts":
  test "every code has the script that Unicode names":
    var digest = 0xcbf29ce484222325'u64
    for code in 0..0x10ffff:
      let
        script = Rune(code).script
        rank = if script.isNone: 0 else: ord(script.get) + 1
      digest = (digest xor uint64(code * 8 + rank)) * 0x100000001b3'u64
    check digest == DIGEST  # Scripts.txt.


  test "letters and signs of each kind have the script that they are known for":
    for (text, script) in {
      "aZéŁʰᴬﬀⅣ": some(Script.Latin), "αΩώΩ": some(Script.Greek), "бЖѣꙮ": some(Script.Cyrillic),
      "字あ한אبกԱ": some(Script.Common), "0 (÷×’—∧😀": none(Script), "\u0301": none(Script),
    }:
      for letter in text.runes:
        checkpoint $letter & " " & int32(letter).toHex
        check letter.script == script  # Scripts.txt: Common and Inherited are none here.
