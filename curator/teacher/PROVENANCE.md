# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-09-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 656b240b303d893c |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from the brief of the Architect. It is domain-neutral, so that
the worked example of the project shape depends on no real domain. The laws of the ring are its
own, and one module replicates an authority (Contrast). There is no vendored source.

This project exists to be read and copied. It holds three parts, and none of them needs another
to be copied:

- **The ring** shows the compile-time mechanisms that the constitution asks for, each one once,
  in the smallest project shape that the audit accepts. It is `src/teacher.nim`, with its suite.
- **The works** show how a program with a page keeps a frame cheap, and what a profiler has to
  name where it does not. They stand in files of their own, and a project with no page leaves them
  out (Parts).

- **The contrast** shows how a module and its suite follow an authority. It is `src/contrast.nim`,
  with its suite.

The name is that of a person who shows others how, as each project under `curator/` takes one
(`curator/README.md`). A new project copies this one (#1565).

## Parts

**A project copies this one whole, and then deletes each part that it does not need.** `README.md`
names the files of each part, and the words that mark its lines in other files. Verified by
`test_parts.nim`, which reads those names. For each part, it does in a copy what `README.md` says,
and then holds six rules:

1. The compiler takes each program that is left, and each module that is left serves one of them.
2. Each word marks a line, so the list holds no useless one.
3. No line names a file that is gone.
4. No comment is cut in the middle of its sentence, and no routine loses its doc.
5. Each path of `nim.cfg` leads to a module, and the lock stands only where a package is required.
6. The list of system packages keeps the ones that every rest needs.

Eight errors were planted one at a time in that list and in the code, and the test names each one.
Three parts were left out by hand as `README.md` says, and the test passed in what was left.
Verified by hand, 2026-12-28.

- **So each use of a part in a shared file stands on a line of its own.** Therefore the import list
  of `app/terminal.nim` takes one module to a line.
- Rejected: a build flag for each part. The code of a part that is out would then stay in the copy,
  and a reader would learn it for nothing.
- Rejected: fences around the lines of a part, which add a comment for each use.
- **Cost:** the test compiles the rest, and runs none of it. A dead option passes, as `--form` where
  Refusals is out, and `README.md` says so.
- **Cost:** the test takes 39 to 54 s for six parts, on the machine of Figures. Verified by hand,
  2026-12-28.

## Representation

**Steps are a distinct range, and the ring size is a build-time define.**
`Step = distinct range[0..MODULUS-1]` makes an out-of-range literal a compile-time error.
It also lets plain `+` be poisoned in favour of `⊕`. `MODULUS` defaults to 4, and a static
check validates it in 2 .. 16 and names the value when it fails. Rejected: a plain `int`
with runtime checks, which would exercise none of the compile-time mechanisms that the
project exists to show. Cost: each ring size means one build, and the stubs cover four of them.

The code allows a ring of one step. There each ring law holds trivially, and only the poison
and render checks keep their meaning. The upper limit is a choice of scope. The suite walks
every triple of steps, so its cost grows as the cube of the ring size. A limit moves in the
static check and in the stub of that end (Tests). Verified by hand with Nim 2.4.4,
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
to the side, so that the faults run through every round of the lace. A fourth stub,
`test_works_page.nim`, takes the sheet and the points of the page.

**Each size of the build is tried at both of its ends** (Article IX.13), 32 to 1,024 cells and 1 to
100,000 points. `test_works_ends.nim` runs both programs of the terminal at each end, and the works
under each fault. It also holds that the build refuses the first value past each end.

- **The upper end of the sheet comes from the stack of 8 MB.** The fault `Copied` puts the whole
  grid of the lace there, with 2 bytes for each cell. At a side of 2,048 the program crashes before
  its first frame of the lace. The stack is the only limit: with no bound on it, that program runs
  at 2,048 cells. Verified by hand, 2026-12-28.
- **The upper end of the points is a choice.** No point stands on the stack, and the suite passed at
  200,000 points. At 100,000 the suite of both ends still runs in seconds.
- **A `Studio` never stands on the stack.** It takes 6.7 MB at the size of the page, so each program
  and each suite holds it in a global. A routine of the suite did not, and it crashed at 1,024
  cells.
- **The whole suite passed at the upper ends too.** It takes 79 s there, so no stub repeats it.
  Verified by hand on Nim 2.4.4, 2026-12-28.
- **The page took both ends by hand,** each picture under each fault, and gave each poster. No error
  came. Verified by hand in Chromium 153, 2026-12-28.
- **The terminal prints 64 columns, so its lower end is 64.** The stub `test_works_inspected.nim`
  draws at 32.
- Cost: on a sheet of 90 cells or fewer, the planted copy of the lace shows no sign. gcc then puts
  the copy of the grid in place, with no call that tallier could count. So no stub runs the suite
  there. Verified by hand, 2026-12-28: a side of 90 shows no copy, and one of 92 shows each.

One stub stands apart, `test_works_inspected.nim`. It runs a small program, `programs/frame.nim`,
under Inspect of tallier (Tallier). That program draws each work once, with the faults that its
build names. The sheet has 32 cells to the side there, since valgrind runs the program slowly.

The suite of the page is `browser/suite_page.nim`, which `tools/build.nim drive` runs. It holds that
the canvas shows what the library draws, for each picture, each fault and all of them at once. It
also holds the panel (Panel). It moves the clock of the page by hand, so no verdict depends on the
speed of a machine. Its reference is the library itself, so a law of a picture stands in
`suites_works.nim` alone.

**`tests/probes.nim` does once what a person waits on the teacher for, so `koch check-costs` holds
its cost** (`curator/overseer/PROVENANCE.md`, Costs of probes).

- It draws one frame of each work that draws, with the census open, and searches the texts for one
  query of three letters. The frame of the lace brings its next round.
- The run fails where a frame moves no picture or counts no levels. It also fails where the lace
  keeps its round, or where no text is found.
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
moved, a turn of the map, a cell coloured, a level compared or a zero written. It is also an item
listed or passed on, or an answer derived. A lean loop knows that count from its bounds, so it costs
nothing there. The Julia set adds one number for each cell.

Verified by `test_works.nim` and `test_works_javascript.nim`. They work out the exact count
themselves, for each fault, each two, all at once, and each round of the lace.

## Planted faults

**Each frame takes any set of planted faults, and `src/works/faults.nim` names each fault.** Each
one is a kind of fault that another project had, and that its profiler missed. The lists stand on
[what the frame profilers missed (#1698)](https://github.com/mraxilus/delegations/issues/1698).
Below, a letter and a number name a row of a list, and a letter alone names a report with no rows:

- V, [the list of pga_visualiser][list-v], and W, [its report on tallier][list-w];
- B, [the list of pga_benchmark][list-b], and C, [its report on tallier][list-c];
- R, [the list of ricysoho][list-r], and S, [the faults that it found later][list-s];
- K, [the report of knoller][list-k], and D, [the report of dance_ontology][list-d].

**What each fault stands for.** The last column gives the count of tallier that names it. Inspect is
its command that runs a program once more, and each other count comes from its import.

| Name | Fault | Rows | Named by |
| --- | --- | --- | --- |
| `Copied` | A whole copy | V1, 5, 6, 17, 22, 23, 25 to 27, W4, 5, B9, R1, 3, 9, 12, 14 | Copies |
| `Built` | Storage built for each item | V13, 21, 24, B10 | Allocations, or Inspect |
| `Grown` | A list that grows from empty | K | Copies |
| `Filled` | Storage filled, then written | B2, 3, 5, 6, C | Steps, or Inspect in the texts |
| `Called` | A light step that is not put inline | B7, C | Inspect, by calls |
| `Overrun` | A walk past what anybody needs | V3, W1 | Steps |
| `Repeated` | An answer derived again for each item | V2, 4, 15, 18 to 20, 28, B12, R4, D | Steps |
| `Unchanged` | Unchanged parts derived again | S1 to 3 | Steps |
| `Searched` | A whole list searched for each item | V14, R2, 13 | Steps |
| `Unread` | A result that nobody reads | V9, W3, D | A stage that no lean frame runs |
| `Clocked` | The clock read for each item | W2 | Runs of a stage |
| `Bursting` | Each event answered at once | V7 | Runs of a stage |
| `Hoarded` | Past states kept in memory | V31 | Bytes held, or copies |
| `LaidOut` | A size read after each write | V10, R8, D | Sizes read |
| `Rebuilt` | Elements of the page built again | V8, R11 | Elements made |
| `Blurred` | A blur that nobody sees | V12, 16, R5 | Nothing: the graphics process paints |
| `ReadBack` | The canvas read back | V29 | Runs of a stage |

**What has no place here:**

- V11 spreads a fill over many frames, so its picture differs, and a fault here never changes a
  picture. V30 has no known cause.
- The other rows of B are faults of a compiler, of a bench or of a build. So is the flag that K
  names, which slows each block. None of them stands in a frame.
- In R6, 7 and 10, the browser walks thousands of elements for one change. This page has few
  elements, and no page can read that walk.
- K also names a stage that only waits, and no stage of a frame here waits.
- A copy that crosses the stack ends the program ([its report][list-t]), so there is no picture.

The report D says that tallier missed a size which the focus of an element reads. Tallier counts
that size since then ([#1854](https://github.com/mraxilus/delegations/pull/1854)), and `LaidOut`
stands for the kind.

**The faults of one frame compound, as those of a real program do.** The Architect asked for that
([#1985D2](https://github.com/mraxilus/delegations/issues/1985#issuecomment-8135424031)). One walk
asks for each fault at each item. So a walk that goes too far takes each other fault along.

- **A copy shows it best.** Under `Copied`, the attractor copies each point that it walks, so
  `Overrun` adds the slots past its end. The lace copies its grid again for each row, and `Overrun`
  adds rows. The texts copy each text that the walk reads. In the Julia set, `Repeated` walks the
  mirrored cells too, so the copies double. Verified by `test_works.nim`, in bytes, and by
  `test_works_javascript.nim`, in copies.

- **Each loop has two versions**, the lean one and the one that asks for faults. So a frame with no
  fault runs no question. Rejected: one version for each set, which makes 128 of each loop.
- **Cost: a fault in the second version pays for the questions too.** In the terminal, a fault takes
  up to 1.8 times what it took in a loop of its own. Inside each turn of the Julia set, they took
  the page 26 ms with `Called`, which costs 5 ms without them. So the compiler makes one routine for
  each answer there, and no turn asks. Verified by hand, 2026-12-28.
- **Two faults never hide each other.** The steps of each two reach their sum at least, and the
  steps of all pass the sum of each one. Verified by `test_works.nim`, in counts and never in times.
- **`Clocked` splits a stage into one for each row of a picture, or for each text.** It adds reads
  of the clock alone, and no copy of its own.

**A fault changes what a frame costs, and never what it draws.** So a reader compares two costs of
one picture. Verified by `test_works.nim` and `test_works_javascript.nim`, for each fault of a work
and for nine stacks of them. The suite of the page holds it for the faults of a browser too.

**A test fails where tallier does not name a fault.** A fault counts as named where a count passes
that of the lean frame, and never where time alone does. A count is the same on each machine, and a
time is not.

- `test_works.nim`, `test_works_blocks.nim` and `test_works_javascript.nim` hold it for each fault
  of a work that the import names. They hold it alone, and in a stack of all: with that one fault
  left out, its count falls. `test_works_inspected.nim` holds it for the others.
- The suite of the page holds it for each fault, in the words that a person reads there. The faults
  of a browser stand in that suite alone.
- No fault copies but `Copied`, `Grown` and `Hoarded`, in the terminal and on the page. So a copy
  that nobody planted fails.

**The import of tallier misses four faults, and Inspect names each of them:**

- `Built`, in the terminal program that ships: Nim takes that memory where no import can see it.
  Inspect counts the calls into the allocator of Nim. The build that counts blocks names the fault
  too (Tallier).
- `Called`, in each work: Inspect counts the calls of each routine, in C and in the script.
- `Filled` in the texts: C writes those zeros inline, with no call and no loop to count. Inspect
  counts the bytes that each routine writes.
- `Copied` in the Julia set, in C: gcc hands the start of a cell over in registers, so no copy is
  left. Inspect counts the calls of the routine that gives it. The page counts the copy.

Verified by `test_works_inspected.nim`, which works out what each fault takes over all its items. A
block shows as two calls into the allocator, and a light step as one call. The zeros show as at
least their own bytes. It also counts the calls of `Repeated`, and those of `Searched` in a picture.
Their steps would stay where their work went, since no loop of their own counts them. The cost is
that neither the panel nor the terminal report shows `Called`. So a person runs Inspect by hand
(`README.md`).

**No count names `Blurred`.** It stands on the page alone. The graphics process does that work, and
no page can count there. The panel shows it as frames that get later while the code stays as fast.

**The cost of `Searched` in the texts grows faster than the texts.** One text in 100 is chosen, and
the fault walks the chosen ones for each text. So twice the texts take nearly four times the steps,
and twice the steps under each other fault. A pair of sizes then shows a fault that one size can
hide. Verified by `test_works.nim`, at 2,000 and 4,000 texts.

**A compiler can remove a fault in silence,** so these shapes stay:

- gcc derives a repeated answer once, where it sees the same question. So `toDrift` and `pixelAgain`
  stay out of line.
- The compiler of a browser moves a repeated call out of its loop, and no pragma of Nim stops it. So
  `Repeated` in the Julia set counts the turns of each mirror cell again, from its own place.
- That compiler also drops a small list of numbers that nobody keeps. So `pairs.nim` builds a typed
  array on the page, as a routine that returns a multivector does.
- The page copies an object or a tuple that a constructor returns. It copies none where a routine
  writes the fields of its result. So `initComplex` returns a constructor, for `Copied`. Each
  routine that the lean frame runs writes the fields.
- In Nim, an expression that picks one of two texts copies the one that it picks. So `walkFaulted`
  tests the text of each list in a branch of its own.

Steps come from the code of the work. So they name a loop that does more, and not a fault that the
compiler removed.

## Page

**The page is one file, and loads nothing else.** `tools/page.nim` fills `pages/works.html` with
the script, the words and the font faces. It ships each font face whole, so the file holds about
3.8 MB, and nearly all of that is font faces.

**Each act changes state alone, and the next frame draws it.** A page that is paused draws once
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

## Picks and undo

**What a person picked is one value, and each change to it passes one door.** `app/picks.nim` holds
the picture, the faults and the turn of each picture behind private fields. An act, an undo and a
redo all go through its `put`. A later load of a file can take the same way.

**The figures of the panel are keyed on a revision, which only rises.** Each other picture or fault
takes a new one, and a restore does too. So no two states that the page showed share one (Article
II.6). No figure of an old state then comes back as if it were new. A turn of the colours keeps the
revision, since a frame costs the same in each colour. Verified by `test_picks.nim`.

**Undo keeps whole picks, and no differences.** One step takes 5 numbers. The ring holds 64 steps,
and its oldest one goes first. Verified by `test_timeline.nim`, against a plain list of all steps.

- **An act at the slider is one step**, whatever it takes: a drag, or a key that a person holds. The
  page takes the step as the act ends. An undo in the middle of a drag takes the drag back alone.
- **Each press of an arrow key is a step,** so 64 of them push the oldest pick out of the ring.
- **Pause, the scale of the curve and the open census are no picks**, so undo leaves them.
- **The keys are Ctrl+Z, Ctrl+Shift+Z and Ctrl+Y**, and Command stands for Ctrl on a Mac.
- **A button with no step to go to keeps its place and its focus.** It says so by `aria-disabled`.
  Rejected: `disabled`, since Chromium then moves the focus to `body` one frame later. Verified by
  hand, 2026-12-28.
- **The page reads one pick at a time.** On a script, a routine that returns `lent` of an object
  builds a default value at each call ([the finding][lent]). The panel showed it as a new array.

Verified by the suite of the page, over 40 random picks. It holds the state after each undo and
each redo, the colours on the canvas, the figures, the keys and the focus. It undoes in the middle
of a drag, and after a key that goes on 70 times. Thirteen errors were planted one at a time, and
each one fails a suite. Verified by hand, 2026-12-28.

## Poster

**The page saves the picture as a large file, and plays on while it draws that file.** A poster has
2,048 pixels to a side, which is four times the side of the sheet. It takes longer than a frame may.
So the page gives the work to a `Worker` of the browser, and the terminal program shares it between
the cores. `src/works/posters.nim` holds the poster for both.

- **The work splits into parts that share nothing, and the sum of their counts is the poster.** Each
  count is a whole number, so the sum is the same for each count of parts. Verified by
  `test_posters.nim`, for 2, 3, 7 and 300 parts, in C and as a script.
- **The `Worker` runs the script of the page itself**, from the text that the page holds. So both
  sides are one program, and the page still loads no second file. The `Worker` ends with its poster.
- **The page has one `Worker` and not one for each core.** More of them would end sooner. But each
  one would hold the counts of a whole poster, and the page plays on in any case.
- **The poster of the attractor shows one moment**, and the frame shows about eight at once. So its
  lines are finer. Such a line gathers its light in fewer cells, and they reach the last level. The
  mean level is 3.7, against 4.7 of a frame that stands still. Verified by hand, once, 2026-12-28.

**The file reaches a person by one of two routes.** A page that stands alone in a browser clicks a
link with `download`. The frame of claude.ai refuses such a link, and offers `downloads` of its
host instead. The page asks for that as it opens. Where the host refuses it, the page shows no
button, since the button could give nothing. It refuses it for each page that does not declare the
capability `downloads` (`README.md`, Published pages), and for a visitor from outside.

- **The line under the acts says where the save stands.** The page draws, the host waits for a yes,
  or the browser has the file. The line also says that the browser cannot save it. A person who
  declines reads the first line again.
- **The button takes one save at a time,** until the person answered the host.
- **Cost:** the link gives no sign of a download that failed. So the line says that the browser has
  the file, and no more.
- **Unverified:** the real host. The suite stands in for it, by the text of its contract, read on
  2026-12-28.

**The terminal program writes PPM**, which is a head and three bytes for each pixel. PNG needs a
codec, and this project takes no dependency for one. The cost is a file of 12.6 MB, where the PNG
of the page takes 0.1 to 3.1 MB. The pool of threads is that of `curator/knoller`.

**The page kept its beat while the poster was drawn.** The time is from the press to the file, over
three presses for each picture. The frames came 16.7 ms apart as before. One frame of the nine
presses came late, after 33.4 ms. Verified by hand in Chromium 153, 2026-12-28.

| Picture | Page | Program, 4 cores | Program, 1 core |
| --- | ---: | ---: | ---: |
| Attractor | 1,414 to 1,601 ms | 245 to 361 ms | 684 to 761 ms |
| Julia set | 407 to 474 ms | 163 to 196 ms | 243 to 274 ms |
| Lace | 504 to 559 ms | 130 to 160 ms | 144 to 186 ms |

The two right columns are the lowest and the highest of nine runs of the whole program. That holds
the first picture and the file too, which one core does in each case.

Verified by `test_posters.nim`, `test_poster_terminal.nim` and the suite of the page in its four
modes `poster…`. That suite plants a browser that refuses the `Worker`, a script that throws, and an
encoder that fails. It also plants a host that waits, throws or refuses. Twenty-nine errors were
planted one at a time in the code, and each one fails a suite. Verified by hand, 2026-12-28.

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

## Contrast

**One module replicates an authority, so that a project can see how a suite cites one.** It is the
contrast ratio of WCAG 2.2, the W3C Recommendation of 12 December 2024. Its glossary defines the
ratio and the relative luminance under it. The success criteria 1.4.3, 1.4.6 and 1.4.11 say which
ratio is enough. Each cited sentence was read at <https://www.w3.org/TR/WCAG22/>, 2026-12-28.

- **Why this authority:** a web page of any project needs it, it is free to read, and it takes a
  page of code. Rejected: a formula of one domain, which a reader would have to learn first.
- **The suite writes each formula again,** in the words of the authority. It reads each of the 256
  levels of each light, and 2,000 random pairs of colours.
- **It holds a claim of the authority too.** Note 2 of the relative luminance says that the bound of
  0.04045 changed from 0.03928 with no practical effect. No level of eight bits lies between both.

**The page is held to it as Chromium shows it.** The suite of the page reads the computed colour of
each shown text, and of the ground behind it. It does so for each picture, while the page plays and
while it stands still. Each text meets 7:1, the level AAA of 1.4.6.

**Each figure and each fill of a control meets 3:1**, as 1.4.11 asks. Figures are the curves, the
swatches that name them, the pieces of the bars and the dots of the list. Controls are the check
boxes of the faults, and the slider. Nothing around them may be faint, by opacity or by a filter.

- **Two things are not held to 3:1**, since text says what each one is. The piece `Wait` and its dot
  are rings in the colour of a line. The border of a control has that colour too.
- **Four things are not read.** They are a colour that shows only under a pointer, the ring of the
  focus, and the lines of the marks. The fourth is the look of a button while a person presses it.
  The button of the scale is the exception, and the suite reads it both ways.

Verified by `test_contrast.nim`, in C and as a script, and by the suite of the page. Eighteen errors
of colour were planted one at a time in the page, and each one fails that suite. Verified by hand,
2026-12-28.

## Options

**One table names each option of the terminal program,** in `app/options.nim`. The usage, the
reading and each refusal come from it, so they never disagree. A new option is one row of that
table, with its values.

**A wrong argument prints as a finding, through `curator/crier`.** The finding marks the wrong part
of the command line. It gives the right values, and says what to write. The program prints a finding
for each wrong argument at once, runs nothing, and exits with 2. A terminal gets a block, and a pipe
gets one line for each finding. `--form` forces either one (STYLE.md §3).

- **The location reads `<command line>:1:<column>`**, since a command line is no file.
- **Each argument is read alone.** After a bare `:`, `std/parseopt` takes the next argument as the
  value, and nobody could then tell which of both was wrong.
- **A wrong value changes nothing.** So a refused `--picture:yes` leaves a `--picture` before it as
  it was.
- **A finding names the argument that the person most likely meant.** It takes a name that the
  letters open, as `-h` for `--help`. Else it takes the nearest name, where at most two letters
  differ, and at most half of them. Of two names that are equally near, it takes the first. A value
  that fits the option stays, so `--wrok:lace` leads to `--work:lace`.
- **The last line names each refused argument in one sentence.** So a project that leaves the
  findings out still says what was wrong.
- Rejected: the usage alone, which leaves the person to find the wrong argument.
- The page needs no findings, since each of its controls offers right values alone.

Verified by `test_options.nim` and `test_refusals.nim`, over 2,000 random command lines each. The
last test of `test_refusals.nim` runs the terminal program itself. One line for each reason stands
there in full, so no part of a finding can change unseen. Eleven errors were planted one at a time,
and each one fails a suite. Verified by hand, 2026-12-28.

## Tallier

**Each dependency is a project of this repository:** `curator/tallier`, `curator/crier` for the
findings (Options), and `curator/knoller` for its pool of threads (Poster). Atlas restores one clone
from `atlas.lock`, and that clone holds all three. So `atlas.config` names the folder of tallier,
and `nim.cfg` names each one. The licence is that of this repository.

- **Cost:** the start hook of koch counts the later commits of tallier alone. A change to crier or
  knoller shows to nobody, until the pin moves.
- Rejected: a clone for each package. It takes 115 MB more, and two commits of one repository can
  disagree.

The page, the terminal program and the suites import tallier, and nothing under `src/` does. So a
project that copies the ring or the works needs no package.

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

**Inspect counts what the import cannot see, and it is no part of the program.** The import stands
in the program that a person runs. Inspect builds a small program, runs it once under valgrind, and
counts the calls, the instructions and the bytes of each routine. For the page, it runs the script
in Node, and counts how often each line ran. The test reads the calls of a script alone.

- **The test compares two runs from one compiler,** so nobody commits a count that a new gcc moves.
- **One program holds all works,** since each routine names its module. The test reads the one
  routine of each work that runs the faults, and that holds what it calls.
- **Cost:** one run takes 6 to 8 s in C, and 0.5 s as a script, on the machine of Figures. So the
  stub inspects seven sets of faults in 62 s. One work alone took 34 to 55 s at the sizes of
  `test_works.nim`, so the program draws small works. Verified by hand, 2026-12-28.
- **Cost:** it needs Linux on x86-64, with valgrind, binutils, `setpriv` and Node.

The counts of both builds are verified by `test_works.nim` and `test_works_blocks.nim`. The line
under the report of the program that ships is verified by `test_refusals.nim`. The refusal of the
flag is verified by hand, 2026-12-25.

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

**A frame without a fault stays under 8.3 ms**, which is a frame at 120 Hz. The figures come from
one machine: 4 processors of a cloud container, with Node 22.23 and Nim 2.4.4, 2026-12-28. Each
cell gives the lowest and the highest median of three runs, as the panel and the report show them.

**Code of one frame in Chromium 153, in milliseconds.** `tools/build.nim measure` takes it, over
about 30 frames of a window of 1280 by 900.

| Fault | Attractor | Julia set | Lace |
| --- | ---: | ---: | ---: |
| None | 4.1 to 4.2 | 4.0 to 4.1 | 0.4 |
| `Copied` | 22.9 to 23.4 | 13.6 to 14.6 | 0.6 to 0.7 |
| `Built` | 5.1 | 8.9 to 9.1 | 1.3 to 1.4 |
| `Grown` | 5.9 to 6.2 | 17.1 to 17.9 | 12.1 to 12.5 |
| `Filled` | 4.5 | 4.7 to 4.9 | 0.5 to 0.6 |
| `Called` | 4.1 to 4.3 | 5.1 | 0.5 to 0.6 |
| `Overrun` | 7.1 to 10.5 | 33.8 to 34.0 | 0.5 to 0.6 |
| `Repeated` | 4.8 to 8.9 | 6.6 | 15.4 to 15.8 |
| `Unchanged` | 4.0 to 7.5 | 2.9 to 3.0 | 0.6 to 0.7 |
| `Searched` | 5.7 to 9.5 | 5.1 to 5.2 | 0.8 to 0.9 |
| `Unread` | 4.5 to 6.4 | 3.4 to 3.6 | 1.0 |
| `Clocked` | 4.2 to 4.5 | 3.3 to 3.4 | 0.6 to 0.8 |
| `LaidOut` | 6.2 to 6.3 | 5.6 to 5.9 | 2.4 to 2.5 |
| `ReadBack` | 4.4 to 4.6 | 4.1 to 4.3 | 0.9 to 1.1 |
| All 17 | 53.2 to 55.1 | 324.7 to 328.7 | 243.4 to 258.5 |

One run visits every fault on one page, so the compiler has seen other faults before. A person who
opens the page and picks one fault can read another cost. Verified by hand on fresh pages,
2026-12-24: the Julia set took 4.6 ms with no fault, 8 ms with `Repeated` and 10 ms with `Built`.

`Rebuilt`, `Blurred` and `Hoarded` move that time by less than the spread, or by at most 0.2 ms in
the lace. The cost of three faults stands elsewhere:

- `Blurred` takes the graphics process from 2.8 to 16.3 ms in a frame, on a software GPU. Verified
  by hand with a trace of Chromium, once, 2026-12-24.
- `Hoarded` takes the live memory of the attractor from 31.3 to 118.8 MB in 242 frames, where the
  lean page stays at 11.2 MB. Verified by hand with `performance.memory`, once, 2026-12-24.
- `Bursting` takes its time in each event. That is 0.4 ms in the attractor, 3.1 ms in the Julia
  set, and 0.3 ms in the lace. With every fault, an event takes 2.4, 168 and 122 ms at most.

**The panel takes 1.7 ms each time that it draws**, twice in a second. It reads its figures from
tallier in 0.9 ms, and shows them in 0.8 ms. Each is the middle of three runs, and each run gives
the median of 16 drawings, at the attractor. Verified by hand with a clock around both routines,
2026-12-25.

**Round of the terminal program, in milliseconds.** `binaries/works --fault:each --rounds:64` takes
it, with `--fault:all` for the last row. Each round takes six acts. Tallier times and counts in each
round. The count costs most in `Copied` of the texts: 1.44 ms against 1.29 without it, as the lowest
of 24 runs, 2026-12-25.

| Fault | Attractor | Julia set | Lace | Texts |
| --- | ---: | ---: | ---: | ---: |
| None | 1.25 to 1.42 | 2.67 to 3.41 | 0.04 to 0.05 | 0.47 to 0.60 |
| `Copied` | 1.71 to 1.93 | 2.90 to 3.58 | 0.09 to 0.11 | 1.54 to 1.91 |
| `Built` | 1.53 to 1.73 | 3.68 to 4.70 | 0.23 to 0.29 | 1.31 to 1.64 |
| `Grown` | 1.34 to 1.54 | 2.71 to 3.37 | 0.64 to 0.74 | 0.88 to 1.11 |
| `Filled` | 1.65 to 1.99 | 3.52 to 4.46 | 0.12 to 0.15 | 1.17 to 1.49 |
| `Overrun` | 2.98 to 3.76 | 24.47 to 31.17 | 0.07 to 0.09 | 2.57 to 3.16 |
| `Repeated` | 1.45 to 1.76 | 3.90 to 4.97 | 3.56 to 4.14 | 1.18 to 1.48 |
| `Unchanged` | 1.05 to 1.29 | 1.82 to 2.31 | 0.09 to 0.12 | 0.49 to 0.59 |
| `Searched` | 1.65 to 2.00 | 2.93 to 3.74 | 0.19 to 0.24 | 2.53 to 3.17 |
| `Unread` | 1.50 to 1.84 | 2.34 to 2.97 | 0.46 to 0.57 | 1.01 to 1.29 |
| `Clocked` | 1.10 to 1.38 | 2.33 to 2.95 | 0.09 to 0.11 | 3.33 to 4.13 |
| `Bursting` | 1.55 to 1.89 | 18.24 to 23.19 | 0.34 to 0.40 | 2.60 to 2.92 |
| All 13 | 21.19 to 22.85 | 421.70 to 531.62 | 92.92 to 105.86 | 103.63 to 125.75 |

One row moves by up to twice between runs of the same code. So a pair of single runs shows only a
fault that costs more than that.

**Stacks made no lean frame slower.** The build before them and this one ran in turn, three times
each, 2026-12-28. The probes count 0.5% more instructions at most. Each cell gives the lowest and
the highest of the three medians, in milliseconds:

| Lean frame | Attractor | Julia set | Lace | Texts |
| --- | ---: | ---: | ---: | ---: |
| Page, before | 4.1 to 4.3 | 4.1 | 0.4 | |
| Page, after | 4.1 to 4.2 | 4.0 to 4.1 | 0.4 | |
| Terminal, before | 1.41 to 1.47 | 3.06 to 3.46 | 0.041 to 0.046 | 0.47 to 0.54 |
| Terminal, after | 1.25 to 1.42 | 2.67 to 3.41 | 0.042 to 0.052 | 0.47 to 0.60 |

## Rules audits

Every rules change is audited against this project, in the pull request that makes it, which
is why the `Rules` row above moves. Article VI.8 binds the prose: this record and the README
are written in Simplified Technical English. The project carries Nim, HTML, Markdown and a nimble
file. It holds no TypeScript and no node manifest, so the rules that govern those bind nothing
here.

The suites of the ring enumerate each of its four sizes exhaustively. The suites of the works sample
from one fixed seed. No check reads the real clock, and `measure` gives no verdict. So each check
gives the same verdict on the same code. What each audit found is in the log rather than restated
here (Article XI.2).

## Open questions

- **Which count would name `Called` in the panel and in the report?** Inspect names it in a run of
  its own. No import counts the calls of a routine while a person watches.
- **Which figure would name `Blurred`?** The graphics process paints, and no page can count there.
  The panel shows only that frames come later while the code stays as fast.
- **Can the share of the browser cover each frame?** It stands in a whole reading alone, which takes
  0.3 ms, so the panel reads one frame in seven. A mean of that share in tallier would close this.
- **Can tallier keep the times of one stage for as long as those of whole frames?** It keeps them
  for 480 frames, and those of whole frames for 2,048. So this page keeps the time of its code
  itself, for the second curve.

[list-v]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8041516054
[list-b]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8042086477
[lent]: https://github.com/mraxilus/delegations/issues/1998
[list-w]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8064407645
[list-c]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8062372235
[list-k]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8050088682
[list-d]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8075515922
[list-s]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8137588404
[list-t]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8137426574
[flag]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8050186070
[list-r]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8043276721
