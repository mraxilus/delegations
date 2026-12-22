# tsicrepu

The name `tsicrepu` is a lujvo of the tanru `tsiju crepu`, seed and harvest. It means a person
who gathers seeds. Each project of `bangu` takes the name of a role that tends trees, as [the
README of the domain](../README.md) says. This project is the seed collector: it gathers the
sounds of speech, and `ricyso'o` grows the tree of each sentence from them.

It writes lojban speech as text by its sounds. The text holds what the speaker said, and no word
that the project guessed. The parser then finds the words. Where the project hears a sound
wrongly, the parser marks the text that does not read.

## What works now

**The project does not hear audio yet.** The Architect rules first on how it recognises a sound,
and `PROVENANCE.md` gives each question under Open questions. The part that writes the text
works. It takes each sound as heard, and gives the letters that follow:

```text
$ nim r --hints:off --path:src --eval:'import tsicrepu
var writer = Writer()
for (sound, is_stressed) in [(Sound.M, false), (Sound.I, false), (Sound.K, false),
    (Sound.L, false), (Sound.A, true), (Sound.M, false), (Sound.A, false)]:
  stdout.write writer.write(Heard(sound: sound, is_stressed: is_stressed))
echo writer.finish'
miklAma.
```

The parser reads `miklAma.` as the two words `mi klama`.

- Each sound takes the letter that CLL 3.2 gives it.
- A pause is a period (CLL 3.3).
- A comma parts two vowels that touch and stand in two syllables (CLL 3.3).
- A stressed vowel is a capital (CLL 3.9).
- No space stands between words, because a speaker makes none.

## Authority

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, first edition,
1997. This project replicates the letters, the marks and the stress of chapter 3. The suites
carry the name of the chapter, and each assertion cites its section or its example.

## Build and test

```sh
nim r koch check                                  # from repository root: every check
nim r koch test contributor/bangu/tsicrepu        # this project alone
```

The build needs the compiler that `tsicrepu.nimble` pins. The library imports the standard
library alone. The suites also need the Nim package `ricysoho`, at the commit that `atlas.lock`
pins, and `nim r koch test` restores it before it runs them.

## Pages

None.

## Status

The library writes the text of any sounds that it gets, whole or one sound at a time. The suites
hold that the parser reads that text back as the words that were said. Nothing reads audio, and
no figure of accuracy exists. Unreviewed by a human.
