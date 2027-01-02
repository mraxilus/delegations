# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-24 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: the brief of the Architect on repository issue 1702. The project stands in the domain
`common`, since other projects import it (#2000D1). It replicates no authority, so its suites are
named by behaviour. The faults that it must show stand in the lists of three projects on repository
issue 1698. There is no vendored source.

The name is that of a person who keeps count. Each project of the domain takes the name of a trade.

Each figure below comes from one container, with 4 cores of a Xeon at 2.30 GHz, on 2026-12-24. The
builds are `-d:release` with Nim 2.4.4 and gcc 13.3.0, Node 22.24.0 and Chromium 159.0.8154.112.

## Purpose and limits

**One import tells what each stage costs, and leaves the look to the importer.** It is always built
in, and it measures only between `start` and `stop`. The Architect ruled both (#1698D3), and asked
that each importer choose its own presentation. So tallier holds no colour and no shown word. The
names of `Measure`, `Coverage` and `Gap` are identifiers, which an importer maps to its own table.

- **Expected, 75%: the forms show 26 of the 31 faults that pga_visualiser listed**, once a project
  names its stages and counts. The list was read against the fields, and no fault was run.
- **`Instrument.unseen` names what hides the other five**, so that nobody takes silence for health.
  They are painting, literals of a page, a short script of the host, and a collection of memory.
  curator/teacher asked for this on repository issue 1698.
- **The pair is `start` and `stop`**, and not `wake` and `sleep`. The `waits` check of the audit
  reads `sleep` in a test as a fixed wait, so each importer would have met a finding.

## Figures and coverage

**A figure is absent where it could not be taken, and each read gives an `Option`.** A zero says
that work was looked for and none was found.

**Coverage belongs to the program that runs, so `Instrument` states it once at each start.** It has
three values. `Whole` counts each one that Nim makes, `Least` misses some, and `Absent` gives no
figure. `Gap` says why. Rejected: a coverage beside each figure, which repeats one fact in each
cell.

**Each counter must rise once under control before its zero is believed.** That is a rule of
pga_benchmark. So a build whose linker or allocator hides a count says so by itself, and no list of
builds is kept. Cost: one copy, one fill and one block at each start. The control counts in the
block of its own thread, which then goes back. So another tally that measures already sees none of
it, but the time of the start stands in its frame.

**The time of the processor tells work from wait, and one thread from many.** Two stages of
curator/knoller both read as slow. One waited for the compiler, and the other worked on each core.
The figure is that of the whole process, so it holds each thread, as the copies do. A program that
this one starts has a clock of its own.

- A start asks for it, with counts or without. The kernel sums the threads at each read, which takes
  0.16 µs, against 0.02 µs for the clock (2026-12-25). So one stage takes 0.35 µs more. Rejected: to
  take it with each count. A stage with counts would then cost 3.7 times as much, and one importer
  asked for it.
- Rejected: `cpuTime` of the standard library. It reads the thread that asks alone, so a stage whose
  work runs in a pool reads as idle.
- Cost: beside a thread that works, a stage that waits reads as work. Read by hand on 2026-12-26, in
  five runs of a stage that slept 20 ms. Alone it took 0.03 ms of the processor, and 16.7 ms beside
  such a thread.
- Cost: Linux alone. A page has no such clock, and nobody ran the import on Windows or macOS.
- Verified by `test_clock.nim`: two threads work 20 ms each by a second clock, and the figure holds
  both. While another program works, the figure stays below the time that passes.
- Verified by `test_tallies.nim`: the random programs hold it against the model, in every second
  program.

**A stage that is only counted has no figure.** `count` reads no clock, so a time of 0 would be a
claim that nobody checked. Each sum leaves such a reading out too. A stage that neither ran nor was
counted reads 0, which is true.

Verified by `test_measures.nim`, `test_tallies.nim`, `test_counters.nim` and
`test_counters_page.nim`.

## Readings

**Every figure is the difference of two reads of counts that only rise.** A stage opens with one
read and closes with one. A unit does the same over all stages.

**A unit that opens or closes inside a stage splits that stage first.** So the own amounts of each
row, with the rest, always sum to the whole. pga_visualiser once read a sum that was larger than its
rows, and nothing said so. Rejected: a stage charged only where it closes. An act that ended inside
it then held more than it took.

**What no stage holds is called the rest, and never the browser.** pga_visualiser found that each
step of its page with no row read as the share of the browser. `ms_browser` holds only the time from
a message that is posted in the frame until the engine hands it over. Cost: a script that no stage
names, and that runs between the two, counts in that share too.

- The type of that share says only that a browser gave the figure. A `Coverage` for it would say
  `at least` or `whole`, and it is neither, so the doc of the field says `at most`.
- A layout that a stage forces counts in that stage, and not there.

**Four units cover the types of project**: a frame, an act, a run and a batch of calls. An act has a
reading of its own, and its stage is also a row of the frame around it. A batch exists since a clock
cannot read one call.

**A batch can take the name of its operation, and a sum by name then takes the batches in which it
ran (#1788).** The name is a stage inside the batch, so its row holds the batch and one read of the
clock. The median over batches of any operation gave pga_benchmark 18.0 ns for a call that takes
6.3 ns.

**A sum by stage leaves out each act and each batch in which that stage did not run.** Both bear the
name of what they do, so one of another name says nothing. A frame and a run take whatever comes, so
a frame without the stage had no such cost, and counts with 0.

- Rejected: a name that each batch must have. A program with one operation needs none.
- Cost: `as_ran` has two defaults, by the unit.
- Cost: a batch inside a stage of that name counts for the name too.

**Each batch belongs in a marked routine of its own.** gcc judges a loop by the whole routine around
it. Each check that Nim writes after an index is a jump that lowers its estimate of the code below.
After some batches, a loop counts as cold there, and gcc divides where it shifted before.

- Assumed: that estimate is the cause. The divisions go with `-d:danger`, `--panics:on` or one
  routine for each batch, and nobody read the estimate itself.
- `{.apart.}` on the routine holds with `-d:lto` too, which else puts it back into its one caller.
- Verified by `test_inspections.nim`: the loops of six batches hold no division in six marked
  routines, and those of twelve batches hold some in one.
- That starts at the eighth batch of one routine, with gcc 13.3.0. It started at the fifth while Nim
  looked at its flag after each stage that opened or closed (2026-12-28).

**Each unit closes by a number of its own, so units of one name can overlap.** Two keys can come
before one paint, and a run can hold another run. Rejected: a unit that closes by its name, where
the second one took the place of the first, and its time was lost.

**The frame has a place of its own, and eight acts, runs and batches can stand open beside it.** One
more pushes the oldest act out, since an act may never end. A run or a batch ends as its body does,
so it keeps its place. A unit that finds no place opens nothing. Rejected: the oldest unit of any
kind, which was the run around eight such acts.

**Stages nest, and no stage can wait.** They close from the newest back. So a stage that holds an
`await` would take in the stages that open meanwhile, and acts serve such work. Rejected: a stage
that names its parent, since each caller would then hand it on.

**Readings stand in a ring of flat floats, and a form is built only where somebody asks for one.** A
page with 10 stages keeps 2,408 bytes for each frame, so 1.16 MB for the 480 frames of the default.
The first start makes all of it, so an importer that never starts tallier pays none.

**Whole times stand apart, for the newest 2,048 readings of each unit.** The curve of pga_visualiser
covers 17 s and its rows 4 s, so one ring for both would take 11.4 MB for its 24 stages. The times
of one unit take 16 kB. A page of ricysoho streams a text, and each word is one act. Its short
sample has 89 words, and only 64 acts keep their rows.

- Rejected: a curve of one name. An act that comes that often pushes the rows of the others out
  too, so it takes a `Tally` of its own either way.
- Cost: 43 kB for a tally of 10 stages, which holds 1.79 MB in all. Its start took 4.99 to 5.31 ms
  in Node, and 4.91 to 5.11 ms before, over five runs in turns on 2026-12-25.

**The importer sets how far back each unit reaches, and tallier holds defaults alone.** `keep` takes
one unit, its rows and its times, and the next start makes its lists so long. The Architect asked
for this, since a bound in tallier costs each importer a request.

- Rejected: a define for each bound. It holds for every tally of a program, where the tally of a
  person and that of a stream need other bounds. It also bounded frames alone at first.
- Two bounds stay, since a row takes 2.4 kB with 10 stages and a time takes 8 bytes. Times reach as
  far as rows at least.
- A sum takes each reading that stands with its rows. Rejected: 480 as the default of `count`, which
  would leave out what an importer chose to keep.
- `READINGS` and `TIMES` name the defaults, and curator/teacher bounds its own lists by them.

**The ring lies by column, and tallier takes the sums.** The panel of ricysoho draws from 2,048
frames. In Chromium, 30 means over all of them take 0.49 to 0.56 ms. They took 1.1 ms where one
reading followed the other. The 2,048 times took 0.88 ms one by one, and take 0.02 ms in one pass.
One form takes 0.15 ms, so a panel builds one form and never a form of each frame.

**A sum also takes the rest, and the share of the browser (#1751).** Both are figures of a reading
that no stage holds. pga_visualiser shows the median of each over 480 frames, which only 480 forms
gave before. The rest reads one cell more for each stage. With 12 stages in Chromium, its median
over 480 frames takes 0.09 ms, and 480 forms take 118 ms.

- The rest has a loop of its own, so no other sum pays for it. A mean of one stage takes 0.77 µs
  compiled, as before.
- Rejected: a column of its own for the rest. Each frame would then pay for it, also where no panel
  asks.

**No sum sorts, and none makes a block.** The sort of the standard library makes a block each time,
which the count of Nim would show as one of the program. A median splits its values until one is
left. `shares` counts each reading at the highest mark that it reached. In Chromium, a median over
2,048 frames takes 0.07 to 0.10 ms, and took 0.22 to 0.23 ms with the sort. Cost: a list made
against the choice of pivot takes a pass for each value.

**A sum can take the readings alone in which a stage ran, or slow ones alone.** A stage of 4 ms in
one frame of ten else reads a mean of 0.4 and a median of 0, as pga_visualiser found.

- Verified by `test_tallies.nim`: 60 random programs of 160 steps each equal a plain model of them,
  in each frame, act, run and batch. The model is a list of events, and the clock is simulated. It
  holds the times, the copies and their bytes, the calls, the calls over the limit and the longest
  call. Units overlap in it in each order. The same suite runs on both targets.
- Verified by `test_readings.nim`: each sum equals that of a plain list, for each choice of
  readings. The ring turns over more than five times.

## Counts of a compiled program

**The linker sends each call of nine routines of the C library through a wrapper here.** They are
`memcpy`, `memmove`, `memset`, the three of them that check room, `malloc`, `calloc` and `realloc`.
Nim exports each wrapper by its C name, so the project holds no file of C.

**The checked forms matter: gcc of Ubuntu turns them on by itself.** It sends each copy whose size
is known only at runtime to `__memcpy_chk`. The trial on repository issue 1698 did not wrap it, and
missed 100,000 of 100,000 such copies. Verified by `test_counters.nim`, which holds that case.

**A stopped wrapper adds no instruction in a release build of gcc.** It jumps through a pointer that
holds the real routine, as the stub of the linker did before it. A wrapper that asks a flag costs
more:

| Program, without the import | Wrapper that asks a flag | Wrapper that jumps through a pointer |
| --- | ---: | ---: |
| Copies 4,000,000 short texts, 28.2 ms | ×1.10 to ×1.11 | ×0.99 to ×1.01 |
| Parses 48,000 JSON objects, 31.5 ms | ×1.03 to ×1.04 | ×1.00 to ×1.04 |

- Each value is the median of 31 or 41 pairs, run in turns, and each cell holds four takes. The
  program against itself read ×1.00 to ×1.01.
- Callgrind counts 11,023 instructions more with the import, all at startup, among 1,199,124,561.
- Verified by `test_valgrind.nim`: 20,000 rounds through all nine routines run the same instructions
  with the import and without. With the flag put back in any of four wrappers, that test failed.
- The build decides it. Callgrind counted one round under six builds, by hand:

  | Build | Instructions of one round | More with the import, stopped |
  | --- | ---: | ---: |
  | gcc, `-d:release`, `-d:danger`, `--opt:size` or `-d:lto` | 844 to 956 | 0 |
  | clang 18.1.3, `-d:release` | 841 | 8 |
  | gcc, with no optimiser | 1,342 | 277 |

  A review counted 2 more for `-d:danger` with `-d:lto` on an earlier head, and this one reads 0. So
  only the build that `test_valgrind.nim` drives is held.

- Cost: C sets the pointers as the program loads, so the module declares nine prototypes in C.

**A wrapper does what the program asked for, also while an exception flies.** Nim holds an exception
in a flag, and leaves after each call that finds the flag set. A `finally` that calls nothing that
can raise runs with the flag still set, and so can a destructor. A wrapper that looks at the flag
counts there, leaves, and never makes the copy, the fill or the block. The routines that keep a
stack would leave with their lock held, so the next thread would wait for good.

- **Each routine that runs under a wrapper is `quirky`**, which is the pragma of Nim that takes the
  check out. Either side of a call is enough, so a routine that lost its pragma alone breaks
  nothing.
- **Sizes are cast, and their sums wrap.** A check would cost each call, and one that failed would
  raise in the program itself.
- **A block counts once the C library gave it.** A program that asks for `high(csize_t)` bytes gets
  no block and no error. Two such sizes in one sum made the next stage raise an `OverflowDefect`.
- **A trace gives back the last error of the system.** The kernel can refuse it pages, and a program
  can copy between its own call and its read of `errno`.
- **A child of `fork` opens the lock of the stacks.** Another thread can have closed it at that
  moment, and does not live in the child. Before, 12 of 600 children waited for good. The module
  gives its handler as it loads, since a handler of the program can copy, and runs in its turn.
  Cost: each program that imports tallier runs that handler in each child.
- Verified by `test_counters.nim`, under four builds: each of the nine routines counts and works in
  a `finally` while an exception flies. The exception then arrives.
- Verified by `test_targets.nim`: three threads make 12,288 copies so, from 4,096 stacks, and the
  trace names each one. The table of stacks grows while an exception flies. The program also asks
  for refused blocks, and calls as deep as Nim lets it. Each of 600 children copies twice and ends.
- Only `--exceptions:goto` has such a flag. It is the default of Nim in C with ARC, ORC and
  atomicArc. `-d:danger` read right even without the pragma.
- Cost: a trace needs a stack of 8,192 bytes, so a handler of a signal on one of 4,096 dies. Counts
  alone run there.
- Cost: with `--tlsEmulation:on`, a thread that C made dies as it counts. Read by a review,
  2026-12-28.

**A destructor can open and close a stage, also while an exception flies.**

- **A stage puts the flag away while it opens or closes**, and gives it back. Each routine below it
  then runs whole. Rejected: `quirky` on each of those too, since a new one without it would stop
  the counts of its thread for good.
- **Each routine that opens or closes holds `enforceNoRaises`**, so Nim looks at no flag after it.
  Else it left the destructor once the stage was open. The work of the stage was lost, and the stage
  took 50 ms of later work.
- **A sum leaves the flag as it is.** It gives its value out of a `try`, and Nim writes a copy of
  the flag back after such a `finally`. Rejected: the flag put away there too. That copy said that
  nothing flies, so the program went on past its own `raise`.
- Cost: Nim leaves a destructor after each `try` too, and a stage holds one. So what a destructor
  does after a stage or a sum is lost, as after any call that can raise.
- Verified by `test_flights.nim`: 12 uses of a tally in the destructor of an item in a list, with
  the tally on and off. Of the faults planted one at a time in the lines above, 21 turn a test red
  and none stays (2026-12-28).

**Allocations need a flag of the build.** Nim takes its memory from the system by itself, where no
wrapper stands. Without a flag, both measures are absent.

| Flag | A list of a million numbers, added one by one | Coverage | Allocator |
| --- | ---: | --- | --- |
| `-d:nimAllocStats` | 1 block | at least, with no bytes | the one that ships |
| `-d:useMalloc` | 25 blocks | whole, with bytes | that of the C library |

- Cost: `-d:nimAllocStats` slows each block, also while tallier is stopped, since Nim raises one
  number for all threads by an atomic add. So no build that ships takes it, and nor does one whose
  times a person reads. curator/knoller found it: one run of its own took ×1.51 on 4 cores (#1736).

  | 5,000,000 short texts for each thread | Neither flag | `-d:nimAllocStats` | `-d:useMalloc` |
  | --- | ---: | ---: | ---: |
  | 1 thread | 70 and 60 ms | 139 and 106 ms | 80 and 77 ms |
  | 4 threads | 161 and 132 ms | 1,389 and 1,130 ms | 175 and 169 ms |

  Each cell gives the slowest of five runs, then the middle one. They ran in turns on 4 cores beside
  other work, 2026-12-28. Tallier was absent.
- Nim counts each new block, and no block that grows. Its collectors, as that of `--mm:refc`, take
  memory past that count, so allocations are absent there.
- Cost: the count of Nim sits in a private field, so a cast reads it. `test_counters.nim` holds the
  field to a known count of blocks.
- That count belongs to the whole process, and tallier takes its own blocks off by their number.
  Rejected: the growth of the count over each stretch of its own work, which hid blocks of other
  threads. So tallier makes blocks only at a start.

**Memory held comes from the allocator of Nim, for the thread that asks.** Each thread has a heap
of its own, so the figure is whole only in a build with no threads. One read takes about 1 ns. It
names a state that a program keeps and nobody reads, which curator/teacher planted: 30.0 MB over 200
frames, against 16 bytes without the fault. Under `-d:useMalloc` nobody knows it, so it is absent.
The storage of a tally is left out, and comes back as that tally dies.

**Each thread counts in a block of its own, and a read sums the blocks.** So no count races, and a
stage that waits on its threads holds their work. A thread keeps its block for good, so each one
past the 63rd of the whole run shares the last block. Where such a thread starts a tally, its
control can take counts of the others off.
Rejected: one atomic count, which took 8 ns for each copy while counting, and this takes about 3 ns.
Cost: the work of a thread in the background falls in the stage that the main thread has open.

- Verified by `test_valgrind.nim`: copies, their bytes and blocks equal those of DHAT for four
  works.
- Verified by `test_counters.nim`, under four builds: 70 threads lose no copy, and a thread loses no
  block while tallier works. Each of the nine routines counts once, with its bytes.
- Verified by hand with clang 18.1.3 and with the C++ backend, 2026-12-24: the counts are the same.
- Verified by `test_targets.nim`: the import compiles to C for Windows and macOS, where
  `counters_absent.nim` gives times alone. Nobody ran it there.
- Assumed: the C library is glibc. musl holds no `__memcpy_chk`, so a program that links it fails at
  the linker, with the name `__real___memcpy_chk`. Nobody asked for musl yet.

## Counts of a page

**Each routine that tallier counts on a page is replaced at the start, and put back at the stop.**
Such a routine makes a copy, a typed array or an element, or it reads a size. So a stopped page runs
its own routines. Rejected: a wrapper that stays and asks a flag, as the page would pay it always.

**A wrapper goes only where it stands on top.** Another script can put a wrapper of its own there,
as a second import of tallier does. To put the old routine back would then take that one away. So
the lower wrapper stays, and hands each call on until a later stop finds it on top.

**A start asks each wrapper that stayed whether calls still reach it.** It calls the routine once,
on an object that no page shows. Where the call arrives, that wrapper counts again. Rejected: a new
wrapper at each start, which left calls 130 deep after two scripts took 60 turns, against 10 now.
Cost: the other script counts that call, as it counts each call of the control.

**Each wrapper has a number, and answers for that number alone.** The call makes its object first,
and `createElement` is a wrapper of tallier too. Without numbers, that one said yes for each other.
A wrapper that another script threw away alone then stayed away, and its counts read 0.

**A copy counts once, with all that it holds.** `nimCopy` calls itself for each part, so only the
outermost call counts. One copy of the lace on repository issue 1698 moves 1,048,576 bytes, so the
bytes count beside it. They are a defined count: 8 for each number, flag, reference, character or
member of a set, and the real length of a typed array. No engine gives its own.

**A read of a size counts, since it can force a layout.** It does so only where the page wrote since
the last read, so the count is an upper limit of layouts. curator/teacher asked for it, and read 14
of them in a frame with that fault, against 0 without it.

**The time of those reads is the layout that they forced.** dance_ontology missed that figure
(#1698). Its slowest stage put the focus back, and each count there was 0. In Chromium, 58 calls on
a page that had just changed took 254 ms in all. The same calls on the page as it stood took 0.2 ms
(2026-12-25). So the time tells what the count alone cannot.

- Rejected: `forcedStyleAndLayoutDuration` of a long animation frame. It names a script and no
  stage, and stands only for a frame past 50 ms.
- Cost: two reads of the clock for each read of a size, so 0.3 to 0.6 µs more in Chromium.

**Each call that needs layout by itself counts as such a read (#1845).** Those are `focus`,
`select`, a scroll, `innerText`, a hit test, the box of a shape and most calls of a selection. Each
one was tried in Chromium on a page that had changed. Those that took no time there are not listed,
as `innerWidth`, `setSelectionRange` and `animate`. So a write of `scrollTop` counts too.

- **The call that moves the focus runs handlers of the page inside.** So tallier reads a size right
  before it, and times that read alone. Rejected: the time of the whole call. A handler that held
  the page for 20 ms then read as layout. The drive holds eight such calls.
- **A selection moves the focus only where it lands in a part that a person can edit**, and that has
  no focus yet. Any other call of it runs no handler, so tallier times that call whole.
  - Rejected: a read of a size before each of them. It forced a layout for calls that need none, as
    those of an editor that puts its selection back. The drive holds six calls that move nothing.
- **An element that has the focus already forces nothing**, so tallier reads no size there. Else the
  page would lay itself out for tallier alone. Cost: it does so where an element takes no focus, as
  a disabled button or one that no style shows. That call then holds the layout of the next read.
- Cost: the time of a computed style escapes. The page reads `width` from the object that
  `getComputedStyle` gave, and that object holds each value as its own. Rejected: a stand-in for the
  object, since routines of the browser refuse one.
- Cost: a read of a size before a computed style adds a layout, where the style needs none. Read by
  hand on 2026-12-26, in Chromium 159, on 20,000 rows of new widths. A colour took 24 ms, and 86 ms
  after such a read.
- Cost: calls that few pages use escape, as `showModal`, `execCommand` and `visualViewport`. A read
  of `innerWidth` in a frame forces layout of the page around it, and escapes too.
- Assumed: Firefox and Safari force layout at the same calls. Nobody tried them.

**Memory held is absent on a page.** The figure of Chromium stood still in a trial, unless a flag of
the browser asked for it, and one read then took 3.3 µs. So a drive that sets the flag reads
`performance.memory` itself.

**Elements that markup makes count once, by what the page then holds.** Three routines make many at
once: `innerHTML`, `cloneNode` and `insertAdjacentHTML`. An element of its own kind can make
children meanwhile, which count one by one. So the larger of the two counts stands. Shadow roots,
`setHTMLUnsafe` and fragments of a range count the same way.

**An insert walks only the elements between its old neighbours.** Rejected: a count of the whole
page before and after. In a page of 100,000 elements, 100 inserts then took 242 ms, against 0.4 ms.

**A callback can move elements as a new one joins the page.** Where a neighbour left its place, the
insert counts nothing but what the callback made one by one. Cost: an element that takes older ones
in counts them as made, since nobody can tell them apart. So one odd case reads too many.

**A typed array still names its real constructor**, so `constructor` differs from the global name
while tallier counts. Rejected: a wrapper in the prototype too. `slice` then took 1.2 times as long
in Node, and went on so once the prototype was put back.

**The wrappers are written in Nim, and bindings of one line cross to the page** (Article II.9).

**Counts slow a page, so a reader can ask for times alone.** In Chromium, 100,000 copies of a small
object took 6.2 ms, and 20.8 ms while counted. One copy of 30,000 points took 1.8 ms, and 2.8 ms.
`start(is_counting = false)` replaces nothing.

- Verified by `test_counters_page.nim`, for each shape of value, and that each routine stands again.
  It also holds the counts beside another script that wraps the same routines.
- Verified by driven check in Chromium: a stage that makes 13 elements in five ways counts 13. One
  that reads six sizes and writes one place counts seven. Thirteen ways to make elements by markup
  and by clones count each one once.
- Verified by driven check in Chromium: each of the 58 calls counts once. Each one but
  `getComputedStyle` tells the layout that it forced, and that time is a part of the act around it.
- Verified there too: the work of a handler of `focus` stands apart, and a second focus tells 0.
- Verified by driven check in Chromium: two scripts that take 60 turns count each element once. A
  script that wraps only the write of `scrollTop` keeps its wrapper as tallier stops.

## Routine behind each count

**A reader can ask at the start for the routine behind each copy, fill, block, element and read of a
size.** Four faults of pga_visualiser and one of ricysoho needed that name, and a count with a stage
did not give it. `callers` gives the counts of each routine, with two that called it, as the probe
of pga_visualiser printed them. The counts of all callers sum to the count of the measure.

**It is off by default, since each count then reads the stack.** So a time beside it says nothing
about the program.

| One small copy | Compiled | Node | Chromium |
| --- | ---: | ---: | ---: |
| Counted | 0.01 µs | 0.13 µs | 0.19 µs |
| Counted and traced | 1.1 to 1.7 µs | 13 to 16 µs | 16 to 24 µs |

A count that nobody traces pays for one test. gcc spends 21 instructions on it in place of 20, and
clang 22.5 in place of 21. Measured by callgrind on copies of 20 texts, 2026-12-24.

**In a compiled program, the unwinder of the C library reads the stack.** It rests on a table that
the compiler writes for exceptions, so no flag is needed. Names come from the table of symbols in
the file that holds tallier, once a reader asks. The kernel says which file that is: the program, or
a library that it loaded. Rejected: the address of the caller alone, which names a routine of the
runtime for most copies of texts.

**On a page, the engine hands over the frames, and tallier keeps the names alone.** Rejected: the
text that the engine writes by itself, whose places took 22 µs for each count. Tallier sets a
routine of its own on `Error` for that one read, and then puts back what the page had. Where the
page locks it, nobody is named, since the text could then hold anything.

**The table of stacks grows, so each count keeps its name.** One run of knoller over its own source
made 41 million copies. With a table of 4,096 stacks, 53% of them stood with no name, and with this
one none does. One traced copy takes 0.88 µs either way (2026-12-25). The kernel gives the pages, so
no count of the program holds them. Rejected: a bound that the importer sets, since nobody knows it
beforehand.

- Where the kernel gives no more pages, a stack that has its place keeps its name, and a new one has
  none. Verified by `test_targets.nim`, whose program takes its own memory away.
- One read of the callers sorts the stacks, so those of one caller stand together. Rejected: a walk
  over all callers for each stack. One read of 100,000 stacks with 31,263 callers took 23 s so, and
  takes 0.23 s now (2026-12-28). Rejected: a table of callers, whose modules made a page that asks
  for them 27 kB larger.

**The trace serves a pool of threads, and no tally belongs to several.** curator/knoller missed
stages inside its pool (#1698). The trace names the routine on each thread, and a pool of one thread
gives the time of each kind of job. Rejected: a tally on each thread, whose readings are added up.
It would need a lock at each start and a clock of its own, and no project needs it yet.

**One trace stands at a time, and it has a number.** Its stacks stand in one table for all tallies,
since a wrapper cannot tell which of them asked. Each tally keeps the number of its trace, and gives
no callers once another trace began.

**The names are those of the source.** Nim spells `∧` as `XE2X88XA7_` in C and as `HEXE2HEX88HEXA7`
in a script. `routines.nim` reads both back. It passes by each routine of the runtime and of
tallier, and each hook of a type. The routine that called such a one stands there. The runtime is
`system`, with the private modules that `system` imports, as the one that writes a number into text.

- Cost: a routine that the compiler put inline stands in no stack, and nor does one whose last act
  is the call. Its caller is then named.
- Cost: a routine with a name of its own in C, by `exportc`, has no module, and a compiled program
  passes it by. A page shows it.
- Cost: gcc merges routines whose code is the same under link-time optimisation. The file then gives
  two names for one address, and tallier shows one of them. Seen in a trial of five builds.
- Cost: tallier reads 24 frames. Where more routines of the runtime stand between, as in a deep tree
  copied in a debug build, the count has no name.
- Cost: a library names its own routines alone, and passes by those of the program.
- Cost: the compiler spells a few names alike, as a setter `bar=` and the operator `|=`. The header
  of `routines.nim` lists them, with the name that each one reads as.
- Cost: each stack takes 300 to 600 bytes until the next trace begins, so trace one act, and no
  whole day. Its place takes 224, and a quarter of the table or more stays free. The memory of a
  program grew by 310 bytes for each of 3,008 stacks, and by 586 for each of 100,008 (2026-12-27).
- Cost: a script grows by 10 kB before any tool shortens it, from 115 to 125 kB in one trial.
- Verified by `test_callers.nim`, on both targets: a routine, an operator, an instance of a generic
  and a closure each stand behind their copies.
- Verified by `test_pages.nim`: a trace leaves the settings of `Error` as they were, and a page that
  locks them gets no wrong name.
- Verified by `test_targets.nim`: the names stand in each of five builds, among them link-time
  optimisation, C++ and a build for a debugger. They stand in a library too, and a stripped program
  names nobody.
- Verified by `test_threads.nim`: 70 threads copy, and each copy stands behind its routine.
- Verified by driven check in Chromium: elements name a routine of Nim, and one of TypeScript.
- Assumed: Firefox and Safari write `name@place`, as their documents say. Nobody tried them.

## Frames of a page

**`follow` runs a loop of animation frames of its own while tallier measures.** So a page that draws
only on demand reads as one that draws in each frame does. A frame in which the page was hidden
gives no reading, since the engine then stops its frames. One loop follows each start, however often
a panel calls `follow`.

**The longest script that the engine reports stands beside each frame.** It comes from long tasks,
long animation frames and event timing, as in the panel of pga_visualiser. A script with a name
stands before a longer one without.

The sums of long tasks and of named scripts stand beside it, so a reader sees how much has no name.
An engine that reports no such task gives no sum, and never 0. The code is a copy of that of
`diagnostics.ts` in pga_visualiser, until that project imports this one. Cost: a script under 5 ms,
a move of the pointer and a turn of the wheel get no entry, so they have no name.

**A page with a loop of its own can close its frames itself (#1752).** `follow` closes a frame in a
callback of its own. A page whose loop ran before `follow` has its callback before that one, and its
work then lies whole in one frame. It reads there as a long task and as a script, beside its stages.
So `follow(is_closed_by_page = true)` leaves the close to `frame`, the first act in the callback of
the page. The tally itself runs the rest of `follow` as each frame opens, which adds 1 µs to it.

- Rejected: a second callback of `follow`, which only asks when the engine painted. It must run
  after that of the page, and nothing holds that order.
- Cost: a page that draws only on demand then reads each wait as one long frame, so it takes plain
  `follow`.

**The callback that closes a frame is told apart by the clock.** Its work stands in the stages of
the page, so tallier leaves it out of the scripts. A reading of the clock at the close lies inside
that callback alone. A later microtask says whether the callback took a step of the clock at all.
Rejected: each script that starts with the frame. After a short callback of the page, that left out
another script of 60 ms in 23 of 48 frames.

**A long task that starts with its frame belongs to the frame before it.** The task that draws a
frame starts just before that frame opens. The clock of Chromium moves in steps of 0.1 ms, so both
often read the same step. The work of the page then read as a long task in 6 of 12 frames that it
held for 60 ms. Cost: another long task that starts in the step in which a frame opens goes untold,
but its script keeps its name.

- Verified by driven check in Chromium: the page holds 12 frames, and then another script holds 12.
  The first ones show no long task, where the page closes them or `follow` started first. Each of
  the second ones names its script.
- Verified there too: the share of the browser goes to the frame that asked for the layout. A frame
  that opens twice before one paint gives its second reading no share.
- Verified by driven check in Chromium: 20 animation frames close 20 readings, also after a stop and
  a start in one task. A timer of 70 ms shows as `setTimeout`, and a press of 30 ms as `BUTTON#press
  click`. An act that ends three frames later holds the two whole frames between.
- Verified by `test_pages.nim`: the name of each kind of script, and the frame that it falls in. It
  also holds the share of the browser where its message comes late. Each reading keeps the clock as
  its last stage closed, so that share holds no stage.

**An act can run from the input to the painted frame.** `actPainted` begins at the time of the
event, and ends once the engine painted the next frame. ricysoho asked for it, since the script
alone does not show what a person waits for.

- Verified by driven check in Chromium: a key whose handler took 20.0 ms gave an act of 28.9 ms. Two
  keys before one paint give an act each, begun at its own key.

**A `Worker` of a page has a `Tally` of its own, and its reading crosses as a message.** `toObject`
makes a plain object, and `toReading` makes it a reading again. So one panel draws both threads by
the same code. Verified by `test_pages.nim`, and by driven check with a real `Worker`.

**`toObject` gives a reading to TypeScript as a plain object, where an absent figure has no key.**
Each key is written as text. Nim takes `ms_start` and `msStart` for one name, and writes a field
after a dot as it first met it anywhere.

## Inspection of one routine

**Inspect runs a program once under valgrind, and reads each instruction that ran.** Watch names the
stage and the routine. Inspect then gives the instructions of that routine, its bytes read and
written, and the line of C behind each one. It is a module and a command, and no part of the import.

**The reader follows calls in the trace, so no driver program exists.** `lackey` names no routine.
But each call stores its address of return, and each return loads it from the same place. So the
reader opens a routine at the one and closes it at the other. Rejected: a list of routines that a
program writes and drives, as pga_benchmark does. A person would write that list for each question.

- A routine whose last act is a call jumps there. Both routines stay open until the return.
- An error of C++ leaves routines with no return. The next call stores above their places, which
  closes them. Cost: a routine that was left holds the work until that call.
- Rejected: callgrind as the one tracer. It counts no bytes, so a copy that gcc writes inline shows
  nowhere. tallier uses it in a test instead, as a second opinion.

**Valgrind needs `--vex-guest-chase=no`, or some counts read too high.** It runs the second half of
an `a and b` before it knows the first, and `lackey` then lists both halves. Without the flag, 11 of
41 routines read 2 to 22 instructions too many in one program. Callgrind sets it by itself.

**The counts of a routine stand twice: alone, and with what it calls.** The rows of a reading have
the same two. Instructions of a shared library stand apart, since such a library can choose its code
by processor.

**Each line of C holds the instructions that it ran, inlined calls too.** So the lines of a routine
add up to its count, and a test holds that in six builds. A routine can stand inline in itself, and
then its outermost place alone counts. Debug data gives the lines, and changes no instruction.

- `--lineDir:off` stands last among the flags. Nim else names lines of its own source in the C, as
  `--debugger:native` has it, and no text of C then stands beside a count.
- Two files of C can each hold a body of one inlined routine, under one name. So a routine is known
  by its addresses, and its moved part by the file that the table of symbols gives for both.

**A shell runs the program, and carries its trace through a pipe with a name.** The program never
holds that pipe, so a process that it leaves behind cannot keep the reader waiting. The kernel tells
the shell when its reader dies, by `setpriv --pdeathsig`. It then stops the program and removes the
folder, also after a `kill -9` of the command. Cost: a command that dies while it still builds the
program leaves the folder in the place of temporary files.

- **The folder has a name of one length, whatever the id of the process.** The path of the program
  stands above its stack, so a longer id can move the stack. The C library then copies in other
  steps. Over ten lengths of the id, three of nine steps moved 2 to 19 of the 304 routines in the
  probes of glazier. They moved by 216 bytes read at most, and never in the code of the program
  itself (by hand, 2026-12-31). `test_inspections.nim` holds the name.
  - Cost: a `TMPDIR` or an environment of another length still moves them. So does the folder of the
    caller, which the shell gives to the program as `PWD`. Guard has walks of memory of its own, so
    its counts hang on none of this (Guard of counts).
  - The folders of a script and of a page keep the plain id, since no count there hangs on a stack.
- **Valgrind runs with no door for a debugger, by `--vgdb=no`.** It else makes three pipes in the
  folder of temporary files, and one that is killed leaves them there. The counts are the same with
  both. `test_inspections.nim` holds that a killed command leaves no file.
- **The reader waits by time, and never on the pipe.** Valgrind writes each line alone, and each
  write wakes a reader that waits on the pipe. So the reader sleeps 1 ms where a read gave little.
  An inspection of 22.9 million instructions takes 7.7 s so, and 18.9 to 19.9 s with a reader that
  waits on the pipe. That is three runs of each in turns, on 4 cores beside other work, 2026-12-28.
  - Rejected: both ends on one core by `taskset`, and a larger pipe alone. In a trial of the pipe
    by itself, they took 9.0 to 9.2 s and 8.1 to 8.9 s. A pipe with neither took 9.0 to
    10.8 s, and one with the rest 4.1 to 5.6 s.
  - Rejected: a file in place of the pipe, which holds 1 GB for 70 million lines of the trace.
  - Cost: no test holds the rest, since only its time would show it, and no count.
- **A line stands where it was read, and nobody copies it.** So the reader of a line takes a stretch
  of characters, and no text of its own. Cost: a line that is a text already takes 3 instructions
  more, as each one of the probe `readTrace` is.
- `--child-silent-after-fork=yes` keeps out what a child runs before it becomes another program.
- Any exit code gives the counts up to there, since a program can stop where its work is done.

- Cost: the counted build is not the one that ships, wherever `apart` keeps a routine from its
  caller.
- Cost: the trace does not say which thread ran an instruction. So `whole` takes in what another
  thread did meanwhile, and `own` holds. A call on a second stack shows it, and the command warns.
- Cost: valgrind writes a line for each instruction and each access, so an inspection reads about 3
  million instructions in a second.
- Cost: a routine of C that `longjmp` leaves holds the work until the next call, as in C++.
- Cost: `xorpd` on one float reads as an instruction on two, since its name says no more.
- Cost: only x86-64 is read, since the names of its instructions tell their width.
- Assumed: a program loads at one shift for all its code. The reader settles it by the first eight
  instructions of `_start`.
- Verified by `test_inspections.nim`: each routine of one program costs what callgrind counts, to
  the instruction. It holds a jump to a last call, recursion, a closure, an error, a library and a
  child process. Two routines are open as the program ends, and may read two more there.
- Nim drops a flag whose text stands in another one, as `-g` does in
  `-fno-guess-branch-probability`. So the flag for debug data names its format too, `-gdwarf-5`.
- Verified by `test_inspections.nim` too: a program that wants input, ends with an exit code, leaves
  a process behind, or loses its reader.
- Verified by `test_traces.nim`: each shape of call, over a trace written by hand.
- Verified by hand, 2026-12-25: counts agree with callgrind under clang, LTO, the C++ backend and
  `--mm:refc`. A review found the same under eight more sets of flags. The adding of 16 floats
  takes 42 instructions, as pga_benchmark measured for its own `+`.

**Arithmetic is counted where it runs, by kind.** The name of an instruction says what it works out,
and its widest register says how many results it gives at once. pga_benchmark asked for each kind
apart, since one transform agreed in products and lost in sums. Rejected: counts of the text of the
C, which that project takes by a reader of its own. gcc deletes some of what the text spells, and
that reader knows the C of one release of Nim.

- `fnmadd` takes a product off a number, so it counts as a difference, as that work does without it.
- Cost: a result that nobody uses counts too, as in a register that is half full, or one that a mask
  of AVX-512 leaves out.
- Cost: whole numbers, x87, floats of 16 bits, `dpps`, `rcpps`, `rsqrtps` and the work of a library
  count none.
- Cost: valgrind 3.22 knows no AVX-512, so a program with it stops there, and gives no counts.
- Cost: the machine decides the kind. gcc writes `a * 2.0` as a sum, and clang writes `a - 1.0` so.

## Inspection of a script

**The engine counts how often each block of a script ran, so tallier reads that count.** It is the
precise coverage of V8, which `node:inspector` gives, and nothing in the script changes for it. So a
line that copies a list a thousand times stands there with its count. Rejected: wrappers around each
routine, which would slow the script and need a parser of it.

**A line whose parts ran unlike is cut into them.** Nim writes the first statement of a branch
beside its condition, in a `case` over numbers and at the end of each loop. The line then showed the
count of its condition, so 10 copies stood where 1 ran.

**A shell runs the engine, as it runs a compiled program.** The kernel tells it when its reader
dies, and it then stops the engine and removes the folder. Cost: a command that dies while Nim still
compiles leaves the folder.

- Rejected: the time of each line. The optimiser of the engine moves it from run to run.
- Cost: the script runs in Node, which has no page. A routine that needs `document` fails there. The
  build holds `-d:nodejs`, so the code of a page under that switch does not run.
- Cost: the engine counts no block for the condition and the step of a `for`. In code that another
  hand wrote, both take the count of its line. Nim itself writes `while (true)` with a `break`.
- Cost: the engine gives its counts as JSON alone. `scripts.nim` reads it, and no `JsonNode` leaves
  that module.
- Assumed: Chromium counts the same, since it runs the same engine. Nobody tried it.
- Verified by `test_scripts.nim`: a loop, a branch that never ran, an operator, and work of a later
  turn. Signs past ASCII stand before the routines, since the engine counts units of UTF-16. Code of
  another hand ends its lines in two signs, and holds a function inside a function.
- Verified by hand, 2026-12-25: a routine that ran 30,000,000 times shows that count, though the
  engine optimised it. Node 22, 18 and 16 gave the same counts of one program.

## Cost of tallier itself

| Work | Compiled | Node | Chromium |
| --- | ---: | ---: | ---: |
| One stage, times alone | 0.07 µs | 0.20 to 0.26 µs | 0.35 to 0.37 µs |
| One stage, with counts | 0.13 µs | 0.7 to 1.0 µs | 0.79 µs |
| The same two, with the time of the processor | 0.42 and 0.48 µs | absent | absent |
| Two reads of the clock, by hand | 0.06 µs | 0.10 to 0.13 µs | 0.29 to 0.34 µs |

- The figures come from 10,076 stages inside one, as pga_visualiser opens two for each of its 5,038
  objects. The range is over two rounds.
- **Each walk of a stage ends at what is open and at what is taken.** With times alone, that loop
  takes 2.5 to 2.7 ms in Node. Rejected: a walk over all 8 places for units and all measures, which
  took 5.4 to 6.8 ms. Compiled, a pair of 21 runs read ×0.68, and ×1.08 with counts.
- Each start reads the cost of a stage, and gives it as `ms_stage`. So a reader can tell the cost of
  tallier from the cost of the program. A page reads it once for each kind of start, as below.

**On a page, a later start of the same kind makes nothing again, since a press of a person can start
a tally.** `curator/teacher` found that such a press took 17 ms, in
[its report (#1698)](https://github.com/mraxilus/delegations/issues/1698#issuecomment-8251294264).

| One start in Chromium, with the lengths of the default | Before | After |
| --- | ---: | ---: |
| First of a page, with times alone | 19 to 25 ms | 10 to 12 ms |
| First with counts, after that | 22 to 24 ms | 7 to 14 ms |
| First with a trace, after that | 15 to 19 ms | 5 to 10 ms |
| Second one of each of these kinds | 12 to 24 ms | 0 to 2 ms |
| Later one with counts | 11.0 to 11.4 ms | 0.3 to 0.4 ms |
| Later one with times alone | 6.0 to 6.1 ms | under 0.1 ms |
| Later one with times alone, after a change of `keep` | 6.7 to 7.0 ms | 1.4 to 2.3 ms |

- The first four rows give one start on each of 4 pages before, and of 10 after. The later rows give
  medians of 41 starts, or of 20 after a change of `keep` (Chromium 159, 2026-12-31).
- **A ring keeps each list whose length stays**, and only forgets its readings. Where `keep`
  changed, it makes the list anew.
- Rejected: a new list in an assignment. The script of Nim then copies each value once or twice.
  `test_pages.nim` counts those copies from outside.
- **Compiled, a list gives its block back before it takes another.** Nim else grows or shrinks it in
  its place, and the allocator counts nothing. A start beside a tally that measured then read -4
  allocations there, and a shorter `keep` gave no memory back (review, 2026-12-31).
  - Cost: under `--mm:refc`, the collector gives that block back later. So a tally that measured
    beside a much shorter `keep` read 17.8 MB less memory held (by hand, 2026-12-31).
- **A page keeps the cost of a stage for each kind of start:** times alone, counts, or a trace too.
  Cost: a figure from cold code. Over 41 starts it read 0.8 to 1.3 µs at the first one, and 0.7 to
  1.4 µs later, so no later figure is surer.
- **Compiled, each start reads that cost again.** The figure grows with each thread that counted,
  as 4 to 6 times after 63 of them (review, 2026-12-31). That read takes 0.3 ms with times alone,
  0.7 ms with counts, and 2.1 to 2.5 ms with the time of the processor. Each is a median of 41
  starts with three stages (2026-12-31).
- Rejected: a quarter of the stages for that read. A first start took 2 to 4 ms less, but times
  alone then read 0.6 to 1.6 µs, where they read 0.3 to 1.0 µs. No figure tells which one is right.
- **Four starts at most look for the step of the clock**, each in up to 200,000 reads. A clock that
  stands still takes them all, and never shows a step. Without a bound, each press that starts a
  tally makes them again, as [`curator/teacher` found
  (#2254)](https://github.com/mraxilus/delegations/issues/2254).
  - Where no step shows, no start looks for the cost of a stage, since none can show.
  - Those reads take 9 to 12 ms in Node and 24 to 32 ms in Chromium 159. So one search can end
    inside one step of a coarser clock, and a later one can still find it.
  - Of 200 searches in Chromium 159, each found a step of 16.67 ms, and 156 a step of 33 ms. Of 150
    searches, 39 found one of 100 ms. So four of them miss it in 30% of tallies (2027-01-01).
  - Rejected: a search at the first start alone. It lost the step of 33 ms for good in 4 of 10
    tallies (review, 2027-01-01).
  - Cost: a page whose own drive holds its clock pays for four searches, where Guard pays for none.
- Rejected: lists that only grow, so that a change of `keep` makes none. Somebody who keeps fewer
  readings would then get no memory back.
- Unmeasured: Firefox, whose clock steps 1 ms.
- **A stage copies nothing on a page.** Rejected: a walk over the open units by the item of a `for`,
  which copies each one, so that a stage took 1.55 µs. Tallier hides its own work from its counts,
  so `test_pages.nim` counts copies from outside.

## Guard of counts

**Guard counts a program again, and tells each count that rose above its baseline.** The importer
marks what it holds, and a test calls `guard`. A count is exact, so a test can gate on it, where a
time moves with the machine (Article VII.10).

**The code of the program itself takes no band.** Over 124 routines and nine sets of processor
features, none of its counts moved. Cost: a routine that reads an address, a time or a random number
moves by itself. A table with addresses as keys read 1,224 or 1,237 instructions, by the size of the
environment.

**The work inside the allocator of Nim stands apart, and its calls are held in its place.** That
work hangs on each block that the program took before. A routine that adds 20 numbers to a list read
3,159 instructions alone, and 1,477 beside a neighbour that did the same. Without that work, it read
772 both times. Rejected: one run of the program for each routine, since no one can tell which
set-up each of them needs. Cost: a larger block shows only by the bytes that the program writes.

**A walk of memory counts in the program itself, by plain routines in place of nine of the C
library.** Guard has the compiler import `walks_tallier.nim`, whose routines carry their names of C.
So the linker finds `memcpy`, `memcmp`, `strlen` and their kin there. A copy, a fill and a
comparison take 64 bytes in one step, then 16 or 8, then the last word. A search for a part takes 8,
and the others take one. The work of each hangs on what it is given, and on no address.

- **The C library reads by place.** Its `memcmp` takes a short text in one step of 32 bytes, and in
  smaller ones right before the end of a page of memory. So
  [`readModule` of glazier (#2218)](https://github.com/mraxilus/delegations/issues/2218) read
  648,032, 619,112 and 590,672 bytes there, in three orders of its imports. It did the same work
  each time. With these walks, it asks the library for nothing, and each count is equal.
- **A longer copy or search shows in each count of its work now**, the dearest call among them.
  Before, it showed in the bytes of the library alone, and their band could hide it.
- **A long walk by call reads less than the loop that it can replace**, as the root curator
  [asked for (#1698)](https://github.com/mraxilus/delegations/issues/1698#issuecomment-8269632400).
  Over 4,096 bytes, a copy takes 795 instructions and its loop 1,286. A fill takes 547 and 646, a
  comparison 2,093 and 3,081, and a search 3,418 and 4,737.
  - Over numbers of 4 bytes, a copy reads less from some 100 bytes on, and a fill from some 500. A
    shorter one reads at most 28 instructions more, since a call costs some itself.
  - Cost: with `-march=x86-64-v3`, the loops of that copy and that fill take 647 and 327.
- **A search for a byte stops at its match**, since C lets its size pass the end of memory there.
  Cost: it takes one byte in a step, so such a search weighs some three times as much as by words.
- **The module has the name of tallier in its own**, since the import puts that name into each
  module of the program. As `walks`, it broke a program with a module or a constant of that name.
- **A library that the program links walks by these routines too**, so the copies of zlib in
  glazier count in the program. Hidden from it, four counts of glazier moved with 16 bytes more in
  the environment, and none does now.
- Rejected: no finding where those bytes rise alone, as #2218 proposed. A record that grew is copied
  by the same instructions and the same calls, so its longer copy would hide.
- Rejected: a wider band, as
  [`rictaigau` proposed (#2223)](https://github.com/mraxilus/delegations/issues/2223). Its case
  moved by 3.2 bytes for each call, and that of glazier by 5.1. So nobody knows a width that holds.
- Cost: they take more instructions than the library does, so a loop beside them weighs less. Those
  of `readModule` grew by 6%. Those of `addFrameEqual` grew from 2,571 to 43,569, since it does
  little but copy, and no count of instructions held a copy before (2027-01-01).
- Cost: the C library itself walks by its own routines still, as where it writes a file. So nine of
  the 21 probes of glazier moved by up to 351 bytes among four processors, and the band stays.
- Cost: a program that defines one of these routines itself links no more.
- `inspect` counts the library that ships, since a person reads there what a routine costs.
- Verified by `test_walks.nim`, against walks of one byte after other. Runs of 76 lengths, up to 141
  bytes, stand at each place of a word, and end where nobody may read on. Of 42 faults planted one
  at a time, 37 fail it, and five give the same results (2027-01-01).
- Verified by `test_guards.nim`: one text at two places of a page, a processor without AVX2, a
  linked library, and each walk against its loop.

**Bytes in any other routine of a shared library take a band of 160 for each call.** Such a library
picks code by processor, whose registers can pass the end of a copy by their width. Over 124 calls
of 1 to 70,000 bytes, the bytes moved by up to 128 for each call, whatever the size. The rest is a
margin. Instructions there moved by up to 95%, so nobody holds them.

- Rejected: a band of 5%, which hid a copy that grew from 95,300 to 100,000 bytes.
- Cost: another version of the C library is untried.

**Three figures tell a slow call from a slow routine: the first call, the middle one and the
dearest one.** One key press in ten that does more work leaves the middle call as it was, and a
person feels it. [The guard for pages (#1951)](https://github.com/mraxilus/delegations/issues/1951)
asked for both figures side by side.

- **The first call stands apart**, since it can do work that no later one repeats. In the dearest
  figure, it would hide each later call that costs less than it does.
- Each figure is one call that ran. So the lower of two middle calls stands there, and no mean.
- **A routine that ran once has that call in all three**, since its dearest call is its only one.
  Guard then tells a rise of it once, as `Instructions`. Rejected: 0, which reads as a call with no
  work, and as a rise once the routine runs twice. Rejected: `Option`, since `koch check-costs`
  reads each count as a number, in one loop.
- They count the instructions of the program alone. A band would hide a small rise, and the work of
  the allocator and of libraries needs one.
- Rejected: a finding where the dearest call passes the middle one by some factor. Nobody has a
  factor that holds for each program, and a baseline shows each rise without one.
- Cost: the calls must take equal input. Else the dearest one tells of its input, and of no fault.
- Cost: the reader of the trace keeps what each call ran, by 25 instructions for each return of a
  marked routine.
- Verified by `test_guards.nim`: one slow call of ten raises the dearest call, and moves no other
  one.

**The mark `{.apart.}` says what Guard holds.** It puts the routine in a section of its own, which
the table of symbols names. Rejected: each routine of the program. gcc decides which ones it puts
inline, and the set-up of the program would stand among them.

**Guard refuses a baseline that would hold less than its reader thinks.** A program with no mark
once gave a test that always passed. So no mark, a marked routine that never ran, a second thread
and an exit code each raise.

**Guard tells the allocator apart from the program, and refuses a program where it cannot.** It
knows the allocator by the names of its routines, and a body that gcc put inline has none. Its work
then counted as that of the program, as
[`rickuhi` found (#2266)](https://github.com/mraxilus/delegations/issues/2266).

- **A header of C makes the routines of the allocator weak**, and gcc puts no weak routine inline.
  Nim gives it to the C file of `system` alone. So each other routine there stays as it ships.
- It moved counts both ways. Three kinds of list that take an element in their middle were enough.
  Then a list that grows read 2,720 instructions, and 2,182 alone. A chain of 100 new objects called
  the allocator 200 times, and Guard told none.
- Over the 26 probes of glazier and of `curator/overseer`, instructions fell by up to 12%, and none
  rose by more than 5 (2027-01-01).
- **The header can miss a name, so Guard looks for each body that ran inline.** The debug
  information names it, and Guard then stops with both names. It took no more time over 21 probes.
  - A build for the debugger of Nim, and one in C++, spell each name another way. So Guard refuses
    both, where it read the old counts in silence (review, 2027-01-01).
  - With `-d:lto`, the linker builds the program again, and put weak routines inline. So that one
    file stays out of it. Cost: its routines then stand further from what such a build ships.
- **Ten names of the allocator belong to other routines too**, as `newSeq`. They count in the
  program. Else a new list of texts reads 59 instructions at any length.
- Rejected: options that put nothing of that C file inline. A new list of 10,000 numbers then reads
  50,154 instructions, where it ships with 10,149. So Guard would weigh it five times.
- Rejected: to take the inline body off by the debug information, as #2266 proposed. Its call is
  gone from the code around it, so two programs would still differ. Nobody tried it.
- Cost: what one file of the runtime declares inline stays inline, and counts in the program.
- Cost: a project that gives the option `system.always` itself is counted without that.
- Verified by `test_guards.nim`: each probe of `grown.nim` reads alike alone and beside its
  neighbours, also with `-d:lto`, and both builds above are refused. By hand, eight other probes
  read alike alone and beside two kinds of neighbours, over eleven sets of flags (2027-01-01).
  Those hold `-d:danger`, `--opt:size`, `-d:useMalloc`, `-d:nimAllocStats` and three collectors.

**Four flags of Guard keep a neighbour from moving a count.** gcc works over a whole file, so a new
routine can move the count of an old one. Each flag stops one way:

| What gcc does | Flag that stops it | Alone | Beside | Program |
| --- | --- | ---: | ---: | --- |
| puts a routine of one caller inline | `-fkeep-inline-functions` | 2,143 | 2,171 | `guarded.nim` |
| splits a routine in two | `-fno-partial-inlining` | 188 | 159 | `split.nim` |
| puts nothing inline past 40% more code | `large-unit-insns` | 700 | 710 | `limited.nim` |
| copies a routine for fixed operands | `-fno-ipa-cp-clone` | 320 | 303 | `limited.nim` |

The columns give the instructions of one probe on 2026-12-28, alone and beside neighbours, with that
flag gone. The code is that of one file, and gcc counts it from 10,000 of its own units at least. So
the third way needs a large file. The flag against it is a `--param` of gcc.

- [A count of `curator/overseer` (#2017)](https://github.com/mraxilus/delegations/issues/2017)
  showed the third way. `answerMessage` read 189,953 instructions, and 211,575 on a branch that
  changed none of its code, since gcc had put `realloc` inline there. With the flags, it reads
  212,429 on both. Its three neighbours whose code is the same on both read alike too.
- **The fourth way needs only neighbours that call the same routine**, in a file of any size. gcc
  weighs a copy by all callers together. In 30 generated programs, 8 probes each share plain
  routines with 1 to 120 neighbours. Without the flag, 59 of the 240 probes moved.
- Cost: 2 of those 240 probes still move, by 9% and by 39%. gcc puts small routines inline in an
  order that hangs on all callers. Only a build that puts none of them inline would stop it, and
  that is too far from the program that ships.
- Rejected: `ipa-cp-unit-growth`, which lifts the limit on copies and leaves that weighing. The 59
  probes moved with it.
- Rejected: `-fno-ipa-cp`. It moved the same 2 probes, and takes more from the build.
- Rejected: `-fno-inline-functions-called-once`, the third flag of pga_benchmark. It changed no
  count of those programs, and none of the probes of `curator/overseer`.
- Cost: the program that ships keeps the limit and the copies. So it can hold calls that Guard does
  not count, and copies that Guard never runs.
- One inspection of the probes of `curator/overseer` took 17.6 and 18.3 s with the last two flags.
  It took 19.6 and 18.5 s without them.
- Cost: two routines that share a hook of the compiler can still move each other, as the `=sink` of
  a list. One trial moved 11 of 688 instructions.
- Cost: clang takes none of these flags, and two of six programs moved a count there.

**A baseline is a module of Nim, and names its build.** So the compiler reads each count, and the
importer needs no package. A command renders it, as `CONTRIBUTOR.md`, Data, allows for a fixed list
that code reads. Rejected: Protocol Buffers, which need a package and `protoc` in each project that
guards. The brief chose JSON as its default.

**Guard refuses to compare counts of two builds**, since another gcc writes other code. Cost: each
new gcc asks for a new baseline.

- Its constant is `COSTS`, since Nim reads `BASELINE` and the type `Baseline` as one name.
- **Each line of it fits in 100 characters, whatever its texts are**, since `koch check` refuses a
  longer one in the project of the importer. A text breaks after a space, and inside a word that no
  line holds. Verified by `test_guards.nim`, with a name of each length up to 210. Cost: the first
  line names the program whole, so a file whose name passes 59 characters makes it longer.
- **The command fails where the file did not take each byte.** `writeFile` of Nim drops the last
  answer of the system. So
  [a full disk (#2027)](https://github.com/mraxilus/delegations/issues/2027) left an empty baseline,
  and the command said that it wrote one. A flush asks for that answer. Cost: the baseline that
  stood there is gone by then. The history of the importer holds it.
- Cost: Article VII.10 also asks for bytes allocated, and for a static count of the code beside each
  count. Guard has neither. The allocator gets the size in a register, which no trace shows.
- Verified by `test_guards.nim`: each count that rises by one, the band of the library, and a
  routine that is new or gone. It also holds a neighbour that takes memory first, and each refusal.
- Verified by hand, 2026-12-25: the generated programs, clang and the sets of processor features.

## Guard of a page

**Guard counts the acts of a page in the engine of Chromium, over the page as it ships.** [The
request (#1951)](https://github.com/mraxilus/delegations/issues/1951) asked for it, since most
projects ship a page. The program of probes is one more script in that page, and marks nothing of
the page itself.

**A marked routine stops the page before and after its work, and Guard reads the counts between
both.** A page that is stopped runs no script, so no frame and no timer adds to a count. Rejected:
counts read between two commands to the browser, as a frame can run between them.

- **The work moves into a routine inside the marked one.** The engine sets its counts back at each
  read, and then loses the rest of each routine that is open. The inner one opens after the first
  read, so it counts whole.
- Cost: a marked routine inside another one would cut the count of that one, so Guard refuses it.
- Rejected: `Profiler.getBestEffortCoverage`, which sets nothing back. It gives calls, and no
  stretch inside a routine.

**The work of a script is counted in words, which are its names and numbers.** The engine tells how
often each stretch of a script ran, and no instruction. Each word counts as often as the shortest
stretch around it. A loop with one turn more calls nothing, so calls alone miss it.

- Cost: the engine counts the body of a loop, and neither its condition nor its step. So each of
  those counts once for each start of the loop, and a loop with no body shows no turn.
- **`words.nim` tells strings, templates, patterns and comments from code.** A script that
  was made small stands on one line. There, a pattern with a quote, or a template with `//`, would
  hide the rest. Rejected: a slash that is always a sign. It hid 40 to 90% of the words of five such
  scripts (review, 2026-12-27).
- Verified by hand against the parser `acorn`, 2026-12-28: 7,100 of 7,102 scripts from packages of
  Node give the same places, over 16.7 million words. The other two are one file that is not UTF-8,
  which stands there twice.
- Cost: a slash after `}` opens a pattern, though a value can end there. `of` is always a word of
  the language, though a script can name a variable so. None of those scripts shows either one.
- Rejected: the sum of what each stretch ran. The engine joins two stretches that ran alike. So a
  branch that runs less often splits one, and would read as more work.
- Rejected: lines, since a bundle that was made small stands on one. Rejected: signs, since a name
  that got longer would then cost more.

**These things stand still, so that each fresh browser gives the same counts:**

- **The clock, the timers and the frames**, which a probe moves by hand, and animations of styles.
  The browser holds its own time too, so `Temporal` stands still, but not in a program that waits.
  A span is read as Chromium reads it, so a timer with no end runs at once.
  - **Guard tells tallier that it holds the clock**, so no start of a tally searches for its step. A
    first start takes 229,242 words, where that search would add 7.8 million (Chromium 153,
    2027-01-01). Cost: a real first start does search, and takes the cost of a stage too. That start
    takes 10 to 12 ms, and Guard counts neither part of it.
  - Rejected: a clock that moves by 2⁻²⁰ ms after each 64 reads. The first start then counted
    9,799,648 words, since tallier also took the cost of its stage. Such a clock ends few other
    loops, since one that waits 8 ms would read it 537 million times.
- **What the page does by itself as it opens.** Guard waits until each file came, before the first
  call. Without that, a page that asks for a script after it loaded read 19 words in 5 of 12
  browsers, and 316 in 7. The browser tells the end of some files to somebody else alone. These are
  the script of a `Worker` and a page of another origin inside the page, so Guard waits for neither.
- **The tiers of the engine that optimise** (Article VII.11). They put one routine into another, and
  its count then stops.
- **Garbage**, which the engine collects before each call, with room for 512 MB more. Without the
  collection, two of 14 calls lost each of the 4,000 nodes that they made, and more. Without the
  room, a call that made 6,000 nodes read 4,535.
- **Where the engine still collects inside a call, its cost names `Nodes` under `uncounted`.** An
  object that nobody holds shows it, since it goes too. Typed arrays start it at 70 MB, and not at
  50. Rejected: to refuse such a call. A picture of `curator/teacher` that is copied many times
  then gave a refusal, and no longer its copies.
- **What the browser tells of its own time.** A `PerformanceObserver` hears of the marks and the
  measures of the page alone. The watcher of tallier itself asks for slow tasks. In the page of
  `curator/teacher` it ran two to five times as the page loaded, so 40 browsers gave five counts of
  words. They gave one since (2026-12-28).
- Rejected: silence for slow tasks alone. An entry for the first picture came before the end of 7
  loads of 18 (review, 2026-12-28). Cost: a page that acts on such an entry does nothing here.
- **A scroll, which goes to its end at once.** The browser moves one by key over many pictures. It
  stood at 40 pixels as its count ended, and at 700 later. Those events fell into the next count.
- **Each letter has the width that a viewer gets**, by `--font-render-hinting=none`. Chromium 153 of
  the store rounds it to whole pixels, so text wraps elsewhere. A line of Noto Sans read 140 px
  there, and 137.94 px with the flag (2026-12-31). The baseline names that flag. [The widths
  (#2139)](https://github.com/mraxilus/delegations/issues/2139) asked for it. No test holds it,
  since Chromium 159 of the drive rounds nothing.
- **Layout**, which the page brings up to date before and after each call. Without that, one call of
  15 read a layout more, since the browser drew while the page was stopped. So a layout that the
  work leaves to the browser counts in that work, where the page would else pay for it later. Each
  frame inside the page is brought up to date too, but one of another origin.
- **What the browser draws while the page is stopped**, which counts in no call. Each call counts
  its styles, layouts and nodes between two marks of the trace, and nothing stops the page between
  them. Rejected: the counts that the browser gives by command. Each one comes after such a picture,
  which styles what a closed menu had covered from the pointer.
  [`rictadni` (#2221)](https://github.com/mraxilus/delegations/issues/2221) had to leave out five
  acts so. Guard refused 11 of 12 baselines with them, and gave 12 of 12 alike since (2026-12-31).
  - Rejected: no count of a pass that styled no element, as that issue proposed. Such a picture
    styled one element in the trace.
  - The browser writes its nodes into the trace as it collects garbage. So the page collects its
    young garbage before each mark, which takes no node. Cost: one guard of the page of
    `curator/teacher` took 19.7 s, and 18.4 s before, as medians of four runs in turns.
  - Verified by driven check: a menu that covers the page closes, and no count moves by what then
    comes under the pointer.
- **The start of random numbers**, the language, the zone of time and the window. The language comes
  by the environment, since the browser puts that over its option `--lang`.

**Guard counts a page in two fresh browsers before it writes a baseline, and refuses counts that
differ.** Where a later count moved, it counts once more, and refuses that too. So a page that moves
by itself is never read as a dearer one. The review of 2026-12-28 found these pages, and nothing
here holds them still:

- A call that opens or moves a page inside the page. The browser takes the new page in while the
  outer one is stopped, and ten runs gave nine results. The clock itself counts nowhere there, since
  its text tells it apart.
- A page whose start hangs on work beside it. That is a database, a picture that is decoded, a
  channel to all pages, or two files of which either can come first. From 1 run in 12 to half of
  them differed.
- A number from `crypto`, or a time from a mark of `performance`.
- Cost: a baseline takes twice as long to write. A count that moves in one browser of six passes
  both runs seven times in ten.
- Rejected: two browsers for each guard. It would double the wait of each drive, for a page whose
  baseline two browsers gave already.

- Rejected: bytes on the heap. Of 153 calls, 59 read otherwise in a second browser, by 48 bytes in
  the middle and by 136 kB at most. Cost: Article VII.10 asks for bytes, and Guard of a page has
  none.
- Cost: the counted build is not the one that a person runs, since the interpreter runs it alone.
- Cost: a promise, a message, an observer, a `Worker` and a frame inside the page run outside each
  call. So a page that draws after an `await` draws nothing inside `passTime`. `probePage` holds the
  first three.
- Cost: nobody names the compiler of a script that the page ships. Koch pins it for each project.

**An error stops Guard, since a page that fails does less work, and less work is no finding.** Nine
things count as one:

- an error that nobody catches, in a promise too, unless the page catches it later;
- a script or a style that does not come as the page opens;
- a page that leaves for another one, or goes back;
- a page that is gone, as where its memory ran out;
- a silence of 120 seconds, and a page that asks for file after file for as long;
- a marked routine that runs after the program ended, as in one that waits and never says so;
- a marked routine that is `async`, since it returns before its work is done;
- a count of `probePage` that is open as the program ends, or while another one opens;
- a wait that is open as the program ends, since a helper that nobody follows goes on by it.

A program that waits for a timer, and that nobody hands to `followProgram`, ends in silence. Nothing
moves the clock after its end, so Guard cannot tell it from one that is done.

**A script of the importer can run before those of the page**, since a page reads its storage or
starts its `Worker` as it opens. `script` of `Host` names its file. It runs in each page of the same
site inside the page too, as the clock does.

- **Its calls and its words count nowhere**, since it stands for what a machine gives the page. The
  engine tells it apart by a name that Guard gives it. Rejected: to count it. An object in place of
  `Worker` would then make each press dearer than the page is. Rejected too: to know it by its text,
  since a script of the page with that text then counted nowhere. Cost: code that it makes from text
  counts, as by `new Function`.
- The baseline names its file, so counts with a file of another name are compared with nothing.
  Cost: a change of its text shows nowhere but in the counts that it moves.
- Verified by driven check: an object that answers as a `Worker` does gives each count that the real
  one gave.

Two things that look like one are none:

- An image or data that does not come stops nothing, since a page can ask for one that is not there.
- A timer that asks for itself with no wait gets four milliseconds from the sixth on, as each
  browser gives it. Else `passTime` would never end.

**Guard speaks to the browser itself, over a pipe.** So it needs no Node, no Playwright and no port,
and a project with a drive of any kind can call it. Rejected: a helper in TypeScript for the drives
that use Playwright. The curator asks for counts of each project from Nim, and two projects drive
their page with no Playwright. A shell runs the browser, as it runs a compiled program, and stops it
where its reader dies.

- **The browser leads a process group of its own, and the shell kills that group.** Else a child of
  the browser writes into the folder after the shell removed it. So 18 of 25 kills left a folder
  behind, and now none of 30 does. The shell does so too where the browser ends by itself, since 8
  of 40 starts that Chromium gave up left one.
- The shell and Guard try ten times to remove the folder, since a child that dies can still write.
  With one try, 1 of 60 kills left a folder. That is too rare for a test, so none holds it.
- **The browser runs in its folder, and takes `.` for its temporary files.** It names a socket by
  that path, which holds 107 bytes, so a longer `TMPDIR` once stopped it.
- Cost: a guard that is killed while it compiles the probes leaves the folder of that build.
- Verified by hand, 2026-12-28, on the built page of `curator/teacher`: 13 of its 14 planted faults
  fail the guard, on each of its three pictures. The page with no fault passes. `Blurred` alone
  escapes, since the process of the graphics does that work.
- Verified by hand there: three browsers at once gave the same counts over 153 calls. One count of
  its frames and turns takes 3.3 to 4.7 s, with the build of the probes.
- Verified by driven check in Chromium: seven planted faults, each named by the counts that it
  raises. One of them slows one frame of ten. The drive also holds the laws of the clock, each
  refusal, nine pages that fail, and a guard that is killed or interrupted.
- Verified by `test_words.nim`: the count of words over 400 scripts drawn at random, against a count
  that walks each sign.
- Assumed: Firefox and Safari do more or less of the same work. Neither has this protocol.

## Styles and layouts of a page

**`ElementsStyled` tells how much a pass of styles touched**, since a wide rule costs one pass as a
narrow one does. `pga_benchmark` asked for it. The trace of the browser gives the figure, and Guard
reads it once at the end.

- **The script of the clock marks the trace** as a count opens and as it closes, which bounds each
  other count of the trace too. Rejected: the time of each count, since it stands still where no
  program waits, and each event then fell outside.
- Rejected: `dirtyObjects` as the size of a layout. It tells what asked for one, and read 4 where a
  new width moved 500 paragraphs. So `Layouts` keeps its passes alone.
- **A layout that works out styles itself counts as one pass more, with each of its elements.** A
  rule that asks how wide its container is does so. The trace names each such element, and no pass.
  - Cost: that part of the trace also tells each change of the page. One guard of the page of
    `rictadni` took 18.5 s with it, and 14.4 s without. With its stacks of script, it took 31 s, so
    the browser takes none (2027-01-01).
  - Rejected: that part only where the engine counted more passes than the trace told. The engine
    counts none for `position-try-fallbacks`, so those styles were lost (review, 2027-01-01).
  - Cost: one page with it gave 903, 1,203 or 1,503 elements in Chromium 153, so Guard refuses it.
    So the browser seems to choose such a place by its last picture. None is on `main`.
- **Only a frame or a window of the page counts.** A picture of SVG has a document of its own, and
  the browser lays it out as it draws. Forty draws gave 31 layouts, then 1 (review, 2027-01-01).
  - Cost: a frame that stands inside one of another site is told to that one alone. Where its own
    site is that of the page, its styles and its layouts count nowhere.
- **Guard refuses a page that sets marks of the same name**, whose work would fall into other calls.
- **It counts elements, and not the work for each.** A click styled 10,002 elements with and without
  124 rules under `body:has(…)` that matched nothing. It took 286 ms without them and 342 ms with
  them, and no count moved. Each time is a median of 21 clicks, twice each (2026-12-31).
  Untried: `SelectorStats` of the trace, which tells what each selector tried.

## Load of a page

**`probeLoad` counts what the page does as it opens**, since few acts of a page take longer.
`rictadni` measured 410 ms at 10,000 things. The engine counts from before the page on. So Guard
reads the load once the page came to rest, and the program only gives it a name.

- **Only a program that asks for the load gets it.** Rejected: one more cost in each baseline. A
  page that opens with the answer of a `Worker` can count otherwise in two browsers. Guard would
  then refuse it, with no way around.
- **The page comes to rest one picture after its files and messages**, since observers of size run
  with that picture. Without it, 1 load of 32 ended before its observer had run (2026-12-28). No
  test holds that picture, since its lack shows so seldom.
- Cost: the browser draws pictures while it still reads a long page. An observer of size over 60,000
  rows ran 5, 6 or 7 times in 14 browsers. Guard then wrote a baseline in 3 of 3 tries, and refused
  the page in 2 of 4 later runs (review, 2026-12-28).
- **A page that opens as two documents is refused**, since the engine drops the counts of the one
  that is gone. A page that went on to another one read 4 words of 3 million (review, 2026-12-28).
- **Nodes count nowhere there.** The browser tells the nodes that live, and garbage of the load goes
  at any time. The page of `curator/teacher` gave 476 to 493 of them in 40 browsers. Rejected: a
  collection first, since the count would then tell nodes kept, and elsewhere tells nodes made.
- Over 40 browsers, four at once, that page gave the same calls, words and copies for its load of
  680 million words (2026-12-28).

## Programs that wait for their page

**A program can wait for its page, and each call after the wait counts.** Three importers asked for
it on [their issue (#2051)](https://github.com/mraxilus/delegations/issues/2051). Their pages draw
the answer of a `Worker` or of a promise. `awaitPage` asks the page again at each picture of the
browser, and `followProgram` hands Guard the promise of the program. So Guard knows the end, by
whatever the program waits.

- **Guard refuses `awaitPage` in a program that it does not follow**, before it opens a browser.
  That program would end at its first wait, and lose each later call in silence. A helper that
  nobody follows, beside a program that Guard follows, lost four calls of five in 6 of 7 runs
  (review, 2026-12-28). So a wait that is open at the end is refused too, in 8 of 8 runs. Cost: a
  program or a helper that waits for another promise alone, and that nobody hands over, still ends
  so.
- Rejected: to follow each open wait, with no promise. A program that awaited another promise lost
  two calls of three in silence, and a baseline held the third one (review, 2026-12-28).
- **A wait ends after the next picture of the browser**, since observers of the page run with it.
  Else such an observer runs before the next call or after it, by chance. A page that draws one row
  for each callback then gave two counts over 20 programs (review, 2026-12-28).
- **The time of the browser never stands still in such a program**, so `Temporal` goes on there. A
  paused page answers nothing. Rejected: a pause that ends at the first wait. The browser then
  counts its own time, which moves only while the page is idle, and draws no picture meanwhile. An
  observer of size told nothing in 20 of 20 programs so, and in none of 25 without a pause.
- Cost: the browser drops the callback of a `ResizeObserver` that comes due while Guard stops the
  page. Where a marked routine started it, Guard refused 2 to 25 of 25 programs, and more on a
  loaded machine (2026-12-28). Started by no marked routine, or inside `probePage`, all 25 passed,
  loaded or not. A `Worker`, a promise, a picture, a scroll and an
  `IntersectionObserver` passed 25 times both ways. Where a marked routine resizes the element of an
  observer, 1 browser of 90 counted otherwise.
- Cost: `seconds` bounds all waits between two marked calls together, since a page can ask for file
  after file for ever.
- Rejected: a question after each task of least priority. It kept one processor at work, and its
  garbage filled the room of the engine in 7 s.
- Cost: work that the message itself does counts in no marked routine, and in `probePage` alone.
- Verified by driven check: a `Worker` answers three times, and two waits are open at once. One wait
  is a promise of the page, and one program starts as another ends. A page that leaves in a wait,
  that raises there, or that is never ready is refused.

**`probePage` counts the script of the page between two moments**, since a page can draw its answer
in the turn in which the answer comes. Two importers measured that order on their own pages, and no
marked routine holds such a drawing. The count closes by the stop of a marked routine, and opens by
one of its own.

- **It leaves out the calls and the words of the program.** A wait asks the page as often as the
  browser draws, so they would count otherwise in each run. Cost: a node that the program makes
  counts, since the browser does not say who asked for it.
- **It leaves out styles and layouts, and its cost names them under `uncounted`.** The browser draws
  by its own time while the program waits. One page gave 12 passes of styles in one browser, and 11
  in the other. A bare 0 would read as a count that somebody took. Rejected: an `Option` for each
  count, since each baseline that stands would then need a new form.
- **A long wait keeps its nodes.** While each task of least priority asked, a wait of 8 s lost 8,000
  of 8,000, and both browsers agreed (review, 2026-12-28). At one question for each picture, waits
  of 8, 25 and 60 s gave 8,000.
- **It closes however the block ends**, as by `continue`, `return` or an error. Else one early end
  lost its own call and each later one in silence (review, 2026-12-28).
- **Two of one name that wait at once are refused**, where a marked routine may call itself. Both
  would else read as one call.
- In 24 fresh browsers, one page gave the same calls, words and nodes for four answers.
- Rejected: a time of the browser that stands still. A paused page gets no answer of its `Worker`.
- Cost: an observer that runs with a picture can fall into one run and not into the next. Guard then
  refuses the page, since it counts in two browsers.
- Verified by driven check: an answer that draws twice as much raises words and nodes under the name
  of the count. A block that ends early counts in each of its three ways. Guard refuses a marked
  routine inside, a second count at once, and one that is open at the end or opens after it. A page
  that collects garbage in the block gives no nodes, and says so.

**A program that waits can send the input of a person**, as `pga_visualiser` and `dance_ontology`
asked. The browser lets no event of a script capture its pointer, so no drag of a view ran in a
probe. The program asks Guard by a binding of the protocol, and Guard sends the event and tells it
once the page took that.

- **The program can ask for input alone.** Any other command of the protocol could reach past the
  page. The script of the clock took the binding first, so a routine of the page with that name
  changes nothing.
- **Each wait takes in the next picture**, since the browser derives events of its own from input. A
  panel that opened under the pointer heard of it in the block or after it, and Guard refused 5 of
  14 baselines. Text typed into an area was refused in 5 of 6, and in none of 10 since.
- **Each event of a touch bears a time one second past that of the last one.** By the time of the
  machine, two taps became a double click. A page also rolled on after a scroll, and Guard refused 3
  of 6 baselines.
- Rejected: times 16 ms apart, as frames. The browser then guesses places between two moves, and a
  finger that went 400 pixels scrolled the page by 25. At 30 to 250 ms it scrolled 385, as the first
  15 pixels tell a drag from a tap. At 30 ms the page could still roll on (2026-12-28).
- **The reply of Guard counts nowhere**, as the script of the program. Before that, each event added
  two words to its count.
- **Each step of a gesture is a call of its own.** Rejected: one call for a whole drag, since the
  importer then has no hand on its steps. Rejected too: the raw commands of the protocol, since
  each importer would learn the names and the numbers of its keys.
- In 8 fresh browsers, a drag, a pinch and a `Tab` gave the same counts (2026-12-28), as did the
  other figures here.
- Verified by driven check: a drag of ten moves makes ten nodes, and a move with no button none. Two
  fingers move twice as many, two taps are two clicks, and `Tab` goes on and back. The right button
  drags, the wheel turns, and a key stays down until its release. A key gives its name, its `code`
  and its number. A page scrolls by key and by finger, and stands still for 20 pictures after both.
- Guard refuses a place that is none, a press outside the window, and a second button beside one
  that is down. It refuses each command that is no input too.
- **A list of choices opens as a page of the browser itself.** The engine names its scripts, and
  gives no text of them, so they count nowhere. Before that, each press on such a list stopped Guard
  (review, 2026-12-28).

## Tests

**The suites run as a matrix, since counts depend on the build** (Article IX.7). `test_suites.nim`
runs three allocators, and one build with no optimiser. `test_collector.nim` runs the same suites
with a collector and no thread. `test_page.nim` runs what a page runs, under Node. `test_clock.nim`
is the one that reads the real clock, and no limit on time decides its verdict.

The suite in `tests/browser/` needs Chromium, so the drive runs it, and not `koch test`.

`test_example.nim` runs the example of `README.md` as it stands there. `test_valgrind.nim` and
`test_inspections.nim` run programs under valgrind, so they hold counts to a second tool.

**The flag that simulates the clock stands in the header of each stub.** `.gitignore` drops
`tests/t*` except Nim files, so a `.nim.cfg` beside a stub would never reach the runner.

**`tests/probes.nim` does once what a person waits on tallier for, so `koch check-costs` holds its
cost** (`curator/overseer/PROVENANCE.md`, Costs of probes).

- It draws one frame of three stages, each in 20 turns, while the tally measures and while it is
  stopped. An importer ships the stopped one, so each person who uses it waits for that one.
- It reads the figures of a panel over 120 frames, the machine code of a program, and a trace of 200
  calls. `inspect` and `guard` read both of those, and no run of valgrind stands here.
- `tests/probes.nim.cfg` gives the clock that the probes move. A real clock gives other times in
  each run, and a branch on a time then goes another way. Cost: the read of the real clock is not
  counted.
- The run fails where a frame, a call or a product is missing, and where the stopped frame did no
  work. Two runs side by side gave equal counts, 2026-12-28.

**Each law can fail.** Verified by hand, 2026-12-25: of 312 faults planted one at a time, 293 turn a
test red. The one that drops the `finally` of `stage` does not compile. Eighteen changed no figure.
The code that fourteen of them touched was needless, and is gone. On 2026-12-27, 54 more stood in
both halves of Guard: 52 turn a test red, and two change no figure.

A review then found more than ten that no test caught. Each of those now has a test, or its code is
gone. On 2026-12-28, 64 stood in the half for pages, and 63 turn a test red. The last one takes the
repeat from the removal of a folder.

## Toolchain

**The pin is Nim 2.4.4, that of `curator/overseer`.** Verified by hand, 2026-12-24: every suite
passes on Nim 2.4.0 too, which ricysoho and pga_benchmark pin.

The package needs the standard library alone. Three node packages serve the drive, and none ships:
`@playwright/test` 1.63.0 and `typescript` 7.0.2, both Apache-2.0, and `@types/node` 22.20.2, MIT.
They have the versions of the other projects. Playwright fetches the Chromium that its version
fixes, and `TALLIER_CHROMIUM` names another one.

## Open questions

- **Can a page time its unnamed scripts without a stage?** Handlers that the page adds before the
  start cannot be wrapped later. A wrapper from the first line on would reach them, at a cost to
  each event of a stopped page.
