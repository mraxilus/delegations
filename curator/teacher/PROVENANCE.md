# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-09-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 9d3a540883d7ac9e |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from the brief of the Architect. It is domain-neutral, so that
the worked example of the project shape depends on no real domain. No authority is
replicated, and the laws tested are the ring's own. There is no vendored source.

This project exists to be read and copied. It holds two parts, and neither one needs the other
to be copied:

- **The ring** shows the compile-time mechanisms that the constitution asks for, each one once,
  in the smallest project shape that the audit accepts. It is `src/teacher.nim`, with its suite.
- **The works** show how a program with a page keeps a frame cheap, and what a profiler has to
  name where it does not. They stand in files of their own. A project with no page leaves out
  `src/works.nim`, `src/works/`, `app/`, `pages/`, `tools/`, `tests/browser/`,
  `tests/suites_works.nim` and the stubs `tests/test_works*.nim`. It leaves out `nim.cfg`,
  `atlas.config` and `atlas.lock` too, and the requirement of tallier in the nimble file.

The name is that of a person who shows others how, as each project under `curator/` takes one
(`curator/README.md`). A new project copies this one (#1565).

## Representation

**Steps are a distinct range, and the ring size is a build-time define.**
`Step = distinct range[0..MODULUS-1]` makes an out-of-range literal a compile-time error.
It also lets plain `+` be poisoned in favour of `⊕`. `MODULUS` defaults to 4, and a static
check validates it in 2 .. 16 and names the value when it fails. Rejected: a plain `int`
with runtime checks, which would exercise none of the compile-time mechanisms that the
project exists to show. Cost: two ring sizes mean two builds, which the test matrix covers.

The code allows a ring of one step. There each ring law holds trivially, and only the poison
and render checks keep their meaning. The upper limit is a choice of scope. The suite walks
every triple of steps, so its cost grows as the cube of the ring size. No test reads
either limit, so each one moves in the static check alone. Verified by hand with Nim 2.4.4,
2026-12-24: with the check lifted, the suite passes at 1, and 0 fails as an empty range.

Here is a trap, and it is why the poison test reads as it does. `compiles(Step(MODULUS))`
is **true**, but `let s = Step(MODULUS)` fails to build, because the conversion is invalid. The
pragma `{.define.}` causes it. `compiles` and `nim check` both accept a bare constant that holds
the pragma, and `nim c` and `nim js` reject the same line. `compiles` rejects
`Step(MODULUS + 0)`, a literal of the same value, and a constant of that value with no pragma.

The poison test takes `Step(MODULUS + 1)`, which `compiles` rejects. Verified by hand with Nim
2.4.4, 2026-12-24, at ring sizes 4, 5 and 16, for each form and each command that stands here.

The suite pins the false positive of `Step(MODULUS)` as a check of its own. That check fails once
the compiler agrees with its own build. Verified by the stub of each ring size on Nim 2.4.4, the
pin.

## Operations

**Advance is `⊕` with the alias `advance`, and inversion and identity are named.** `𝟎` is a Unicode
identifier on purpose. It exercises rune-counted line width and the prose scanner, rather than
notation from an authority. Article III.1 asks for canonical notation where a domain has one, and
this ring has none. Each law is verified by the stub of each ring size, over every pair and triple.
The laws are commutativity, associativity, identity, inverse, involution, and positions inside the
ring.

## Tests

**One stub for each ring size, and each includes one shared suite** (Article IX.7). The suite is
`suites.nim`, and its suites are named after the subject of the header table, because no external
authority exists. Each stub is its own compile, so a ring size fails by name and runs alone. The
sizes are both ends of the range, 2 and 16, and an even and an odd one between them. `nim r koch
test curator/teacher` lists each stub.

The works have one shared suite too, `suites_works.nim`. Two stubs run it as a compiled program, one
for each source of memory (Tallier), and one runs it as JavaScript. Each takes a sheet of 128 cells
to the side, so that each form of a frame runs through every round of the lace. A fourth stub,
`test_works_page.nim`, takes the sheet and the points of the page.

**The range of each size is what this project runs**, 64 to 512 cells and 500 to 20,000 points. The
probes take the lower end, and the page the upper one.

- Rejected: 32 to 2,048 cells and 1 to 200,000 points, which no test reached. On a sheet of 1,024
  cells, a routine that holds a `Studio` ends the program, since the stack of 8 MiB is too small.
  With no bound on the stack, the suite passed at 2,048 cells and 200,000 points. Verified by hand
  on Nim 2.4.4, 2026-12-27.
- Cost: on a sheet of 64 cells or fewer, the planted copy of the lace shows no sign. So no stub runs
  the suite there, and the probes alone draw at that size.

The suite of the page is `browser/suite_page.nim`, which `tools/build.nim drive` runs. It holds
that the canvas shows what the library draws, for each picture and each fault. It also holds the
panel (Panel). It moves the clock of the page by hand, so no verdict depends on the speed of a
machine. Its reference is the library itself, so a law of a picture stands in `suites_works.nim`
alone.

**`tests/probes.nim` does once what a person waits on the teacher for, so `koch check-costs` holds
its cost** (`curator/overseer/PROVENANCE.md`, Costs of probes).

- It draws one frame of each work that draws, with the census open, and searches the texts for one
  query of three letters. The run fails where a frame changes no picture, or where no text is found.
- `tests/probes.nim.cfg` gives a sheet of 64 cells to a side and 500 points. Guard reads about one
  million instructions in a second, and a frame of the page takes far more.
- Cost: a cost that only the sheet of the page shows stays unseen, since that sheet is 512 to a
  side. The page itself waits for a guard of pages (#1951).

## Works

**Each work is one kind of program, so each fault has a place where it costs something.** The
attractor is a list whose every item moves in each frame. The Julia set is a picture whose every
cell takes a long sum. The lace is a grid that seldom changes. The texts are a list that a
program in a terminal searches. Rejected: a larger scene, since the works teach a profiler and
test no limit of a machine.

**The page shows the first three, and a terminal program runs all four.** A list of texts has no
picture. The issue that asks for them is
[the four works with planted faults (#1701)](https://github.com/mraxilus/delegations/issues/1701).

**The lace takes the ring of this project as its rule, and opens at round 187.** Each cell adds
its four neighbours to itself. Over a prime ring size 𝑚, 𝑚^𝑘 rounds do what one wide round at
distance 𝑚^𝑘 does. So seven wide rounds lead to round 187, where a walk takes 187. The cost is
that the works need a prime ring size, and build with `-d:teacher.modulus=5`. Verified by
`test_works.nim`, which walks the same rounds one by one, by chains of `⊕`.

**The lace never flickers.** Each round changes every colour, and the criterion 2.3.1 of WCAG 2.2
allows at most three flashes in one second. So a round comes once in 1.6 s, and the colours fade
between two rounds. Verified by `test_works.nim`, for frames from 1/240 s to 5 s: no second holds
two rounds.

**A level stands between a work and its colours.** A work writes one byte for each cell, and the
shading reads a palette. So a turn of the colours costs one palette and one shading, and moves
nothing. The cost is that a picture has 256 levels at most.

**A frame of no time moves nothing, and each work opens on a picture that has formed.** So a
paused page stands still while a person picks a fault or turns the colours. The attractor takes 32
rounds before its first frame, since its glow needs them. The cost is that start, once. Verified by
`test_works.nim` and by the suite of the page.

**Each work gives its frame in stages, and the caller times them.** A pure routine reads no clock,
so `drawStaged` is a template, and it hands each stage to a routine of its caller. The page and the
terminal program hand each one to tallier. `draw` hands it to nothing, for a suite. So the library
imports no profiler.

Rejected: a tally as a parameter, since each project that takes the works would then need tallier.
The cost is that each caller compiles the template again.

**Each stage gives the count of its steps.** A step is one thing that its loops do. It is a point
moved, a turn of the map, a cell coloured, a level compared, a zero written or an answer derived. A
lean loop knows that count from its bounds, so it costs nothing there. The Julia set adds one number
for each cell.

Verified by `test_works.nim` and `test_works_javascript.nim`. They work out the exact count of each
form themselves, and that of each round of the lace.

## Planted faults

**Each frame can take one planted fault, and `src/works/forms.nim` names each fault.** Each one is
a kind of fault that another project had, and that its profiler missed. Three lists stand on
[what the frame profilers missed (#1698)](https://github.com/mraxilus/delegations/issues/1698).
Below, a letter and a number name a row of a list:

- V, [the list of pga_visualiser][list-v];
- B, [the list of pga_benchmark][list-b];
- R, [the list of ricysoho][list-r].

**What each fault stands for.** The last column gives the count of tallier that names it.

| Form | Fault | Rows | Named by |
| --- | --- | --- | --- |
| `Copied` | A value copied whole | V1, 5, 6, 17, 22, 23, 25 to 27, B9, R1, 3, 9, 12, 14 | Copies |
| `Built` | Storage built for each item | V13, 21, 24, B10 | Allocations, where counted |
| `Filled` | Storage filled, then written | B2, 3, 5, 6 | Steps |
| `Called` | A light step that is not put inline | B7 | Nothing: no count holds calls |
| `Overrun` | A walk past the live items | V3 | Steps |
| `Repeated` | One answer derived again | V2, 4, 15, 18 to 20, 28, B12, R4 | Steps |
| `Searched` | A whole list searched for each item | V14, R2, 13 | Steps |
| `Unread` | A result that nobody reads | V9 | A stage that no lean frame runs |
| `Bursting` | Each event answered at once | V7 | Runs of a stage |
| `Hoarded` | Past states kept in memory | V31 | Bytes held, or copies |
| `LaidOut` | A size read after each write | V10, R8 | Sizes read |
| `Rebuilt` | Elements of the page built again | V8, R11 | Elements made |
| `Blurred` | A blur that nobody sees | V12, 16, R5 | Nothing: the graphics process paints |
| `ReadBack` | The canvas read back | V29 | Runs of a stage |

**What has no form here.** V11 spreads a fill over many frames, so its picture differs, and a
fault here never changes a picture. V30 has no known cause. The other rows of B are faults of a
compiler, of a bench or of a build, and none of them stands in a frame. In R6, 7 and 10, the browser
walks thousands of elements for one change. This page has few elements, and no page can read that
walk.

**A fault changes what a frame costs, and never what it draws.** So a reader compares two costs of
one picture. Verified by `test_works.nim` and `test_works_javascript.nim`, for each fault of a
work, and by the suite of the page for the faults of a browser.

**A test fails where tallier does not name a fault.** A fault counts as named where a count passes
that of the lean frame, and never where time alone does. A count is the same on each machine, and a
time is not.

- `test_works.nim`, `test_works_blocks.nim` and `test_works_javascript.nim` hold it for each fault
  of a work.
- The suite of the page holds it for each fault, in the words that a person reads there. The faults
  of a browser stand in that suite alone.

**Four gaps stand as skipped tests, so a run shows them:**

- `Built`, in the terminal program that ships: Nim takes that memory where no import can see it. The
  build that counts blocks names it (Tallier).
- `Called`, in each work: no engine and no import counts the calls of a routine. A count of the
  instructions of one routine would show it, and tallier has none yet.
- `Copied` in the Julia set, in C: gcc removes that copy, so the fault costs nothing there. The page
  counts it.
- `Filled` in the texts: C writes those zeros inline, with no call and no loop to count.

`Blurred` is the fifth, and it stands on the page alone. The graphics process does that work, and
no page can count there. The panel shows it as frames that get later while the code stays as fast.

**A compiler can remove a fault in silence,** so these shapes stay:

- gcc derives a repeated answer once, where it sees the same question. So `toDrift` and `pixelAgain`
  stay out of line.
- The compiler of a browser moves a repeated call out of its loop, and no pragma of Nim stops it. So
  `Repeated` in the Julia set counts the turns of each mirror cell again, from its own place.
- That compiler also drops a small list of numbers that nobody keeps. So `pairs.nim` builds a typed
  array on the page, as a routine that returns a multivector does.
- The page copies an object or a tuple that a constructor returns. It copies none where a routine
  writes the fields of its result. So `next` in `julia.nim` returns a constructor, for `Copied`.
  Each routine that every form shares writes the fields.

Steps come from the code of the work. So they name a loop that does more, and not a fault that the
compiler removed.

## Page

**The page is one file, and loads nothing else.** `tools/page.nim` fills `pages/works.html` with
the script, the words and the font faces. It ships each font face whole, so the file holds about
3.8 MB, and nearly all of that is font faces.

**Each act changes state alone, and the next frame shows it.** A page that is paused draws once
for each act, and then asks for no frame. The page opens paused where the person asked the system
for less motion. It then says that the cost comes once the picture plays. Verified by the suite of
the page.

**The script has no checks of bounds, ranges and overflow.** Those checks take more than half of a
frame. The suites run the same code with them on. The cost is that a wrong index on the page reads
`undefined`, and nothing stops there. Rejected: `-d:danger`, which drops the assertions too.

**One table holds each shown word** (Article XIII): `app/shown.nim`, in English alone. The drive
also builds the page in a false language, which puts each message in brackets and makes it longer.
A word with no brackets, or one that leaves its box, fails the drive. The page has no control for
the language, since it has one language.

**Build and drive.** `tools/build.nim` names each verb and each system package. `drive` takes
Chromium 153.0.8010.12 from the store of the repository, or the one that `TEACHER_CHROMIUM` names.

`tools/page.nim`, `tools/drive.nim`, `tools/drive/collector.nim` and `tests/browser/report.nim`
are copies of files of `contributor/bangu/rictadni`, and each header names its original. A curator
project imports no contributor project outside the domain `common` (`GUIDE.md`, How to add a
dependency), and each project drives its own pages. The originals do not name these copies.

**The page shows its picture by this command:** `nim r tools/build.nim page` in this folder, and
then a browser that opens `build/page/works.html`.

## Panel

**The panel shows what a frame costs, in the form of two panels that exist.** The Architect asked
for that form (#1701). They are the diagnostics of `contributor/ronri/pga_visualiser` and the frame
times of `contributor/bangu/ricysoho`. From them come three parts:

- **The curve** gives the share of frames that end under each time. It has a mark at 240, 120, 60
  and 30 frames in a second, and a logarithmic scale of three decades. The time of one frame in 100
  stands under it.
- **Two bars** split the mean frame and the slowest one by stage.
- **The list** has one row for each stage, with its mean time and its longest.

**It differs from both in five points:**

- **A second curve shows the code of the page.** The screen starts each frame at its own beat. So
  the time between frames stays at 16.7 ms while the code goes from 5 to 15 ms. The label of the
  first curve names its three parts, code, browser and wait, so that one label holds the other.
- **The axis doubles from 48 ms**, where both panels glide to the slowest frame. A glide asks for
  frames, and this page counts what its frames cost. The cost is that a curve can fill only half of
  its box.
- **A colour says which curve it is**, and not how fast it is. So the marks have no colour.
- **The rows keep one order.** ricysoho sorts them by the longest, but a person who compares two
  faults loses a row that moves.
- **No bar shows the frames over 8.3 ms.** At 60 frames in a second, each frame is one of them.

**Each row says what its stage did, beside its time.** It gives the steps, and the runs, copies, new
arrays, new elements and sizes read where there are any. So a planted fault shows by its name, in
the stage that holds it.

**Each pick is counted for eight frames, and timed after that.** Tallier slows a small copy to about
three times its time while it counts. So one tally for both would show a cost that nobody pays. A
part that takes longer than 0.4 s ends after two frames. The count starts again at the first move of
the slider, and where the census opens or closes, since the frame then does other work.

**A stage that rests in some counted frame shows no steps.** A round of the lace comes once in
1.6 s, so its count would else come and go by luck. The page leaves that cell empty, and the
terminal prints `-`. An absent count is an `Option`, so that no reader can show it as 0.

**The page asks for its frame before tallier follows frames.** In the other order, tallier closes
one frame in which nothing was drawn, and then no stage shows its steps.

**The rows cover 480 frames, and the curves 2,048.** The page says both counts. So a slow frame
stays in the curve and in "1 in 100" after its row forgot it. That figure needs 100 frames, and the
panel gives their count until then.

**`app/costs.nim` keeps the time of the code in each frame.** Past 480 frames, tallier keeps the
times of whole frames alone. That time of the code holds the answers to events too.

**The panel draws twice in a second, and its own time is a row.** It writes to elements that stand
already, and it reads no size. So its code never waits for a layout, but the browser lays the new
words out after it.

**The share of the browser comes from one frame in seven.** It stands in a whole reading, and one
reading takes 0.3 ms. So its row gives a mean, and no longest time. The time of the readings stands
in the wait, as 0.04 ms for each frame on average. That mean comes from some frames alone, so the
parts can pass their frame. The row of the wait then holds no figure, and never a 0.

The panel draws each 30 or 60 frames, and seven shares no factor with either. So the readings meet
the frame of a drawing as often as it comes. Rejected: one frame in ten, which shares a factor with
both, and could miss each drawing.

**The curve stays in view while a person picks a fault.** On a phone, it stands at the top of the
window, and the list follows the picture. From 1180 pixels on, the whole panel stands under the
picture. Rejected: a place among the controls, since the faults push it out of the window. A window
of 560 pixels or less in height has no room for it, so it scrolls away there, at each width.

**A person who hears the page, or who uses the keyboard, gets the same figures.** Each bar has a
name that lists its stages, the browser and the wait, with their times. Each count names its stage
as its head. The curve takes the words under it as its name. Two short sentences give the slowest
frame, then both figures, after each pick. They come once, since new ones twice in a second would
never end.

- Cost: the slowest frame that a person hears is that of the first figures, which can hold five
  frames alone.

The control that has the focus never stands under the curve.

Verified by the suite of the page, at 360, 1180 and 1280 pixels of width. It also takes two low
windows, of 780 by 360 and 1280 by 480. Nobody tried a real screen reader yet.

**The colours of the stages come from the palette of the `dataviz` skill.** Its validator reads each
pair of stages that can stand side by side in a bar, on the grounds of all three pictures. Each pair
passes but one. `Colour` beside `Census` reads 7.8 for a colour-blind reader, where 8 is the aim and
6 the limit. So each bar has gaps, and each row names its stage beside its dot. Verified by hand,
2026-12-24.

Verified by the suite of the page, on a clock that it moves by hand. It holds each point of both
scales and both curves, the place of each mark, and labels that leave each other free. It holds the
mean and the longest time of a row, and the pieces of both bars. It holds the curve of the code past
2,048 frames, and the steps of the first screen. Twenty-two errors were planted one at a time in the
panel, and each one fails that suite. Verified by hand, 2026-12-25.

## Tallier

**`curator/tallier` is the one dependency**, a project of this repository. Atlas restores it from
`atlas.lock`, and `atlas.config` names its folder. Its licence is that of this repository. The page,
the terminal program and the suites import it, and nothing under `src/` does. So a project that
copies the ring or the works needs no package.

**The terminal program has two builds**, since the one that ships hides its blocks from tallier. The
suite runs in both, and each program says under its report which count it lacks.

| Verb | Program | Memory comes from | Shows | Lacks |
| --- | --- | --- | --- | --- |
| `terminal` | `binaries/works`, which ships | Nim | bytes held | blocks |
| `blocks` | `binaries/works_blocks` | the C library, by `-d:useMalloc` | blocks | bytes held |

- **Rejected: `-d:nimAllocStats`, which shows both in one build.** Nim then raises one number for
  each block, so the flag slows what the times cover. The curator of tallier rules it out for each
  build that ships ([its correction][flag]). `app/terminal.nim` refuses it as it compiles.
- **What it cost here:** 1.12 ms against 1.02 in `Built` of the texts, and 5.74 against 5.33 in
  `Built` of the Julia set. A lean round showed no difference. Each figure is the lowest of 24 runs
  in random order, on the machine of Figures. Verified by hand, 2026-12-25.

The counts of both builds are verified by `test_works.nim` and `test_works_blocks.nim`. No test runs
the terminal program itself. Its line under the report, and its refusal of the flag, are verified by
hand, 2026-12-25.

## Font faces

The store of the repository holds each font face, with its address and its digest
(`curator/overseer/src/assets.nim`). Nothing here holds a copy, and the built page carries each one.

- **Noto Sans** 2.013, in the weights 400 and 600, from `notofonts/notofonts.github.io`.
- **Noto Serif** 2.013, in the weight 600, from the same source.
- **Noto Sans Math** 2.539, from the same source. It draws `⊕` and the mathematical letters.
- **Commit Mono** 5.3.0 of Fontsource, in the weight 400.

Each one is under the SIL Open Font License 1.1. Each Noto file names that licence in its name
table, and the package of Commit Mono names it in the npm registry. Verified by hand, 2026-12-24.

## Toolchain

**The compiler is pinned exactly, at the version this project was verified on**:
`requires "nim == 2.4.4"` in `teacher.nimble`. It is an exact pin rather than a lower bound.
No single compiler serves every project here, and a range cannot say which one a suite passed
on. The pin moves with `curator/overseer`, which holds the version that builds koch. CI installs
it for this project alone, in its own job.

- Verified by the jobs of `check.yml` at `061b3083`, 2026-12-17: the suites pass on 2.4.4.

## Figures

The ring is unmeasured. Each of its operations is one addition and one modulo.

**The code of a frame without a fault stays under 8.3 ms**, which is a frame at 120 Hz. The figures
come from one machine: 4 processors of a cloud container, with Node 22.23 and Nim 2.4.4, 2026-12-28.

**Frame in Chromium 153, in milliseconds.** `tools/build.nim measure` takes it, over about 30 frames
of a window of 1280 by 900. Each cell gives the slowest frame of three runs first, from its start to
the start of the next one. The screen there starts a frame each 16.7 ms. Then the cell gives the
lowest and the highest middle time of the code, as the panel shows it.

| Form | Attractor | Julia set | Lace |
| --- | ---: | ---: | ---: |
| `Lean` | 17.1, 3.5 to 5.0 | 16.9, 3.5 to 4.5 | 17.0, 0.3 to 0.5 |
| `Copied` | 28.6, 16.5 to 18.2 | 167.7, 73.1 to 76.5 | 17.0, 0.5 to 0.6 |
| `Built` | 18.2, 4.1 to 5.4 | 29.9, 7.4 to 8.5 | 17.4, 1.2 to 1.3 |
| `Filled` | 17.0, 3.7 to 5.8 | 17.0, 4.9 to 5.4 | 16.9, 0.4 to 0.5 |
| `Called` | 17.0, 3.9 to 5.2 | 17.0, 3.2 to 4.2 | 16.9, 0.4 to 0.5 |
| `Overrun` | 17.0, 6.6 to 7.7 | 33.2, 27.6 to 27.9 | 16.8, 0.4 to 0.5 |
| `Repeated` | 17.1, 4.2 to 5.7 | 17.1, 5.2 to 5.9 | 59.6, 13.2 to 22.7 |
| `Searched` | 16.9, 6.6 to 6.7 | 17.1, 4.4 to 5.1 | 16.9, 0.8 to 1.2 |
| `Unread` | 17.0, 4.9 to 5.3 | 17.1, 3.6 to 3.8 | 16.9, 0.8 to 0.9 |
| `Bursting` | 17.0, 3.8 to 5.3 | 17.3, 6.3 to 6.5 | 16.9, 0.5 to 0.7 |
| `Hoarded` | 27.7, 4.4 to 4.8 | 17.4, 2.9 to 3.7 | 17.0, 0.3 to 0.5 |
| `LaidOut` | 16.9, 5.4 to 6.1 | 19.0, 4.5 to 4.6 | 19.7, 1.8 to 2.5 |
| `Rebuilt` | 20.0, 3.7 to 4.7 | 17.4, 3.5 to 4.2 | 16.9, 0.5 to 0.7 |
| `Blurred` | 19.9, 4.7 to 5.6 | 16.9, 3.5 to 4.6 | 18.8, 0.4 to 0.5 |
| `ReadBack` | 20.4, 3.9 to 5.1 | 19.5, 3.7 to 4.5 | 21.9, 0.8 to 1.1 |

One run visits every form on one page, so the compiler has seen other forms before. A person who
opens the page and picks one fault can read another cost. Verified by hand on fresh pages,
2026-12-24: the Julia set took 4.6 ms with no fault, 8 ms with `Repeated` and 10 ms with `Built`.

`Called`, `Rebuilt`, `Blurred`, `Hoarded` and `Bursting` move that time by less than the spread, or
by at most 0.2 ms in the lace. The Julia set with `Bursting` is the exception, at 6.3 to 6.5 ms
against 3.5 to 4.5. The cost of three of them stands elsewhere:

- `Blurred` takes the graphics process from 2.8 to 16.3 ms in a frame, on a software GPU. Verified
  by hand with a trace of Chromium, once, 2026-12-24.
- `Hoarded` takes the live memory of the attractor from 31.3 to 118.8 MB in 242 frames, where the
  lean page stays at 11.2 MB. Verified by hand with `performance.memory`, once, 2026-12-24.
- `Bursting` takes its time in each event. The slowest event takes 13.9 ms in the attractor, 21.3 ms
  in the Julia set and 12.8 ms in the lace. The middle one takes 0.4, 2.7 and 0.3 ms.

**The panel takes 1.7 ms each time that it draws**, twice in a second. It reads its figures from
tallier in 0.9 ms, and shows them in 0.8 ms. Each is the middle of three runs, and each run gives
the median of 16 drawings, at the attractor. Verified by hand with a clock around both routines,
2026-12-25.

**Round of the terminal program, in milliseconds.** `binaries/works --fault:all --rounds:64` takes
it, and each round takes six acts, 2026-12-25. Tallier times and counts in each round. The count
costs most in `Copied` of the texts: 1.44 ms against 1.29 without it, as the lowest of 24 runs.

| Form | Attractor | Julia set | Lace | Texts |
| --- | ---: | ---: | ---: | ---: |
| `Lean` | 1.43 to 2.21 | 3.43 to 4.36 | 0.05 to 0.09 | 0.67 to 1.05 |
| `Copied` | 1.51 to 2.30 | 3.20 to 4.26 | 0.06 to 0.10 | 1.45 to 2.38 |
| `Built` | 1.66 to 2.58 | 4.88 to 7.00 | 0.19 to 0.30 | 1.03 to 1.71 |
| `Filled` | 1.86 to 2.57 | 4.37 to 6.02 | 0.10 to 0.16 | 0.86 to 1.31 |
| `Overrun` | 3.16 to 4.79 | 30.40 to 36.25 | 0.09 to 0.16 | 2.06 to 3.23 |
| `Repeated` | 1.74 to 2.53 | 4.59 to 6.29 | 3.82 to 6.93 | 0.99 to 1.66 |
| `Searched` | 2.25 to 3.18 | 3.23 to 4.49 | 0.17 to 0.27 | 2.81 to 4.31 |
| `Unread` | 1.82 to 2.53 | 2.71 to 3.60 | 0.57 to 0.65 | 1.40 to 2.21 |
| `Bursting` | 1.82 to 3.07 | 17.38 to 22.40 | 0.37 to 0.66 | 3.17 to 5.38 |

One row moves by up to twice between runs of the same code. So a pair of single runs shows only a
fault that costs more than that.

## Rules audits

Every rules change is audited against this project, in the pull request that makes it, which
is why the `Rules` row above moves. Article VI.8 binds the prose: this record and the README
are written in Simplified Technical English. The project carries Nim, HTML, Markdown and a nimble
file. It holds no TypeScript and no node manifest, so the rules that govern those bind nothing
here.

The suites of the ring enumerate both rings exhaustively. The suites of the works sample from one
fixed seed. No check reads the real clock, and `measure` gives no verdict. So each check gives the
same verdict on the same code. What each audit found is in the log rather than restated here
(Article XI.2).

## Open questions

- **Which count would name `Called`?** The calls of a routine stay hidden on both targets. A count
  of the instructions of one routine would show them in C. `curator/tallier` plans such a command.
- **Which figure would name `Blurred`?** The graphics process paints, and no page can count there.
  The panel shows only that frames come later while the code stays as fast.
- **Can the share of the browser cover each frame?** It stands in a whole reading alone, which takes
  0.3 ms, so the panel reads one frame in seven. A mean of that share in tallier would close this.
- **Can tallier keep the times of one stage for as long as those of whole frames?** It keeps them
  for 480 frames, and those of whole frames for 2,048. So this page keeps the time of its code
  itself, for the second curve.

[list-v]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8041516054
[list-b]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8042086477
[flag]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8050186070
[list-r]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8043276721
