# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-28 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 5cdb5d966444c9ff |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from the brief of the Architect on repository issue 1935. It replicates
no authority, so its suites are named by behaviour. There is no vendored source, and the module
takes the standard library alone.

The name is that of a person who fits one coat to one person, as each project under `curator/`
takes the name of a trade.

## Purpose and limits

**Every act is reachable by each medium alone, and media also work together.** The Architect ruled
the first half (#1935D4). A medium is a way in which a person gives a command. Here it is touch,
keys, text, voice, eyes, swipes, or one button for a person who can press nothing else.

- **The module holds no page and no colour.** A page turns each event into a signal of the dialogue,
  and draws what the dialogue holds. So a terminal or a window can stand in its place.
- **Not tried: a real microphone, a real eye tracker.** The suites call the signals, and the drive
  feeds words and a pointer in their place.
- **An act where the course matters, and not its end, has no good form here.** To play an
  instrument is such an act. If much of a later program is like that, the text form is wrong as the
  base.

## Acts and their parts

**An act names the kinds of its parts, and nothing of any medium.** So the table of acts is the
whole interface, and a new medium needs no change to any act. There are six kinds: a thing, a place,
a direction, a stroke, an amount and a text. They follow the six acts of Foley, Wallace and Chan
(1984), where a stroke is called a path.

- **The six kinds were enough for a desk and for the settings of an editor.** Each kind has an act
  in `programs/desks.nim`. A setting takes a thing, an amount or a text.
- **A value out of a short list is a thing**, as `dark` for a theme. So the same steps choose a
  theme and a cup. Rejected: a seventh kind for a choice, which each medium would have to learn.
- **A program is a state and an enum of acts, with nine routines.** `dialogues.nim` lists six, and
  `lines.nim` three. Nim finds them by their types. A missing row stops the build, since `needs` is
  a `case` over the enum. Rejected: an object of routine pointers, which the compiler checks later.
  Cost: the error for a missing routine appears inside the dialogue, and not in the program.

## Places

**A place is its row and then its column, as `45`** (#1935D16). The surface has nine rows of nine
cells. Two more digits split that cell again, so `4527` stands inside `45`.

- One number then works when typed, spoken, scanned and kept in a file. It holds no size of a
  screen, so a phone and a wall keep the same places.
- Nine is odd, so the middle of a cell is the middle of its middle cell. So each place has one
  shortest name. Verified by `test_places.nim`, over all 531,441 places.
- Rejected: a letter with a digit, as `d5`, since a microphone confuses letters. Rejected: pixels,
  which nobody can say, and which change with the screen.
- Precedents, read in extracts on 2026-12-27: MouseGrid of Dragon splits the screen into nine areas
  again and again. Voice Control of Apple numbers a grid. New here is that the number is also the
  place in the file.
- Cost: a cell takes the shape of the surface, so equal steps right and down can differ in length.

## The hand and the signals

**All media share one hand.** The hand is one place, and the thing that stands there. Eyes, arrows,
digits, swipes and a finger move it, and any medium can take what is under it. So eyes aim and a key
takes, and no code joins those two. Verified by `test_dialogues.nim`.

- **An aim never runs an act**, since eyes also look at what they do not want. `give`, `take` and a
  step onto a direction are deliberate, and the last of them runs the act.
- **A medium that takes the hand where nobody moved it gives that part itself.** Without this rule,
  the first take of a dialogue would count for a medium that did nothing.
- **The same place taken twice ends a stroke**, so one signal both adds to a line and ends it.
- **Steps go from thing to thing in the order of reading**, and not from cell to cell. So a step
  also reaches a thing that another one covers. Verified by `test_dialogues.nim`.
- **An act can last**, as each setting does. It then stays open once it ran, and each step runs it
  again. Cost: each such step is one act to undo.

**What each medium alone costs, in signals, over 537 acts on the desk.** The suite walks each thing
with each cell, direction and size, and takes samples of strokes and words. One signal is a key, a
swipe, a tap, or a wait of the one button. Taken on 2026-12-28, and the suite holds the most:

| Act | Keys, most | Swipes, most | One button, most |
| --- | --- | --- | --- |
| move | 9 | 8 | 23 |
| push | 7 | 6 | 10 |
| size | 7 | 7 | 12 |
| join | 10 | 7 | 11 |
| draw, three places | 13 | 14 | 45 |
| write, nine letters | 14 | 34 | 87 |
| remove | 6 | 5 | 11 |

- A swipe counts as one signal, however many steps it goes. Nobody measured whether a person can
  swipe exactly four steps.
- One wait of the button is 1.1 seconds on the test page. So a note of nine letters takes about 95
  seconds at most, and that is derived, and not timed.

## Text and files

**Each act has one form in text**, as `(move clock 45)`. The same form is the line that a person
types, the node in the file, and the answer of a page. `files.nim` reads both by one routine.

- **The reader knows where each node stands**, so a program can change one value and keep each other
  byte, comments among them. `ricysoho` reads the same grammar. It refuses a comment and a sign
  before a number, as probed at its commit `288213eca`. It also stops at the first fault. So two
  readers of NIF stand in this repository.
- **A broken node loses itself alone**, and its problem names the line. Verified by `test_texts.nim`
  and `test_desks.nim`.
- **An act that makes a thing can name it**, as `(draw line2 22 88)`. Otherwise a name such as
  `line2` would change when somebody removes `line` and loads the file again.
- **The order of acts can count.** The edge of the desk moves a large thing and not a small one, so
  the size stands before the place. Verified by `test_desks.nim`, which reads back each desk of a
  random walk.

## Lines, typed or spoken

**One reader serves each program, and the program adds only its own words.** `lines.nim` holds what
all share: numbers, directions, sides, named places, and words that point. A program gives phrases
for its acts, its things and its values. Verified by `test_lines.nim`, with the desk and the lamp.

- **The order of words is free**, and a part that the line lacks stays open. So "move the clock"
  waits, and "forty five" or a finger gives the place.
- **The act decides how a number reads.** `45` is a place for a move, and an amount for a light.
- **A value can name its act**, as `glass` names the shade. It wins over a named act that cannot
  take it. So "letters mono" is a typeface, though "letters" alone is a size.
- **A word that points takes the hand as it stood at that word.** A page notes the hand as each such
  word comes, since the eyes go on. A tap after "here" is too late. To wait for it would break
  "this", then a tap, then "here".
- **A word that nobody knows stops the line, and the answer names it.** Where it is one letter off a
  known word, the act is ready and waits for a yes. Rejected: to run it at once, since a microphone
  mishears.
- **Trap: a local that takes the name of a routine of the program crashes Nim 2.4.4** as it
  compiles. `let phrases = dialogue.state.phrases` did. No test can hold it, so a comment stands
  there.
- Cost: grammar beyond parts is not read, as "all but the clock".
- **Expected, and not tested: a microphone hears "to 45" as `245`.** The answer then says that a
  place takes digits from 1 to 9.

## Shown words

**One table holds each word of the module in English and in Lojban** (`words.nim`), and each program
holds its own beside its acts. A refusal comes in both languages at once, so the page picks one.

- **A message with a value is a routine that fills an array of languages.** So the compiler refuses
  a language that it leaves out. Rejected: a `case` in each routine, which says the same with more
  lines.
- **The Lojban is the choice of a model, and no skilled reader has checked it.** The grammar of
  `ricysoho` read each whole text by hand on 2026-12-28. That shows form, and not sense. A test does
  so once this project imports `ricysoho`, with the settings.
- **Each name that a page shows also works as input**, in both languages. Verified by
  `test_lines.nim`.

## Programs

`programs/` holds the programs that test the module, each beside the page that follows.
`programs/desks.nim` is a desk with a clock, a picture, a cup, notes and lines. It exists because
settings use three of the six kinds alone, as the Architect ruled that places come first (#1935D5).

`tests/suites/lamps.nim` is a lamp with three settings and no places. It holds that a program
without places needs no more than two routines that give nothing.

## Page of the desk

**The page turns events into signals, and draws what the dialogue holds.** No rule of any act stands
in `programs/desks_page.nim`. The drive holds that real events reach the acts, and the suites hold
the rules. Verified by `nim r tools/build.nim drive`: each of seven media alone did each of seven
acts, on 2026-12-28 in Chromium 159.0.8154.112.

- **One motion of a pointer is a whole act.** A drag that starts on a thing moves it, and one that
  starts on the bare desk draws. A drag under 220 ms is a flick, which pushes. So to draw over a
  thing, a person names the act first.
- **Eyes alone rest twice for a place.** A bare place is no button, since eyes rest everywhere. So
  the first rest puts a mark, and a button beside the mark takes it. Cost: one second more.
- **The numbers of places show only while an act wants a place**, and the cards fade meanwhile.
  Rejected: numbers that always stand, since they cover the desk.
- **A swipe shows each step as the finger goes**, one for each 44 pixels. So a person sees the count
  and stops there. Nobody measured how well a person does so.
- **The pointer stands in for the eyes**, and the drive feeds words in place of a microphone. No
  tracker and no microphone was tried.

**Each word of the page comes from its table**, in English or in Lojban
(`programs/desks_shown.nim`). The shell holds none, and each element names its message.

- A second build dresses each word in brackets and makes it longer, up to three times. The drive
  reads both builds in three views, three widths and two languages. It fails on a word without
  brackets, and on one that leaves its box. Both faults were put in by hand once, on 2026-12-28, and
  it found both.
- Names of things on small cards can end in an ellipsis. Cost: a name of the table is cut there.

**The style is a copy of a few shades and rules** of `contributor/bangu/ricysoho`, so that pages
look alike. Repository issue 1058 asks each project for as few imports as it can. Cost: a shade that
changes there stays old here.

**The page ships its font faces whole**, from the store of the repository. They are Noto Serif, Noto
Sans and Commit Mono, each under the SIL Open Font License 1.1. `koch drive` judges that they hold
each character that the page draws.

**The drive is TypeScript on Playwright**, since a trusted press, touch or key has no Nim import.
`package-lock.json` pins `@playwright/test` 1.63.0 (Apache-2.0), `typescript` 7.0.2 (Apache-2.0) and
`@types/node` 22.20.2 (MIT). The page ships none of them. `tools/drive/fonts.ts` is a copy of the
reading in `curator/teacher/tools/drive/collector.nim`, and names it.

## Open questions

- **Which words does the glossary take?** Act, part, medium, hand and go carry the module, and only
  topic is ruled. They wait as proposals until both pages run on the module.
- **How do five other editors keep their settings, and which faults do people report?** The
  brief asks for it before the file form is final. It belongs to the pull request of the settings.
- **Where does this folder belong?** The Architect asked whether a project that others import stands
  outside `curator/`. The coordinator brings that decision.
