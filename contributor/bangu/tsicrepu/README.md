# tsicrepu

The name `tsicrepu` is a lujvo of the tanru `tsiju crepu`, seed and harvest. It means a person who
gathers seeds. Each project of `bangu` takes the name of a role that tends trees, as [the README
of the domain](../README.md) says. This project is the seed collector: it gathers the sounds of
speech, and `ricyso'o` grows the tree of each sentence from them.

It writes lojban speech as syllables, one at a time, with a capital for stress. It records only
what it hears clearly. A sound that nobody can make out becomes a missing syllable, with the
chance of each likely reason, such as noise or a quiet voice. It never guesses the sound. The
parser and the arborist `ricku'i` fill the gaps.

## What works now

**The project does not hear audio yet.** The Architect rules first on how it recognises a sound,
and `PROVENANCE.md` gives each question under Open questions. The part that writes the syllables
works. It takes each sound as heard, and gives each syllable once it settles:

```text
$ nim r --hints:off --path:src --eval:'import tsicrepu
var
  collector = Collector()
  time = 0
  chances: Chances
chances[Reason.Noise] = 65
chances[Reason.Quiet] = 35
proc span(heard: Heard): Heard =
  result = heard
  result.time_start = Moment(time)
  time += 90
  result.time_finish = Moment(time)
stdout.write HEADER
for (sound, is_stressed) in [(Sound.M, false), (Sound.I, false), (Sound.K, false),
    (Sound.L, false), (Sound.A, true), (Sound.M, false), (Sound.A, false), (Sound.L, false)]:
  for leaf in collector.gather(
      span(Heard(is_clear: true, sound: sound, is_stressed: is_stressed))):
    stdout.write leaf.toNif
for leaf in collector.gather(span(Heard(is_clear: false, chances: chances))):
  stdout.write leaf.toNif
for leaf in collector.finish: stdout.write leaf.toNif'
(.nif27)
(.lang "cll-21.1")
(slaka 0 2 "mi" 0 180)
(slaka 3 6 "KLA" 180 450)
(slaka 7 9 "ma" 450 630)
(claxu 10 12 "l?" 630 810 (Noise 65) (Quiet 35))
(denpa 12 13 "." 810 810)
```

- `slaka` is a syllable. Its first two numbers are the bytes of its letters in the text, and the
  last two are milliseconds of the audio.
- `claxu` is a missing syllable. It keeps the letters that were clear, `?` for the sound that was
  not, and the chance of each reason in percent.
- `denpa` is a pause.
- A capital syllable is stressed. In a name of NIF, `h` stands for `'`.

The same syllables also give the text `mi,KLA,ma,l?.`, which the parser reads. A comma parts two
syllables, and a period is a pause.

## Authority

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, first edition, 1997.
This project replicates the letters, the syllables, the marks and the stress of chapter 3. The
suites carry the name of the chapter, and each assertion cites its section or its example.

## Build and test

```sh
nim r koch check                                  # from repository root: every check
nim r koch test contributor/bangu/tsicrepu        # this project alone
```

The build needs the compiler that `tsicrepu.nimble` pins, and the Nim package `ricysoho` at the
commit that `atlas.lock` pins. `nim r koch fetch-deps contributor/bangu/tsicrepu` restores it, and
`nim r koch test` does so before it runs the suites.

## Pages

None.

## Status

The library gathers any sounds that it gets into syllables, missing syllables and pauses. It
writes them in the NIF of the parser, whole or one at a time, and as text. The suites hold that
the parser reads that text back as the words that were said. The parser does not read the
syllables themselves yet, which #1577 asks for. Nothing here reads audio. Unreviewed by a human.
