# tsicrepu

The name `tsicrepu` is a lujvo of the tanru `tsiju crepu`, seed and harvest. It means a person who
gathers seeds. Each project of `bangu` takes the name of a role that tends trees, as [the README
of the domain](../README.md) says. This project is the seed collector: it gathers the sounds of
speech, and `ricyso'o` grows the tree of each sentence from them.

It writes lojban speech as syllables, one at a time, with a capital for stress. It marks each sound
that it did not hear clearly. Such a sound makes a missing syllable, with the chance of each likely
reason, such as noise or a quiet voice. Its likeliest sound stands between marks, as `¿e?`, so
nobody takes a guess for a clear sound. The parser and the arborist `ricku'i` fill the gaps.

## What works now

It hears one recorded file, in WAV or in another common format, such as MP3, Ogg, FLAC or M4A. A
speaker says `na go'i`, "No":

```text
$ nim r tools/build.nim listen nago.ogg
na,go,¿'?i.
(.nif27)
(.lang "cll-21.1")
(slaka 0 2 "na" 510 950 (basna 40))
(slaka 3 5 "go" 950 1270 (basna 8))
(claxu 6 11 "¿h?i" 1270 1620 (basna 30) (jbini 99) (fange 1))
(denpa 11 12 "." 1620 1620)
```

The `'` was not clear, so it stands between marks. Its guess is right here. No syllable was clearly
stressed, and short words need no stress.

- `slaka` is a syllable. Its first two numbers are the bytes of its letters in the text, and the
  last two are milliseconds of the audio.
- `claxu` is a missing syllable. It keeps the letters that were clear, and the chance of each reason
  in percent. Each sound from `¿` to `?` is a guess for one that was not clear, and a `?` alone has
  no guess. About half of the marks name what was said, and one in seven or nine stands for no
  sound.
- Each reason has a name in lojban. `jbini` is a sound between two sounds of lojban, and `fange` is
  one that lojban lacks. `savru` is noise, `smaji` is a quiet voice, and `cirko` is audio that lost
  part of the sound.
- `denpa` is a pause. Both of its times are the moment where it starts.
- `basna` is the chance in percent that the speaker stressed the syllable. The letters are capitals
  where it is 60 or more, as in `KLA,ma`. In a name of NIF, `h` stands for `'`.

The first line is the text of the same syllables, which goes to the error stream. A comma parts two
syllables, and a period is a pause. The parser reads that text, or the syllables themselves, and its
tree then holds each one with its times.

A model gives the chance of each phonetic symbol, and of stress. This project taught it lojban, from
the published model ZIPA. The code here turns those chances into sounds of lojban by the rules of
CLL, and finds the pauses.

On 17 recordings of two speakers, 98.2% of the sounds that it wrote were right. It marked 6.8% of
the sounds that were said. It found 58 of 65 stressed syllables of long words, and 2 of 71 others
came out as stressed. `PROVENANCE.md` gives each figure.

It hears live speech too. `live` alone listens to the microphone, and prints each syllable as soon
as nothing can change it. With a file, it plays that recording at its own pace, and hears it live:

```sh
nim r tools/build.nim live              # until Ctrl-C
nim r tools/build.nim live nago.ogg
```

After Ctrl-C, it prints each syllable that still waits. `nim r` may then report a failure, but no
syllable is lost.

A syllable comes about 0.9 s after it ends. Live speech gives more marks than a recording, because
the model hears less around each sound: 14.2% of the sounds, against 6.8%. Of the letters that it
writes, 98.3% are right. In a room where nobody speaks, it writes about 7 marks each minute.

### Test it with your own voice

`passage` prints a short story to read aloud: a title and 28 sentences, each with its number and its
meaning in English. The story holds each of the 423 pairs of sounds that a word of lojban can hold.

```sh
nim r tools/build.nim passage
```

Record it in any common format. Then `score` says how many sounds came out right, and names each
pair that failed. It keeps nothing of the recording once it ends.

It counts twice: for ZIPA, which never changes, and for the taught model, which `live` uses. The
code around the models can change. So keep each recording, and score the old one again beside the
new one to see how your reading changes.

All lojban projects share this story, and its words can change. A recording of other words then has
false slips and a wrong score. So compare two recordings only where both hold the same words.

```sh
nim r tools/build.nim score reading.ogg
```

`judge` hears the same recording, and names each sentence to read again, with the word, what was
heard, and the time. Record that sentence alone, and give the new file to `judge` too. A file can
also hold some sentences that follow each other.

Where you hear that a word went wrong, say it again at once and read on, as often as you like.
Where the word is short, as `lo`, start from the word before it. `judge` keeps the best of each word
that it finds twice, cuts the others, and says so. Give it a second file name to hear the reading
without them:

```sh
nim r tools/build.nim judge reading.ogg best.wav
```

It misses about three in ten of the short words that went wrong and that you say again alone. It
then names a slip there. A word that you say again only after the last sentence stays a slip too,
since it stands out of its place.

Where some words of a sentence went wrong, you need not read all of it again. Read those words
alone, or a phrase that holds them. Then give `judge` the old recording, a new name for the result,
and each short recording:

```sh
nim r tools/build.nim judge old.wav joined.wav words_1.wav words_2.wav
```

It finds which words each short recording holds, puts them in the place of the old ones, and says
where they stand. It keeps an old word that is clearly better. A new word that went wrong too stays
out, and `judge` says what it heard there. All times are then those of the joined file:

```text
Recording 1 of few words: `sidbo` now stands in sentence 27, at 0:02.
Recording 2 of few words: went wrong too, so nothing of it is used.
  `spuda`: `i` was heard in place of `u`
```

This is what it prints for a whole reading:

```text
$ nim r tools/build.nim judge reading.ogg
File holds title and all 28 sentences.
98% of its sounds are clear.
Read sentence 2 again: .i ry. noi xabju lo kevzda lazyzda cu jgira gi'e cusku lu .o'a ...
  0:24  `nafxu'a`: `r` was heard in place of `x`
Read sentence 6 again: .i le dargu cu pagre le glare sudyfoi .e le cilmo pitytu'a gi'e ...
  1:08  `sudyfoi`: `u` was heard in place of `y`
2 of 29 parts to read again.
The stress fell on another vowel in 0 of 225 long words.
```

A synthetic voice reads there, and nobody knows which names are true slips. The judge misses about
one swapped sound in four, and names some right sentences too. So listen to the place first.

It also names a long word that you stressed on another vowel than CLL 3.9 asks for. It writes the
syllables of the word twice: first with a capital for the stress that it heard, then for the right
one. You need not read such a sentence again for the model, but the parser can lose that word. Here
another voice stressed one word so:

```text
Practise the stress of sentence 27: .i ry. spuda fi lu .ue logji sidbo li'u
  4:19  `sidbo`: stress was heard as `sid,BO`, in place of `SID,bo`
```

It misses about one in three of those words, and names about one right word in a hundred.

Where one sound goes wrong often, `judge` names that sound as well, so practise it first. It refuses
a recording with much noise or echo. `PROVENANCE.md`, Slips, gives the counts.

### Teach the model

`teach` teaches the published model to hear lojban in a short window. It prepares open speech of 15
languages, and random lojban that 48 synthetic voices say. Then it runs a course of so many steps,
and writes the taught model to a file:

```sh
nim r tools/build.nim teach 1200 build/taught.onnx
```

The first run fetches 3.6 GB and prepares speech for about 2 h. Each course of 1,200 steps then
takes about 2 h, on four cores and 9 GB of memory. The model that hears here came from such a
course. `PROVENANCE.md`, Figures, gives what it gained.

To hear with yours, name it `tsicrepu-model-1.0.0.fp16.onnx` in a folder with ONNX Runtime and the
list of symbols, by the names of the store. Give that folder in `TSICREPU_ASSETS`. `score` and
`teach` also need ZIPA there, as `zipa-small-crctc-500k.fp16.onnx`.

`stress` teaches the small part of the model that tells stress, from synthetic voices whose stress
is known. It writes the part to `app/teaching/stress.txtpb`, in about 25 min on four cores. That
part served the published model and each of three taught ones that were tried.

To teach it one voice most of all, give readings of the passage by that speaker after the file,
oldest first. A reading is the whole passage, or one sentence of it. `judge` runs on each one first,
and a sentence with a slip teaches nothing. Of a word that was said again, the best one teaches:

```sh
nim r tools/build.nim teach 400 build/own.onnx first.ogg second.ogg
```

Such a course starts from the taught model, which judges the readings too. A model that learned from
one speaker is refused as judge, since it can take a habit for the right sound.

## Authority

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, first edition, 1997.
This project replicates the sounds, the letters, the syllables and the stress of chapter 3. The
suites carry the name of the chapter, and each assertion cites its section or its example.

## Build and test

```sh
nim r koch check                                  # from repository root: every check
nim r koch test contributor/bangu/tsicrepu        # this project alone
nim r tools/build.nim listen <file>               # from this folder: hear one recording
nim r tools/build.nim live                        # from this folder: hear the microphone
nim r tools/build.nim page                        # from this folder: build the page
nim r tools/build.nim pack                        # from this folder: archive of test recordings
nim r tools/build.nim drive                       # from this folder: count sounds, drive the page
nim r tools/build.nim recount                     # from this folder: write what the page costs
nim r tools/build.nim score <file>                # from this folder: score a reading of the passage
nim r tools/build.nim judge <file> [<best>]       # from this folder: name what to read again
nim r tools/build.nim stress                      # from this folder: teach what tells stress
nim r tools/build.nim teach <steps> <file>        # from this folder: teach the model, and write it
nim r tools/build.nim teach <steps> <file> <reading>...  # from this folder: teach one voice most
```

Each subcommand that hears needs a model and ONNX Runtime for Linux on x86-64. `score` needs both
models, and `drive` also needs the archive that `pack` builds. They fetch each file from the store
of the repository. The variable `TSICREPU_ASSETS` can name a folder that holds the files instead.
Where that folder holds no package of LibTorch, the store still serves those.

`drive`, live speech, and a recording in another format also need `ffmpeg`. Where the machine lacks
it, `suites/test_build.nim` skips the tests that use it. `drive` fails there, and `koch check` too.
The microphone comes through PulseAudio, or through PipeWire in its place. `teach` and `drive` need
a C++ compiler that knows C++20, `unzip` and `zstd`, since both run the network that learns through
LibTorch. The store serves that library, and `teach` fetches Kokoro and the open speech itself.

Each subcommand that hears needs `protoc`, which puts the part that tells stress behind the model.
The suites need `curl`, which posts in place of a page.

The build needs the compiler that `tsicrepu.nimble` pins, and the Nim packages that `atlas.lock`
pins. They are `ricysoho`, with `tailor`, `tallier` and `glazier` from the same clone, and
`protobuf_serialization` with the packages that it needs.
`nim r koch fetch-deps contributor/bangu/tsicrepu` restores them, and `nim r koch test` does so
before it runs the suites.

## Pages

| Page | State | What it shows |
| --- | --- | --- |
| [tsicrepu][home] ![][home.svg] | home | Lojban speech as text, with a mark on each unclear sound |
| [Lojban speech to text][speech] ![][speech.svg] | tool | a voice or a recording, as syllables |
| [Hare and tortoise, read aloud][tale] ![][tale.svg] | practice | a tale, to hear, say and record |

[home]: https://claude.ai/artifact/A1EM6GuEd9SPQTHT7s3qQ4
[home.svg]: pages/pictures/tsicrepu.svg
[speech]: https://claude.ai/artifact/3P27niM9UB1YX9bCAESWB4
[speech.svg]: pages/pictures/speech.svg
[tale]: https://claude.ai/artifact/HfZHMXn3TLUK9cvZ5y38si
[tale.svg]: pages/pictures/tale.svg

The last page is private, since it holds recordings of a person. No file here builds it.

The page of the speech shows how speech becomes text. Press `Listen` and speak, or open a
recording. Each syllable appears as the page hears it, and one that was not clear stands between
marks. Press a syllable to read its time, its stress and the likely reasons, in a sidebar. `Play it`
gives its sound, with a quarter of a second on each side where the audio holds it. `Copy text` and
`Copy NIF` give the syllables to the other projects.

`Stop` ends your speech, and `Listen` goes on behind it, on a line of its own. So does each
recording that you open. `Clear` alone removes text, and the microphone stays on if it was on. It
also drops a recording that the page still reads or hears.

`Alt+P` shows in the same sidebar how long the model, the code around it and the drawing take for a
second of speech. It also shows how late the slowest syllable and the middle one came. `Escape`
closes the part of the sidebar that you work in. Elsewhere it closes the card of a syllable first,
then these times, and then the settings.

**Every button also has a line, and you can give it a key.** Type what to do in the field under the
buttons, as `clear`, `copy text` or `times on`. `last`, `previous` and `syllable 12` open the card
of a syllable. `/`, `Alt+L` and `Alt+P` are the first three keys.

`Settings` lists each line with its key, and shows the file that holds your settings and keys.
Change a key there, as `(key "F2" (clear))`, and it counts at once. Your browser keeps the file, and
you can save it, open another one, or start over.

**While the page listens, you can also speak to it.** Say one of these lines between two pauses, and
it leaves the text again. Where the page heard you with doubt, it asks, and `go'i` says yes.
`Settings` lists all 23 lines.

| Say | The page |
| --- | --- |
| `ko sisti` | stops writing, and waits |
| `ko tirna` | writes again |
| `ko vimcu` | asks, and empties itself once you say `go'i` |
| `ko fukygau` | copies the text |
| `ko jarco lo fanmo` | opens the card of the last syllable |
| `ko jarco lo liste` | opens the settings with every line |

The model runs inside the browser, so your voice stays on your device. The page loads 146 MB first,
and then needs no network. Build it, then serve its folder:

```sh
nim r tools/build.nim page
```

The files stand in `build/page/`. A page opened from the disk cannot load the model, so any server
of plain files must give them.

## Status

It hears one recorded file, or live speech, and writes its syllables in the NIF of the parser. The
parser reads clear words of it, beside a missing syllable too. The model that hears learned lojban
from this project, and no recording of the Architect taught it yet. The page works in Chromium, and
nobody tried it on a phone yet. Unreviewed by a human.
