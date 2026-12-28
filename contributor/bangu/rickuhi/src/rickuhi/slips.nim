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
##   Passage holds about `WORDS_PASSAGE` words, as in measurement behind `CHANCE_SLIP_LEAST`.
##     Question shows last line of passage before it too, since slip shows by meaning around it.
##     Cost: model misses slip that only page further up shows.
##   Answer flags words as they stand, words that writer meant, and chance that they are slip.
##     Flag counts from chance `CHANCE_SLIP_LEAST` up, since most flags under it are no slip.
##     Flag counts in sentence that parser reads, since `faults` marks each other one.
##       Cost: slip in marked sentence stays unseen until its fault is mended, so mend faults first.
##   Quote marks and brackets at ends of words stay as text has them.
##     So answer can write them or leave them out.
##     Pair goes out where model wrote it and meant none, and comes in where model meant it alone.
##       Cost: model that drops pair by neglect takes it out of text.
##     Flag whose change leaves one half of pair in text does not count.
##   Text that tells model to do other thing gets false flags at most, and caller mends by choice.
##   Flag is guess about writer, so person who can judge it decides, and no routine here mends all.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, sequtils, strutils]

import ricysoho

import ./[answers, repairs]


type  #  Define what one question holds, and what answer to it flags.
  Run = tuple[words: seq[Slice[int]], marks: seq[Mark]]  ## Define words and marks of some text.

  Side = object  ## Define quote marks and brackets on one side of some words.
    marks: seq[Slice[int]]  # Bytes of each one that touches words from there, nearest one first.
    count: int  # Count of marks inside words whose partner stands on that side.

  Phrase = object  ## Define words that stand together in text, and marks on each side.
    span: Slice[int]  # Bytes from first word to last.
    before: Side
    after: Side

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
  CHANCE_SLIP_LEAST* = 80
    ## Require as much chance of flag; `PROVENANCE.md` gives share of real ones on two books.
    ##   Caller sets other bar by argument, and no figure stands behind one between 50 and 80.
  WORDS_PASSAGE = 100
    ## Close passage once it holds as many words; figures hold for this length, and none compares
    ##     others.
  WORDS_LINE = 60
    ## Cut longer sentence at each `.i` and `ni'o`, as in long quotation.
    ##   Of 171 sentences of corpora and of two books past it, 143 hold quotation or bracket.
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


func phrase(run: Run, at, count: int): Phrase =
  ## Bound `count` words of run from word `at`, with marks on each side.
  if count == 0: return Phrase(span: 0 .. -1)
  let
    span = run.words[at].a .. run.words[at+count-1].b
    start = if at > 0: run.words[at-1].b else: low(int)
    finish = if at + count < run.words.len: run.words[at+count].a else: high(int)
  var is_after_next = false
  result.span = span
  for (bytes, is_opening) in run.marks:
    if bytes.a notin start..finish: continue
    if bytes.a in span:
      if is_opening: inc result.after.count
      elif result.after.count > 0: dec result.after.count
      else: inc result.before.count
    elif bytes.a < span.a:
      # Mark that closes holds words before these, and so does each one before that.
      if is_opening: result.before.marks.insert bytes else: result.before.marks.setLen 0
    else:
      is_after_next = is_after_next or is_opening
      if not is_after_next: result.after.marks.add bytes


func phrase(words: string): Phrase =
  ## Bound all of some words, with marks at their ends.
  let run = words.cut(0..words.high)
  run.phrase(0, run.words.len)


func phrases(text: string, line: Slice[int], written: string): seq[Phrase] =
  ## Find each run of words in line that stands as model wrote it.
  let
    run = text.cut(line)
    words = written.spelled
  if words.len == 0: return
  for at in 0 .. run.words.len - words.len:
    if (0..words.high).allIt(text[run.words[at+it]] == words[it]):
      result.add run.phrase(at, words.len)


func countPairs(phrase: Phrase): int =
  ## Count pairs of marks that hold all of phrase, and touch it on each side.
  let (before, after) = (phrase.before, phrase.after)
  max(0, min(before.marks.len - before.count, after.marks.len - after.count))


func places*(text: string, line: Slice[int], written: string): seq[Slice[int]] =
  ## Bound each run of words in line that stands as model wrote it, without pauses at its ends.
  ##   Take marks around run with it where run holds their partners, and pairs that model wrote.
  ##   `referents` reaches it.
  let count_pairs = written.phrase.countPairs
  for phrase in text.phrases(line, written):
    let
      count = min(count_pairs, phrase.countPairs)
      (before, after) = (phrase.before, phrase.after)
      count_before = min(before.count + count, before.marks.len)
      count_after = min(after.count + count, after.marks.len)
    result.add (if count_before > 0: before.marks[count_before-1].a else: phrase.span.a) ..
      (if count_after > 0: after.marks[count_after-1].b else: phrase.span.b)


func change(found, written, meant: Phrase): Option[tuple[place, words: Slice[int]]] =
  ## Bound words of text that slip takes out, and words of answer that take their place.
  ##   Marks at ends of both stay as text has them, since model can leave them out.
  ##     Pair goes out where model wrote it and meant none, and comes in where model meant it alone.
  ##     Mark goes out or comes in with its partner inside words, too.
  ##   Give none where that leaves one half of pair in text.
  let
    count_out = max(0, min(written.countPairs, found.countPairs) - meant.countPairs)
    count_in = max(0, meant.countPairs - max(written.countPairs, found.countPairs))
  var (place, words) = (found.span, meant.span)
  for (was, now, is_before) in [
    (found.before, meant.before, true), (found.after, meant.after, false),
  ]:
    if was.count == now.count and count_out + count_in == 0: continue
    let (outs, ins) = (was.count + count_out, now.count + count_in)
    if outs > was.marks.len or ins > now.marks.len: return
    if outs > 0 and is_before: place.a = was.marks[outs-1].a
    if outs > 0 and not is_before: place.b = was.marks[outs-1].b
    if ins > 0 and is_before: words.a = now.marks[ins-1].a
    if ins > 0 and not is_before: words.b = now.marks[ins-1].b
  some((place, words))


func paused(words: string, span: Slice[int]): string =
  ## Give some of words with pauses that touch them, as name needs.
  var (start, finish) = (span.a, span.b)
  while start > 0 and words[start-1] == '.': dec start
  while finish in 0..<words.high and words[finish+1] == '.': inc finish
  words[start..finish]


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
  text: string, passage: Passage, answer: string, chance_least = CHANCE_SLIP_LEAST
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
    let phrases = text.phrases(line.span, written)
    if phrases.len != 1: continue
    let change = phrases[0].change(written.phrase, meant.phrase)
    if change.isNone: continue
    let slip = Slip(
      span: change.get.place, meant: meant.paused(change.get.words), chance: chance.get,
    )
    if text.isMended(line, slip): found.add slip

  # Keep likeliest flag of each place, first one where two are as likely.
  for slip in found.sortedByIt(-it.chance):
    if result.allIt(it.span.b < slip.span.a or it.span.a > slip.span.b): result.add slip
  result = result.sortedByIt(it.span.a)


func mend*(text: string, slip: Slip): string = text.mend(Repair(span: slip.span), slip.meant)
  ## Put words that writer meant in place of slip.
  ##   Mend last slip of text first, since each change moves bytes after it.
