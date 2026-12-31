## Read text of lojban as readings of its sounds, word by word.
##   Diphthong is vowel and then glide, as model hears it, so `ai` gives two readings (3.4).
##   `i` or `u` right before vowel is glide too, as in `ie` and in `uinai`.
##   Capital marks stress alone (3.9), and period and comma make no sound (3.3).
##   Each reading keeps its word, so slip can be named by it (`slips.nim`).
##   Rule of 3.9 tells where stress of long word falls, and parser tells which word is long.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, strutils]

from ricysoho import DIPHTHONGS, Kind, readWord
import ../../src/tsicrepu
import ./readings


const  #  Fix letters and words that rules name.
  LETTERS_VOWEL = {'a', 'e', 'i', 'o', 'u', 'y'}  ## List letters that glide may stand before.
  LETTERS_WEAK = {'y'}  ## List vowels whose syllable counts for nothing in rule of stress (3.9).
  KINDS_LONG = {Kind.Gismu, Kind.Lujvo, Kind.Fuhivla}
    ## List kinds of word whose stress rule fixes, i.e. brivla; name takes it anywhere (3.9).

type  #  Define parts of text.
  Unit* = object  ## Define what mouth says at once: letter, diphthong or glide.
    letters*: string
    readings*: seq[int]
    is_glide*: bool

  Said* = object  ## Define one sound of text.
    reading*: int
    word*: int  ## Count words before its own.
    is_stressed*: Option[bool]
      ## Tell of vowel of long word whether rule stresses it; no other sound knows.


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


func stresses(word: string, units: seq[Unit]): seq[Option[bool]] =
  ## Tell of each unit of word whether rule of 3.9 stresses it, i.e. vowel before last one.
  ##   Syllable that holds `y` counts for nothing there.
  ##   Two short words written as one are no word, so rule tells nothing of them.
  result.setLen(units.len)
  let reading = word.toLowerAscii.readWord
  if not reading.is_word or reading.kind notin KINDS_LONG: return
  var vowels: seq[int]
  for i, unit in units:
    if not unit.is_glide and unit.letters[0] in LETTERS_VOWEL - LETTERS_WEAK: vowels.add i
  for i, vowel in vowels: result[vowel] = some(i == vowels.high - 1)


func toSaid*(text: string): seq[Said] =
  ## Give each sound of text with its word; diphthong takes its stress on its first sound.
  for i, word in text.words:
    let
      units = word.toUnits
      stresses = word.stresses(units)
    for j, unit in units:
      for k, reading in unit.readings:
        result.add Said(
          reading: reading, word: i, is_stressed: if k == 0: stresses[j] else: none(bool))


func toSyllables*(word: string, at: int): string =
  ## Write syllables of word as listener does, with capitals for one that holds vowel `at` of it.
  ##   Vowels pair from left (3.5), so glide makes one sound with vowel after it.
  var
    heards: seq[Heard]
    letters = ""  # Holds glide until its vowel comes; each letter is one sound of text.
    count = 0  # Counts sounds before these letters.
  for unit in word.toUnits:
    letters.add unit.letters
    if unit.is_glide: continue
    for first in countup(0, letters.high, 2):
      let sound = letters[first..min(first+1, letters.high)]
      heards.add Heard(
        is_clear: true, sound: parseEnum[Sound](sound),
        stress: some(Percent(if at in count ..< count + sound.len: 100 else: 0))
      )
      count += sound.len
    letters = ""
  heards.toLeaves.toText.strip(chars = {'.'})


func spansWord*(said: openArray[Said]): seq[Slice[int]] =
  ## Give sounds of each word.
  for i, sound in said:
    if i == 0 or sound.word != said[i-1].word: result.add i..i else: result[^1].b = i


func splitSaid*(said: openArray[Said]): seq[seq[Said]] =
  ## Split text into its words, each as text of its own.
  for sounds in said.spansWord:
    result.add said[sounds]
    for sound in result[^1].mitems: sound.word = 0


func joinSaid*(texts: openArray[seq[Said]]): seq[Said] =
  ## Join sounds of texts as one text, whose words count on from text to text.
  for said in texts:
    let words = if result.len == 0: 0 else: result[^1].word + 1
    for sound in said:
      result.add sound
      result[^1].word += words
