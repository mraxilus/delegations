# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-09-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 7bc97f1c2470714c |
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
  `tests/suites_works.nim` and the two stubs `tests/test_works*.nim`.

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

The suite pins the false positive of `Step(MODULUS)` as a check of its own. That check fails
once the compiler agrees with its own build. Verified by `test_modulus_4.nim` and
`test_modulus_5.nim` on Nim 2.4.4, the pin.

## Operations

**Advance is `⊕` with the alias `advance`, and inversion and identity are named.** `𝟎` is a
Unicode identifier on purpose. It exercises rune-counted line width and the prose scanner,
rather than notation from an authority. Article III.1 asks for canonical notation where a
domain has one, and this ring has none. Verified by `test_modulus_4.nim` and `test_modulus_5.nim`,
exhaustively over every pair and triple in each ring size: commutativity, associativity,
identity, inverse, involution, and positions inside the ring.

## Tests

**One stub for each ring size, and each includes one shared suite** (Article IX.7). The suite
is `suites.nim`, and its suites are named after the subject of the header table, because no
external authority exists. Each stub is its own compile, so a ring size fails by name and runs
alone. Verified by `test_modulus_4.nim` and `test_modulus_5.nim`, and
`nim r koch test curator/teacher` lists each stub.

The works have one shared suite too, `suites_works.nim`. One stub runs it as a compiled program,
and one as JavaScript. Both take a sheet of 128 cells to the side, so that each form of a frame
runs through every round of the lace. The laws also held at 512, the size of the page. Verified by
hand with the C stub on Nim 2.4.4, 2026-12-24, for each suite but Texts and Forms.

The suite of the page is `browser/suite_page.nim`, which `tools/build.nim drive` runs. It holds
that the canvas shows what the library draws, for each picture and each fault. It moves the clock
of the page by hand, so no verdict depends on the speed of a machine. Its reference is the library
itself, so a law of a picture stands in `suites_works.nim` alone.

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

## Planted faults

**Each frame can take one planted fault, and `src/works/forms.nim` names each fault.** Each one is
a kind of fault that another project had, and that its profiler missed. Three lists stand on
[what the frame profilers missed (#1698)](https://github.com/mraxilus/delegations/issues/1698).
Below, a letter and a number name a row of a list:

- V, [the list of pga_visualiser][list-v];
- B, [the list of pga_benchmark][list-b];
- R, [the list of ricysoho][list-r].

**What each fault stands for.** Each row gives the reading that names it.

| Form | Fault | Rows | Reading |
| --- | --- | --- | --- |
| `Copied` | A value copied whole | V1, 5, 6, 17, 22, 23, 25 to 27, B9, R1, 3, 9, 12, 14 | Copies |
| `Built` | Storage built for each item | V13, 21, 24, B10 | Allocations |
| `Filled` | Storage filled, then written | B2, 3, 5, 6 | Bytes written |
| `Called` | A light step that is not put inline | B7 | Calls, or instructions |
| `Overrun` | A walk past the live items | V3 | Steps beside live items |
| `Repeated` | One answer derived again | V2, 4, 15, 18 to 20, 28, B12, R4 | Derivations |
| `Searched` | A whole list searched for each item | V14, R2, 13 | Comparisons |
| `Unread` | A result that nobody reads | V9 | Runs of a stage with no reader |
| `Bursting` | Each event answered at once | V7 | Runs beside events |
| `Hoarded` | Past states kept in memory | V31 | Live bytes |
| `LaidOut` | A size read after each write | V10, R8 | Reads of size |
| `Rebuilt` | Elements of the page built again | V8, R11 | Elements made |
| `Blurred` | A blur that nobody sees | V12, 16, R5 | Time of the graphics process |
| `ReadBack` | The canvas read back | V29 | Time of its stage |

**What has no form here.** V11 spreads a fill over many frames, so its picture differs, and a
fault here never changes a picture. V30 has no known cause. The other rows of B are faults of a
compiler, of a bench or of a build, and none of them stands in a frame. In R6, 7 and 10, the browser
walks thousands of elements for one change. This page has few elements, and no page can read that
walk.

**A fault changes what a frame costs, and never what it draws.** So a reader compares two costs of
one picture. Verified by `test_works.nim` and `test_works_javascript.nim`, for each fault of a
work, and by the suite of the page for the faults of a browser.

**Each fault leaves a reading of its own, so a profiler has one cause to name.** These laws hold a
part of this until `curator/tallier` stands on `main`:

- On the page, `Copied` alone copies, and a lean frame copies nothing. Verified by
  `test_works_javascript.nim`. `Hoarded` copies too, since a kept state is a copy.
- On the page, `Built` alone builds an array for each item. Verified by the same test.
- `Hoarded` holds memory, and the next pick gives it back. Verified by `test_works.nim`.
- `LaidOut` alone reads sizes, and `Rebuilt` alone makes elements. Verified by the suite of the
  page.

**No test holds that each other fault still costs something.** The test "profiler names each planted
fault" is skipped until then. The gap is real, since a compiler can remove a fault in silence:

- gcc derives a repeated answer once, where it sees the same question. So `toDrift` and `pixelAgain`
  stay out of line.
- The compiler of a browser moves a repeated call out of its loop, and no pragma of Nim stops it. So
  `Repeated` in the Julia set counts the turns of each mirror cell again, from its own place.
- That compiler also drops a small list of numbers that nobody keeps. So `pairs.nim` builds a typed
  array on the page, as a routine that returns a multivector does.
- The page copies an object or a tuple that a constructor returns. It copies none where a routine
  writes the fields of its result. So `next` in `julia.nim` returns a constructor, for `Copied`.
  Each routine that every form shares writes the fields.

Counted by hand with a probe that wraps `memcpy`, `malloc` and `nimCopy`, 2026-12-24, with Nim
2.4.4 and gcc 13.3.0. These faults change no count:

- In C, `Copied` in the Julia set, since gcc removes the copy.
- `Filled` in each work. In C, gcc writes the fill inline. On the page, the fill is a loop. So only
  a count of bytes written can show it.
- `Called` in each work, on both targets. On the page, its time does not move either.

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

**Two figures stand beside the picture, until `curator/tallier` gives its own.** The first is the
time of the script. The second is the time from one frame to the next. Each pick drops them, so no
figure stands beside the fault after it.

The figures stay in view while a person picks a fault: under the picture, and at the top of the
window on a phone. Rejected: a place among the controls, since the list of faults pushes it out of
the window. Verified by the suite of the page, at 360 and 1280 pixels of width.

**One table holds each shown word** (Article XIII): `app/shown.nim`, in English alone. The drive
also builds the page in a false language, which puts each message in brackets and makes it longer.
A word with no brackets, or one that leaves its box, fails the drive. The page has no control for
the language, since it has one language.

**Build and drive.** `tools/build.nim` names each verb and each system package. `drive` takes
Chromium 153.0.8010.12 from the store of the repository, or the one that `TEACHER_CHROMIUM` names.

`tools/page.nim`, `tools/drive.nim`, `tools/drive/collector.nim` and `tests/browser/report.nim`
are copies of files of `contributor/bangu/rictadni`, and each header names its original. A curator
project imports no contributor project, and each project drives its own pages. The originals do not
name these copies.

**The page shows its picture by this command:** `nim r tools/build.nim page` in this folder, and
then a browser that opens `build/page/works.html`.

## Font faces

The store of the repository holds each font face, with its address and its digest
(`curator/audit/src/assets.nim`). Nothing here holds a copy, and the built page carries each one.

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
on. The pin moves with `curator/audit`, which holds the version that builds koch. CI installs
it for this project alone, in its own job.

- Verified by the jobs of `check.yml` at `061b3083`, 2026-12-17: the suites pass on 2.4.4.

## Figures

The ring is unmeasured. Each of its operations is one addition and one modulo.

**A frame without a fault stays under 8.3 ms**, which is a frame at 120 Hz. The figures come from
one machine: 4 processors of a cloud container, with Node 22.23 and Nim 2.4.4, 2026-12-24. Each
cell gives the lowest and the highest median of three runs.

**Script of one frame in Chromium 153, in milliseconds.** `tools/build.nim measure` takes it, over
30 frames of a window of 1280 by 900.

| Form | Attractor | Julia set | Lace |
| --- | ---: | ---: | ---: |
| `Lean` | 6.0 to 6.8 | 4.6 to 5.4 | 0.6 |
| `Copied` | 23.1 to 32.1 | 88.5 to 143.2 | 0.6 to 0.7 |
| `Built` | 6.3 to 7.2 | 9.1 to 10.2 | 1.3 |
| `Filled` | 6.3 to 6.5 | 4.5 to 5.8 | 0.7 |
| `Overrun` | 8.8 to 14.4 | 32.1 to 35.8 | 0.7 to 0.8 |
| `Repeated` | 5.7 to 8.6 | 6.4 to 7.1 | 16.7 to 29.0 |
| `Searched` | 7.5 to 10.3 | 6.1 to 7.3 | 1.1 to 1.3 |
| `Unread` | 5.4 to 7.0 | 4.1 to 4.5 | 1.1 to 1.2 |
| `LaidOut` | 7.1 to 8.6 | 6.1 to 6.4 | 3.0 to 3.4 |
| `ReadBack` | 5.1 to 6.1 | 4.2 to 4.6 | 1.0 to 1.1 |

One run visits every form on one page, so the compiler has seen other forms before. A person who
opens the page and picks one fault can read another cost. Verified by hand on fresh pages,
2026-12-24: the Julia set took 4.6 ms with no fault, 8 ms with `Repeated` and 10 ms with `Built`.

`Filled` shows in the lace alone, and by about 1 ms in the Julia set of a fresh page. `Called`,
`Rebuilt`, `Blurred`, `Hoarded` and `Bursting` move the script by less than the spread, or by at
most 0.2 ms in the lace. The cost of three of them stands elsewhere:

- `Blurred` takes the graphics process from 2.8 to 16.3 ms in a frame, on a software GPU. Verified
  by hand with a trace of Chromium, once, 2026-12-24.
- `Hoarded` takes the live memory of the attractor from 31.3 to 118.8 MB in 242 frames, where the
  lean page stays at 11.2 MB. Verified by hand with `performance.memory`, once, 2026-12-24.
- `Bursting` takes its time in each event. That is 0.5 to 0.6 ms in the attractor, 2.9 to 3.7 ms in
  the Julia set, and 0.4 ms in the lace.

**Round of the terminal program, in milliseconds.** `binaries/works --fault:all --rounds:100`
takes it, and each round takes six acts.

| Form | Attractor | Julia set | Lace | Texts |
| --- | ---: | ---: | ---: | ---: |
| `Lean` | 1.43 to 2.66 | 3.50 to 5.61 | 0.05 to 0.09 | 0.62 to 1.03 |
| `Copied` | 1.50 to 2.99 | 3.12 to 5.14 | 0.06 to 0.11 | 1.25 to 2.01 |
| `Built` | 1.72 to 3.34 | 4.69 to 8.34 | 0.19 to 0.32 | 0.96 to 1.69 |
| `Overrun` | 3.11 to 5.64 | 32.34 to 47.36 | 0.09 to 0.17 | 1.92 to 2.95 |
| `Repeated` | 1.90 to 3.03 | 4.94 to 8.59 | 4.67 to 8.45 | 0.94 to 1.48 |
| `Searched` | 1.74 to 3.23 | 3.99 to 5.52 | 0.20 to 0.29 | 2.82 to 4.34 |
| `Unread` | 1.91 to 3.23 | 3.76 to 4.89 | 0.62 to 0.69 | 1.36 to 2.11 |
| `Bursting` | 1.92 to 3.74 | 22.21 to 29.11 | 0.39 to 0.71 | 3.03 to 5.02 |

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

- **Which faults does the profiler name?** The test waits for the data forms of `curator/tallier`
  on `main` (#1701, steps 3 and 4). The page and the terminal program then take their times from
  it, and drop their own.

[list-v]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8041516054
[list-b]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8042086477
[list-r]: https://github.com/mraxilus/delegations/issues/1698#issuecomment-8043276721
