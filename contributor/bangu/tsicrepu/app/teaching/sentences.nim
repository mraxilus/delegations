## Make random sentences of lojban, and spell them for synthetic voice.
##   Words follow rules of CLL 3 and 4, and mean nothing.
##     They come from no list, so no licence binds them, and rare sounds come as often as others.
##     Cost: voice says no phrase as speaker who means it would.
##   Voice reads symbols of phonetic alphabet, so it needs no rule of spelling of any language.
##     Each symbol is one that `phones.nim` reads as same sound, so text and voice agree.
##
##   |--------|-------------------------------------------|---------|
##   | Word   | Shape                                     | CLL     |
##   |--------|-------------------------------------------|---------|
##   | cmavo  | V, CV, CVV, CV'V, V'V, with `.` before V  | 4.2     |
##   | gismu  | CVC/CV, CCVCV                             | 4.4     |
##   | lujvo  | rafsi, then gismu, with `y`, `r` or `n`   | 4.5-6   |
##   | cmene  | any syllables, then consonant             | 4.8     |
##   |--------|-------------------------------------------|---------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, strutils]

from ricysoho import
  CONSONANTS, DIPHTHONGS, DIPHTHONGS_CMAVO, PAIRS_INITIAL, isConsonant, isPairPermissible, isVowel,
  readWord
import ../../src/tsicrepu
import ./readings


type  #  Define what voice says.
  Utterance* = object  ## Define one sentence, as text, as voice reads it, and as it sounds.
    text*, symbols*: string
    sounds*: seq[int]  ## Hold reading of each sound, in order.

  Unit = object  ## Define one part of word that voice says at once.
    symbols: string
    readings: seq[int]
    should_stress: bool

const  #  Fix how often each choice falls, and what voice may say for each letter.
  WORDS = 2..9  ## Bound words of sentence.
  CHANCE_PAUSE = 0.08  ## Fix how often speaker pauses after word that asks for none.
  CHANCE_STRESS_SHORT = 0.25  ## Fix how often word without place of stress takes one.
  STRESS = "ˈ"  ## Name mark that voice reads before stressed vowel.
  SYMBOLS = {
    'a': "a a ɑ", 'b': "b", 'c': "ʃ ʃ ʃ ʂ", 'd': "d", 'e': "ɛ ɛ e", 'f': "f", 'g': "ɡ", 'i': "i",
    'j': "ʒ", 'k': "k", 'l': "l", 'm': "m", 'n': "n", 'o': "o o ɔ", 'p': "p", 'r': "ɾ ɾ ɹ r ʁ",
    's': "s", 't': "t", 'u': "u", 'v': "v", 'x': "x", 'y': "ə", 'z': "z", '\'': "h",
  }
    ## List symbols of each letter as 3.2 permits, and repeat one that comes more often.



#[ Words ]#

func sampleLetter(state: var Rand, letters: set[char]): string = $state.sample(toSeq(letters))
  ## Draw one letter.

func consonant(state: var Rand): string = state.sampleLetter(CONSONANTS)
  ## Draw consonant.

func vowel(state: var Rand): string = state.sampleLetter({'a', 'e', 'i', 'o', 'u'})
  ## Draw vowel that is not `y`.


func gismu(state: var Rand): string =
  ## Make word of shape CVC/CV or CCVCV.
  if state.rand(1) == 0:
    result = state.sample(PAIRS_INITIAL) & state.vowel & state.consonant
  else:
    result = state.consonant & state.vowel & state.consonant
    var next = state.consonant
    while not isPairPermissible(result[^1], next[0]): next = state.consonant
    result.add next
  result.add state.vowel


func cmavo(state: var Rand): string =
  ## Make short word, whose pause before vowel is written (4.9).
  case state.rand(99)
  of 0..39: state.consonant & state.sampleLetter({'a', 'e', 'i', 'o', 'u', 'y'})
  of 40..54: state.consonant & state.sample(DIPHTHONGS)
  of 55..79: state.consonant & state.vowel & "'" & state.vowel
  of 80..87: "." & state.vowel
  of 88..93: "." & state.sample(@DIPHTHONGS & @DIPHTHONGS_CMAVO)
  else: "." & state.vowel & "'" & state.vowel


func lujvo(state: var Rand): string =
  ## Make word of one rafsi and one gismu, with letter that holds them apart where 4.6 asks.
  let
    last = state.gismu
    kind = state.rand(99)
    rafsi =
      if kind < 50: state.consonant & state.vowel & state.consonant
      elif kind < 75: state.sample(PAIRS_INITIAL) & state.vowel
      elif kind < 90: state.consonant & state.vowel & "'" & state.vowel
      else: state.consonant & state.sample(DIPHTHONGS)
    hyphen =
      if rafsi[^1].isConsonant: (if isPairPermissible(rafsi[^1], last[0]): "" else: "y")
      elif kind < 75: ""
      elif last[0] == 'r': "n"
      else: "r"
  rafsi & hyphen & last


func cmene(state: var Rand): string =
  ## Make name, between its two pauses.
  for _ in 0..state.rand(2):
    result.add state.consonant
    result.add case state.rand(19)
      of 0..14: state.vowel
      of 15: "y"
      else: state.sample(DIPHTHONGS)
  "." & result & state.consonant & "."


func word(state: var Rand): string =
  ## Make one word, short ones most often, as text has them.
  ##   Word that would fall into two is made again, and so is name that holds `la`, `lai` or `doi`.
  ##     CLL 4.6 and 4.8 forbid both, and parser tells.
  while true:
    result = case state.rand(99)
      of 0..44: state.cmavo
      of 45..77: state.gismu
      of 78..91: state.lujvo
      else: state.cmene
    if result.strip(chars = {'.'}).readWord.is_word: return



#[ Speech ]#

func toUnits(word: string, voice: array[char, string], state: var Rand): seq[Unit] =
  ## Split word into what voice says at once: letter, diphthong or glide.
  ##   No word here holds vowel right after diphthong, so two letters settle each one.
  var at = 0
  while at < word.len:
    let
      letter = word[at]
      pair = word[at..<min(at+2, word.len)]

    func plain(letter: char): int = Phone(
      role: Role.Plain, sound: parseEnum[Sound]($letter)).reading
      ## Give reading of letter.

    func glide(letter: char): int = Phone(
      role: Role.Glide, sound: parseEnum[Sound]($letter)).reading
      ## Give reading of `i` or `u` that makes no syllable.

    if pair in DIPHTHONGS:
      result.add Unit(
        symbols: voice[letter] & (if pair[1] == 'i': "ɪ" else: "ʊ"),
        readings: @[letter.plain, pair[1].glide],
        should_stress: true
      )
      at += 2
      continue
    if at == 0 and letter in {'i', 'u'} and pair.len == 2 and pair[1] in {'a', 'e', 'i', 'o', 'u'}:
      result.add Unit(symbols: if letter == 'i': "j" else: "w", readings: @[letter.glide])
    else:
      let is_back = letter == 'n' and pair.len == 2 and pair[1] in {'g', 'k', 'x'}
      result.add Unit(
        symbols: if is_back and state.rand(1) == 0: "ŋ" else: voice[letter],
        readings: @[letter.plain],
        should_stress: letter.isVowel
      )
    inc at


func utter*(state: var Rand): Utterance =
  ## Make one random sentence, whose voice keeps one way to say each letter.
  var voice: array[char, string]
  for (letter, symbols) in SYMBOLS: voice[letter] = state.sample(symbols.splitWhitespace)
  for _ in 1..state.rand(WORDS):
    let word = state.word
    if result.text.len > 0: result.text.add ' '
    result.text.add word

    # Pause before word that opens with vowel, and before most names.
    let
      bare = word.strip(chars = {'.'})
      is_name = word[^1] == '.'
    if word[0] == '.' and result.symbols.len > 0 and result.symbols[^1] != ',' and
        (bare[0].isVowel or state.rand(1.0) < 0.7):
      result.symbols.add ','
    if result.symbols.len > 0: result.symbols.add ' '

    # Stress vowel before last one of word that means something (3.9), else any or none.
    let
      units = bare.toUnits(voice, state)
      places = toSeq(units.low..units.high).filterIt(units[it].should_stress)
      is_brivla = bare[^1].isVowel and
          toSeq(1..bare.high).anyIt(bare[it-1].isConsonant and bare[it].isConsonant)
      stressed =
        if is_brivla and places.len > 1: places[^2]
        elif places.len > 0 and (is_name or state.rand(1.0) < CHANCE_STRESS_SHORT):
          state.sample(places)
        else: units.len
    for i, unit in units:
      if i == stressed: result.symbols.add STRESS
      result.symbols.add unit.symbols
      result.sounds.add unit.readings
    if state.rand(1.0) < (if is_name: 0.7 else: CHANCE_PAUSE): result.symbols.add ','
  result.symbols = result.symbols.strip(chars = {' ', ','}) & "."
