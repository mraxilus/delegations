## Hold what this project needs from five texts that each lojban project shows.
##   Table of `rickuhi` on `#1605` names each need, and `#1605D5` asks for this suite.
##   Four of those texts stand in `ricysoho/samples`, read here from clone of its pin.
##     Fifth one is Alice, which git never holds, so no test reads it.
##     It alone holds sentences that parser refuses, and slips that read.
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
  ANTECEDENTS = [
    "loi natmrbritono", "lo cabna glibau", "loi glico prenu", "no panra kamni", "lo bangu",
    "la oksford", "lo ritygu'e",
  ]
    ## List words that each `ri` of article repeats, in order.
    ##   `la oksford` is what 7.6 counts, where writer likely means words of dictionary.
  COUNT_FAR = 2  ## Count those that stand in sentence before one of their `ri`.
  WORDS_SPOKEN = 5..40  ## Bound length of sentence that practice of speech asks for.
  SENTENCES_SPOKEN_LEAST = 28  ## Require as many such sentences of tale, which holds as many.
  SHARE_CLEAR_LEAST = 95  ## Require as many words of clear speech, in percent; run gave 98.6.
  SHARE_BACK_LEAST = 82  ## Require as many of blurred speech with guesses; run gave 87.8.
  NAMES_LEAST = 18  ## Require as many names in article, which holds 22 words of name.


let HABITS = texts(["CLL", "Wikipedia"]).initHabits
  ## Hold habits once, from other texts than tale.


func sample(name: string): string =
  ## Get shared text by its name.
  for (title, text) in SAMPLES:
    if title == name: return text
  doAssert false, "Text should stand in `ricysoho/samples`; got `" & name & "`."


func spoken(): seq[seq[string]] =
  ## List words of each sentence of tale whose length fits practice.
  for sentence in TEXT_TALE.sentences:
    let words = TEXT_TALE[sentence.span].words
    if words.len in WORDS_SPOKEN: result.add words


proc share(is_blurred: bool): int =
  ## Get share of words of tale that search gives back, in percent.
  var
    random = initRand(SEED)
    count, count_back = 0
  for said in spoken():
    let heard = said.speak(random, is_blurred, is_guessed = is_blurred)
    count += said.len
    count_back += said.kept(HABITS.guesses(heard).mapIt(it.word)).countIt(it)
  100 * count_back div count



suite "Internal: Shared Texts":
  test "No shared text holds sentence that parser refuses":
    check SAMPLES.len == COUNT_TEXTS  # `#1605D3`
    for (name, text) in SAMPLES:
      checkpoint name
      check text.faults(text.readTextMarked.toNif).len == 0  # `#1605D5`


  test "Each ri of article repeats sumti that count gives, in its sentence or before it":
    let
      text = NAME_ARTICLE.sample
      references = text.readTextMarked.toNif.references.filterIt(it.antecedent.isSome)
    check references.mapIt(text[it.antecedent.get]) == ANTECEDENTS  # 7.6, on `#1605D5`
    check references.countIt(".i " in text[it.antecedent.get.b..it.pronoun.a]) == COUNT_FAR


  test "Tale read aloud gives its words back":
    check spoken().len >= SENTENCES_SPOKEN_LEAST  # `#1605D5`
    check share(is_blurred = false) >= SHARE_CLEAR_LEAST
    check share(is_blurred = true) >= SHARE_BACK_LEAST


  test "Article holds names that no list of words holds":
    let names = NAME_ARTICLE.sample.readTextMarked.occurrences.countIt(
      it.reading.kind == Kind.Cmene
    )
    check names >= NAMES_LEAST  # `#1605D5`
