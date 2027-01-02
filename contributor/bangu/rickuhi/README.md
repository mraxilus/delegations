# rickuhi

The name `rickuhi` is the lujvo `ricku'i` of the tanru `tricu kurji`, tree and one who takes care.
It means an arborist, a person who takes care of trees. A path writes the apostrophe as `h`. Each
project of `bangu` takes the name of a role that tends trees, as
[the README of the domain](../README.md) says. The project `ricyso'o` builds the tree of each
sentence, and this project takes care of that tree.

The parser reads a text by the rules of the grammar alone. This project judges what the grammar
cannot see. Its first case is the word `ri`, which repeats an earlier sumti, that is, an earlier
argument of a sentence. Its second case is a letter word such as `dy`, which repeats a sumti by its
first letter. Its third case is the pair `vo'a` and `ke'a`, which the clause around them explains.
Its fourth case is `di'u`, which repeats the sentence before it.

The project finds what each one repeats. A model finds where the writer meant something else.

The project also repairs what the parser marks as wrong
([#918](https://github.com/mraxilus/delegations/issues/918)). Code lists the repairs of each wrong
sentence, and a large language model (LLM) then picks one by the sentences around it. The model also
finds slips that the parser cannot mark, since the sentence still reads.

For speech, the project works before the parser. It turns the sounds that `tsicrepu` hears into the
words that the speaker most likely said. The tree of those words keeps each syllable as it was
heard, with its time.

## What `ri` repeats

`references` takes the tree of a text, in the format that the parser writes. It gives each `ri` of
the text, beside the sumti that the `ri` repeats:

```text
$ nim r --hints:off --path:src --eval:'import std/options, ricysoho, rickuhi
for text in ["la .alis. sipna ne\x27i le ri kumfa",
    "la djan. viska le tricu .i ri se jadni le ri jimca", "la djan. cusku lu ri klama li\x27u"]:
  for one in text.readTextMarked.toNif.references:
    echo text[one.pronoun], " at byte ", one.pronoun.a, " repeats ",
      (if one.antecedent.isSome: text[one.antecedent.get] else: "nothing")'
ri at byte 24 repeats la .alis
ri at byte 27 repeats le tricu
ri at byte 42 repeats le tricu
ri at byte 18 repeats nothing
```

The rules are those of section 7.6 of The Complete Lojban Language, and of four other sections:

- `ri` repeats the last complete sumti before it. A sumti that holds the `ri` is not complete, and
  neither is a sumti whose relative clause holds it (7.10).
- Sumti take their order from where each one begins. So a sumti inside another one is more recent
  than the sumti that holds it.
- `ri` skips each word of `KOhA` but `ti`, `ta`, `tu` and `ri` itself. It also skips letter words.
  A sumti that adds to such a word, as `re do`, counts.
- A later `ri` repeats what the earlier `ri` repeats.
- A subscript counts further back, so `rixire` repeats the last sumti but one.
- A `ri` inside a quotation of `lu` finds only the sumti of that quotation.
- `da'o`, or two `ni'o` in a row, cancel each sumti before them (7.13, 19.3). In a tree that comes
  from speech, one `ni'o` is enough (19.3). A `no'i` takes back what `ni'o` cancelled (19.3). `su`
  erases each sumti before it (19.13).

The answer is what `ri` repeats by those rules, and not what the writer meant. What a writer means
by a pronoun shows how a model finds each place where the two differ.

## What a letter word repeats

A letter word repeats an earlier sumti by its first letter. `references` gives these words too,
where the caller asks for them:

```text
$ nim r --hints:off --path:src --eval:'import std/options, ricysoho, rickuhi
for text in ["la .dorotis. viska lo cmalu nixli .i ny. cmila .i dy. klama",
    "lo gerku goi dy. ku catlu la .dorotis. .i dy. klama", "la .alis. ciska denpa bu"]:
  for one in text.readTextMarked.toNif.references({KindPronoun.Letter}):
    echo text[one.pronoun], " at byte ", one.pronoun.a, " repeats ",
      (if one.antecedent.isSome: text[one.antecedent.get] else: "nothing")'
ny at byte 37 repeats lo cmalu nixli
dy at byte 50 repeats la .dorotis
dy at byte 13 repeats lo gerku
dy at byte 42 repeats lo gerku
denpa bu at byte 16 repeats nothing
```

The rules are those of section 17.9:

- `goi` assigns a letter word to the sumti beside it, until `da'o` or `ni'o ni'o` cancels that.
- A letter word with no assignment repeats the last name or description whose main word begins with
  that letter. So `ny` finds `lo cmalu nixli`, a small girl. Two letter words, as `ty. my`, spell
  the first letters of the last two words.
- The book says that the sumti itself begins with the letter, so that `cy` would find the girl. This
  project leaves the book there, since writers mean the main word. On 219 places of two books, that
  reading is right for 192, and the reading of the book is right for 156. Of eleven other writers,
  seven mean the main word, and two the first one.
- **Look at each letter word that repeats nothing, since the parser cannot see a slip there.** The
  two books hold 10 such words among 2,208, and one reader calls each one a slip. In `py. ro sruri`,
  the `ro` joins the letter word, since a `boi` is missing between them. In a text on spelling, such
  a word names the letter itself, and the book asks for `me'o` before it (17.10).

## What `vo'a` and `ke'a` repeat

`vo'a` repeats the first place of the clause around it, that is, of its bridi. `vo'e` to `vo'u`
repeat the other places. `ke'a` repeats the sumti that a relative clause describes:

```text
$ nim r --hints:off --path:src --eval:'import std/options, ricysoho, rickuhi
for text in ["la .alis. djica lo nu la .djan. lumci vo\x27a", "la .alis. djica lo nu vo\x27a klama",
    "lo gerku poi mi viska ke\x27a cu blabi", "mi djica lo nu ke\x27a klama"]:
  for one in text.readTextMarked.toNif.references({KindPronoun.Reflexive, KindPronoun.Relativized}):
    echo text[one.pronoun], " repeats ",
      (if one.antecedent.isSome: text[one.antecedent.get] else: "nothing"),
      (if one.antecedent_near.isSome: ", or " & text[one.antecedent_near.get] else: "")'
vo'a repeats la .alis, or la .djan
vo'a repeats la .alis, or la .alis
ke'a repeats lo gerku
ke'a repeats nothing
```

- **The book gives two rules for `vo'a`, and the answer holds both.** The list of words at the end
  of the book says that it repeats a place of the main bridi of the sentence. Section 7.8 says that
  it repeats a place of the same bridi, so of the nearest one. `antecedent` follows the list, and
  `antecedent_near` follows the section.
- People mostly follow the list. One reader judged places where the two rules part. The main bridi
  is right in 28 of 28 places of Oz, and in 17 of 21 places of other texts by people. In lojban that
  models wrote here, it is right in 3 of 18, and the nearest one in 14. So take `antecedent_near`
  there, or ask the model (next section).
- Each rule passes over a bridi whose place is the `vo'a` itself, or holds it. So in
  `la .alis. djica lo nu vo'a klama`, both rules give Alice.
- A clause, a remark or a `soi` that ends a sumti is no part of it, where the `vo'a` stands in that
  one. So `la .alis. noi lo vo'a mamta cu melbi` gives Alice too.
- A parenthesis of `to` counts as part of the bridi around it. Where its `toi` is missing, that
  holds for its first sentence alone, since the later ones most likely stand outside it.
- A place that the writer left out gives nothing, since the search repeats words and names nobody.
- `ke'a` finds the nearest clause of `poi`, `noi` or `voi`, and `ke'a xi re` the next one (8.10).
- **Repair the marked sentences first, then look at each `ke'a` that repeats nothing.** It stands in
  no such clause, so a reader cannot tell what it means, and the parser accepts it. The two books
  and the records hold 14 such words among 747. In 7 more, the parser lost the clause, in a sentence
  that it marks as wrong.

## What `di'u` repeats

`di'u` repeats the sentence before it. Alone, it names the words of that sentence. After `la'e`, it
names what the sentence says, as a fact or an event:

```text
$ nim r --hints:off --path:src --eval:'import std/options, ricysoho, rickuhi
for text in ["mi klama .i do nelci la\x27e di\x27u", "mi klama to di\x27u jitfa jufra toi",
    "la .alis. cusku lu mi klama li\x27u .i la .djan. cusku lu di\x27u jitfa jufra li\x27u"]:
  for one in text.readTextMarked.toNif.references({KindPronoun.Utterance}):
    echo text[one.pronoun], " repeats ",
      (if one.antecedent.isSome: text[one.antecedent.get] else: "nothing"),
      (if one.is_fact: ", as a fact" else: "")'
di'u repeats mi klama, as a fact
di'u repeats mi klama
di'u repeats mi klama
```

- A sentence stands between two `.i` or `ni'o`. An address such as `coi do` is one where nothing
  else stands there. A remark of `sei` is none, and nor is a word of attitude alone.
- In the first sentence of a quotation, `di'u` repeats the last sentence of the quotation before,
  since speakers answer each other. The book does not say so. One reader judged 85 such places, and
  that sentence is the right one in 66. The sentence before the quotation is right in 57. Past 30
  words, the search is wrong more often than right, since nothing ends the reach of a quotation.
- In the first sentence of a parenthesis, `di'u` repeats the words that the parenthesis breaks off.
- **In lojban that a model wrote, look at each `di'u` whose `is_fact` is false.** The records of two
  projects here hold 107 such words. In 35 of the 36 that one reader judged, the text means the
  fact, so a `la'e` is missing. The parser accepts each of them.

## What a writer means by a pronoun

Writers often mean other words than the count gives. In `dy plipe fi lo ri ckana`, she jumps on her
own bed. But `ri` skips letter words, so the count gives an earlier sumti. `uses` finds each `ri`
of a text, and letter words, `vo'a` and `di'u` where the caller asks for them. `question` writes a
question on one of them for a model, and `referent` reads the answer:

```text
$ nim r --hints:off --path:src --eval:'import std/[options, strutils], ricysoho, rickuhi
let text = "la .dorotis. cu zvati lo zdani .i dy plipe fi lo ri ckana"
for use in text.uses(text.readTextMarked.toNif):
  echo text.question(use).split("\n\n")[^2..^1].join("\n")
  let referent = text.referent(use, """{"meant": "dy", "chance": 96}""")
  if referent.isSome and referent.get.meant.isSome:
    echo "ri at byte ", referent.get.pronoun.a, " means ", text[referent.get.meant.get]'
Passage: la .dorotis. cu zvati lo zdani .i dy plipe fi lo >>ri<< ckana
The rule gives: lo zdani

ri at byte 49 means dy
```

- `referent` gives nothing where the writer likely meant what the count gives. So each answer names
  a `ri` that a reader can take in a wrong way. The writer can then put the words meant in its
  place, and add a `ku` where two words follow it.
- The question shows about 100 words before the `ri`, the line after its own, and the words of the
  count. No other part of the text goes to the model.
- With `rickuhi/service`, `text.question(use).ask(SCHEMA_REFERENT, ...)` gives the answer. One
  pronoun costs about $0.01 with the large model.
- On one book, the model found 22 of the 23 `ri` that miss, and no false one among the other 99. In
  the lojban records of two projects here, the count misses for about 7 of 10 `ri`, by a sample.
- On 84 `ri` of about 20 other writers, the count misses 17, and the model found each of those. It
  raised 25 flags in all. Of the other eight, four are false, and four stand on unclear places.
- On 119 letter words of the same book, the model found each of the 11 that miss, and no false one.
  It named the right person or thing for all 119.
- For `vo'a`, a flag says that the main bridi gives other words than the writer meant. On 75 places,
  the model found 18 of the 21 misses, with one false flag. `uses` leaves out a `vo'a` whose two
  rules give the same words.
- Where a writer is known to follow the list of words, take `antecedent` and ask nothing. Where one
  is known to follow section 7.8, take `antecedent_near`.
- On 130 places of `di'u` in four texts, the model found each of the 25 that miss. Six of its 31
  flags were false, and five of those only ask for a `la'e` that one can also leave out. `meant`
  gives a sentence or a run of them, and `is_fact` says whether `la'e` belongs before the `di'u`.
  Where the writer means a sentence before the passage, the flag stands and `meant` is wrong.
- Where the writer means the letter itself, as in a text on spelling, `referent` gives the bytes of
  the letter word itself.
- Repair the marked sentences of the text first. The count can pass over words that the parser
  refuses.

## Repairs of a sentence

`faults` takes a text and its tree, and gives each sentence that the parser marks as wrong. Beside
each one, it gives the changes of one word that make the sentence read. `mend` makes one of them:

```text
$ nim r --hints:off --path:src --eval:'import std/options, ricysoho, rickuhi
let text = "mi nelci le do"
for fault in text.faults(text.readTextMarked.toNif):
  echo text[fault.span], ": ", fault.repairs.len, " repairs"
  for repair in fault.repairs:
    if repair.terminal.isNone: echo text.mend(repair)
    elif repair.terminal.get == TERMINAL_BRIVLA: echo text.mend(repair, "mlatu")'
mi nelci le do: 56 repairs
mi nelci do
mi nelci mlatu do
mi nelci le mlatu
mi nelci le mlatu do
mi nelci le do mlatu
```

- A repair takes a word out, puts another word in its place, or adds a word before it. It names the
  class of the new word, since words of one class read alike.
- Where the class is not enough, the repair names the word itself, as `gy` that closes `zoi gy`. The
  field `word` holds it, and `mend` then needs no word from you.
- Words that touch are one word that somebody wrote. So `line` for `lidne` has a repair, though the
  parser reads it as `li ne`.
- Quote marks and brackets stay on their words, as in `"mi klama"` and `(mi klama)`. The parser
  reads them as `lu mi klama li'u` and `to mi klama toi`, and each mark can go out or give place to
  a word too. The answer of a model can write the marks of a text or leave them out.
- The parser reads the text again with each repair, beside the sentences around it. The list holds a
  repair only where the sentence then reads. A sentence that needs changes of two words has none.
  Nor has one that nests too deep for the parser, as 28 `nu` in a row do, so split that one.
- The list holds each such change inside the sentence, and of the `.i` or `ni'o` after it. It
  prefers none of them. It lacks a change by `si`, `sa`, `su` or `fa'o`, which hides an error.
- A sentence inside a quotation of `lu`, `to` or `tu'e` counts as a sentence too, and `fault.span`
  gives that sentence alone. Where the quotation has its closing word, an error in one of them hides
  none in the others.
- The words before a quotation and those after it are one sentence around it. An error of theirs
  shows where the grammar stops, so in the sentence that opens the quotation or in the one that
  closes it. Some repairs of the second kind stand before the quotation, so outside `fault.span`.
- The time of a search follows the sentence with the error, and hardly the quotation around it. In a
  quotation of 900 sentences, one error takes 0.3 to 0.4 s.
- Where a `li'u` closes nothing, the search takes the sentences before it too, since a `lu` can be
  lost in each one. That takes 7 s for 20 short sentences inside another quotation, and 18 s for 40.
- Only what the parser marks has repairs. An error that leaves a sentence that reads stays unseen
  here, and Slips that still read shows how a model finds it.
- Give a text whole. A quotation or a verse that runs over several paragraphs breaks where you cut
  it, and each half is then an error.
- An error of the whole text can stay hidden while another sentence has one. So can an error in a
  quotation that lacks its closing word. So call `faults` again on the text after each repair.

## The pick of a model

`question` writes what a model needs to pick one repair, and `pick` checks its answer. Any model
that answers a question in JSON can stand between them:

```text
$ nim r --hints:off --path:src --eval:'import std/[options, strutils], ricysoho, rickuhi
let text = "mi klama le zarci .i mi klma"
let fault = text.faults(text.readTextMarked.toNif)[0]
echo text.question(fault).split("\n\n")[^1]
let pick = text.pick(fault, """{"repair": 2, "word": "cadzu", "chance": 40}""")
echo text.mend(pick.get.repair, pick.get.word), " ", pick.get.chance' | fold --spaces --width=96
Before: mi klama le zarci
Broken: i mi klma
Repairs:
1. Take `klma` out of `i mi klma`.
2. Put one word of BRIVLA BAI BU BY CAI CAhA COI CUhE DAhO DOI FA FAhA FUhE FUhO GOhA I KI KOhA
LU PU TAhE TO UI VA VAU VEhA VIhA Y ZAhO ZEhA ZI ZOhU in place of `klma` in `i mi klma`.

mi klama le zarci .i mi cadzu 40
```

- The question holds the broken sentence, 15 sentences on each side of it, and the repairs. No other
  part of the text goes into it. So read a whole text at once, and not one sentence of it. The model
  finds many of the lost words in the text around them.
- `pick` takes the number of a repair, the new word, and the chance that the model gives it. It
  gives nothing where the word has another class, or where that sentence still does not read. Nor
  does it where the chance is no whole number from 1 to 100.
- `chance` is a percent, and says how sure the model is that the writer meant this sentence. From 80
  up, 95% of the picks were right on damaged sentences, and below 80 about half. So let code take a
  pick from 80 up, and show a person the others.

`rickuhi/service` asks a model of a service on the internet. The question leaves the machine then,
so ask only about text that may leave it:

```nim
import std/[options, os, strutils]

import ricysoho

import rickuhi, rickuhi/service

let
  text = "mi klama le zarci .i mi klma"
  models = getEnv("RICKUHI_MODELS").split(',')
  key = Key(getEnv("RICKUHI_KEY"))
for fault in text.faults(text.readTextMarked.toNif):
  let
    reply = text.question(fault).ask(SCHEMA_PICK, models[0], key, models[1..^1])
    pick = text.pick(fault, reply.text)
  if pick.isSome: echo text.mend(pick.get.repair, pick.get.word), " ", pick.get.chance
```

- The service bills each question to the owner of the key.
- The caller names each model, since the names change with each release of the service. The first
  one answers. Each other one takes over where the one before it refuses, as `PROVENANCE.md`
  explains.
- The build option `-d:rickuhi.effort=low` saves 4% of the price. With one sentence on each side,
  its answers were about as fast, and about as often right. The build takes `low`, `medium`, `high`
  and `xhigh`. It refuses `max`, where one question of six got no answer.
- A request waits 450 s at most. A machine without a network says so after 10 s.

## Slips that still read

A slip can leave a sentence that is correct lojban with another meaning. For example, `lo troci` is
one who tries, where the writer meant `lo tricu`, a tree. The parser cannot see that. So `question`
asks a model to proofread a passage of the text, and `slips` reads its answer:

```text
$ nim r --hints:off --path:src --eval:'import std/strutils, rickuhi
let text = "mi viska lo clani troci .i lo cipni cu zutse ty"
for passage in text.passages:
  echo text.question(passage).split("\n\n")[^1]
  for slip in text.slips(passage, """{"slips": [{"sentence": 1, "written": "clani troci",
      "meant": "clani tricu", "chance": 96}]}"""):
    echo text[slip.span], " becomes ", slip.meant, ": ", text.mend(slip)'
1. mi viska lo clani troci
2. i lo cipni cu zutse ty

clani troci becomes clani tricu: mi viska lo clani tricu .i lo cipni cu zutse ty
```

- `passages` cuts the text into parts of about 100 words, and each part takes one question. So all
  of the text goes to the model.
- With `rickuhi/service`, `text.question(passage).ask(SCHEMA_SLIPS, ...)` gives the answer. One
  question costs about $0.03 with the large model.
- A flag is a guess about the writer. The model gives a chance for each flag, and `slips` keeps
  those of 80 or more. On two books, about nine of ten such flags were real slips.
- The model misses a fifth to a third of the slips, so a text without a flag can still hold some.
- `slips` leaves out a flag in a sentence that the parser marks. Repair those sentences first.
- It also leaves out a change after which the text around it does not read. Of two flags on the same
  words, it keeps the likelier one.
- Call `mend` on the last slip of the text first, since each change moves the bytes after it. Then
  read the text again, since only each change alone was tried.

## Words of speech

`tsicrepu` writes the sounds that it hears, as `mi,TAV,?a,d?`. A `?` is a sound that nobody could
make out. The parser reads the clear words beside such a sound alone, and about 4 of 10 of those are
wrong. So `guesses` searches for the likeliest row of words, and gives each word its chance.

A listener can also write its guess for an unclear sound, between `¿` and `?`. The search takes the
guess as a hint, since more than one of three is wrong even where somebody said a sound:

| Text of the listener | Meaning                                                    |
|----------------------|------------------------------------------------------------|
| `e'e`                | three clear sounds                                         |
| `e'¿e?`              | an unclear sound, and `e` is the guess                     |
| `¿dj?im`             | two unclear sounds, and the guesses are `d` and `j`        |
| `e'¿?` or `e'?`      | an unclear sound with no guess                             |
| `e?`                 | a clear `e`, and then an unclear sound with no guess       |

A pair holds each sound up to its `?`, over commas too. `tsicrepu` writes this form.

```text
$ nim r --hints:off --path:src --eval:'import rickuhi
let habits = initHabits(["mi na jimpe", "mi tavla do", "do tavla mi", "ma stuzi lo dinju"])
for guess in habits.guesses("mi,TAV,?a,d¿o?.i,ma,stu,zi,lo,DIN,ju"):
  echo guess.word, " ", guess.chance'
mi 99
tavla 99
do 99
i 85
ma 99
stuzi 99
lo 99
dinju 99
```

- `initHabits` counts which word follows which in lojban texts that you give. Give it 20,000 words
  or more, and take texts like the speech that you expect. The library holds no text of its own.
- `chance` is a percent. A word of `CHANCE_SURE`, which is 80, or more needs no second look.
- **About 96 of 100 such words are right, and they are about 70% of the words.** That holds for
  speech that a script simulated. On real recordings, 94 of 100 are right. Show each other word to a
  person, since about half of those are wrong.
- **Where the parser refuses a sentence, the search takes the likeliest words that it reads.** So
  speech that breaks the grammar can come out as other words. Nearly every word that comes in so
  stays under 80.
- Set `is_live = true` while the speech goes on. Its last sentence can then lack its end, as `mi
  klama le` does.
- `span` gives the letters that each word explains, as bytes of the text heard. The signs of a guess
  belong to its word.
- It builds a compound that no text holds from its short forms. A name that no text holds comes out
  as other words.
- A sentence of 20 words takes about 0.1 s. The slowest of the 112 passages of a test takes 1.6 s.
  No model reads the speech, and nothing leaves the machine.
- `toText` writes the words as text.

## Trees of speech

`tsicrepu` also writes each syllable with its time and its doubts, as a leaf for the tree of
`ricyso'o`. `mend` builds the tree of the guessed words, and hangs each leaf under the word that
explains it. The leaf stays as it was heard:

```text
$ nim r --hints:off --path:src --eval:'import std/[sequtils, strutils], ricysoho, rickuhi
let habits = initHabits(["mi na jimpe", "mi tavla do", "do tavla mi", "ma stuzi lo dinju"])
let leaves = """(.nif27) (.lang "cll-21.1")
(slaka 0 2 "MI" 710 1070 (basna 73)) (slaka 3 5 "na" 1070 1530 (basna 50))
(claxu 6 13 "¿dj?im" 1530 1970 (basna 53) (jbini 91) (fange 9))
(slaka 14 17 "pei" 1970 2240 (basna 45)) (denpa 17 18 "." 2240 2240)""".toLeaves
let tree = leaves.mend(habits.guesses(leaves))
for at, word in tree.occurrences:
  let heard = tree.leaves[tree.spanLeaves(at)]
  echo word.text, " from ", heard[0].time_start, " ms: ", heard.mapIt(it.letters).join(" ")'
mi from 710 ms: MI
na from 1070 ms: na
jimpe from 1530 ms: ¿dj?im pei .
```

- `toNif` of the parser writes the tree with its leaves. Every other search of this project reads
  such a tree as it reads a tree of text.
- Take the guesses of the same leaves, since `mend` finds the word of a leaf by its place.
- Each leaf holds the bytes of its whole word, since nothing says which letters a syllable became.
- On 17 real recordings, the tree of the parser holds 111 of the 223 words said, and the tree of
  `mend` holds 192. The parser refuses 27 sentences of the first tree, and 2 of the second.

## In a browser

Compiled with `nim js -d:release`, each call runs in a browser, and a page needs no server for it.
The answers are those of native code on each text tried, under Node 22. Chromium has the same
engine, and nobody tried another browser. `rickuhi/service` alone stays out, since it runs `curl` as
a program of its own.

| Call                                           | Time in Chromium  |
|------------------------------------------------|-------------------|
| `references`, all five kinds, over 574 words   | 0.1 s             |
| `faults`, for a sentence of 4 words            | 0.3 s             |
| `guesses`, for speech of 13 words              | 0.5 to 0.8 s      |

- Each time is of Chromium 159 on a cloud container, on 2027-01-01.
- Native code takes a tenth to a fortieth of that. The parser reads the 574 words first, in 0.1 s.
- A search holds the page until it ends, and a long text takes seconds. So let it run outside the
  thread that draws the page.
- The script with the parser is 2.6 MB, and 0.31 MB once packed.

## Authority

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan. This project follows
version 1.1 of 2016-08-26, as `ricyso'o` does. The suites carry the names of its chapters, and each
assertion on CLL cites its section or example. They hold each example of the book that has a `ri`,
a `vo'a`, a `ke'a`, a `di'u`, or a letter word that repeats a sumti.

Examples 19.47 and 17.24 go against the rule of their own section, and this project follows the
rule. For letter words, it leaves section 17.9 in one point, which What a letter word repeats gives.
The book leaves some points open. The header of `src/rickuhi/antecedents.nim` lists those of these
two, that of `src/rickuhi/bridi.nim` those of `vo'a` and `ke'a`, and that of
`src/rickuhi/utterances.nim` those of `di'u`.

## Build and test

```sh
nim r koch check                             # from repository root: every check
nim r koch test contributor/bangu/rickuhi    # this project alone
```

The build needs the compiler that `rickuhi.nimble` pins. It also needs the Nim package `ricysoho`,
at the commit that `atlas.lock` pins. `nim r koch fetch-deps contributor/bangu/rickuhi` restores it
under `dependencies/`, and `nim r koch test` does so before it runs the suites. The worked example
above runs from the folder of this project, after that restore.

This project publishes no page.

## Status

The search for what each `ri`, letter word, `vo'a`, `ke'a` or `di'u` repeats works, on a text that
breaks a rule too. The search for repairs of one word works, and so do the pick of a model and the
search for slips that still read. A model finds each `ri`, letter word, `vo'a` and `di'u` that
misses what its writer meant.
The search for the words of speech works too, and so do the trees of speech.

All of it runs in Chromium as well. No program or page uses this project yet.
Nothing here has been read line by line by a human.
