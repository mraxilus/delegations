## Hold that parser reads written text as words that speaker said.
##   Brief of project asks for text that `ricysoho` reads, whole and part by part (#919).
##   Speaker here follows CLL: stress on nucleus before last of brivla (3.9), and pause where 4.9
##       asks for one.
##   Words come from lists that parser ships, so each gismu and each cmavo of them is spoken.
##   Speech runs on between those pauses, as people speak, so parser finds each word itself.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, unittest]

import ricysoho
import ricysoho/lists/[cmavo, gismu]
import ../../src/tsicrepu
import ./speaker


const  #  Bound corpus of speech, and floors of what guards leave of it.
  SPEECHES = 400  ## Count random speeches of several words.
  SPEECHES_LIVE = 80
    ## Count random speeches that live reader takes: it reads again at each sound, so costs more.
  WORDS_MAX = 12  ## Bound words of one random speech.
  FLOOR_GISMU = 1_300  ## Bound from below gismu spoken: list of parser holds 1341 of them.
  FLOOR_CMAVO = 500  ## Bound from below cmavo spoken, after `CMAVO_BOUND` leaves.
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


func heardsSpoken(word: string): seq[Heard] =
  ## Read one word as its sounds, with stress of 3.9 where it is gismu.
  result = word.toHeards
  if word.readWord.kind != Kind.Gismu: return
  let nuclei = toSeq(result.low..result.high).filterIt(result[it].sound in NUCLEI)
  result[nuclei[^2]].is_stressed = true


func heardsSpoken(words: openArray[string]): seq[Heard] =
  ## Read words as sounds of one breath.
  ##   Pause stands before word that opens with vowel (4.9, rule 4), and after cmavo of `Cy` form
  ##       (4.9, rule 6).
  for i, word in words:
    let
      is_open = word[0] in {'a', 'e', 'i', 'o', 'u', 'y'}
      is_after_y = i > 0 and words[i-1][^1] == 'y'
    if is_open or is_after_y: result.add Heard(sound: Sound.Pause)
    result.add word.heardsSpoken


proc wordsRead(text: string): seq[string] =
  ## Read words of text through parser; empty where parser refuses it.
  let reading = text.readStream
  if reading.is_read: result = reading.occurrences.mapIt(it.text)


proc nifLive(speech: openArray[Heard]): string =
  ## Read speech through live reader of parser, one piece for each sound, as audio would give it.
  var
    writer = Writer()
    reader = initReaderLive()
  result = reader.toNif
  for heard in speech:
    let change = reader.push(writer.write(heard))
    result = result[0..<change.at] & change.text
  let change_last = reader.push(writer.finish)
  result = result[0..<change_last.at] & change_last.text
  let change_end = reader.finish
  result = result[0..<change_end.at] & change_end.text & change_end.tail


let  #  List words of parser that suite speaks.
  GISMU = gismuListed()
  CMAVO = cmavoListed()


iterator speechesRandom(count: int): seq[string] =
  ## Yield seeded random runs of words, half of them gismu.
  var state = initRand(919)
  for _ in 1..count:
    yield newSeqWith(
      state.rand(1..WORDS_MAX), if state.rand(1) == 0: state.sample(GISMU) else: state.sample(CMAVO)
    )


suite "Internal: Parser":
  test "Each gismu reads back out of running speech":
    check GISMU.len >= FLOOR_GISMU
    for word in GISMU:
      let words = ["mi", word, "le", word, "do"]
      check words.heardsSpoken.toText.wordsRead == words  # 3.9


  test "Each cmavo reads back out of running speech":
    check CMAVO.len >= FLOOR_CMAVO
    for word in CMAVO:
      let words = ["mi", "klama", word, "cu", "bridi"]
      check words.heardsSpoken.toText.wordsRead == words  # 3.9, 4.9


  test "Random speech reads back word by word":
    for words in speechesRandom(SPEECHES):
      check words.heardsSpoken.toText.wordsRead == words  # 3.9, 4.9


  test "Speech without stress reads as other words, so hearing stress decides words":
    let words = ["mi", "klama", "le", "zarci"]
    check words.heardsSpoken.toText == "miklAmalezArci."
    check words.heardsSpoken.mapIt(Heard(sound: it.sound)).toText.wordsRead == ["miklamalezarci"]


  test "Live reader of parser takes speech sound by sound, and ends at tree of whole text":
    for words in speechesRandom(SPEECHES_LIVE):
      let speech = words.heardsSpoken
      check speech.nifLive == speech.toText.readTextParts.reading.toNifParts
