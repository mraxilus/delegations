# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-31 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: the brief of the Architect on repository issue 1935. The project stands in the domain
`common`, since other projects import it (#2000D1). It replicates no authority, so its suites are
named by behaviour. There is no vendored source, and the module takes the standard library alone.
The page of settings also takes two projects of this repository (Tags out of plain descriptions).

The name is that of a person who fits a coat to one person. Each project of the domain takes the
name of a trade.

## Purpose and limits

**Every action is reachable by each modality alone, and modalities also work together.** The
Architect ruled the first half (#1935D4). The modalities here are touch, keys, text, voice, eyes,
swipes, and one button for a person who can press nothing else.

- **The module holds no page and no colour.** A page turns each event into a signal of the dialogue,
  and draws what the dialogue holds. So a terminal or a window can stand in its place. What a
  browser lends to each page stands in `pages.nim`, which the umbrella leaves out (Pages).
- **One exception stands so far: only a press opens the list of files of a browser.** Chromium
  refuses it to code that no press started, as that of a voice or of eyes, and tells nobody.
  `contributor/bangu/tsicrepu` found it, and `curator/teacher` met it on its own page. The first
  sound of a page needs a press too.
  - Such an action still belongs to its program. It then leads the person to the button, and says
    that a press is needed.
  - What would show it wrong: a browser that lists files with no press. Each of us tried Chromium
    alone, on 2026-12-31.
- **Not tried: a real microphone, a real eye tracker.** The suites call the signals, and the drive
  feeds words and a pointer in their place.
- **An action where the course matters, and not its end, has no good form here.** To play an
  instrument is such an action. If much of a later program is like that, the text form is wrong as
  the base.

## The words of the field

**The words below are those of research and of common toolkits**, as the Architect ruled
(#1935D18, and #1935D13 for topic). `GLOSSARY.md` holds their meanings. The source of topic was
opened on 2026-12-31, and each other one on 2026-12-28. Issue 1935 links the free sample of ISO and
the copy of the paper that were read.

| Word | Where the field says it |
| --- | --- |
| action | [GTK][gtk], [Unity][unity] and [Qt][qt] |
| parameter | [GTK][gtk], whose action takes a parameter as it is activated |
| medium, modality | [EMMA 1.0][emma], 4.2.11, and [Coutaz and others, 1995][care] for modality |
| input focus | [UAAG 2.0][uaag], "The location where input will occur if a viewport is active" |
| activation | ISO 9241-400:2007, "on-press activation" in 3.3.1, and "activate" in UAAG and GTK |
| topic | [oclif][oclif], "it can be useful to nest commands within topics" |

[gtk]: https://docs.gtk.org/gio/iface.Action.html
[unity]: https://docs.unity3d.com/Packages/com.unity.inputsystem@1.11/manual/Concepts.html
[qt]: https://doc.qt.io/qt-6/qaction.html
[emma]: https://www.w3.org/TR/emma/
[care]: https://doi.org/10.1007/978-1-5041-2896-4_19
[uaag]: https://www.w3.org/TR/UAAG20/
[oclif]: https://oclif.io/docs/topics
[polyhierarchy]: https://www.nngroup.com/articles/polyhierarchy/

- **A medium is broader than a modality.** Touch, keys, text, swipes and one button are tactile,
  voice is acoustic, and eyes are visual. EMMA places touch, a keyboard and a voice itself. The
  others follow its rule, which asks whether a person touches the device or a sensor sees them move.
- **The code holds no type for the medium** (#1935D21), since nothing here reads it. Cost: a program
  that wants each modality of one medium has to list them itself.
- **What EMMA calls a mode is a modality here.** A mode is also a state of a program, as the insert
  mode of an editor.
- **An activation is the signal here, by any modality.** ISO defines on-press and on-release
  activation, both by a key, and not the word alone. To UAAG, to activate is to carry out what an
  element does.
- **One input focus for all modalities is a rule of this module.** UAAG keeps one for the keys, and
  one or more for pointers. Cost: a page has to tell this focus from the focus that a browser gives
  to one element. The code of a page says "focus of keyboard" for the second one.
- **A topic is what writers on menus call a category** (#1935D24). [One of them][polyhierarchy] says
  so for an item that stands in several. Topic stays, since a setting is about several things at
  once. Cost: more readers know the other word.
- **A slot is what an action needs, and a parameter is what it gets.** GTK calls the second one a
  parameter too, and the first one its type.

## Actions and their parameters

**An action names the kinds of its parameters, and nothing of any modality.** So the table of
actions is the whole interface, and a new modality needs no change to any action. There are six
kinds: a thing, a place, a direction, a stroke, an amount and a text. They follow the six tasks of
Foley, Wallace and Chan (1984), where a stroke is called a path.

- **The six kinds were enough for a desk and for the settings of an editor.** Each kind has an
  action in `programs/desks.nim`. A setting takes a thing, an amount or a text.
- **A value out of a short list is a thing**, as `dark` for a theme. So the same steps choose a
  theme and a cup. Rejected: a seventh kind for a choice, which each modality would have to learn.
- **An action that takes several things at once takes them as words**, as two tags of one file. It
  then refuses all of them where one is wrong. `contributor/bangu/rictadni` built its trial so.
  Rejected: a slot that repeats, since each modality would need a signal that ends the list.
- **A program is a state and an enum of actions, with nine routines.** `dialogues.nim` lists six,
  and `lines.nim` three. Nim finds them by their types. A missing row stops the build, since `needs`
  is a `case` over the enum. Rejected: an object of routine pointers, which the compiler checks
  later. Cost: the error for a missing routine appears inside the dialogue, and not in the program.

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

## The input focus and the signals

**All modalities share one input focus.** The input focus is one place, and the thing that stands
there. Eyes, arrows, digits, swipes and a finger move it, and any modality can take what is under
it. So eyes aim and a key takes, and no code joins those two. Verified by `test_dialogues.nim`.

- **An aim never runs an action**, since eyes also look at what they do not want. `give`, `take` and
  a step onto a direction are deliberate, and the last of them runs the action.
- **A modality that takes the input focus where nobody moved it gives that parameter itself.**
  Without this rule, the first take of a dialogue would count for a modality that did nothing.
- **The same place taken twice ends a stroke**, so one signal both adds to a line and ends it.
- **Steps go from thing to thing in the order of reading**, and not from cell to cell. So a step
  also reaches a thing that another one covers. Verified by `test_dialogues.nim`.
- **A step opens the names of actions where the program holds no thing**, as one of settings does.
  So `next` alone starts the walk, and `take` alone does too. A program gives `actionsOffered` where
  its page orders its actions otherwise, or hides one. Verified by `test_settings.nim` and
  `test_editors.nim`. Rejected: the answer that nothing stands there, which gave no way on.
  - Cost: a page has to show `choices[cursor]` while `is_choosing` holds, for each modality that
    steps. Both pages here do, and the drive reads it on an empty desk too.
- **An action that is whole and waits for a yes offers two choices**: to run it, or to leave it. So
  a finger, eyes and one button answer it as a voice does.
- **An action can last**, as each setting does. It then stays open once it ran, and each step takes
  the next value at once. Words are whole, so they end their action. Cost: each step is one action
  to undo.
- **An action that shows no change leaves no step of undo**, as a copy, or the choice of a value
  that shows already. So each undo takes back what a person can see. Two importers met an "Undone."
  after which nothing had changed. Verified by `test_dialogues.nim`, over 300 random runs of eight
  actions.
  - A program whose state holds more than it shows says in `isAlike` what counts, as settings do.
    Trap: a state that wraps settings gives its own, or that choice takes a step again. The drive
    holds it for the page of the editor.
  - Cost: the dialogue compares two states for each action. So the state of a program needs `==`.
- **Quick steps of one slider or field are one step of undo.** The page names their group in
  `group_undo`, and gives a new name after a pause, since the module has no clock. A group that
  comes back to its start leaves no step. Verified by `test_dialogues.nim`, at the bound of 200 too,
  and by the drive.
  - Rejected: a page that cuts the list of states itself, as both did. One undo then took back the
    action before the slider too.
- **Words go letter by letter over a board, and one choice turns it**, from small letters to
  capitals, and then to digits and signs. So the name of a model or of a file needs no keys. A board
  has 30 letters, in rows of eight. A step back over one letter and the end of the words come next.
  - Rejected: one board of six rows. It left the desk 60 pixels high on a phone.
  - Rejected: both choices before the digits. Two steps back then no longer reached the end.
  - Cost: a letter that no board holds, as `é`, needs keys, voice or the file. A program that draws
    the choices draws the turn too.

**What each modality alone costs, in signals, over 538 actions on the desk.** The suite walks each
thing with each cell, direction and size, and takes samples of strokes and words. One signal is a
key, a swipe, a tap, or a wait of the one button. Taken on 2026-12-28, and the suite holds the most:

| Action | Keys, most | Swipes, most | One button, most |
| --- | --- | --- | --- |
| move | 9 | 8 | 23 |
| push | 7 | 6 | 10 |
| size | 7 | 7 | 12 |
| join | 10 | 7 | 11 |
| draw, three places | 13 | 14 | 45 |
| write, nine letters | 14 | 34 | 88 |
| remove | 6 | 5 | 11 |

- A swipe counts as one signal, however many steps it goes. Nobody measured whether a person can
  swipe exactly four steps.
- One wait of the button is 1.1 seconds on the test page. So a note of nine letters takes about 97
  seconds at most, and that is derived, and not timed.

## Text and files

**Each action has one form in text**, as `(move clock 45)`. The same form is the line that a person
types, the node in the file, and the answer of a page. `files.nim` reads both by one routine.

- **The reader knows where each node stands**, so a program can change one value and keep each other
  byte, comments among them. `ricysoho` reads the same grammar. It refuses a comment and a sign
  before a number, as probed at its commit `288213eca`. It also stops at the first fault. So two
  readers of NIF stand in this repository.
- **A broken node loses itself alone**, and its problem names the line. A list that nobody closed
  gives back the nodes that it swallowed, and so does a key. A text without its closing mark gives
  back the brackets at the end of its line that it did not open itself. Verified by
  `test_texts.nim`, `test_desks.nim` and `test_settings.nim`. Cost: a key that nobody closed and
  that lacks its action takes the next node for it.
- **A file loses no part in silence.** Each part that counts for nothing is a problem at its line.
  Such a part is a bare word, or a node outside the list. A setting that stands more than once is
  named, and so is a newer edition of any length. Asked by `contributor/bangu/rictadni`, where a
  lost model would send a paid request to another one. Verified by `test_settings.nim`.
  - **A comment that hides a node on a later line is named too.** NIF ends a comment at the next
    `#`, and a shell ends it at the end of the line. So `# mine` on one line and `# low` on a later
    one hide what stands between them.
  - Only a line of the comment that opens with a bracket counts, so a bracket inside prose is no
    loss. Cost: a person who hides several settings on purpose is told too.
  - Rejected: the comment of a shell, since other readers of NIF would then read another file.
  - A line gets one notice of a kind, however many words of a comment it leaves bare. The problems
    come in the order of their lines, also where the file holds no list of the program. Each reader
    of this project keeps that order, and its suite holds it.
  - **A program that reads its nodes itself names the same parts**, by `strays`, beside `roots` and
    `nodes`. `curator/teacher` asked for it, since the node of a view there holds several values.
    Each part comes with its node, so a page can also take it out of the text. `readActions` names
    them by the same routine. Verified by `test_settings.nim`, over 1,500 random texts. Cost: three
    more routines on the surface.
  - **A node around the list of a program is no such part**, as `(copied (desk 1 …))`, since the
    list would go out of the text with it. Each part beside the list in that node is named in its
    place. A node without end keeps its one problem.
  - A setting that stands more than once keeps its last value that counts, and the notice stands
    there. Only a table of settings names it, since another program can repeat an action, as the
    desk does.
  - A mark of byte order before the first byte passes, since some editors of Windows write one.
  - Cost: a program that stops at each problem now stops at files that it took before.
- **Any bytes come to an end, and in a time that grows with their length.** So a picture that
  somebody opens by mistake is refused as a file without the list of the program. A file of 100 kB
  whose every node is broken takes 0.23 s, and one of 100 kB of open brackets 0.62 s. Taken once on
  2026-12-31, in a release build in Node 22.24.0.
  - One loop goes over all nodes. A routine that called itself for each list failed on 5 kB of open
    brackets in a page.
  - Each node knows its line, so no action and no problem counts it again.
  - Verified by `test_texts.nim` and `test_settings.nim` for the end, and by the probe `readBroken`
    for the time.
- **A file that lost its list gets a new one at its end**, with the change in it. A reader takes
  each such list, and the later node counts. So the change also stays once the person names the
  first list again. Rejected: to refuse the change, since a person could then set nothing before
  the file is whole.
- **A key stands in the file as a node that holds an action**, as `(key "Alt+T" (theme flip))`. So a
  person binds any action of a program there, and no program lists its keys in code.
- **A key can hold a signal too**, as `(key "F2" (next))`. These are the signals of the dialogue
  that take nothing: `undo`, `redo`, `take`, `next`, `previous`, `finish` and `leave`. So a person
  binds the ones that they need to keys that they reach. Asked by `curator/teacher`.
  - The same form works as a line, so a page says the line of a key and needs no second way.
  - A key knows its line in the file, so a page can say which key can never act.
  - Cost: an action of a program hides the signal of the same name. "Finish" is a word of its own
    now, so a note that holds this one word needs `write finish`.
  - Verified by `test_lines.nim` and `test_settings.nim`, over each signal, and by the drive for
    undo, the next step, take and leave.
- **A key goes by what it types, else by its own name, else by its place** (`chords.nim`). So
  `Slash` in a file is the key that types `/`, on each keyboard. The names are those of the W3C,
  with `Up` for `ArrowUp`. The rule is that of `contributor/bangu/rictadni`, which built it first.
  - Rejected: each program names its keys itself. Four copies did so, and [they
    differed][copies], so one line of a file meant two keys.
  - Rejected: the place of a key alone. The `Comma` of a file would be `;` on a French keyboard.
  - **One press has several names, and the file can hold any of them** (`names`). A French keyboard
    types `-` on the key of `6`, so that key is `Minus` and `6`. Each letter and each digit then
    works on each keyboard. Cost: where a file holds both, the key does what `Minus` says.
  - A key of the number pad has its own name, as `Numpad7`, and that of its twin. So a file can
    hold the pad apart, and one that says `7` takes both.
  - Verified over 39 layouts of `xkb-data` 2.41, with 23,400 presses, on 2027-01-02. Each name that
    `rictadni` gave still works. From the other three copies, only signs moved to the key that types
    them.
  - Cost: where a key types nothing of the list, its place on an American keyboard names it. So
    `Alt` and Z on a German Mac is `Alt+Y`, and `?` on a German keyboard is `Shift+Minus`.
  - The routine takes plain values and no event, since `curator/teacher` holds one file for a page
    and a window.
  - **The reader takes each name, and the program asks `problem` about it.** A pedal or a board of
    keys can give a name of its own. The notice also gives a near name, as `Ctrl+K` for `ctrl-k`.
  - Not tried: a real keyboard of another country, and a Mac.
- **A stored text takes a key that a later version of its program brings.** The program gives each
  such key the version that brought it, as `since = 2`, and calls `withKeys` on each text that comes
  in. The text names the version that it had, as `(version 2)`. So a key that a person took out
  stays out. Asked by `contributor/bangu/rictaigau`, whose page keeps such texts. Verified by
  `test_settings.nim`, over each set of three keys at each version.
  - A chord that the text binds already stays with the person. The key that wants it is left out for
    good, and the menu still reaches its action.
  - A text that names no version is older than each key with `since`. A text whose version nobody
    can read stays as it is, so that no key comes back by a slip.
  - Rejected: a file that holds only what differs from the keys of the program. [Visual Studio
    Code][keybindings] does so, read on 2027-01-02. A new key then needs no version. But a person
    takes a key out there by a line with `-` before its command. Here, its line goes.
  - Cost: one line of the file is for the program and not for the person. A person who takes that
    line out gets each later key again. So does one whose slip breaks the name of the list, since
    the next list names no version. The program counts its versions by hand, and a key that takes no
    `since` reaches new persons alone.
  - A program whose own action is named `version` keeps that action, and the build refuses
    `withKeys` there. Rejected: to refuse the name everywhere, since a program without later keys
    loses nothing.
- **The name of an action is one plain word, and the build refuses another one.** The writer puts it
  bare, so `(reset view)` would call an action `reset`. `key` is refused too, since it opens the
  node of a key. The other words of a row can be any words, as "set back". Rejected: a name in
  marks, since a person who writes the file would have to know which names take them.
  - Found by `contributor/ronri/pga_visualiser`, and verified by `test_settings.nim`.
- **An action that makes a thing can name it**, as `(draw line2 22 88)`. Otherwise a name such as
  `line2` would change when somebody removes `line` and loads the file again.
- **A name of a thing can hold any words**, as a title that somebody typed. It stands bare where it
  is a plain word, as `clock` or `notes/plan.md`, and in marks elsewhere. Verified by
  `test_texts.nim` and `test_desks.nim`, with names of random bytes.
- **An amount is a decimal, and a step opens with `+=` or `-=`**, as `(size +=2)` in a key. A sign
  alone is part of the amount where that amount can be below zero, and a step elsewhere. So
  `(tilt -2)` is a value, and `(size -2)` steps. Rejected: a sign that always steps, since a person
  types `-2.5` as a value. An exponent takes `E`, as NIF writes it, and a reader takes `e` too.
  Cost: once the low bound of a row goes below zero, each `-2` in a key of an older file is a value.
- **The order of actions can count.** The edge of the desk moves a large thing and not a small one,
  so the size stands before the place. Verified by `test_desks.nim`, which reads back each desk of a
  random walk.

## Lines, typed or spoken

**One reader serves each program, and the program adds only its own words.** `lines.nim` holds what
all share: numbers, directions, sides, named places, and words that point. A program gives phrases
for its actions, its things and its values. Verified by `test_lines.nim`, with the desk and the
lamp.

- **The order of words is free**, and a parameter that the line lacks stays open. So "move the
  clock" waits, and "forty five" or a finger gives the place.
- **The action decides how a number reads.** `45` is a place for a move, and an amount for a light.
- **An amount can be typed or spoken with its fraction and its sign**, as `-2.5`, `.5`, `1e-13`,
  "two point five" and "minus two". The words `ni'u`, `ma'u` and `pi` do the same in Lojban.
  - A comma groups thousands alone, as `1,000`. The reader refuses `2,5` and `0,500`, since each is
    a fraction to one person and a slip to another.
  - A number with a point of its own joins no other one, so `1 .5` is refused. "Two six" is 26, and
    "three point one four" is 3.14.
  - A dash that stands alone is a minus where the amount can be below zero. Elsewhere it parts
    words, as in `light - 25`.
  - "Down by minus 5" is one step down, and "up by minus 5" is refused.
  - A place takes no sign. So "write set fridge at minus 18" keeps each word of the note.
  - A word that names a setting leads no number, so "point 12" gives 12 to a setting called point.
  - Cost: the names of digits in Lojban are not read, as `re pi mu`. `no` is 0 there, and a signal
    in English.
  - Verified by `test_lines.nim`, with a line for each form above.
- **A value can name its action**, as `glass` names the shade. It wins over a named action that
  cannot take it. So "letters mono" is a typeface, though "letters" alone is a size.
- **A word that points takes the input focus as it stood at that word.** A page notes the input
  focus as each such word comes, since the eyes go on. A tap after "here" is too late. To wait for
  it would break "this", then a tap, then "here".
- **A line says one action.** A second action stops the line, and so does a parameter that the
  action has no room for. "No" or "undo" beside an action stops it too, and each answer says why.
  "Okay", "yes" and "done" agree with the line, so they change nothing. Cost: a person says two
  actions in two lines. Rejected: to run both, since one word that a microphone misheard would then
  run two wrong actions.
- **Two signals that disagree run nothing**, as "yes no" and "take it back". A question for a yes
  then stands again, and elsewhere the answer is that a line says one action. Rejected: the first
  signal wins, since "take it back" would then run what the person takes back. Cost: "no, go back"
  drops nothing either, so the person says "no" alone. Cost: a note of signals alone is said whole,
  as "write yes no at 33".
- **"Done" counts where "okay" stands beside it**, since "okay" alone goes on with a stroke.
- **A question for a yes takes `go'i` and `na go'i` too**, as `contributor/bangu/tsicrepu` asked.
  The question in Lojban is `xu go'i`, and the buttons of each page show those two answers.
  Elsewhere `go'i` repeats the last sentence. So it stays a word that nobody knows, or the words of
  an action that waits for them. Verified by `test_lines.nim`, and by the drive of both pages with
  the words of the buttons.
  - Cost: `go'i` beside a new action drops the question and runs that action, as "yes" does.
- **The curved apostrophe of a phone reads as a plain one** in each word, save the words that an
  action takes. Cost: another mark of that kind, as `ʼ` or a backtick, stays unknown.
- **The words that an action takes keep the marks of the person**, as the brackets of `(draft)` and
  the smile of `:) milk`. Verified by `test_lines.nim`, with notes that are read back from the file.
  - One pair of quotes around all the words goes, since it tells where they stand. So `"a b"` gives
    `a b`, and `"a" b` stays whole.
  - A quote or a bracket at their edge goes where its partner stands outside them. So
    `write "milk at 33"` gives `milk`. Without a partner it stays, as in `5"`.
  - A colon, a comma or a dash that parts the name from the words is none of them.
  - Cost: marks with no word beside them are no words, so `write ":)" at 33` asks for words.
  - A line in brackets is the exact form first. Where an action waits for words and the line is no
    exact form, the line is its words. Cost: an exact form with a slip in it then becomes a note.
  - A signal in brackets is never words, as `(no)`. The answer names it, and the action still waits.
- **A place after "from" is no goal**, so "move the clock from 27 to 45" ends at 45.
- **A word that nobody knows stops the line, and the answer names it.** Where it is one letter off a
  known word, the action is ready and waits for a yes. Rejected: to run it at once, since a
  microphone mishears.
- **A program can say that it heard a line with doubt**, as `contributor/bangu/tsicrepu` asked. The
  action then waits for a yes, as after a near miss. A signal in doubt, as "undo", runs nothing, and
  the person says it again. Rejected: a signal that waits for a yes too. It costs the person one
  word as well, and the dialogue would hold a second thing that waits. Verified by `test_lines.nim`,
  over each parameter of each action on the desk.
- **Trap: a local that takes the name of a routine of the program crashes Nim 2.4.4** as it
  compiles. `let phrases = dialogue.state.phrases` did. No test can hold it, so a comment stands
  there.
- Cost: grammar beyond parameters is not read, as "all but the clock".
- **Expected, and not tested: a microphone hears "to 45" as `245`.** The answer then says that a
  place takes digits from 1 to 9.

## Settings

**A project gives one table, and the module derives the rest** (`settings.nim`). A row holds the
name of a setting in both languages, what it takes, its bounds and its first value. From it come the
action, the choices, the words of the reader, and the file. `tests/suites/lamps.nim` is such a
table, with one setting of each kind. `faults` checks a table as the program compiles.

- **A program names the languages that it shows**, and leaves the cell of each other one empty.
  `faults` takes that set, and an empty cell gives no word to a line. Rejected: an enum of languages
  that each program gives, since each routine would carry one type more. Verified by
  `test_settings.nim`, with a lamp in English alone.
- **The table is a constant, so the compiler makes the list of its words once.** Each line made it
  anew before, as `curator/teacher` measured. A program names a row by a template, since Nim copies
  a whole row out of a routine in the browser. Rejected: a list that the state holds, since each
  undo would copy it.
  - Cost: a table that a program builds as it runs does not compile. The compiler then says that it
    cannot evaluate it, and does not name this rule.
  - Cost: the list adds about 2 kB to the script of a page for each switch.
- **A row needs no help where its name says all.** `faults` names a row that has it in one shown
  language and lacks it in another. Cost: a help that somebody forgot in each language passes.
- **A change rewrites one value where it stands, and each other byte stays**, comments of the person
  among them. Verified by `test_settings.nim`, over 1,500 files with random broken bytes, of which
  one in ten at least lost its list. In each, the change reads back, and a write of the same values
  changes nothing.
- **A file gives the same state each time that somebody opens it.** So a setting that it lacks has
  its first value, and a step or a `flip` there is a named problem, and never runs. While a person
  writes, a setting whose node is broken keeps its last value.
- **The state names each setting that the person chose**, in `chosen`. A page then works out the
  first value of another one itself, as the language that the browser asks for (Article XIII.7).
  That value stays out of the file. A person who picks the value that already shows still chose
  it, so the file takes it. Asked by `contributor/bangu/rictaigau`, and verified by
  `test_settings.nim`.
  - Rejected: a list of the settings that the file holds, beside the state. The page would then have
    to note each such pick itself.
  - Cost: an undo of the first choice writes the value that stood before, so the file holds that
    value from then on.
- **A row with no value is a button**, as "clear each fault". Its name alone runs it, and one undo
  takes it back. The program gives `pressed`, which says what the button does to the settings, and
  `withFirst` gives several of them their first value. The file holds no button, only the values
  that it changed. Asked by `curator/teacher`.
  - The build fails where a table holds a button and no program answers it.
  - Rejected: a kind of parameter that means nothing. Each routine that reads a parameter would then
    have to refuse it.
  - Trap: `begin` runs a button at once, since its name is the whole action. A page that only points
    passes `is_activating = false`, as that of the editor does.
  - Limit: no page here draws a button yet, and the build of the editor refuses one.
  - Verified by `test_settings.nim`, by touch, keys, text, voice, one button and eyes that activate.
    Nobody tried swipes.
- **A row that takes words and holds none is an action**, as "find" or "write". The file refuses it,
  and an undo passes over it. The page reads its words in `dialogue.last`, and tells a new run from
  an equal one by `dialogue.runs`. Asked by `contributor/bangu/rictadni` and
  `contributor/bangu/rictaigau`, which plan ten such rows. As a setting, such a row wrote its words
  into the file of the person.
  - The longest name that fits starts the row, so "find a book" waits for words, and searches for no
    "a book". The longer name of a button or of a setting goes before it, as "find mode" before
    "find". So a program can name rows as its page does.
  - Two rows that share a name ask which. A near miss with words waits for a yes, and one alone
    opens the row. A word that the program itself knows goes before each near miss.
  - It refuses a line with no words, so a program never gets an empty search. A board that ends with
    no letter leaves the row open.
- **A program can have a `ran` of its own**, which refuses what no table can say, as a port that is
  taken. The reader of the file asks it too, so a file sets nothing that a line cannot. Trap: it
  names its type to reach the routine of the module, as `ran[Row](…)`, and else calls itself.
  - Limit: it judges each value alone. A rule over two settings, as a low bound under a high one,
    would refuse one order of the file and take the other.
- **One undo serves the settings and a text that the program keeps itself.** The state carries
  `revision`, the number of a version of that text, and the program lists the versions. Asked by
  `contributor/bangu/rictaigau`, whose text holds up to 10,000 words. Verified by
  `test_settings.nim`, over 300 random runs.
  - A new version starts as a person begins to write, and each letter then changes it in place. A
    version for each letter would fill the 200 steps with letters, and push the settings out.
  - Trap: a change of a setting, an undo and a redo end the version too. Else an undo takes back the
    setting although the text changed last, or a letter changes an older version.
  - Rejected: two words for two histories, since a person then has to know which part they changed
    last. Rejected: the text in the state, since each step would copy it.
  - Cost: the browser keeps an undo of its own in a field of text, and the page has to take its key.
    Nobody built that yet.
- **One table serves a page and a terminal**, also where one of them lacks some settings. Both read
  one file by `readSettings`, and the terminal leaves out what it cannot show. Tried by
  `curator/teacher` with 23 settings, on 2026-12-31.
- **The page holds the text, and the state holds the values.** So an undo gives back values alone,
  and leaves a comment that the person wrote since then.
- **`flip` gives the next value of a list**, so that one key turns a setting on and off.
- **A step stops at the last amount.** One that goes nowhere says between which amounts it goes.
- **An amount is a double, and its text gives each of its bits back** (`amounts.nim`). So an edit
  that nobody made changes nothing, and C and JavaScript write one text. Verified by
  `test_amounts.nim`, over 20,000 random amounts. Three forms were tried on the fields of
  `contributor/ronri/pga_visualiser`, on 2026-12-28:

  | Form | What it does to a coefficient, and to a distance from 1e-13 to 5e8 |
  | --- | --- |
  | A whole number of the smallest unit | the distance needs 22 digits, and 64 bits hold 18 |
  | A double, whose step adds | ten steps of 0.1 leave a long tail in 99% of the values |
  | A double, whose step counts whole units | no tail, up to 1e14 steps from zero |

- **An amount stands on a step, unless its row says `is_smooth`.** A smooth one takes any value
  between its bounds, as a drag gives. A step then goes to its next multiple, as the arrows of
  `contributor/ronri/pga_visualiser` do. Cost: eyes, swipes and one button reach the multiples
  alone.
- **A step compares amounts, and not their quotients.** The quotient of an amount over its step
  misses by more, the wider the amount is. A step that took its whole part stood still in 30% of
  the tries by 0.1 between 1e9 and 1e10. Verified by `test_amounts.nim`, whose decimals say what
  is right.
- **`faults` refuses a scale of more than 1e14 steps, unless its row says `is_smooth`.** Past there
  the quotient cannot name the nearest step. A smooth row passes where its amount next to zero
  has steps, so the coefficient of `contributor/ronri/pga_visualiser` goes to 1e60.
  - Cost: past 1e14 steps, a smooth amount goes to the double nearest to the sum. By 0.1, that
    leaves a tail, and from about 1e15 on a step can move nothing. The page then says between
    which amounts it goes, and not that a double ends there.
- **A line that several settings take waits**, as `off`. The page asks which one, and the name of
  one setting then runs the whole line there. So "harder by 5" keeps its number, and a word can mean
  `off` to one setting and `none` to another.
  - A word for a value belongs to the settings whose rows hold it, and to no other one. One that
    lacks it refuses it, and says which values it takes. `curator/teacher` found the fault: a word
    of its planted faults turned motion on too.
  - One list holds what the line gives each setting. Each new line, touch, undo and leave empties
    it, so no older value comes back. A line with a value of its own goes first.
  - A line that no one setting takes whole is refused, as "dark bigger". Rejected: to run the first
    part, since the person then hears nothing of the rest.
  - Verified by `test_lines.nim`. On 2026-12-31, 21,008 lines of three programs went to the reader
    of before and of now. No line runs another setting, or another value of it, except where a word
    now steps by the row of its own setting.
- Rejected: a file that the program writes whole, as the desk does. The table below says why.

**What other editors do with that file.** I read extracts of a search on 2026-12-28, and opened no
page in full. So each fault is a real report, and how often it comes is not known.

| Editor | File of the person | Fault that people report |
| --- | --- | --- |
| VS Code | JSON with comments, and a page | the page removes comments ([a][code-a], [b][code-b]) |
| Sublime Text | JSON with comments | it removes them as it writes ([a][sub-a], [b][sub-b]) |
| Emacs | Lisp, one form by Customize | edits by hand in that form go ([a][emacs-a], [b][emacs-b]) |
| JetBrains | XML, and a sync | all settings go, or others take their place ([a][brains]) |
| Helix | TOML, and no page | one broken line loses the whole file ([its code][helix]) |
| Zed | JSON with comments, and a page | none found in the search |

[code-a]: https://github.com/microsoft/vscode/issues/37138
[code-b]: https://github.com/microsoft/vscode/issues/211151
[copies]: https://github.com/mraxilus/delegations/issues/1935#issuecomment-8297926244
[keybindings]: https://code.visualstudio.com/docs/configure/keybindings
[sub-a]: https://forum.sublimetext.com/t/49642
[sub-b]: https://forum.sublimetext.com/t/14070
[emacs-a]: https://debbugs.gnu.org/db/22/22791.html
[emacs-b]: https://debbugs.gnu.org/db/78/78822.html
[brains]: https://intellij-support.jetbrains.com/hc/en-us/community/posts/8972210069522
[helix]: https://git.bendn.org/helix/tree/helix-term/src/main.rs?h=23.10

- **Two faults follow from the table.** A write by the program loses the work of the person, or one
  broken line loses the whole file. Here a change rewrites one value, and a broken node loses
  itself alone.
- **What would show this wrong:** an editor that keeps comments, and still gets the same reports.
  Zed is the candidate, and nobody here has tried it.

## Topics and the outline

**A topic is a path of tags, and the project keeps few of them** (`topics.nim`). Each setting
carries tags, and its places follow from the tags and the tree. So a setting stands under text and
under style, and nobody writes its paths.

- **Worth lies in what the tree leaves out.** Nine settings of an editor allow 16,576 paths, and
  seven topics sort them. The rules in the header of `topics.nim` say why a topic goes.
- **The module proposes a tree, and the project decides.** Its proposal for those nine settings is
  the tree that the page keeps. Verified by `test_topics.nim`, and over 300 random programs.
- **A new setting moves no old one**, since a place depends on the tags of its own setting alone.
- **A topic whose settings all stand elsewhere is left out** (#1935D12).
- **A tag is a word of the program**, and the module knows no gismu. So a project can sort by plain
  English words, and needs no list.
- Topics are two tags deep at most. That suits tens of settings, and nobody tried hundreds.

### Tags out of plain descriptions

**The page of settings describes each setting in plain words, and its tags follow**
(`programs/wordings.nim`). Each tag is one gismu, as the Architect asked. So "colour of the words"
is about `valsi` and `skari`, and through them about text, language and style.

- **The words and the topics stand in one text of the project** (`programs/curations.nim`), apart
  from the file of the person. The page can change it, and an undo gives it back.
- **A table leads 66 common words to their gismu.** Another word goes by the gismu list and then the
  lujvo list of `rictadni`. A word that neither knows is named, and never guessed.
- **A line finds a setting by its tags where no name fits** (`programs/findings.nim`). A value then
  tells settings apart that a word fits alike. So "skari off" is the colours of words, since the
  theme takes no "off".
- **`rictadni`, `ricysoho` and `tallier` come as one clone of this repository**, in the feature
  `programs` of the nimble file. So a project that imports the module takes none of them. The page
  of settings reads the first two, and `tests/probes.nim` alone counts by `tallier`. Origin:
  `https://github.com/mraxilus/delegations`, in `contributor/bangu/` and
  `contributor/common/tallier/`, at commit `6a301be0f0c7216e59656eb8bf1d350bee86b06e`. Each stands
  under the Prosperity Public License 3.0.0.
- Rejected: a copy of the gismu list, since the page is to show how real tags sort settings.
  Cost: a restore clones this repository, and held 138 MB on 2027-01-01 by `du -sm`.
- To pin the lock again, run `atlas pin --feature:programs`. Without the feature, Atlas writes a
  lock with no commit.

### Outline

**The menu is one outline with one branch open** (#1935D15, `outlines.nim`). So no setting shows
twice, and the closed menu is as long as its widest topics. The search narrows the same outline.
Cost: the rows below an opened branch move, which is hard on eyes that rest on a target.

## Shown words

**One table holds each word of the module in English and in Lojban** (`words.nim`), and each program
holds its own beside its actions. A refusal comes in both languages at once, so the page picks one.

- **A message with a value is a routine that fills an array of languages.** So the compiler refuses
  a language that it leaves out. Rejected: a `case` in each routine, which says the same with more
  lines.
- **The Lojban is the choice of a model, and no skilled reader has checked it.** The grammar of
  `ricysoho` reads each whole text, which shows form, and not sense. Verified by `test_lojban.nim`.
- **Each name that a page shows also works as input**, in both languages. Verified by
  `test_lines.nim`, and for commands and names of languages by `test_editors.nim`.
- **The language names itself `la .lojban.`**, as it does on the control of
  `contributor/bangu/rictaigau`. `lojbo` says that something belongs to it, and still works as
  input. Prose often leaves out the first dot, as `la lojban`. So a line that names a language or a
  command reads each dot as a space.
- **`English` alone turns the desk, and not the editor**, whose search finds the setting of the
  glosses by it. `In English` turns both.

## Programs

`programs/` holds the programs that test the module, each beside the page that follows.
`programs/desks.nim` is a desk with a clock, a picture, a cup, notes and lines. It exists because
settings use three of the six kinds alone, as the Architect ruled that places come first (#1935D5).

`programs/editors.nim` is an editor with 13 settings, of which four wait for somebody to place them.
Its state holds the values and the text of the project, and forwards six routines to the settings.

`tests/suites/lamps.nim` is a lamp with seven settings and no places. It holds that a program of
settings needs a table, and no routine of its own.

## Pages

**Both pages share what they do alike** (`programs/frames.nim`, `programs/frames_shown.nim`). That
is the language, the answers, the voice, the grid of modalities, the files, the swipes and the rest
of the eyes. A page adds how it draws, and what its events mean. So a third page starts from there.

**Each page holds its path in its title alone, and shows none.** A person uses both pages as
programs, and a path over the name of a program looks out of place. The Architect said so of another
page, and the curator took it as the rule for each program (issue 2008). Verified by the drive,
which finds no link and no name of the path on either page.

`tools/page.nim` asks `koch name-pages` for the whole title. So it comes from the table of pages in
`README.md`, and a page that this table does not name stops the build. A title turns its last name
alone with the language, since the names before it are the same in each one.

- **The last name of a title stands in three places**: the table of pages, the shell and the table
  of words of the page. The build ties the first two, and the drive holds all three equal.
- **Cost: no page leads back to the home page of the project**, so a person goes back by the list of
  pages.

**Each page has one picture for its card, in `pages/pictures/`.** The picture of the home
page shows three things of the desk. That of the desk shows a cup on its way to a place, and that of
the editor shows the outline with one branch open. The colours are those of the domain (`GUIDE.md`,
How to build home pages).

### What a browser lends to a page

**`src/tailor/pages.nim` holds the key, the file and the kept text of a page, and a program imports
it by its name.** So a terminal and a window link no browser. It shows nothing and holds no word,
since each page says in its own words what came of an act. Asked by `contributor/bangu/tsicrepu`.

- **Rejected: each page writes these parts itself.** Five pages kept a text, and four gave a file.
  Three of them lost a text in silence where the browser refused. One freed the address of a file
  at once, and a browser can read it later.
- **Rejected: `glazier` gives them**, since its record leaves the files of a page to the browser.
- **`keep` tells whether the browser kept the text.** Both pages then say over each view that they
  keep nothing. Browsers can refuse in a private window, in the frame of a host, or once their
  storage is full.
- **`openText` reads the kept text, adds each later key and keeps the result at once.** A page that
  calls `withKeys` itself can forget the last step, and the keys then go at the next read.
- **A page in a frame gives a file by `downloads` of its host, or shows no button.** A frame of
  `claude.ai` starts no file by a link. Cost: a page in any other frame shows no button, also where
  a link would work.
- **The address of a file stays for one minute.** A browser can read it after the press. The
  minute is a choice, and nobody measured how late a browser reads.
- **A file goes in as a `Blob`, and a text becomes one by `toBlob`.** So no call can swap the text
  and the name, which both are strings elsewhere.
- **A second tab takes each text that the first one keeps** (`whenOther`, and `follow` of both
  pages). Otherwise the tab that changes something last undoes the work of the other in silence.
  - The dialogue takes it by `join`, so a note that somebody is writing goes on. Undo takes the
    change back, and quick changes of the other tab are one step.
  - A tab that takes a text sends none back. Before that rule, two tabs that acted at once sent up
    to 14 texts each.
  - A text in the field that is not whole yet stays. Cost: its next letter puts the whole text of
    that field in place of what the other tab did, and that tab then shows so.
  - A tab whose own text the browser refused takes none, since that text stands nowhere else.
  - Cost: undo brings back no comment and no key of a text that another one replaced. It holds
    values alone, as where a person opens a file.
- Verified by the drive in Chromium 159, with a real second tab. A host, a folder and a refusal
  stand in for real ones there, and so does the storage of `test_pages.nim`. Not tried: Firefox,
  Safari, and the host of `claude.ai`.

### Page of the desk

**The page turns events into signals, and draws what the dialogue holds.** No rule of any action
stands in `programs/desks_page.nim`. The drive holds that real events reach the actions, and the
suites hold the rules. Verified by `nim r tools/build.nim drive`: each of seven modalities alone did
each of seven actions, on 2026-12-31 in Chromium 159.0.8154.112.

- **One motion of a pointer is a whole action.** A drag that starts on a thing moves it, and one
  that starts on the bare desk draws. A drag under 220 ms is a flick, which pushes. So to draw over
  a thing, a person names the action first.
- **Eyes alone rest twice for a place.** A bare place is no button, since eyes rest everywhere. So
  the first rest puts a mark, and a button beside the mark takes it. Cost: one second more. A line
  has no card, so one rest near it takes it.
- **A thing that another one covers whole has a button in the strip** while an action wants a thing.
  Neither a finger nor eyes find it on the desk.
- **The numbers of places show only while an action wants a place**, and the cards fade meanwhile.
  Rejected: numbers that always stand, since they cover the desk.
- **A swipe shows each step as the finger goes**, one for each 44 pixels. So a person sees the count
  and stops there. Nobody measured how well a person does so.
- **The typed line and the voice keep the input focus apart**, each at its own words, since both can
  stand unfinished at one time. The voice forgets its own as it starts to listen, and as it ends.
- **The file loses a broken node alone, as the file of settings does.** Cost: the thing of that node
  leaves the desk until the node is whole again. An action meanwhile writes the file without it, and
  an undo brings it back.
- **The pointer stands in for the eyes**, and the drive feeds words in place of a microphone. No
  tracker and no microphone was tried.

### Page of the editor

**Three modalities share one routine that takes a node** (`isTaken` in `programs/editors_page.nim`).
A press, a rest of the eyes and the one button each name the node, and none has code of its own for
a setting. Verified by the drive: each of seven modalities alone changed each of nine settings, on
2026-12-31 in Chromium 159.0.8154.112.

- **The search says the line to a dialogue of its own.** The row then shows what would come of it,
  as `auto → dark`, before any activation. So no second reader of lines stands in the page.
- **Where an action refuses a line, enter says why, and runs no row that the search found.**
  Otherwise "turn off glosses and bars" would turn one switch.
- **A setting that eyes or keys point at opens nothing.** The rows below would move under the eyes.
- **A look ends nothing that waits**, as a question to the person, or the words of a heading.
- **One button also walks to undo, and to yes and no while the page asks.** Where another modality
  changes what it walks over, its frame starts anew.
- **A key of the file works in each view**, and a change of the file binds it anew at once. A
  signal waits outside a field of words, since a browser gives that field an undo of its own. A key
  that stays down goes on for a step and an undo, and takes once.
- **A key goes by what it types** (Text and files). Y and Z change places on a German keyboard, and
  A and Q on a French one. Verified by the drive, with a German `Z` and a German `/`. The text names
  each key by whose name no key goes.
  - A key of the file that no field takes for itself, as `F2` or `Escape`, works in each field. So a
    person who binds `Escape` no longer leaves a field by it.
  - A key that a person holds to steer a view is no action here, since an action runs once. Such a
    key goes by its place, where the hand rests, and the program reads it itself. That is how
    `contributor/ronri/pga_visualiser` moves its eye, by its own account on 2026-12-31.
- **The page frames what `take` would run while a walk over names or letters stands.** So a person
  who has three keys alone sees each stop: a row, a letter or undo. Its branch opens, and it comes
  into view. Steps by voice and by line get the same frame. Verified by the drive: `next`, `take`
  and `leave` alone changed each of nine settings, in a window 400 pixels high.
  - A press on a topic, and a search, end the walk, since `take` would run a row that nobody sees. A
    line that says `next` goes on where the walk stood.
  - No frame stands on a setting that is open, whose value shows each step. While the one button is
    on, the frame is its own.
  - Cost: each walk starts at the first setting again. With `next` alone, the ninth one takes ten
    keys to open.
- **The text of the person is written after each signal**, one value for each setting that changed.
- **One tab changes the text of the project.** The Architect asked for it, so that a person sees
  what a topic is worth. It names each topic with what it sorts, and each topic left out with its
  reason.
  - Cost: a comment alone in that text gives way to the text of the page at the next visit. Only
    what moves the menu counts as the person's own.
- **Words take the board of letters by eyes, swipes, steps and one button.** Verified by the drive:
  each of them wrote a capital or a digit, by a turn of the board.
- **A line opens a file, and a voice is led to the button.** The browser counts a voice as no press.
  So the page moves the focus of the keyboard to the button, and one Enter there lists the files.
  Eyes that rest on the button get the same answer, and reach each other button of the file too.
  Verified by the drive with a voice and with eyes, where the page is told that nobody pressed.
  `curator/teacher` built this form first.
- **Two settings show amounts that are not whole.** The spacing goes by quarters of a letter, and
  the slant goes below zero.
- Cost: the page holds 7.2 MB, of which the lists of `rictadni` are about 2.7 MB.

### Words, style and drive

**Each word of a page comes from a table**, in English or in Lojban. Each element of a shell names
its message. A shell holds the last name of its title alone, in English. The build finds the row of
the page in the table of pages by it.

- A second build dresses each word in brackets and makes it longer, up to three times. The drive
  reads both builds in each view, five widths and two languages. It fails on a word without
  brackets, and on one that leaves its box. Both faults were put in by hand once, on 2026-12-28, and
  it found both. The narrowest width is 320 pixels, which WCAG 2.2 asks for in criterion 1.4.10.
- The drive opens the board of letters at each of those widths too, since its buttons are the
  narrowest boxes. It fails there on a word that breaks inside, as "Lett-er" did on a phone.
- **The example of the typed line is text behind it, and no placeholder.** A browser cuts a
  placeholder in silence and never wraps it, and at 360 pixels both examples lost their end. Cost:
  a placeholder of one space tells the style whether the line is empty. At 320 pixels the example
  takes three lines, and the desk gives 20 pixels for them.
- Names of things on small cards, and words of a person in a row, can end in an ellipsis. So can the
  words of a note, whose card shows only the lines that fit above its name.
- **The page counts the lines of a note**, since the ellipsis of a browser wants their count, and no
  rule of style gives it. Rejected: a count for each height of a card, which hid lines that fit. A
  card too low for both shows its words alone, and the file of the desk still holds its name.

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

## Cost

**A person waits on one key press.** Each one takes less than a frame of 16 ms on both pages. The
first letter of a search comes nearest. Taken on 2026-12-31 in Chromium 159.0.8154.112 of a cloud
container, with handlers and layout together. One script sends the events, in five takes of each
row:

| What the person does | Runs in a take | Slowest | Median, by take |
| --- | --- | --- | --- |
| types a letter in the search of the editor | 96 | 12.3 ms | 1.8 to 2.1 ms |
| steps the size of the letters | 13 | 6.1 ms | 2.6 to 2.8 ms |
| opens a topic | 20 | 3.8 ms | 1.5 to 1.7 ms |
| presses a key on the desk | 40 | 4.2 ms | 1.6 to 1.7 ms |
| types a letter in the line of the desk | 48 | 0.8 ms | 0.0 to 0.1 ms |

- **The first letter of a search is the slowest.** It took 7.4 to 12.3 ms in those takes, and 9.2 to
  14.6 ms in five takes of a build just before. So the spread is that of the machine, and the first
  letter can still pass a frame on a slower one. Each later letter took 5.7 ms at most.
- **A line on a table of 23 settings took 6.5 ms, and takes 0.8 ms.** It took 1.6 ms once each value
  named its setting, and the constant list gave the rest. A template for each row brings it to
  0.65 ms. Taken on 2026-12-31 in Node 22.24.0, as the median of 200 lines, twice. The bench of a
  reviewer gave 8.8, 1.3 and 1.1 ms, and 1.0 ms with the template.
- **The module adds 0.5 MB to the script of a page**, or 70 kB packed by gzip. That is a program of
  two settings and one line, in a release build, less an empty program. A larger table adds its rows
  and its list of words. `curator/teacher` saw its own script grow by 0.6 MB, with the new parts of
  its page in it.
- **The page searches once by itself as it opens**, since the browser compiles code at its first
  run. Without that search, the first letter took 15.9 to 17.2 ms in three takes.
- **A phone was not timed**, and there a letter can pass the frame.
- **`tests/probes.nim` holds one probe for each kind of action**, and `koch check-costs` compares
  them at each change. The dearest line is a word that leads by its tag alone, at 1.8 million
  instructions. Each such line builds the index of settings anew.
- **A page copies each problem of a file that goes through a routine.** So `sortByLine` sorts them
  in place. `readBroken` takes 2.4% fewer words of script by it, and 7% fewer copies. Measured on
  2027-01-02 in Chromium 159.0.8154.112.
- **A file full of parts that count for nothing is read more slowly than by line alone.** With 3,000
  such parts, it takes 30% more instructions, and 3 ms in place of 2 ms. That buys the node of each
  part. `readStrays` counts it. Taken on 2027-01-02 in Node 22, as the median of 300 reads, twice.
- **A page shows a cost that a compiled program hides.** To look for the marks around the words of a
  note made `sayWords` 0.5% dearer in instructions, and 2.1% in words of script. A page fills a
  table of 256 numbers before each search for a mark of more than one byte. A compiled program calls
  `memmem` there. So a mark is counted only where one stands at an edge. Measured on 2027-01-01 in
  Chromium 159.0.8154.112.
- **The guard for pages of `tallier` counts the same probes in a page.** A change of
  `src/tailor/lines.nim` takes this count by hand, before and after. From
  `contributor/common/tallier`, run
  `nim r tools/guard.nim --chromium:<path> ../tailor/tests/probes.nim <output.nim>`.
- **No count holds the drawing of a page yet.** The drive proves what a page shows, and not what it
  costs.

## Open questions

- **Which browser holds the counts of a page?** The guard for pages of `contributor/common/tallier`
  counts the words of script, the copies and the nodes of each act. It refuses a baseline of another
  browser. Playwright 1.63.0 pins Chromium 153, which the runner fetches, and the container of a
  delegate holds 159. `contributor/bangu/rictadni` takes one pinned Chromium from the store of koch
  in both places. That costs this project a second browser beside that of Playwright.
- **Is a place fine enough for a view in pixels?** A place splits the surface into 729 units each
  way, so one unit is 2.6 pixels on a view 1,920 wide. A fourth pair of digits would give 6,561
  units. Nobody tried either on such a view.
- **Does the module take tags out of descriptions itself?** The page of settings reads the plain
  description of each setting by `rictadni`. That stays in a program here, until a second project
  wants it.
