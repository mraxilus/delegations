# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-22 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 61bf04b4e69ecd8f |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a contributor project, from the brief of the Architect on #918. The parser `ricyso'o`
checks grammar alone, and marks each error of a text in its tree. This project judges the meaning
that the grammar cannot see. It also lists the repairs of each sentence that the parser marks. The
choice between those repairs is not started.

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

**Code finds each smallest repair, and a large language model (LLM) then picks one.** The Architect
ruled so on #918D1, for the time being, so a later ruling can change it. `repairs.nim` holds the
first half alone, and keeps the whole list. So a tree that holds several repairs with their chances
can follow from the same list.

Rejected: a fixed rule that picks. A probe damaged sentences at random, and asked two rules for the
original. The first rule keeps each word. It was right on 60% of the lost words, and on none of the
extra or wrong ones. The second takes the likeliest change, and was right on 3% of the lost words
and on 76% of the extra ones. #918 gives the method and the figures.

**A repair is a change of one word, and the parser decides whether the sentence then reads.** The
search tries each class of word at each place, and asks `readGrammar` each time. So it holds no rule
of grammar that could disagree with the parser.

- Evidence for one word: each sentence of the corpora where the grammar alone fails has such a
  repair. Verified by `suites/test_repairs.nim`, over the examples of CLL and the samples of Tatoeba
  and Wikipedia.
- Cost: a sentence with two faults has an empty list. In the corpora, those hold two or more words
  that no stage reads. Most are examples of CLL with a note, a label or a bracket inside.
- Cost: a loss that leaves a sentence that reads is no fault, so no repair shows it. Of 905
  sentences that lost one word, 585 still read, by the evidence on #918.

**The search stops at the word where the grammar stops.** The parser reads from left to right, and
stops at the first word that no reading takes. A change past that word leaves it in its place, so
the sentence still fails there. Verified by `suites/test_repairs.nim`, against a search that tries
each place.

**The unit of repair is the sentence, as the parser cuts it.** The parser cuts a text at `.i` and at
`ni'o`, and marks each broken part alone. So the time of a search follows the length of the
sentence, and not that of the text.

- Cost: an extra `.i` inside a sentence breaks the part before it, and the repair that takes the
  `.i` out stands in the next part. The list then lacks it.
- Some texts read part by part and not as a whole, as `mi klama ni'o`. The search then joins the
  parts before the stop until they fail together. It gives the first such fault alone.
- A text can also read as a whole where a part does not. The search then takes the whole.

**A repair names a class of word, and `mend` takes the word from its caller.** The grammar sees the
class alone, and the choice of the word needs the meaning. Rejected: a default word for each class,
since nothing in the text supports it. Cost: `mend` does not check the class of the word, so the
caller reads the result again.

**A word that a sign writes has no repair.** The parser reads `$5` as several words, and most of
them hold no byte of the text. So no change of the text reaches one of them alone.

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

**`suites/test_repairs.nim` takes the parser as the reference.** Each repair of each fault of the
corpora makes its sentence read again, as text. On damaged sentences, the list equals that of a
search that tries each place, and holds the original. Random damage adds no `.i` or `ni'o`, for the
cost that Repairs of one word gives. It adds no indicator either, since that joins the word before
it, and so changes no class.

## Toolchain

**The compiler is pinned at `nim == 2.4.4`**, the pin of `curator/audit`. The parser pins 2.4.0
for its own suites. Its library builds here on 2.4.4, verified by each suite of this project.

## Figures

The search for a `ri` is unmeasured. It walks the tree once, and the parser that writes the tree
does more work for each word. That is expected, and no figure stands behind it.

The search for repairs takes a median of 28 ms, over the 84 texts of the corpora with one fault. The
longest takes 790 ms, for a sentence of 24 words. That is the time of the processor for `faults`
alone, in a release build, and the second of two rounds. The machine was a cloud container with a
Xeon at 2.1 GHz, on 2026-12-22.

## Open questions

- Which LLM picks a repair, and where does it run? A decision of the Architect on #918 will say.
- Does `ri` keep `ce'u`, `ma`, `zo'e` and `zu'i`? What a ri counts gives the evidence on each side.
- Does a `ri` after a quotation of `lo'u` repeat the quotation, as 7.6 has it, or the sumti before
  it, as 19.9 has it? The Architect can overturn the choice of 7.6.
- Does one `ni'o` cancel in text from speech? Section 19.3 says so. The answer matters once
  `tsicrepu` gives text from speech (#919), and the search would then need to know which it reads.
