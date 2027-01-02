# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-22 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a contributor project, from the brief of the Architect on #919. A program turns speech
into the letters of lojban, and the parser `ricyso'o` reads them. The arborist `ricku'i` then
repairs the tree toward what the speaker meant.

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, first edition, 1997,
from the Logical Language Group. The text used is the edition at `lojban.github.io/cll`, chapter
3, read on 2026-12-22. The project writes the name of the language in lowercase, as `rictadni`
does, since a capital marks stress in lojban (CLL 3.9).

**Each recording and each model that the project takes in has an open licence.** The Architect ruled
so (#919). A licence that forbids commercial use does not qualify, which the Open Definition 2.1
also says. The rule holds for the data of a later training too. The cost is that some published
readings of lojban stay out.

## Waves and spectra

**A recording is read as WAV, at any rate and in each plain coding.** `waves.nim` averages the
channels and changes the rate to 16 kHz, which the model hears. Verified by `suites/test_waves.nim`:
each coding reads back, and a tone keeps its pitch and height from six rates.

**`ffmpeg` turns each other format into WAV first.** The Architect ruled so (#919D3). Only the build
script calls it, so the library has no decoder and depends on none. Rejected: a decoder for each
format in Nim, which is much code that says nothing about lojban. The cost is a package that the
machine must have, and 63 MB that each run of the suites on GitHub fetches.

- **A list of formats says what `ffmpeg` may read, and each one holds its audio in one file.** A
  playlist or a manifest names other files, and `ffmpeg` follows each address in it. Its own list of
  protocols did not stop that, for a DASH manifest named `talk.ogg`. The cost is that a rare format
  outside the list is refused.
- A WAV file of another coding, such as mu-law, goes through `ffmpeg` too. It writes samples of 32
  bits in floating point, which keep each bit of a sample of 24.
- Verified by `suites/test_build.nim`, on 9 formats, 3 codings, and manifests under 3 names. One
  recording as WAV, Ogg, MP3 and FLAC also gave the same syllables by hand, on 2026-12-22.

**A rate outside 8 to 192 kHz is refused, and so is a sample that is no number.** A header can name
any rate, and a rate of 1 Hz would make 16,000 samples of each one. A sample above 100 times the
full height is refused too, since no recorder writes one. Verified by the same suite.

**The spectrum is the filter bank of Kaldi, written here.** The model learned from that bank, so
each of its constants is a fact of the model. Rejected: the C++ library itself, which would be a
second library to load for some lines of arithmetic. On 1,000 fixed samples, all 480 values agreed
with `kaldi-native-fbank` 1.24.0 to 0.001, on 2026-12-22. `suites/test_spectra.nim` holds 18 of
them.

**The library grows `seq` and `string` while it runs, against IV.6.** No build knows the length of a
recording. The cost is that memory grows with that length. The spectrum of a recording is made once,
so an arena would save nothing yet. Live speech has no end, so its listener drops what no later step
reads. `suites/test_listening.nim` holds that a minute of words grows nothing, and so does a minute
of consonants alone, or of one sound.

## Recogniser

**ZIPA small hears, after a course that taught it lojban.** The Architect ruled that a published
model hears first (#919D1), and that a release may hold the taught one (#919D16). It is a network of
64 million parameters that gives, 50 times each second, the chance of each of 127 symbols of the
phonetic alphabet. It knows no word of any language.

- **The taught model is the release `model-1.0.0` of this repository**, under CC BY 4.0. The
  subcommand `teach` wrote it on 2026-12-24, in 1,200 steps, on the code at `25934ebd` (Teaching).
  No recording of the Architect taught it.
- Its digest in the store names one file, and no machine can build the same bytes again. The library
  adds numbers in the order that its threads take.
- **The published model stays in the store too.** The subcommand `score` measures with it, since it
  never changes (Passage). The subcommand `teach` starts from it. In this record, ZIPA means that
  model.
- Origin of ZIPA, the checkpoint of 500,000 steps: `anyspeech/zipa-small-crctc-500k` on Hugging
  Face, at the commit `dfe87c97662606fa6db90ad06f627d4363314744`, under CC BY 4.0. The paper is
  "ZIPA: A family of efficient models for multilingual phone recognition", by Jian Zhu and others,
  ACL 2025.
- The paper says that it learned from 17,132 h of speech in 88 languages, whose phonetic text a
  program made from spelling. Lojban is not one of them.
- The paper also says that the model leans toward the form in the dictionary, over what a speaker
  said. So it can hide a slip of the tongue.
- The cost is that nothing here explains its weights, against II.8.

**The file of half precision serves, at 131,602,886 bytes.** With ZIPA, it made the same count of
errors as the full file of twice that size, and the file of 8 bits made more. Rejected too: the
large model. It got 12.8% of 717 sounds wrong in 8 bits, against 9.9% for the small one.

**ONNX Runtime 1.32.0 runs it, and loads when the recogniser opens.** So the library and its suites
build and run with neither file. It comes from the release of Microsoft on GitHub, under the MIT
licence. The code calls it through the places of its table of functions, read from its header. The
cost is that no compiler checks those calls. The subcommand `drive` makes them on 17 recordings.

**A recording past 70 s goes to the model in windows of 70 s**, which overlap by 10 s. The model
weighs each moment against each other one, so its memory grows with the square of the length. In one
piece, 60 s of speech takes 1.7 GB and 120 s takes 5.6 GB, and 251 s needs more than 7.6 GB. In
windows, 251 s takes 2.4 GB. These figures are of `listen`, on the machine of this delegate, on
2026-12-24.

- Each sound is judged where its window holds 5 s of speech on both sides, or up to the end of the
  recording. `suites/test_listening.nim` holds that, and that no window is longer.
- The cost is that a longer recording can differ by some letters from one heard in one piece. The
  longest test recording takes 61.0 s, so no count of the Figures moved.
- Rejected: windows of 30 s, which take less memory. With ZIPA, they got 603 of the 717 sounds of
  Figures right, where one piece gets 611. Windows of 60 s got 612, but they cut one recording
  alone, so that figure says little.

**Each file comes from the store of the repository**, which holds each one to its SHA-256. The
variable `TSICREPU_ASSETS` can name a folder that serves them instead, on a machine with no network.

## Hearing

**A sound is clear where its chance reaches 0.7, and unclear below it.** The bound was chosen on the
same 17 recordings that the figures below use, so other speech can give a worse figure.

**The bounds and the curves of this section were chosen with ZIPA, on 2026-12-22.** Nobody chose
them again for the taught model. On the 17 recordings, that model gives the same pauses. One count
took both models, on 2026-12-25:

| Whole recordings | ZIPA | Taught model |
| --- | ---: | ---: |
| written periods that gave a pause | 22 of 34 | 22 of 33 |
| places inside words that gave one | 2 of 495 | 1 of 492 |

**The rules of CLL settle what one chance does not tell.** The header of `hearing.nim` lists each
rule with its section. The commonest error of the model was a glide after `o`, as in the English
"go": 16 of about 71. CLL 3.10 says that no such glide belongs there, and 3.4 has no such diphthong.
So dropping it loses nothing.

`suites/test_hearing.nim` holds the rules, one section of CLL after the other. Of 65 changes made on
purpose to the rules, the bounds, a former curve of stress and the listener, on 2026-12-22, the
suites caught 63. A static check of `listening.nim` caught the other 2. They do not hold the bounds
0.7 and 0.5 of a chance, since they read them. Nor do they hold how little the live window may hear
on each side. The subcommand `drive` holds 0.7 and the window through the real model, and nothing
holds 0.5 (Tests).

**A glide between a consonant and a vowel is unclear.** It can be a soft consonant, which CLL 3.2
calls not acceptable, or a diphthong, which CLL 3.4 allows there in names alone. The two sound
alike. The cost is a mark in each name such as `mian`. Before `i`, the glide is dropped, since 3.2
says that `i` can cause it. The recordings hold two such places, so they show nothing on this.

**A frame of the model stands 30 ms after its count says.** The model hears 9 steps of 10 ms for
each frame, and gives one frame for each 2 steps. The chance of a vowel follows the loudness best 3
steps later. Their correlation is 0.39 there and 0.29 with no shift, over the 17 recordings. It is
also 0.39 at 4 steps, so the true time can still differ by 10 ms.

**`ɪ` by itself is unclear, and not dropped.** CLL 3.8 lets a speaker put a buffer vowel between two
consonants, and asks the listener to ignore it. A listener cannot tell it from an `i` said loosely.

**A pause is a quiet of 150 ms or more, or a glottal stop.** Of 33 written periods, 22 gave one, so
the text can lack a pause that its author wrote. Of 492 places inside words, 1 gave one that is
false. A second in which the model hears nothing is a pause too, however loud it
is, since noise can hide the quiet.

**A pause is given as soon as it is certain, so it has no length.** Its two times are the moment
where it starts. The start of the next syllable tells where it ended. Rejected: a pause that waits
for its end, since the parser would then get no last word until the speaker goes on.

**The chance of each reason comes from what spoiled sounds showed.** The 17 recordings were spoiled
with noise and with cuts, and each lost sound was counted. Those counts give the two curves of
`weigh`, and the rule of Bayes sets them against the 15% of sounds that no cause explains. The
curves were read before the shift of 30 ms, and the test below ran after it.

- The loudness for this takes the low pitch out first. Hum of 5 to 10 dB below a sound hid hardly
  more than clean speech loses, and plain loudness could not tell hum from noise.
- The test spoiled the same recordings again, with other seeds. The table gives how often the
  likeliest reason named the true cause.
- **The chance of a foreign sound is untested.** It is the share that the model gives to sounds that
  lojban lacks, and no recording here holds a known one.

| Spoiled with | Marks | Likeliest reason is the true one |
| --- | ---: | ---: |
| noise as loud as 5 dB below the voice | 530 | 501 |
| voice 18 dB quieter for 1 s, over noise | 121 | 74 |
| audio lost for 100 ms | 86 | 54 |
| nothing | 108 | 107 say a blend, and 1 a foreign sound |

## Stress

**Each syllable holds the chance of its stress, and not a verdict alone.** The Architect ruled so
(#919D6), so the arborist can move a stress to repair a word. A syllable is a capital where that
chance reaches 60.

**The model tells the stress itself, though nobody taught it so.** It learned sounds alone, yet what
its middle layer holds tells a stressed vowel from another one. A small part reads that layer: one
weight for each of its 512 numbers, and a logistic curve over their sum. `app/teaching/stresses.nim`
fits the part, and the subcommand `stress` writes it.

**Synthetic voices taught the part, and no person did.** The 48 voices of Kokoro said 1,040 random
sentences of lojban, whose stress each symbol tells. That gave 9,813 vowels.

- **Half of the long words took their stress on any vowel.** By CLL 3.9, it falls on the last but
  one, so a part could learn the place alone. A learner stresses other vowels too, and the
  listener should write what it hears.
- **Other voices show how well it hears.** Five voices that taught nothing said 240 such sentences.
  Of their stressed vowels, 604 of 801 reached 60, and so did 81 of 1,421 others.
- **It mostly follows the voice, and not the rule.** Of 170 long words that a voice stressed
  elsewhere, the vowel that it stressed got the highest chance in 144. The vowel of the rule got it
  in 20. By loudness, those counts are 73 and 85. A voice does not always say the stress that its
  symbols ask for, so no part can reach 170.

**It finds far more than loudness did**, as this table of vowels of long words shows. The text and
CLL 3.9 give the stress. The subcommand `drive` counts the 17 recordings, and `suites/scorer.nim`
tells how. The Architect read the title and two sentences of the passage. All counts are of
2026-12-26:

| Vowels written as capitals | Loudness | This part |
| --- | ---: | ---: |
| stressed ones, recordings, whole | 41 of 65 | 58 of 65 |
| other ones, recordings, whole | 7 of 71 | 2 of 71 |
| stressed ones, recordings, live | 42 of 65 | 59 of 65 |
| other ones, recordings, live | 7 of 71 | 2 of 71 |
| stressed ones, the Architect, whole | 8 of 24 | 16 of 24 |
| other ones, the Architect, whole | 4 of 30 | 0 of 30 |
| stressed ones, the Architect, live | 9 of 24 | 19 of 24 |
| other ones, the Architect, live | 4 of 30 | 1 of 30 |

- **So the parser finds more words.** It read 89 of the 223 words of the recordings where it had
  read 77, and live 74 where it had read 71. For the reading of the Architect, it read 48 of 75
  words where it had read 32, and live 39 where it had read 26. That count took each guess for the
  sound, and read what stands between two pauses by itself. No code here repeats it.
- **Those recordings hold hardly more than one speaker.** Nat Krause reads the poem and the prayer,
  with 59 of the 65 stressed vowels. The part found 34 of 35 in the poem, and 19 of 24 in the
  prayer. Lukys says the phrases, where it found 5 of 6.
- **Nobody listened to each word.** So a vowel that the speaker did not stress by the rule counts
  against the part here.
- **Short words take a capital less often.** Of 186 vowels of short words in the whole recordings,
  28 took one, where loudness gave 44. CLL lets a speaker stress such a word, but not right before a
  long one. Nobody counted those apart.
- **It holds in noise.** With pink noise 5 dB below the voice, it found 51 of the 65, and took 5 of
  the 71 others. Loudness found 38, and took 7.
- **It served each of the four models that were tried.** Behind ZIPA itself, it found 57 of the 65.
  Behind two models that learned for 300 steps more, it found 60 and 59. So a course should need no
  part of its own, and nobody tried a longer one.

**The bound of 60 was chosen on those same speeches.** At 70, the part found 54 of the 65 whole, and
14 of the 24 of the Architect. At 50, it found 60 and 19, but the parser read 86 of the 223 words.
At 60 and at 70, the words of the three ways of `drive` came to the same sum.

**The part stands beside the model, and not in it.** `app/teaching/stress.txtpb` holds it as text.
ONNX is a format of Protocol Buffers, whose readers join two messages where their bytes meet. So
`tools/parts.nim` puts the bytes of the part behind those of the model, in one file under `build/`.
ONNX Runtime then gives both, and the sounds stayed the same in each count of Figures.

- **A file of both that a full disk cut never serves.** Its name holds the digests of both and never
  changes, so a cut one would serve each later run. The build script makes it anew where its size is
  not the sum of both. `suites/test_stresses.nim` holds that under a limit of Linux on the size of a
  file. `protoc` says nothing of a full disk, so `cat` writes what it gives.
- A better part so takes no new release of a model of 131 MB. The cost is that much disk again for
  each model that hears, and `protoc` on each machine.
- A window took no longer with a part of that size, on 2026-12-26: 0.13 s and 0.14 s.

A syllable with `y` has the chance 0, `iy` and `uy` among them, since CLL 3.9 asks for weak stress
there. An unclear vowel that is most likely `y` has no chance, since it can also be another one. An
unclear glide has none either, since it may be no vowel.

Rejected, each one tried on 2026-12-26:

- **Loudness beside the neighbours**, which CLL 3.9 names. It gave the first column. On 2026-12-22,
  three things beside it told hardly more: length, pitch, and a correction for open vowels.
- **People who speak other languages.** The spelling of Spanish, Polish, Swahili and Greek tells
  their stress. FLEURS gave 30,000 such vowels, and with them the part did no better on lojban.
- **Another layer.** In a trial, the two layers beside this one told as much, and the first and the
  last ones told less.
- **A larger part, with 64 numbers between.** It did no better.

Rejected without a trial: the place before a pause, where none of 26 last vowels had stress. That is
a rule of words, and this project knows no words. The arborist can add it.

## Live speech

**Live speech and a recording take one path, so each rule holds for both.** The judge takes one
frame at a time, and so does the collector. A recording gives them each frame at once, and the
listener gives them each frame as it comes. `suites/test_listening.nim` cuts random speech into
random parts, and each way of cutting gives the leaves of the whole speech.

**The model hears a window of 4.95 s each 0.48 s.** Of that window, 4.16 s were judged before, and
0.48 s are judged now. The 0.31 s after them decide how well it hears, and how late it writes. The
table counts the same 717 sounds as Figures with the taught model, on 2026-12-26. The delay runs
from the end of a syllable, in the time of the audio alone:

| Audio after the new part | Right, of 717 | Marks for no sound | Middle delay |
| --- | ---: | ---: | ---: |
| none | 541 | 56 | 0.57 s |
| 0.12 s | 588 | 32 | 0.71 s |
| 0.24 s, as chosen | 593 | 18 | 0.81 s |
| 0.48 s | 595 | 14 | 1.05 s |
| the whole recording | 644 | 6 | |

- **This delegate chose 0.24 s.** The end goal is a listener with little delay (#919), and the step
  from 0.48 s costs 2 sounds of 717. The step to 0.12 s costs 5 more, and nearly doubles the marks
  for no sound.
- **What live speech loses, it marks.** The letters that it writes are as right as before, within
  one percent. So it holds to the rule of recording only what is clear.
- **The slowest syllable comes 1.37 s after it ends, and the middle one 0.81 s**, in the time of the
  audio alone. Nine in ten come within 1.03 s. The model adds 0.08 s for a window, on 2 threads of
  the machine of this delegate. The subcommand `drive` holds these three delays exactly, at each
  pace (Page), so a change that delays a syllable fails there.
- **The stress no longer waits for the next vowel** (Stress). With loudness, a syllable came one
  vowel later, 1.01 s after its end as the middle one.
- The pauses suffer little. Of the written periods, 22 of 33 gave a pause, and so did 1 of 497
  places inside words.
- Rejected: a window each 0.24 s. With 0.24 s after it, 584 sounds came out right, 0.89 s late. So
  0.12 s after a window each 0.48 s gives more for the same delay, and works the model half as much.

Rejected, each on the same recordings, with ZIPA:

- **More audio before.** With 8 s and 16 s of it, and 0.96 s after, 78.1% and 78.4% were right. With
  4.16 s before, 77.5% were. That is hardly better, and the model works longer for it.
- **The mean of several windows for each frame.** It gave 77.0% at best, and waits 3.8 s for them.
  One window gave 73.8%, with 0.48 s after it.
- **Each phrase whole, once its pause comes.** It gave 78.5% at best, and nothing appears before the
  speaker pauses.

**Speech can stop and go on, and what follows stands behind it.** `pause` ends a speech, and the
next one keeps its place in the text and in time. Else it is heard as new, since it can come from
another room or another microphone. `finish` ends the last one, and the listener is then as new.
`suites/test_listening.nim` holds that each speech gives the leaves that it gives alone, only later.

**The levels of quiet and voice come from the last 10 s.** A recording takes them from all of it.
The same share of sounds came out right either way. After a change of room or microphone, the
levels are wrong until those 10 s pass.

- **They are wrong too after 10 s of voice with less than 0.5 s of quiet**, since nothing then tells
  the voice from noise. Steady tones of 160 ms each then had a pause after them, on 2026-12-22. A
  voice swings more than a tone, so real speech should lose less, and nobody measured how much.
- Real speech seldom does this. In each 10 s of the poem and the prayer, the loud steps stood
  11.5 dB or more above the quiet ones, on 2026-12-22.

**One sound lasts 1 s at most, so a hum or a hiss cannot hold back the leaves.** What goes on past
that says no more. A cluster takes 20 sounds at most, so the storage stays bounded too.
`suites/test_listening.nim` holds both. A static check in `listening.nim` holds that the listener
keeps each level that the judge looks back on. The 17 recordings and the 8 rooms gave the same
leaves without these bounds, on 2026-12-22.

- A sound held for 2 s or more gives a pause where its first second ends, though the voice goes on.
- A consonant that comes again and again for more than 1 s gives marks. CLL 3.6 allows no consonant
  beside itself, so one of each two is unclear.
- A glide belongs to the vowel before it, however long that vowel lasts before a pause comes. So a
  `coi` whose `o` lasts 1.9 s is still `coi`, as `suites/test_hearing.nim` holds.

**An unclear sound stands only where a surer one stands near it.** Where nobody speaks, the model
still gives weak chances, about 16 sounds each second. In 8 min of quiet rooms, ZIPA gave not one
that was clear. So a sound below 0.5 needs one that reaches 0.5 within 0.5 s. Where no voice rises
above the noise, it needs one within 0.15 s. The rooms then gave 25 marks live, with a wait of
0.48 s, and the recordings gave the same text as before.

- **The cost falls on speech in loud noise.** With noise 5 dB below the voice, the 17 recordings
  gave 1,139 marks before the rule, and 530 after it. The other sounds leave no trace.
- The bounds were chosen on the same rooms and recordings.
- Rejected: loudness alone, which left 6,744 marks in those rooms. Their own sounds, such as steps,
  rise above their noise too.

**The taught model writes more where nobody speaks, and that is its cost.** In the same 8 min of
rooms, it gave 55 marks and 5 clear letters, on 2026-12-25. ZIPA gave 8 marks and no letter with the
same wait. One of the eight rooms gave 33 of those 55.

- The likely cause is the course, whose every clip holds speech. Nobody tested that.
- **It hears speech in those rooms better.** The phrases of Lukys were mixed into them, 25 dB above
  their noise. Of 448 sounds, 392 came out right live. ZIPA got 355, with 0.48 s after its window.

The rooms are eight field recordings of radio aporee, which the Internet Archive keeps. Their
makers are david m (CC BY 3.0), and Fritz Schlüter and udo noll (CC BY-SA 3.0). David Pitt and
susanfedynak marked theirs as public domain. No file of them is in the repository.

**`ffmpeg` gives the audio of the microphone, as it reads each recording.** It asks PulseAudio,
whose place PipeWire can take. It takes pieces of 40 ms, because by its own choice the syllables
came in bursts, 1.4 s apart. `app/live.nim` reads plain samples from its input, so any other source
can feed it. Verified by hand on 2026-12-22, where a virtual microphone of PulseAudio played a
recording. No real microphone was tried.

**An interrupt from the keyboard is how the microphone stops, so it counts as success.** The build
script then prints what waits, and exits with 0. The cost falls on `nim r`: the interrupt also stops
the shell between, so `nim r` itself still reports a failure. Only a compiled build script exits
with 0.

## Teaching

**The subcommand `teach` teaches ZIPA, and starts no model from nothing.** ZIPA heard 17,132 h of
speech, which no machine of this project can repeat. Own models of 2.4 million weights got at most
397 of the 717 sounds of Figures right live, after 10,000 steps, on 2026-12-24. ZIPA got 528 with
the same window.

**Two kinds of speech teach, and each one teaches something else.** `app/teaching/courses.nim`
gives the loss of each.

| Speech | What teaches |
| --- | --- |
| people, 15 languages of FLEURS | the chances that ZIPA gives over the whole recording |
| 48 voices of Kokoro | the sounds of random lojban, in their order |

So from people, the model learns to hear in a short window what it hears in a long one. From the
voices, it learns the sounds of lojban.

- The Architect ruled that the speech of Kokoro may teach (#919D12). FLEURS and ZIPA are under CC BY
  4.0, and Kokoro 82M is under Apache 2.0. `tools/speech.nim` pins each file by commit and digest.
- The random words follow CLL 3 and 4, and come from no list. So no licence binds them, and a rare
  sound comes as often as a common one. The parser reads each word, and a refused one is made again.
- The cost is that the voices say words that mean nothing. No voice of them has the melody of a
  person who means a sentence.
- Rejected: labels that a program makes from the spelling of other languages. ZIPA learned from
  those, and they hide what a speaker really said.

**A course hears the window of the listener**, since `corpora.nim` reads its length there. The
course of 2026-12-24 heard 0.48 s after the new part, and the next one hears 0.24 s. Nobody measured
what that changes.

**One language and five voices are held back.** The course prints its losses on them, so an author
sees whether it still learns. The 17 recordings of Figures teach nothing either.

**Prepared speech stands in a folder that the digest of the model and a version name.** So the
second course starts at once. Whoever changes what is prepared raises `VERSION_SPEECH` in
`tools/speech.nim`, and the next run prepares it all again. `suites/test_speech.nim` trips where the
random sentences or their sounds change. Nothing trips where the voices or the languages change.
Rejected: a digest of the code that prepares, since a changed comment would then cost 2 h.

**Each clip is spoiled as a room, a microphone or another voice would spoil it.** So the model
hears no clip twice in the same form, and learns sounds and not recordings. `app/teaching/clips.nim`
holds the bounds. They are guesses of this delegate, and nobody measured what each one gives.
`suites/test_clips.nim` holds that each way of spoiling stays in its bounds.

**The network runs from its own file, step by step.** `app/teaching/networks.nim` reads the graph of
ONNX, and runs each step through LibTorch, which gives the slopes. So no copy of the network stands
here. Another network of the same steps would learn too, where its file keeps each array as raw
bytes. A file that keeps them elsewhere is refused. Rejected: the network written again in Nim,
which would explain it (II.8), but which nothing here needs yet.

- **Its file is the one that the listener opens**, in half precision. So a taught model takes the
  place of the published one with no other change.
- The network learns in 32 bits, from weights that the file rounded to 16.
- The activation of the network raises e to a power that overflows, and then throws the result away.
  The slope of the library is no number there. So `tensors.hpp` gives the slope 0 in its place.

**`teach` checks the network before each course** (`tests/measured/teach_network.nim`). On
2026-12-24, the chances of LibTorch and of ONNX Runtime agreed within 0.0004, on both builds of the
library below. The slopes of both losses agreed within 0.2% with what a small move of the weights
did. The file gave each weight back.

- **`drive` runs that check too, beside the hearing of the recordings.** So a change that breaks the
  slopes fails on the runner (#1704), and no course finds it first. The check holds bounds and no
  exact figure, since the library picks its code by the processor.
- **A change of `tensors.hpp` alone builds the check again.** `nim cpp` does not read the headers
  that its files include, so an old build would pass. `tensors.nim` therefore names a hash of the
  header in the command of the compiler. On 2026-12-25, a slope doubled there failed on a machine
  that held an old build.
- That check also holds what guards the model. A slope that is no number moves nothing, and the
  course counts such a step. Each model is written beside its place first, so a stopped course keeps
  its last one.
- **A model, prepared speech and the best reading of `judge` are each saved whole, or the program
  says that they are not.** `writeFile` drops the last answer of the system, so a full disk could
  cut the end of a file in silence. `app/saves.nim` saves them through `glazier/saves`, which asks
  for that answer. `/dev/full` of Linux is always full, so `suites/test_corpora.nim` holds it there
  for prepared speech, and the subcommand `drive` for a model. No test holds it for `judge`.
- The cost is room for the old file and the new one. A program that is killed as it saves also
  leaves its file, as `glazier_1.part`, and a person removes that by hand. For a model, it can hold
  131 MB. For `judge`, it holds private speech.
- **The build script writes through `tools/writes.nim`, since it imports no package.** That routine
  asks `fclose` of C for the same answer. It serves the page, the text of the part that tells
  stress, and the model with that part (Stress). Other files under `build/` keep `writeFile`,
  because the next run makes them again.

**With readings of one speaker, the course serves that voice at the cost of others.** The Architect
ruled so (#919). That voice is the main user, so its recordings weigh the most, and an older one
counts for less than a newer one. The subcommand takes the readings of the passage after the file,
oldest first.

- **Half of the clips of each step are then of the speaker.** The other half is open speech and
  voices, so the model keeps the sounds that the speaker did not read well yet.
- **Each older reading of a sentence comes half as often as the next newer one.** A sentence that
  was read wrongly last keeps its older right reading in first place.
- **A sentence where the judge finds a slip teaches nothing** (Slips), and nor does one with less
  than 70% of its sounds clear. The judge misses one swapped sound in four, so some errors still
  teach.
- **Each course starts from the taught model of the store**, and never from the last one of the
  speaker. That model is the judge too. The file of a model that one speaker taught carries a mark,
  and `judge` and `teach` refuse it as judge (`app/teaching/marks.nim`).
- **Each fifth sentence of the passage teaches nothing.** The course tests itself on those each 50
  steps, and the file keeps the weights that heard them best. A few minutes of one voice are soon
  learned by heart, so hearing should get worse after that. That is expected, and not measured.
- **The readings of a synthetic voice made the model hear that voice better.** A Chinese voice of
  Kokoro taught nothing before, and it read an earlier passage twice in a mild room. The judge let 7
  of its 29 parts teach, and one more test the course. Two courses of 200 steps then started from
  the model of `teach`, one with those readings and one without. The counts of right sounds were
  these, on 2026-12-25:

  | Speech that taught nothing | Before | With readings | Without |
  | --- | ---: | ---: | ---: |
  | 913 sounds of 40 new sentences by that voice, live | 600 | 653 | 605 |
  | the same, whole | 620 | 673 | 622 |
  | the 717 sounds by people of Figures, live | 594 | 615 | 598 |
  | the same, whole | 643 | 647 | 645 |

- So the readings gave about 48 of the 53 sounds that the voice gained live. It is one voice, with
  one course of each kind.
- **The cost shows in what it writes wrong for others.** Heard whole, the 17 recordings held 19
  wrong sounds after the course with the readings, 8 after the other one, and 9 before.
- In both courses, ZIPA gave the chances that the open speech teaches, as the subcommand has it. So
  the speech that a course of open speech prepared serves a course of a speaker too.
- The share of one half, the halving by age and the 50 steps are guesses of this delegate.
- The readings and the model that they taught stay outside the repository (#919D13). The subcommand
  copies the readings into `build/speaker/`, which git ignores, and removes that folder after the
  course. A stopped run leaves it, and the next run of `teach` removes it first.

**The steps are those of Adam, with the constants of the trial.** Over the second half of 1,200
steps, the loss on held people fell by 1.7%, and the loss on held voices by 10%. So more steps can
still help, and nobody tried them.

## Sounds

**Each sound is one member of `Sound`, and its string is its spelling.** CLL 3.1 gives each letter
one sound, so the spelling of a sound is a fact of the enum, and nothing else holds it. The
members are the pause, the apostrophe, six vowels, sixteen diphthongs and seventeen consonants.
Verified by `suites/test_sounds.nim`, against the alphabet of 3.1 and the table of 3.4.

**A diphthong is one sound, and not two vowels.** It is one syllable (CLL 3.4), so the difference
between `ai` and `a,i` is in what the speaker said. Rejected: two vowels with a flag for a glide,
which lets a caller build a glide after a consonant. The cost falls on the part that hears. It joins
the two wherever nothing parts them, so the `a,i` of a name comes out as `ai`.

**A syllabic consonant is the plain consonant.** CLL 3.4 calls it a variant, and the word stays
the same however a person says it. So the text loses the difference, and the parser never reads
it.

## Leaves

**This project writes what it hears clearly, and marks what it does not.** The Architect ruled so on
#919 and on #918D9. A sound that nobody can make out stays unclear, and the other projects of
`bangu` fill it. So a leaf holds no word and no second candidate for a sound. A sound heard wrongly
stays wrong, and the parser marks it where it stands.

**An unclear sound gives its likeliest sound, between `¿` and `?`, as in `e'¿e?`.** The arborist
`ricku'i` asked for it (#1706), since its search brings more words back with it.

- **Neighbours in one syllable share one pair of marks**, as in `¿dj?im`. Two guesses whose letters
  meet as a diphthong stand apart, as `¿i?¿a?` and `¿ia?¿i?`.
- A `?` alone has no guess. That is so where the likeliest sound is the glottal stop, since a period
  in the text would claim a pause.
- **About half of the marks name what was said**: 32 of 55 in whole recordings, and 60 of 120 live.
  `drive` holds both counts (Tests), and a guessed diphthong has to be right whole.
- **Some marks stand for no sound at all**, and their guess is always wrong: 6 of those 55, and 18
  of those 120. The arborist measured with ZIPA that the guesses still pay, and its record gives the
  figures.
- Rejected: a guess that keeps to the kind of the sound, a vowel or a consonant. Both counts stayed
  the same.
- Rejected: no guess below a chance of 40%. By the count of the arborist, 5 fewer words then came
  back live (p = 0.06), and as many heard whole.
- `suites/test_leaves.nim` reads each run of three guesses back, each in the kind of its own sound.
  It also joins each two guesses in both kinds. `suites/test_hearing.nim` holds which sound a guess
  names.

**A leaf is a syllable, a missing syllable or a pause.** The tree of text and the tree of
syllables are one tree, as the Architect ruled, and these are its leaves. Each one holds its
letters, its bytes in the text and its time in the audio. Bytes and time have different types, so
no code takes one for the other.

**A missing syllable holds the chance of each likely reason, 100 percent in all.** The Architect
asked for the chances, and not for one reason. `Reason` names five causes. They are a sound between
two sounds of lojban, audio that lost a part, a sound that lojban lacks, noise, and a quiet voice.
The list is a proposal of this project (#919D5).

A chance is a whole percent, because the reader of NIF in the parser reads integers alone. A
syllable with two unclear sounds holds the mean of both.

**An unclear sound stands as a vowel or as a consonant.** A listener often knows which of the two it
was. An unclear vowel makes a syllable of its own, and an unclear consonant stays beside a clear
vowel, as in `¿dj?im`. A pair that holds one opens the next syllable, since nothing says that it may
not. Rejected: each unclear sound as a vowel, which adds a syllable for each lost consonant. The
letters still tell which it was, because each syllable has one vowel.

**A leaf settles when the next vowel or pause comes, and never changes after it.** The consonants
after a vowel can close its syllable, so the edge waits for them. The cost is that each syllable
comes one syllable late. Verified by `suites/test_leaves.nim`.

**The edges of syllables follow CLL 3.9.** One consonant opens the next syllable. A pair opens it
whole where it can open a word, and is divided otherwise. A triple is divided after its first
consonant.

For a longer cluster, which only names hold, CLL gives no rule. The next syllable then
takes the longest tail whose every pair can open a word, which gives `ARM,strong` as Example 9.7
does. CLL calls these edges convention, and the parser reads each choice alike.

**A stressed syllable is a capital whole**, as CLL 3.1 finds easiest to read. It is stressed where
the chance of its stress reaches 60. Each stress takes its capital, though 3.1 keeps the capital for
irregular stress, because only a word makes stress regular.

The parser needs each one. It reads `mi,KLA,ma,le,ZAR,ci.` as `mi klama le zarci`, and the same text
without capitals as one borrowed word. So an error of stress costs whole words. Verified by
`suites/test_parser.nim`.

**An unclear vowel has a chance of stress too, since the model gives one there.** Its guess is a
capital then, as in `¿E?`. A `?` alone cannot be one, so the text loses that stress. A syllable
whose consonant alone is unclear keeps its capital. A syllable with no vowel holds no chance.

**A run of pauses is one leaf, and speech ends in one.** CLL 3.3 gives the period no length, and
the silence after the last sound is a pause too. The cost is that the leaf holds the time where the
first pause of the run starts, and no other.

## NIF

**The leaves are part of the NIF of the parser, under its own header.** The Architect ruled that the
form should probably be the one of the parser. The parser owns it, and it took these leaves in
(#1577). Its tree of speech holds each leaf inside the word that the leaf spells. Rejected: a form
of this project that converts, which would make two trees of one speech.

**The tags are gismu: `slaka`, `claxu`, `denpa` and `basna`.** The parser names so each node that
CLL gives no name. In the gismu list, `slaka` is a syllable, `claxu` lacks something, `denpa`
pauses, and `basna` stresses. The child `(basna 88)` gives the chance of stress in percent. It
stands before the reasons, and is left out where nothing tells.

**Each reason is a gismu too.** The parser asked for that on #1577, since #859 gives one gismu to
each node that CLL does not name. It reads a reason of any name, so this project chooses each one:

| Reason | Tag | Meaning in the gismu list |
| --- | --- | --- |
| a sound between two sounds of lojban | `jbini` | is between |
| audio that lost part of the sound | `cirko` | loses |
| a sound that lojban lacks | `fange` | is alien |
| another sound over the voice | `savru` | is a noise |
| a voice too quiet to make out | `smaji` | is quiet |

The first three children are the bytes and the letters, as each word of the parser has them. `h`
stands for `'`, as in those words.

**The reader of the parser reads each leaf back whole.** That reader follows the specification of
NIF, and never asks the writer here. Verified by `suites/test_nif.nim`, on seeded random speech, for
the plain reader and for `toLeaves` of the parser.

**The parser reads the leaves, or their text.** `toText` gives the text, and each leaf stands in it
at its own bytes. The tree of the leaves holds each one once, by `suites/test_parser.nim`. Only a
speech of pauses alone gives a tree with no leaf. A comma parts two syllables, but none stands
before an apostrophe, because the parser refuses that and CLL 3.9 calls the apostrophe a break
itself.

**A `?` closes each unclear sound in the text, or neighbours that share their marks.** The parser
reads clear words on both sides of it, and never the guess. Verified by `suites/test_parser.nim`.

- A clear syllable stays unread with the gap where its word can go into the gap, as `ZA` in
  `le,ZA,r?` does.
- **A word that touches a gap can be false.** The parser reads the end of `zar?ci` as the word `ci`.
  On 2026-12-25, `rickuhi` counted 28 of 46 such words right in the 17 recordings whole, and 27 of
  46 live (#1577). That was the parser at `2b0ff9f`, on what ZIPA heard.
- Rejected: a period in place of the `?`. It would claim a pause that nobody heard, and hide the
  gap.

## Reading through ricysoho

**The library takes three things from the package `ricysoho`.** One is the header of NIF. The others
are two tests of a pair: whether it can open a word, and whether a word can hold it. Each one is a
rule that the parser holds already (II.9). The cost is that a build of this library compiles the
parser.

- Origin: this repository on GitHub, `https://github.com/mraxilus/delegations`, in the folder
  `contributor/bangu/ricysoho`. The commit is `3bf6ab6792327ac7b9a133a7ad94b51859a1c684`, version
  0.9.11, under Prosperity 3.0.0, the licence of this repository.
- The same clone gives `contributor/common/tallier`, version 0.8.1,
  `contributor/common/glazier`, version 0.18.0, and `contributor/common/tailor`, version 0.6.4,
  under the same licence. So one pin moves all four.
- Its reader of NIF gives one flat list of nodes (#1907). Only `suites/test_nif.nim` walks that
  list, since the library writes NIF and never reads it.
- The counts of words in Stress come from the parser at `39b3d735`. On 2027-01-02, a trial outside
  the repository ran that parser and this one over the texts of the recordings. Each read as many
  words, in the three ways of `drive`. The reading of the Architect ran so on version 0.6.0 alone,
  on 2026-12-27. Nobody ran the counts by loudness again.
- `suites/words.nim` also imports the two word lists of that package, which the Logical
  Language Group placed in the public domain. It copies no entry of them.

## Page

**The page `pages/speech.html` shows how speech becomes text, and nothing more.** The Architect
ruled that such a page tests its own project, as light as it can be (#1605). So it writes each
syllable as the listener gives it, and a card gives the reasons of an unclear one. No text, word or
tree stands there, since other projects own them.

- Its style is `ricysoho/style`, which each Lojban page shares (#1605D4). The page adds the place of
  its own parts. The words are in one table, `app/page/words.nim`, in English alone.
- `tallier` measures the times that the sidebar shows, and only while it shows them.
- `tools/page.nim`, `tools/drive.nim`, the collector and the reporter of the suite copy those of
  `rictadni` (II.9). Each file names its original.
- No path stands over its name, since a person uses it as a program, as the Architect ruled (#2008).
  The row of the page in `README.md` has the state `tool` for that. The title of its tab still names
  the whole path, and the home page of the project links it.
- Koch finds that row by the title, so `Message.PageTitle` and the row say the same words.
  `test_page.nim` holds that, and that the shell holds no path.

**The model runs inside the browser, so the voice never leaves the device.** A page on claude.ai can
fetch only its own files, and the recordings of the Architect are private for now (#919D13). The
cost is speed: a window takes about 0.45 s on one thread there, and 0.08 s natively on two. The page
also loads 146 MB, and the model takes about 830 MB of memory. These figures are of the machine
of this delegate, on 2026-12-25.

- Rejected: a program on the machine of the listener, which the page asks. It hears about six times
  as fast, but each person must install it first.
- One thread runs, since more need a page that its host isolates from other sites. claude.ai does
  not do that.
- The files of the model are parts of 30 MB, since claude.ai takes no file above 32 MiB. Each part
  is a WebAssembly module whose one section holds the bytes, and no code. The viewer of claude.ai
  refused plain bytes on 2026-12-25, and served the modules. `suites/test_page.nim` reads the size
  of the section back.

**ONNX Runtime Web 1.31.1 runs the model there**, under the MIT licence of Microsoft. It is the
WebAssembly of version 1.31.1 of the package `onnxruntime-web` of npm, without the scripts of that
package. `webassembly.nim` opens it, and `runtimes_page.nim` calls its exports.

- **The page runs no script that this project did not write**, as the Architect ruled for each page
  (#1078). The WebAssembly asks its page for 101 functions, and called 26 of them in one phrase, on
  2026-12-25. The page gives 46: the 39 names of one wrapper, and 7 others. It refuses each of the
  other 55 by its name.
- Rejected: the script of the package that gives all of them. On 2026-12-25, both gave the same text
  of the poem in Chromium, three times each in turn. For each second of speech, the model took
  610 ms with that script, and 596 ms with this code. The three runs of each differ by more.
- The cost is that the names of those functions and exports are short ones that the build of the
  library made. So a new release needs new names, and the subcommand `drive` fails on a wrong one.
- The page carries the licence of the library, and the notices of the code in it. The build takes
  both from the archive of ONNX Runtime 1.32.0, since the package holds no text of its licence.

- The same leaves come from both libraries. On 2026-12-25, 15 of the 17 recordings gave the same
  text letter for letter in Chromium and natively. One of the others differs by one mark at its
  bound. The native run stops the last one earlier, where its text ends.
- `tests/test_javascript.nim` runs the suites of what the page runs, compiled to JavaScript. Nim
  2.4.4 indexes an array by `bool` wrongly there, so the table of foreign sounds takes an enum.

**Each button does what its name says, and nothing more** (#1973). `Clear` empties the page, and
the microphone goes on if it was on. `Listen` and `Open a recording` drop nothing, so what follows
stands behind the text of the page, on a line of its own. The browser suite holds each of these.

- The cost is that speech after a long recording waits until the page heard that recording. `Clear`
  drops the recording, so the person need not wait. It does so from the start, also while the
  browser still reads the file.
- Recordings stand in the order that the person opened them, also where the browser decodes a later
  one sooner. The page asks for the microphone only after the browser read them all. So no
  microphone is on while the button still says `Listen`.
- **What an act could not do stands in the status until the next act.** Such an act is a file with
  no audio, a microphone that does not come, or a copy that the browser refused. The page can still
  hear a recording then, and its progress would replace those words within 3 s. The cost is that the
  page does not say meanwhile how far it is.
- One listener hears one thing at a time, so opening a recording ends live speech. The recording
  would else wait for a speech with no end.
- The audio of each speech stays in memory until `Clear`, at 11 MB for each minute of a microphone.
- Rejected: `Clear` also stops the microphone, and the other two empty the page first. Each button
  then does an act that it does not name, and a text goes with no way back.
- Rejected: a way back for each text that `Listen` drops. The person then has to know that a text is
  gone, and the page holds two states of it.
- Rejected: the name `Listen anew`. It says what happens, and still leaves no way to go on after a
  stop.
- `Escape` closes the part of the sidebar that holds the key. Elsewhere it closes the card first,
  then the times, and then the settings. The page of `rictadni` does the same with its panel. A file
  of settings can give `Escape` to another action, and the page then closes nothing with it.

**The page never leaves the microphone on.** It gives it back where the person stops, where the
model fails, and where the browser breaks the tap or ends the device. That holds also where one of
these comes before the first sound. The page gives no sound to the worker before the worker stands,
so the first words wait for the model and are not lost.

**A screen reader hears what the page does, and not each syllable.** The status changes only where
its words do. The syllables are in no live region, since the voice of the reader would come back
through the microphone. The cost is that such a person reads the syllables once the speech ends.

**Whole numbers on the page have 32 bits, and those of a compiled program have 64.** So a product of
milliseconds and samples a second is too large there after 45 s at 48,000, and raises an error. The
suites of the page run in both forms. The suite of the excerpt draws syllables up to 44,000 s into
speech. The page counts samples in 32 bits too, so one speech at 48,000 can last 12.4 h.

**The card plays a syllable with a quarter of a second of sound on each side, where the audio holds
it.** The bare syllable sounds cut, as a person who used the page on 2026-12-25 found. The time that
the listener gives is late: in synthetic speech, the voice starts before the first syllable of a
stretch.

- Two voices of Kokoro read the passage, and a script outside the repository measured them on
  2026-12-25. A stretch is speech between two silences of 0.25 s. It starts at the first 0.01 s
  whose level passes a fiftieth of loud speech. In 79 of 89 stretches, the voice started 0.03 s or
  more before the first syllable, and 0.08 s at most. In 22 others, the script paired the wrong
  syllable.
- That says nothing of a syllable inside a word, nor of its end. Recordings of people gave no
  figure, since their rooms are not silent between words.
- So 0.08 s is the need, and the rest of the quarter is a choice. Nobody compared others by ear. The
  cost is that a person also hears the syllable before it, and the next one.

**The card raises a syllable until its loudest sample is 0.9 of the most that audio can hold.** The
page asks the browser for a microphone without gain, since that gain changes the sounds. So the same
person heard the card play very quiet.

- The syllable alone sets the gain, and louder audio around it is held under the same peak. The cost
  is that a soft syllable and a loud one beside it sound equally loud.
- Rejected: one gain for all that plays. A loud neighbour then sets it, and on 2026-12-25, 5 of the
  39 syllables of the phrases played at 0.24 to 0.43.
- Nothing is raised more than 100 times, which is a choice. Noise comes up too: where its loudest
  sample is 0.003, it plays at 0.3.
- `app/page/excerpts.nim` holds this, so `suites/test_excerpts.nim` holds its laws with no browser.

**The page hears silence while its card plays, and 0.3 s longer.** The loudspeaker comes back
through the microphone, so the page would write its own sound as speech. The cost is that what a
person says meanwhile is lost. The 0.3 s is a choice for the delay of a loudspeaker and a room, and
nobody measured it.

**`tools/page.nim drive` runs `tests/browser/suite_speech.nim` in Chromium on the built page.** It
opens 14 phrases as files, and plays one as a microphone, once before the model is there. It breaks
the microphone and takes the model away, and it reads the page with longer words at three widths.
Chromium changes the rate of a file itself, so the suite holds the sounds to a floor, and never to
an exact count. On 2026-12-25, 74 of 87 sounds came right, and none wrong. From the microphone, 13
to 16 of 18 came right.

- The page heard a phrase in a copy of the viewer of claude.ai on 2026-12-25, by hand. A person then
  used it on claude.ai, and named two faults of its card. Which device that was is not known.
- The suite plays each syllable of one phrase at half its level. It holds the sound against the same
  part of the recording, with its length, its loudness and its ends.
- Nobody listened to the sound of the card since then.
- One mode sets the clock of the worker, so the machine looks quick, then slow, then quick again.
  The suite says each phrase into the microphone there, as fast as the page hears it. So every
  machine reaches the same verdict, and 77 of the 87 sounds came right at `Quick`, with none wrong.
- Two other modes make the machine look quick too. A recording must still take the pace `Steady`
  there, and so must speech that waited for the model.
- One mode clears the page while the microphone hears, then stops and goes on. It also clears a
  recording that the browser still reads. Another mode takes the model away while the browser asks
  the person for the microphone.

**The drive gives each text the width that a person sees.** The Chromium of the store rounds each
glyph to whole pixels, unless the flag `--font-render-hinting=none` stands in `FLAGS_CHROMIUM`. So a
text that leaves its box for a person could pass there. In each mode, the suite reads the texts of
the heading and the buttons. It fails where each one is a whole number of pixels wide.
Measured by hand on 2026-12-31: `Open a recording` is 121 px wide without the flag, and 123.02 px
with it.

**The drive reads what Chromium writes, and drops it.** A pipe that nobody reads fills, and stops
Chromium at its next write. The page then draws nothing more, and a test fails far from the cause.
No page fills it today: in each of the 15 starts of one drive, Chromium wrote 1,913 to 2,926 bytes.
A pipe of Linux holds 65,536 (counted by hand, 2026-12-31). The cost is that the drive names no
message of Chromium where a page never reports its end.

**The drive ends Chromium and removes its profile, also where an answer to a request raises.** The
drive and `suites/test_drive.nim` are copies of those of `rictadni`. Its record gives the reason and
the three false programs that hold this (`contributor/bangu/rictadni/PROVENANCE.md`, Drive of the
tag page).

## Layout of the page

**Each part is as wide as the bar of the page, so a line of syllables ends only at its edge.** The
Architect asked each Lojban page for the whole width (#1920). A window of 1,920 pixels leaves the
text 1,841 of them. The cost is that the eye has a long way back to the next line there. The words
before the first speech stop at `60ch`, about 70 characters, since they are prose.

- `browser/suite_speech.nim` holds the edges of each part and the end of each line, in windows of
  2,560, 1,920, 1,280 and 390 pixels. It holds no wider window, and not the width of that prose.
- It repeats the seven syllables of one phrase to fill those lines. Real speech of that length would
  take minutes to hear.
- A line can start with a comma or a point. Chromium breaks a line on each side of a button, and
  each syllable is one.

**The card of a syllable stands in the sidebar that all Lojban pages share (#1920), and the times
stand below it.** The sidebar opens with the first of the two and closes with the last, and the
lines end beside it. So nothing lies over the text, and nothing of the sidebar stands there while it
holds nothing. Its rules are `STYLE_SIDE` of `ricysoho/style`, and `toggleSide` of
`ricysoho/sidebar` opens it.

- The cost is width. The sidebar takes 400 pixels of 1,280, and 196 of 390, so a phone then shows
  two or three syllables to a line.
- The other pages let the times float over the text, by the class `.frames` of the shared style.
  Here a person watches the times while new syllables come, so the two must not cover each other.
- Rejected: a card over the foot of the window. On 2026-12-27, it covered 45 syllables in the middle
  of a long text at 1,280 pixels.
- Rejected: the times above the text. A person who scrolled down and pressed `Times` saw nothing.
- Rejected: the times behind the text, stuck to the foot of the window. They hid the syllable that a
  person chose there. On a phone, `Tab` went to 16 syllables of 100 that they hid (2027-01-01).
- `fitSide` of the same module stays out. It makes room for the keyboard of a phone, and this page
  takes no typing.

**The text stays where the person reads it, as the lines change.** One syllable keeps its place in
the window. It is the chosen one where the person sees it. At the end of the page it is the last
one, so the page goes on to follow live speech. Elsewhere it is the first one below the bar.

- The page remembers that syllable until the person scrolls. Another one starts the same line once
  the lines changed. So the text would move by one line each time that the sidebar opens and closes.
- A page at its end can stop to follow live speech once a card opens there. The chosen syllable
  stays, and the longer text below it puts the end further away.
- **A text shorter than the window stays too**, as the shared sidebar lengthens such a page until it
  can scroll. Without that, the last syllable of one phrase went down by 54 pixels on a phone, and
  that of four phrases by 172 (2027-01-02). The mode `short` of `browser/suite_speech.nim` holds it.
- **The cost: the first line below the bar of a phone can move once, and then stays there.** The bar
  takes a second line beside the sidebar. Where that line would hide the syllable, the shared
  sidebar shows it 28 pixels below the bar. In a window of 390 pixels, that came at 63 of 84 places
  of a long text. The text went down by 28 to 60 pixels, and no text moved as the times closed
  (2027-01-02).
- So the page reads the place of its syllable once the sidebar has moved it. It would else take the
  first syllable of a short line for it. That one starts no line once the lines are long again, and
  the text then moves by one line. The suite holds that at eight lines.
- Where the bar takes no new line, a pressed syllable that it hides in part stays so, since the
  person pressed what they saw.
- **The buttons take as many lines beside the sidebar as without it, and scroll there.** One line in
  place of two moves a short text up, and the page cannot scroll above its start to undo that. A
  card on its first syllable then left the page 52 pixels further down, with `Listen` behind the
  bar. Five lines in place of two would move the text down by 200 pixels.
- A window under 331 pixels gives the buttons three lines, and two beside the sidebar. So that fault
  stays there.

**A key that moves to a button scrolls nothing.** `×` of the times gives the key back to the button
`Times` in the bar. The shared style tells the browser that the bar hides what stands there. So the
browser scrolled by 388 pixels at that act, although the button was in sight (2027-01-01).

## Ways of input

**One table names each action of the page, and button, key, typed line and file all read it.** The
Architect asked that each way of input alone reach every action (#1935D4). `app/page/actions.nim`
holds the table, and `contributor/common/tailor` derives the readers of lines and files from it. One
dialogue of that module takes them all in `app/page/ways.nim`. So each action runs in one place.

- **A person types the name of an action, or the words of its button**, as `clear` or `copy text`. A
  word that is one letter off waits for a yes, so a slip of the finger empties no page.
- **A syllable goes by its number, or as `next`, `previous`, `first` or `last`.** The page shows no
  number, since a test page stays light. So a person types `last`, and steps from there.
- **The field stands under the buttons, and `/` leads to it.** Rejected: the menu of `rictadni`,
  which opens over the page. It lists things that a person searches, and this page has none.

**The file of settings is the source of each setting and each key.** It is a text of NIF, which the
browser keeps, and a card shows it in the sidebar. The page has one setting, `times`, and three
first keys. A change of a setting rewrites its value alone, so a comment of a person stays.

- A line that the page cannot read loses itself alone, and the card names it.
- A text that a whole other one replaced stays behind the button `Bring back the text before`. The
  page forgets those at its end.
- A key goes by what it types, so `/` leads to the field on a German keyboard too. Where a key types
  no letter, digit or sign of the list, it goes by its own name or its place.
- A file can come from another person, so the name of a key opens no element of the page.
- **Cost:** two pages in one browser share the text, and the last one that writes it wins.
- **Cost:** the page shows nothing where a file names a key that no keyboard has.

**A browser lists files only after a press, so a voice alone opens none.** The page then leads to
the button, and says to press `Enter`. The drive meets this too, since an event of a script is no
press either. A voice cannot open the microphone either, since nothing hears it before that. These
are the two exceptions to #1935D4 here.

**`listen` is one button that turns, and `hear` and `stop` are its two halves.** So `stop` never
opens a microphone, and `hear` never closes one. Each says so where there is nothing to do.

**The mode `typed` of the drive reaches each action by lines alone, and then by keys alone.** It
judges each one by what the page shows after it. It also loads, breaks, swaps and keeps the file.
The native suite `test_actions.nim` holds the table, the places of syllables and the first file.

**The module doubles the script of the page**, from 0.66 to 1.35 MB, and the voice adds 0.09 MB. So
the page opens 30 ms later, 90 ms after its bytes came. A typed line takes 0.6 ms, and 14 ms the
first time. These are medians of 12 openings and 41 lines, on the machine of this delegate on
2027-01-02. The lines were timed before the voice came.

**Three parts are copies, since no version of `tailor` on `main` gives them (II.9).** They name a
pressed key, save a file, and bring a text back. `curator/teacher` and `rictadni` hold the
originals. Version 0.7.0 of `tailor` is to give all three (#2384), and the copies go with the pin to
it.

## Lines by voice

**A phrase between two pauses is a command where it is one of 23 known lines, and is text
otherwise.** The page cannot know what speech is for, so the whole phrase decides alone. `ko vimcu`
is a command, and `ko vimcu fa do` is text. A command leaves the text once its pause is heard.

- `src/tsicrepu/matches.nim` finds the known line that stands nearest to what was heard, by the
  letters that must change. A sound that is not clear counts half.
- `app/page/commands.nim` parts commands from text. Its suite says 400 speeches of text, commands
  and answers, and holds the text that is left against a plain rule.
- `SAYINGS` of `app/page/actions.nim` pairs each line with the one that a person types. So voice
  runs through the same dialogue as each other way of input.
- **Rejected:** a word that opens each command, as `ko` alone. It would cut lojban text, which holds
  `ko` too.
- **Cost:** nobody can write such a line alone as text by voice. They say it with one more word.

**The page obeys, asks or writes, by how far the phrase stands from the line.** One clear letter and
one unclear one can go wrong before it asks. Past three eighths of the line, the phrase is text.

- **The first bound counts letters, and no share of the line.** Two letters make other words also
  where the line is long, as in `ko jarco lo lisri`, which asks for a story.
- **A phrase that is other words is text**, as `ko citka`, which says to eat. One letter parts it
  from `ko ciska`. The build finds such phrases in the list of root words, and adds each line with
  `do` in place of `ko`. Cost: other words one letter away still run the line.
- **Where the page doubts, the phrase stays in the text until a yes.** So a wrong doubt loses
  nothing. Cost: a yes that the person types leaves the phrase there.
- **The page always asks before a voice empties it**, since somebody else can speak too. A yes or
  a no takes at most one unclear letter, because `ko'i` and `co'i` stand one letter from `go'i`.
- It also asks where a second line stands less than one letter further.
- A question lapses as the person goes on with other words, so a later `go'i` of their text answers
  nothing. A phrase with no clear syllable does not count as going on.

| Each line three times, 2027-01-02 | Lines | Heard | With doubt | As text | As other line |
| --- | ---: | ---: | ---: | ---: | ---: |
| Eight voices that the first trial used too | 552 | 504 | 35 | 13 | 0 |
| Five other voices | 345 | 283 | 56 | 6 | 0 |

- `Heard` counts `ko vimcu` too, which the page asks about in any case. One doubt named another
  line, where two lines stood alike.
- The bounds were set with both groups in view, so the second group is no fresh test.
- None of 410 phrases of plain speech and noise was taken for a line. The nearest stood at 0.43 of
  a line.
- **These figures are likely better than those of a person.** All 13 voices are of Kokoro, and the
  model learned from its speech. Nobody has said a line to the page yet.
- No subcommand repeats this trial, since the voices of Kokoro stay out of the repository.

**A voice stops the writing and leaves the microphone open, because it could else never start it
again.** The page then rests: it writes nothing, and only `ko tirna` or a typed `hear` wakes it. The
button `Stop` closes the microphone as before. So rest is a state of the voice alone.

- **Each speech holds its own rest.** The model still owes the end of a speech after the microphone
  stops, and the page promised to write none of it.
- The page obeys one phrase before it writes the next one, also where the model gives both at once.
- Some browsers copy only after a press. The page then leads to the button, as it does for files.

**The mode `spoken` of the drive reaches each action by voice alone, at the width of a phone.** The
suite answers in place of the model, since no recording that is free to take says these lines. It
also holds that the text stays in its place as the page asks. By hand on 2027-01-02, one voice of
Kokoro spoke six lines into the false microphone of Chromium, and each one ran.

**A model wrote the 23 lines, and no skilled reader checked them yet (XIII.10).** The parser of
`ricysoho` reads each one, and `suites/test_commands.nim` holds that. It also holds that no two
lines differ by less than three letters, save `go'i` and `na go'i`.

## Pace of the page

**The page asks the model at one of two paces, and live speech takes the one that the machine keeps
up with.** The page times each whole window, and starts from one of silence. Three windows in a row
of 0.3 s or less ask for the pace `Quick`, and three of more than 0.4 s ask for `Steady`. The first
change to `Quick` needs 7 s of one speech, since its first 5 s hold no whole window.

The table counts the 717 sounds of Figures, and the delays are of 2026-12-28:

| Pace | Right | Marked | Wrong | Slowest delay | Nine in ten within | Middle delay |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `Quick`, a window each 0.48 s | 593 | 102 | 10 | 1.37 s | 1.03 s | 0.81 s |
| `Steady`, a window each 0.96 s | 595 | 100 | 7 | 1.65 s | 1.43 s | 1.06 s |

- So the slower pace costs 0.25 s of delay for the middle syllable, and no sound. The delay is in
  the time of the audio alone, as in Live speech.
- Over the recordings, the model runs 302 times at the pace `Quick`, and 155 times at `Steady`. The
  subcommand `drive` holds these two, the counts and the delays.
- The browser also adds the time of the model. One phrase ran there at the pace `Steady`, on
  2026-12-28. Its slowest syllable came 1.8 s after its end, and half of them within 1.5 s.
- The suite has a budget of 4 s for that slowest one. Time on a clock moves with the load of the
  machine, so the budget shows only a page that falls behind.
- **The two bounds lie apart, so a machine whose speed stays changes its pace once at most.** Its
  times can vary by 14%, and `suites/test_paces.nim` holds that. The three windows and both bounds
  are choices.
- **A machine that `Quick` itself makes slow rests at `Steady`.** `Quick` runs the model twice as
  often, so a machine can be quick at one pace and slow at the other. Each fall doubles the windows
  that the way back needs, up to 96. In 1,000 windows, such a machine changes 27 times in place of
  333. The suite holds that count.
- A phone that gets warm should so fall to `Steady`, and come back once it is cool. That is expected
  and not measured, since nobody tried a phone.
- **A change of pace costs no sound, but it can cost delay.** On 2026-12-28, the recordings changed
  it each 3 s, in a run by hand that no subcommand repeats. They kept 593 sounds right where they
  began at `Quick`, and 595 where they began at `Steady`. The slowest syllable came 1.85 s after its
  end there, which is 0.2 s later than at `Steady` alone.
- **A recording takes `Steady`, whatever the machine is.** Nobody waits for its next syllable, and
  the model runs half as often, on windows a tenth longer. So on a machine that keeps up with
  `Quick`, the model needs about 55% of its time, which is reckoned and not measured. The cost is
  that the first syllable needs 0.48 s more of the audio.
- **Live speech that waited takes `Steady` too**, until at most 0.5 s of it waits. It waits while
  the model opens, or while the page hears a recording.
- **The first window can read too slow.** On the runner of 2026-12-28, the page chose `Steady`, and
  the later windows took 163 ms for each second of speech. A window grows with the first 5 s of
  speech, so a whole one took about 0.2 s there. That is an estimate from the machine of this
  delegate, where a whole one takes 0.49 s.
- The cause is not known. On the machine of this delegate, the first window of 40 took 0.59 s, and
  the third one 0.49 s, as each later one did. So the compiler of Chromium explains it only if it
  takes longer on the runner.
- A machine that cannot keep up falls behind, and the times on the page say so.
- **They tell the slowest syllable first**, since a person notices that one. They count only speech
  that the page could hear at once. What came while the model opened, or while the page heard
  a recording, waited by no fault of the listener.

## Tests

**`suites/speaker.nim` reads text as sounds, and it is written apart from the collector.** It
pairs vowels by CLL 3.5, and never asks the collector. So a text that reads back as its sounds
shows that two readings of CLL agree. Both come from one author, so a wrong reading that both
share stays unseen. The examples of CLL in `suites/test_leaves.nim` hold against that.

**`tests/measured/hear_recordings.nim` hears real speech through the real model.** The subcommand
`drive` fetches the archive of recordings, turns each one into WAV, and runs it. It hears each
recording whole and live, and counts what became of each sound that was said. It refuses an archive
of other bytes, since the counts speak of these alone.

**`tests/probes.nim` does once what a person waits for, and `koch check-costs` counts its work.**
Three of the nine probes are of the listener, four of the page, and two of the judge. The largest
one is a window of live speech. A count takes about 1 min on the machine of this delegate.

- **The model is in none of them**, though it takes most of the time. Its library picks its code by
  the processor, so a count of it moves with the machine. What the project itself decides is how
  often the model runs and how late a syllable comes. The subcommand `drive` holds both exactly.
- **Seven routines of other projects have a reason there in place of a probe** (#2319). One run
  reads the 582 words of the passage in 0.3 to 0.5 ms. It saves a file of 20 MB in 15 to 16 ms. Both
  were timed on the machine of this delegate on 2027-01-01.

**`tests/probes_page.nim` works the built page as a person does, and the guard of `tallier` counts
each act.** Thirteen acts stand there. The page opens, draws a whole text, and draws one more piece
of speech below it. A card opens, moves to an unclear syllable and closes. The times and the
settings each open and close, and a typed line opens the times. The last two acts copy the NIF and
clear the text.

`tests/costs_page.nim` holds the counts, and the drive compares them by
`tests/browser/guard_page.nim`.

- **The text has 930 syllables**, and the passage has 926. To draw or to copy a longer text costs
  more. A press costs about the same number of steps there, since the page searches by halves.
- **A stand-in takes the place of the worker.** So no model is loaded, and no clock of a machine
  decides a count. The guard counts nothing inside a worker, and `tests/probes.nim` counts the
  listener as compiled.
- **Each count is exact, so the guard takes no band.** Six runs on 2027-01-02 gave the same counts,
  three of them beside six busy programs. One run took 5 to 8 s.
- **The guard counts the page as it ships**, since each part of it is pinned. So no change outside
  this project moves a count.
- **Where a change of cost is meant, `recount` writes the counts again.** The commit that holds them
  says what the cost buys. A new Chromium in the store asks for a `recount` too. Where
  `LOJBAN_CHROMIUM` names another one, the guard says that it did not run.
- **Each act must leave its mark on the page**, or the guard stops. Else an act that broke would
  only look cheaper, and the next `recount` would keep it so.
- **Five faults were planted by hand on 2027-01-02, and the guard failed on each one.** The sidebar
  was laid out twice. A style of each syllable hung on the open sidebar. Each piece of speech drew
  the whole text again. A card closed, and left the sidebar open. The page sought the first syllable
  in sight one by one.
- **It counts how often the browser lays the page out, and never how long that takes.** So a style
  that makes each layout of a long text slower passes. The time to paint counts nowhere either.
- **What a handler leaves to a promise counts nowhere**, as what the page does once the clipboard
  answers, or once the browser decoded a recording.
- **No act reaches the sound of a card, the microphone or a window as narrow as that of a phone.**
  Nor does one reach a key, a change of the file by hand, or the copy of the text. An answer of the
  worker while the times are open has no act either.

**`suites/scorer.nim` counts the sounds, and a slow reference holds it.** The reference tries every
way to lay two texts beside each other. `suites/test_scorer.nim` compares the two over every text of
at most 4 letters, from two letters and the mark. It caught each of 10 changes made on purpose to
the costs and to the order of equal ways, on 2026-12-23.

The rules of the measure, and what it does not reach:

- **Each count is held exactly.** So better hearing fails too, until the code and the table of
  Figures both give the new count.
- **No processor that was tried moves a letter.** ONNX Runtime and `ffmpeg` pick their code by the
  processor, so a chance near a bound could fall on its other side. On 2026-12-24 and 2026-12-25,
  six machines gave the same text letter for letter with ZIPA.
- Those six are five runners and the machine of this delegate, a Xeon with AMX. The runners of Intel
  have a Xeon Platinum 8370C and a Xeon 6975P-C. Those of AMD have an EPYC 7763, an EPYC 9V45 and an
  EPYC 9V74. With the taught model, the EPYC 7763 and the machine of this delegate gave the
  same text too.
- **Nor does code for a lesser processor**, tried on the same days with each model. A small library
  answered the instruction `cpuid` without AVX-512, then without AVX and FMA too. Comment 8028492933
  on #1627 holds it. With ZIPA, `ffmpeg` also decoded without AVX2. In whole recordings, nearly each
  chance above zero changed with ZIPA, by at most 0.0009.
- **Nor should any move a guess.** With ZIPA, the likeliest two sounds of an unclear one differ by
  0.0063 at least in these recordings, on 2026-12-24. That is seven times the difference above.
- **The nearest chance stands close to its bound.** A trial put random noise on the log odds of each
  chance, 40 runs at each size. Noise of 0.0007 moved no count with either model. That is twice the
  difference that code for a lesser processor made with ZIPA. Noise of 0.0015 moved a count in 5
  runs with each model, by at most 2.
- **The cost is that a new `ffmpeg` can fail it with no fault here.** The store pins ONNX Runtime,
  and `ffmpeg` is a package of the machine. All six had release 6.1.1. So the subcommand prints the
  processor and that release first. Where a count moves, read the texts that it prints, then give
  the new counts.
- Rejected: a band around each count. No measured difference asks for one, and a band hides each
  small change of the rules. The counts of the record could then be wrong by as much as the band.
- Two larger differences were measured on 2026-12-23 with ZIPA, on paths that the subcommand never
  takes. The same model in full precision moved the chances by up to 0.0075, and no letter. Audio
  that `ffmpeg` brought to 16 kHz first moved one count by 3 in samples of 32 bits. In 16 bits, no
  count moved by more than 2.
- 7 of 8 changes made on purpose fail, by their counts of 2026-12-22. Three moved the bound 0.7, to
  0.6, 0.67 and 0.8. Three took audio from the window, before or after, and one gave silence more
  room.
- **It does not hold the bound 0.5 of a surer sound.** At 0.65, no count moved, since these
  recordings hold no quiet room and little noise.
- **It holds the stress of long words too**, where CLL 3.9 tells it from the text.
- Pauses, the edges of syllables and the stress of short words are printed, and no count holds
  them. The authors of the texts wrote pauses that a speaker can leave out.
- **`koch drive` runs it on the runner for each change of this project**, and `koch check` runs it
  before the push of each such change. On the machine of this delegate, it took 41 s on 2026-12-25,
  and 78 s where it built both programs first.
- **It checks the network that learns at the same time**, by `tests/measured/teach_network.nim`
  (Teaching). So the lines of both mix in what it prints.
- Rejected: a suite of `koch test` that hears the recordings. The suites would then need the model,
  the archive and `ffmpeg`, and `koch check` would hear the recordings twice.

**`suites/recorder.nim` makes a recording of any speech, with the chances of a recogniser that makes
no error.** So the rules of hearing meet speech made for each of them, with no model. Real words
then come back with each sound, pause and stress. That says nothing of how well the model hears.

**The laws cover each run of three sounds, stressed, unstressed or unclear, and seeded random
speech.** The random speech holds longer clusters and runs of pauses, which three sounds do not
reach.

**The speech of `suites/words.nim` pauses only where CLL 4.9 asks for it.** It holds each
gismu of the list of the parser, and each single cmavo but the few that change how the words
around them read. It holds no lujvo, no borrowed word and no name yet.

## Passage

**One passage, read aloud, tests each pair of sounds.** The Architect asked for a text to read that
holds as many combinations as it can, in as few words as make sense (#919). A pair is two sounds
beside each other inside one word, since each sound changes the other in the mouth. The words of
lojban can hold 423 pairs, names aside, and `app/teaching/passage.nim` holds each one.

**The passage is the tale that all lojban projects share.** The Architect ruled that they show the
same five example texts, and rules on each change of one (#1605). So the passage takes `TEXT_TALE`
of `ricysoho/samples`, and holds no copy of it. This project adds a title to read first, what each
part means in English, and which lines a speaker reads at once.

- **A changed tale stops the build** until someone reads each meaning again, since no test can tell
  whether English fits lojban. `passage.nim` holds a digest of the tale, and the first words of each
  part.
- **The subcommand `passage` prints it**, and `judge` names its places in the same way: the title,
  then sentences 1 to 28.
- **A recording fits only the words that it holds.** A change of the tale gives an older recording
  false slips and a wrong score. The cost is that such a recording no longer compares with a new
  one. No copy of an older tale stands here, since git keeps it.

| Pair | Count | CLL |
| --- | ---: | --- |
| a consonant, then a vowel | 102 | 3.1 |
| a vowel, then a consonant | 102 | 3.1 |
| two consonants | 179 | 3.6 |
| two vowels with `'` between them, and the name `y'y` | 26 | 3.5 |
| a diphthong | 14 | 3.4 |

- **The pairs come from CLL and from the parser, and never from the passage.** So
  `suites/test_passage.nim` fails where a change of the text loses a pair. It also asks the parser
  to read each sentence and each word.
- **No part that a speaker reads at once is idle.** Each one after the title holds a pair that no
  other one holds, by the same suite. Two lines inside such parts hold none alone. Another project
  needs `.i le bloti cu xe klama`, and the story needs `.i xy. bevri ky.`.
- **It is a story, and that is its cost.** It takes 582 words and 2,055 letters. A search over the
  word lists of the Logical Language Group found 124 words that hold the same pairs, but `dl`. A
  person reads such a list in another voice than a story.
- The story is the hare and the tortoise of Aesop, told anew, so no licence binds it. A model wrote
  its words, and no skilled reader has checked them.
- **Six words are not in the lists**: `ganynalci`, `judli'u`, `saxmle`, `sipxau`, `tepfau` and
  `xagmau`. The parser builds each one from words that are. No listed word holds `dl`, and only
  `rapxelcli` holds `px`.
- The 17 recordings hold 179 of the 423 pairs, and the sound `y` 4 times. The passage holds `y` 59
  times.
- **What it leaves out**: most runs of three consonants, the pairs that only names hold, and pairs
  across two words. Names alone hold `iy`, `uy`, and `'` between `y` and another vowel. A speaker
  may pause between two words, so no text settles those pairs.
- **The subcommand `score` hears one reading, and keeps nothing of it.** It prints the count of
  sounds, and each pair that failed, for the whole reading and for live speech. It does so with
  ZIPA, and then with the taught model. It holds no count, since the Architect ruled that such a
  recording stays private for now (#919D13).
- **A reading is repeated from time to time, so two things can move its count: the speaker and the
  listener.** ZIPA stays pinned, so it is the model that never changes. The window and the rules of
  this code still can: a shorter wait took ZIPA from 528 right sounds of Figures to 513 live. So one
  version of the code scores both files, where both hold the same words. Where the count of ZIPA
  then moves between two readings, the speaker or the room moved it. The cost is that the Architect
  keeps the file of each reading.

## Slips

**The subcommand `judge` names each sentence of a reading that the speaker should read again.** The
Architect ruled so (#919D14), since a slip of the speaker must teach no model. It names the word,
what was heard, and the time. A file can hold any run of sentences, as the whole passage or one that
was read again. One walk of the best path compares each run, so the program finds out which.

**A slip is a sound swapped or missing, or a sound that the text lacks.** `alignments.nim` lays the
text over the speech by its best path. Between the two neighbours of a sound, it then weighs that
sound against each other one, and against silence. The weight is the logarithm of how much likelier
the other one makes the audio.

- **A sound that is only unclear is no slip.** Its weight stays low, since nothing else fits better.
- **A sound that lojban lacks is no slip in place of one of the text.** A speaker with an accent
  still means that sound, and a model should learn the accent. Where the text has no sound, it is a
  slip, as speech of another language is.
- **The whole gap between two sounds is weighed**, however long the speaker pauses. A wrong word
  before a pause would teach otherwise. Before the first sound and after the last one, half a second
  is weighed, since no clip takes more audio there.
- Rejected: the text that the listener writes, laid beside the passage. In a synthetic reading of an
  earlier passage, ZIPA got 69 of 2,036 sounds wrong, missing or extra. So it would name almost each
  sentence.
- `suites/test_slips.nim` holds that each kind is found at its place. It takes 300 random sentences,
  whose chances are made. A right reading has none.

**The judge should never have learned from the speaker.** A model that did can take a habit of the
speaker for the sound itself, and then hear nothing wrong. A mark in its file says so (Teaching).

**The taught model judges.** In the tables and the text below, it is the model of `teach`.

**Both bounds are a weight of 4, chosen on synthetic voices** that taught nothing, on 2026-12-24.
The model of the trial chose them, and that of `teach` judged later (Figures). Each row counts how
many of 40 random sentences the judge named, of 27 sounds each:

| What the voice did | `teach` | Trial | ZIPA |
| --- | ---: | ---: | ---: |
| read the text | 4 | 4 | 11 |
| swapped one sound for a near one | 29 | 27 | 29 |
| dropped one sound | 33 | 32 | 35 |
| skipped one word | 40 | 40 | 40 |
| said one word twice | 39 | 38 | 38 |

- **One swapped sound in four is missed, so some errors still teach.** Most of those are vowels
  that lie near, as `a` for `y`.
- **Some right sentences are named too**, so the speaker hears that place and decides. In synthetic
  readings of an earlier passage by two voices, the model of `teach` named 2 and 5 of its 29 parts.
  ZIPA named 15 and 14.
- Some of those are true slips of the voice. In another count, 17 of 28 names were an `r` or an `x`
  that a voice said as an `h` or not at all.
- **Real people have few slips named.** Over the 717 sounds of Figures, the model of `teach` named
  10 slips on 2026-12-25. The 15 single phrases held none, the prayer 9 and the poem 1. One of them
  is `ce sfari`, where the text has `se cfari`, and ZIPA heard that too. Nobody listened to each
  one.
- Those speakers know lojban, and a learner makes other slips.

**A noisy room makes slips that the speaker never made.** So the judge first counts the sounds of
the text that are clear, and refuses a recording with less than 70% of them. This table spoils the
same 40 right sentences, on 2026-12-24, with the model of the trial as judge. It gives noise by how
many decibels it lies under the speech:

| What the room did | Sentences named | Sounds clear |
| --- | ---: | ---: |
| nothing | 4 | 87% |
| noise at 30 dB | 5 | 88% |
| noise at 20 dB | 9 | 84% |
| noise at 10 dB | 11 | 75% |
| a soft echo | 4 | 86% |
| a loud echo | 7 | 85% |
| a soft echo, and noise at 20 dB | 8 | 85% |

- Another draw of the noise moved a count by up to 3, on the same day.
- The bound of 70% lies below the noisiest row, and is a guess. Each sentence has to reach it too,
  since one mumbled sentence hides in 28 clear ones.

**A sound that goes wrong often is a habit, and the judge names it on its own.** That takes 3 slips
at least, in 10% of the places of that sound. So the speaker practises one sound, and does not only
read many sentences again. One Chinese voice of Kokoro taught nothing. Its two readings of an
earlier passage had 18 and 22 of the 29 parts named, on 2026-12-25. Of its 85 places, `r` went wrong
in 15 and 13.

- So a voice that lacks a sound has most sentences named, and reads most of them again.
- A learner can get no right reading of such a sentence for some time. The cost is that this voice
  then teaches less than it could.

**The judge names a long word whose stress fell on the wrong vowel too**, since the parser finds
words by their stress. `slips_stress.nim` reads the chance of stress where each vowel is clearest.
It names a word where both of these hold:

- another vowel than that of CLL 3.9 is stressed itself, with a chance of 50 or more
- the logarithm of its odds is more than 2 above that of the right vowel, so its odds are at least 7
  times as high.

The listener writes a capital from 60 on (Stress), so a word can be named whose capital it left out.
A stress on a syllable with `y` is never named, since the rule of 3.9 counts no such syllable.

**Such a word still teaches its sounds**, since the course learns no stress from the speaker. So the
judge asks the speaker to practise that sentence, and counts it as no sentence to read again.

**It finds about two such words in three, and names about one right word in a hundred.** Voices of
Kokoro stressed some long words elsewhere, on 2026-12-26. Five of them taught nothing:

| Speech | Stressed elsewhere, named | Stressed by the rule, named |
| --- | ---: | ---: |
| random sentences, five voices, which chose the bounds | 122 of 170 | 4 of 430 |
| the same, with noise at 20 dB | 116 of 170 | 8 of 430 |
| the same, with noise at 10 dB | 113 of 170 | 9 of 430 |
| the passage, the same five voices | 124 of 196 | 8 of 929 |
| the passage, six voices of the practice page | none there | 0 of 1,350 |

- **The voices differ much.** In the passage, it found from 18 of 38 for one voice to 31 of 38 for
  another. A voice does not always say the stress that its symbols ask for, so no judge can find all
  196. Of the 124 names, 123 give the vowel that the voice was asked to stress.
- **One Hindi voice has 7 of the 8 false names of the passage.** Five of the six voices of the
  practice page taught the part that tells stress, so their row says less.
- Where a speaker stresses one long word in 20 elsewhere, about four names in five are true. That
  follows from the row of the passage, and nobody counted it.
- Of the 65 long words of the 17 recordings, it named one, in the prayer. With ZIPA as the model, it
  named the same one. Of the 24 long words that the Architect read, it named none.
- **A word that lacks a vowel names no stress.** Where a speaker leaves a long word out, its other
  vowel takes the stress of a word beside it. The five voices left out 145 long words of the
  passage, one in each part, and 12 of those had such a false name.
- `suites/test_slips_stress.nim` holds the law over random sentences whose chances are made, and
  `suites/test_reports.nim` holds what the judge prints. `reports.nim` writes that.

Rejected, each one tried on the random sentences:

- **The distance of 2 alone.** It named 133 of the 170, but 8 of the 430 too. It also named a word
  of the Architect where neither vowel had a chance above 20.
- **A clear vowel beside that distance**, in place of a stressed one. It named 130 and 8.

## Repeats

**A word that the speaker says again counts once, at its best.** The Architect says a word again
where it went wrong, reads on, and ruled that the worse ones may go (#919). So `judge` and `teach`
cut them out before anything else reads the recording.

- **The best path through the text can go back.** It can leave any sound, and go back to the start
  of its word or of an earlier one, at a weight of 2. A word that breaks off costs 1 more, so that a
  whole word wins where both fit alike.
- **It can also go back to the start of an earlier sentence**, even before the one that opened the
  recording. `findSentences` and `findPasses` of `alignments.nim` share this. A sentence that is
  said first, and never again after an earlier one, is in no run. The cost is that `judge` says
  nothing of it, but the sentences that it names show that it is not there.
- **A run ends after a sentence that the speaker said, and that no later one follows.** Where the
  last word of a file goes wrong, going back costs less than that word does. So a path that could
  end anywhere went back, said nothing more, and left an empty run.
- **Each word is weighed in each pass.** Its weight is how unlikely each of its sounds is at its
  clearest frame, and how much each extra sound inside it weighs. Each repeat holds how much better
  the words are that stay. So `judge` says where the words that it cut were as good, or a little
  better.
- **A later saying wins, unless an earlier one is better by 2 for each later one.** The speaker had
  a reason to go back. The 2 is a guess. This choice weighs no stress, so a saying with the wrong
  stress can win, and the judge then names it (Slips).
- **What stays keeps its order in time.** So a word that is said again only after the text ends
  stays a slip. The cost is that the speaker says it again at once, or reads the sentence again.
- **A cut leaves up to 0.2 s at each side, where the model hears no sound.** Those frames can still
  hold voice, since the model names a sound in few of its frames. A cut keeps each frame beside a
  word where the model does hear one. A soft `x` starts before the frame that the path gives it. No
  cut passes the next sound of the path. Each side then fades over 10 ms.
- The model hears the joined reading once more, since the sounds beside a cut have other neighbours
  there. The cost is that a recording with repeats is heard twice.
- `judge` can write the joined reading to a second file, so that the speaker hears it. It raises
  that file to 0.9 of full height, and refuses a name that exists.

`suites/test_repeats.nim` holds these laws over random sentences whose chances are made. Where one
saying is wrong or broken off, it takes only repeats of 5 sounds or more. There, less than 1% of
slips stay beside a cut, since a short wrong sound can look like silence. The judge then still names
them.

**The judge finds nearly each repeat, but for a short word that went wrong and was said again
alone.** Five voices of Kokoro that taught nothing said random sentences on 2026-12-26. Each cell
counts the repeats found, of those said, by how many sounds the word has:

| What the voice did | 1 or 2 sounds | 3 or 4 | 5 or more |
| --- | ---: | ---: | ---: |
| read the text | 0 of 30 | 0 of 30 | 0 of 30 |
| said the word twice | 28 of 30 | 30 of 30 | 30 of 30 |
| said it with a wrong vowel, then right | 16 of 23 | 23 of 24 | 28 of 28 |
| said it, then the word before it and it again | 25 of 25 | 24 of 24 | 25 of 25 |
| said it with a wrong vowel, then the same | 17 of 19 | 19 of 19 | 24 of 24 |

- **So a speaker who repeats a short word should start from the word before it.** The README and the
  practice page say so. A path can take a wrong sound for one of the text, or hear two extra sounds.
  The second costs less, so a short repeat can look like that.
- **It saw no repeat where none was.** That holds for these 90 sentences, for six readings of the
  whole passage by voices of Kokoro, and for the 17 recordings of people.
- **These speeches chose the weight of 2.** At 4, it found 12 of the 23, and at 3, it found 14. At
  1, with 0.5 for a word that breaks off, it found no more, and saw one false repeat in the six
  readings.
- After the cut, 263 of the 301 sentences with a repeat had no slip in that word or beside it. Of
  the right ones, 83 of 90 had none. The model did not hear the joined reading again for this count.
- One whole passage took 16.0 to 17.3 s to judge, and 2.7 GB of memory. Without the names of stress
  and the end of a run, it took 15.7 to 18.1 s. Each figure is of four runs, on the machine of this
  delegate, on 2026-12-26.
- Rejected: a cut by hand. It took one soft sound with it, in the first reading of the Architect.

## Words read again

**A speaker reads again only the words that went wrong, and `judge` puts them into the old
reading.** The Architect asked for this on 2026-12-28 (#919), since a whole sentence costs more time
and brings new slips. `app/teaching/splices.nim` does it.

- **A short recording says itself which words it holds.** `findSentences` takes each word of the
  text as a sentence of its own, and gives the run of words that fits best. So the speaker names
  nothing, and can also say a word twice there.
- **Where the text holds the same words twice, those that the reading says worst are meant.**
- **Only a word that is right in the recording is taken.** The model must hear one of its sounds
  clearly, and find no slip in it, by the bounds of Slips. `judge` names each slip that it found
  there. So silence and noise change nothing. The cost is that a right word can look wrong, and the
  speaker then reads it once more.
- **Each right word is weighed in both recordings**, as Repeats weighs a word that was said again.
  The new one gains 2, since the speaker had a reason to read it again. The result holds the weight
  without that 2, and `judge` says so where the old word was as good.
- **The run of words that gains most is taken.** So each short recording brings two cuts at most.
  The cost is that an old word that was better falls out where both words beside it gain more.
- **The old reading is cut by the path of the text without each word that the speaker left out.**
  The path of the whole text puts the sounds of such a word into the words beside it. Three words at
  each side are enough for that path.
- **A cut keeps quiet as in Repeats, and stops before the first clear sound of another letter.** A
  wrong word stands off its place in the path. Without that bound, both sides of a cut could keep
  the same frames of it.
- **A word that falls out can say the same sound as the word beside the cut.** The cut then takes
  the one that stands nearest to its own word.
- **The recording gets 0.2 s of silence at each side**, since a trimmed file can open in the voice.
- **The words come at the level of the words beside them**, by the height of the voice in its
  sounds. The speaker can sit nearer to the microphone the second time.
- **The model hears the joined reading once, after all recordings.** `judge` then gives all times by
  it.

`suites/test_splices.nim` holds these laws over random sentences whose chances are made. Of 32
faults planted there on 2026-12-28, each one fails it.

**The joined words come out nearly as well as words that were right at once.** Five voices of
Kokoro that taught nothing said 72 random sentences on 2026-12-28, after the design was fixed. One
word of each was wrong or missing. The same voice then said the word again, alone or with the words
beside it, at 0.3 of the level. Each cell counts the sentences with no slip in that word or beside
it:

| What the voice did first | Before | Word read again alone | With the words beside it |
| --- | ---: | ---: | ---: |
| said the word with a wrong vowel | 9 of 72 | 62 of 72 | 67 of 72 |
| left the word out | 1 of 72 | 63 of 72 | 67 of 72 |
| read all of it right | 69 of 72 | 69 of 72 | 68 of 72 |

- **The word was taken in 267 of the 288 joins of the first two rows.** In the other 21, the judge
  did not find the new word right, so the speaker would read it once more.
- **Silence and noise were taken in none of 432 tries.** Another word of Lojban put something into
  the reading in 9 of 216.
- **A wrong new word still slips through, as in Slips.** Where the old word was missing, a new one
  with a wrong vowel was taken in 15 of 72. Where the old word was right, it was taken in 6 of 72.
- **A join leaves a short pause.** These sentences gave 391 cuts. The quiet at the cut had a median
  of 0.12 s, and was 0.21 s or less in nine of ten. In 62 cuts the voice went on through it.
- **Nobody judged by ear how a join sounds.** The model hears no slip there, which says nothing of
  the melody of the sentence.
- **The cost:** the whole passage took 15.6 s to judge. One recording of silence made that 16.6 s,
  and two sentences read again made it 29.9 s, since the joined reading is heard again. Each figure
  is of one run, on the machine of this delegate, on 2026-12-28.

Rejected, each on 72 other sentences of the same voices:

- **The weight alone decides, with no bound on slips.** Silence then took the place of a word in 20
  sentences where a word was missing.
- **The path of the whole text cuts the reading.** Then 50 of the missing words that were read again
  alone had no slip, against 64 with the path that leaves them out.
- **The share of clear sounds that Slips asks of a whole reading.** A word of two sounds has none,
  half or all of them clear.

Not tried: a real speaker who reads words again on another day, or in another room.

## Recordings

**One archive holds the 17 recordings that the figures below use, for a release of this
repository.** The Architect ruled so (#1588D1). The store serves the archive from the release
`recordings-1.0.0`, so the runner hears the same bytes as each machine. The subcommand `pack` builds
the archive, and `tools/recordings.nim` lists each recording with its day, its digest and its text.

- **The bytes are the same on each run.** The names are sorted, and the entries share one time and
  one owner. The format and the size of its blocks are fixed, and `tar` reads no option of the
  machine. Verified by `suites/test_recordings.nim` on files of its own, whose archive has a fixed
  digest. The `tarfile` of Python 3.13 wrote the same bytes for them, on 2026-12-22.
- **The digest of the whole archive stands beside the list.** `pack` refuses other bytes, so each
  change of a text or a credit takes a new version. No suite holds this, since it needs the network.
- **The recordings come from the Internet Archive, and not from Wikimedia Commons itself.** It keeps
  the files of Commons by day, so an address names one version of a file. Commons gives the newest
  version alone, and it refused many requests.
- **The digests prove the bytes, and not the credits.** The page of each file on Commons names its
  author and its licence. All 17 pages were read by hand on 2026-12-22, and `CREDITS.md` in the
  archive repeats them.
- **The text of the prayer ends at 42.3 s of 54.8 s.** Nat Krause then says a praise that no source
  here spells. The file of texts gives that end, so a test can stop there. The end was found from
  what the model heard, so no other ear confirms it.
- The text of the prayer comes from the article Lojban of the English Wikipedia, without two lines
  that the speaker leaves out. The text of the poem comes from the page of its recording. Both sites
  give their text under CC BY-SA, and the credits link version 4.0. Commons names no version in the
  line that was read, so 4.0 is assumed there.
- Rejected: one row of the store for each recording. The words of a third speaker would then take
  195 more rows, so they get an archive of their own.

## Toolchain

**The compiler is pinned exactly, at the version this project was verified on**: `requires "nim ==
2.4.4"` in `tsicrepu.nimble`. The parser pins the same version.

**`protobuf_serialization` reads and writes the model that learns, and the prepared speech.** ONNX
is a format of Protocol Buffers, which the rule of data asks for too (CONTRIBUTOR.md, Data). Its
commit, its six packages and their licences are those that the record of `rictadni` gives.

- The package cannot generate a message that holds itself, as a graph of ONNX does in a branch. So
  `network.proto` reads the inner graph as bytes, and `networks.nim` decodes them where a step
  needs them. The bytes of the file are the same either way.
- A field that holds zero is not written, so a written file differs from the published one in 4,774
  bytes. ONNX Runtime gave the same output from both, bit for bit, on 2026-12-24.

**LibTorch 2.15.0 gives the slopes**, for processors alone, in a package of conda-forge. It loads
libraries of 13 more. `tools/speech.nim` names the 14 packages, and the store of the repository
holds the digest of each one. The cost is 93 MB to fetch, 525 MB on disk, and a build by `nim cpp`.
Each licence is open, as the index of conda-forge gave them on 2026-12-24:

| Licence | Packages |
| --- | --- |
| Apache 2.0, the second one with the exception of LLVM | `libabseil`, `llvm-openmp` |
| BSD, three clauses | `libtorch`, `libprotobuf`, `_openmp_mutex` |
| the same, for OpenBLAS | `libopenblas`, `libblas`, `libcblas`, `liblapack` |
| BSL 1.0 | `sleef` |
| GPL 3 with the exception of GCC | `libgcc`, `libgfortran5`, `libstdcxx` |
| Zlib | `libzlib` |

- Rejected: the archive of PyTorch, in version 2.16.0. It holds oneMKL of Intel, which PyPI lists
  under a proprietary licence. The Architect lets only open material in (#919).
- The Architect lets the store fetch them from `anaconda.org`, as long as no Python and no program
  of Conda comes in (#1742D1). None of the 14 brings one: on 2026-12-25, `find` met no Python file
  and no program of Conda among their 10,393 unpacked files.
- **The open library is slower by 14%.** The same 25 steps of a course took 123 and 126 s with it,
  and 110 and 109 s with that archive, on 2026-12-24. Both gave the same losses to four digits.
- By `nm -D`, neither `libtorch_cpu.so` nor OpenBLAS names a routine of oneMKL.
- **LibTorch and BLAS also come in builds `mkl`, whose own licence is open and which need oneMKL.**
  `suites/test_speech.nim` refuses a pin of such a build. No check reads any other licence, so
  whoever moves a pin reads what each package needs, and the licence of that.
- The index lists four more packages for LibTorch: `onednn`, `fmt`, `libuv` and `libgfortran`. The
  first three hold libraries that nothing here loads, and the last one holds no file.
- Each package was at least 9 days old when it was pinned, since a release can be hijacked.

## Figures

**How well it hears** is counted on 717 sounds of 17 recordings, by two speakers, on 2026-12-25. Nat
Krause reads a prayer, and a poem that Dániel Arató wrote (CC BY-SA 2.5). Lukys says 15 phrases (CC
BY-SA 3.0). All come from Wikimedia Commons, in the versions of 2006 and 2011 that the Internet
Archive keeps by day.

The subcommand `drive` gives each count, and holds those of all recordings. `ffmpeg` turns each file
into WAV, and the prayer ends at 42.3 s, where its text ends. Each count aligns the text with what
was written, and leaves out pause and stress.

| Of the sounds said, whole | Poem, 328 | Prayer, 286 | Phrases, 103 | All, 717 |
| --- | ---: | ---: | ---: | ---: |
| written right | 295 | 257 | 92 | 644, 89.8% |
| marked unclear | 24 | 15 | 10 | 49, 6.8% |
| written wrong | 2 | 6 | 1 | 9 |
| missing | 7 | 8 | 0 | 15 |

| Of the sounds said, live | Poem, 328 | Prayer, 286 | Phrases, 103 | All, 717 |
| --- | ---: | ---: | ---: | ---: |
| written right | 268 | 233 | 92 | 593, 82.7% |
| marked unclear | 49 | 42 | 11 | 102, 14.2% |
| written wrong | 3 | 7 | 0 | 10 |
| missing | 8 | 4 | 0 | 12 |

Of the 656 sounds that it wrote from whole recordings, 98.2% are right, and 3 of them were never
said. Of the 603 that it wrote live, 98.3% are right. With ZIPA, the rules of CLL raised the share
for whole recordings from 96.9% to 98.2%.

It wrote 55 marks for the whole recordings. Of these, 49 stand for a sound that was said, and 6
stand for none, as where one unclear sound gives two marks. Live, 18 of 120 marks stand for none.

**What teaching gives** is counted on the same recordings, on 2026-12-24. The counts come from audio
that `ffmpeg` brought to 16 kHz first, so they differ by up to 2 from the ones above. Live, the
listener had 0.48 s of audio after the new part. No course heard a recording of this table. The
synthetic voices said 1,124 sounds.

The column of `teach` is the model that hears today. It is one course of 1,200 steps by that
subcommand, on the archive of PyTorch, before the open library came in. The other two courses ran in
a trial in Python, which `teach` replaces. Trial alike means the same two kinds of speech. Each
course ran once.

| Sounds written right | ZIPA | `teach` | Trial alike | Trial, people alone |
| --- | ---: | ---: | ---: | ---: |
| recordings, whole, of 717 | 612 | 643 | 649 | 596 |
| recordings, live, of 717 | 529 | 594 | 601 | 566 |
| synthetic voices held back, live, of 1,124 | 838 | 920 | 930 | 872 |

- Live, the model of `teach` wrote 9 wrong sounds, and ZIPA wrote 12.
- `teach` and its trial differ by 7 sounds live. Two courses are too few to say whether that is
  chance.
- Of the 65 sounds that it gained live, 60 are of Nat Krause, who speaks the poem and the prayer. So
  the gain of another voice is hardly tested.
- **A taught model needs less audio after a sound.** The table gives the sounds right live, of 717,
  where the listener waits for other lengths of audio:

| Audio after the new part | ZIPA | `teach` | Trial alike |
| --- | ---: | ---: | ---: |
| 0.48 s | 529 | 594 | 601 |
| 0.24 s, as chosen | 514 | 591 | 588 |
| 0.12 s | 472 | 587 | 583 |

**Cost**: 61.0 s of speech took 2.8 s for the model. That is the middle one of three runs in release
mode, on the 2 threads that `listen` uses, on 2026-12-22. The spectrum of 61 s took 0.14 s of one
thread, the least of 15 runs, on 2026-12-24. Both ran on the machine of this delegate. The section
Recogniser gives the memory.

## Open questions

- How well does it hear a voice that no bound was chosen on? The Architect ruled that published
  recordings test it for now (#919D2). They are the 17 above, and 195 single words of a third
  speaker (CC BY-SA 4.0). Wikimedia refuses to serve those words to the machine of this delegate. So
  each figure here comes from the recordings that chose the bounds.
- How much do recordings of the Architect teach? The Architect ruled that they join the training
  (#919D2), and that they stay private for now (#919D13). So none enters the repository or a release
  of it. The best ones stand on a page of claude.ai that the Architect alone can open. A model that
  learned from them can carry something of that voice, so it stays private too.
- How well does the course serve the Architect? The first reading of that voice came on 2026-12-26,
  and holds 3 of the 29 parts. That is too little for a course, so a synthetic voice stood in for
  it. The newest reading should judge each course before it teaches anything.
- How does the model learn to write nothing where nobody speaks (Live speech)? A course could teach
  it rooms with no voice, whose chances are all silence. Each such room needs an open licence.
- How does a syllable come sooner still? It settles once the sound after the next vowel ends, or a
  pause comes, since the consonants between two vowels can close it. The window and its wait take
  the rest.
- How well does the listener do with a real microphone and a real room? The judge heard three takes
  of the Architect from one, on 2026-12-26, and 90 to 95% of their sounds were clear. The microphone
  gave them at about 1% of full height. Live, it heard one recording through a virtual microphone,
  and recordings that were mixed into rooms.
- How fast is the page on a phone (Page)? Only the machine of this delegate timed it.
