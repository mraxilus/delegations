## Ask model what writer meant by each pronoun of text, and check its answer.
##
##   |-------------------|----------------------------------------------|-------------------------|
##   | Code              | Meaning                                      | Example                 |
##   |-------------------|----------------------------------------------|-------------------------|
##   | `uses`            | each pronoun of text, for one question       |                         |
##   | `KindAsked`       | `ri`, letter words, `vo'a` and `di'u`        |                         |
##   | `question`        | text that asks model what writer meant by it | `lo >>ri<< ckana`       |
##   | `SCHEMA_REFERENT` | form of answer, which service holds to       |                         |
##   | `referent`        | words meant, where rule gives other ones     | `dy`                    |
##   |-------------------|----------------------------------------------|-------------------------|
##
##   `references` finds words by rules of CLL 7.4, 7.6, 7.8 and 17.9, and writers often mean others.
##     Two books and records of parser show how often (`PROVENANCE.md`).
##     In books, most such `ri` stand for letter word that count skips, or for what other speaker
##         just said.
##     Letter word can also name letter itself, as `denpa bu` does in text on spelling (17.10).
##     CLL gives two rules for `vo'a`, and each writer follows one of them.
##       So question gives words of both, and `vo'a` whose rules agree takes no question.
##       Cost: rule with no words reads as place left out, even in `lo mamta be vo'a cu klama`.
##   Code finds passage and words of rule, and checks answer; it names no model, as `picks` does.
##     Cost: caller joins both halves, i.e. `text.referent(use, ask(text.question(use)))`.
##   Each pronoun takes question of its own, so no answer has to say which one it means.
##     Cost: text that holds many of them close together goes out many times.
##   Passage holds about `WORDS_BEFORE` words before pronoun, and line after its own.
##     Cost: model misses what only page further up names.
##   Question gives words of rule, since model then judges one claim and not whole passage.
##   Answer names words meant as they stand in passage, so code can show where they stand.
##     Rejected: code puts those words in place of `ri`. Its text can then read with other tree,
##         as `lo lo mudypre rijno siltci` does with no `ku`, so writer makes that change.
##   Answer on `di'u` names sentences by number, which question writes before each one.
##     Sentence can be long, and can stand twice in passage, so its words name it badly.
##     Cost: number counts in its own question alone, so answer means nothing without its `Use`.
##   Referent is guess about writer, so person who can judge it decides.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, sequtils, strutils]

import ./[answers, antecedents, pronouns, repairs, slips, utterances]


type  #  Define what one question holds, and what answer to it says.
  KindAsked* = range[KindPronoun.Ri .. KindPronoun.Utterance]
    ## Define pronouns that writers use past their rule, so that model judges them.
    ##   `ke'a` is none, since each one in sample that some clause holds follows rule.
    ##     One that no clause holds breaks it, and `references` alone tells so (`PROVENANCE.md`).

  Use* = object  ## Define one pronoun of text, beside passage that shows what it means.
    reference*: Reference  ## Hold pronoun, and sumti or sentence that its rule gives it.
    passage: Slice[int]  # Bytes of text that question shows.
    sentences: seq[Slice[int]]  # Bytes of each sentence that begins in passage, for `di'u` alone.

  Referent* = object  ## Define what writer likely meant by pronoun, where rule gives other words.
    pronoun*: Slice[int]  ## Hold bytes of pronoun.
    meant*: Option[Slice[int]]
      ## Hold bytes of words that name what writer meant, nearest ones before pronoun.
      ##   Empty where passage before it lacks words as model wrote them, or where they are `ri`.
      ##   Same bytes as `pronoun` where letter word names letter itself, as `me'o` says (17.10).
      ##   Run of sentences where pronoun is `di'u`, and last one can be that around it.
      ##     So `la .alis. klama gi'e jinvi la'e di'u` can mean what stands before its `gi'e`.
      ##     Empty where run reaches past pronoun, since `di'u` names no later sentence.
    is_fact*: bool
      ## Tell that writer meant what sentence says, and not its words, so that `la'e` is due (7.4).
    chance*: int  ## Hold chance that writer meant other words than rule gives, up to 100.


const  #  Fix what model reads, and which answer counts.
  CHANCE_REFERENT_LEAST* = 50
    ## Require as much chance that writer meant other words, i.e. more likely than not.
    ##   `PROVENANCE.md` gives share of real ones, and why bar stands lower than that of slips.
  WORDS_BEFORE = 100
    ## Show as many words before line of pronoun, where text holds them.
    ##   Words of rule stand within so many for 92% of letter words of two books, and for 99% of
    ##       other pronouns.
  MARKS = (opening: ">>", closing: "<<")  ## Mark pronoun that question asks for.
  PREFIX_FACT = "la'e "  ## Open answer on `di'u` that means what sentence says.
  TASKS: array[KindAsked, string] = ["""
In Lojban, the word `ri` stands for something that the text named before. The grammar book has a \
rule for it: `ri` repeats the last complete sumti (noun phrase) before it, and the rule skips most \
pronouns and letter words such as `dy`. Writers often break this rule, and mean something else.

Read the passage, and find what the writer meant by the `ri` between the marks `>>` and `<<`. \
Judge by the meaning of the passage: who does what, who speaks to whom, and what each thing can be \
or have. The words that the rule gives are right unless the meaning speaks against them.

Give:
- `meant`: what the writer meant, in the words of the passage exactly as they stand, from the \
nearest place before the `ri` that names it. A letter word or another pronoun is such a place too, \
but `ri` itself is none;
- `chance`: how likely it is, from 1 to 99, that the writer meant something else than the words of \
the rule. Two names of one person or thing are the same here, so they are no reason for a high \
chance.
""".replace("\\\n", ""), """
In Lojban, a letter word such as `dy`, `cy` or `.abu` can stand for something that the text named \
before. The usual rule: it repeats the last sumti (noun phrase) before it whose main word begins \
with that letter, so `gy` can be `lo barda gerku`. A string of letter words such as `tymy` takes \
one letter from each word of a name. Writers often break this rule, and mean something else with \
that letter in its name.

Read the passage, and find what the writer meant by the letter word between the marks `>>` and \
`<<`. Judge by the meaning of the passage: who does what, who speaks to whom, and what each thing \
can be or have. The words that the rule gives are right unless the meaning speaks against them.

Give:
- `meant`: the name or the description of what the writer meant, in the words of the passage \
exactly as they stand, from the nearest place before the letter word. Take the words of the rule \
where they are right. Another letter word or pronoun is no answer. But where the writer means the \
letter or the sign itself, as a text on spelling does, give the letter word between the marks;
- `chance`: how likely it is, from 1 to 99, that the writer meant something else than the words of \
the rule. Two names of one person or thing are the same here, so they are no reason for a high \
chance.
""".replace("\\\n", ""), """
In Lojban, the word `vo'a` stands for the first place of a bridi (clause) around it, that is, for \
who or what does or is the thing that the bridi says. In the same way, `vo'e` stands for its \
second place. The grammar book gives two rules, and each writer follows one or the other. By the \
first rule, that bridi is the main bridi of the whole sentence. So in \
`la .alis. djica lo nu la .djan. prami vo'a`, Djan loves Alice. By the second rule, it is the \
nearest one around the word, so there Djan loves himself. A bridi whose first place is `vo'a` \
itself does not count, so in `la .alis. djica lo nu vo'a klama`, Alice goes by both rules.

A writer can leave a place out. It still means someone or something, which the passage shows. So \
in `la .alis. klama .i djica lo nu citka lo vo'a plise`, both rules give Alice, though no word \
fills either place.

Read the passage, and find what the writer meant by the word between the marks `>>` and `<<`. \
Judge by the meaning of the passage: who does what, who speaks to whom, and what each thing can be \
or have.

Give:
- `meant`: the name or the description of what the writer meant, in the words of the passage \
exactly as they stand, from the nearest place before the word that names it. A letter word or \
another pronoun is such a place too, but another `vo'a` is none;
- `chance`: how likely it is, from 1 to 99, that the writer meant something else than the first \
rule gives. Two names of one person or thing are the same here, so they are no reason for a high \
chance. Nor is a place that no word fills, where the passage means the same one there.
""".replace("\\\n", ""), """
In Lojban, the word `di'u` stands for the words of an earlier sentence, as "that sentence" does in \
English. With `la'e` before it, `la'e di'u` stands for what that sentence says: a fact, an event \
or an idea, as "that" does in "that is good news". The usual rule: it is the last sentence before \
the one that holds `di'u`. In the first sentence of a speech, it is the last sentence of the \
speech before. Writers break this in two ways. They reach back past an answer or an aside to an \
earlier sentence. And they write `di'u` alone where they mean the fact, and not the words.

Read the passage. A number in brackets stands before each sentence and names it. A sentence can \
hold others, as one that quotes a speech does, and it then goes on after them. Find what the \
writer meant by the `di'u` between the marks `>>` and `<<`. Judge by the meaning of the passage: \
who does what, who speaks to whom, and what each thing can be or have. What the rule gives is \
right unless the meaning speaks against it.

Give:
- `meant`: the number of the sentence that the writer meant, as `4`. Where the writer meant \
several sentences, give the first and the last one, as `3-5`. Write `la'e` before the number where \
the writer meant what the sentence says, as `la'e 4`. Words can be said, heard, written, read, \
quoted, misspelled or hard to understand. What they say can be good, strange, known, done, wanted, \
decided or the cause of something;
- `chance`: how likely it is, from 1 to 99, that the writer meant something else than the rule \
gives. A `la'e` that the writer left out counts as something else. A longer run of sentences that \
ends with the one of the rule does not.
""".replace("\\\n", "")]
    ## Say what model does with passage; figures of `PROVENANCE.md` hold for these words alone.
    ##   Backslash joins line to next one, since model reads each paragraph as one line.
  NOTHING = "The rule gives nothing here.\n"
    ## Say that rule finds no words, where question would give them.
  NOTHING_RI = "The rule gives nothing here, since the `ri` reaches no complete sumti before it.\n"
  SCHEMA_REFERENT* = """
{"type": "object", "properties": {"meant": {"type": "string"}, "chance": {"type": "integer"}},
"required": ["meant", "chance"], "additionalProperties": false}
"""  ## Give form of answer as JSON Schema.



#[ Question ]#

func isSettled(reference: Reference): bool =
  ## Test whether both rules of `vo'a` give same words, so that no question is left.
  reference.kind == KindPronoun.Reflexive and reference.antecedent.isSome and
    reference.antecedent == reference.antecedent_near


func uses*(text, nif: string, kinds: set[KindAsked] = {KindPronoun.Ri}): seq[Use] =
  ## Find each pronoun of text, beside words of its rule and passage around it, in order of text.
  ##   Leave out each `vo'a` whose two rules give same words.
  ##   Give `ri` alone where caller names no kinds, since each question has its price.
  ##   Read NIF as `references` does, and raise `ValueError` where it does.
  ##   Cost: parser reads text once more here, to cut it into lines, and each quotation again.
  ##     So text with one long quotation takes about five times as long as parser (`PROVENANCE.md`).
  var kinds_search: set[KindPronoun]
  for kind in kinds: kinds_search.incl kind
  let
    lines = repairs.sentences(text).mapIt(it.lines).concat
    sentences = if KindPronoun.Utterance in kinds_search: utterances.sentences(nif) else: @[]
    references = nif.references(kinds_search)
  for reference in references:
    if reference.isSettled: continue
    let at = lines.filterIt(it.a <= reference.pronoun.a).high
    doAssert at >= 0, "Line should hold each pronoun that tree holds; got `" & text & "`."

    # Go back over whole lines, until passage holds enough words, and sentence of `di'u`.
    let reach =
      if reference.kind == KindPronoun.Utterance and reference.antecedent.isSome:
        reference.antecedent.get.a
      else: reference.pronoun.a
    var
      first = at
      count = 0
    while first > 0 and (count < WORDS_BEFORE or lines[first].a > reach):
      dec first
      count += text[lines[first]].splitWhitespace.len
    let passage = lines[first].a .. lines[min(at + 1, lines.high)].b
    result.add Use(
      reference: reference, passage: passage, sentences: sentences.filterIt(it.a in passage)
    )


func numbered(text: string, use: Use): string =
  ## Write passage with number before each sentence, and marks around pronoun.
  let pronoun = use.reference.pronoun
  var marks: seq[tuple[at: int, mark: string]]
  for k, sentence in use.sentences: marks.add (sentence.a, "[" & $(k + 1) & "] ")
  marks.add (pronoun.a, MARKS.opening)
  marks.add (pronoun.b + 1, MARKS.closing)
  var at = use.passage.a
  for mark in marks.sortedByIt(it.at):  # Sort is stable, so number stands before mark.
    result.add text[at ..< mark.at] & mark.mark
    at = mark.at
  (result & text[at .. use.passage.b]).shown


func questionUtterance(text: string, use: Use): string =
  ## Write question on `di'u`, whose answer is number of sentence.
  ##   Find sentence of rule by its first byte, since parenthesis repeats part of one alone.
  let
    reference = use.reference
    number =
      if reference.antecedent.isNone: -1
      else: use.sentences.mapIt(it.a).find(reference.antecedent.get.a)
    given =
      if number < 0: NOTHING
      elif reference.is_fact: "The rule gives: what sentence " & $(number + 1) & " says\n"
      else: "The rule gives: the words of sentence " & $(number + 1) & "\n"
  TASKS[reference.kind] & "\nPassage: " & text.numbered(use) & "\n\n" & given


func question*(text: string, use: Use): string =
  ## Write question that asks model what writer meant by one pronoun.
  if use.reference.kind == KindPronoun.Utterance: return text.questionUtterance(use)
  let
    (pronoun, antecedent) = (use.reference.pronoun, use.reference.antecedent)
    before = text[use.passage.a ..< pronoun.a].shown
    after = text[pronoun.b + 1 .. use.passage.b].shown
    marked = MARKS.opening & text[pronoun] & MARKS.closing
    edges = text.marksAround(pronoun)
    passage = before & (if before.len > 0 and not edges.is_opened: " " else: "") & marked &
        (if after.len > 0 and not edges.is_closed: " " else: "") & after
  result = TASKS[use.reference.kind] & "\nPassage: " & passage & "\n\n"
  if use.reference.kind == KindPronoun.Reflexive:
    for (rule, sumti) in {"first": antecedent, "second": use.reference.antecedent_near}:
      let given =
        if sumti.isSome: ": " & text[sumti.get].shown
        else: " a place that the writer left out."
      result.add "The " & rule & " rule gives" & given & "\n"
  elif antecedent.isSome: result.add "The rule gives: " & text[antecedent.get].shown & "\n"
  else: result.add (if use.reference.kind == KindPronoun.Ri: NOTHING_RI else: NOTHING)



#[ Answer ]#

func plain(words: string): string =
  ## Write words with no capital, and with no mark at their ends.
  words.toLowerAscii.spelled.join(" ")


func run(use: Use, numbers: string): Option[Slice[int]] =
  ## Bound sentences that answer names by first and last number, where passage holds both.
  ##   Give nothing where last one begins past pronoun.
  let parts = numbers.split('-').mapIt(it.strip)
  if parts.len > 2 or parts.anyIt(it.len == 0 or it.len > 4 or not it.allCharsInSet(Digits)): return
  let (first, last) = (parts[0].parseInt, parts[^1].parseInt)
  if first notin 1..last or last > use.sentences.len: return
  if use.sentences[last-1].a > use.reference.pronoun.a: return
  some(use.sentences[first-1].a .. use.sentences[first-1 ..< last].mapIt(it.b).max)


func isNested(a, b: Slice[int]): bool =
  ## Test whether one slice holds other one, as sentence holds speech that it quotes.
  b.len > 0 and ((a.a >= b.a and a.b <= b.b) or (b.a >= a.a and b.b <= a.b))


func referentUtterance(use: Use, written: string, chance: int): Option[Referent] =
  ## Read answer on `di'u`; give nothing where it says what rule and text say.
  let
    reference = use.reference
    is_fact = written.startsWith(PREFIX_FACT)
    meant = use.run(if is_fact: written[PREFIX_FACT.len..^1] else: written)
  if meant.isSome and is_fact == reference.is_fact and
      meant.get.isNested(reference.antecedent.get(0..<0)):
    return
  some(Referent(pronoun: reference.pronoun, meant: meant, is_fact: is_fact, chance: chance))


proc referent*(
  text: string, use: Use, answer: string, chance_least = CHANCE_REFERENT_LEAST
): Option[Referent] =
  ## Read answer of model as what writer meant, where that is likely not what rule gives.
  ##   Give nothing where chance is lower, or where answer names words of rule itself.
  let
    parsed =
      try: answer.parseJson
      except ValueError: return
    (pronoun, antecedent) = (use.reference.pronoun, use.reference.antecedent)
    written = parsed{"meant"}.getStr
    chance = parsed{"chance"}.whole(chance_least..100)
  if parsed{"meant"}.isNil or parsed{"meant"}.kind != JString: return
  if chance.isNone: return
  if use.reference.kind == KindPronoun.Utterance:
    return use.referentUtterance(written.plain, chance.get)
  if antecedent.isSome and written.plain == text[antecedent.get].plain: return
  var found = Referent(pronoun: pronoun, chance: chance.get)
  let (named, places) = (written.plain, text.places(use.passage.a ..< pronoun.a, written))
  if named == text[pronoun].plain:
    if use.reference.kind == KindPronoun.Letter: found.meant = some(pronoun)
  elif named.len > 0 and places.len > 0: found.meant = some(places[^1])
  some(found)
