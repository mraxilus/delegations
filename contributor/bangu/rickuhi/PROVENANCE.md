# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-24 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a contributor project, from the brief of the Architect on #918. The parser `ricyso'o` checks
grammar alone, and marks each error of a text in its tree. This project judges the meaning that the
grammar cannot see. It also lists the repairs of each sentence that the parser marks. Then it asks a
large language model (LLM) which repair the writer most likely meant. And it guesses the words of
speech from the sounds that `tsicrepu` hears.

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, version 1.1 of
2016-08-26, from the Logical Language Group. The text read is the page
`cll_v1.1_xhtml-no-chunks` at `lojban.org/publications/cll/`, on 2026-12-22. Its SHA-256 opens with
`60ca21669a399efd`. The first edition at `lojban.github.io/cll` gives each rule of section 7.6 in
the same words, by a comparison of both texts on that date. It numbers its examples in another way.

## Reading through ricysoho

**This project requires the parser as a package, at one commit of `main` that `atlas.lock` pins.**
It holds no copy of a module of the parser. `contributor/bangu/rictadni/PROVENANCE.md`, Reading
through ricysoho, gives the reasons for that route, and this project takes it unchanged.

- Origin: this repository on GitHub, in the folder `contributor/bangu/ricysoho`. The commit is
  `d7a4152cfa12a24e8363d8c96a48d68312568bff`, the newest one of `main` that changed more there than
  the record, at 01:20 UTC on 2027-01-02. It holds version 0.9.11. The licence is the Prosperity
  Public License 3.0.0, as `ricysoho.nimble` gives it.
- `crier` comes from `curator/crier` in the same clone, at the same commit and under the same
  licence. The reader of records of the parser imports it, and `suites/test_laws.nim` imports that
  reader. So `nim.cfg` names a second folder of the clone, and no module of `src/` needs it.
- `tallier` comes from `contributor/common/tallier` in the same clone, by the same terms.
  `tests/probes.nim` alone imports it (Tests). Cost: the pin of the parser moves it too.
- Rejected: the feature `page` of the parser, which asks for `crier` too. It clones this whole
  repository a second time.
- `ricysoho/samples` holds four example texts that each lojban project shows, as #1605 has it.
  `suites/test_shared.nim` imports them as a caller does (Tests).
- The suites read the examples of CLL, the samples of Tatoeba and Wikipedia, and the reader of
  records from the clone. A relative path that stays inside this project reaches them, since they
  stand outside the `srcDir` of the parser. So no text with a licence of its own is copied here.
- Cost: a new pin can change a sample, and then a floor of `suites/test_laws.nim` can fail.

**The search reads the NIF that the parser writes, and not the tree in memory.** NIF is what #918
names as the input, and what live text and a page already give. `readModule` of the parser gives one
flat list of nodes that point into that text, and `toTree` rebuilds a tree from each outer node.
Cost: a caller in Nim writes the tree and reads it back.
A plain lojban text in place of NIF raises `ValueError`. Verified by `suites/test_laws.nim`.

**A node that marks an error is of no rule here.** The parser writes into such a node the rule where
the grammar stopped, and its `rule` then gives that name. A walk that takes it for the rule of the
node can leave out the broken sentence. So `isRule` of `pronouns.nim` answers no for each such node.
Each walk imports the parser without `rule`, so one that reads it directly does not build.

- Verified by `suites/test_laws.nim`. It writes each rule of the grammar in turn into the marks of
  20 random texts, and no answer changes. It fails where any one of the three walks takes the rule
  from a mark.
- Cost: a walk that needs the place where the grammar stopped has to read `stop`. None does today.
- `isRule` compares the numbers that the parser gives its rules. A constant takes each number from
  the parser by the name of the rule, so a wrong name does not build. The probe `findPronouns` ran
  1.24 M instructions so. With an `isRule` that compares names and is not `inline`, it ran 1.51 M.
  Both counts are of 2026-12-31 with version 0.7.0 of the parser, by `koch count-costs` (Tests).
- Cost: a walk that compares `number` of a node by hand still builds. The law then has to find it.

## What a ri counts

**`references` finds the sumti that each `ri` repeats, by the rules of CLL alone.** It does not
guess what the writer meant. The header of `antecedents.nim` gives each rule with its section, and
the points that CLL leaves open. This section gives the reasons that the header leaves out.

**One sumti counts once, with its quantifier and its relative clauses.** The grammar names seven
rules for a sumti, 90 to 97 of 21.1, and most sumti pass through all of them. A rule that adds a
word around one sumti extends that sumti. A rule that joins two sumti makes a third one.

Rejected: each node of the seven rules counts, as the prototype on #918 has it. Then the `ri` of
`la .alis. noi viska ri` would repeat `la .alis.`, which the clause still describes. Section 7.10
says that `ri` cannot stand for the sumti that a relative clause describes, since that sumti is not
complete there. Cost: no `ri` finds `le gerku` inside `re le gerku`.

**A possessor counts with the relative clause that describes it.** Rule 111 of 21.1 puts the two
under no node of their own, as in `le la .alis. noi melbi ku'o gerku`. So the search adds one sumti
for both, and a later `ri` repeats `la .alis. noi melbi ku'o`. Rejected: the possessor alone counts,
complete before its clause, which lets a `ri` in the clause repeat it.

**`ri` skips each cmavo of `KOhA` but `ti`, `ta`, `tu` and `ri`.** Section 7.6 says that `ri` skips
most of the others, then names the `ti`-series and `ri` alone as kept.

- Evidence for this set: the examples of CLL need `mi`, `do` and `ko'a` skipped, as 6.61, 10.95 and
  13.87 do. No example needs any other cmavo kept.
- Evidence against it: 7.6 keeps `ti` because its referent can change when a speaker repeats it.
  By 7.13, that reason also holds for `zo'e`, `zu'i` and `ma`.
- The page BPFK Section: Anaphoric Pro-sumti at `mw.lojban.org`, read on 2026-12-22, proposes to
  keep `ce'u`, `ma`, `zo'e` and `zu'i` too. It is a proposal, and CLL does not hold it.
- What would show this set wrong: a sentence of CLL that lets `ri` repeat one of those four.
- A skipped word counts once a quantifier or a relative clause extends it, as `re do` or
  `mi noi melbi`. Section 7.6 names the words alone, and says nothing of these.

**A quotation counts as a sumti, so Example 19.47 goes against this search.** CLL contradicts itself
here, and the search follows the general rule.

- Evidence against the search: section 19.9 says in its prose, and not only in its translation,
  that the `ri` after `lo'u le ninmu cu morsi le'u` refers to the speaker.
- Evidence for it: 7.6 gives `ri` the last complete sumti, and lists what `ri` skips. No quotation
  is in that list. The prose of 19.9 says why `ri` cannot reach `le ninmu`, and gives no reason to
  pass the quotation itself.
- An entry on the errata page of CLL at `mw.lojban.org`, read on 2026-12-22, says that the example
  is wrong. Nobody approved that entry.
- The parser takes the same side on nine other examples. It follows the rule, and refuses each
  example (`contributor/bangu/ricysoho/PROVENANCE.md`, le se ciska girzu pe `CLL`).
- Cost: a writer who follows 19.9 gets another answer. One use of the 55 has a quotation of `lo'u`
  right before its `ri`.

**`ri` finds nothing rather than a guess.** Where a quotation holds no sumti before its `ri`, 7.6
allows an earlier quotation that is close in time and context. Example 7.48 shows one such pair,
and no rule says how close any other pair must be. So the result is empty, in that example too, and
a caller sees that the search does not decide.

**`no'i` resumes what `ni'o` dropped.** By 19.3, `ni'o ni'o` cancels all pro-sumti of `KOhA`, and
`no'i` resumes the pro-sumti that the last `ni'o` dropped. So `ri` follows both rules, or neither.
Each `no'i` goes one `ni'o` further back, as 19.3 has it for nested topics. The sumti after that
`ni'o` stay in the count, since no rule cancels them. Cost: the subscripts that label a topic are
not read.

**One `ni'o` cancels in speech, where writing needs two.** By 19.3, speech has one level fewer. A
tree comes from speech where any syllable, gap or pause in it holds a time, as agreed on #1605. So
`references` reads the whole tree before it counts.

- The rule holds for the guessed words of `mend`, and a false `ni'o` there cuts each later `ri` off.
  That is rare. In 299 simulated passages with 71 `ni'o`, the search wrote 68, and 67 of them were
  said. The 17 recordings hold none, and got none. A script counted this on 2026-12-25, and is not
  kept.
- Cost: a caller who has speech without times, as text alone, gets the count for writing.

**A bare `ri` is seen through, and a longer one is not.** `ri goi ko'a` and `re ri` hold words of
their own, so a later `ri` gives those words. Cost: a reader takes one more step to the first sumti.

**The lists of a search grow with the text.** Article IV.6 asks for fixed storage where the domain
is small and closed, and a text is neither. The parser returns sequences for the same reason.

Verified by `suites/test_antecedents.nim`, which replicates each example of CLL 1.1 that holds a
`ri`. `suites/test_laws.nim` compares the search with a slow statement of 7.6.

## What a letter word repeats

**A letter word repeats the last name or description whose main word begins with it.** So `ny`
repeats `lo crino nixli`, the green girl. Section 17.9 says that the sumti itself begins with the
letter, which gives `cy` for that girl. The search leaves the book there, since writers do. Three
readings of 17.9 ran on places of two Lojban translations, each judged against its English original.

| Reading of 17.9                                  | Alice, of 100 | Oz, of 119 | Both |
|--------------------------------------------------|---------------|------------|------|
| The first word, as the book says                 | 71            | 85         | 71%  |
| The first word, and no event, as `lo nu`         | 74            | 91         | 75%  |
| The main word, and no event, as the search reads | 84            | 108        | 88%  |

- Alice chose the reading, and Oz tested it. The rule of the test stood on #918 before the run on
  Oz. It asked the main word to be right in more places than the first word.
- Section 17.9 also gives more letters, one for each word of a name. So more letters spell the last
  words of a sumti, the main word last.
- Evidence for the book: its examples alone. In 17.23, `le gerku` has one word, so that example
  fits both readings.
- Of eleven other writers, seven mean the main word, two mean the first one, and two give no vote
  (Other writers). What would show the main word wrong: a sample where more writers mean the first
  one.
- A letter word that counts as right where a nearer rule gives the same words by chance is possible.
  No figure holds how often.

**Example 17.24 goes against its own rule, and the search follows the rule.** It gives `symyjy` to
`la stivn. mark. djonz.`, whose last word begins with `d` in lojban. The rule says "begins in
Lojban". The letters are those of the English name. With `symydy`, the search finds the name.

**`goi` assigns letters on either side, and a quotation hides nothing.** A speaker who answers uses
the letters of the other one, as both translations do throughout. Rejected: a quotation bounds
letter words as it bounds `ri`. No section says so for them, and 7.6 speaks of `ri` alone.

- An assignment counts from its `goi`, so a later one wins, and a letter word before it keeps the
  sumti that it had. Letters that open the sumti, as in `gy. goi le gerku`, take it at once.
- A pronoun beside `goi` gives the sumti that it repeats. So `ri goi dy` assigns no word `ri`. Where
  both sides are letter words, the right one takes what the left one repeats. If the left one
  repeats nothing, it takes what the right one repeats. No section gives this order.
- `ni'o ni'o` and `da'o` cancel each assignment, by 7.13 and 19.3. They leave names in reach, since
  a letter word that finds a name by its rule needs no assignment.
- Cost: `da'o` inside a quotation ends each assignment, those of the text around it too.
- A subscript makes letter words another name, which `goi` alone can give. No rule says which sumti
  a letter word with a subscript would repeat else.

**In the two books, each letter word that repeats nothing is a slip that the parser does not mark.**
The books hold 2,208 letter words that stand for a sumti, and 10 of them repeat nothing. One reader,
who is a model, calls each of the 10 a slip:

- Seven lack a `boi`, as `py ro sruri`. In six, a number joins the letter word, as in Example 17.27.
  In the other one, a second letter word joins it.
- Three write `jebu` for `je .ebu`.

Sound text can hold such a word too. A name right after `coi` is no sumti, so in
`coi gerku mi klama .i gy cmila` the `gy` repeats nothing.

The Lojban records of `ricyso'o` at `5965fe6a` hold 103 letter words, and each one names the letter
itself, as `denpa bu` for the sign `.`. Section 17.10 asks for `me'o` there. The search gives
nothing for 98 of them, and another sumti for the other five.

Verified by `suites/test_antecedents.nim` for the examples of CLL. `suites/test_letters.nim` writes
random texts whose answers it knows, and checks each one.

## What holds a vo'a or a ke'a

**`bridi.nim` finds the sumti by the bridi or the relative clause around the pronoun.** It counts
nothing back, so it stands apart from `antecedents.nim`. The module `pronouns.nim` holds what both
share. The parser counts the places of each selbri, with its `se`, its `fa` and its `gi'e`, and the
search reads them through `toPlaces`.

**CLL gives two rules for `vo'a`, and the search gives the answer of both.** Section 7.8 says that
the series repeats "the other places of the same bridi". The list of words that closes the book says
"repeats 1st place of main bridi of this sentence". The two differ wherever a bridi holds another
one, as in `la .alis. djica lo nu la .djan. prami vo'a`.

- The rule of the list gives `antecedent`, and that of 7.8 gives `antecedent_near`. People mostly
  follow the list, and the models that write the records here mostly follow 7.8.

  | Places where the answers differ, or one is empty | Places | Main bridi right | Nearest right |
  |--------------------------------------------------|--------|------------------|---------------|
  | Oz, by one translator                            | 28     | 28               | 12            |
  | Other texts, by nine writers                     | 21     | 17               | 9             |
  | Lojban records of two projects, by models        | 18     | 3                | 14            |

- The nine writers are the translators of Oz and Alice, and seven others (Other writers). So over
  half of the places by people come from one text, which follows the list in each of its 28.
- One reader, who is a model, judged each place, those of Oz beside the English original. Where a
  writer left a place out, a rule counts as right if the place means the same one. That sense
  decides 3 of the 9 places in the second row, and more of the 12 in the first.
- Rejected: the nearest bridi first. Section 7.8 explains the series and speaks for it. A caller who
  reads records of models should take `antecedent_near`.
- **The margin among new writers is thin.** Five follow the list and two follow 7.8, and the bar was
  two thirds. Some places of the two stand in one sentence, and one of the five is a text by several
  people. So a few more writers can overturn it.

**Each rule passes over a bridi whose place is the `vo'a` itself, or holds it.** No section says so.
In `la .alis. djica lo nu vo'a klama`, the nearest bridi would make `vo'a` repeat itself. So the
rule of the nearest bridi goes on outward, and that of the main one goes on inward. Where both then
give the same words, no question is left.

- Oz has 8 places where the nearest bridi holds the `vo'a`, and the next one outward gives words. In
  5 of them, those words are right.
- The texts here hold 6 places where the main bridi holds it, as in `jdima fa lo nu mi prami vo'a`.
  In 5 of them, the next one inward is right. In the one of Oz, no rule gives the words meant, and
  no question asks for them.
- **A free modifier or a clause at the end of a sumti is no part of it, where it holds the `vo'a`.**
  So `la .alis. noi lo vo'a mamta cu melbi` gives `la .alis.`. Examples 7.59 to 7.62 ask for that
  with `soi`. A remark of `sei` and a parenthesis of `to` hang in the tree as a `soi` does, and
  count so.
- That holds only for one that hangs from the place itself. In
  `lo nu la .alis. sei vo'a cusku se'u cu klama cu fasnu`, the remark stands inside the event. So
  the event holds the `vo'a`, and both rules give `la .alis.`.
- Cost: one in the middle leaves no words that stand together, as in
  `lo sei vo'a cusku se'u gerku cu klama`. Each rule passes over that bridi then. No text here has
  such a place.
- A description is no bridi here. `le mamta be vo'a` would else mean a mother of herself. In the
  sample of 40, no writer means that.
- A place that holds another `vo'a` alone is seen through. Two that name each other, as in
  `vo'e prami vo'a`, name nothing. A `vo'a` with a clause of its own stays as words.
- A place that the writer left out gives no sumti, and the question tells the model so. Cost: it
  says the same where each place around the `vo'a` holds it, as in `lo mamta be vo'a cu klama`. No
  text here has such a place.
- A `soi` with no bridi around it takes the next one, as in Example 7.61. The end of its sentence or
  of its quotation ends that wait.
- Cost: by the list of words of CLL, `sei` opens a bridi too. The parser gives it no places, so a
  `vo'a` inside takes the bridi around the remark by both rules.
- Cost: the parser gives no place in three cases, and each reads as left out. They are a sumti of
  `be` in the main selbri, as `do` in `mi nelci be do vo'e`, a selbri with `jai`, and a termset of
  `nu'i`.
- A quotation hides what stands around it. A parenthesis of `to` hides nothing, by one place of
  Alice alone. So the main bridi can stand outside such a parenthesis. The first words of a sentence
  before `zo'u` stand outside its bridi in the tree, so a `vo'a` there takes the bridi around that
  one.
- **A parenthesis without its `toi` hides what stands around it, from its second sentence on.** The
  parser reads on there, to the end of the text or of the quotation around it. So a writer who
  forgot the `toi` wrote most of those sentences outside the parenthesis. The first sentence can
  open with `.i` too. Verified by `suites/test_bridi.nim`.
- In one text here, three later `vo'a` stand in such a parenthesis. Without the rule, each one
  repeats a word from before the parenthesis. With it, each one repeats what the writer meant, by
  one reader. Alice has such a parenthesis too, and the rule changes no answer there.
- Cost: a group of `tu'e` is one sentence there. So in `la .alis. klama to tu'e do cliva .i mi viska
  do tu'u soi vo'a`, the `vo'a` still repeats `la .alis.`.
- Cost: a writer can also leave out the `toi` where the parenthesis ends the text. A `vo'a` past its
  first sentence then loses the bridi around it. No text here has such a place.

**`ke'a` repeats the sumti that the nearest clause of `poi`, `noi` or `voi` describes.** A subscript
counts the clauses outward (8.10). A clause of `pe` holds no bridi, so a `ke'a` there looks past it.
A clause right after a gadri, as in `lo poi mi viska ke'a ku'o gerku`, stands inside the sumti that
it describes. So the answer is the whole of that sumti.

Verified by `suites/test_antecedents.nim` for each of the 28 examples of CLL that hold one of these
words. `suites/test_bridi.nim` writes random bridi inside one another, and checks each answer by
both rules.

## What a di'u repeats

**`utterances.nim` finds the sentence before each `di'u`, and tells its words from what they say.**
CLL calls it "the previous utterance", and says that this word is vague on purpose (7.4). One bridi
is the common case, and an utterance can also hold more. So the search gives one sentence, and a
model says where the writer meant more.

- **A sentence stands between two `.i` or `ni'o`.** What joins two sentences, as the `je` of
  `.i je`, belongs to neither, and so it is where a text opens with one. A group of `tu'e` opens
  none, so each sentence in it counts.
- An address is a sentence only where nothing else stands there, since `coi do` can be all that
  somebody says. A name that opens a text is an address too. A whole remark of `sei` never is one.
  Both translators put `sei` beside the words of a speech to name the speaker.
- A word of attitude alone is none, as `pei` in `.i pei`. The tree hangs it from the `.i`.
- Words that the parser marks as wrong are a sentence too, and a later `di'u` repeats them. The
  grammar can join none of them, as in `vau gi pe do cpacu`. A broken remark counts so too, as `sei`
  alone. A `li'u` alone is no sentence.
- `la'e` gives `is_fact`. The search reads it from the tree, so `la'e di'u .e di'u` marks both.
  `la'e lu'e di'u` marks none, since `lu'e` names the sign of a thing, and `la'e` undoes that
  (6.10).

**In the first sentence of a quotation, `di'u` repeats the last sentence of the last quotation.** No
section says so. Example 2.52 comes closest: one person says that the dog is beautiful, and the
other one replies `di'u pluka mi`. A text that quotes both has the words of a narrator between them.

This choice decides 79 of the 372 `di'u` in the four texts, and 9 of the 248 in the texts of Other
writers. One reader, who is a model, judged all 88 in two samples, and 85 are clear.

| Sentence that is right        | Oz, of 13 | Alice, of 30 | Second sample, of 42 |
|-------------------------------|-----------|--------------|----------------------|
| Last one of the quotation     | 13        | 20           | 33                   |
| The one before the quotation  | 8         | 18           | 31                   |
| The quotation alone           | 5         | 5            | 7                    |
| The one before it alone       | 0         | 3            | 5                    |

- **The evidence for it is weak.** Where one of the two is right alone, the quotation wins 17 to 8
  over both samples. Chance explains that about one time in nine (sign test, p = 0.11).
- In one place of Oz, the writer means the first sentence of the quotation, which asks for
  something. Three more sentences follow it there. So the table counts that place for neither.
- The second sample holds 32 more places of Oz and Alice, one of the records, and 9 of other texts.
  The translator of Alice wrote 3 of those 9. So two translators give nearly all the evidence.
- In the first sample, the reader saw the answer of the search beside each place, which can favour
  it. In the second one, the two answers stood in random order.
- What would overturn it: three writers of whom more mean the sentence before the quotation, or a
  ruling of the Architect.
- Cost: a quotation can name words, and answer nobody. The search takes it as speech all the same.
- **Cost: nothing ends the reach of the last quotation.** The longest reach is 732 words. Where one
  of the two is right alone, the quotation wins 14 to 1 up to 30 words, and loses 3 to 7 past them.
- Rejected: a bound of 30 words. Past it, the sentence before the quotation had to win three
  quarters of the places in the second sample, and it wins 4 of 6. The lead stands (Open questions).
- An error in one sentence ends no quotation, since the parser marks that sentence alone. So the
  last sentence of a quotation is the last one that the writer put there.
- Cost: a closing word that a writer forgot, or that an error hides, leaves all that follows inside.
  In Alice, `zo biryrka toi` hides a `toi`, since the parser cannot read `biryrka`. A `di'u` 2,500
  words later then repeats a sentence from before that. So repair the marked sentences first.
- A quotation of `lo'u` or `zoi` holds no sentence, and nor does one that holds `je'u pei` alone. So
  the last quotation before it counts.
- In a parenthesis of `to`, the first sentence repeats the words that the parenthesis breaks off.
  Three places of Alice turn on that. In two, outside the samples, the text means those words, by
  one reading. In the third, both answers fit.

**The search leaves out `di'e`, `dei`, `de'u` and the rest of the series.** The four texts hold 28
of them, beside 372 `di'u`. `di'e` names what comes next, which a reader sees at once.

Verified by `suites/test_antecedents.nim` for each of the ten examples of CLL that hold `di'u`.
`suites/test_utterances.nim` writes random speech inside speech, and checks each answer.

## Uses in records

**The records of the parser at `76d5df67` hold 55 `ri`, and the suite pins what each one repeats.**
#918 gives them as test input. `suites/uses_records.nim` holds each one in the sentences from its
antecedent to the `ri`. A cut gives the same answer as its whole paragraph, verified by hand with a
script on 2026-12-22, which is not kept.

- Each answer is what the count gives. Verified by `suites/test_antecedents.nim`. A reviewer, who is
  a model too, also counted each `ri` by hand on 2026-12-22. That count used 7.6 and the excerpts
  alone, before a look at the pinned answers, and it agrees on each one.
- By one reading of the same author, 33 of the 55 repeat a sumti that the writer did not mean.
  #918 says about 28, by another reading. Neither figure is verified, since each one guesses at
  what a writer meant.

## Which pronouns writers break

**A sample of 40 places for each pronoun chose which of them get a search and a question
(#918D14).** Half of each came from the Lojban Alice and Oz, and half from the records of
`ricyso'o` and `rictaigau` at `5965fe6a`. `go'i` stands only 8 times in those records, so it took 32
from the books. One reader, who is a model, judged each place, those of the books against the
English originals.

| Pronoun | Places | Books, of 20   | Records, of 20 | What breaks it                     |
|---------|--------|----------------|----------------|------------------------------------|
| `vo'a`  | 164    | 14 break       | 0 break        | the second rule of CLL             |
| `di'u`  | 372    | 5 break        | 19 break       | an answer between; no `la'e` (7.4) |
| `ke'a`  | 747    | 1 finds none   | 1 breaks       | no relative clause holds it        |
| `go'i`  | 200    | 0 break, of 32 | 0 break, of 8  | nothing                            |

- The rule of the choice stood in a plan before the first draw was read. With 0 or 1 break of 40, a
  pronoun gets no search. With 4 or more, it gets one. A probe had already counted each `ke'a`
  before that plan, so its row tests nothing.
- **`go'i` gets no search.** It repeats the last main bridi, across speakers and through another
  `go'i`. The 95% range of 0 of 40 is 0% to 9%.
- **`ke'a` gets a search and no question.** Code alone sees that no clause holds one. Over the whole
  texts, the search gives nothing for 21 of the 747: 8 in the books and 13 in the records.
  - **In 7 of them, all in Oz, the writer wrote a clause, and the parser lost it.** It marks each of
    those sentences as wrong. The one of the books in the sample is such a place. So repair the
    marked sentences first.
  - The other 14 stand in no clause, by a reading of each. The parser marks 3 of their sentences,
    for other reasons, and accepts 11.
  - Of the `ke'a` in nested clauses, 38 in all, each means the nearest one.
- `vo'a` counts `vo'e` too, which stands 3 times.
- `di'u` gets both. What a writer means by di'u gives the figures.

## Other writers

**Texts of other writers test four choices that rest on two translators, and change one.** The
places come from more than 80 texts of the list `te gerna la lojban` at `mw.lojban.org`, read on
2026-12-25. They hold about 119,000 words by some 20 writers, and the two translators wrote half of
those. Git holds none of them, since the writers hold the rights. The rule of the test stood on
[#918](https://github.com/mraxilus/delegations/issues/918#issuecomment-8078016319) before anyone
read a place.

| Question                                                  | Places | Result   | Choice         |
|-----------------------------------------------------------|--------|----------|----------------|
| `vo'a`: main bridi, or nearest one?                       | 22     | 5 to 2   | main one first |
| Letter word: main word of the sumti, or first one?        | 26     | 7 to 2   | stays          |
| `di'u` that opens a quotation: last quotation, or before? | 42     | no votes | stays          |
| The same, past 30 words, in places                        | 8      | 2 to 4   | no bound       |

- Each place is one where the two answers of the search differed. Each new writer has one vote, by
  the answer that is right alone in more of the places. The first number belongs to the answer that
  the question names first.
- In 3 of the 22 places of `vo'a`, the nearest bridi holds the `vo'a` itself. The search looks past
  that bridi now, so both answers give the same words there. Without the 3, the votes are the same.
- **A place counts by what the rule gives, and not by what the search prints.** The two part in one
  place, where a `jai` hides a place of the bridi from the parser. Counted by the search alone,
  `vo'a` has 4 votes to 2.
- One can also read each place that a writer left out by its sense. Then `vo'a` has 4 votes to 2,
  which just meets the bar of two thirds.
- Each writer gave 6 places of letter words at most. One text of 6, `Green Eggs and Ham`, makes one
  of the two votes for the first word. Two of the eleven writers give no vote.
- For `di'u`, new writers give 6 of the 42 places. Both answers are right in 4 of them, and the
  other 2, by one writer, split.
- The author judged each place first, with the two answers in random order. A model then did the
  same through the service. It agrees on 20 of 22, 25 of 26 and 23 of 42. On `di'u`, most of the
  others are places where one of the two calls both answers right.
- **By the verdicts of that model, `vo'a` has 4 votes to 3, which is under the bar.** It gives both
  places of one writer to the nearest bridi. In one, it saw wrong words of the main bridi, since the
  search of that date knew no rule for a lost `toi`. In the other, the `jai` left the main answer
  empty. So it judged there what the search printed.
- Both readers are models, so they can share a mistake. The author read the English of one place
  alone, though the pages hold it for at least 9 of the 22 places of `vo'a`. The author also knows
  Alice and Oz.
- A script cut the Lojban out of each page and is not kept. It drops a line where fewer than 80% of
  the words look like Lojban, so some lines are missing.

What a writer means by ri gives the figures of 88 `ri` of these writers, drawn at random.

## What a writer means by ri

**`referents.nim` asks a model what the writer meant by each `ri`, since the count often misses.**
The question gives the passage and the words of the count. The answer gives the words meant, and the
chance that they are other ones than those of the count. Below, the count is right where it gives
what the writer meant.

| Text                            | `ri` | Count right | Flags real         | Misses found       |
|---------------------------------|------|-------------|--------------------|--------------------|
| Alice, which tuned the question | 29   | 18, 62%     | 11 of 11           | 11 of 11           |
| Oz, whole book, as the test     | 122  | 99, 81%     | 22 of 22           | 22 of 23           |
| Lojban records of two projects  | 184  | about 28%   | 26 of 28, a sample | 26 of 28, a sample |
| Other writers, a random draw    | 78   | 61, 78%     | 17 of 21           | 17 of 17           |

- **The rule of the test stood on #918 before the run on Oz.** It asked for 75% real flags and for
  65% of the misses, and the test ran once. A second run gave the same flags. The line for a `ri`
  that counts nothing got other words since. The five such `ri`, asked again twice, kept their flag.
- The 95% range of 22 of 23 is 79% to 99%, and that of 22 of 22 is 85% to 100%.
- **The words that a flag names are right too.** In the second run, 32 of the 33 real flags name the
  words of the reader, and the other one names the same person. Nobody checked them on the records.
- Two readers judged each `ri` of the books against the English originals, and agree on 153 of 154.
  The one left out of Oz is the one where they differ, beside two whose name the parser refuses.
- Both readers are models, and so is the one that answers. So they can share a mistake, and the
  model can know both stories.
- The records are those of `ricyso'o` and `rictaigau` at `4ed85687`, and models wrote them. One
  reader judged a sample of 40 before a look at the answers. It holds 24 of the 101 flags from 80,
  and 16 of the other 83 `ri`. The count is right for 10 of those 16, and for none of the 24. The
  two flags that are not real are unclear, and none is false.
- **Older models gave 99 of the 184 answers on the records.** The service refused those questions
  for the newest one (The pick of a model). On Oz, older models gave 4 of the 122 answers.

- **On writers that nobody tuned the question on, it finds each miss and flags too much.** The last
  row draws 5 places a writer at most, from 25 sources (Other writers). It leaves out 4 places that
  a page prints twice, and 6 that the reader calls unclear. The test ran once, with the bars of Oz.
- **Four of those 6 unclear places carry a flag.** Counted as not real, as the row of the records
  counts its own, 17 of 25 flags are real. That is 68%, under the bar of 75%.
- The 95% range of 17 of 21 is 58% to 95%, and that of 17 of 17 is 80% to 100%. In 15 of the 17, the
  flag names the words of the reader, or the same thing.
- No real flag there has a chance under 80, and 3 of the 4 false ones do. The records say the
  opposite of that band (below), so the bar of 50 stays.
- Older models gave 27 of the 84 answers of that draw.

**Where the count misses, a person mostly means a letter word, or what another speaker said.** Of
the 34 misses of both books, 12 stand for a letter word, as `dy`. Ten reach into the speech of
somebody else, or out of it. Nine are parts of a longer sumti, or a sumti still open. In three,
another sumti stands nearer.

- Rejected: a count of `ri` that takes letter words too. Of the 154 `ri`, it gives the words meant
  for 125, and the count of 7.6 does so for 118. It gains 12 and loses 5. It also breaks a rule that
  7.6 states, and still misses 29.
- Rejected: a flag by code alone, where a letter word stands nearer or the count finds nothing. On
  Oz, 65% of its flags are real, and it finds 57% of the misses.

**A flag counts from a chance of 50.** The rule of the test had 80, and on both books the two bars
give the same flags. On the records, 21 answers stand between them. One reader, who saw the answers,
calls 19 of those real and 2 unclear. So the lower bar finds more and costs little.

- Older models gave 20 of those 21 answers. The median chance of their flags is 85, against 95 for
  the newest one. So the lower bar serves the older ones above all.
- Only 4 of the 21 stand in the sample that was judged blind: 3 are real, and 1 is unclear.
- Of 12 `ri` of the sample under 50, 2 miss. So about 10 of the 62 in the records likely stay
  unseen, with a 95% range of 3 to 28.

**`referent` shows where the words meant stand, and changes no text.** Rejected: put those words in
place of the `ri`. In `lo ri rijno siltci`, the words `lo mudypre` give
`lo lo mudypre rijno siltci`. The parser then takes `mudypre rijno` as one tanru, so the text reads
and says another thing. The writer makes the change, and adds a `ku` where it needs one.

**Each `ri` takes one question.** The answer then needs no number, and a mistake stays with one
`ri`. Cost: one `ri` took $0.008 in the books and $0.011 in the records. That was on 2026-12-25, at
medium effort, with the large model and the older ones that took over. No run compared a question
that holds several.

## What a writer means by a letter word

**The same question finds what a writer means by a letter word, and it did so for each of 219.** The
question gives the rule of 17.9, the words that it finds, and the passage.

| Text                            | Places | Rule right | Flags real | Misses found | Words right |
|---------------------------------|--------|------------|------------|--------------|-------------|
| Alice, which tuned the question | 100    | 84         | 16 of 16   | 16 of 16     | 100         |
| Oz, whole book, as the test     | 119    | 108        | 11 of 11   | 11 of 11     | 119         |

- **The rule of the test stood on #918 before anyone judged a place of Oz.** It asked for 75% real
  flags, 65% of the misses, and the right words in 90% of the places. The test ran once, with the
  question of a script. It gave the figures of the table.
- The question of the module differs in two points. It cuts the passage at lines, and it lets the
  model say that a writer means the letter itself. The table gives its run on both books. That run
  came after the test, so on Oz it is a check, and the test is the run of the script. A run with the
  first change alone gave the same flags. So the questions on Oz ran three times.
- The comment on #918 says that the main word is right for 86 places of Alice, and that 14 of 15
  flags are real. Two places moved since. The search now reads `ny ci` as no name, and a second look
  at the English showed that the fifteenth flag is real.
- The 95% range of 11 of 11 is 72% to 100%, and that of 119 of 119 is 97% to 100%.
- Places are random draws from the 886 letter words of Alice and the 1,322 of Oz. The draw of Alice
  takes six `.abu`, though half of the letter words there are `.abu`, and all six are Alice.
- Two readers judged Oz against the English original, and neither saw an answer. They agree on 118
  of 120. In one of the others the first reader was wrong, by the English. The last one is unclear,
  and left the count.
- Both readers are models, and so is the one that answers. So they can share a mistake, and the
  model can know both stories.
- 24 of the 27 flags point at the words meant in the passage, and each is right. The passage of the
  other three lacks the name, so `meant` is empty there.
- In one place of Alice, the girl whispers two letters in place of two names. The model says that
  `my` names the letter there, and the table takes that as right.
- Older models gave 23 of the 219 answers, since the service refused those questions for the newest
  one (The pick of a model). Each of those is right.

**In a text on spelling, the model says that the writer names the letter itself.** Over the 103
letter words of the records of `ricyso'o`, it says so for each one. For seven, it gives a chance
under 50, so no flag comes. An earlier question did not name that answer. On 20 of those words, 11
of its answers named another thing.

**Letter words cost as much as `ri`, and a book holds ten times as many.** One took $0.008, on
2026-12-25, at medium effort. So `uses` gives `ri` alone, unless the caller asks for letter words.

## What a writer means by vo'a

**The same question finds what a writer means by `vo'a`, with the words of both rules in it.** A
`vo'a` whose two rules give the same words takes no question. All 22 of those in the two books are
right. A miss is a place where the main bridi does not give what the writer meant.

| Text                     | Places | Main bridi right | Flags real | Misses found |
|--------------------------|--------|------------------|------------|--------------|
| Oz, whole book           | 29     | 28               | none       | 0 of 1       |
| Alice, and the records   | 24     | 8                | 14 of 14   | 14 of 15     |
| Other writers            | 22     | 17               | 4 of 5     | 4 of 5       |
| All                      | 75     | 53               | 18 of 19   | 18 of 21     |

- **The bars of the test stood on
  [#918](https://github.com/mraxilus/delegations/issues/918#issuecomment-8078525686) before its
  run.** They asked for 75% real flags, 65% of the misses, and the right words in 90% of the places.
  The run gave 95%, 86% and 91%. It ran once.
- The author knew the verdicts on each place before that run, and had tuned an older question on the
  second row. So it tests the new order, and not the question on text that nobody saw.
- The words are right in 68 of the 75 by the list of names that the scorer held. Four more name the
  same people by a pronoun, as `mi'o`.
- Of the three misses that stay, one gets no question, since both rules give the same wrong words.
  In one, the model takes the main bridi. In the last one, neither rule gives the right words, and
  the model gives those of the nearest bridi with a low chance.
- One place of the records is unclear. It counts in the first column alone, and has no flag.
- In 7 of the 75, both rules give the same words once they look past the `vo'a`, so no question asks
  there. The words of the search count for them. Of the 68 with a question, 62 have the right words.
- **An older question put the nearest bridi first.** It found 17 of 17 misses on Oz, with no false
  flag, and 4 of 5 on the second row. There, a miss was a place that the nearest bridi does not
  give. It never ran on the other writers. So no figure here says which order asks better, and the
  order rests on what a caller gets for free.
- On Oz, a second reader saw the English original and no rule, and agrees on all 29. Both readers
  are models, and so is the one that answers, so they can share a mistake.
- In the records, a flag shows a writer who follows 7.8. A reader who takes the list of words would
  misread that place.
- Older models gave 41 of the 68 answers. One question took $0.012, on 2026-12-25, at medium effort.

**The search does not learn which rule a text follows, since that saves cents and costs answers.**
Four texts above hold more than three such places, and the first three of each show the rule of its
writer. That is the main bridi in Oz and in `le prije ctuca`, and the nearest one in the records of
both projects. The table counts the other 45 places of the four.

| How the 45 places get their answer      | Wrong | Price |
|-----------------------------------------|-------|-------|
| The main bridi for each one             | 10    | none  |
| The rule that the first three show      | 5     | $0.13 |
| A question on each where the rules part | 2     | $0.62 |

- Each price counts the questions on the first three places of each text too.
- The verdicts were known before this count, so it tests nothing. It only shows the size of what one
  could save.
- The records of `rictaigau` mix both rules, which gives 3 of the 5. A writer who does so in other
  texts would break the shortcut there too.

## What a writer means by di'u

**The same question finds what a writer means by `di'u`, with a number before each sentence.** The
answer gives a number or a run of them, since a sentence can be long and can stand twice in a
passage. It puts `la'e` before the number where the writer meant what the sentence says. The passage
reaches back to the sentence of the rule, however far that is.

| Text                             | Clear | Breaks | Flags real | Breaks found |
|----------------------------------|-------|--------|------------|--------------|
| Alice and the records, to tune   | 51    | 26     | 25 of 25   | 25 of 26     |
| Oz, as a test                    | 48    | 0      | 0 of 2     | none to find |
| Alice, `la'e di'u`, as a test    | 37    | 4      | 4 of 4     | 4 of 4       |
| Alice, bare `di'u`, as a test    | 19    | 5      | 5 of 7     | 5 of 5       |
| Records of two projects, a test  | 19    | 16     | 16 of 18   | 16 of 16     |

- The rows of the test are 130 places drawn at random, of which 7 are unclear. Its rule asked for
  75% real flags, 65% of the breaks, 5 of the 9 in Alice, and the right sentence and kind in
  90%. The run gave 81%, all 25, all 9, and 98%. It ran once.
- **The 98% counts the 127 places whose sentence the passage holds.** In 3 more, all in Alice, the
  flag is real, and the sentence that the model names is wrong. The one meant stands before the
  passage. The one miss of the tuning set has that cause too.
- **The rule of the test reached #918 only after the run, by a mistake.** A hook refused the post
  for one word, while the run had already started. Files of the session put the rule two minutes
  before the last answer, and nobody else can verify that. So this test proves less than the ones
  above it.
- The author read the test places before the run, and changed the search between the two, so that a
  remark of `sei` is no sentence. The change moved the answer of the rule in 4 of the 372 places,
  and one of them is in the test.
- At the end of 2026-12-25, the search differed from that of the run in 5 of the 372 answers and in
  29 questions. In 4 of the 5, the sentence only begins some words later. The samples hold 15 of the
  29. The model answered those 15 once more, and each verdict was the same.
- Version 0.9.6 of the parser moves 13 more answers, all in the two books. The samples hold 7 of
  them, and nobody asked the model again on those.
- **Five of the six false flags name the right sentence, and ask for a `la'e` that one can leave
  out.** One can like the words of a sentence, or what it says. Another reader can call these real.
- **Code alone finds the breaks of the records.** Of the bare `di'u` there, 36 are clear by one
  reader, and 35 of them need `la'e`. The records hold 107 bare `di'u` in all. In the test, a flag
  on each bare `di'u` gives 39 flags, and 16 are real. So it is no use on Alice.
- `referent` gives nothing where the answer nests with the sentence of the rule and has the same
  kind. A model often gives a run that ends with that sentence, and CLL allows it.
- Each reader is a model, and so is the one that answers, so they can share a mistake.
- Older models gave 18 of the 130 answers. One question took $0.011, on 2026-12-25, at medium
  effort.

## Repairs of one word

**Code finds each smallest repair, and an LLM then picks one.** The Architect
ruled so on #918D1, for the time being, so a later ruling can change it. `repairs.nim` holds the
first half alone, and keeps the whole list. So a tree that holds several repairs with their chances
can follow from the same list. The pick of a model (below) gives the second half.

Rejected: a fixed rule that picks. A probe damaged sentences at random, and asked two rules for the
original. #918 gives the method and the figures.

- The first rule keeps each word. It was right on 60% of the lost words, and on none of the extra or
  wrong ones.
- The second rule takes the likeliest change. It was right on 3% of the lost words, on 76% of the
  extra ones and on 29% of the wrong ones.

**A repair is a change of one word, and the parser reads the text again with each one.** The search
puts one word of each class at each place, and keeps the change where the sentence then reads. It
reads the sentence alone, and then beside the sentence before it and the one after it. So the search
holds no rule of grammar that could disagree with the parser.

- Rejected: a search on the classes of words alone. `zo`, `ba'e`, `bu`, `zei` and an indicator
  change how the word beside them reads, and a class does not show that. So it listed repairs that
  leave the text unread, and it had none for `mi cusku zo klma`. It took a third of the time of this
  one, in one run on the same machine.
- Evidence for one word: each sentence of the corpora where the grammar alone fails has such a
  repair. Verified by `suites/test_repairs.nim`, over the examples of CLL and the samples of Tatoeba
  and Wikipedia.
- Cost: a sentence with two faults has an empty list. In the corpora, 12 of 107 faults have none.
  Each of those holds two or more words that no stage reads.
- Cost: a loss that leaves a sentence that reads is no fault, so no repair shows it. Of 905
  sentences that lost one word, 585 still read, by the evidence on #918.
- Cost: no repair touches a word that `si`, `sa` or `su` erases, where a space parts it from the
  others. It touches none of those three there either. So a wrong `si` stays, with the word that it
  erased.

**Words that touch are one place, because a writer wrote them as one word.** A misspelled word can
read as several short ones, as `line` for `lidne` reads as `li ne`. It can also read as erased, as
`vasi` reads as `va si`. So the search also puts one word in the place of all of them. Verified by
`suites/test_repairs.nim`.

**A sentence that the parser refuses for its depth is a fault with no repair.** The parser limits
how deep a sentence nests its parts, and 28 `nu` in a row pass that limit. It names that refusal
`Depth`, and no word there is a slip. So the search returns the sentence at once, with an empty
list. With no such rule, it tried each word of the whole nest, and ran past 60 s on 67 words.

- The parser refuses more than 26 open quotations in one sentence so too, before it reads them.
- The same limit refuses a text of more than 877 paragraphs, read as a whole. Each paragraph still
  reads, so the search marks nothing there. Verified by `suites/test_repairs.nim`, on 900.
- Cost: in such a long text, a fault that only the whole text shows stays hidden, as that of
  `mi klama ni'o`.
- Rejected: a field of `Fault` that names the depth. No caller asks for it, and `readText` of the
  parser gives the reason.

**No repair adds `si`, `sa`, `su` or `fa'o`.** Each one takes words out of the text, and so hides an
error instead of repairing it. Cost: a quotation of `zoi` that opens with one of them has no repair
that closes it with the same word.

**A repair of a quotation of `zoi` names the word itself.** `zoi` and `la'o` take the word after
them as the mark that ends the quotation (19.10). So a class says too little there, and the field
`word` of `Repair` holds the word. The search puts the opening word at each place where the
quotation can close, and each later word at the place where it can open. Verified by
`suites/test_repairs.nim`.

- A class is tried with a word that ends no quotation there. Otherwise a cmavo of that class could
  close the quotation by chance, and the list would promise that for each word of the class.
- Some classes hold one word alone, as `CU` holds `cu`. Where that word ends a quotation, the repair
  names it.
- A digit can end a quotation too, as `5` does. It stands for a word of `PA`, so the repair gives
  that class and the digit.
- Cost: the list for a sentence with a quotation is longer, and the search takes longer there.
  Figures gives the time over the corpora.

**The unit of repair is the sentence, as the parser cuts it.** The parser cuts a text at `.i` and at
`ni'o`, and marks each broken part alone. So the time of a search follows the sentence, and not the
text. The parser cuts after `tu'e` too. The search undoes that cut, since the `tu'e` can be the
fault, as in `la djan tu'e klama`.

- An extra `.i` inside a sentence breaks the part before it. So the search also tries the first word
  of the next sentence, and `le .i gerku cu klama` can lose its `.i`.
- Cost: the list lacks a change in an earlier sentence, as a quotation that opens there and takes
  the fault in. It also lacks a change that quotes or stresses the `.i` after the sentence.
- Some texts read part by part and not as a whole, as `mi klama ni'o`. The search then joins the
  parts before the stop until they fail together. It gives the first such fault alone, and gives it
  only where no other sentence has a fault. So a caller asks again after each repair.
- A text can also read as a whole where a part does not, as
  `tu'e broda .i le nu broda .i bo broda`. The search then takes the whole.

**A sentence inside a quotation is a unit too.** The parser reads all that `lu`, `to` or `tu'e`
opens as one sentence. So the search cuts that at `.i` and `ni'o`, by the routine of the parser that
cuts a text. It reads each part between the words that open and close the quotations around it. The
grammar reads each sentence of a quotation by itself, so no other sentence matters.

- Verified by `suites/test_repairs.nim`, for each choice of broken sentences in eight kinds of
  quotation. The search shows those sentences and no other one. Each keeps the repairs that it has
  where it alone is broken. The words around the quotation are whole there, and examples break them.
- Reason: the time of one unit grows with the square of its length, and Figures gives it. One lost
  `li'u` puts the rest of a book into a quotation, and the search of that as one unit never ends. In
  the Oz text, one sentence with a fault has 24,463 words. Its longest unit has 128.
- Two sentences of one quotation can each have a fault. As one unit, such a quotation has no repair,
  or a few that quote both faults, as one that puts in `zoi`.
- The words before a quotation and those after it are one bridi. Its fault shows where the grammar
  stops. That is in the sentence that opens the quotation, or in the one that closes it. In the
  second case, the repairs can stand before the quotation too.
- Where the sentence that closes a quotation has a fault inside it too, it has no such repair. A
  change before the quotation leaves the fault inside.
- Words around a quotation that do not read are left out, so their fault hides none inside. The
  words that open a quotation stay.
- Cost: a fault of that bridi after the quotation then shows only once the first one is repaired. So
  it is in any sentence with two faults. Where the rest of the bridi needs the words left out, as
  `bei` does, a fault inside lacks most of its repairs until then.
- **A quotation without its closing word is read with that word.** The parser ends such a quotation
  at the last word where its text and the words around it both read. A change can move that end to
  an earlier word, and so hide the fault. So a repair counts where the text also reads with the
  closing word. Where no repair does, the list holds each one that the parser reads.
- What reads with that word also reads without it. In 174,913 random rows of words that read with
  it, each one did so, on 2027-01-01.
- The list keeps the repair that the writer needs. The test was one random change of a word in 256
  sentences of two books, each of several parts. As one unit, the list gives back the word of the
  writer in 242 of them. Cut, it does so in the same 242.
- In 56 more, of 60 to 200 words, both lists give it back in the same 53. In three runs of them,
  the median search took 1.3 to 1.7 s, in place of 3.9 to 7.1 s.
- Cost: the list lacks 11% of the 20,600 repairs that it has as one unit, over 240 such sentences.
  Of those, 82% read only where the grammar ends a quotation early.
- Where a `li'u` closes nothing, its sentence joins those before it, back to the last fault or to
  the start of the quotation. The lost `lu` can stand anywhere there. Cost: such a search takes the
  square of the length, as Figures gives.
- Cost: outside each quotation, the parser cuts the text before that `li'u`. So in
  `mi klama .i do sipna li'u`, the list lacks a `lu` in the first sentence.
- Cost: where only two sentences together fail, the whole sentence stays one unit. Such a search
  takes the square of the length.
- Cost: where a text lacks the closing word, a sentence can need the end of the quotation inside it.
  It then shows as a fault beside an earlier one, and goes once that one is repaired. The last
  sentence can also read by such an end alone, and its fault then shows only after that repair.
- Rejected: each part beside the whole sentences that open and close its quotation. A fault in one
  of those hid each other one. With a fault in both, the quotation had no repair, or a few.
- Rejected: for each change, the whole quotation without the sentences that stand far from it. In
  two books that saved nothing, since few sentences stand so far from a fault.
- Rejected: a reader that keeps the start of the text between two changes, as the live reader of the
  parser does. In a copy of the parser, it took a third to a half of the time, and still the square.

**Elsewhere a repair names a class of word, and `mend` takes the word from its caller.** The grammar
sees the class alone, and the choice of the word needs the meaning. Rejected: a default word for
each class, since nothing in the text supports it. Cost: `mend` does not check the class of the
word, so the caller reads the result again.

**A sign is one place.** The parser reads `$5` as several words, and most of them hold no byte of
the text. So a repair takes the sign out whole, or adds a word before it. A space ends the sign, and
so does a period outside a number. So the sign in `$5.i` stays apart from the sentence after it. A
quote mark or a bracket ends it too, as in `($5)`.

**The parser says where a quote mark or a bracket stands, and the search holds no list of them.**
The parser reads `"mi klama"` as `lu mi klama li'u`, and gives the bytes of each mark. What stands
before `"`, `` ` `` or `“` says whether it opens a quotation or closes one, so a space there turns
it. So `mend` asks the parser what touches the place of a change, and then puts no space between a
mark and its word. The search refuses a repair that turns a mark which the repair leaves in the
text, since the quotation would then hold other sentences.

- Verified by `suites/test_repairs.nim`, on a damaged sentence for each of seven pairs of marks and
  each of four kinds of damage. The repairs are the texts that the words of the marks give. On
  2026-12-26, 448 more sentences from four other seeds gave that too.
- Two kinds of repair with words have none with marks. No change empties a quotation in `"` or
  `` ` ``, or one between `„` and `“`, as that of `"klma"`. Two such marks that touch both open. The
  other four pairs have that repair. And the parser refuses a mark that touches the first word after
  `zoi`.
- Where the search writes the words around a quotation, it writes the word and not the mark. A `"`
  alone between two spaces always opens.
- An answer of a model can write the marks of a text or leave them out. So a slip keeps the marks
  at the ends of its words as the text has them, as `barda"` keeps its mark.
  - A pair goes out where the model wrote it and meant none, so `(barda)` can become `cmalu`. A pair
    comes in where the model meant it alone. Cost: a model that drops a pair by neglect takes it out
    of the text.
  - A change that leaves one half of a pair in the text is no slip.
  - Verified by `suites/test_slips.nim`, on slips planted in the corpora beside marks. On
    2026-12-26, 9,000 more from three other seeds gave no wrong text, and 3 of them gave no slip.
- Rejected: a copy of the list of the parser, with its rule for a mark that both opens and closes.
  It would need a fix for each mark that the parser gains. Cost: the parser reads what touches the
  place once more. Most texts skip that, since letters alone hold no mark, and Figures gives the
  rest.

## What keeps the search for repairs short

**The search stops one word past the word where the grammar stops.** The parser reads from left to
right, and stops at the first word that no reading takes. A change past that word leaves it in its
place, so the sentence still fails there. `bu` and `zei` join the word before them, and so reach
back one word. Where some word has no reading, the search tries each place. Verified by
`suites/test_repairs.nim`, against a search that tries each place.

- **`reach` of the parser names that word, and the error of a plain reading can name an earlier
  one.** In `le nu lu do klama cu melbi noi`, the quotation can end before `cu`, and only `noi`
  breaks the text. A plain reading names `noi` too, but `cu` where 80 sentences stand in the
  quotation. It also names an earlier word in short texts, as `cu` in `lu re cu nanmu li'u prami do
  soi vo'a`, where `reach` names `li'u` (2027-01-02).
- `reach` has no limit of depth. So a sentence that nests too deep takes the word where the plain
  reading stops. Verified by `suites/test_repairs.nim`.
- Cost: a sentence with a fault is read twice, once for its depth and once for that word.

**A misspelled word is repaired at its own place.** A word as `klma` is none of lojban, whatever
stands beside it. So the search tries each class of word there. At each other place, it tries only
`zoi` and `la'o`, which can turn the word into foreign text. Verified by `suites/test_repairs.nim`,
against a search that tries each class at each place.

- Where the sentence holds `zoi`, `la'o` or `fa'o` already, the search tries each class at each
  place. A change can wake one that another word quotes, as in `zo zoi gy klma gy`. A `fa'o` that
  wakes ends the text before `klma`.
- The search looks for the letters of those three, since a writer can join one to the word before
  it, as in `zozoi`. Cost: it takes longer beside a word such as `klazoi`.
- Without this rule, each try reads the misspelled word again, since the parser keeps no word that
  it refuses. That takes two thirds of the instructions of a run over 18 broken texts, by a profile
  of 2027-01-02.
- Cost: the leaf of the tree must say that the letters are at fault. So the code names the reasons
  of the parser that do, and a new reason would need its name there.

**Two tries share what the parser read.** Two texts that one search tries differ in a few words. So
each call of `faults` and of `guesses` keeps the words and the sentences that the parser read, in
`TextsKept` of the parser. Cost: the memory for them, which the parser bounds at 20,000 words.

**A repair is judged by the plain reading of the text around it first.** Where that text reads, no
sentence in it has a fault. Only where it does not, `isWhole` finds which sentence fails, which is
much slower. With the rules above but not this one, `isWhole` takes 42% of a run over the same 18
texts. Over 700 broken texts, the plain reading said yes 8,501 times, and `isWhole` said the same
each time (2027-01-02).

- A text that holds `su` always takes `isWhole`. There, a `bu` with no word before it stays a
  fault, since `su` erases only words (19.13). A plain reading accepts `bu su gy` all the same.

## The pick of a model

**A large model of a service picks first, and a local model can replace it.** The Architect ruled so
on #918D2. `question`, `SCHEMA_PICK` and `pick` of `picks.nim` name no model and call none, and
`service.nim` alone knows the service. So a local model replaces one file, and gets the same
question and the same check.

**The question holds the broken sentence, 15 sentences on each side of it, and the repairs.** The
model finds a lost word in the text around it, so more sentences bring back more words. No other
part of the text leaves the machine. Inside a quotation, its sentences come first, and those around
it follow.

The rule for that stood on
[#918](https://github.com/mraxilus/delegations/issues/918#issuecomment-8289236501) before the run.
The large model picked at medium effort on 2027-01-01, for 383 sentences that lost a word or had one
replaced. Each form was asked twice, and the first one three times:

| Sentences on each side, in the trial | Right words | Median answer | Price of 1,000 |
|---|---|---|---|
| 1 | 62% | 5.2 s | $13.34 |
| 4 | 69% | 4.7 s | $13.49 |
| 12 | 73% | 4.3 s | $16.27 |
| 30 | 75% | 4.4 s | $23.11 |

- **The gain of 12 over 1 is 11 points, and at least 8.7 with 95% confidence.** It is 14 points in
  the records of this repository, which date from November 2026 on, and 9 in two books. So it is
  hardly recall of texts that the model knows.
- It is 18 points where the word stands only in the sentences that 12 adds. It is 9 where the word
  stands right beside the fault, and 6 where it stands in none of them.
- **The code shows 15, since it counts shorter sentences than the trial did.** The trial cut at `.i`
  alone, and the code cuts at `ni'o` too. Over 55 of the questions, 15 show 1.04 times the text of
  the trial, from 0.90 in Oz to 1.14 in the records. Over 124, 12 show 0.8 times.
- Cost: no run asked the question of the code itself. The credit of the key was used up by then.
- Of 382 words that were added or misspelled, 12 sentences bring back 361, and 1 brings back 353.
- Limit: from 4 to 12, the gain is 6 points in the records, which a model wrote. It is 2.5 in the
  two books, and chance can explain that. So for texts of people, the trial shows that more than 1
  helps, and not that 12 beat 4.
- Limit: chance made each fault, and a word put in at random can look strange beside its text.
- Of 33 real marks of Alice with a known repair, 27 got an answer with 12 sentences, in one run. 16
  of those are right. With 1 sentence, two runs at medium effort give 15 and 13 of the same 27. So
  the real marks show no loss, and they are too few to show the gain.
- Rejected: 30, since 1.6 points more do not pay for a price that is 42% higher. The rule asked for
  3.
- Cost: a question has about twice the bytes. The text around the fault in it grows from about 150
  bytes to about 2,000, and all of that goes to the service.

A repair shows two words on each side of its
place. Those stand once in their sentence at 99% of the places in the corpora and in two books. One
word on each side does so at 90% to 94%.

**The answer is the number of a repair, the new word and its chance, as JSON of a fixed schema.**
`pick` takes it only where the word has a class of that repair, and the parser then reads that
sentence in its place. So a text that gives orders to the model gets at most one repair of the list.
Verified by `suites/test_picks.nim`. Cost: where a word that no stage reads stands before `su`,
`pick` refuses each answer. The parser reads such a text whole, but still marks that word.

**A pick is a guess, so it holds the chance that the model gives it.** The rule for that stood on
[#1975](https://github.com/mraxilus/delegations/issues/1975#issuecomment-8139409520) before the run.

The large model picked at medium effort. The first column holds the 765 sentences of Figures of the
pick, with 12 sentences on each side, on 2027-01-01. Half of them were asked twice.

The second column holds 46 marks of A whole book, with one sentence on each side, on 2026-12-28.
There, the pick is the one that a reader judged. Nine other marks got a new pick, which nobody
judged. A pick that stays the same is likely an easier one, so that column can flatter:

| Chance stated | Right, 765 sentences | Right, Alice |
|---|---|---|
| Below 50 | 18 of 65 | 2 of 4 |
| 50 to 79 | 188 of 326 | 18 of 25 |
| 80 and more | 714 of 751 | 16 of 17 |

- The mean chance is 83%, and 84% of those picks are right, where each kind of damage counts alike.
- The table counts each answer, so a lost or a replaced word counts twice. Where each sentence
  counts once, the shares are 29%, 63% and 96%.
- The three bands had no rule before their first run, on 2026-12-28. With 1 sentence on each side,
  two runs of 2027-01-01 give 29 of 128, 273 of 467 and 875 of 927.
- **`pick` drops no pick for its chance, and `slips` and `referent` drop unsure ones.** Those two
  change a sentence that reads, and here the sentence is broken either way. Cost: a caller that
  repairs by code has to choose a bar.
- Rejected: the share of right picks for each kind of repair, which the code could give alone. It
  holds on damaged sentences and not on real ones. A repair that puts in a word of a class was right
  in 18 of 39 of those. In Alice, it was right at 25 of 30 marks. One that takes a word out was
  right in 37 of 39, and at 2 of 4 marks, which are too few to tell.
- Rejected: to ask twice and compare. On 158 other sentences that got a pick, its log loss is 0.51,
  and that of the stated chance 0.38. One fixed share gives 0.59. It also doubles the price.
- The question gained the chance and lost no right words. It gives back 123 of the 160 words, and
  the question without a chance gave 121 on 2026-12-22. The service changed between those days. So
  60 of the sentences went out with both questions on 2026-12-28, and gave 44 words and 42.
- Limit: these chances are those of one model. `pick` takes any whole number from 1 to 100, so
  another model needs a table of its own.

Two forms of the answer were rejected, on trials by hand on 2026-12-22:

- The whole repaired sentence. The model gave back one half of a sentence that the parser reads as
  one, and it changed the spaces inside a quotation. So the check refused answers that were right.
- The number and the word as plain text. The model added its reasons, so the check took 45 of 112
  answers, in a run stopped before its end. With the schema, it took 151 of 160.

**The caller names each model, and the code holds no name.** The names change with each release of
the service. Cost: a caller must know a name before the first question.

**The caller can name other models, which take over where the first one refuses.** A classifier of
the service reads harmless questions on lojban as work on ciphers, and refuses them as
`cryptanalysis`. At medium effort, the large model refused 51 of 160 questions, and the middle one
31. With other models of the same size named, each of those questions got an answer. At low effort,
one question of 160 got none. The classifier stopped the second model after it had begun, as
`reasoning_extraction`, and `ask` then raises an error.

Those counts are of 2026-12-22. On 2026-12-28, the large model refused 3 of the same 160. The
service likely changed, and not the question. Of 60 sentences asked again without a chance, it
refused 5 on that day, and 19 before. On 2027-01-01, it refused 5 of 6,385 questions, and another
model answered 4 of those.

- The guide of the service asks for this. Its page Refusals and fallback, read at
  `platform.claude.com` on 2026-12-22, says to try a benign question on another model. It also says
  that a refusal before any output is not billed in this category.
- Rejected: other words for the question, so that the classifier passes it. That works around a
  check of the service, and the next version of the classifier can undo it.
- Cost: the list of other models is a beta of the service. The small model has no such list, and it
  refused none of the 160 questions.

**The key comes from the caller, and reaches `curl` on its input.** So no list of processes shows
it, which follows from the form of the call. `curl` skips the options that a user keeps in a file,
since `verbose` there puts the key in an error. The type of the key has no `$`, so code that prints
it does not compile. The Architect allowed the key of the environment for this work on #918.
Verified by `suites/test_service.nim`, but for the list of processes.

**`service.nim` holds its own request, and takes nothing from `rictadni`.** That project asks the
same service for tags, and its request and its reading of a reply hold tags alone. Cost: two clients
of one service stand in `bangu`, so a change of the service touches both.

**The effort is `medium`, since `low` saves almost nothing.** On 2027-01-01, 765 damaged sentences
were asked twice at each of the two, with one sentence on each side:

| Effort | Right words, each run | Median answer | Nine of ten | Price of 1,000 |
|---|---|---|---|---|
| Low | 582 and 581 | 4.5 s | 8.0 s | $11.74 |
| Medium | 584 and 593 | 4.6 s | 8.2 s | $12.19 |

- `low` is 0.9 points behind, and at most 1.9 with 95% confidence. That can be chance (p = 0.14).
- [The rule before the
  run](https://github.com/mraxilus/delegations/issues/918#issuecomment-8288849068) took `low` below
  3 points, so `low` passed it. But it named no gain that `low` has to bring. At `low`,
  each right word that is lost saves about 5 cents.
- Limit: nobody asked `low` with 15 sentences on each side.
- `high` gains nothing, as Figures of the pick shows.

**`-d:rickuhi.effort` sets another level, and the build refuses `max`.** On 2026-12-28, the large
model got 40 sentences at each other level. It also got 23 passages for `slips` and 7
pronouns for `referent`, from the shared texts:

| Effort | Right picks, of 40 | Questions without answer, of 70 | Slowest answer | Price of the 70 |
|---|---|---|---|---|
| Low | 30 | 0 | 23 s | $1.13 |
| Medium | 28 and 32, two runs | none of 640 picks | 27 s | not run |
| High | 30 | 0 | 146 s | $1.68 |
| Extra high (`xhigh`) | 32 | 0 | 161 s | $2.23 |
| Max | 32 | 12 | 171 s | $8.74 |

- **At `max`, 12 questions spent all 16,000 tokens on thoughts, and the service bills those.** They
  are 9 of the 23 passages, 3 of the 40 picks and none of the 7 pronouns. No more picks were right.
  So the price grows and nothing comes for it. No rule for this stood before the run.
- **The bound of 16,000 tokens fits each other level.** The longest of 965 answers up to `xhigh`
  took 11,593.
- **The request waits 450 s, by the count of the official library of the service.** It takes an hour
  for 128,000 tokens, in the package `anthropic` 2.25.0 for Python. The slowest of 148 answers of
  1,000 tokens or more wrote 60 tokens in a second, and that count takes 36. A wait of 120 s is too
  short, since one answer at `high` and one at `xhigh` took longer.
- Cost: a service that hangs holds the caller for 450 s. A machine without a network says so after
  10 s.
- To take `max`, a caller needs more tokens, and then a wait past 10 minutes. The library asks for a
  stream there, and this module reads none.

## A whole book

**In the lojban translation of Alice, the search marks each paragraph that the parser refuses.** The
book is Alice's Adventures in Wonderland, translated by xorxes. `ricyso'o` pins its page by a
digest, and this project holds no copy, since the page states no release. The parser refuses 74 of
its 856 paragraphs, read one by one, and they hold 77 marked sentences.

For each of the 77, a named change makes the paragraph read, or the paragraphs beside it do. So the
cause of each mark is known:

| Cause of the mark                                                     | Sentences |
|-----------------------------------------------------------------------|-----------|
| A quotation or a verse goes on in the next paragraph                  | 16        |
| No `boi` stands between a number or a letter word and what follows    | 15        |
| Capitals, or a word drawn out or split on purpose                     | 13        |
| `bo` or `je` follows a quotation that is no sentence, or follows `gi` | 11        |
| Two tenses stand side by side without `je`                            | 9         |
| `ge` and `gi` join groups of sumti without `nu'i`                     | 4         |
| Something else, as a lost `lu`                                        | 9         |

- The first row is no error of the book. It shows what a caller gets who cuts a text into
  paragraphs.
- Most other rows are habits of the writer, which the grammar of CLL 21.1 refuses. So a repair there
  makes the text follow CLL, and corrects no slip.

**Of 63 marks that no cut explains, 55 have a repair.** The large model picked one for each of
those, at medium effort. The pick keeps the meaning in 40 and changes it in 15. One model judged
that, which knew the cause of each mark. So the rate is 63% of the 63 marks, and it rests on one
reader.

- Two of the 63 are sentences where `ba'e` stresses an attitudinal, and the table holds the other
  61. The parser marked both when the model ran, and it reads both now (#1606).
- Of the 8 with none, 7 hold several words in capitals or drawn out, and one lacks two words.
- One lost `lu` opens a quotation in the sentence before the mark. The search looks in the marked
  sentence alone, so the list lacks the right repair, and the pick was wrong.

Each figure of this section was verified by hand with scripts on 2026-12-22, which are not kept. The
counts of 74 and 77 come from 2026-12-25, with the parser at `68f7f331`.

## Slips that still read

**The grammar misses many slips, so no repair shows them.** A script made 1,000 random slips of each
kind in the sentences of the book that read. A lost word still read in 63%, and two words that
changed places in 47%. A word of the book in place of another read in 47%, and one wrong letter in
28%. Verified by hand with a script on 2026-12-22, which is not kept.

**`slips.nim` asks a model for them, since that check passed its rule on a second book.** #918D4
rules this. The large model reads the text in passages of about 100 words, at medium effort. For
each slip, it gives the words as they stand, the words meant, and a chance from 1 to 99. Two lojban
translations were read with this question, and the rule for each stood on #918 before its run:

| What was measured                      | Alice, from 50 | Alice, from 80 | Oz, from 80   |
|----------------------------------------|----------------|----------------|---------------|
| Share of its flags that are real slips | 41%, 28 of 68  | 86%, 19 of 22  | 93%, 39 of 42 |
| 95% range of that share                | 30% to 53%     | 67% to 95%     | 81% to 98%    |
| Share of planted slips that it finds   | 78%, 94 of 120 | 66%, 79 of 120 | 78%, 47 of 60 |
| Words read for the first row           | 33,000         | 33,000         | 26,700        |

- **The bar of 80 decides the use of this check.** Each rule asked that half of the flags are real.
  From 50, the check failed on Alice. The bar of 80 was chosen after that run, so a second book
  tested it. That is a half of The Wonderful Wizard of Oz, translated by selpa'i. Nobody judged its
  flags from 50 to 79.
- **Cost: from 80, the check misses 22% to 34% of the planted slips.** Those are random slips of six
  kinds, so the rate for slips of people can differ. From 50, it finds 18 of 20 wrong letters on
  Alice and 10 of 10 on Oz. Of lost words, it finds 13 of 20 and 7 of 10.
- **A habit of the writer is no slip.** Where a book has one construction at three other places or
  more, a flag on it counts as no slip. The writer of Alice puts a word of degree last at 25 places,
  as in `clani mutce`. On Alice, 16 flags from 50 want such a word first. If those count as slips,
  the share is 65%.
- **One wrong word can return.** The writer of Oz puts `bersa`, a son, for `besna`, a brain, at five
  places. The sample holds four of them, and they count as real, since the English has a brain each
  time. If they count as a habit, the share is 83%.
- **Two readers judged each flag of Oz, and agreed on all 42.** The second one had not seen the
  verdicts of the first, and refused each of 18 false changes that a script mixed in. Both are the
  model that made the flags. So a wrong belief on lojban that all three share stays unseen.
- One reader judged Alice, by the English original, the word list and the rest of the book. Another
  model preferred the change in 61 of the 68.
- Oz has a sample: 231 of the 324 passages that read for the most part, drawn at random. The parser
  reads sentences with 66% of the words of Oz, and with 94% of those of Alice.

**A flag counts only in a sentence that the parser reads, and only where the text around it still
reads after its change.** So one change never breaks a text that reads, and `faults` keeps each
sentence that the parser marks. Verified by `suites/test_slips.nim`. The runs did not hold the
second condition, and it drops none of the 110 flags of the table.

- `slips` reads the changed sentence with one sentence on each side. The sentence alone says too
  little, since a sentence that loses its `.i` joins the one before it. On joined texts of the
  corpora, 8% of random changes read alone and broke the text (456 of 5,398).
- It refuses a change that adds `si`, `sa`, `su` or `fa'o`. The text reads after such a change, and
  the word hides a part of it.
- Of two flags that share a word, it keeps the one with the higher chance, since both changes
  together spoil the text. No two flags of the runs share one.
- It refuses a change of more than 200 bytes. The longest of 625 answers had 43, and a longer one is
  no change of few words.
- Cost: a slip in a marked sentence stays unseen until that sentence is repaired. On Oz, 37 more
  flags stood in such sentences.
- Cost: only each change alone is read. In both books, 27 paragraphs hold several flags from 50, and
  each one still reads after all of its changes. Nothing guarantees that for other texts.

**The words of the question are part of the figures.** `slips.nim` holds them as the runs asked
them, and it cuts a long quotation at each `.i`, as the run on Oz did. On Oz, 2,220 of its 2,232
distinct lines equal those of the run, without the periods at their ends. The other 12 lie where a
period joins two sentences without a space.

- The question also shows the last line of the passage before. No run compared other lengths of a
  passage, or more text around it.
- The answer names the words as they stand, and code finds their place. In all 409 flags of both
  runs, those words stood exactly once in the line that the answer named.
- The large model reads 1,000 words for about $0.23, and takes a median of 10 s for a passage.
  Eleven questions at a time went through.

**From a chance of 50, an older model finds about half as many slips.** It read 35 of the questions
with a planted slip, 24 of Alice and 11 of the records of `ricyso'o`. The newest large model found
30 of those slips and the older one 14, and no slip went the other way. Chance hardly explains that
(sign test, p < 0.001). At any chance, the older one found 22. So half of the gap is a lower chance,
and not a missed slip.

- The service hands a question to older models where its classifier refuses. That happened to 6 of
  the 272 pieces of the untouched Alice, and to 4 of the 120 with a planted slip. On Oz, it happened
  to 1 of the 231 pieces, and to none of the 60.
- It happened to 25 of 36 questions on the records of `ricyso'o`, each with a planted slip. The
  check found 20 of the 36. That is 10 of the 11 that the newest model answered, and 10 of the other
  25.
- So the older models likely explain most of the lower rate there. A memory of the book can still
  play a part, since 11 questions say little.

**Word lists alone find slips of letters, by their method.** A script flagged each word of five
letters or more that stands once in the book and in no list. It asked that one change of a letter
gives a gismu, or a word that the book holds three times. It found 23 of the 40 planted slips of
letters, where the model found 36.

- It flagged 32 words of the book, and at least two are slips.
- One of the two is `pairkanmi`, which stands once where `pairkamni` stands 13 times. The model
  missed it.

Each figure of the check was verified by hand with scripts on 2026-12-24. The comments on #918 hold
the scripts, the slips and the verdict on each flag.

## Words of speech

**No repair of one word helps the text of speech, so a search guesses all of its words at once.**
`tsicrepu` heard its 17 recordings, and 98.2% of the sounds that it wrote were right. Yet the tree
of the parser holds 111 of their 223 words, since it reads only clear words beside an unclear sound.
Of the words that touch such a sound, 28 of 46 were right before the listener was taught. Verified
by hand with scripts on 2026-12-25, which are not kept.

**`speech.nim` weighs each row of words by the listener and by the speaker.** The listener marks,
mistakes, loses or adds a sound at the rates that `tsicrepu` measured. The speaker puts one word
after another as often as the texts of the caller do. The search keeps the 1,500 likeliest words
under way at each sound. The chance of a word is its share of all the rows that the search kept.

**The module passed its rule on 112 passages that it had not met.** The rule and the forecast stood
on [#918](https://github.com/mraxilus/delegations/issues/918#issuecomment-8037320516) before the
run. A script spoke each passage with the sounds of `tsicrepu`, and blurred them at its rates. Each
passage has 13 to 40 words. A review then found faults in the module. The first two rows give that
run, and the others give the module of 2026-12-25 on the same passages, which is no fresh test:

| What was measured               | Asked | Records          | Alice             | Recordings      |
|---------------------------------|-------|------------------|-------------------|-----------------|
| Run of the rule: words back     | 75%   | 79%, 935 of 1188 | 79%, 1102 of 1396 | 74%, 164 of 223 |
| Run of the rule: right and sure | 90%   | 96% of 815       | 96% of 959        | 91% of 139      |
| Words that come back            | 75%   | 81%, 963 of 1188 | 81%, 1133 of 1396 | 75%, 167 of 223 |
| Right ones among sure words     | 90%   | 96% of 803       | 97% of 963        | 93% of 141      |
| Sure words, of 100 spoken       | 60    | 68               | 69                | 63              |

- The recordings of this table are those of the listener before it was taught.
- **The recordings are no fresh test either.** They are 15 phrases, a prayer and a poem, by two
  speakers, and the settings were chosen with them in view. The prayer gives back 73% of its words,
  and the poem 70%. The rule asked for 60% of each.
- **The chances hold.** Over the 112 passages, the mean chance of a word is 79%, and 83% of the
  words are right. On the recordings, both are 77%.
- About half of the words that are not sure are wrong, 372 of 762. So a reader must look at each
  one.
- Limit: a simulated speaker makes each fault by chance alone. A real one makes some again and
  again, and pauses at other places. One rate of the simulation, a false stress, is assumed.

**The texts of the caller decide much, so the library ships none.** The counts above come from
21,000 words of free texts. Those are the examples of CLL, a sample of Tatoeba and articles of
Wikipedia, as the tests of the parser hold them. The same 112 passages, with other texts, before the
search took the grammar in:

| Texts                     | Words back, records | Words back, Alice | Right among sure |
|---------------------------|---------------------|-------------------|------------------|
| None                      | 66%                 | 63%               | 90% of 1434      |
| The free ones             | 80%                 | 81%               | 96% of 1781      |
| Those, and the lojban Oz  | 81%                 | 87%               | 97% of 1883      |

Oz is a story as Alice is, and it helps Alice alone. So texts like the speech count for more than
the number of their words.

**The listener may write its guess for an unclear sound, as `e'¿e?`, and guesses bring more words
back.** The Architect ruled so (#918D9), and `tsicrepu` writes the form (#1706). `README.md` gives
each case of it. A search that does not know the form takes each guess as a clear sound. It then
brings back 158 of the 223 recorded words, and 165 from a bare `?`. Verified by a script that ran
the module without the form on the same text.

`tsicrepu` wrote the text of the recordings below on 2026-12-25, with the model that it taught
(#1759). The suite writes the guesses of its own sentences. There, 65% of the guesses for a sound
said are right:

| Speech, and the mark in it    | Words back        | Right among sure  |
|-------------------------------|-------------------|-------------------|
| Recordings heard whole, `?` | 186 of 223, 83% | 150 of 161, 93% |
| Recordings heard whole, `¿e?` | 192 of 223, 86% | 163 of 172, 95% |
| Recordings heard live, `?` | 172 of 223, 77% | 132 of 141, 94% |
| Recordings heard live, `¿e?` | 182 of 223, 82% | 154 of 164, 94% |
| Sentences of the suite, `?` | 1279 of 1707, 75% | 1036 of 1102, 94% |
| Sentences of the suite, `¿e?` | 1427 of 1707, 84% | 1172 of 1236, 95% |

- **A guess is worth its place in live speech, and hardly in whole recordings.** It brings 4.5 words
  of 100 more back live, and 2.7 whole. The record asked for 5 before the run, and the run gave 5.4
  live, with the longer compounds of that day. The form stays for both, since one form costs less
  than two. Before the listener was taught, a guess brought 8.5 and 8.1 of 100.
- **Of the 31 words lost whole, 6 went into two compounds that nobody said**, as `terkucysfa` for
  `ter ku se cfari`. Eight of the 31 stand in no text of the caller, as `palci` and `xa'o`.

The trials that follow ran on 2026-12-24, before the search took the grammar in and before the
listener was taught:

- **The rule stood before the first run**, on
  [#918](https://github.com/mraxilus/delegations/issues/918#issuecomment-8042330548). It asked for
  176 words of the recordings heard whole. With the chance of every sound that the listener weighs,
  181 come back.
- **So the text needs no chance beside the guess.** The letters alone bring as many words back.
- **The guess is a hint, and never a sound.** Of 80 marks that stand for a sound said, 54 have the
  right guess. Heard live, 102 of 161 do. A script aligned them. So the search takes 65% as the
  chance of a guess. Another 29 marks heard whole stand for no sound, and their guesses mislead.
- The taught listener guesses 92 of 151 such sounds right, whole and live together. It writes 24
  marks for no sound.
- **The letters do it, and not the added code.** With the chances shuffled among the marks, 154 to
  158 words came back in four runs. That is fewer than with a bare `?`.
- **No floor under a guess helps.** Without each guess under 40%, 5 fewer words come back live
  (sign test, p = 0.06), and as many heard whole. A scratch search gave both counts.
- **A pair goes on over a comma and a pause, until its `?`.** A letter inside it would otherwise
  read as a clear sound. Cost: a pair that never closes makes a guess of each sound after it.
- Limits: two speakers made the recordings, and two recordings hold 193 of the 223 words. The 65%
  comes from the same recordings, so they are no fresh test of it.
- Text without a guess gives the same words and chances as before the form. Verified on 309 passages
  with a script, which is not kept.

**A model does this worse, so no model has a part here.** On 77 passages, it got the heard text with
an account of how the listener writes. Of the simulated words, 66% came back, against 83% from this
search. Thirteen questions got no answer in 120 s, and the run cost $4 to $7. The rule asked for
75%, so the question did not enter this project. A model can still choose among the words that are
not sure, and nobody has measured that.

**A sentence that the parser refuses takes its likeliest row that the parser reads.** The likeliest
row alone breaks the grammar in half of the sentences, since habits of words hold no grammar. The
brief asks for trees that keep it (#918). The rule and the forecast stood on
[#918](https://github.com/mraxilus/delegations/issues/918#issuecomment-8056431808) before the run,
on 205 passages that this part had not met. They are the 112 above and 93 texts of Tatoeba:

| What was measured             | Asked                  | Likeliest row alone | Row that reads |
|-------------------------------|------------------------|---------------------|----------------|
| Sentences that parser refuses | half as many, or fewer | 182 of 347          | 28 of 349      |
| Words that come back          | 0.5 points less, or up | 80.1% of 4196       | 80.6% of 4196  |
| Right ones among sure words   | 1 point less, or up    | 94.2% of 2981       | 95.1% of 2933  |

- On the recordings heard whole, the refused sentences go from 8 to 2, and heard live from 3 to 1.
- **A row counts where it is up to 400 times less likely than the first one**, as `e^6` is. The
  limit trades words for trees. On 94 other passages with 64 refused sentences, `e^2` left 33 and
  brought 10 more words back. With `e^6`, 7 stayed and no more words came back.
- **Nearly every word that the grammar puts in stays unsure, but no law holds that.** On the 112
  passages and the recordings heard whole, it put in 131 words, and none has a chance of 80 or more.
  Of 602 random texts that it changed, 3 took in a word of 84 or 91. The likeliest row can lack the
  word with the highest chance.
- **A row never takes the word that opens the next sentence as noise.** Between two same openers,
  such a row holds no word, and joins two sentences. `suites/test_speech.nim` holds this.
- **Cost: speech that breaks the grammar can come out as other words.** Clear speech of the suite
  gives back 1600 of 1707 words, and the likeliest row alone gives 1607. The search knows no speaker
  who breaks the grammar on purpose.
- No row takes `si`, `sa`, `su` or `fa'o` to make a sentence read, as no repair of text does.
- Limit: `la'o` quotes the words after it, so a false one hides a fault. The prayer says `.a'o la`,
  and comes out with `la'o la`.
- **Live speech stops anywhere, so its last sentence can lack its end.** The caller says so with
  `is_live`. Else the search would swap `la` at the end of speech for a word that can end there.
- The search takes 50,000 steps through the rows of one sentence at most. Four times as many saved
  no sentence more, and 20,000 left 3 more refused in each of two sets.
- Rejected: to skip each row that starts as a refused one. It gave the same words, and saved a
  quarter of the time for 15 lines more.

**Three parts were tried and left out: classes of words, counts of three words, and stress.** Each
of them brought under 1% more of the simulated words. Measured on 180 simulated passages and the
recordings on 2026-12-24, one part at a time, on the program before this module.

- **Stress costs words of real speech.** Read from capitals, it lost 2.6% of the recorded words. The
  chance that `tsicrepu` writes on each leaf lost up to 6 of the 223, at each of three strengths, on
  2026-12-25. Yet that chance does know stress. Its median is 86 on the stressed syllable of a
  brivla, 12 on its other ones, and 35 on a cmavo of one syllable.
- **The reasons of an unclear syllable tell nothing here.** `jbini` takes 90% where each mark stands
  for a sound said, and 93% where some mark stands for none.
- Without compounds that the search builds, only 90% of the sure words are right, against 93%. So
  the search says that it is unsure of a word that no list holds.
- **Compounds take a quarter of the words under way at most.** A name that no text holds fits no
  word. Without that bound, rows of rafsi that the parser refuses crowded out each word. The search
  then stopped at the name, and gave 6 words of a text of 149. `suites/test_speech.nim` holds this.
- **A word that ends each of its texts still takes any word after it.** Its count of followers is
  zero, and no such word has a pair. The search once gave that an infinite weight, and put a false
  word in its place. The passages hid it, and a reviewer found it.
- **A compound that the search builds takes three parts at most, since longer ones are mostly
  false.** With six, rows of short words came out as one compound, and 185 of the recorded words
  came back whole in place of 192. Over nine sets of 19,367 words, three parts bring 55 more words
  back, and no set loses one. The chances fit about as well.
- Rejected: compounds of two parts at most. Over the nine sets, 31 more words come back than with
  three parts, and 10 of them are of the recordings. But the chances then fit less well in eight of
  the nine.
- Limit: no rule for the bound stood before the runs. Four sets, the recordings among them, first
  showed three parts. The other five then agreed.
- Cost: of 1,864 compounds of the corpora and of two books, 24 hold more than three parts. The
  search gives such a word only where a text of the caller holds it. Without any bound, the search
  made one endless compound of a row of 400 letters of noise, and took 17 s.
- The tables of this section stand for compounds of six parts, but for that of the recordings.
  `suites/test_speech.nim` holds the bound with a compound of four parts.
- Cost: the parser reads one word of 800 letters in 1.9 to 2.6 s, and that time grows faster than
  the word. So a text that holds a word of 2,000 letters can fill the memory. No text of people
  does.
- **The search holds the rates of the listener before it was taught, since newer ones change
  nothing.** The taught listener marks 6.8% of the sounds unclear, and not 11.6%. With its rates, 3
  more words come back of 3,552 simulated ones, and 1 fewer of the 223 heard whole. With its live
  rates, 11 fewer come back of 3,699 simulated ones, and as many of the 223 heard live. The
  simulated words are 779 sentences of CLL and Tatoeba, blurred at the rates of the taught listener.
- Rejected: a lower chance of a compound that the search builds. At a tenth of it, 21 and 12 more of
  those simulated words come back, and 4 more and 1 fewer of the recorded ones. That is under 1%, as
  for the three parts above, and the chances of the words then fit less well.
- Cost: `speech.nim` copies those rates as constants, so a listener that errs in another way needs
  new ones here.

## Numbers of speech

**Two numbers of the search decide much: the weight of the texts, and the parts of a compound.** So
no other one is tuned further. Each rate and weight took a lower and a higher value in turn, which
is half and twice for most of them. The run of 2026-12-28 held 6,582 words, and 5,616 came back.
They are the 112 passages, 382 sentences blurred at the rates of the taught listener, and the
recordings. That run still took compounds of six parts:

| Number | Values tried | Words back, of 5,616 |
|---|---|---|
| Weight of the texts, 0.6 | 0.3, 0.45, 0.75, 1 | -119, -44, -5, -64 |
| Parts of a compound, 3 since that run | 3, 4, 12 | +32, +9, 0 |
| Rates of the listener, and of a pause | half, twice | -11 to +13 |
| Sounds that share a wrong one, 8 | 2, 4, 16, 27 | -14, +3, +5, 0 |
| Share of new compounds, 0.006 | 0.0015, 0.003, 0.012 | +8, +9, -5 |
| Count of a new word, 0.3, and the discount, 0.75 | half and twice, 0.5 and 0.9 | -7 to +8 |
| Words under way at each sound, 1,500 | 750, 3,000 | -2, +1 |
| Grain of the weights, 2^20 | 2^10, 2^30 | 0, 0 |

- Counts back some of them. In the recordings, a pause stands before 19 of 130 words that need none,
  where the search takes 12%. Each of 14 words that need one has it.
- One count speaks against its number. Three words of the recordings open with a vowel, and none has
  a pause before it. The search takes 80%, which gives that once in 125. A rate of 60% brings 5 more
  words back, so it hardly matters, and more recordings would settle it.
- No run of that day changed the steps of the search, how unlikely a row the parser reads, or
  `CHANCE_SURE`. Speech that the parser reads holds older runs of the first two.
- In the corpora, 282 of 22,816 words are compounds that stand there once. So about 1.2% of the
  words of a new text are new compounds. The search takes half of that, since more brings back fewer
  words.
- Limit: chance alone moves a few words, so no difference under ten says which value is better.

## Trees of speech

**The tree of speech holds the guessed words, and each syllable stands under its word as heard.**
`tsicrepu` writes each syllable as a leaf, with its letters, its time and its doubts (#1577). `mend`
of `leaves.nim` reads the guessed words as text, and gives each leaf the bytes of its word there. On
the 17 recordings, on 2026-12-28:

| Recordings  | Words said, in tree of parser | In repaired tree | Refused sentences   |
|-------------|-------------------------------|------------------|---------------------|
| Heard whole | 111 of 223 | 192 of 223 | 27 before, 2 after |
| Heard live  | 108 of 223                    | 182 of 223       | 23 before, 1 after  |

- All 390 leaves heard whole stay in the tree, and so do all 400 heard live. A script took these
  figures from the leaves that `tsicrepu` wrote, and is not kept. `suites/test_leaves.nim` holds the
  laws on leaves of its own.
- **A leaf keeps its letters, also where its word has others.** So a reader sees `¿dj?im` and `pei`
  under `jimpe`. Rejected: leaves cut from the guessed words, since their times would be made up.
- **A leaf holds the bytes of its whole word.** The search keeps no match of each letter and sound.
  Cost: a page can light up the word while its sound plays, and not the syllable.
- **A syllable that two words share goes to the one that explains most of it.** The search counts a
  sound that nobody said to the word before it or after it, as it comes. So the first word took
  `¿dj?im` from `jimpe` in `mi na jimpe`.
- A word whose sounds were all lost holds no leaf. A tree came from speech where any leaf holds a
  time, as agreed on #1605.

## JavaScript

**No text tried since the repairs below gives another answer under JavaScript than in native code.**
The pages of the siblings run there. `suites/test_backends.nim` takes each public call over a fixed
set of texts, and holds one digest of the answers for both. `tests/test_javascript.nim` runs it
there. The module `service` runs `curl`, so no page can have it.

- Wider comparisons ran once, on 2026-12-26 under Node 22. All 7,478 pronouns of the corpora were
  the same, with common pro-sumti turned into each kind. So were the repairs of 27 texts with a
  fault, and the words, bytes and chances of 124 speeches. A reviewer compared 3,600 more answers on
  random speech, and none differed. No program of these is kept.
- Limit: Node and Chromium share one engine, and nobody ran another one.
- Rejected: every suite under JavaScript. All but that of `service` pass there, by hand on that
  date, on one case of 23. That share took 208 s for each check, and the stub takes 24 s with its
  compiler.
- Cost: a text that no suite holds can still part the two.

**A number in the answer of a model counts by its value, within its bounds.** JavaScript has one
kind of number, so it reads `1.0` as `1`, where the parser of native code reads no whole number.
Past 32 bits, `getInt` raises an error there that no search catches. `answers.nim` holds the one
routine for both, and `suites/test_answers.nim` holds each search to it.

- Cost: an answer that is no JSON still parts the two. Native code forgives a comma before a brace,
  a comment and a tab in a string, and JavaScript refuses each. The service writes JSON by a schema,
  so this can only touch another model.

**Each weight and each chance of speech is rounded to a millionth, so that rows that tie stay
tied.** The last bit of `ln` differs by machine. Without the grain, it chose between two rows that
are equally likely. JavaScript then gave other bytes for a word in 3 of 35 speeches, and another
word in one short speech. It could also cut a chance of 100 to 99.

- With habits of CLL and Wikipedia, the grain changed a word in 19 of 1,020 answers of native code.
  Each of those words is a compound, with a chance of 17 or less. In 27 more answers a chance
  changed, by 4 points at most, and in 11 more only the bytes of a word.
- Without texts, more rows tie. A reviewer saw a gismu change there with a chance of 49.
- The counts for the 17 recordings stay as they were.

**`queues.nim` orders the words under way by number, and moves none of them.** JavaScript copies
each object that moves. The heap of the standard library moves its items, so a search on it copies
each path at each step. The queue moves whole numbers in their place.

| Search of 11 speeches, 284 words | Native code | Node 22    |
|----------------------------------|-------------|------------|
| Heap of the standard library     | 2.1 s       | 77 to 79 s |
| Queue of this project            | 2.0 s       | 30 to 31 s |

- Each figure is of two runs, one program after the other, on 2026-12-26 on a cloud container. The
  median speech fell from 2.8 s to 0.6 s.
- With the same weights, both gave the same 1,020 answers in native code. Those are 510 texts of the
  suites and of noise, each as live speech and as ended speech.
- Cost: the project holds a second heap. `suites/test_queues.nim` holds it to the first one, for
  items of equal weight too, since the search keeps the first of equals.
- Rejected: a heap of references, which would move references alone. Article IV.6 keeps them out,
  and each path would take memory of its own. Nobody timed it.
- By a profile, most of the copies that stay are those of the parser.

**Nim 2.4.4 runs three shapes of code otherwise there, by a probe of each.** None in `src/` can
change an answer, by a search for each shape. In `suites/`, two of them make random texts differ
from those of native code.

- The selector of a `case` runs again for each branch, where it is a call that gives an `int`.
- The index of an `inc` on an `int` runs twice, where it is a call.
- A call whose result nothing uses runs after a `continue` too, where it stands last in its loop.

The programs that show them stand in a
[comment on #1311](https://github.com/mraxilus/delegations/issues/1311#issuecomment-8083271558).

## Tests

**`suites/test_laws.nim` holds the search to a reference that keeps no list.** The reference takes
each sumti of the text for each `ri`, and reads the nodes of NIF where the search reads the rebuilt
tree. It runs on the corpora and the records of the parser, on random texts from a seed, and on
random texts that miss one word. Few of those texts hold a `ri`, so the suite also turns the common
pro-sumti of each text into `ri`. Floors make sure that enough `ri` pass.

- Cost: the reference shares the reading of CLL with the search, so it finds no fault of reading.
  The examples of CLL are the check of that. None with a `ri` has a possessor with a clause, or a
  `no'i`. So `suites/test_antecedents.nim` pins those two rules by texts of its own, each beside its
  section.
- The other laws take their right side from the search itself, on a shorter text. A text in a
  quotation gives what the text alone gives. So does a text after `ni'o ni'o`, `da'o` or `su`.
  A cancel that `no'i` takes back gives what no cancel gives.
- The parts of a live text give what the whole text gives. The suites of laws, utterances and
  repairs hold that, and each one refuses a search that stops after the first part. By a wider
  comparison on 2026-12-27, all five kinds and each repair are the same over the corpora. There, 175
  of the 1,944 texts have more than one part.

**A suite names each example of CLL that holds a `ri`, and fails when the book holds another.**
Verified by `suites/test_antecedents.nim`.

**`suites/test_repairs.nim` takes the parser as the reference, and reads the text of each repair.**
Over the corpora, each repair makes the whole text read, where the text has one fault. On damaged
sentences, the list equals that of a search that tries each class at each place. The search in the
suite also tries each word of the sentence itself, so it checks the words that a repair names. Some
of the damaged sentences hold a quotation of `la'o`.

- Cost: no damaged sentence holds `.i` or `ni'o`, since a change in one sentence can repair another
  one. The suite draws again where the damage makes such a word. Examples hold those cases.
- Quote marks have a suite of their own. With the suites of slips, referents and picks, it refuses
  68 of 69 broken copies of the code that reads marks. The last one lacks the test that skips a
  place without marks, so it gives the same answers and takes longer.
- The cut inside a quotation has a suite of its own, which refuses 72 broken copies of the search.
  The suite of examples refuses one more. The last one lacks the test of depth, and gives the same
  answers. It takes six minutes for two tests, in place of a second.

**No suite asks a model, so none needs a key or the internet.** `suites/test_picks.nim` gives each
answer itself. Over the short texts of the corpora, each repair of the list reads back from its
number and a word of its class. `suites/test_slips.nim` does so too. It puts one word of a text in
place of another, and the answer then gives back the text. Over the corpora, the passages hold each
word once.

**`suites/test_letters.nim` writes texts whose letter words it already knows.** It draws sumti from
29 forms, each beside its name and its initials, and joins them with letter words and `goi`. So the
expected answers come from what it wrote, and no tree is read for them. Cost: the suite shares the
reading of 17.9 with the search. This suite, the examples of CLL and `suites/test_referents.nim`
together refuse 37 broken copies of the code, tried by hand on 2026-12-25.

**`suites/test_bridi.nim` writes bridi whose places it already knows.** It puts bridi into events,
clauses, descriptions and parentheses, up to three deep, and leaves places out at random. It hangs
`soi`, `sei` and `to` with a pronoun inside from the end and the middle of any sumti. So the
expected answers come from what it wrote. It holds both rules of CLL for `vo'a`, each on every text.

- Cost: the suite shares the reading of 7.8 with the search. Its random texts hold no indicator, no
  prenex, no `soi` before its bridi, and no place past the second. Texts of its own hold those.
- This suite, the examples of CLL and `suites/test_referents.nim` together refuse 83 broken copies
  of the code, tried by hand on 2026-12-26. An 84th changes no answer, and only does more work.

**`suites/test_utterances.nim` writes speech whose sentences it already knows.** It puts quotations
and parentheses into sentences, up to three deep. Between them it puts joiners, groups, addresses
and remarks, some of them with a `di'u` inside. So the expected answers come from what it wrote.
Cost: the suite shares the choice on quotations with the search. This suite, the examples of CLL and
`suites/test_referents.nim` together refuse 76 broken copies of the code, tried by hand on
2026-12-25.

**`suites/test_referents.nim` names words before each `ri`, and looks for them again itself.** It
takes the texts of the corpora, with common pro-sumti turned into `ri`. Each answer must point at
the nearest place of its words. A digest holds three questions, so that the figures stand for what
the module asks. The suites of slips and of picks hold theirs so too. Twelve broken copies of the
module each fail the suite, tried by hand on 2026-12-25.

**`suites/test_speech.nim` speaks the sentences of Tatoeba, and blurs them itself.** The counts come
from the other corpora, so the search has met no sentence that it hears. Floors hold the words that
come back, the sure words that are right, and the sentences that the parser reads. The suite speaks
the sentences again with guesses, and a floor of its own holds those. Cost: the speaker of the suite
is simpler than that of `tsicrepu`, so its floors stand below the figures of Words of speech.

**`suites/test_leaves.nim` takes the parser as the reference for the words of a tree.** The tree
without its leaves is the tree of the guessed text. Each leaf comes back once, in order, with its
own letters and time. `suites/speaker.nim` speaks for each suite on speech.

**`tests/probes.nim` does once what a person waits for, so `koch check-costs` fails a change that
costs more.** Each probe counts instructions, and load on the machine moves none (`GUIDE.md`, How to
keep a project from getting slower).

| Probe | What it does | Instructions, in millions |
|---|---|---|
| `repairMisspelled` | finds repairs of a sentence of one misspelled word | 14.0 |
| `repairQuoted` | finds them inside a quotation, which is the slow search | 22.7 |
| `pickRepair` | writes the question on a pick, and reads the answer | 1.0 |
| `findPronouns` | finds what a pronoun of each kind repeats | 1.0 |
| `judgeReferent` | writes the question on one of them, and reads the answer | 0.04 |
| `findSlips` | does so for the slips of one passage | 8.2 |
| `countHabits` | counts the words of four short texts | 28.3 |
| `guessWords` | guesses the word of `TAV,?a` | 29.2 |
| `guessQuoted` | guesses the words of `lu.?b?.lo`, whose likely ones break the grammar | 74.8 |

- A probe fails where its search finds nothing, so an empty one never passes as cheap.
- The counts are those of one build. `koch check-costs` compares two commits by one build, so read a
  change there and not from two versions of this table.
- Cost: the texts are as short as they can be, since the count takes a second for each million. Work
  that grows faster than its text shows less in them.
- Cost: no probe reads the parser alone, the model of the service, or a page. Figures gives the
  times of the first and the last, and Figures of the pick those of the model, by hand.

**`suites/test_shared.nim` holds what this project needs from the shared texts.** A sibling writes
those texts, so a change of one can take a need away, and the suite then fails at the next pin. Each
test failed on a copy of a text that lacked its need, or on code broken by hand, on 2026-12-25.

| Need                                      | What gives it                                        |
|-------------------------------------------|------------------------------------------------------|
| No sentence that the parser refuses       | each of the four texts                               |
| A refused sentence, and its repair        | a copy of the tale where one word stands twice       |
| A `ri`, and the words that it repeats     | the article holds 7, and 2 reach an earlier sentence |
| A sentence of 5 to 40 words, to say aloud | the tale holds 28 among its 32                       |
| A name that no list holds, said aloud     | the two short texts hold 9, and the article 3        |

- The first row is a need of the pages that show the texts. The others are needs of this project. A
  slip that still reads stands in Alice alone. Git never holds that text, so no suite reads it.
- The article holds 22 words of name. The speaker of the suites passes 19 of them, since their
  sentences hold digits, which it cannot say.
- **The count of 7.6 gives what the writer likely meant for five of the seven `ri`.** Two readers
  judged them, and both are models.
  - `lo nu casnu ri` repeats `no panra kamni`. The writer likely meant such a committee, without the
    `no`, but a sumti counts with its quantifier (What a ri counts).
  - `be ro glico valsi be ze'u lo ri citri` repeats `la oksford`. The writer likely meant each word
    of English, but that sumti is still open there.
- The speaker says the 28 sentences of the tale, and the search gives 412 of their 418 words back.
  With blurred sounds and guesses, 367 come back. Around the 12 names, 398 of 400 words come back,
  and one of the names. No person read a text aloud for these figures.

`suites/test_service.nim` runs `curl` against a server on the same machine, and compares the headers
and the body that arrive. No test ends a request by its limit of time, since that takes the whole
limit. A program in place of `curl` shows that each request gives both limits. The suite asks that
the limits leave room for the longest and the slowest answer that the model gave.

`tests/test_effort_low.nim` and `tests/test_effort_xhigh.nim` run it at each end of the effort.
Cost: no suite sees a change of the service. The example of `README.md` got an answer from the
service, verified by hand on 2026-12-22.

## Toolchain

**The compiler is pinned at `nim == 2.4.4`**, the pin of `curator/overseer` and of the parser.

## Figures

The search for each pronoun of Oz takes at most 0.4 s for one kind, over its 53,180 words:

| Pronoun                        | Count | Time           | Time with copies of the tree |
|--------------------------------|-------|----------------|------------------------------|
| `ri`                           | 125   | 0.12 to 0.17 s | 0.12 to 0.17 s               |
| Letter words                   | 1,322 | 0.15 to 0.20 s | 0.29 to 0.48 s               |
| `vo'a` and `vo'e`              | 46    | 0.23 to 0.34 s | 0.28 to 0.40 s               |
| `di'u`                         | 104   | 0.14 to 0.23 s | 0.14 to 0.21 s               |
| `ke'a`                         | 131   | 0.16 to 0.27 s | 0.17 to 0.23 s               |
| All five kinds at once         | 1,728 | 0.27 to 0.58 s | 0.50 to 0.79 s               |

That is the time of the processor for `references` alone, which reads the NIF too, in a release
build. Each row is of nine runs with each form, on 2027-01-02 on a cloud container. The two programs
took turns, three runs at a time. All five kinds at once take a median of 0.35 s, and took 0.60 s.
The parser itself reads that text in 0.7 to 1.0 s.

**The search for pronouns copies no node of the tree.** A node holds all that stands under it, and
the parser puts all that follows an open quotation under one sumti. So a copy of a sumti can be a
copy of a part of the book. The search looked at the first word of each sumti through such a copy.
That took 619 of its 3,277 million instructions over Oz, and the search now takes 2,279 million.

- In JavaScript, each item of a loop over children is a copy too. Over the article of 1,735 words,
  one search copied 174,315 nodes of a tree of 13,848. Now it copies none.
  `suites/test_backends.nim` counts them in JavaScript, and asks for none.
- So each walk reads a child in its place, through `walkChildren` of the parser, and `core` lends
  its node.
- Cost: the search for pronouns of a bridi takes the trees from its caller, so it runs last. The
  parser reads places from a tree that it holds, and an assignment in JavaScript copies the tree.

`uses` reads the text again, and each quotation in it once more. In a quotation of 900 sentences, it
takes 0.05 to 0.08 s, with a fault in the last one and without. The parser takes 0.01 to 0.02 s
there before that. Each figure is of three runs on that machine and date.

The search for repairs takes a median of 0.02 to 0.03 s, over the 103 texts of the corpora with one
fault. Nine of ten take at most 0.2 s, and the longest takes 0.7 to 1.4 s. That is the time of the
processor for `faults` alone, in a release build, over six runs. The machine was a cloud container
with a Xeon at 2.1 GHz, on 2027-01-02. The longest is a list of word parts, and no sentence.

**With the parser of today, no pronoun tried has another answer than with version 0.9.6, and one
repair in 97,000 is lost.** The comparison ran on 2027-01-02, with the code of that day on one side
and the code before it on the other:

| Text                                                       | Compared        | Differ     |
|------------------------------------------------------------|-----------------|------------|
| The corpora, damaged too, both books and two records       | 15,486 pronouns | none       |
| The same corpora, and texts of other writers               | 12,390 pronouns | none       |
| 100 broken texts of the corpora, and 600 damaged at random | 23,939 repairs  | none       |
| Alice and Oz                                               | 26,105 repairs  | 1 lost     |
| Quotations inside one another, damaged at random           | 47,300 repairs  | 218 gained |

- **The one lost repair stands in Oz, and the parser marks a sentence too many there.** In
  `lu la lu do klama li'u .i cu`, only the last sentence is wrong, and the parser stops at its `.i`.
  So the search sees a fault in the first sentence too, which reads. The issue
  [#2305](https://github.com/mraxilus/delegations/issues/2305) holds that case.
- The gained ones stand in 3 of 1,500 texts, since `reach` finds a later word that breaks the text.
  One more text has the same repairs in another order, and one has a fault less.
- **The search for the repairs of the 700 texts took 58 s before, and takes 22 to 26 s.** The newer
  parser, with texts kept between two tries, gives 34 s. The rule on misspelled words gives 27 s,
  and the plain reading around each repair gives the rest.
- The 1,500 nested quotations took 498 s before, and take 167 to 185 s.
- Over 9,000 random texts with words that quote, hide or erase, the lists are those of a search with
  none of the short ways. They differ in 88, and each of those holds `su`. There, the list now lacks
  repairs that leave a fault before it.

Marks that touch each other with no space take longer, since the parser reads all that touches a
place. The search on `mi klma` and 80 times `(mi)` takes 0.13 s, and 0.05 to 0.06 s with words in
place of the brackets.

The parser reads on after an open quotation. It takes 0.01 s at most for a `lu` and 320 sentences
after it, and `faults` takes 0.01 to 0.02 s there.

The time for a fault in the last sentence of a quotation follows that sentence, not the quotation:

| Sentences in the quotation | Quotation as one unit  | Sentence as unit    |
|----------------------------|------------------------|---------------------|
| 3                          | 0.8 to 1.0 s           | 0.03 to 0.04 s      |
| 11                         | 5.8 to 6.3 s           | 0.03 to 0.04 s      |
| 21                         | 19 to 23 s             | 0.03 to 0.04 s      |
| 41                         | 68 to 78 s             | 0.04 s              |
| 1,700, i.e. a whole book   | not run                | 22 s                |

Each figure is of two runs or more, on the same kind of machine. The last column is of 2027-01-02.
The other one is of 2026-12-26, by a search that the code no longer holds and an older parser. The
book stands after one open `lu`, and the search finds 54 faults in it.

Two kinds of fault take time that grows faster than the length. One is a fault that only two
sentences together show, and no figure here times it. The other is a `li'u` that closes nothing
inside another quotation, since the lost `lu` can stand anywhere before it. Each figure is of five
runs on 2027-01-02, on short sentences of four words:

| Sentences in the quotation | A `li'u` that closes nothing |
|----------------------------|------------------------------|
| 10                         | 0.8 to 0.9 s                 |
| 20                         | 2.8 to 2.9 s                 |
| 40                         | 11 to 15 s                   |

The parser itself reads such a text before the search. In a quotation of 900 sentences with a fault
in its last one, it takes 0.01 to 0.02 s, and `faults` 0.2 s. That is of three runs on that date,
with a closing word and without.

In the whole Oz text, the search finds 376 faults, and 352 of them have a repair. It takes 4.1 to
4.2 minutes, or 0.7 s for each fault. In Alice, it finds 54 faults in 22 to 23 s, and 51 have a
repair. With the code before, one run took 8.7 minutes for Oz and 62 s for Alice. Each figure is the
time of the processor on 2027-01-02, over two runs now, with other programs beside them.

A fault of Alice stays hidden behind another one. In `zo biryrka toi`, no word is `biryrka`, so `zo`
quotes the `toi` and the parenthesis stays open. The grammar can then end it inside a later sentence
with a fault, and that sentence reads. So its fault shows only once a person changes the earlier
word to a known one.

The search for the words of speech takes a median of 0.08 to 0.09 s for a passage, over the 112
passages. Nine of ten take at most 0.17 s, and the longest takes 0.3 s. That is the time of the
processor on the same kind of machine, on 2027-01-02, over four runs. All passages together take 11
to 12 s. The slowest of the 93 texts of Tatoeba took 2.4 s, on 2026-12-25 with an older parser.

**A passage whose likely words break the grammar after an open `lu` is the slow case of speech.**
The search then asks the parser about row after row of words. In one of the 112 passages it asks
3,771 times, so a small cost for each row is a long wait.

- That passage took 1.5 s with version 0.9.6 of the parser, which ran its grammar 5.5 times for each
  row. With version 0.7.0, which ran it 1.5 times, it took 0.4 to 0.5 s, and 0.6 to 0.8 s in runs of
  the day before. It takes 0.3 s now.
- `guessQuoted` of `tests/probes.nim` counts such a case. It rose by 43% between those two versions,
  and no other probe of speech moved.

The time and the memory grow with the length of the speech. A speech of 4,300 words takes 16 s and
810 MB, so give a long one in parts. To count the 21,700 words of texts takes 0.26 to 0.32 s, once.

In a browser, each call takes 15 to 50 times as long. The table gives six runs of one page in
Chromium 159, and three of the same program natively, on 2027-01-02 on a cloud container:

| Call                                        | Browser        | Native           |
|---------------------------------------------|----------------|------------------|
| The parser reads the tale, 574 words        | 0.12 to 0.14 s | 0.005 to 0.008 s |
| All five kinds of pronoun in it, first time | 0.10 to 0.13 s | 0.002 to 0.004 s |
| The same again                              | 0.04 to 0.06 s | 0.002 s          |
| Repairs of `mi klma le zarci`               | 0.08 to 0.10 s | 0.003 s          |
| Counts of the words of the tale             | 0.19 to 0.24 s | 0.008 to 0.009 s |
| Speech of 13 words, first time              | 0.7 to 0.9 s   | 0.03 to 0.04 s   |
| The same again                              | 0.4 to 0.8 s   | 0.03 s           |

With the code before, by turns on that date, the repairs take 0.26 to 0.29 s. The pronouns take 0.06
to 0.08 s from the second time on. Each other row overlaps that of the table.

The script holds the parser too. It has 2.7 MB, and 0.32 MB once `gzip` packs it.

For repairs, the time grows faster than the sentence. `mi klama`, then `le zarci` repeated, then `le
do`, takes 0.1 s at 14 words, 0.2 to 0.3 s at 24 and 0.4 to 0.7 s at 44. For each change, the
grammar of the parser reads the start of the sentence again, since it keeps whole sentences alone.
A reader that keeps that start saved half to two thirds of the time, by a trial in a copy of an
older parser. That matters once live text is repaired, and the parser gives no such reader yet.

## Figures of the pick

**The large model gives back the word of the writer in 84% of damaged sentences, at medium effort.**
The same class of word comes back in 91%. That is with 12 sentences on each side, on 2027-01-01.
With one sentence on each side, the word came back in 77% of the same ones:

| Damage | Sentences | Right words, 12 on each side | Right words, 1 on each side |
|---|---|---|---|
| A word misspelled | 191 | 96% | 94% |
| A word added | 191 | 93% | 91% |
| A word lost | 192 | 77% | 69% |
| A word replaced | 191 | 69% | 54% |

- 400 of the sentences come from the records of this repository, which a model wrote. 365 come from
  two books, Alice and Oz, that people translated. With one sentence on each side, the word came
  back in 72% of the first ones, and in 82% of the others.
- The median answer took 4.1 s, and nine of ten took 7.5 s at most. A thousand answers cost $15.45.
- The [scripts](https://github.com/mraxilus/delegations/issues/918#issuecomment-8289776222) give the
  seed and the sources. The method is the one below.

The choice of the model rests on 160 older sentences, with one sentence on each side and on a
question without a chance:

| Model  | Effort | Class | Word | Median  | Nine of ten | Price of 1,000 |
|--------|--------|-------|------|---------|-------------|----------------|
| Large  | low    | 82%   | 69%  | 2.8 s   | 6.1 s       | $9.40          |
| Large  | medium | 91%   | 76%  | 3.8 s   | 7.8 s       | $11.20         |
| Large  | high   | 87%   | 72%  | 4.1 s   | 10.0 s      | $14.90         |
| Middle | medium | 81%   | 62%  | 3.8 s   | 8.3 s       | $7.20          |
| Small  | medium | 59%   | 41%  | 8.1 s   | 16.4 s      | $1.10          |

- Method: a script changed one word of a sentence of the records of the parser at random, and kept
  the sentence on each side. Each sentence had 4 to 12 words, with a quotation counted as one. The
  script kept only a change that the parser marks as wrong and that has a repair.
- It then asked with `question` and scored with `pick`, on 2026-12-22, ten questions at a time. A
  row counts an answer that `pick` refused as wrong, and so it counts a question with no answer.
  That first script is not kept.
- The noise of one rate is about 4 points, as one standard error of 160 sentences. On 14 of the same
  sentences, the large model is right at medium effort alone. It is right on 4 at `low` alone (sign
  test, p = 0.03). The run of 765 sentences does not repeat that gap. Against `high`, the counts are
  8 and 3 (p = 0.23), so chance can explain those.
- At medium effort, the large model alone is right on 22 sentences, and the middle one alone on 1.
  Chance hardly explains that (p < 0.001).
- Each row counts the answer of whichever model gave it. Another model of the same size answered 47
  to 54 questions of each large row, and 31 of the middle one.
- The list holds the word of the writer for 159 of the 160 sentences. The other one lost a whole
  number, as `li .e li 13` for `li 12 .e li 13`.
- A list without the repairs of quotations and of words that touch held that word for 135. On the
  same sentences and at medium effort, the right word then came back in 58%, and the class in 76%.
  So most of the gain likely comes from the longer list.
- At medium effort, the right word comes for 39 of 40 misspelled words and 36 of 40 added ones. It
  comes for 25 of 40 lost words and 21 of 40 replaced ones.
- Limits: a model wrote each sentence, and chance made each fault. So the rates say little about the
  faults of people. A fault with no repair is not in the rows, so the rate over each fault is lower.
  The records also quote many names with `la'o`, more than most text is expected to. A lost word can
  also have two answers that fit, and the score takes one.
- The price follows the tokens of each reply and the price list of the service on that date.

## Open questions

- Do `slips` and `referent` gain from more sentences around the passage, as the pick does? No run
  compared that, and one costs credit of the service.
- How often does the pick match what a person meant? A whole book gives 40 of 63 marks, by one
  reader who is a model. A second reader, or the writer, would answer it better.
- How many flags of `slips` does a person who knows lojban call real? Two readers who are models
  judged them, and Slips that still read gives the figures. The writers would answer it best. The
  same holds for the flags of `referents`.
- Should `ri` skip letter words? 7.6 says so. In 19 places of two translations, a letter word for
  another thing stands nearer than the words of the count. The writer means the letter word in 12,
  the words of the count in 5, and something else in 2.
- Whose sentence does a `di'u` repeat where it opens a quotation, that of the speaker before or that
  of the narrator? CLL is silent, and two translators give nearly all the evidence (What a di'u
  repeats). After how many words does a quotation answer nobody? The lead there is 30. All 88 places
  at hand are judged, so an answer needs more text with speech in it.
- Which bar below 80 still gives mostly real flags on other text? On Alice, 50 gives 41%.
- Can a local model replace the one of the service (#918D2)? The table above is the bar for it.
- How many words of a new speaker come back? Two speakers made the 17 recordings, and the settings
  were chosen with those in view. New recordings would answer it.
- How much do guesses bring where a new speaker talks? Words of speech gives the figures of two. A
  gain under 5 words in 100 live would show the form not worth its place in the text.
- What tells a mark that stands for no sound? Its guess misleads the search, and `tsicrepu` holds a
  chance of silence for each mark that nobody has tried.
- Does `ri` keep `ce'u`, `ma`, `zo'e` and `zu'i`? What a ri counts gives the evidence on each side.
- Does a `ri` after a quotation of `lo'u` repeat the quotation, as 7.6 has it, or the sumti before
  it, as 19.9 has it? The Architect can overturn the choice of 7.6.
- How often does a false `la'o` or `zoi` in the guessed words hide speech? One recording does it.
- How far does the grammar mislead the search for a speaker who breaks it? The recordings and the
  corpora hold few such sentences.
