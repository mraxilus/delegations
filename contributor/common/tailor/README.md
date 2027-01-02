# tailor

A tailor fits a coat to one person. This project fits a program to the ways in which one person can
give input. A program lists its actions once. Touch, keys, text, voice, eyes, swipes and one button
then each reach every action, alone or together.

- **A program gives three things:** its actions, what an action can take now, and what an action
  does.
- **A modality gives parameters**, as a thing, a place or an amount. It never changes a value
  itself.
- **The action runs** once each parameter is there, and somebody gave a deliberate signal, the
  activation.

The Architect asked for it on [settings and ways of input
(#1935)](https://github.com/mraxilus/delegations/issues/1935). The definition stands there, with
what two test pages showed.

## How to use it

**For settings, write one table, as a constant.** Each row names a setting in both languages, and
says what it takes. The text of its enum member is one plain word, as `glow`, since the file holds
it bare. `tests/suites/lamps.nim` is such a program, and `src/tailor/settings.nim` derives its
actions, its words and its file.

A row with no value is a button, and the program says in `pressed` what it does. A row can also take
words and hold none, as "find". `dialogue.last` then holds the words, and `dialogue.runs` rises with
each run, since two equal runs look alike.

**One undo takes back one thing that a person did.** For a slider, write a name into
`dialogue.group_undo` before each step, and empty it after. All steps of one name are then one undo.
Give a new name once the person pauses, as `grouped` in `programs/frames.nim` does.

A program that keeps a text of its own numbers its versions, in `settings.revision`. As a person
starts to write, put a new version into your list, and pass its number to `replace`. Each letter
after that changes that version in place, and passes nothing. A pause ends the version, and so does
a change of a setting, an undo or a redo. One undo then gives back the settings or the text,
whichever changed last.

A program whose state wraps the settings gives `isAlike` for it, as `programs/editors.nim` does.
Else the choice of a value that shows already takes a step of undo.

A page shows `dialogue.choices[dialogue.cursor]` while `dialogue.is_choosing` holds. A person who
only steps and takes then sees what `take` would run.

A program in one language leaves the cells of the other one empty, and names its own to `faults`. An
amount can hold a fraction and stand below zero, as its bounds say. `src/tailor/topics.nim` then
sorts the rows, and `src/tailor/outlines.nim` gives the rows of a menu.

The file of settings is a text, so a page can keep it in the storage of the browser. Where the
browser gives a first value, as a language, put it in after each read:

```nim
var settings = text.readSettings("lamp", initSettings[Setting]()).settings
if Setting.Shade notin settings.chosen: settings.values[Setting.Shade] = "glass"
```

`withSettings` then writes what the person chose, and leaves that value out.

**Where a later version of your program brings a new key, give that key its version.** Count the
versions from 1, and only where a key comes. Each text that a browser or a file already holds then
takes the key once:

```nim
const KEYS_FIRST = [
  initKey("Alt+G", Setting.Glow, [initThing(FLIP)]),
  initKey("Alt+L", Setting.Light, [initAmount(5, is_step = true)], since = 1)
]
text = text.withKeys("lamp", KEYS_FIRST)  # at each file that somebody opens
```

The text then names its version, as `(version 1)`, and a key that the person takes out stays out.

- **A page reads its kept text by `openText`**, which keeps the result at once. A page that reads
  that text again would else lose the key.
- **Never call it while a person types the text**, since a version that they take out letter by
  letter brings keys back.
- **Give the key its version in the release that brings it.** A key that was live before comes back
  once to a person who took it out.
- **Never use a number twice**, also once its key is gone.

**Find the key of the file that a person pressed by `keyPressed`.** A page fills `Press` from its
event, and a window from what its system gives:

```nim
let
  keys = text.readSettings("lamp", initSettings[Setting]()).keys
  press = Press(key: "/", code: "Digit7", modifiers: {Modifier.Shift})  # German keyboard
  pressed = keys.keyPressed(press)  # finds `Slash`, `Shift+Slash` or `Shift+7`
```

- `chord.toShown` is the name for a menu, as `Alt+↑`. `chord.toShortcut` is the one for
  `aria-keyshortcuts`, and it is empty where that attribute has no name for the key.
- `chord.isTyping` tells that a field of words takes the key itself.
- `key.chord.problem` says that no key goes by that name, and which name is near.
- `press.toChord` names a key for a file that your program writes.

**In a page, import `tailor/pages` too.** It gives the pressed key, the file and the text that the
browser keeps:

```nim
import std/jsffi
import tailor, tailor/pages

var text = openText("lamp-settings", "lamp", TEXT_FIRST, KEYS_FIRST)
if not keep("lamp-settings", cstring(text)): say("This view keeps nothing. Save the file.")
whenOther("lamp-settings", proc (text: string) = show(text))      # second tab changed it
whenGiving(proc () = save.hidden = false)                         # only where page can give one
cstring(text).toBlob.give("lamp.nif.txt", proc (giving: Giving) = answer(giving))  # at press
pick.whenChosen(opened, refused)                                  # field of kind `file`
if not pick.chooseFile(open): say("Press the marked button yourself.")  # voice lists no files
let pressed = keys.keyPressed(event.toPress)
```

The names `say`, `show`, `answer`, `opened` and `refused` are yours, since the module shows nothing.

- **Keep nothing in `show`.** A page that keeps what it takes there sends it back, and two tabs then
  go on in a circle. An empty text says that the other tab emptied the storage.
- **Put the state of the other tab in by `dialogue.join`**, and not by `replace`, which drops the
  action that a person is making.

**Where one node of your file holds several values, read it yourself**, as
`(view lace 0.25 copied)` in a list `views`. `strays` then gives each part that counts for nothing,
with the reason to show:

```nim
var problems: seq[Problem]
let spans = text.readSpans(problems)
if spans.roots("views").len == 0: problems.add Problem(line: 1, words: "views".rootMissing)
for node in spans.nodes("views"): discard spans.words(node)  # read each one here
for stray in spans.strays("views"):
  let problem = Problem(line: spans[stray.node].line, words: stray.words)
  if problems.len == 0 or problems[^1] != problem: problems.add problem  # once for each line
problems.sortByLine
```

A page can take each such part out of the text by `first` and `stop` of its span, and the list
stays.

**For any other program, write an enum of actions, a type for the state, and a few routines.** The
headers of `src/tailor/dialogues.nim` and `src/tailor/lines.nim` list them. `programs/desks.nim` is
one that uses every kind of parameter.

**To require it, name this repository in the nimble file of your project.** Atlas then clones it
whole, and no requirement names a folder. So add the path of `contributor/common/tailor/src` in that
clone to your `nim.cfg` by hand. `contributor/bangu/rictadni/nim.cfg` does so for another project.

Then hold one dialogue, and turn each event into a signal:

```nim
import std/options

import tailor
import desks

var dialogue = initDialogue[Desk, Action](TEXT_FIRST.toDesk.desk)

dialogue.begin(Action.Move, Modality.Keys)         # press M
dialogue.aim("27".toPoint.get, Modality.Eyes)      # look at clock: nothing runs
dialogue.take(Modality.Keys)                       # press Enter: clock is thing
dialogue.aim("45".toPoint.get, Modality.Eyes)      # look at row 4, column 5
dialogue.take(Modality.Keys)                       # press Enter: action runs
dialogue.say("put the cup right of the note", Modality.Voice)
echo dialogue.state.toFile                         # each action that leads to this desk
```

| Signal | Says | Runs the action |
| --- | --- | --- |
| `begin` | which action, for a value given before | where the action then lacks nothing |
| `give` | one parameter, whole | where the parameter was the last one |
| `aim` | where the input focus stands | never |
| `step` | next thing, action, amount, letter or cell | as a direction alone |
| `take` | what the input focus or the step stands on | where the parameter was the last one |

## Build and test

From the root of the repository, `nim r koch test contributor/common/tailor` runs each suite, once
as a compiled program and once as JavaScript. `nim r koch drive contributor/common/tailor` builds
each page, and drives it in Chromium by real events. `TAILOR_CHROMIUM` can name a Chromium of your
own.

From this folder, `nim r tools/build.nim page` builds the pages into `build/page/`.

## Pages

| Page | State | What it shows |
| --- | --- | --- |
| [Tailor][home] ![][tailor.svg] | home | lets any program take keys, voice, touch and eyes alike |
| [Desk proof][desk] ![][desk.svg] | tool | try each way of input on things that you move |
| [Editor settings proof][editor] ![][editor.svg] | tool | try settings by search, voice and file |

[home]: https://claude.ai/artifact/QQ4ky34sUYsb6GqrrVu8yz
[tailor.svg]: pages/pictures/tailor.svg
[desk]: https://claude.ai/artifact/6x61du2uCCkL1b1YjRLJn1
[desk.svg]: pages/pictures/desk.svg
[editor]: https://claude.ai/artifact/W2VM4t4N7YN9ArBuApKhP9
[editor.svg]: pages/pictures/editor.svg

The first row is the home page, which `nim r koch build-home contributor/common/tailor` builds from
this table. Each other page takes the path in its title from it too (`tools/page.nim`).

## Status

The module and its two test pages are here. Three projects import it for the settings, the keys and
the lines of their pages: `curator/teacher`, `contributor/bangu/rictaigau` and
`contributor/bangu/rictadni`.
