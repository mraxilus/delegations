## Give markup of syllables and of card of one, which page writes as it stands.
##   Page writes each letter as listener gave it, so text on page is text that parser reads.
##   Apart from elements of browser, so suite reads markup with no browser (`test_shown.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, sequtils, strformat]

import ../../src/tsicrepu/leaves
import ./words


func toMarkup*(leaves: openArray[Leaf]; first, at: int; is_parted = false): string =
  ## Give markup of next leaves: button for each syllable, and mark for each pause.
  ##   Caller counts leaves before these in `first`, and bytes of their text in `at`.
  ##   Leaves of new speech are parted from those before them by new line, for eye alone.
  ##   Syllable that is not clear differs in form too, since colour alone tells some people nothing.
  var at = at
  if is_parted: result.add "<br>"
  for i, leaf in leaves:
    if at < leaf.start: result.add "<span class=\"break\">,</span>"
    at = leaf.finish
    case leaf.kind
    of KindLeaf.Pause: result.add "<span class=\"stop\">.</span> "
    of KindLeaf.Syllable, KindLeaf.Missing:
      let name = if leaf.kind == KindLeaf.Missing: "leaf gap" else: "leaf"
      result.add &"<button type=\"button\" class=\"{name}\" data-leaf=\"{first + i}\">" &
          &"{leaf.letters}</button>"


func reasons*(leaf: Leaf): seq[Reason] =
  ## List each reason that syllable is not clear, likeliest first.
  if leaf.kind != KindLeaf.Missing: return
  Reason.toSeq.filterIt(leaf.chances[it] > 0).sortedByIt(-int(leaf.chances[it]))


func toCard*(leaf: Leaf, language: Language): string =
  ## Give markup of card of one syllable: its kind, its time, its stress, then its reasons.
  let kind = if leaf.kind == KindLeaf.Missing: Message.CardMissing else: Message.CardSyllable
  result = &"<h2 class=\"name\" lang=\"jbo\" translate=\"no\">{leaf.letters}</h2>" &
      &"<p class=\"kind\">{kind.words(language)}</p>" &
      &"<p>{language.span(int(leaf.time_start), int(leaf.time_finish))}</p>"
  if leaf.stress.isSome: result.add &"<p>{language.stress(int(leaf.stress.get))}</p>"
  let reasons = leaf.reasons
  if reasons.len == 0: return
  result.add &"<p class=\"label\">{Message.CardReasons.words(language)}</p><ul>"
  for reason in reasons:
    result.add &"<li><b>{language.share(int(leaf.chances[reason]))}</b> " &
        &"{reason.words(language)}</li>"
  result.add "</ul>"
