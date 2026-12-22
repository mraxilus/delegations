# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-22 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 61bf04b4e69ecd8f |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a contributor project, from the brief of the Architect on #919. A program turns speech
into the letters of lojban, and the parser `ricyso'o` reads them. The arborist `ricku'i` then
repairs the tree toward what the speaker meant.

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, first edition,
1997, from the Logical Language Group. The text used is the edition at `lojban.github.io/cll`,
chapter 3, read on 2026-12-22. The project writes the name of the language in lowercase, as
`rictadni` does, since a capital marks stress in lojban (CLL 3.9).

## Sounds

**Each sound is one member of `Sound`, and its string is its spelling.** CLL 3.1 gives each
letter one sound, so the spelling of a sound is a fact of the enum, and nothing else holds it.
The members are the pause, the apostrophe, six vowels, sixteen diphthongs and seventeen
consonants. Verified by `suites/test_sounds.nim`, against the alphabet of 3.1 and the table of
3.4.

**A diphthong is one sound, and not two vowels.** It is one syllable (CLL 3.4), so the
difference between `ai` and `a,i` is in what the speaker said. Rejected: two vowels with a flag
for a glide, which lets a caller build a glide after a consonant. The cost falls on the part
that will hear, because it must tell one syllable from two.

**A syllabic consonant is the plain consonant.** CLL 3.4 calls it a variant, and the word stays
the same however a person says it. So the text loses the difference, and the parser never reads
it.

## Text

**The text follows the sounds alone.** It holds no word, no space and no correction. A wrong
sound stays wrong, so that the parser marks it where it stands. The brief asks for that split:
the project hears, the parser marks and the arborist repairs. The cost is a text that a person
reads with effort.

**The text only grows.** `write` gives the letters that follow the letters given before, and
never takes one back. So the live reader of the parser takes each piece as it comes. The cost is
that a sound which can still change waits in the part that hears. Verified by
`suites/test_text.nim`, and by `suites/test_parser.nim` through `initReaderLive`, one piece for
each sound.

**A run of pauses is one period, and speech ends in one.** CLL 3.3 gives the period no length.
The silence after the last sound is a pause too, and a name that ends the speech needs it (CLL
4.9).

**A comma stands between two vowels that touch, and nowhere else.** CLL 3.5 pairs vowels from
the left, so `meiin` reads as `mei,in`. The writer still puts the comma there, because one rule
for each pair is easier to trust than a rule with an exception. CLL 3.3 says that no two words
differ by a comma alone, so the comma costs nothing.

**Stress is a capital on the vowel or the diphthong alone.** CLL 3.9 puts the stress on the
vowel sound itself, and 3.1 asks for no more than the vowel. Rejected: a capital on the whole
syllable, which 3.1 calls easier to read. CLL 3.9 says that the edges of a syllable are
convention, so the text would claim an edge that nobody heard.

**Each stress takes its capital, and not only an irregular one.** CLL 3.1 keeps the capital for
irregular stress, but only a word makes stress regular, and this text knows no word. The parser
needs each capital: it splits a run between two pauses by them. It reads `miklAmalezArci` as `mi
klama le zarci`, and `miklamalezarci` as one borrowed word. So an error of stress costs whole
words, where an error of one sound costs one. Verified by `suites/test_parser.nim`.

**A stress on a sound that is no nucleus shows nothing.** CLL 3.9 gives stress to syllables, and
a consonant is none. A stressed `y` keeps its capital, though CLL 3.9 forbids it, because the
speaker said it so. The parser then refuses that word.

**`sound` of `Heard` has a default, the pause.** Nim 2.4.4 refuses to join two sequences of a
type that has a field with `{.requiresInit.}`. The cost is that a caller who forgets the field
writes a pause, and no compiler says so.

## Reading through ricysoho

**The suites read each text through the package `ricysoho`, at one commit of `main` that
`atlas.lock` pins.** The library never imports it, so a user of the library builds no parser.
The suites need the parser, because the brief asks for text that it reads. A copy of its rules
here would prove only that the copy agrees with itself.

- Origin: this repository on GitHub, `https://github.com/mraxilus/delegations`, in the folder
  `contributor/bangu/ricysoho`. The commit is `0133523efda7cca2d2849a35797dde1eb0ca1d26`,
  version 0.1.0, under Prosperity 3.0.0, the licence of this repository.
- `suites/test_parser.nim` also imports the two word lists of that package, which the Logical
  Language Group placed in the public domain. It copies no entry of them.

## Tests

**`suites/speaker.nim` speaks text as sounds, and it is written apart from the writer.** It
pairs vowels by CLL 3.5, and never asks the writer. So a text that reads back as its sounds
shows that two readings of CLL agree. Both come from one author, so a wrong reading of CLL that
both share stays unseen. The examples of CLL in `suites/test_text.nim` hold against that.

**The laws cover each run of three sounds, stressed or not, and seeded random speech.** Three
sounds hold each case that the writer tells apart, since it keeps one sound between two calls.

**The speech of `suites/test_parser.nim` pauses only where CLL 4.9 asks for it.** It speaks each
gismu of the list of the parser, and each single cmavo but the few that change how the words
around them read. It speaks no lujvo, no borrowed word and no name yet.

## Toolchain

**The compiler is pinned exactly, at the version this project was verified on**: `requires "nim
== 2.4.4"` in `tsicrepu.nimble`. The parser pins 2.4.0, and the suites build it on 2.4.4 here.

## Figures

Unmeasured. Nothing here is on a hot path yet: speech gives about ten sounds each second.

## Open questions

The Architect rules on each of these on #919, where each one stands with its evidence.

- How does the program recognise a sound: with a published model, or with a recogniser that this
  project trains itself? No model that was read gives stress, so stress needs a part of its own
  in each case.
- Which audio formats does it read?
- Does it give other likely sounds beside its best ones, and in which form?
- Which recordings test it?
