## Hold that report of judge names each slip under its own sentence, at its own time.
##   Speech says three last sentences of passage, and its chances are made (`reader.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, random, sequtils, strformat, strutils, unittest]

import ../../app/teaching/[
  alignments, passage, phrases, readings, repeats, reports, slips, splices, texts,
]
import ../../src/tsicrepu
import ./[reader, recorder]


const  #  Fix speech.
  SPAN = 26..28  ## Name sentences that speaker reads; run that opens after title.
  SEED = 919  ## Fix seed of audio.
  CHANCE_STRESSED = 0.9'f32  ## Fix chance of stress on vowel that voice stresses.
  CHANCE_OTHER = 0.1'f32  ## Fix it on every other sound.

type Spoken = object
  ## Define one sound that speaker says.
  reading: int
  chance: float32  ## Give chance of its stress.
  word: string  ## Give word that holds it, so that law can change it.


func speakPassage(): seq[Spoken] =
  ## Say each sound of sentences as text and rule of stress have it.
  let words = PASSAGE[SPAN].text.words
  for sound in PASSAGE[SPAN].mapIt(it.text.toSaid).joinSaid:
    result.add Spoken(
      reading: sound.reading, word: words[sound.word],
      chance: if sound.is_stressed == some(true): CHANCE_STRESSED else: CHANCE_OTHER
    )


func find(spoken: seq[Spoken]; word: string; at = 0): int = spoken.mapIt(it.word).find(word) + at
  ## Give place of sound `at` of word, which these sentences hold once.


func moveStress(spoken: var seq[Spoken]; word: string; a, b: int) =
  ## Move stress of word from its sound `a` to its sound `b`.
  spoken[spoken.find(word, a)].chance = CHANCE_OTHER
  spoken[spoken.find(word, b)].chance = CHANCE_STRESSED


proc judge(spoken: seq[Spoken]): tuple[speech: Speech, report: string] =
  ## Give speech of these sounds, and what judge writes of it.
  ##   Silence after sound has stress of that sound, so nothing there tells vowel that is missing.
  result.speech = spoken.mapIt(it.reading).speak
  var sound = 0
  for frame, shares in result.speech.frames.mpairs:
    if sound < spoken.high and frame >= result.speech.places[sound+1].a: inc sound
    shares.stress = spoken[sound].chance
  let
    said = PASSAGE[SPAN].mapIt(it.text.toSaid).joinSaid
    frames = result.speech.frames
    kept = frames.toScores.keepBest(said).kept
    hearings = @[frames, kept.mapIt(frames[it]).concat]  # Judge hears joined reading again.
  var
    recording = Recording()
    state = initRand(SEED)
    count = 0  # Counts hearings.
  recording.record(frames.len, HEIGHT, state)
  proc hear(spectrum: Spectrum): seq[Shares] =
    ## Give chances of whole reading, then of joined one.
    result = hearings[count]
    inc count
  let
    sentences = PASSAGE.mapIt(it.text.toSaid)
    reading = recording.wave.hearBest(hear, sentences)
  result.report = reading.toReport(reading.scores.toTake(sentences[reading.span]))


func spellTime(speech: Speech, at: int): string =
  ## Spell time where sound of speech starts, as report does.
  let seconds = speech.places[at].a * MILLISECONDS_FRAME div 1_000
  &"{seconds div 60}:{seconds mod 60:02}"



suite "Internal: Reports":
  test "Right reading has nothing to read again and nothing to practise":
    check speakPassage().judge.report.splitLines == [
      "File holds sentences 26 to 28.",
      "100% of its sounds are clear.",
      "0 of 3 parts to read again.",
      "The stress fell on another vowel in 0 of 13 long words.",
      "",
    ]


  test "Each slip stands under its sentence, in order of time, though repeat before it was cut":
    var spoken = speakPassage()
    spoken.delete(spoken.find("fraxu", 3))
    spoken.moveStress("sidbo", 1, 4)
    spoken.moveStress("ctuca", 2, 4)  # Stands before sound that is missing.
    spoken.moveStress("xagmau", 1, 4)
    spoken.delete(spoken.find("stodi", 3))
    let
      first = spoken.find("jboce'u")
    var wrong = spoken[first..<first+7]
    wrong[4].reading = Phone(role: Role.Plain, sound: Sound.I).reading  # Speaker said `jboci'u`.
    spoken.insert(wrong, first)
    let
      (speech, report) = spoken.judge
      sidbo = speech.spellTime(spoken.find("sidbo"))
      ctuca = speech.spellTime(spoken.find("ctuca"))
      xagmau = speech.spellTime(spoken.find("xagmau"))
      lines = report.splitLines
    checkpoint report
    check lines[2] == &"  {speech.spellTime(first)}  `jboce'u` is cut, since it is better at " &
      &"{speech.spellTime(first + 7)}."
    check lines[3] == "Read sentence 26 again: " & PASSAGE[26].text
    check lines[4].endsWith "`fraxu`: `x` was not heard"
    check lines[5] == "Practise the stress of sentence 27: " & PASSAGE[27].text
    check lines[6] == &"  {sidbo}  `sidbo`: stress was heard as `sid,BO`, in place of `SID,bo`"
    check lines[7] == "Read sentence 28 again: " & PASSAGE[28].text
    check lines[8] == &"  {ctuca}  `ctuca`: stress was heard as `ctu,CA`, in place of `CTU,ca`"
    check lines[9].endsWith "`stodi`: `d` was not heard"
    check lines[10] == &"  {xagmau}  `xagmau`: stress was heard as `xag,MAU`, in place of `XAG,mau`"
    check lines[11] == "2 of 3 parts to read again."
    check lines[12] == "The stress fell on another vowel in 3 of 13 long words."


  test "Word that was right both times is cut as speaker chose, and report says so":
    var spoken = speakPassage()
    let first = spoken.find("jboce'u")
    spoken.insert(spoken[first..<first+7], first)
    let (speech, report) = spoken.judge
    check report.splitLines[2] == &"  {speech.spellTime(first)}  `jboce'u` is cut, though it was " &
      &"as good as at {speech.spellTime(first + 7)}."


  test "Report says of each word that is cut whether it was worse, as good, or little better":
    let word = PASSAGE[SPAN].text.words[0]
    for (weight, reason) in {
      0.1: "since it is better", 0.0: "though it was as good as",
      -0.1: "though it was a little better than",
    }:
      let repeat = Repeat(words: 0..0, time: 1_000, time_kept: 2_000, weight: weight)
      check Reading(span: SPAN, repeats: @[repeat]).spellRepeats ==
        &"  0:01  `{word}` is cut, {reason} at 0:02.\n"


  test "Word that lacks vowel names no stress, since its frames are of other sound":
    var spoken = speakPassage()
    spoken.moveStress("prosa", 2, 3)  # Silence after `s` then looks stressed, where `a` is missing.
    spoken.delete(spoken.find("prosa", 4))
    let report = spoken.judge.report
    checkpoint report
    check "`prosa`: `a` was not heard" in report
    check "stress was heard" notin report
    check "in 0 of 13 long words" in report


  test "Each recording of few words says where its words stand now, or why none does":
    let
      words = PASSAGE[SPAN].text.words
      said = PASSAGE[SPAN].mapIt(it.text.toSaid).joinSaid
      count = PASSAGE[SPAN.a].text.words.len
      sidbo = words.find("sidbo")
      vowel = said.mapIt(it.word).find(sidbo) + 1
      slip = Slip(
        fault: Fault.Swapped, at: vowel,
        reading: Phone(role: Role.Plain, sound: Sound.U).reading)
      none = Splice(words: NONE, taken: NONE)
      opening = "Recording "
    var splices = newSeqWith(6, none)
    splices[1] = Splice(words: 3..5, taken: 4..5, weight: 3, time: 62_900)
    splices[2] = Splice(words: count..count, taken: count..count, weight: -0.5)
    splices[3] = Splice(words: sidbo..sidbo, taken: NONE, slips: @[slip])
    splices[4] = Splice(words: 0..1, taken: NONE)
    splices[5] = Splice(words: words.high..words.high, taken: words.high..words.high, weight: 1)
    check splices.toReport(SPAN).splitLines == [
      &"{opening}1 of few words: holds no word of reading.",
      &"{opening}2 of few words: `{words[4]} {words[5]}` now stands in sentence 26, at 1:02.",
      &"{opening}3 of few words: `{words[count]}` now stands in sentence 27, at 0:00, though old " &
        "one was as good.",
      &"{opening}4 of few words: went wrong too, so nothing of it is used.",
      "  `sidbo`: `u` was heard in place of `i`",
      &"{opening}5 of few words: `{words[0]} {words[1]}` is better in reading.",
      &"{opening}6 of few words: `{words[^1]}` now stands in sentence 28, at 0:00.",
      "",
    ]


  test "Take with few clear sounds gives its reason alone":
    let reading = Reading(span: SPAN)
    check reading.toReport(Take(share_clear: 0.41)) ==
      "41% of its sounds are clear, which is too few to judge it: noise, echo or distance can " &
      "hide the rest.\n"
