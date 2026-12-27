## Replicate phonetic symbols of CLL chapter 3, letter by letter.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils, unittest]

import ../../src/tsicrepu


const  #  Hold table of 3.2 as CLL prints it, apart from lists declared in library.
  TABLE_LETTERS = {
    "'": "h", ".": "ʔ", "a": "a ɑ", "b": "b", "c": "ʃ ʂ", "d": "d", "e": "ɛ e", "f": "f ɸ",
    "g": "ɡ", "i": "i", "j": "ʒ ʐ", "k": "k", "l": "l", "m": "m", "n": "n", "o": "o ɔ", "p": "p",
    "r": "r ɹ ɾ ʀ", "s": "s", "t": "t", "u": "u", "v": "v β", "x": "x", "y": "ə", "z": "z",
  }
    ## List symbols of each letter; syllabic ones are two symbols, so they stand apart.


func listed(symbols: openArray[(Sound, string)]): seq[string] =
  ## List each symbol of one list.
  for (_, line) in symbols: result.add line.splitWhitespace



suite "Chapter 3":
  test "Section 3.2":
    for (letter, symbols) in TABLE_LETTERS:
      for symbol in symbols.splitWhitespace:
        let phone = symbol.toPhone
        check phone.role == Role.Plain and $phone.sound == letter  # 3.2
    for symbol in ["ʰ", "ː", "̩"]:
      check symbol.toPhone.role == Role.Silent  # 3.2: aspirated, long and syllabic say no more.


  test "Section 3.4":
    check "j".toPhone.role == Role.Glide and "j".toPhone.sound == Sound.I  # 3.4
    check "w".toPhone.role == Role.Glide and "w".toPhone.sound == Sound.U  # 3.4


  test "Section 3.8":
    for symbol in ["ɪ", "ɨ", "ʊ", "ʏ"]:
      check symbol.toPhone.role != Role.Plain  # 3.8


  test "Section 3.10":
    check "æ".toPhone.role == Role.Foreign and "æ".toPhone.kind == Foreign.Vowel  # 3.10
    check "ŋ".toPhone.sound == Sound.N  # 3.10
    check "θ".toPhone.sound == Sound.Apostrophe  # 3.10



suite "Internal: Phones":
  test "Each symbol stands in one list alone, and symbol of none is foreign consonant":
    let symbols = SYMBOLS_PLAIN.listed & SYMBOLS_GLIDE.listed & SYMBOLS_SILENT.splitWhitespace &
        SYMBOLS_VOWEL_FOREIGN.splitWhitespace
    check symbols.deduplicate.len == symbols.len
    check SYMBOLS_PLAIN.mapIt(it[0]) == Sound.toSeq.filterIt(it notin SOUNDS_DIPHTHONG)
    for symbol in ["ð", "ǃ", "q", "ɲ", "ç", "χ", ""]:
      check symbol.toPhone.role == Role.Foreign and symbol.toPhone.kind == Foreign.Consonant
    check "ʌ".toPhone.role == Role.Foreign and "ʌ".toPhone.kind == Foreign.Vowel


  test "Chance of sound is that of its symbols together, glide or not":
    var shares = Shares()
    for symbol in ["i", "j", "ɪ", "e", "æ", "ð", "ː"]: shares.add(symbol.toPhone, 0.125)
    check shares.share(Sound.I) == 0.375 and shares.glide[Sound.I] == 0.25
    check shares.best == Sound.I
    check shares.foreign == [Foreign.Consonant: 0.125'f32, Foreign.Vowel: 0.125'f32]
    check shares.silent == 0.125
