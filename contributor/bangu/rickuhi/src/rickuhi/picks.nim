## Ask model which repair writer most likely meant, and check its answer.
##
##   |---------------|----------------------------------------------|---------------------|
##   | Code          | Meaning                                      | Example             |
##   |---------------|----------------------------------------------|---------------------|
##   | `question`    | text that asks model to pick from repairs    | `2. Put one word …` |
##   | `SCHEMA_PICK` | form of answer, which service holds model to |                     |
##   | `pick`        | repair and word that answer names            | `{"repair": 2, …}`  |
##   |---------------|----------------------------------------------|---------------------|
##
##   Code finds repairs and checks answer, and model alone reads meaning.
##     Model is any function from question to answer, so this module names none and calls none.
##     Cost: caller joins both halves, i.e. `text.pick(fault, ask(text.question(fault)))`.
##   Question shows sentence, fifteen sentences on each side, and repairs.
##     Model finds lost word in text around it, so more sentences bring back more words.
##     Model reads no other part of text, so rest of long one never leaves machine.
##     Cost: model misses subject that only text further away names.
##     Rejected: one sentence on each side, which brought back fewer words (`SENTENCES_AROUND`).
##   Answer is number of repair, new word and its chance, so it is short and names one repair.
##     Text that tells model to do other thing gets one such repair at most.
##     Rejected: answer is whole repaired sentence, which code compares with broken one.
##       Model left out part that needed no repair, and changed spaces inside quotation.
##     Cost: model cannot give repair that list lacks.
##   Pick is guess about writer, so model says how sure it is, as for slip and for referent.
##     Every pick comes back, and those two drop unsure ones, since sentence is broken either way.
##       Cost: caller that mends by code has to choose bar; `PROVENANCE.md` gives share at 80.
##     Rejected: chance that code gives by kind of repair, whose shares turn around on real faults.
##   Answer is JSON of `SCHEMA_PICK`, since models add reasons to answer that question describes.

{.experimental: "strictFuncs".}

import std/[json, options, sequtils, strutils]

import ricysoho

import ./[answers, repairs]


type Pick* = object  ## Define repair that answer names, i.e. `text.mend(pick.repair, pick.word)`.
  repair*: Repair  ## Hold repair of list.
  word*: string  ## Hold new word, of class that repair names; empty where word goes out alone.
  chance*: int  ## Hold chance that model gives, up to 100, though question asks for 99 at most.


const  #  Fix what model reads.
  SENTENCES_AROUND* = 15
    ## Count sentences that question shows on each side of broken one; its test reaches it.
    ##   Trial counted what stands between two `.i`, and `ni'o` opens sentence here too.
    ##     So fifteen show as much text as twelve of trial, by 1.04 times over 55 of its questions.
    ##   Of lost and replaced words, one of trial brought back 62%, four 69% and twelve 73%.
    ##   Thirty brought back 1.6 points more, and each question cost half as much again.
  WORDS_AROUND = 2
    ## Count words that show place of repair, on each side of it.
    ##   Two stand once in their sentence at 99% of places of corpora and of two books, and one word
    ##       at 90% to 94%.
  TASK = """
One word of a Lojban sentence is wrong. The writer left a word out, put an extra word in, wrote \
another word in its place, or misspelled it. Find the sentence that the writer most likely meant. \
The sentences before it and after it show the subject.

Each numbered repair makes the sentence grammatical. A repair that puts a word in names the word, \
or the classes of word (selma'o, BRIVLA or CMENE) that fit there. Choose one repair, and its word.

Give:
- `repair`: the number of the repair;
- `word`: the word that it puts in, or nothing where it takes a word out;
- `chance`: how likely it is, from 1 to 99, that this gives the very sentence that the writer meant.
""".replace("\\\n", "")
    ## Say what model does with sentence; figures of `PROVENANCE.md` hold for these words alone.
    ##   Backslash joins line to next one, since model reads each paragraph as one line.
  SCHEMA_PICK* = """
{"type": "object", "properties": {"repair": {"type": "integer"}, "word": {"type": "string"},
"chance": {"type": "integer"}}, "required": ["repair", "word", "chance"],
"additionalProperties": false}
"""  ## Give form of answer as JSON Schema.



#[ Question ]#

func around(text: string, fault: Fault): tuple[before, after: string] =
  ## Show sentences on each side of fault; empty where text has none.
  ##   Each sentence of quotation counts as one, so long quotation shows its near part alone.
  let
    lines = text.sentences.mapIt(it.lines).concat
    before = lines.filterIt(it.b < fault.span.a)
    after = lines.filterIt(it.a > fault.span.b)
  if before.len > 0:
    result.before = text[before[max(0, before.len - SENTENCES_AROUND)].a .. before[^1].b].shown
  if after.len > 0:
    result.after = text[after[0].a .. after[min(after.high, SENTENCES_AROUND - 1)].b].shown


func isFixed(repair: Repair): bool = repair.terminal.isNone or repair.word.len > 0
  ## Test whether repair leaves no word to pick.


func choices(fault: Fault): seq[seq[Repair]] =
  ## Group repairs that model reads as one, i.e. those that put some word in at one place.
  for repair in fault.repairs:
    let is_same = result.len > 0 and result[^1][^1].span == repair.span and
        not result[^1][^1].isFixed and not repair.isFixed
    if is_same: result[^1].add repair
    else: result.add @[repair]


func described(text: string, words: openArray[Slice[int]], choice: openArray[Repair]): string =
  ## Say what repairs of one choice do, and show words around their place.
  let
    span = choice[0].span
    left = words.filterIt(it.b < span.a)
    right = words.filterIt(it.a > span.b)
    start = if left.len > 0: left[max(0, left.len - WORDS_AROUND)].a else: span.a
    finish = if right.len > 0: right[min(right.high, WORDS_AROUND - 1)].b else: span.b
    classes = "one word of " & choice.mapIt($it.terminal.get(TERMINAL_BRIVLA)).join(" ")
    given = if choice[0].word.len > 0: "`" & choice[0].word & "`" else: classes
    place = "`" & text[start..finish].shown & "`"
  if choice[0].terminal.isNone: return "Take `" & text[span] & "` out of " & place & "."
  if span.len > 0: return "Put " & given & " in place of `" & text[span] & "` in " & place & "."
  let (before, after) = (text[start ..< span.a].shown, text[span.a..finish].shown)
  result = "Put " & given
  if before.len == 0: result.add " before `" & after & "`."
  elif after.len == 0: result.add " after `" & before & "`."
  else: result.add " between `" & before & "` and `" & after & "`."


func question*(text: string, fault: Fault): string =
  ## Write question that asks model for repair that writer most likely meant.
  ##   Give empty question where fault has no repair, since model has nothing to pick from.
  if fault.repairs.len == 0: return ""
  let
    (before, after) = text.around(fault)
    words = text.words
  result = TASK & "\n"
  if before.len > 0: result.add "Before: " & before & "\n"
  result.add "Broken: " & text[fault.span].shown & "\n"
  if after.len > 0: result.add "After: " & after & "\n"
  result.add "Repairs:\n"
  for at, choice in fault.choices:
    result.add $(at + 1) & ". " & text.described(words, choice) & "\n"



#[ Answer ]#

func isMended(text: string, fault: Fault, pick: Pick): bool =
  ## Test whether sentence of fault reads with pick, beside rest of text.
  ##   Words of one class read alike, but for word that closes quotation of `zoi`.
  ##   Repair can stand in earlier sentence, and fault of one between is its own.
  let
    mended = text.mend(pick.repair, pick.word)
    grown = mended.len - text.strip(leading = false).len
    (place, span) = (pick.repair.span, fault.span)
  if place.b < span.a - 1:
    mended.isWhole(place.a - 1 .. place.b + grown + 1) and
        mended.isWhole(span.a + grown .. span.b + grown)
  else: mended.isWhole(min(place.a, span.a) .. max(place.b, span.b) + grown)


proc pick*(text: string, fault: Fault, answer: string): Option[Pick] =
  ## Read answer of model as repair of list and its word, and keep it where sentence then reads.
  ##   Give nothing where answer names no such repair, or no whole chance from 1 to 100.
  ##     So caller asks again or leaves text alone.
  let
    parsed =
      try: answer.parseJson
      except ValueError: return
    written = parsed{"word"}.getStr.strip
    # Model can write word with quote mark that touches it in text.
    word = if written.marks.len > 0: written.spelled.join(" ") else: written
    choices = fault.choices
    number = parsed{"repair"}.whole(1..choices.len)
    chance = parsed{"chance"}.whole(1..100)
  if number.isNone or chance.isNone: return
  let choice = choices[number.get-1]

  # Find repair of class that word has, where repair names no word itself.
  var found = Pick(repair: choice[0], word: choice[0].word, chance: chance.get)
  if not choice[0].isFixed:
    let
      terminal = word.strip(chars = {'.'}).readWord.toTerminal
      repairs = choice.filterIt(it.terminal == terminal)
    if repairs.len == 0: return
    (found.repair, found.word) = (repairs[0], word)
  if text.isMended(fault, found): some(found) else: none(Pick)
