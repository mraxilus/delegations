# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-24 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 7bc97f1c2470714c |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a contributor project, from the brief on
[#1729](https://github.com/mraxilus/delegations/issues/1729). It is the home of the Lojban editor,
which still stands in `contributor/bangu/ricysoho`. The parser there builds the tree of each
sentence, and the editor shows it.

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan. The text read is
sections 4.3, 4.6 and 4.12 of the first edition, at `lojban.github.io/cll`, on 2026-12-24.

## The name

**`NAME` is joined from three rafsi, and no whole spelling of it stands in the code.** A rafsi is a
short form of a word. The module lists the rafsi of each word of `tricu tarmi gasnu`, and the suite
derives each short form that CLL 4.6 allows that word. So a rafsi that the book cannot give fails.
Verified by `test_rictaigau.nim`.

- The suite also compares the name with the folder and with the nimble file. A move of the project
  that forgets the module then fails.
- Rejected: one literal, which no rule holds. Cost: a search for the whole name misses its
  declaration.
- The suite does not hold that CLL gives `tai` to `tarmi`, and not to another word. The rafsi list
  of `ricysoho` holds that, and this project requires no package yet.
- The Architect chose this form over `rictamgau` (#1605D3). By the score of CLL 4.12, it is the
  lower of the two, 8,785 against 8,816. The score of `lujvo.nim` of `ricysoho` gave both figures
  on 2026-12-24, on Nim 2.4.4, and split the name in one way. No test here repeats them.

## Compiler

**The pin is Nim 2.4.4, as `rickuhi`, `rictadni` and `tsicrepu` have it.** The suite passes on it.
`ricysoho` pins 2.4.0. Whether the editor passes its suites on 2.4.4 is unverified here.

## Open questions

None. [#1643](https://github.com/mraxilus/delegations/issues/1643) holds the choice of the project
that keeps each file that the parser and the editor both need.
