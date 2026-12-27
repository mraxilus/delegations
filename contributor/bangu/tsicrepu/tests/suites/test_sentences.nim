## Hold that random sentences are lojban, and that voice says sounds that they teach.
##   Parser reads each word by itself, so word of other shape than CLL gives fails here.
##   Reader of suites gives sounds of text apart from maker of sentences (`speaker.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, strutils, unittest]
from std/unicode import `$`, toRunes

import ricysoho
import ../../app/teaching/[readings, sentences]
import ../../src/tsicrepu


const  #  Fix samples, and what they should reach.
  SENTENCES = 2_000  ## Count random sentences each law takes.
  SEED = 919  ## Fix seed, so each run reads same sentences.
  VOWELS_STRESSED = [Sound.A, Sound.E, Sound.I, Sound.O, Sound.U].mapIt(
    Phone(role: Role.Plain, sound: it).reading)
    ## List readings of vowels that stress may fall on, i.e. each one but `y`.
  KINDS = {Kind.Cmavo, Kind.Gismu, Kind.Lujvo, Kind.Cmene}  ## Name kinds of word that maker makes.


func readingsHeard(symbols: string): seq[int] =
  ## Read what voice says as `phones.nim` hears it, without marks that are no sound.
  for rune in symbols.toRunes:
    if $rune notin ["ˈ", " ", ",", "."]: result.add ($rune).toPhone.reading


suite "Internal: Sentences":
  setup:
    var state = initRand(SEED)
    let utterances = newSeqWith(SENTENCES, state.utter)


  test "Each word is word of lojban, and each kind comes":
    var kinds: set[Kind]
    for utterance in utterances:
      for word in utterance.text.splitWhitespace:
        checkpoint word
        let kind = word.strip(chars = {'.'}).readWord.kind
        check kind in KINDS
        kinds.incl kind
    check kinds == KINDS


  test "Voice says each sound that sentence teaches, in order":
    for utterance in utterances:
      checkpoint utterance.text
      check utterance.symbols.readingsHeard == utterance.sounds


  test "Sentences teach sounds that their letters spell":
    for utterance in utterances:
      checkpoint utterance.text
      var letters = ""
      for reading in utterance.sounds:
        for sound in Sound:
          for role in [Role.Plain, Role.Glide]:
            let phone = if role == Role.Plain: Phone(role: Role.Plain, sound: sound)
              else: Phone(role: Role.Glide, sound: sound)
            if phone.reading == reading: letters.add $sound
      check letters == utterance.text.multiReplace((".", ""), (" ", ""))


  test "Voice pauses before word that opens with vowel (4.9)":
    for utterance in utterances:
      let
        words = utterance.text.splitWhitespace
        said = utterance.symbols.splitWhitespace
      check said.len == words.len
      for i in 1..words.high:
        if words[i][0] == '.' and words[i][1] in {'a', 'e', 'i', 'o', 'u'}:
          check said[i-1][^1] == ','


  test "Stress falls on vowel before last one of word that means something (3.9)":
    var count = 0
    for utterance in utterances:
      for (word, said) in zip(utterance.text.splitWhitespace, utterance.symbols.splitWhitespace):
        if word.strip(chars = {'.'}).readWord.kind notin {Kind.Gismu, Kind.Lujvo}: continue
        inc count
        let parts = said.split("ˈ")
        check parts.len == 2
        check parts[1].readingsHeard.countIt(it in VOWELS_STRESSED) == 2
    check count > SENTENCES


  test "Sentence tells which vowel voice stresses, where stress moves too":
    var moved, count = 0
    for chance_moved in [0.0, 1.0]:
      for _ in 1..SENTENCES:
        let
          utterance = state.utter(chance_moved)
          parts = utterance.symbols.split("ˈ")
        check utterance.stresses.len == utterance.sounds.len
        var at = 0
        for part in parts[0..^2]:
          at += part.readingsHeard.len
          check utterance.stresses[at]
          check utterance.sounds[at] in VOWELS_STRESSED
        check zip(utterance.sounds, utterance.stresses).countIt(
          it[1] and it[0] in VOWELS_STRESSED) == parts.high
        if chance_moved == 0: continue
        for (word, said) in zip(utterance.text.splitWhitespace, utterance.symbols.splitWhitespace):
          if word.strip(chars = {'.'}).readWord.kind notin {Kind.Gismu, Kind.Lujvo}: continue
          inc count
          moved += ord(said.split("ˈ")[1].readingsHeard.countIt(it in VOWELS_STRESSED) != 2)
    check moved in count div 3 .. 2 * count div 3  # Half of vowels of short words are other ones.


  test "Each letter and each pair that opens word come often":
    let text = utterances.mapIt(it.text).join(" ")
    for letter in "abcdefgijklmnoprstuvxyz'": check text.count(letter) > SENTENCES div 20
    for pair in PAIRS_INITIAL: check text.count(pair) > SENTENCES div 100


  test "Same seed gives same sentences":
    var again = initRand(SEED)
    for utterance in utterances: check again.utter == utterance
