## Read text of lojban as readings of its sounds, word by word.
##   Diphthong is vowel and then glide, as model hears it, so `ai` gives two readings (3.4).
##   `i` or `u` right before vowel is glide too, as in `ie` and in `uinai`.
##   Capital marks stress alone (3.9), and period and comma make no sound (3.3).
##   Each reading keeps its word, so slip can be named by it (`slips.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strutils

from ricysoho import DIPHTHONGS
import ../../src/tsicrepu
import ./readings


const LETTERS_VOWEL = {'a', 'e', 'i', 'o', 'u', 'y'}  ## List letters that glide may stand before.

type  #  Define parts of text.
  Unit* = object  ## Define what mouth says at once: letter, diphthong or glide.
    letters*: string
    readings*: seq[int]
    is_glide*: bool

  Said* = object  ## Define one sound of text.
    reading*: int
    word*: int  ## Count words before its own.


func toUnits*(word: string): seq[Unit] =
  ## Split word into its units; letter that lojban lacks makes none.
  let word = word.toLowerAscii.multiReplace((".", ""), (",", ""))

  func reading(letter: char, role: static Role): int =
    ## Give reading of letter as glide or as sound of its own.
    Phone(role: role, sound: parseEnum[Sound]($letter)).reading

  var at = 0
  while at < word.len:
    let pair = word[at..<min(at+2, word.len)]
    if pair in DIPHTHONGS:
      result.add Unit(
        letters: pair, readings: @[pair[0].reading(Role.Plain), pair[1].reading(Role.Glide)])
      at += 2
      continue
    let is_glide = pair.len == 2 and pair[0] in {'i', 'u'} and pair[1] in LETTERS_VOWEL
    if is_glide:
      result.add Unit(letters: $pair[0], readings: @[pair[0].reading(Role.Glide)], is_glide: true)
    elif pair[0] in {'a'..'z', '\''} - {'h', 'q', 'w'}:
      result.add Unit(letters: $pair[0], readings: @[pair[0].reading(Role.Plain)])
    inc at


func words*(text: string): seq[string] =
  ## Give words of text, without pauses that it writes.
  for word in text.split({' ', '.'}):
    if word.len > 0: result.add word


func toSaid*(text: string): seq[Said] =
  ## Give each sound of text with its word.
  for i, word in text.words:
    for unit in word.toUnits:
      for reading in unit.readings: result.add Said(reading: reading, word: i)


func joinSaid*(texts: openArray[seq[Said]]): seq[Said] =
  ## Join sounds of texts as one text, whose words count on from text to text.
  for said in texts:
    let words = if result.len == 0: 0 else: result[^1].word + 1
    for sound in said: result.add Said(reading: sound.reading, word: words + sound.word)
