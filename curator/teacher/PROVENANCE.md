# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-09-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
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

- **So each use of a part in a shared file opens a line of its own.** Therefore the import list
  of `app/terminal.nim` takes one module to a line.
- **Each line that stands deeper goes with its line,** and so does the bracket that closes them. So
  one word takes out a whole branch of a `case`, or a whole cell of the table of words.
- Rejected: a build flag for each part. The code of a part that is out would then stay in the copy,
  and a reader would learn it for nothing.
- Rejected: fences around the lines of a part, which add a comment for each use.
- **Cost:** the test compiles the rest, and runs none of it. A dead option passes, as `--form` where
  Refusals is out, and `README.md` says so.
- **Cost:** the test takes 168 s for twelve parts, once, on the machine of Figures. Verified by
  hand, 2027-01-01.
- **One part can need another one.** Settings goes with Lines, and a page with two languages needs
  Settings to keep the choice. `README.md` says so in the part.

## Features left out

**The teacher shows each shared feature that #1985 names, but for those below.** Each one has a
reason, and a place where a new project can read it.

- **A sidebar that opens for what somebody chose.** Only the pages of `contributor/bangu` share one,
  and its look can differ between projects (#1985D5). Read `src/ricysoho/sidebar.nim` of
  `contributor/bangu/ricysoho`, and `STYLE_SIDE` in its `style.nim`.
  - It comes here once a page of another domain needs one. Two real cases then show what a shared
    project has to hold. `contributor/sincopa/dance_ontology` is no such case yet, since the panel
    of its rig viewer stands at all times.
  - Rejected: a shared project now, for the whole sidebar or for its behaviour alone. Each page that
    takes it has rules of its own on top, and no routine of it serves all of them. Read by hand at
    the heads of #2271, #2280 and #2302, 2027-01-01. Against this, all three take its look whole.
  - **Cost:** each page that takes it until then adds two places and one pin to a later move. A new
    project that wants a sidebar reads code whose comments are in Lojban.
- **A light theme beside the dark one.** Each picture is a lit figure on dark ground, and a light
  page puts glare beside it. Read `pages/shell.html` of `contributor/ronri/pga_benchmark`.
- **TypeScript beside Nim.** Article II.9 allows it only where Nim cannot reach, or where the
  crossing loses what TypeScript gives free. Nothing here needs either one. Read
  `contributor/ronri/pga_visualiser`.
- **A message with a schema.** The settings and the kept views show one stored format already, NIF.
  Read `STYLE.md` §4, and `app/exchanges.proto` of `contributor/bangu/rictadni`.
- **Arenas.** The search of texts keeps `seq`, as `STYLE.md` §4 lets a tool that a shell runs once.
  Read `EXAMPLES.md`, and `src/desktop/arena.nim` of `contributor/ronri/pga_visualiser`.
  - **Cost:** the page keeps each text that a person can bring back in a list that grows, against
    Article IV.6. One press adds one entry, and no frame does. Rejected: a bound, which drops the
    oldest text of a person.
- **Generated code and a façade.** Nothing here derives a family of routines, and the ring is one
  module, so neither gate holds. Read `src/pga_benchmark/dense.nim` of
  `contributor/ronri/pga_benchmark` for generated code, and Article I.6 for a façade.
- **The subcommand `head`,** which compares a pin with an outside source that moves. The one
  authority here is an edition with a date (Contrast). Read `CONTRIBUTOR.md`, Tests are paramount,
  and `tools/lists.nim` of `contributor/bangu/rictadni`.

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

- **The clock moves by 10⁻⁶ ms once code read it 64 times in a row**, and no frame of the page holds
  that. Tallier reads a clock until it moves, up to 200,000 times at each pick, and a stopped clock
  never does. Those reads took 14 of the 68 s of the mode `laws`, and 9 of the 25 s of each mode
  `words`. Measured by the profiler of Chromium 153, 2026-12-31.

The suite of the window is `window/suite_window.nim`, which the same subcommand runs on a screen of
its own (Window). It moves the time of the picture by hand too. Its keys and its wheel go through
the queue of the system, and one test presses a key of the board through X11.

**The drive asks Chromium for the true width of each glyph,** by `--font-render-hinting=none`. The
headless browser of the store else rounds each one to whole pixels. A line then breaks in the drive
and not for a viewer, or the other way round. The suite fails where each width that it reads is a
whole number ([the widths (#2139)](https://github.com/mraxilus/delegations/issues/2139)).

**`tests/probes.nim` does once what a person waits on the teacher for, so `koch check-costs` holds
its cost** (`curator/overseer/PROVENANCE.md`, Costs of probes).

- It draws one frame of each work that draws, with the census open, and searches the texts for one
  query of three letters. The frame of the lace brings its next round.
- It also does three acts on text: a typed line, a change of the settings, and a file of twenty
  views.
- Its head names each other imported routine, with the reason why nobody waits for it (#2321).
- The run fails where a frame moves no picture or counts no levels. It also fails where the lace
  keeps its round, where no text is found, or where an act on text leaves no trace.
- `tests/probes.nim.cfg` gives a sheet of 64 cells to a side and 500 points. Guard reads about one
  million instructions in a second, and a frame of the page takes far more.
- Cost: a cost that only the sheet of the page shows stays unseen, since that sheet is 512 to a
  side. The guard of the page counts that one (Guard of the page).
- Cost: a frame of the window has no count, since it needs a screen. Its title says what it takes.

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
least their own bytes.

It also counts the calls of `Repeated`, and those of `Searched` in a picture. Their steps would stay
where their work went, since no loop of their own counts them. The cost is that neither the panel
nor the terminal report shows `Called`. So a person runs Inspect by hand (`README.md`). On the page,
the guard names it (Guard of the page).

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
5.0 MB, and 3.6 MB of that is font faces.

**Each act changes state alone, and the next frame draws it.** A page that is paused draws once
for each act, and then asks for no frame. The page opens paused where the person asked the system
for less motion. It then says that the cost comes once the picture plays. Verified by the suite of
the page.

**The script has no checks of bounds, ranges and overflow.** Those checks take more than half of a
frame. The suites run the same code with them on. The cost is that a wrong index on the page reads
`undefined`, and nothing stops there. Rejected: `-d:danger`, which drops the assertions too.

**One table holds each shown word** (Article XIII): `app/shown.nim`, in English and in Lojban. The
drive also builds the page in a false language, which puts each message between two marks and makes
it longer. A word with no marks, or one that leaves its box, fails the drive. Answers to a line and
problems of the settings text come from the table of tailor, and `app/shown.nim` dresses them.

- **`contributor/common/glazier` makes the longer words**, and finds each word that a source writes
  itself. `test_shown.nim` runs that second check over each source of the page. The page that ships
  holds neither one.
- **A long word breaks in its box**, wherever it stands (`overflow-wrap`). A label then comes at
  three times its length with no blank in it, as German compounds do. Before, such a word pushed the
  page wide on a phone. Verified by the drive at 360 and 1180 pixels, 2026-12-31.
- **Cost:** `make` takes the class and the text of an element, and the check knows one of them at a
  time. So a lone word in `make` passes the check of the sources, and the false language finds it.

**The title alone gives the path of the page,** as `Delegations › Curator › Teacher`. A person uses
this page as a program, so no line of links stands above its name (`GUIDE.md`, How to build home
pages). A page to read shows that line.

- **The build asks `koch name-pages` for the title,** which the tables of pages give. So nobody
  types it here. The suite holds it, and holds that no path stands on the page.
- The heading stands beside the choice of languages where both find room, and under it where they do
  not. That is so on a phone, and in Lojban from 1180 pixels on, where the page has two columns.
  Cost: a change of language then moves the page by one row.

**The card of this project shows a screenshot, `shot.png`,** which stands beside the page on
claude.ai and in no commit (#2008).

- Rejected: a subcommand that takes it by Chromium alone. `--screenshot` takes the first frame,
  before any time stands in the panel. With `--virtual-time-budget`, no time stands there either.
  Verified by hand on Chromium 153, 2026-12-31.
- Cost: a delegate takes it by hand, and nothing says that it lags the page.

**Build and drive.** `tools/build.nim` names each subcommand and each system package. `drive` takes
Chromium 153.0.8010.12 from the store of the repository, or the one that `TEACHER_CHROMIUM` names.

**The drive runs as many pages at once as the machine has cores** (#2245). Each page has a Chromium,
a server and a profile of its own, and one thread of Nim answers them all.

- **The longest modes start first**, so no core waits for a long one at the end. The mode `names`
  stands apart from `laws` for that reason too.
- **The log keeps the order of the table**, and the lines of one mode together. Cost: a mode that
  ended waits there for each mode before it.
- **The costs of the page run alone after them**, and so does `measure`, which reads the real clock.
- **What it gives:** 88 to 111 s over ten runs in a row, in place of 286 s, on 4 cores. All ten gave
  the same log. Verified by hand, 2027-01-01.
- **Cost:** each page with its suite stands in memory from the start, which takes 112 MB.

`tools/page.nim`, `tools/drive.nim`, `tools/drive/collector.nim` and `tests/browser/report.nim`
are copies of files of `contributor/bangu/rictadni`, and each header names its original. A curator
project imports no contributor project outside the domain `common` (`GUIDE.md`, How to add a
dependency), and each project drives its own pages. The originals do not name these copies.

**The page shows its picture by this command:** `nim r tools/build.nim page` in this folder, and
then a browser that opens `build/page/works.html`.

## Languages

**The page speaks English and Lojban, and one press changes each word of it at once.** The Architect
chose Lojban (#1985D1), since the other pages with a second language here have it.
`app/languages.nim` holds the control and the choice, and `app/wording.nim` puts the words on the
page.

- **The page opens in the language that the person chose before,** which stands in the text of
  settings (Settings). Else it takes the first one that the browser asks for and the table holds,
  and else English. The first subtag alone counts, so `en-GB` gets `en`.
- **Each element names its message,** in `data-word`, or in `data-label` for a name that a person
  hears. So one walk finds them all, those that a fault built again too. Rejected: a list of
  elements beside the table, since a new element can miss it.
- **A sentence that holds a value names no message,** so its module writes it again. The page calls
  one routine for all of them, at its opening and after each press.
- **The language is no pick,** so undo leaves it, and each figure stays.
- **The title stays English,** since it gives the names of pages.

**Lojban has no plural, so a count stands as `Topic: number`.** Such a line fits each number. Both
languages write the same digits, with a point and with commas in groups. So this page shows no
language with a decimal comma, and a project that needs one adds its own branch.

**A model wrote the Lojban, and no skilled reader has checked it** (Article XIII.10).

- **The grammar is checked at each change.** `test_lojban.nim` runs the parser of
  `contributor/bangu/ricysoho` over each text, and over each sentence that holds a value. A suite
  may import that parser, and a program may not
  ([the ruling (#2153)](https://github.com/mraxilus/delegations/issues/2153)). Cost: a sentence with
  a value stands in the suite by hand, so a new one needs its line.
- **A bare number after a name is no grammar,** as in `se catlu 2`. So a row and a line take an
  ordinal, as `2moi se catlu`. The parser found both.
- **The meaning is unverified.** Eight compounds stand in no list that this repository holds:
  `gusygau`, `jongau`, `nilbra`, `samtci`, `skagau`, `snorai`, `tolkli` and `zmarai`. Two of them,
  `jongau` and `samtci`, stand in the pages of the Lojban projects too.
- **The title of the page stays English too,** and says so by its own `lang`. The build fills the
  line for a search once, so only its English cell ever shows.
- **Cost:** a press on a language writes each status line again. So a screen reader can speak each
  one, that of a file saved earlier among them.
- **Cost:** a label can be longer than its English one. So the page gives the names of the bars more
  room, and the drive runs each window once for each language.
- **The build refuses a page with a mark that took no words.** The script writes each word again as
  the page opens, so no suite would see that the file itself lacks them.

Verified by the suite of the page, in its mode `languages`. It makes six visits, each with another
browser: one that asks for Lojban, one with a choice kept, and one whose storage lies or refuses. At
each visit it reads every text of the page before a press and after it. The mode `words` holds each
box, each contrast and each name in both languages, over five windows. `test_shown.nim` holds each
sentence with a value, and the modes of the poster hold its line in both languages.

Thirty-seven errors were planted one at a time in the code, in the table, in the styles and in the
build. Each one fails a suite or the build. Verified by hand, 2026-12-31.

## Settings

**One text in NIF holds the settings and the keys of the page, and it is their source.** The page
opens from it, and writes each change of a person back into it. The Architect asked for that on
[settings and ways of input (#1935)](https://github.com/mraxilus/delegations/issues/1935).
`app/settings.nim` holds the table, and `contributor/common/tailor` derives the rest from it: the
reader, the writer, and the words that a line takes (Lines).

- **A change rewrites one value where it stands.** So the comments and the spaces of a person stay.
- **A line that nobody can read loses itself alone.** The page keeps the value before it, and names
  the line under the text. It opens the text by itself where the last visit left such a line.
- **A line that counts for nothing is named too.** It is a word in no brackets, a setting that
  stands twice, or what stands outside the list. A comment over several lines that hides a list is
  one too. Tailor does so since 0.6.0. The terminal program and the window stop at such a line, as
  at each other one that is wrong. Cost: a file that they took before can stop them now.
- **Each fault is a switch of its own, by the name that the terminal program takes.** So the file
  says in words what a frame does. The first file leaves them out, and starts with the keys.
- **The browser gives the first language and the first motion.** So the file leaves both out, until
  the person chooses one. A person who deletes such a line gets the wish of the browser again.
- **The table takes its words from the table of shown words,** so no name stands twice.
- **The file holds the turn of one picture alone,** that of the picked one. A key or a line that
  picks another picture leaves the turn of that one, as its control does. Cost: a new visit forgets
  the turns of the other two.
- **Typing in the text is one step of undo,** which comes as the person leaves the field.
- **Settings stand in three forms** (Article II.3): the text, the values of tailor, and the picks
  that a frame reads. `app/settings.nim` holds each conversion.

**No act of the page loses a text that a person wrote.** It can hold comments and keys of their own,
which no undo of picks brings back.

- **One button brings the text back** after *Start over* or *Open a file*, and each next press
  brings an older one. The text that stood there goes to the far end. So the presses go round and
  lose none. Rejected: a text in each step of undo, since an undo of a picture would then change the
  language too. Cost: the page keeps each such text, until the visit ends.
- **A file without a list of the page takes no place.** So a picture that somebody opens by mistake
  changes nothing, and the page says why.
- **Two tabs share one text.** Each one takes the comments and the keys that the other one wrote,
  and puts its own values into them. So the last act gives each value, and each tab keeps its
  picture. Rejected: a tab that follows each value of the other one, since a person could no longer
  compare two pictures. Verified by hand in two tabs of Chromium, 2026-12-31.

**The keys stand in the same text, as `(key "P" (motion flip))`.** So a person moves a key, or takes
it away. Criterion 2.1.4 of WCAG 2.2 asks for that where one letter alone is a key. A field takes
its letters for itself.

- **A key goes by its letter, and else by its place on the board.** A German board has Z where an
  English one has Y, and a person binds what the key shows. A board with other letters, as a Russian
  one, goes by the place. Cost: a digit goes by its place, as `2` on a French board, which writes
  `é` there. `contributor/common/tailor` names each key the same way, so one person writes both
  files.
- **A key also presses the button of the table, or makes a signal.** `(key "C" (clear))` takes each
  fault out, and `(key "U" (undo))` goes one step back. A signal goes to the dialogue of the lines,
  so a key does what the same line in brackets does.
- **Ctrl+Z undoes without any line in the file**, as each editor has it. A person who gives that key
  to another act gets that act alone. Rejected: Ctrl+Z in the first file. A person who changed
  something before keeps their own text, and would lose that key.
- **A key that stays down steps on, but flips once.** All its steps are one act of undo, as those of
  the slider are. A key in the middle of a drag leaves the slider where it stands, as the key goes
  down and as it comes up.
- **The page names each key that can never act.** Either no board has its name, as `p` for `P`, or
  its setting lacks its value. Tailor reads both, since it knows no board. The names are those
  that browsers give to the keys of common boards. Cost: a rarer key works, and is named still.
- **Cost:** no control shows its key. The text lists them all.
- **Cost:** the browser keeps the text once a person changed something. So a key that a later
  edition adds reaches that person only by the act *Start over*.

**One table serves the page and the terminal program,** though each holds settings that the other
one lacks. The program takes the file by `--settings`, runs its picture with its faults, and passes
over the rest. An option goes over the file. Faults that the browser alone has are named, and stay
out. A broken line stops the program with a finding at that line, since a run would measure another
thing than the person asked for.

- **Rejected: a setting for each option.** Rounds and sizes mean nothing on the page, so its file
  would list values that change nothing there.
- **Rejected: a store of its own for each part**, as the language had. Two stores of one choice can
  disagree. Cost: a project that leaves this part out forgets the language too (`README.md`).

**What it costs a person who waits,** in milliseconds on the machine of Figures, 40 times each in
three visits, 2026-12-31. Each cell gives the slowest one first, then the middle one:

| Act | Time |
| --- | ---: |
| Key that picks a picture | 5.8, 2.7 |
| Key that changes the scale | 1.9, 1.3 |
| One letter in the text | 5.0, 2.0 |
| Typed line that changes a fault | 5.0, 3.2 |
| First typed line of a visit | 13.8, 12.8 |
| Opening of the page, of about 260 | 25 more |

These times are from before tailor 0.6.3, which adds 0.9% to the words of script of a typed line.

- **The script grew from 0.6 to 1.3 MB,** and to 1.4 MB with the kept views. The time of the
  opening goes mostly into reading it. That time is from the first build with the settings.
- **The build works out the first file**, and tailor its list of words. That list took 12 of the
  15 ms of a line, while each line made it anew.
- **Cost:** a change on the page reads the whole text twice, once to write its value and once to
  take what the text then says. So a press on a language counts 9 times as many words of script as
  without the text. In the first build with the settings, that took 1.1 of its 2.4 ms.

Verified by `test_settings.nim`, over 400 random picks, in C and as a script. The program is held by
`test_settings_terminal.nim` and `test_refusals.nim`. The suite of the page holds the rest in its
mode `settings`, over five visits. The first one changes each setting, and the second one comes back
to it. The third one opens with a broken text, and the browser of the fourth one keeps nothing. The
last one stands in a host that saves files, or refuses them.

## Lines

**A person can type or say what the page does, as `plant blur`.** `app/lines_page.nim` takes the
line. So text and voice each reach every act of the page, as touch and the keyboard do.

- **A line presses a button by the words that the page shows on it.** So undo, clear and save need
  no list of their own, and a new button is reached at once.
- **Each other line is a setting.** Tailor reads it, in both languages at once. The answer has the
  form of the file, as `(picture julia)`, so a person learns that form.
- **One word of a name is enough** (`app/searches.nim`). A word that stands in two names asks which.
- **A line that lacks its value is asked back,** and the next line answers. Tailor holds that
  dialogue, so a voice can name a fault and a typed word can give the rest.
- **The page keeps its own undo,** over picks alone. So it drops the states that tailor keeps, and
  `go back` presses the button of the page.
- **A button with nothing to do is not pressed,** and the answer says so.
- **The answer follows the language,** since the page keeps how to say it and not its words.
- **A line that presses a button of a closed part opens that part,** so the person sees its answer.
- Cost: `plant` alone fits each fault, so the page asks which one.

**The voice comes from the host of the page, or else from the browser** (`app/voice_page.nim`).
Where neither hears, the page shows no button. It listens between two presses alone. Hearing
takes a moment to end, so a press that comes before waits for that. Else a browser refuses it, and
the button of a host would say the opposite of what the page does. A field that a person types into
keeps what they typed.

- **A browser lists the files of a person only after they pressed something**, and a voice is no
  press. So the page asks for that press, and moves the focus to the button. Without this it said
  "Open views" while nothing opened. The page asks for the ring too, since a browser draws none once
  the person used the mouse. A file that goes out needs no press. Verified in Chromium 153 without
  any gesture, 2026-12-31.
- **Cost:** a browser can send the sound to a server of its maker, and the page cannot tell.
- **Cost:** the page asks for English, since neither one offers Lojban. A Lojban line works typed.
- **Unverified:** a real microphone, and the real host. The suite stands in for both. Its host has
  the form that `contributor/common/tailor` uses on its own pages.

**Three keys alone reach each setting, once the person gives them to signals.** `(key "F2" (next))`
walks over the settings, and the answer asks for each one, as `Picture?`. `take` opens it, and
`next` then steps its value at once. `leave` ends that. The words `next`, `take` and `leave` do the
same.

- **`take` runs only what the answer names.** So the walk ends as the answer says something else, as
  after an undo. The next step asks for the same setting again. A step by key also scrolls the page
  until the answer stands in the window.
- **The first file holds no such keys**, since a person who has few keys has to choose which ones.
- **Cost:** a walk starts at the first setting again. So the last of 24 takes 24 presses, or two
  where a fourth key says `previous`.
- **Cost:** the walk reaches the settings and the button that clears. Each other button goes by the
  focus of the keyboard, by its words, or by a key of its own for undo and redo.

**Eyes, swipes and one button have no code here.** Each control of the page is a native one. So a
tool of the system that steps or rests on controls can press it. Nobody tried one. The pages of
tailor show the three for programs with controls of their own.

Verified by `test_searches.nim`: each setting takes each of its values by each word that the page
shows, in both languages. A walk by signals alone reaches each of them too. The modes `lines`,
`lines_host` and `lines_none` hold it on the page, and the mode `settings` holds the three keys.

A hundred and fifty-seven errors were planted one at a time in both parts, and each one fails a
suite. Verified by hand, 2026-12-31.

## Views

**A person keeps a view, comes back to it, and gives the list on as a file.** A view is the picture,
the turn of its colours, and its faults. `app/views.nim` holds the text, and `app/views_page.nim`
the list on the page.

**Each view has an identifier with a type, as `view_01h455vb4pex5vsknk084sn02q`.** The type
`TypeId[View]` of `curator/bouncer` makes it and checks it.

- **A file that somebody opens twice adds no twin.** A view of the same identifier takes the place
  of the one that stands here, so a file that somebody changed brings the change.
- **An identifier of another type breaks its view alone.** In code, it fails the build.
- **Rejected: a name that the person types.** It needs a field more, and two views can share a name.
  Cost: the page names a view by its place in the list, and a place moves when a view goes.

**The text is the source, as it is for the settings** (Settings). A view comes, changes and goes in
its place, so the comments of a person stay.

- **No act loses a view.** One button takes back each act that can take views away, the last one
  first, and the focus goes there as a view goes. A view that a person kept since then stays, and so
  does one of another tab. Rejected: the list from before the act alone, which lost both. Cost: the
  page keeps two texts for each such act, until the visit ends.
- **What nobody can read stays out of the list.** A file joins with its views alone, and the page
  names each other line of it. So the person corrects the file, and opens it again. That holds for
  a view past the last bracket too, and for a word in no brackets. *Remove broken views* takes such
  lines out of the kept list, since an older file can have brought some. Cost: `loose` of
  `app/views.nim` repeats a rule of tailor, whose reader takes lists of actions alone.
- **A later edition can drop a fault or a picture,** and a kept view of it is then broken. The page
  names it, and one button takes such views out. A view of a file with its identifier takes its
  place.
- **Cost:** the comments of a file come along only where the list was empty.
- **A view that a person shows is a pick,** so undo takes it back.
- **A line reaches each row by its number,** as `view 2` or `remove view 2`. *Remove* alone names no
  row, so the line does not take it. Where the list has a row, a number that none has gets an answer
  that names it.
- **A file is read once, however many views it holds.** One of 500 views joins in 0.09 s, and one of
  2,000 in 0.4 s. Verified by hand in Chromium, once each, 2026-12-31. A text that each view read
  and wrote anew took 15.9 s for 500.
- **Two tabs show one list.** A tab keeps its picture, since a view is no state of the page.
- **The settings and the views share one route** for storage, for files and for what is wrong:
  `app/storage_page.nim`, `app/files_page.nim` and `app/texts_page.nim`. Rejected: views as nodes of
  the settings file. That file goes to the terminal program too, which shows no list.
- **Cost:** a voice can write `view two`, and the page takes digits alone.
- **Any text takes a view,** broken ones too. A new view stands before a comment that nobody closed,
  since the reader stops there. Without that rule, the page said that it kept a view and lost it.

Verified by `test_views.nim`, in C and as a script. It compares 400 random changes with a plain
list. It also gives a view to 400 random texts, whole and broken, and takes it back. The suite of
the page holds the rest in its mode `views`, over four visits.

Fifty-nine errors were planted one at a time in this part, and each one fails a suite. Verified by
hand, 2026-12-31. So does each of seventeen more in the rule for lines that count for nothing.
Verified by hand, 2027-01-01.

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

**The file reaches a person by one of two routes,** in `app/files_page.nim`. The settings take the
same ones. A page that stands alone in a browser clicks a link with `download`. The frame of
claude.ai refuses such a link, and offers `downloads` of its host instead. The page asks for that as
it opens.

Where the host refuses it, the page shows no button, since the button could give nothing. It refuses
it for each page that does not declare the capability `downloads` (`README.md`, Published pages),
and for a visitor from outside.

- **The line under the acts says where the save stands.** The page draws, the host waits for a yes,
  or the browser has the file. The line also says that the browser cannot save it. A person who
  declines reads the first line again.
- **The button takes one save at a time,** until the person answered the host.
- **Cost:** the link gives no sign of a download that failed. So the line says that the browser has
  the file, and no more.
- **Unverified:** the real host. The suite stands in for it, by the text of its contract, read on
  2026-12-28.

**The terminal program writes PNG too**, through `contributor/common/glazier`, whose suite holds
each rule of the format. The page asks its browser for the same kind of file. The pool of threads is
that of `curator/knoller`.

- **It takes 0.04 to 1.5 MB**, where a file with no codec took 12.6 MB.
- **Cost:** one core packs the file, and the program links zlib. On four cores, the slowest run of
  the attractor takes 0.33 s more. That of the Julia set takes 50 ms more, and the lace 11 ms.
- **A full disk and a folder that is missing are named** in one sentence, with the path. Glazier
  gives that error as a value, and the compiler refuses a call that drops it.

**The page kept its beat while the poster was drawn.** The time is from the press to the file, over
three presses for each picture. The frames came 16.7 ms apart as before. One frame of the nine
presses came late, after 33.4 ms. Verified by hand in Chromium 153, 2026-12-28.

| Picture | Page | Program, 4 cores | Program, 1 core |
| --- | ---: | ---: | ---: |
| Attractor | 1,414 to 1,601 ms | 514 to 685 ms | 944 to 1,100 ms |
| Julia set | 407 to 474 ms | 202 to 229 ms | 287 to 325 ms |
| Lace | 504 to 559 ms | 134 to 162 ms | 154 to 180 ms |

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
  stands under it. A mark hides until the first figures give it a place, since each one would stand
  at the same one.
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

**The curves of the same picture without a fault stay as faint ghosts while a fault is planted.**
The Architect asked for them, so that a person compares both at one look. A line under the curves
names them, and gives both of their times.

- **They come from the last figures without a fault,** in the act that plants one. A press on
  *Clear* takes them away, since the curves then show such a frame again.
- **Each picture has ghosts of its own,** and so has an open census, since its chart costs time too.
  Therefore both frames draw the same picture, with the census alike.
- **Few frames never take the place of many.** Newer figures count from 100 frames on. Fewer do so
  only where the older ones are fewer still. The count also begins again at the first turn of the
  colours and after a pause, and then the longer figures stay for the ghosts.
- **One axis holds the curves and the ghosts,** the longer one. Each axis is a doubling of 48 ms, so
  each time of the longer one stands on both. So no point of a ghost is guessed.
- **A ghost has half of the colour of its curve, and half of the ground.** That is 3.1 to 1 or
  more, and 1.4.11 of WCAG asks 3 to 1. Rejected: a line with opacity, since the check of contrast
  cannot read it.
- **Cost:** a picture that opens with a fault has no ghost until a person takes each fault away. The
  page could run it without the fault for a second, but then it would show what nobody picked.
- **Cost:** the place of the line stays empty while no fault is planted, so that nothing moves as a
  person plants one. The picture is 24 pixels smaller in a wide window.
- **Cost:** the ghosts hold no more than both of these times. The bars and the rows have none.
- **Cost:** a press that plants a fault does 15% more work, counted in words, and one that clears it
  0.2% more. A typed line does 5% more.
- **The page draws the ghosts again only where they, their axis or the scale changed.** So the row
  of these figures does not pay for them.
- **Cost:** one late frame without a fault makes the axis long beside each later fault, until 100
  newer frames without one came.

**Each row says what its stage did, beside its time.** It gives the steps, and the runs, copies, new
arrays, new elements and sizes read where there are any. So a planted fault shows by its name, in
the stage that holds it.

**Each pick is counted for eight frames, and timed after that.** Tallier slows a small copy to about
three times its time while it counts. So one tally for both would show a cost that nobody pays. A
part that takes longer than 0.4 s ends after two frames. The count starts again at the first move of
the slider, since the frame then does other work.

**Where the census opens or closes, each figure goes,** since it told of another frame. A page that
is paused keeps its figures until it plays again.

**Each part keeps the frames that it reads, and no more.** Tallier takes its memory at each start,
and each pick starts it twice. So a press on a fault takes 6 ms, and with the defaults of tallier it
takes 17 ms. Each figure is the median of three runs of 30 presses. Verified by hand in
Chromium 153, 2026-12-31.

- Cost: the frame that begins the second part takes 11 to 16 ms, and no stage of the panel shows it.
  At 60 Hz it still came in time, in each of 270 presses over the three pictures. At 120 Hz it
  cannot. Most of that time is the start of tallier, which has
  [the report](https://github.com/mraxilus/delegations/issues/1698#issuecomment-8251294264).
  Verified by hand, 2026-12-31.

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

The mode `ghosts` holds the ghosts in the same way. Eighteen errors were planted one at a time in
their code, and each one fails it. Verified by hand, 2027-01-02.

## Window

**One picture of the works also stands in a window of the system, with no browser under it.**
`app/window.nim` draws it with the same studio, and keeps the same picks. So the page and the window
share each rule that says what a person sees, and each one brings its own way to show it. Verified
by the suite of the window, which the drive runs at the scales 1 and 1.5 of the screen.

- **`contributor/common/glazier` opens the window,** tells its events and shows the pixels. SDL3
  stands under it, and the drive builds that once from the archive of its publisher.
- **The picture takes the largest square that leaves the panel its room,** on its own ground. The
  panel stands beside the picture or under it, whichever leaves the picture larger. The suite
  compares it with a second studio that draws the same acts. At the scale 1, a picture of 512 pixels
  shows each pixel of the studio. In other sizes the window smooths it, and glazier holds how. The
  suite smooths its own picture too, and allows 2 of 255.
- **The title says what the page says beside the picture:** its name, its faults and the time of its
  frame.
- **A window that is paused, hidden or minimised draws nothing until the next event,** and waits for
  that event at no cost. A move of the pointer asks for a frame only where a control shows it.
- **A window that plays draws at the pace of the screen.** A driver in software can have no screen
  to wait for, and glazier then keeps the time of one frame. Without that wait, the program drew 136
  to 228 times in each second, at 85% of one core (Xvfb, one run, 2027-01-01).

**The keys are those of the settings file, so one file serves the page and the window.** A person
saves the file on the page, and names it as the window starts. Ctrl+O asks for one in the dialog of
the system, and takes it as a step that undo takes back.

- **The window reads the file and never writes it.** A person changes the text on the page.
  Rejected: a window that writes each change back. Two programs would then write one file.
- **A line that nobody can read stops the program as it starts,** as in the terminal program. A file
  that a person chooses later changes nothing then. The title names its first such line until the
  next key.
- **The title also answers where nobody can read a chosen file, and where no dialog opens.** A
  person who starts the program from a desktop sees no error stream.
- **Two keys of a new person do nothing here:** the scale of the curve and the census. The panel of
  the window has neither.
- **The four faults of a browser cost nothing here,** since no browser draws the window. The title
  counts them all the same, because the file plants them.
- **The wheel turns the colours,** by as much at each notch as the key of a new person. The system
  tells no end of such an act. So all turns up to the next act are one step of undo.

**A panel beside the picture holds the list of stages and the controls of the page.**
`app/panel_window.nim` shows them, in the order, the words and the colours of the page. So a person
who knows one of both knows the other. `glazier/controls` says what the pointer, a finger and each
key do to a control, as a browser does for a page.

Two things differ from the page. The button *Clear* stands under the count of the faults. The faults
have no second heading, since the list holds a fault of a browser only where a file plants it.

- **The list stands at the top, and the controls scroll under it.** So the cost stays in view while
  a person picks a fault. A panel of less than 560 pixels in height has no room for that, so there
  the list scrolls too.
- **The list has a row for each stage that the window can run,** filled or not. So no control moves
  under the pointer. The page hides a row instead, and on a wide screen its list stands beside its
  controls.
- **The wheel scrolls the controls over the list too,** as on the page. Rejected: a part of glazier
  that scrolls, over the list. Such a part takes a stop of Tab where no control stands in it.
- **The list keeps its figures in a window that is paused,** so a person can read them in peace. A
  pick empties the list.
- **The panel changes nothing itself.** It says what a person asked for, and the window does that
  once the frame is drawn. A pick begins a new tally, and no stage of the old one may outlive it.
- **One whole drag of the slider is one step of undo,** and so is a key that a person holds there.
  Glazier tells an end at each repeat of that key, so the step waits until the key goes up. The
  system tells no end for the wheel. Therefore *Undo* is open as soon as the picks differ from the
  last step.
- **The colours come from the style sheet of the page,** as the compiler reads it
  (`app/looks_window.nim`). Rejected: a second list of them, since one list could change alone.
- **The sizes of the text and of the boxes stand here again,** since a window has no style sheet and
  no flow of a browser. Cost: a size that changes on the page has to change here too, and no check
  says so.
- **The program carries its font faces,** 2.3 MB of them, so a person who moves it takes them along.
  The folder for Windows holds their licence.
- **Left out:** the curve, the census, the text of the settings and a typed line. Glazier offers a
  field for text, so each of them can come where somebody needs it here.
- **Cost:** glazier has no way to speak to a screen reader yet. So a person who hears the page gets
  nothing from the window.

**A person on Windows gets the same program as one folder, and the runner starts it there.** The
subcommand `windows` builds it on Linux, and `handWindows` of glazier lays the folder out with each
licence. The name of the program is `teacher.exe`, since glazier names it after the project.

- **`--try` shows each picture once with nobody at the window,** and compares what the card drew
  with what the studio gave. It prints one line for each picture, and ends with 1 where one parts.
  So a run on the runner needs no person. A person can use it too, where a picture looks wrong.
- **The suite of the window asks the same routine.** Therefore both allow the same 2 of 255, and no
  second rule says when a picture is right.
- **Cost:** the trial holds the picture alone. So a window that is smaller than the program asked
  for passes, and so does a wrong title. Where another window covers this one, the system may keep
  no pixels of it. The trial could then report a picture that is right. Nobody met that.
- **Cost:** the program brings one module that only a trial runs, `app/trial_window.nim`. Rejected:
  a build of its own for the runner, since the run would then try another program than a person
  gets.
- **Cost:** a change of this project takes the two jobs for Windows more.
- The program keeps its console on Windows, since a wrong file is named there as it starts.

Verified by hand, 2027-01-01: 40 errors were planted one at a time in the modules of the window. The
suite fails for 39 of them. It passes where a screen of another scale asks for no new frame, because
Xvfb has one scale. A picture that stood one pixel aside made `--try` end with 1. The trial passed
under Wine 9.0 too, at the scales 1 and 1.5.

Verified by hand, 2027-01-02: 53 more errors were planted one at a time. They stood in the panel,
its texts, its colours and what the window does with them. The suite fails for 52 of them. It passes
where the panel asks for no second frame after its rows grew. The next act draws that frame anyway.

- **The suite acts as a person does.** It clicks, drags, turns the wheel and presses keys at the
  place where the last frame showed a control.
- **It reads each text that the panel draws,** with its box, in seven sizes of the window and in
  both languages. No text may leave the panel or stand over another one. That holds for longer words
  too, which the suite makes once with each fault planted and with none, and twice with none alone.
- **It draws each frame a second time with each text set anew,** as faults come and go. The lines of
  a text that left go to another one, so a text that kept them would show the words of that one.
- **The panel takes 0.4 ms of a frame of 4.2 ms,** in a window of 1092 by 720 pixels. Measured with
  Mesa in software under Xvfb on 4 cores, one run, 2027-01-02.

Not verified: a real screen, a real card and a screen reader. No window manager runs beside the
suite, so the suite hides the window and never minimises it.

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

**Each dependency is a project of this repository.** `contributor/common/tallier` measures, and
`curator/crier` prints the findings (Options). For the poster (Poster), `curator/knoller` gives a
pool of threads, and `contributor/common/glazier` writes the file. Glazier also checks the shown
words (Page), and opens the window (Window). `contributor/common/tailor` reads the settings and the
lines (Settings), and `curator/bouncer` checks each identifier (Views). One suite runs the parser of
`contributor/bangu/ricysoho` (Languages).

Atlas restores one clone from `atlas.lock`, and that clone holds all seven. So `atlas.config` names
the folder of tallier, and `nim.cfg` names each one. The licence is that of this repository.

- **Cost:** the start hook of koch counts the later commits of tallier alone. A change to one of the
  others shows to nobody, until the pin moves.
- Rejected: a clone for each package. It takes 115 MB more, and two commits of one repository can
  disagree.

The page, the terminal program and the suites import tallier, and nothing under `src/` does. So a
project that copies the ring or the works needs no package.

**The terminal program has two builds**, since the one that ships hides its blocks from tallier. The
suite runs in both, and each program says under its report which count it lacks.

| Subcommand | Program | Memory comes from | Shows | Lacks |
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

## Guard of the page

**The drive fails where an act of a person costs more on the page than before** (Article VII.14).
`tests/probes_page.nim` presses the controls and draws frames, and Guard of tallier counts each act
in Chromium. `tests/costs_page.nim` holds the counts, and `tests/browser/guard_page.nim` compares.

- **Eight acts stand there.** The first two kinds are the opening of the page, and a frame of each
  picture. The others are a press on a fault, a drag of the slider, a change of language, and a
  typed line. Guard reads the first call of each, the middle one and the dearest one apart.
- **The clock of the page stands still**, and the program moves it by one frame at a time. So each
  count is the same in each run, and none takes a band.
- **The opening ends one picture after the files came.** It counts the script and its first drawing.
  It names no elements, styles or layouts, since a browser draws by its own time there. 24 browsers,
  four at once, counted alike. Verified by hand, 2026-12-31.
- **The probes begin with a pick that the page did not open on,** since each pick starts the tally
  anew. The tally of the opening hears of each task over 50 ms, in real time. So a first frame under
  that tally counted 37 calls more in 6 of 208 browsers. After such a pick, 240 first frames and 60
  whole runs counted alike. Verified by hand, four browsers at once, 2026-12-31.
- **The frames reach past the first eight,** which the panel counts. So the dearest frame holds the
  start of its second part. The lace runs for 45 frames, since the panel then draws twice.
- **The drive plants `Called` too,** and holds that the guard names it. No list of the page can.
  By hand, the guard names each planted fault but `Blurred`, 2026-12-31.
- **Cost:** the counts are those of one Chromium, one Nim and one tallier. Guard refuses each other
  one, and `tools/build.nim recount` writes them again in half a minute. A commit then shows each
  count that moved.
- **An act that got cheaper fails too.** Its old count would else stand too high, and hide a later
  loss.
- **Cost:** the drive takes 30 s more.
- **Cost:** tallier times its own stage at each start, until its clock has moved. Here the clock
  stands still, so that work runs to its bound. It gives most of the words of a press.
- **What it leaves out:** the poster in its `Worker`, and what the graphics process paints. The
  pinned tallier counts neither.

Twelve errors were planted one at a time in the page, and each one fails the guard. One makes a
single frame in ten slow, one draws the panel in each frame, and one makes an act cheaper. One says
each sentence of the opening twice, which adds 42,000 words of script to 609 million. Verified by
hand, 2026-12-31.

## Font faces

The store of the repository holds each font face, with its address and its digest
(`curator/overseer/src/assets.nim`). Nothing here holds a copy, and the built page carries each one.

- **Noto Sans** 2.013, in the weights 400 and 600, from `notofonts/notofonts.github.io`.
- **Noto Serif** 2.013, in the weight 600, from the same source.
- **Noto Sans Math** 2.539, from the same source. It draws `⊕` and the mathematical letters.
- **Commit Mono** 5.3.0 of Fontsource, in the weight 400.

Each one is under the SIL Open Font License 1.1, as its own name table says. Verified by hand,
2026-12-31.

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
Each table takes three runs. A cell gives the slowest frame or round of them first, and then the
lowest and the highest of their three medians.

**Frame in Chromium 153, in milliseconds.** `tools/build.nim measure` takes it, over about 30 frames
of a window of 1280 by 900. The first number of a cell runs from the start of a frame to the start
of the next one. The screen starts one each 16.7 ms. The other numbers are the time of the code.

| Fault | Attractor | Julia set | Lace |
| --- | ---: | ---: | ---: |
| None | 17.7, 4.0 to 4.2 | 17.8, 4.0 to 4.3 | 16.9, 0.3 to 0.4 |
| `Copied` | 17.0, 8.8 to 9.1 | 24.5, 14.2 to 15.2 | 60.4, 46.9 to 48.1 |
| `Built` | 19.8, 4.6 to 5.0 | 37.9, 9.3 to 9.9 | 17.0, 1.1 to 1.3 |
| `Grown` | 17.1, 5.9 to 6.4 | 32.0, 16.3 to 17.9 | 21.3, 12.1 to 12.3 |
| `Filled` | 17.0, 4.1 to 4.4 | 17.6, 4.7 to 5.7 | 16.9, 0.5 |
| `Called` | 17.1, 4.0 to 4.1 | 17.0, 4.7 to 5.0 | 17.3, 0.4 |
| `Overrun` | 17.0, 6.5 to 7.2 | 49.3, 29.4 to 33.8 | 16.9, 0.4 to 0.5 |
| `Repeated` | 17.2, 4.9 to 5.2 | 17.0, 8.3 to 9.2 | 23.7, 14.7 to 16.0 |
| `Unchanged` | 16.9, 4.0 to 4.2 | 20.4, 4.1 to 4.3 | 18.0, 0.5 to 0.6 |
| `Searched` | 17.0, 7.0 to 7.2 | 18.4, 6.8 to 6.9 | 17.1, 0.7 to 1.0 |
| `Unread` | 22.3, 4.3 to 4.6 | 17.2, 4.5 to 4.8 | 16.9, 0.9 to 1.0 |
| `Clocked` | 17.0, 4.2 to 4.5 | 18.1, 4.2 to 4.4 | 17.2, 0.6 to 0.7 |
| `Bursting` | 17.7, 4.3 to 4.7 | 18.2, 7.7 to 8.1 | 16.9, 0.5 to 0.6 |
| `Hoarded` | 30.6, 4.1 to 4.5 | 19.7, 4.0 to 4.1 | 17.0, 0.4 |
| `LaidOut` | 18.6, 6.0 to 6.3 | 20.4, 5.9 to 7.0 | 18.7, 2.0 to 2.2 |
| `Rebuilt` | 17.8, 4.1 to 4.3 | 17.2, 4.1 to 4.3 | 16.9, 0.5 |
| `Blurred` | 19.0, 4.0 to 4.5 | 21.0, 4.1 to 4.4 | 16.9, 0.3 to 0.4 |
| `ReadBack` | 20.6, 4.5 to 4.8 | 21.8, 4.5 to 4.7 | 17.5, 0.9 |
| All 17 | 94.1, 54.3 to 56.7 | 429.6, 329.7 to 341.2 | 271.3, 233.4 to 241.9 |

**Each row starts from the same picture, on a page that loads anew.** The Julia set takes from 0.8
to 1.2 million turns as its number drifts. So rows that follow each other on one page compare two
pictures, and a fault then read as faster than no fault. The cost is four and a half minutes for one
run. The terminal starts each row at the opening of its picture too. Verified for the terminal by
`test_works_ends.nim`.

`Unchanged`, `Rebuilt`, `Blurred` and `Hoarded` move the time of the code by less than the spread,
or by at most 0.2 ms in the lace. The cost of three faults stands elsewhere:

- `Blurred` takes the graphics process from 2.8 to 16.3 ms in a frame, on a software GPU. Verified
  by hand with a trace of Chromium, once, 2026-12-24.
- `Hoarded` takes the live memory of the attractor from 31.3 to 118.8 MB in 242 frames, where the
  lean page stays at 11.2 MB. Verified by hand with `performance.memory`, once, 2026-12-24.
- `Bursting` takes its time in each event. The slowest event takes 16.1 ms in the attractor, 19.5 ms
  in the Julia set and 15.4 ms in the lace. The middle one takes 0.4, 3.9 and 0.3 ms. With every
  fault, the slowest one takes 27, 505 and 180 ms.

**The panel takes 1.7 ms each time that it draws**, twice in a second. It reads its figures from
tallier in 0.9 ms, and shows them in 0.8 ms. Each is the middle of three runs, and each run gives
the median of 16 drawings, at the attractor. Verified by hand with a clock around both routines,
2026-12-25.

**Round of the terminal program, in milliseconds.** `binaries/works --fault:each --rounds:64` takes
it, with `--fault:all` for the last row. Each round takes six acts. Tallier times and counts in each
round.

Counting adds little, even to `Copied` of the texts, which takes 20,000 copies. That round
takes 1.09 ms, and 1.02 without the count, as the lowest of 24 runs. Verified by hand, 2026-12-28.

| Fault | Attractor | Julia set | Lace | Texts |
| --- | ---: | ---: | ---: | ---: |
| None | 1.65, 1.22 to 1.41 | 3.59, 3.02 to 3.40 | 0.12, 0.04 to 0.05 | 0.75, 0.56 to 0.62 |
| `Copied` | 1.59, 1.30 to 1.49 | 3.98, 3.40 to 3.83 | 5.82, 4.77 to 4.81 | 1.73, 1.28 to 1.40 |
| `Built` | 2.39, 1.54 to 1.75 | 5.64, 4.63 to 5.23 | 0.34, 0.26 to 0.29 | 1.90, 1.59 to 1.70 |
| `Grown` | 1.62, 1.32 to 1.52 | 4.32, 3.75 to 3.95 | 0.92, 0.68 to 0.80 | 1.28, 1.05 to 1.13 |
| `Filled` | 2.00, 1.66 to 1.92 | 5.96, 5.11 to 5.41 | 0.19, 0.12 to 0.14 | 1.68, 1.45 to 1.54 |
| `Called` | 1.68, 1.27 to 1.45 | 4.38, 4.16 to 4.28 | 0.17, 0.09 to 0.11 | 0.93, 0.70 to 0.76 |
| `Overrun` | 3.51, 3.07 to 3.43 | 35.3, 32.5 to 34.3 | 0.16, 0.08 to 0.09 | 4.13, 3.01 to 3.42 |
| `Repeated` | 2.00, 1.66 to 1.86 | 8.08, 6.84 to 7.74 | 4.11, 3.38 to 3.73 | 1.68, 1.36 to 1.50 |
| `Unchanged` | 1.67, 1.24 to 1.42 | 4.17, 3.04 to 3.40 | 0.21, 0.10 to 0.11 | 0.88, 0.56 to 0.63 |
| `Searched` | 3.83, 3.25 to 3.71 | 9.58, 4.84 to 5.77 | 0.31, 0.24 to 0.26 | 3.82, 2.50 to 2.97 |
| `Unread` | 2.02, 1.52 to 1.74 | 4.88, 3.15 to 4.51 | 0.68, 0.57 to 0.62 | 1.46, 1.02 to 1.22 |
| `Clocked` | 1.65, 1.32 to 1.53 | 3.84, 2.90 to 3.42 | 0.15, 0.10 | 4.61, 3.17 to 3.81 |
| `Bursting` | 3.63, 1.73 to 2.01 | 24.9, 21.6 to 23.9 | 0.69, 0.32 to 0.34 | 4.03, 2.32 to 2.64 |
| `Hoarded` | 12.6, 1.27 to 1.42 | 4.20, 3.09 to 3.43 | 0.75, 0.05 | 3.04, 0.52 to 0.58 |
| All 13 | 34.6, 22.8 to 24.2 | 571, 443 to 520 | 108, 83.9 to 97.8 | 175, 95.5 to 113 |

A median moves by up to 1.4 times between runs of the same code, and a slowest round by more. So a
pair of single runs shows only a fault that costs more than that.

**Stacks made no lean frame slower.** The build before them and this one ran in turn, 2026-12-28:
ten times each in the terminal, and three times each on the page. The probes count 0.5% more
instructions at most, and in the attractor 7% more bytes written. A cell gives its times in
milliseconds as those above, over these runs. The rows of the page give its code alone:

| Lean frame | Attractor | Julia set | Lace | Texts |
| --- | ---: | ---: | ---: | ---: |
| Round, before | 2.90, 1.31 to 1.59 | 6.29, 3.19 to 3.54 | 0.16, 0.05 | 0.84, 0.55 to 0.62 |
| Round, after | 2.13, 1.19 to 1.42 | 4.85, 3.00 to 3.41 | 0.48, 0.04 to 0.05 | 0.85, 0.54 to 0.61 |
| Page, before | 3.9 to 4.1 | 3.8 to 4.1 | 0.3 to 0.4 | |
| Page, after | 3.8 to 4.0 | 3.9 to 4.1 | 0.3 to 0.4 | |

The slowest round of the lace took 0.48 ms once, and 0.17 ms or less in the other nine runs.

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

- **Which count would name `Called` in the panel and in the report?** Inspect and the guard of the
  page name it, each in a run of its own. No import counts the calls of a routine while a person
  watches.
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
