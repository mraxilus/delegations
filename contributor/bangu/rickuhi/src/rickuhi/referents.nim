## Ask model what writer meant by each `ri`, and check its answer.
##
##   |-------------------|----------------------------------------------|-------------------------|
##   | Code              | Meaning                                      | Example                 |
##   |-------------------|----------------------------------------------|-------------------------|
##   | `uses`            | each `ri` of text, for one question          |                         |
##   | `question`        | text that asks model what writer meant by it | `lo >>ri<< ckana`       |
##   | `SCHEMA_REFERENT` | form of answer, which service holds to       |                         |
##   | `referent`        | words meant, where count gives other ones    | `dy`                    |
##   |-------------------|----------------------------------------------|-------------------------|
##
##   `references` counts by CLL 7.6 alone, and writers often mean other words than count gives.
##     Two books and records of parser show how often (`PROVENANCE.md`).
##     In books, most such `ri` stand for letter word that count skips, or for what other speaker
##         just said.
##   Code finds passage and count, and checks answer; it names no model, as `picks` does.
##     Cost: caller joins both halves, i.e. `text.referent(use, ask(text.question(use)))`.
##   Each `ri` takes question of its own, so no answer has to say which one it means.
##     Cost: text that holds many `ri` close together goes out many times.
##   Passage holds about `WORDS_BEFORE` words before `ri`, and line after its own.
##     Cost: model misses what only page further up names.
##   Question gives words of count, since model then judges one claim and not whole passage.
##   Answer names words meant as they stand in passage, so code can show where they stand.
##     Rejected: code puts those words in place of `ri`. Its text can then read with other tree,
##         as `lo lo mudypre rijno siltci` does with no `ku`, so writer makes that change.
##   Referent is guess about writer, so person who can judge it decides.

{.experimental: "strictFuncs".}

import std/[json, options, sequtils, strutils]

import ./[antecedents, repairs, slips]


type  #  Define what one question holds, and what answer to it says.
  Use* = object  ## Define one `ri` of text, beside passage that shows what it means.
    reference*: Reference  ## Hold `ri`, and sumti that count gives it.
    passage: Slice[int]  # Bytes of text that question shows.

  Referent* = object  ## Define what writer likely meant by `ri`, where count gives other words.
    pronoun*: Slice[int]  ## Hold bytes of `ri`.
    meant*: Option[Slice[int]]
      ## Hold bytes of words that name what writer meant, nearest ones before `ri`.
      ##   Empty where passage before `ri` lacks words as model wrote them, or where they are `ri`.
    chance*: int  ## Hold chance that writer meant other words than count gives, up to 100.


const  #  Fix what model reads, and which answer counts.
  CHANCE_OTHER_LEAST* = 50
    ## Require as much chance that writer meant other words, i.e. more likely than not.
    ##   `PROVENANCE.md` gives share of real ones, and why bar stands lower than that of slips.
  WORDS_BEFORE = 100  ## Show as many words before line of `ri`, where text holds them.
  MARKS = (opening: ">>", closing: "<<")  ## Mark `ri` that question asks for.
  WORD_RI = "ri"
  TASK = """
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
""".replace("\\\n", "")
    ## Say what model does with passage; figures of `PROVENANCE.md` hold for these words alone.
    ##   Backslash joins line to next one, since model reads each paragraph as one line.
  SCHEMA_REFERENT* = """
{"type": "object", "properties": {"meant": {"type": "string"}, "chance": {"type": "integer"}},
"required": ["meant", "chance"], "additionalProperties": false}
"""  ## Give form of answer as JSON Schema.



#[ Question ]#

func uses*(text, nif: string): seq[Use] =
  ## Find each `ri` of text, beside count and passage around it, in order of text.
  ##   Read NIF as `references` does, and raise `ValueError` where it does.
  ##   Cost: parser reads text once more here, to cut it into lines.
  let
    lines = text.sentences.mapIt(it.lines).concat
    references = nif.references
  for reference in references:
    let at = lines.filterIt(it.a <= reference.pronoun.a).high
    doAssert at >= 0, "Line should hold each `ri` that tree holds; got `" & text & "`."

    # Go back over whole lines, until passage holds enough words.
    var
      first = at
      count = 0
    while first > 0 and count < WORDS_BEFORE:
      dec first
      count += text[lines[first]].splitWhitespace.len
    result.add Use(
      reference: reference, passage: lines[first].a .. lines[min(at + 1, lines.high)].b
    )


func question*(text: string, use: Use): string =
  ## Write question that asks model what writer meant by one `ri`.
  let
    (pronoun, antecedent) = (use.reference.pronoun, use.reference.antecedent)
    before = text[use.passage.a ..< pronoun.a].shown
    after = text[pronoun.b + 1 .. use.passage.b].shown
    marked = MARKS.opening & text[pronoun] & MARKS.closing
  result = TASK & "\nPassage: " & @[before, marked, after].filterIt(it.len > 0).join(" ") & "\n\n"
  if antecedent.isSome: result.add "The rule gives: " & text[antecedent.get].shown & "\n"
  else:
    result.add "The rule gives nothing here, since the `ri` reaches no complete sumti before it.\n"



#[ Answer ]#

proc referent*(
  text: string, use: Use, answer: string, chance_least = CHANCE_OTHER_LEAST
): Option[Referent] =
  ## Read answer of model as what writer meant, where that is likely not what count gives.
  ##   Give nothing where chance is lower, or where answer names words of count itself.
  let
    parsed =
      try: answer.parseJson
      except ValueError: return
    (pronoun, antecedent) = (use.reference.pronoun, use.reference.antecedent)
    (written, chance) = (parsed{"meant"}.getStr, parsed{"chance"}.getInt)
  if parsed{"meant"}.isNil or parsed{"meant"}.kind != JString: return
  if chance notin chance_least..100: return
  if antecedent.isSome and text.places(antecedent.get, written) == @[antecedent.get]: return
  var found = Referent(pronoun: pronoun, chance: chance)
  let
    places = text.places(use.passage.a ..< pronoun.a, written)
    named = written.toLowerAscii.strip(chars = Whitespace + {'.'})
  if places.len > 0 and named notin ["", WORD_RI]: found.meant = some(places[^1])
  some(found)
