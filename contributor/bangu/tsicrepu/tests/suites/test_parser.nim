## Hold that parser reads written text as words that speaker said.
##   Brief of project asks for text that `ricysoho` reads, whole and part by part (#919).
##   Speech comes from `words.nim`, and runs on between pauses, as people speak.
##     So parser finds each word itself.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils, unittest]

import ricysoho
import ../../src/tsicrepu
import ./[speaker, words]


const  #  Bound corpus of speech, and floors of what guards leave of it.
  SPEECHES = 400  ## Count random speeches of several words.
  SPEECHES_LIVE = 80
    ## Count random speeches that live reader takes: it reads again at each sound, so costs more.
  FLOOR_GISMU = 1_300  ## Bound from below gismu spoken: list of parser holds 1341 of them.
  FLOOR_CMAVO = 500  ## Bound from below cmavo spoken, after `CMAVO_BOUND` leaves.
  FLOOR_UNCLEAR = 1_800  ## Bound from below speeches of any sounds that hold more than pauses.


proc wordsRead(text: string): seq[string] =
  ## Read words of text through parser; empty where parser refuses it.
  let reading = text.readStream
  if reading.is_read: result = reading.occurrences.mapIt(it.text)


proc nifLive(speech: openArray[Heard]): string =
  ## Read speech through live reader of parser, one piece for each sound, as audio would give it.
  ##   Piece is text that leaves settled by sound add, so many pieces are empty.
  var
    collector = Collector()
    leaves: seq[Leaf]
    reader = initReaderLive()
    count_given = 0  # Bytes of text that reader took.
  result = reader.toNif
  for i in 0..speech.len:
    leaves.add(if i < speech.len: collector.gather(speech[i]) else: collector.finish)
    let
      text = leaves.toText
      change = reader.push(text[count_given..^1])
    count_given = text.len
    result = result[0..<change.at] & change.text
  let change_end = reader.finish
  result = result[0..<change_end.at] & change_end.text & change_end.tail



suite "Internal: Parser":
  test "Each gismu reads back out of running speech":
    check GISMU.len >= FLOOR_GISMU
    for word in GISMU:
      let words = ["mi", word, "le", word, "do"]
      check words.heardsSpoken.toLeaves.toText.wordsRead == words  # 3.9


  test "Each cmavo reads back out of running speech":
    check CMAVO.len >= FLOOR_CMAVO
    for word in CMAVO:
      let words = ["mi", "klama", word, "cu", "bridi"]
      check words.heardsSpoken.toLeaves.toText.wordsRead == words  # 3.9, 4.9


  test "Random speech reads back word by word":
    for words in speechesRandom(SPEECHES):
      check words.heardsSpoken.toLeaves.toText.wordsRead == words  # 3.9, 4.9


  test "Speech without stress reads as other words, so hearing stress decides words":
    let words = ["mi", "klama", "le", "zarci"]
    check words.heardsSpoken.toLeaves.toText == "mi,KLA,ma,le,ZAR,ci."
    check "mi,kla,ma,le,zar,ci.".wordsRead == ["miklamalezarci"]


  test "Live reader of parser takes speech sound by sound, and ends at tree of whole text":
    for words in speechesRandom(SPEECHES_LIVE):
      let speech = words.heardsSpoken
      check speech.nifLive == speech.toLeaves.toText.readTextParts.reading.toNifParts


  test "Parser reads clear words on both sides of missing syllable, and never its guess":
    for (mark, bajra) in {"?": "18 24", "¿e?": "21 27"}:  # Guess never passes for clear sound.
      let nif = ("mi.klAmale" & mark & ".do.bAjra").toHeards.toLeaves.toText.readTextMarked.toNif
      check "(BRIVLA 3 9 \"klama\")" in nif
      check "(LE 10 12 \"le\")" in nif
      check "(rivbi Stream Letter 13 " & $(13 + mark.len) & " \"" & mark & "\")" in nif
      check "(BRIVLA " & bajra & " \"bajra\")" in nif


  test "Tree of parser holds each leaf once, unclear ones with their reasons":
    # Leaf can stand before earlier one, since attitudinal joins word before gap that is unread.
    var count = 0
    for speech in speechesRandom():
      let leaves = speech.toLeaves
      if leaves.allIt(it.kind == KindLeaf.Pause): continue  # Its tree holds no word, and no leaf.
      let nif = leaves.toNif.toLeaves.readTextMarked.toNif
      for leaf in leaves: check nif.count(leaf.toNif.strip) == 1
      inc count
    check count >= FLOOR_UNCLEAR
