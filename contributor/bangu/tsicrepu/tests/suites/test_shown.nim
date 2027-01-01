## Hold markup of page to leaves: page shows text that parser reads, and card says what leaf says.
##   Browser reads markup back in `tests/browser/suite_speech.nim`; suite here needs none.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, strutils, unittest]

import ../../app/page/[shown, words]
import ../../src/tsicrepu
import ./speaker


func bare(markup: string): string =
  ## Drop each element of markup, and keep its text.
  var is_text = true
  for letter in markup:
    case letter
    of '<': is_text = false
    of '>': is_text = true
    elif is_text: result.add letter
    else: discard



suite "Internal: Markup of page":
  test "page shows text of leaves, with space after each pause, where line can break":
    for speech in speechesRandom():
      let leaves = speech.toLeaves
      check leaves.toMarkup(0, 0).bare == leaves.toText.replace(".", ". ")


  test "markup of leaves given in two parts is markup of all":
    var state = initRand(0)
    for speech in speechesRandom():
      let
        leaves = speech.toLeaves
        count = state.rand(leaves.len)
        first = leaves[0..<count]
        at = if count > 0: first[^1].finish else: 0
      check first.toMarkup(0, 0) & leaves[count..^1].toMarkup(count, at) == leaves.toMarkup(0, 0)
      check leaves.toMarkup(count, at, is_parted = true) == "<br>" & leaves.toMarkup(count, at)


  test "each syllable is button that gives its place, and one that is not clear says so in class":
    for speech in speechesRandom():
      let
        leaves = speech.toLeaves
        markup = leaves.toMarkup(0, 0)
      check markup.count("<button") == leaves.countIt(it.kind != KindLeaf.Pause)
      check markup.count("class=\"leaf gap\"") == leaves.countIt(it.kind == KindLeaf.Missing)
      for i, leaf in leaves:
        check ("data-leaf=\"" & $i & "\">" & leaf.letters & "</button>" in markup) ==
            (leaf.kind != KindLeaf.Pause)


  test "card gives letters, kind, time and stress of its leaf, and reasons of unclear one alone":
    for speech in speechesRandom():
      for leaf in speech.toLeaves:
        if leaf.kind == KindLeaf.Pause: continue  # Pause has no card.
        let
          (titles, card) = (leaf.toTitles(Language.English), leaf.toParts(Language.English))
          reasons = leaf.reasons
          kind = if reasons.len > 0: Message.CardMissing else: Message.CardSyllable
        check ("translate=\"no\">" & leaf.letters & "</h2>") in titles
        check (">" & kind.words(Language.English) & "<") in titles
        check Language.English.span(int(leaf.time_start), int(leaf.time_finish)) in card
        check ("Stress: " in card) == leaf.stress.isSome
        check (Message.CardReasons.words(Language.English) in card) == (reasons.len > 0)
        check (reasons.len > 0) == (leaf.kind == KindLeaf.Missing)
        check card.count("<li>") == reasons.len


  test "reasons come likeliest first, and none that has no chance":
    let leaf = [unclear()].toLeaves[0]
    check leaf.reasons == [Reason.Noise, Reason.Quiet, Reason.Cut]  # `CHANCES` of `speaker.nim`.
