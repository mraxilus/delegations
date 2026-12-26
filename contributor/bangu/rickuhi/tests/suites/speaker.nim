## Give texts of corpora as listener hears them, for each suite on speech.
##   Sounds are blurred at rates that `tsicrepu` measured on its recordings.
##   Cost: speaker here stresses at random, and knows no speed or voice.
##   `kept` counts words that come back, since two suites hold that share.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils]

import ricysoho

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora


const  #  Fix speech.
  SEED* = 919  ## Fix random draws, so each run speaks same sounds.
  RATE_UNCLEAR = 0.116  ## Draw faults at rates that `PROVENANCE.md` gives for listener.
  RATE_WRONG = 0.013
  RATE_LOST = 0.020
  RATE_ADDED = 0.036
  RATE_GUESS_RIGHT = 0.65  ## Name sound said in as many guesses; others name any sound.
  SHARE_SPOKEN = 2  ## Take one sentence of as many, since search of each takes tenth of second.
  WORDS_LEAST = 5  ## Take texts of as many words or more, since shorter ones hold little order.


type Speech* = tuple[words: seq[string], heard: string]  ## Define words said, and text heard.


func texts*(corpora: openArray[string]): seq[string] =
  ## List texts of corpora named.
  for (name, text) in textsCorpora():
    if corpora.anyIt(name.startsWith(it)): result.add text


func sounds(word: string): seq[string] =
  ## Cut word into its sounds, diphthong whole.
  for letter in word:
    let is_glide = result.len > 0 and result[^1] & letter in ["ai", "au", "ei", "oi"]
    if is_glide: result[^1].add letter else: result.add $letter


func isNucleus(sound: string): bool = sound[0] in {'a', 'e', 'i', 'o', 'u', 'y'}
  ## Test whether sound makes syllable.


func syllables(word: string): seq[seq[string]] =
  ## Cut word into syllables, each with one nucleus and one consonant before it at most.
  for sound in word.sounds:
    if result.len == 0 or (sound.isNucleus and result[^1].anyIt(it.isNucleus)):
      result.add newSeq[string]()
      if result.len > 1 and result[^2].len > 0 and not result[^2][^1].isNucleus:
        result[^1].add result[^2].pop
    result[^1].add sound


proc unclear(sound: string, random: var Rand, is_guessed: bool): string =
  ## Write unclear sound as listener does, with its guess or without; empty `sound` stands for none.
  if not is_guessed: return "?"
  let is_right = sound.len > 0 and random.rand(1.0) < RATE_GUESS_RIGHT
  "¿" & (if is_right: sound else: $random.sample("aeioubcdfgjklmnprstvxz")) & "?"


proc blurred(sound: string, random: var Rand, is_guessed: bool): string =
  ## Write sound as listener does, with its faults.
  let draw = random.rand(1.0)
  if draw < RATE_LOST: discard
  elif draw < RATE_LOST + RATE_UNCLEAR: result = sound.unclear(random, is_guessed)
  elif draw < RATE_LOST + RATE_UNCLEAR + RATE_WRONG:
    result = $random.sample(if sound.isNucleus: "aeiou" else: "bkns")
  else: result = sound
  if random.rand(1.0) < RATE_ADDED: result.add "".unclear(random, is_guessed)


proc speak*(words: seq[string]; random: var Rand; is_blurred: bool, is_guessed = false): string =
  ## Write words as listener hears them, with comma between syllables.
  ##   Pause stands where word needs one, and nowhere else.
  for at, word in words:
    if at > 0: result.add (if word.sounds[0].isNucleus or not words[at-1].sounds[^1].isNucleus: "."
      else: ",")
    for number, syllable in word.syllables:
      if number > 0: result.add ","
      var letters = syllable.join
      if is_blurred: letters = syllable.mapIt(it.blurred(random, is_guessed)).join
      result.add (if random.rand(2) == 0: letters.toUpperAscii else: letters)


func words*(text: string): seq[string] =
  ## List words of text, or none where one is no word of lojban letters.
  for occurrence in text.readTextMarked.occurrences:
    let word = occurrence.text.toLowerAscii.replace(".", "").replace(",", "")
    if word.len == 0: continue
    if word.anyIt(it notin {'a'..'z', '\''}) or word.readWord.toTerminal.isNone: return @[]
    result.add word


proc speeches*(is_blurred: bool, is_guessed = false): seq[Speech] =
  ## Give words and sounds for share of sentences of Tatoeba that are long enough.
  var
    random = initRand(SEED)
    count = 0
  for (name, text) in textsCorpora():
    if not name.startsWith("Tatoeba") or "zoi" in text or "la'o" in text: continue
    let words = text.words
    if words.len < WORDS_LEAST: continue
    if count mod SHARE_SPOKEN == 0: result.add (words, words.speak(random, is_blurred, is_guessed))
    inc count


func kept*(said, given: openArray[string]): seq[bool] =
  ## Tell which words given stand in words said, in same order, as many as can.
  var lengths = newSeqWith(said.len + 1, newSeq[int](given.len + 1))
  for i in countdown(said.high, 0):
    for j in countdown(given.high, 0):
      lengths[i][j] =
        if said[i] == given[j]: lengths[i+1][j+1] + 1 else: max(lengths[i+1][j], lengths[i][j+1])
  result = newSeq[bool](given.len)
  var i, j = 0
  while i < said.len and j < given.len:
    if said[i] == given[j]:
      result[j] = true
      inc i
      inc j
    elif lengths[i+1][j] >= lengths[i][j+1]: inc i
    else: inc j
