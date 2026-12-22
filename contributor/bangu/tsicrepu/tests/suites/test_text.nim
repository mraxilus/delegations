## Replicate marks that CLL chapter 3 writes: period, comma, apostrophe and capital.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, strutils, unittest]

import ../../src/tsicrepu
import ./speaker


const  #  Bound corpus of laws that sample.
  SAMPLES = 2_000  ## Count random speeches each sampled law takes.
  LENGTH_MAX = 60  ## Bound sounds of one random speech.


func heard(sound: Sound, is_stressed = false): Heard = Heard(sound: sound, is_stressed: is_stressed)
  ## Shorten constructor, since suites name many sounds.


iterator heardsEach(): Heard =
  ## Yield each value that writer can take, stressed and not.
  for sound in Sound:
    for is_stressed in [false, true]: yield heard(sound, is_stressed)


func settled(heards: openArray[Heard]): seq[Heard] =
  ## Reduce speech to what its text can show.
  ##   Text shows run of pauses as one, no stress off nucleus, and pause at end of speech.
  for one in heards:
    if one.sound == Sound.Pause and result.len > 0 and result[^1].sound == Sound.Pause: continue
    result.add heard(one.sound, one.is_stressed and one.sound in NUCLEI)
  if result.len > 0 and result[^1].sound != Sound.Pause: result.add heard(Sound.Pause)


iterator speechesRandom(): seq[Heard] =
  ## Yield seeded random speeches of any sounds, short ones and empty one among them.
  var state = initRand(0)
  for _ in 1..SAMPLES:
    yield newSeqWith(state.rand(LENGTH_MAX), heard(state.rand(Sound), state.rand(1.0) < 0.3))


suite "Chapter 3":
  test "Section 3.3":
    const old_macdonald = [Sound.I, Sound.Ai, Sound.I, Sound.Ai, Sound.O]
    var by_pause, by_apostrophe: seq[Heard]
    for sound in old_macdonald:
      by_pause.add [heard(Sound.Pause), heard(sound)]
      by_apostrophe.add [heard(Sound.Apostrophe), heard(sound)]
    by_apostrophe[0] = heard(Sound.Pause)
    let by_comma = heard(Sound.Pause) & old_macdonald.mapIt(heard(it))
    check by_pause.toText == ".i.ai.i.ai.o."  # Example 3.1
    check (by_comma & heard(Sound.N)).toText == ".i,ai,i,ai,on."  # Example 3.2
    check (by_apostrophe & heard(Sound.N)).toText == ".i'ai'i'ai'on."  # Example 3.4


  test "Section 3.5":
    for a in VOWELS:
      for b in VOWELS:
        let pair = $a & "'" & $b
        check [heard(a), heard(Sound.Apostrophe), heard(b)].toText == pair & "."  # 3.5
    let
      paired_left = [Sound.M, Sound.Ei, Sound.I, Sound.N].mapIt(heard(it))
      paired_right = [Sound.M, Sound.E, Sound.Ii, Sound.N].mapIt(heard(it))
    check paired_left.toText == "mei,in."  # Example 5.1
    check paired_right.toText == "me,iin."  # Example 5.2
    check "meiin.".toHeards == paired_left & heard(Sound.Pause)  # Example 5.1


  test "Section 3.9":
    # Capital stands on nucleus alone, so text gives stress of each example and no syllable.
    for (spoken, written) in [
      ("pu,je,nai,ca,je,ba", "pujenaicajeba."),  # Example 9.1
      ("DI,ky,jvo", "dIkyjvo."),  # Example 9.6
      (".ARM,strong.", ".Armstrong."),  # Example 9.7
      ("BI,sy,dja", "bIsydja."),  # Example 9.11
      ("da'UD,ja", "da'Udja."),  # Example 9.12
      ("da'U,dja", "da'Udja."),  # Example 9.12
      ("e'u BRI,di", "e'ubrIdi."),  # Example 9.13
      ("e'U.BRI,di", "e'U.brIdi."),  # Example 9.13
      ("le re NObli PREnu", "lerenObliprEnu."),  # Example 9.14
    ]:
      check spoken.toHeards.toText == written  # 3.9


suite "Internal: Text":
  test "Text reads back as sounds it was written from, for each run of three":
    for a in heardsEach():
      for b in heardsEach():
        for c in heardsEach():
          let speech = [a, b, c]
          if speech.toText.toHeards != speech.settled:
            checkpoint(speech.toText)
            fail()


  test "Text reads back as sounds it was written from, for random speech":
    for speech in speechesRandom():
      check speech.toText.toHeards == speech.settled


  test "Each sound adds letters at end, and never changes letters before":
    for speech in speechesRandom():
      var
        writer = Writer()
        text = ""
      for i, one in speech:
        text.add writer.write(one)
        check speech[0..i].toText in [text, text & "."]
      text.add writer.finish
      check text == speech.toText


  test "Finished writer writes next speech as new one does":
    var writer = Writer()
    for speech in speechesRandom():
      var text = ""
      for one in speech: text.add writer.write(one)
      text.add writer.finish
      check text == speech.toText


  test "Silence alone gives one period, and no sound gives empty text":
    check newSeq[Heard]().toText == ""
    check [heard(Sound.Pause), heard(Sound.Pause)].toText == "."
    check not speechesRandom().toSeq.allIt(it.len > 0)
