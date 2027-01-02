# teacher

The domain-neutral worked example under the curator root. A teacher shows others how. So a new
project copies this one, which carries the full project shape. It has a small ring, works with a
page, and a module that implements an authority.

## The ring

`src/teacher.nim` is the small part, and a project with no page copies it alone. It exercises the
compile-time mechanisms that the constitution asks for:

- a build-time configuration validated statically;
- a distinct type over a range;
- a symbolic operator with a named alias, and a poisoned operator;
- a Unicode identifier, and a section banner;
- a test matrix over four ring sizes, with the lowest and the highest that the build takes;
- a nimble file, provenance and glossary.

It replicates no authority. The static pass reads it on every run, and `koch list-projects` names
it when its own code changes.

## The works

`src/works.nim` is the part for a project with a page or a long-running program. It draws three
pictures, an attractor, a Julia set and a lace, and it searches a list of 20,000 short texts.
**Each work can plant faults in its frame, one or many at once.** The picture then stays the same,
and the frame costs more. The faults stack, so many together can cost more than their sum.

**`contributor/common/tallier` measures each stage of a frame,** and the works show how a project
takes it:

- The page draws a curve of its frame times, and a list of the stages with their time. Each row also
  says what its stage copied, built or read. So a fault shows by name. The curve of the same picture
  without a fault stays behind it, as a faint line.
- The window of the system shows the same pictures with no browser (`app/window.nim`). A panel
  beside them has the list of stages and the controls of the page.
- The terminal program prints the same figures as a table. `app/options.nim` holds each of its
  options, and `app/refusals.nim` prints each wrong one as a finding, through `curator/crier`.
- Inspect counts what each routine calls and writes, where those figures stand still. The test
  `tests/test_works_inspected.nim` runs it on `tests/programs/frame.nim`.
- A test fails where tallier names no fault. `PROVENANCE.md`, Planted faults, maps each fault to the
  count that names it, and gives the reason of each gap.

To import tallier in your own project, read `app/counts.nim`, `app/costs.nim` and `app/panel.nim`,
in that order.

**`contributor/common/tailor` gives each setting of the page one text,** and one table for it. A
person changes a setting by a control, a key, a typed line, a voice, or the text itself. To import
it, read `app/settings.nim`, `app/settings_page.nim` and `app/lines_page.nim`, in that order.

## The contrast

`src/contrast.nim` tells how far two colours stand apart for the eye. It is the example of a project
that replicates an authority, here the contrast ratio of
[WCAG 2.2](https://www.w3.org/TR/WCAG22/). Its header maps each name to the text of the authority,
and `tests/test_contrast.nim` cites the sentence that each check holds. For the weight of bold, it
cites CSS, since WCAG gives none.

## Parts, and how to leave one out

A project copies this one, and then deletes each part that it does not need:

1. Delete the files of the part.
2. Delete each line of a Nim, nimble, `cfg` or HTML file that holds one of its words, in capitals
   or not. Each line that stands deeper under it goes too, and so does the bracket that closes them.
3. Delete its section here. In the other sections, delete each path that is gone and each word that
   marks no line now. A section with no path left goes too. The test below reads this list.
4. Cut the part from `PROVENANCE.md`, and run `atlas pin atlas.lock` where the nimble file changed.
5. Where the page changed, run `nim r tools/build.nim recount`, unless Guard of the page went too.

The rest then compiles, and holds no file and no word of the part. `tests/test_parts.nim` holds that
for each part, by steps 1 and 2 of this list.

### Works

- **It shows** a page, a terminal program, a profiler that finds a planted fault, and probes that
  hold the cost of a frame.
- **Files:** `src/works.nim`, `src/works/`, `app/`, `pages/`, `tools/`, `nim.cfg`, `atlas.config`,
  `atlas.lock`. Of its tests, `tests/browser/`, `tests/programs/`, `tests/window/`,
  `tests/command_lines.nim`, `tests/costs_page.nim`, `tests/probes.nim*`, `tests/probes_page.nim`,
  `tests/suites_works.nim`, `tests/test_lojban.nim`, `tests/test_options.nim`,
  `tests/test_picks.nim`, `tests/test_poster*.nim`. Then `tests/test_refusals.nim`,
  `tests/test_s*.nim`, `tests/test_timeline.nim`, `tests/test_views.nim`, `tests/test_works*.nim`.
- **Words:** `tallier`.

### Refusals

- **It shows** a finding for each wrong option, with its place and what to write. Without this part,
  one line names each wrong option, and the option `--form` does nothing.
- **Files:** `app/refusals.nim`, `tests/test_refusals.nim`.
- **Words:** `refusals,`, `refusals.write`, `crier`.

### Settings

- **It shows** how one text holds the settings and the keys of a page. The person changes it on the
  page, by a control or in the text itself, and saves it as a file. The terminal program takes the
  same file. The table and the reader come from `contributor/common/tailor`.
- **Files:** `app/settings*.nim`, `tests/browser/settings_page.nim`, `tests/test_settings*.nim`,
  `tests/window/settings_window.nim`. Then `app/lines_page.nim`, `app/searches.nim`,
  `app/voice_page.nim`, `tests/browser/lines_page.nim`, `tests/test_searches.nim`.
- **Words:** `settings`, `Flag.Kept`, `keyShown`, `LineKeyUnknown`,
  `lines_page`, `prepareLine`, `sayLine`, `checkLines`, `holdLines`, `"lines"` and `"lines_`. Then
  `NameLine`, `ExampleLine`, `Voice`, `exemplify`, `data-example`, `styleExample`, `idleShown`,
  `choicesShown`, `offerShown`, `pressShown`, `dataset.press`, `whichShown`, `answerShown`,
  `NAMES_ASKED`, `typeLine`, `askWhich`.
- **What goes too:** the page forgets the language that a person chose. So a page with two languages
  keeps this part.

### Lines

- **It shows** how a person types or says what the page does, as `plant blur`. A line presses a
  button by its words, or changes a setting by the words of its table.
- **Files:** `app/lines_page.nim`, `app/searches.nim`, `app/voice_page.nim`,
  `tests/browser/lines_page.nim`, `tests/test_searches.nim`.
- **Words:** `lines_page`, `prepareLine`, `sayLine`, `checkLines`, `holdLines`, `"lines"`,
  `"lines_`, `NameLine`, `ExampleLine`, `Voice`, `exemplify`, `data-example`, `styleExample`,
  `idleShown`, `choicesShown`, `offerShown`, `pressShown`, `dataset.press`, `whichShown`,
  `answerShown`, `NAMES_ASKED`, `typeLine`, `askWhich`, `signal`.
- **What goes too:** a key of the file then makes no signal, so none calls undo there.

### Views

- **It shows** a list that a person keeps, gives out as a file and opens again. Each view has an
  identifier with a type, from `curator/bouncer`. So a file that somebody opens twice adds no twin,
  and an identifier of another type is refused.
- **Files:** `app/views.nim`, `app/views_page.nim`, `tests/test_views.nim`,
  `tests/browser/views_page.nim`.
- **Words:** `views`, `bouncer`, `NameView`, `LineView`, `viewShown`, `removalShown`, `keepOne`,
  `dataset.said`, `numberStrange`, `number.isSome`, `checkRows`.

### Languages

- **It shows** a page in two languages. The person chooses one, and the browser keeps the choice.
  The table of words has a second column, and each sentence that counts has a second form.
- **Files:** `app/languages.nim`, `tests/browser/language_page.nim`, `tests/test_lojban.nim`.
- **Words:** `languages`, `lojban`, `nameShown`, `NAME_BY_LANGUAGE`, `chooseLanguage`,
  `language_page`, `ricysoho/src`, `Ricysoho is folder`, `ricysoho too`.
- **What stays:** each module of the page keeps what it said last, so that it can say it again. A
  page in one language reads that no more, as `COUNTS_SHOWN` and `LINE_SAID`.

### Undo

- **It shows** how a person goes back over each pick of the page, by button and by key. One routine
  shows picks, whoever made them, and figures are keyed on a revision.
- **Files:** `app/timeline.nim`, `app/undo.nim`, `app/undo_window.nim`,
  `tests/browser/undo_page.nim`, `tests/test_timeline.nim`, `tests/window/undo_window.nim`.
- **Words:** `undo,`, `Undo(`, `NameUndo`, `NameRedo`, `undo_page`, `undo_window`, `timeline,`,
  `Signal.Undo`, `Signal.Redo`, `takeKeyUndo`.

### Poster

- **It shows** work that takes longer than a frame may. The page gives it to a `Worker` and plays
  on, and the terminal program shares it between the cores. Both then save one kind of file, PNG.
- **Files:** `app/poster_page.nim`, `app/poster_terminal.nim`, `src/works/posters.nim`,
  `tests/browser/poster_page.nim`, `tests/test_poster*.nim`.
- **Words:** `poster`, `knoller`.

### Window

- **It shows** the pictures of the works in a window of the system, and no page. It draws by the
  same works, with the controls of the page beside them. It also answers the keys of the same
  settings file.
  `contributor/common/glazier` opens the window, tells its events, and shows the pixels. The runner
  tries the program on Windows too.
- **Files:** `app/*window.nim`, `tests/window/`, `tools/window.nim`.
- **Words:** `windowShown`, `sdl3`, `app/window`, `tools/window`, `window|`, `suite_window`,
  `windows|`, `system_windows`, `system-windows`, `_window.nim`, `LineFileUnread`,
  `LineDialogAbsent`.

### Contrast

- **It shows** a module that implements an authority, WCAG 2.2, and a suite that cites the
  sentence of each check. The page is held to it in Chromium.
- **Files:** `src/contrast.nim`, `tests/browser/contrast_page.nim`, `tests/test_contrast.nim`.
- **Words:** `contrast`.

### Guard of the page

- **It shows** how a project holds what a person waits for on its page, as a frame or a press. The
  drive counts each act in Chromium, and fails where a count moved.
- **Files:** `tests/browser/guard_page.nim`, `tests/costs_page.nim`, `tests/probes_page.nim`.
- **Words:** `guard`, `recount`.

### Inspection

- **It shows** what one routine costs, down to its calls and the bytes that it writes.
- **Files:** `tests/programs/`, `tests/test_works_inspected.nim`.
- **Words:** `inspection`, `inspected`.

## Features left out

Some features that projects share are not here. They are a sidebar, a light theme, TypeScript and a
message with a schema. Arenas, generated code, a façade and the subcommand `head` are the others.
`PROVENANCE.md`, Features left out, gives the reason for each one, and where to read it.

## Build and test

```sh
nim r koch check                 # from repository root: every check a pull request runs
nim r koch test curator/teacher  # this project alone, each stub
nim r koch drive curator/teacher # page in Chromium, and its font faces
nim r koch check-costs           # work of each probe, against commit that branch started from
```

These run in this folder:

```sh
nim r tools/build.nim page       # build/page/works.html, one file that loads nothing else
nim r tools/build.nim measure    # time of frame for each picture and fault, in Chromium
nim r tools/build.nim recount    # tests/costs_page.nim, which holds what each act of page costs
nim r tools/build.nim terminal   # binaries/works
nim r tools/build.nim blocks     # binaries/works_blocks, which counts blocks of memory
nim r tools/build.nim window     # binaries/works_window, the pictures and controls in a window
nim r tools/build.nim windows    # build/windows/teacher, as a person on Windows gets it
binaries/works --help
binaries/works --work:lace --picture
binaries/works --work:texts --fault:each          # one run with no fault, then one for each fault
binaries/works --work:lace --fault:copied --fault:overrun  # both faults in each frame
binaries/works --work:julia --fault:all           # every fault in each frame
binaries/works --settings:teacher.nif.txt         # picture and faults that the page saved
binaries/works_blocks --work:texts --fault:built  # blocks; its times are not those of `works`
binaries/works_window teacher.nif.txt             # picture, faults and keys that the page saved
binaries/works_window --try                       # each picture once, held against what was drawn
nim r -d:release app/poster_terminal.nim julia julia.png  # large picture, drawn on each core
```

Inspect prints each routine that a small program ran, with its calls, instructions and bytes. The
program prepares each work and then draws one frame, so compare a run with faults and a run with
none. Name the faults in `works.faults`, with a `+` between two:

```sh
nim r dependencies/tallier/contributor/common/tallier/tools/inspect.nim \
  --flags:"-d:teacher.modulus=5 -d:works.side=32 -d:works.points=100 -d:works.texts=100 \
  -d:works.faults=Called" tests/programs/frame.nim
```

This needs the compiler that the project pins in `teacher.nimble`, and git. `nim r tools/build.nim
system` lists the other packages. The tests run as a matrix over `-d:teacher.modulus=<size>`, for
the sizes 2, 4, 5 and 16. The works need the ring of five steps, and `app/nim.cfg` sets it for the
page and the program.

## Published pages

A page on claude.ai starts no download of its own, and hears nobody by itself. So declare the
capabilities `downloads` and `dictation` for the page, and then publish it. Without the first one,
and for a visitor from outside, the page shows no button that saves a file. Without the second one,
it asks the browser itself to hear, which a frame can refuse.

The page is the file `build/page/works.html`. It is the only one of this project, so it is the home
page too.

The card of this project shows `shot.png`, which goes beside the page on claude.ai and into no
commit. It is the built page in a window of 1280 by 800 pixels, 2 s after it opens. Take it again
where the page changes its look.

| Page | State | What it shows |
| --- | --- | --- |
| [Teacher][home] ![][home.svg] | tool | the worked example that each new project copies |

[home]: https://claude.ai/artifact/LrWZayQawMQo94pWs1xRgn
[home.svg]: pages/pictures/teacher.svg
[shot]: shot.png

## Status

Every ring law is verified by exhaustive enumeration, in four ring sizes. The laws of the works
hold in C and in JavaScript. Tallier names 16 of the 17 faults, and one of them by Inspect or by
the guard of the page alone. Nothing counts the last one, a blur that nobody sees. Unreviewed by a
human.
