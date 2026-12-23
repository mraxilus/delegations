# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-22 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | a57668eced1bdb94 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a contributor project, from the brief of the Architect on #918. The parser `ricyso'o` checks
grammar alone, and marks each error of a text in its tree. This project judges the meaning that the
grammar cannot see. It also lists the repairs of each sentence that the parser marks. Then it asks a
large language model (LLM) which repair the writer most likely meant.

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
  `0133523efda7cca2d2849a35797dde1eb0ca1d26`, the newest one of `main` that changes that folder on
  2026-12-22. The licence is the Prosperity Public License 3.0.0, as `ricysoho.nimble` gives it.
- The suites read the examples of CLL, the samples of Tatoeba and Wikipedia, and the reader of
  records from the clone. A relative path that stays inside this project reaches them, since they
  stand outside the `srcDir` of the parser. So no text with a licence of its own is copied here.
- Cost: a new pin can change a sample, and then a floor of `suites/test_laws.nim` can fail.

**The search reads the NIF that the parser writes, and not the tree in memory.** NIF is what #918
names as the input, and what live text and a page already give. The parser rebuilds the tree from
it through `readModule` and `toTree`. Cost: a caller in Nim writes the tree and reads it back.
A plain lojban text in place of NIF raises `ValueError`. Verified by `suites/test_laws.nim`.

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

**A bare `ri` is seen through, and a longer one is not.** `ri goi ko'a` and `re ri` hold words of
their own, so a later `ri` gives those words. Cost: a reader takes one more step to the first sumti.

**The lists of a search grow with the text.** Article IV.6 asks for fixed storage where the domain
is small and closed, and a text is neither. The parser returns sequences for the same reason.

Verified by `suites/test_antecedents.nim`, which replicates each example of CLL 1.1 that holds a
`ri`. `suites/test_laws.nim` compares the search with a slow statement of 7.6.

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
  leave the text unread, and it had none for `mi cusku zo klma`. It took a median of 23 ms, where
  this one takes 69 ms.
- Evidence for one word: each sentence of the corpora where the grammar alone fails has such a
  repair. Verified by `suites/test_repairs.nim`, over the examples of CLL and the samples of Tatoeba
  and Wikipedia.
- Cost: a sentence with two faults has an empty list. In the corpora, 16 of 109 faults have none.
  Each of those holds two or more words that no stage reads.
- Cost: a loss that leaves a sentence that reads is no fault, so no repair shows it. Of 905
  sentences that lost one word, 585 still read, by the evidence on #918.
- Cost: no repair touches a word that `si`, `sa` or `su` erases, or one of those three. A misspelled
  word can read so, as `vasi` reads as `va si`, and then the list holds no repair at that word.

**No repair adds `si`, `sa`, `su` or `fa'o`.** Each one takes words out of the text, and so hides an
error instead of repairing it.

**A quotation of `zoi` that nothing closes has no repair.** `zoi` names the word that closes it, so
a class says too little there. A quotation of `lo'u` has one, since `le'u` alone closes it.

**The search stops one word past the word where the grammar stops.** The parser reads from left to
right, and stops at the first word that no reading takes. A change past that word leaves it in its
place, so the sentence still fails there. `bu` and `zei` join the word before them, and so reach
back one word. Where some word has no reading, the search tries each place. Verified by
`suites/test_repairs.nim`, against a search that tries each place.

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

**A repair names a class of word, and `mend` takes the word from its caller.** The grammar sees the
class alone, and the choice of the word needs the meaning. Rejected: a default word for each class,
since nothing in the text supports it. Cost: `mend` does not check the class of the word, so the
caller reads the result again.

**A sign is one place.** The parser reads `$5` as several words, and most of them hold no byte of
the text. So a repair takes the sign out whole, or adds a word before it.

## The pick of a model

**A large model of a service picks first, and a local model can replace it.** The Architect ruled so
on #918D2. `question`, `SCHEMA` and `pick` of `picks.nim` name no model and call none, and
`service.nim` alone knows the service. So a local model replaces one file, and gets the same
question and the same check.

**The question holds the broken sentence, the sentence on each side of it, and the repairs.** So a
short question goes out, and no other part of the text leaves the machine. Cost: the model cannot
see a subject that only an earlier sentence names. No run compared more sentences than these.

**The answer is the number of a repair and the new word, as JSON of a fixed schema.** `pick` takes
it only where the word has a class of that repair, and the parser then reads that sentence in its
place. So a text that gives orders to the model gets at most one repair of the list. Verified by
`suites/test_picks.nim`. Two forms were rejected, on trials by hand on 2026-12-22:

- The whole repaired sentence. The model gave back one half of a sentence that the parser reads as
  one, and it changed the spaces inside a quotation. So the check refused answers that were right.
- The number and the word as plain text. The model added its reasons, so the check took 45 of 112
  answers, in a run stopped before its end. With the schema, it took 151 of 160.

**The caller names each model, and the code holds no name.** The names change with each release of
the service. Cost: a caller must know a name before the first question.

**The caller can name other models, which take over where the first one refuses.** A classifier of
the service reads harmless questions on lojban as work on ciphers, and refuses them as
`cryptanalysis`. At medium effort, the large model refused 48 of 160 questions, and the middle one
22. With other models of the same size named, each of those questions got an answer.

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

**The effort is `low`, by a rule set before the runs.** The rule takes the lowest effort whose rate
of right words is within 3 points of medium effort. A higher one needs a gain of 5 points, and
Figures gives the rates. Cost: at `low`, the right class comes 3 points less often than at medium
effort, which is within the noise of 160 sentences. `-d:rickuhi.effort` sets another level.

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

**A suite names each example of CLL that holds a `ri`, and fails when the book holds another.**
Verified by `suites/test_antecedents.nim`.

**`suites/test_repairs.nim` takes the parser as the reference, and reads the text of each repair.**
Over the corpora, each repair makes the whole text read, where the text has one fault. On damaged
sentences, the list equals that of a search that tries each class at each place. Its words come from
the list of cmavo of the parser, and those of the search from the names of the selma'o.

- Cost: no damaged sentence holds `.i` or `ni'o`, since a change in one sentence can repair another
  one. Examples hold those cases.

**No suite asks a model, so none needs a key or the internet.** `suites/test_picks.nim` gives each
answer itself. Over the short texts of the corpora, each repair of the list reads back from its
number and a word of its class.

`suites/test_service.nim` runs `curl` against a server on the same
machine, and compares the headers and the body that arrive. No test holds the limit of time. Cost:
no suite sees a change of the service. The example of `README.md` got an answer from the service,
verified by hand on 2026-12-22.

## Toolchain

**The compiler is pinned at `nim == 2.4.4`**, the pin of `curator/audit`. The parser pins 2.4.0
for its own suites. Its library builds here on 2.4.4, verified by each suite of this project.

## Figures

The search for a `ri` is unmeasured. It walks the tree once, and the parser that writes the tree
does more work for each word. That is expected, and no figure stands behind it.

The search for repairs takes a median of 69 ms, over the 105 texts of the corpora with one fault.
The longest takes 2.8 s, and nine of ten take at most 0.5 s. That is the time of the processor for
`faults` alone, in a release build, and the second of two rounds. The machine was a cloud container
with a Xeon at 2.1 GHz, on 2026-12-22.

The time grows faster than the sentence. `mi klama`, then `le zarci` repeated, then `le do`, takes
0.4 s at 14 words, 1.2 s at 24 and 4.0 s at 44. For each change, the parser reads the start of the
sentence again. So a reader that keeps that start is expected to save most of the time, and nothing
measured it. The saving matters once live text is repaired.

**The large model gives back the word of the writer in 57% of damaged sentences, at low effort.**
The same class of word comes back in 72%. The rows are 160 damaged sentences, 40 of each kind: a
word lost, a word added, a word replaced, and a word misspelled.

| Model  | Effort | Class | Word | Median  | Nine of ten | Price of 1,000 |
|--------|--------|-------|------|---------|-------------|----------------|
| Large  | low    | 72%   | 57%  | 4.2 s   | 9.1 s       | $12.10         |
| Large  | medium | 76%   | 58%  | 5.0 s   | 11.1 s      | $14.50         |
| Large  | high   | 74%   | 61%  | 5.5 s   | 15.8 s      | $17.90         |
| Middle | medium | 70%   | 51%  | 4.4 s   | 11.1 s      | $8.40          |
| Small  | medium | 48%   | 32%  | 8.5 s   | 15.7 s      | $1.10          |

- Method: a script changed one word of a sentence of the records of the parser at random, and kept
  the sentence on each side. Each sentence had 4 to 12 words, with a quotation counted as one. The
  script kept only a change that the parser marks as wrong and that has a repair.
- It then asked with `question` and scored with `pick`, on 2026-12-22, ten questions at a time. A
  row counts an answer that `pick` refused as wrong. Two questions at high effort got no answer in
  120 s, so that row holds the other 158. The script is not kept.
- The noise of one rate is about 4 points, as one standard error of 160 sentences. On the same
  sentences, the three efforts of the large model do not differ beyond chance.
- At medium effort, the large model alone is right on 16 sentences, and the middle one alone on 5
  (sign test, p = 0.03). At `low`, the effort that ships, the counts are 15 and 6 (p = 0.08). Chance
  can explain those.
- Each row counts the answer of whichever model gave it. Another model of the same size answered 48
  to 50 questions of each large row, and 22 of the middle one.
- The list holds the word of the writer for 135 of the 160 sentences. On those, the large model at
  low effort finds the class in 86% and the word in 67%. Of the other 25, 19 changed a word that
  opens or closes a quotation of `la'o` or `zoi`. Five more hold a misspelling that reads as several
  short words, as `line` for `lidne`.
- At low effort, the right word comes for 38 of 40 added words and 25 of 40 misspelled ones. It
  comes for 15 of 40 lost words and 13 of 40 replaced ones.
- Limits: a model wrote each sentence, and chance made each fault. So the rates say little about the
  faults of people. A fault with no repair is not in the rows, so the rate over each fault is lower.
  The records also quote many names with `la'o`, more than most text is expected to. A lost word can
  also have two answers that fit, and the score takes one.
- The price follows the tokens of each reply and the price list of the service on that date.

## Open questions

- How often does the pick match what a person meant? No text with faults of people stands in the
  repository, and such a text would answer it.
- Can a local model replace the one of the service (#918D2)? The table above is the bar for it.
- Should the search also repair a quotation of `zoi` or `la'o`, and put one word in place of several
  short ones? Either one would shorten the list of sentences that no pick can repair.
- Does `ri` keep `ce'u`, `ma`, `zo'e` and `zu'i`? What a ri counts gives the evidence on each side.
- Does a `ri` after a quotation of `lo'u` repeat the quotation, as 7.6 has it, or the sumti before
  it, as 19.9 has it? The Architect can overturn the choice of 7.6.
- Does one `ni'o` cancel in text from speech? Section 19.3 says so. The answer matters once
  `tsicrepu` gives text from speech (#919), and the search would then need to know which it reads.
