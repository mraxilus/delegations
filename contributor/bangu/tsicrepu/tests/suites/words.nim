## Read words of lojban as sounds, with stress and pauses that CLL asks for.
##   Stress is on nucleus before last of brivla (3.9), and pause stands where 4.9 asks for one.
##   Words come from lists that parser ships, so suites speak each gismu and each cmavo of them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils]

import ricysoho
import ricysoho/lists/[cmavo, gismu]
import ../../src/tsicrepu
import ./speaker


const  #  Bound random speech, and name words that change others.
  WORDS_MAX = 12  ## Bound words of one random speech.
  CMAVO_BOUND = ["bu", "fa'o", "la'o", "le'u", "lo'u", "sa", "si", "su", "y", "zei", "zo", "zoi"]
    ## List cmavo that change how words around them read, which is matter of parser alone.


func gismuListed(): seq[string] =
  ## List each gismu of parser, whose list also holds cmavo that have rafsi.
  for entry in LIST_GISMU:
    if entry.word.readWord.kind == Kind.Gismu: result.add entry.word


func cmavoListed(): seq[string] =
  ## List each single cmavo of parser that leaves words around it as they are.
  for entry in LIST_CMAVO:
    if entry.word.readWord.is_word and entry.word notin CMAVO_BOUND: result.add entry.word


func heardsSpoken*(word: string): seq[Heard] =
  ## Read one word as its sounds, with stress of 3.9 where it is gismu.
  result = word.toHeards
  if word.readWord.kind != Kind.Gismu: return
  let nuclei = toSeq(result.low..result.high).filterIt(result[it].sound in SOUNDS_NUCLEUS)
  result[nuclei[^2]].stress = some(Percent(100))


func heardsSpoken*(words: openArray[string]): seq[Heard] =
  ## Read words as sounds of one breath.
  ##   Pause stands before word that opens with vowel (4.9, rule 3), and after cmavo of `Cy` form
  ##       (4.9, rule 6).
  for i, word in words:
    let
      is_open = word[0] in {'a', 'e', 'i', 'o', 'u', 'y'}
      is_after_y = i > 0 and words[i-1][^1] == 'y'
    if is_open or is_after_y: result.add heard(Sound.Pause)
    result.add word.heardsSpoken


let  #  List words of parser that suites speak.
  GISMU* = gismuListed()
  CMAVO* = cmavoListed()


iterator speechesRandom*(count: int): seq[string] =
  ## Yield seeded random runs of words, half of them gismu.
  var state = initRand(919)
  for _ in 1..count:
    yield newSeqWith(
      state.rand(1..WORDS_MAX), if state.rand(1) == 0: state.sample(GISMU) else: state.sample(CMAVO)
    )
