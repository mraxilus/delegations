# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-24 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef4888a80d5281a4 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a contributor project, from the brief on
[#1729](https://github.com/mraxilus/delegations/issues/1729). It is to be the home of the Lojban
editor, which stands in `contributor/bangu/ricysoho`. The parser there builds the tree of each
sentence, and the editor shows it.

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, version 1.1 of
2016-08-26, from the Logical Language Group. The text read is sections 3.6, 3.7, 4.3, 4.6, 4.11 and
4.12 of the page `cll_v1.1_xhtml-no-chunks` at `lojban.org/publications/cll/`, on 2026-12-24.

## The name

**`NAME` is joined from three rafsi, and no literal in the code holds it whole.** A rafsi is a short
form of a word. The module lists the rafsi of each word of `tricu tarmi gasnu`, and the suite
derives each short form that CLL 4.6 allows that word. So a rafsi that the book cannot give fails.
Verified by `test_rictaigau.nim`.

- The suite also compares the name with the folder and with the nimble file. A move of the project
  that forgets the module then fails.
- Rejected: one literal, which no rule holds. Cost: a search for the whole name misses its
  declaration.
- The suite does not hold that `tai` belongs to `tarmi`. The gismu list of the Logical Language
  Group gives it, which `ricysoho` holds, and this project requires no package yet.
- No test here holds that the name needs no hyphen. The parser joins the three rafsi with none, by a
  run of `joinRafsi` of `ricysoho` on 2026-12-24.
- The Architect chose this form over `rictamgau` (#1605D3). By the score of CLL 4.12, it is the
  lower of the two, 8,785 against 8,816. The score of `lujvo.nim` of `ricysoho` gave both figures
  on 2026-12-24, on Nim 2.4.4, and split the name in one way. No test here repeats them.

## Compiler

**The pin is Nim 2.4.4, as `rickuhi`, `rictadni` and `tsicrepu` have it.** The suite passes on it.
`ricysoho` pins 2.4.0, so the editor must pass on a newer compiler here.

- Its six native suites pass on 2.4.4. They ran on a copy of `ricysoho` at `236c150`, with
  `-d:release`, on 2026-12-24. No test failed, and 3 of 102 skipped.
- Whether its page works on 2.4.4 is unverified here.

## Open questions

- Which project keeps each file that the parser and the editor both need? The proposal and its
  answer stand on [#1643](https://github.com/mraxilus/delegations/issues/1643).
