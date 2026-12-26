## Hold what this project needs from five texts that each lojban project shows.
##   Table of `rickuhi` on `#1605` names each need, and `#1605D5` asks for this suite.
##   Four of those texts stand in `ricysoho/samples`, read here from clone of its pin.
##     Fifth one is Alice, which git never holds, so no test reads it.
##     It alone holds sentences that parser refuses, so test breaks copy of tale instead.
##     It alone holds slips that read, and no text here stands in for those.
##   Cost: new pin that changes text can fail suite, and sibling that wrote text then hears of it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, strutils, unittest]

import ricysoho
import ricysoho/samples

import ../../src/rickuhi
import ./speaker

from ../../src/rickuhi/repairs import sentences  # Its `words` would clash with speaker's.


const  #  Name texts, and fix what each has to hold.
  NAME_ARTICLE = "citri lo glibau"
  COUNT_TEXTS = 4  ## Count shared texts that git holds.
  SENTENCE = (whole: "le nu jivna cu cfari", broken: "le nu jivna cu cu cfari")
    ## Break sentence of tale by one word that stands twice.
  ANTECEDENTS = [
    "loi natmrbritono", "lo cabna glibau", "loi glico prenu", "no panra kamni", "lo bangu",
    "la oksford", "lo ritygu'e",
  ]
    ## List words that each `ri` of article repeats, in order.
    ##   Exact on purpose, so harmless change of those words fails too, and reader judges it.
    ##   `PROVENANCE.md` gives two where writer likely meant other words than count gives.
  COUNT_FAR = 2  ## Count those that stand in sentence before one of their `ri`.
  WORDS_SPOKEN = 5..40  ## Bound length of sentence that practice of speech asks for.
  SENTENCES_SPOKEN_LEAST = 24  ## Require as many such sentences of tale, which holds 28.
  NAMES_LEAST = 8  ## Require as many names in sentences spoken; texts give 12.
  SHARE_CLEAR_LEAST = 95  ## Require as many words of clear speech, in percent.
    ##   Tale gave 98.6, and words around names 99.5.
  SHARE_BLURRED_LEAST = 78  ## Require as many of blurred speech with guesses; tale gave 87.8.
    ##   Ten other seeds gave 80 to 87, so floor stands below each of them.


let HABITS = texts(["CLL", "Wikipedia"]).initHabits
  ## Hold habits once, from texts that hold none of shared ones.


func sample(name: string): string =
  ## Get shared text by its name.
  for (title, text) in SAMPLES:
    if title == name: return text
  doAssert false, "Text should stand in `ricysoho/samples`; got `" & name & "`."


func isName(word: string): bool = word[^1] notin {'a', 'e', 'i', 'o', 'u', 'y', '\''}
  ## Test whether word is name, which alone ends in consonant, i.e. CLL 4.8.


proc back(said: seq[string]; random: var Rand; is_blurred: bool): seq[bool] =
  ## Tell which words said come back from speech.
  let heard = said.speak(random, is_blurred, is_guessed = is_blurred)
  HABITS.guesses(heard).mapIt(it.word).kept(said)


proc share(sentences: openArray[seq[string]], is_blurred: bool): int =
  ## Get share of words that search gives back, in percent.
  var
    random = initRand(SEED)
    count, count_back = 0
  for said in sentences:
    count += said.len
    count_back += said.back(random, is_blurred).countIt(it)
  100 * count_back div count



suite "Internal: Shared Texts":
  test "No shared text holds sentence that parser refuses":
    check SAMPLES.len == COUNT_TEXTS  # `#1605`, `#819D3`
    for (name, text) in SAMPLES:
      checkpoint name
      check text.faults(text.readTextMarked.toNif).len == 0  # `#1605D5`


  test "Tale with word that stands twice has one fault, and repair gives tale back":
    let
      broken = TEXT_TALE.replace(SENTENCE.whole, SENTENCE.broken)
      faults = broken.faults(broken.readTextMarked.toNif)
    check faults.len == 1  # `#1605D5`
    check faults.anyIt(it.repairs.anyIt(it.terminal.isNone and broken.mend(it) == TEXT_TALE))


  test "Each ri of article repeats sumti that count gives, in its sentence or before it":
    let
      text = NAME_ARTICLE.sample
      references = text.readTextMarked.toNif.references.filterIt(it.antecedent.isSome)
    check references.mapIt(text[it.antecedent.get]) == ANTECEDENTS  # 7.6, on `#1605D5`
    check references.countIt(".i " in text[it.antecedent.get.b..it.pronoun.a]) == COUNT_FAR


  test "Tale read aloud gives its words back, and fewer where sounds are blurred":
    let
      sentences = TEXT_TALE.sentences.mapIt(TEXT_TALE[it.span].words)
        .filterIt(it.len in WORDS_SPOKEN)
      (clear, blurred) = (sentences.share(is_blurred = false), sentences.share(is_blurred = true))
    check sentences.len >= SENTENCES_SPOKEN_LEAST  # `#1605D5`
    check clear >= SHARE_CLEAR_LEAST
    check blurred >= SHARE_BLURRED_LEAST
    check blurred < clear


  test "Name read aloud leaves words around it as said":
    # Speaker says no digit and no word of other language, so it passes sentences that hold one.
    var
      random = initRand(SEED)
      count, count_back, count_names = 0
    for (_, text) in SAMPLES:
      for sentence in text.sentences:
        let said = text[sentence.span].words
        if not said.anyIt(it.isName): continue
        let back = said.back(random, is_blurred = false)
        count_names += said.countIt(it.isName)
        for at, word in said:
          if word.isName: continue
          inc count
          if back[at]: inc count_back
    checkpoint $count_back & " back of " & $count & ", around names " & $count_names
    check count_names >= NAMES_LEAST  # `#1605D5`
    check 100 * count_back >= SHARE_CLEAR_LEAST * count
