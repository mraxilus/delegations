# tailor

A tailor fits a coat to one person. This project fits a program to the ways in which one person can
give commands. A program lists its acts once. Touch, keys, text, voice, eyes, swipes and one button
then each reach every act, alone or together.

- **A program gives three things:** its acts, what an act can take now, and what an act does.
- **A medium gives parts**, as a thing, a place or an amount. It never changes a value itself.
- **The act runs** once each part is there, and somebody gave a deliberate signal.

The Architect asked for it on [settings and ways of input
(#1935)](https://github.com/mraxilus/delegations/issues/1935). The definition stands there, with
what two test pages showed.

## How to use it

Write an enum of acts, a type for the state, and the routines that `src/tailor/dialogues.nim` and
`src/tailor/lines.nim` list. `tests/suites/lamps.nim` is the smallest program, and
`programs/desks.nim` is one that uses every kind of part. Then hold one dialogue, and turn each
event into a signal:

```nim
import tailor
import desks

var dialogue = initDialogue[Desk, Act](TEXT_FIRST.toDesk.desk)

dialogue.begin(Act.Move, Medium.Keys)              # press M
dialogue.aim("27".toPoint.get, Medium.Eyes)        # look at clock: nothing runs
dialogue.take(Medium.Keys)                         # press Enter: clock is thing
dialogue.aim("45".toPoint.get, Medium.Eyes)        # look at row 4, column 5
dialogue.take(Medium.Keys)                         # press Enter: act runs
dialogue.say("put the cup right of the note", Medium.Voice)
echo dialogue.state.toFile                         # each act that leads to this desk
```

| Signal | Says | Runs the act |
| --- | --- | --- |
| `begin` | which act | never |
| `give` | one part, whole | where the part was the last one |
| `aim` | where the hand stands | never |
| `step` | next thing, act, amount, letter or cell | as a direction alone |
| `take` | what the hand or the step stands on | where the part was the last one |

## Build and test

From the root of the repository, `nim r koch test curator/tailor` runs each suite, once as a
compiled program and once as JavaScript. `nim r koch drive curator/tailor` builds each page, and
drives it in Chromium by real events. `TAILOR_CHROMIUM` can name a Chromium of your own.

From this folder, `nim r tools/build.nim page` builds the pages into `build/page/`.

## Status

The core, the reader of typed and spoken lines, and the page of the desk are here. The settings with
their topics, and their page, follow in the next pull requests. Two pages are up:

- [Desk proof](https://claude.ai/artifact/6x61du2uCCkL1b1YjRLJn1)
- [Editor settings proof](https://claude.ai/artifact/W2VM4t4N7YN9ArBuApKhP9), still from its first
  source

No project imports this one yet.
