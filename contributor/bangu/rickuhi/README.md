# rickuhi

The name `rickuhi` is the lujvo `ricku'i` of the tanru `tricu kurji`, tree and one who takes care.
It means an arborist, a person who takes care of trees. A path writes the apostrophe as `h`. Each
project of `bangu` takes the name of a role that tends trees, as
[the README of the domain](../README.md) says. The project `ricyso'o` builds the tree of each
sentence, and this project takes care of that tree.

The parser reads a text by the rules of the grammar alone. This project judges what the grammar
cannot see. Its first case is the word `ri`, which repeats an earlier sumti, that is, an earlier
argument of a sentence. The project finds which one.

The project also repairs what the parser marks as wrong
([#918](https://github.com/mraxilus/delegations/issues/918)). Today it lists the repairs of each
wrong sentence, and does not choose between them yet.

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
- `da'o`, or two `ni'o` in a row, cancel each sumti before them (7.13, 19.3). A `no'i` takes back
  what `ni'o` cancelled (19.3). `su` erases each sumti before it (19.13).

The answer is what `ri` repeats by those rules, and not what the writer meant. A writer can compare
the two, and write the sumti in full where they differ.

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
- The parser reads the text again with each repair, beside the sentences around it. The list holds a
  repair only where the sentence then reads. A sentence that needs changes of two words has none.
- The list holds each such change inside the sentence, and of the `.i` or `ni'o` after it. It
  prefers none of them. It lacks a change by `si`, `sa`, `su` or `fa'o`, which hides an error. It
  also lacks the end of a quotation of `zoi`, since only the text names that word.
- An error of the whole text can stay hidden while another sentence has one. So call `faults` again
  on the text after each repair.

A large language model will choose one repair by the text around it, as the Architect ruled on #918.
That part is not started.

## Authority

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan. This project follows
version 1.1 of 2016-08-26, as `ricyso'o` does. The suites carry the names of its chapters, and each
assertion on CLL cites its section or example. They hold each example of the book that has a `ri`.
One of them, Example 19.47, goes against section 7.6, and this project follows the section. The
header of `src/rickuhi/antecedents.nim` lists each point that the book leaves open.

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

The search for the sumti that each `ri` repeats works, on a text that breaks a rule too. The search
for repairs of one word works, and nothing chooses between them yet. Nothing here has been read line
by line by a human.
