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

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, first edition, 1997,
from the Logical Language Group. The text used is the edition at `lojban.github.io/cll`, chapter
3, read on 2026-12-22. The project writes the name of the language in lowercase, as `rictadni`
does, since a capital marks stress in lojban (CLL 3.9).

## Sounds

**Each sound is one member of `Sound`, and its string is its spelling.** CLL 3.1 gives each letter
one sound, so the spelling of a sound is a fact of the enum, and nothing else holds it. The
members are the pause, the apostrophe, six vowels, sixteen diphthongs and seventeen consonants.
Verified by `suites/test_sounds.nim`, against the alphabet of 3.1 and the table of 3.4.

**A diphthong is one sound, and not two vowels.** It is one syllable (CLL 3.4), so the difference
between `ai` and `a,i` is in what the speaker said. Rejected: two vowels with a flag for a glide,
which lets a caller build a glide after a consonant. The cost falls on the part that will hear,
because it must tell one syllable from two.

**A syllabic consonant is the plain consonant.** CLL 3.4 calls it a variant, and the word stays
the same however a person says it. So the text loses the difference, and the parser never reads
it.

## Leaves

**This project records what it hears clearly, and nothing else.** The Architect ruled so on #919.
A sound that nobody can make out stays unclear, and the other projects of `bangu` fill it. So a
leaf holds no word, no guess and no second candidate for a sound. A sound heard wrongly stays
wrong, and the parser marks it where it stands.

**A leaf is a syllable, a missing syllable or a pause.** The tree of text and the tree of
syllables are one tree, as the Architect ruled, and these are its leaves. Each one holds its
letters, its bytes in the text and its time in the audio. Bytes and time have different types, so
no code takes one for the other.

**A missing syllable holds the chance of each likely reason, 100 percent in all.** The Architect
asked for the chances, and not for one reason. `Reason` names five
causes. They are a sound between two sounds of lojban, audio that lost a part, a sound that lojban
lacks, noise, and a quiet voice. No
part gives these chances yet, so the list is a proposal of this project. A chance is a whole
percent, because the reader of NIF in the parser reads integers alone.

**An unclear sound counts as a vowel, so it makes a syllable.** Nobody knows which part of a
syllable the sound was. One rule then serves each case, and the clear consonants around it stay in
its letters. The cost is one syllable too many where the unclear sound was a consonant. Rejected:
a mark inside a clear syllable, which would claim to know the syllable that it broke.

**A leaf settles when the next vowel or pause comes, and never changes after it.** The consonants
after a vowel can close its syllable, so the edge waits for them. The cost is that each syllable
comes one syllable late. Verified by `suites/test_leaves.nim`.

**The edges of syllables follow CLL 3.9.** One consonant opens the next syllable. A pair opens it
whole where it can open a word, and is divided otherwise. A triple is divided after its first
consonant.

For a longer cluster, which only names hold, CLL gives no rule. The next syllable then
takes the longest tail whose every pair can open a word, which gives `ARM,strong` as Example 9.7
does. CLL calls these edges convention, and the parser reads each choice alike.

**A stressed syllable is a capital whole**, as CLL 3.1 finds easiest to read. Each stress takes
its capital, though 3.1 keeps the capital for irregular stress, because only a word makes stress
regular. The parser needs each one. It reads `mi,KLA,ma,le,ZAR,ci.` as `mi klama le zarci`, and
the same text without capitals as one borrowed word. So an error of stress costs whole words.
Verified by `suites/test_parser.nim`.

**The stress of an unclear sound is lost.** No field holds it. A speaker can stress a sound that a
listener does not make out, so this loses what a hearing part could give.

**A run of pauses is one leaf, and speech ends in one.** CLL 3.3 gives the period no length, and
the silence after the last sound is a pause too. The cost is that the leaf holds the time of the
first pause of the run alone.

## NIF

**The leaves extend the NIF of the parser, under its own header.** The Architect ruled that the
form should probably be the one of the parser. The parser owns it, so #1577 proposes the
extension, and the shape here can still change. Rejected: a form of this project that converts,
which would make two trees of one speech.

**The tags are gismu: `slaka`, `claxu` and `denpa`.** The parser names so each node that CLL gives
no name. In the gismu list, `slaka` is a syllable, `claxu` lacks something, and `denpa` pauses.
The first three children are the bytes and the letters, as each word of the parser has them. `h`
stands for `'`, as in those words.

**The reader of the parser reads each leaf back whole.** That reader follows the specification of
NIF, and never asks the writer here. Verified by `suites/test_nif.nim`, on seeded random speech.

**The parser of today reads the text, and not the leaves.** `toText` gives the text, and each leaf
stands in it at its own bytes. A comma parts two syllables, but none stands before an apostrophe,
because the parser refuses that and CLL 3.9 calls the apostrophe a break itself.

**A `?` stands for an unclear sound in the text.** The parser then leaves each word between two
pauses unread. Rejected: a period in place of the `?`. It would claim a pause, and the parser
would then read the end of `zar?ci` as the word `ci`. Verified by `suites/test_parser.nim`.

## Reading through ricysoho

**The library takes two things from the package `ricysoho`: the header of NIF, and the test of a
pair that can open a word.** Both are rules that the parser holds already (II.9). The cost is that
a build of this library compiles the parser.

- Origin: this repository on GitHub, `https://github.com/mraxilus/delegations`, in the folder
  `contributor/bangu/ricysoho`. The commit is `0133523efda7cca2d2849a35797dde1eb0ca1d26`, version
  0.1.0, under Prosperity 3.0.0, the licence of this repository.
- `suites/test_parser.nim` also imports the two word lists of that package, which the Logical
  Language Group placed in the public domain. It copies no entry of them.

## Tests

**`suites/speaker.nim` reads text as sounds, and it is written apart from the collector.** It
pairs vowels by CLL 3.5, and never asks the collector. So a text that reads back as its sounds
shows that two readings of CLL agree. Both come from one author, so a wrong reading that both
share stays unseen. The examples of CLL in `suites/test_leaves.nim` hold against that.

**The laws cover each run of three sounds, stressed, unstressed or unclear, and seeded random
speech.** The random speech holds longer clusters and runs of pauses, which three sounds do not
reach.

**The speech of `suites/test_parser.nim` pauses only where CLL 4.9 asks for it.** It speaks each
gismu of the list of the parser, and each single cmavo but the few that change how the words
around them read. It speaks no lujvo, no borrowed word and no name yet.

## Toolchain

**The compiler is pinned exactly, at the version this project was verified on**: `requires "nim ==
2.4.4"` in `tsicrepu.nimble`. The parser pins 2.4.0, and the suites build it on 2.4.4 here.

## Figures

Unmeasured. Nothing here is on a hot path yet: speech gives about ten sounds each second. A leaf
is a string and a few numbers, and nobody counted its allocations.

## Open questions

The Architect rules on the first three on #919, where each one stands with its evidence.

- How does the program recognise a sound? A published model, a recogniser that this project
  trains, and an LLM that hears audio are the candidates. No model that was read gives stress, so
  stress needs a part of its own.
- Which recordings test it?
- Which audio formats does it read?
- How does it find the chance of each reason? One way is to spoil clean speech in known ways, with
  noise or a lower volume, then count how often each cause gives each pattern. Nobody tried it.
