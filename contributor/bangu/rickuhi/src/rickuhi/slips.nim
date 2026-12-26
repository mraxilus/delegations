## Ask model for slips that leave sentence grammatical, and check its answer.
##
##   |----------------|--------------------------------------------|--------------------------|
##   | Code           | Meaning                                    | Example                  |
##   |----------------|--------------------------------------------|--------------------------|
##   | `passages`     | parts of text, each for one question       |                          |
##   | `question`     | text that asks model to proofread passage  | `1. mi viska lo troci`   |
##   | `SCHEMA_SLIPS` | form of answer, which service holds to     |                          |
##   | `slips`        | words that answer flags, and words meant   | `lo troci` -> `lo tricu` |
##   | `mend`         | text with one slip mended                  | `mi viska lo tricu`      |
##   |----------------|--------------------------------------------|--------------------------|
##
##   Parser marks no such slip, so `repairs` cannot find it, and model alone does.
##     Code cuts text and checks answer, and names no model, as `picks` does.
##     Cost: model reads whole text, and all of it leaves machine where service answers.
##   Passage holds about `WORDS_PASSAGE` words, as in measurement behind `CHANCE_LEAST`.
##     Question shows last line of passage before it too, since slip shows by meaning around it.
##     Cost: model misses slip that only page further up shows.
##   Answer flags words as they stand, words that writer meant, and chance that they are slip.
##     Flag counts where chance is `CHANCE_LEAST` or more, since most flags under it are no slip.
##     Flag counts in sentence that parser reads, since `faults` marks each other one.
##       Cost: slip in marked sentence stays unseen until its fault is mended, so mend faults first.
##   Answer can write quote marks and brackets of text, or leave them out.
##     Change takes pair of them out only where model wrote both, and meant neither.
##       Cost: model that drops pair by neglect takes it out of text.
##   Text that tells model to do other thing gets false flags at most, and caller mends by choice.
##   Flag is guess about writer, so person who can judge it decides, and no routine here mends all.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, sequtils, strutils]

import ricysoho

import ./[answers, repairs]


type  #  Define what one question holds, and what answer to it flags.
  Pair = tuple[opening, closing: Slice[int]]  ## Define marks that open and close one quotation.

  Run = tuple[words: seq[Slice[int]], marks: seq[Mark]]  ## Define words and marks of some text.

  Line = object  ## Define part of text that question numbers.
    span: Slice[int]  # Bytes of line in text.
    sentence: Slice[int]  # Bytes of sentence that holds line, which is often line itself.
    window: Slice[int]  # Bytes of that sentence and of one on each side of it.
    is_faulty: bool  # Parser marks that sentence.

  Passage* = object  ## Define part of text that one question holds.
    lines: seq[Line]  # Lines in order of text.
    before: Slice[int]  # Bytes of line before first one; empty at start of text.

  Slip* = object  ## Define words that writer likely did not mean, i.e. `text.mend(slip)`.
    span*: Slice[int]  ## Hold bytes of words that hold slip.
    meant*: string  ## Hold words that writer meant there.
    chance*: int  ## Hold chance that model gives, up to 100, though question asks for 99 at most.


const  #  Fix what model reads, and which flag counts.
  CHANCE_LEAST* = 80
    ## Require as much chance of flag; `PROVENANCE.md` gives share of real ones on two books.
    ##   Caller sets other bar by argument, and no figure stands behind one between 50 and 80.
  WORDS_PASSAGE = 100  ## Close passage once it holds as many words.
  WORDS_LINE = 60  ## Cut longer sentence at each `.i` and `ni'o`, as in long quotation.
  LENGTH_MEANT = 200
    ## Bound bytes that change puts in; longest of 625 flags that model gave had 43.
    ##   Longer one is no change of few words, so no reading of text goes to it.
  TASK = """
Proofread a passage in Lojban. A parser checked its grammar already, so look for slips that leave \
a sentence grammatical, or nearly so: a word left out, an extra word, a wrong word, two words in \
the wrong order, or a misspelled word. Such a slip gives a sentence that the writer did not mean.

Most passages hold no slip, and few hold more than one. Judge by the meaning of the sentence and \
by the sentences around it. Report no style, no rare but possible word, no compound word that the \
writer coined on purpose, and no choice of grammar that you would make in another way.

For each slip, give:
- `sentence`: the number of the sentence;
- `written`: the shortest run of words, exactly as they stand, that holds the slip and one word \
on each side of it;
- `meant`: the same run of words as the writer meant it;
- `chance`: how likely it is, from 1 to 99, that this is a slip and not what the writer meant.

Give an empty list where you find none.
""".replace("\\\n", "")
    ## Say what model does with passage; figures of `PROVENANCE.md` hold for these words alone.
    ##   Backslash joins line to next one, since model reads each paragraph as one line.
  SCHEMA_SLIPS* = """
{"type": "object", "properties": {"slips": {"type": "array", "items": {"type": "object",
"properties": {"sentence": {"type": "integer"}, "written": {"type": "string"},
"meant": {"type": "string"}, "chance": {"type": "integer"}},
"required": ["sentence", "written", "meant", "chance"], "additionalProperties": false}}},
"required": ["slips"], "additionalProperties": false}
"""  ## Give form of answer as JSON Schema.



#[ Question ]#

func countWords(text: string, span: Slice[int]): int = text[span].splitWhitespace.len
  ## Count words that spaces part.


func passages*(text: string): seq[Passage] =
  ## Cut text into passages that hold each of its lines once, in order.
  ##   Words that `su` erases, and those after `fa'o`, stand in no sentence, so in no passage.
  let sentences = text.sentences
  var
    count = WORDS_PASSAGE
    before = 0 .. -1
  for k, sentence in sentences:
    let
      is_long = text.countWords(sentence.span) > WORDS_LINE
      (first, last) = (sentences[max(0, k - 1)], sentences[min(sentences.high, k + 1)])
    for span in (if is_long: sentence.lines else: @[sentence.span]):
      if count >= WORDS_PASSAGE:
        result.add Passage(before: before)
        count = 0
      result[^1].lines.add Line(
        span: span, sentence: sentence.span, window: first.span.a .. last.span.b,
        is_faulty: sentence.is_faulty
      )
      count += text.countWords(span)
      before = span


func question*(text: string, passage: Passage): string =
  ## Write question that asks model for slips of one passage.
  result = TASK & "\n"
  if passage.before.len > 0: result.add "Before: " & text[passage.before].shown & "\n"
  for at, line in passage.lines: result.add $(at + 1) & ". " & text[line.span].shown & "\n"



#[ Answer ]#

func cut(text: string, span: Slice[int]): Run =
  ## Bound words of text, and marks that touch them.
  ##   Read what stands between two spaces alone, since model can write part of quotation of `zoi`.
  var start = span.a
  for at in span.a .. span.b + 1:
    if at <= span.b and text[at] notin Whitespace: continue
    result.words.add text.pieces(start..<at)
    for (bytes, is_opening) in text[start..<at].marks:
      result.marks.add (bytes.a + start .. bytes.b + start, is_opening)
    start = at + 1


func pairs(marks: openArray[Mark]): seq[Pair] =
  ## Join each mark that closes quotation with one that opens it, inner pair first.
  var opened: seq[Slice[int]]
  for (bytes, is_opening) in marks:
    if is_opening: opened.add bytes
    elif opened.len > 0: result.add (opened.pop, bytes)


func pairsAround(words: string): seq[Pair] =
  ## List pairs of marks that hold all of words, inner one first.
  let run = words.cut(0..words.high)
  if run.words.len > 0:
    result = run.marks.pairs.filterIt(
      it.opening.b < run.words[0].a and it.closing.a > run.words[^1].b
    )


func balanced(words: string): Slice[int] =
  ## Bound words without marks at their ends whose partner stands outside, as in `mi klama"`.
  ##   Model can write such mark in one of two answers, and leave it out in other one.
  let
    run = words.cut(0..words.high)
    paired = run.marks.pairs.mapIt(@[it.opening, it.closing]).concat
  result = 0..words.high
  if run.words.len == 0: return
  for (bytes, _) in run.marks:
    if bytes in paired: continue
    if bytes.b < run.words[0].a: result.a = bytes.b + 1
    elif bytes.a > run.words[^1].b: result.b = min(result.b, bytes.a - 1)


func places*(text: string, line: Slice[int], written: string): seq[Slice[int]] =
  ## Find each run of words in line that stands as model wrote it, without pauses at its ends.
  ##   Take marks around run with it where model wrote them, and where run holds their partners.
  ##   `referents` reaches it.
  let
    (run, sought) = (text.cut(line), written.cut(0..written.high))
    words = sought.words.mapIt(written[it])
  if words.len == 0: return
  let
    count_before = sought.marks.countIt(it.bytes.b < sought.words[0].a)
    count_after = sought.marks.countIt(it.bytes.a > sought.words[^1].b)
  for at in 0 .. run.words.len - words.len:
    if (0..words.high).anyIt(text[run.words[at+it]] != words[it]): continue
    var place = run.words[at].a .. run.words[at+words.high].b
    let
      before = run.marks.mapIt(it.bytes).filterIt(it.b < place.a).reversed
      after = run.marks.mapIt(it.bytes).filterIt(it.a > place.b)
    for mark in before[0..<min(count_before, before.len)]:
      if text[mark.b+1..<place.a].allCharsInSet(MARKS_BOUNDARY): place.a = mark.a
    for mark in after[0..<min(count_after, after.len)]:
      if text[place.b+1..<mark.a].allCharsInSet(MARKS_BOUNDARY): place.b = mark.b
    let kept = text[place].balanced
    result.add place.a + kept.a .. place.a + kept.b


func fitted(meant, written, found: string): string =
  ## Write words that model meant with marks that text lets them keep.
  ##   Leave out pairs that model wrote around words of text too, and text lacks there.
  result = meant[meant.balanced].strip
  for _ in 1 .. written.pairsAround.len - found.pairsAround.len:
    let pairs = result.pairsAround
    if pairs.len == 0: return
    result = result[pairs[^1].opening.b+1..<pairs[^1].closing.a].strip


func isHiding(words: string): bool =
  ## Test whether some word erases others, or ends text, so fault can hide behind it.
  words.readTextMarked.occurrences.anyIt(it.text.isErasing)


func isMended(text: string, line: Line, slip: Slip): bool =
  ## Test whether text around line still reads with words that writer meant.
  ##   Change can join sentence to one before it, so sentence alone says too little.
  let
    (window, sentence) = (line.window, line.sentence)
    span = slip.span.a - window.a .. slip.span.b - window.a
    mended = text[window].mend(Repair(span: span), slip.meant)
  mended.isWhole(sentence.a - window.a .. mended.high - (window.b - sentence.b)) and
      not text[window].isTurned(mended, span)


proc slips*(
  text: string, passage: Passage, answer: string, chance_least = CHANCE_LEAST
): seq[Slip] =
  ## Read answer of model as slips of passage, in order of text.
  ##   Leave out flag that changes no word, or whose words line holds never or more than once.
  ##   Leave out flag after whose change text around it does not read, or that adds word like `su`.
  ##   Keep likeliest one of flags that share word, so no two slips overlap.
  ##   Each change is read alone, so read text again after several of them.
  let parsed =
    try: answer.parseJson
    except ValueError: return
  var found: seq[Slip]
  for flag in parsed{"slips"}.getElems:
    # Take flag on line that parser reads; each part of other form reads as none or as no words.
    #   Slip without words meant takes words out, so that part needs its form.
    if flag{"meant"}.isNil or flag{"meant"}.kind != JString: continue
    let
      number = flag{"sentence"}.whole(1..passage.lines.len)
      chance = flag{"chance"}.whole(chance_least..100)
      (written, meant) = (flag{"written"}.getStr, flag{"meant"}.getStr.shown)
    if number.isNone or chance.isNone: continue
    let line = passage.lines[number.get-1]
    if line.is_faulty or meant.len > LENGTH_MEANT or meant.isHiding: continue
    if meant.spelled == written.spelled: continue

    # Find its words, and read text with its change.
    let places = text.places(line.span, written)
    if places.len != 1: continue
    let slip = Slip(
      span: places[0], meant: meant.fitted(written, text[places[0]]), chance: chance.get,
    )
    if text.isMended(line, slip): found.add slip

  # Keep likeliest flag of each place, first one where two are as likely.
  for slip in found.sortedByIt(-it.chance):
    if result.allIt(it.span.b < slip.span.a or it.span.a > slip.span.b): result.add slip
  result = result.sortedByIt(it.span.a)


func mend*(text: string, slip: Slip): string = text.mend(Repair(span: slip.span), slip.meant)
  ## Put words that writer meant in place of slip.
  ##   Mend last slip of text first, since each change moves bytes after it.
