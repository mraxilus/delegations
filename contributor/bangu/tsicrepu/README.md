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

It hears one recorded WAV file. A speaker says `mi na jimpe`, "I do not understand":

```text
$ nim r tools/build.nim listen jimpe.wav
mi,na,??im,pei.
(.nif27)
(.lang "cll-21.1")
(slaka 0 2 "mi" 710 1070)
(slaka 3 5 "na" 1070 1530)
(claxu 6 10 "??im" 1530 1970 (Blend 91) (Foreign 9))
(slaka 11 14 "pei" 1970 2240)
(denpa 14 15 "." 2240 2240)
```

The `j` was not clear, and two marks stand for it. Two errors have no mark: the `i` at the end, and
the stress, which belongs on `jim` and is missing.

- `slaka` is a syllable. Its first two numbers are the bytes of its letters in the text, and the
  last two are milliseconds of the audio.
- `claxu` is a missing syllable. It keeps the letters that were clear, `?` for the sound that was
  not, and the chance of each reason in percent.
- `denpa` is a pause.
- A syllable in capitals is stressed. In a name of NIF, `h` stands for `'`.

The first line is the text of the same syllables, which goes to the error stream. The parser reads
that text. A comma parts two syllables, and a period is a pause.

A published model, ZIPA, gives the chance of each phonetic symbol. The code here turns those chances
into sounds of lojban by the rules of CLL, and finds the pauses and the stress. On 17 recordings of
two speakers, 98.2% of the sounds that it wrote were right. It marked 11.6% of the sounds that were
said. Stress is its weak part: it found 41 of 62 stressed syllables of long words. `PROVENANCE.md`
gives each figure.

## Authority

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, first edition, 1997.
This project replicates the sounds, the letters, the syllables and the stress of chapter 3. The
suites carry the name of the chapter, and each assertion cites its section or its example.

## Build and test

```sh
nim r koch check                                  # from repository root: every check
nim r koch test contributor/bangu/tsicrepu        # this project alone
nim r tools/build.nim listen <file.wav>           # from this folder: hear one recording
```

The verb `listen` needs the model and ONNX Runtime for Linux on x86-64. The store of the repository
does not serve them yet (#1581). Until it does, `TSICREPU_ASSETS` names a folder that holds the
three files that `tools/build.nim` lists. No suite needs them.

The build needs the compiler that `tsicrepu.nimble` pins, and the Nim package `ricysoho` at the
commit that `atlas.lock` pins. `nim r koch fetch-deps contributor/bangu/tsicrepu` restores it, and
`nim r koch test` does so before it runs the suites.

## Pages

None.

## Status

It hears one recorded WAV file, whole, and writes its syllables in the NIF of the parser. The parser
reads the text back as words where nothing is missing. It does not read the syllables themselves
yet, which #1577 asks for. Live speech, other audio formats and a model of this project come later.
Unreviewed by a human.
