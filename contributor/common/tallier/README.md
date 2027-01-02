# tallier

A tallier is a person who keeps count. This project is the profiler that each project can import. It
times each stage that the importer names. It also counts what that stage copies, fills and
allocates. On a page, it counts the elements that the stage makes and the sizes that it reads.

- **It is always built in, and it measures only between `start` and `stop`.** While it is stopped,
  a release build of gcc runs no instruction more for any copy, fill or block. One of clang runs
  about one more for each. On a page, the routines of the page stand again at the stop, unless
  another script wrapped them meanwhile.
- **It draws nothing and holds no word.** Each figure comes as data, and the importer shows it in
  its own style, with its own words.
- **A figure that it cannot take is absent, and never 0.** `Instrument` says how far each count
  reaches, and why it reaches no further.

It works for a page, for a window, for a program in the terminal and for a library. [The shared
issue on profilers (#1698)](https://github.com/mraxilus/delegations/issues/1698) holds the faults
that it must show.

## How to use it

`GUIDE.md`, How to add a dependency, gives the steps by which a project of this repository imports
this one. Its section How to profile code says which figure finds which fault. Name your stages,
hold one `Tally`, and start it when a person opens your panel:

```nim
import std/options
import tallier

type Stage {.pure.} = enum Pick, Draw, Undo, Classified
var TALLY_PAGE: Tally[Stage]

TALLY_PAGE.start()                             # panel opens, or option asks for report
TALLY_PAGE.frame()                             # window: first act of each frame
TALLY_PAGE.stage(Stage.Draw): draw()           # gives value of body too
TALLY_PAGE.act(Stage.Undo): undo()             # reading of its own, and row of frame around it
TALLY_PAGE.count(Stage.Classified, objects)    # count of your domain, with no read of clock
TALLY_PAGE.frame()                             # next frame closes last one
TALLY_PAGE.stop()

let frame = TALLY_PAGE.reading(Unit.Frame).get
echo frame.rows[Stage.Draw].own[Measure.Copies]   # some(3.0), or none(float) where untaken
echo frame.rest(Measure.Time)                     # what no stage holds
```

| Type | Call | Read |
| --- | --- | --- |
| Page | `TALLY_PAGE.follow()` right after `start` | `reading`, and `toObject` for TypeScript |
| Window | `TALLY_PAGE.frame()` first in each frame | `reading`, `slowest`, `mean`, `median` |
| Terminal | `TALLY_PAGE.run: work()` | `reading(Unit.Run)` as the run ends |
| Library | `TALLY_PAGE.batch(Stage.Add, 1000): add()` in a test | `median(Unit.Call, …)`, by name |

A library times each operation in batches, since no clock can read one call. Name each batch, and
give it a marked routine of its own:

```nim
import tallier/probes

type Operation {.pure.} = enum Wedge, Unitize
var
  TALLY_LIBRARY: Tally[Operation]
  A, B, RESULT = 1.0                               # operands of module, which compiler cannot fold

proc wedge() {.apart.} = RESULT = A ∧ B            # call that compiler cannot see through
proc unitizeA() {.apart.} = RESULT = unitize(A)
proc timeWedge() {.apart.} = TALLY_LIBRARY.batch(Operation.Wedge, 1000): wedge()
proc timeUnitize() {.apart.} = TALLY_LIBRARY.batch(Operation.Unitize, 1000): unitizeA()

TALLY_LIBRARY.start(is_counting = false)
for _ in 1..31: timeWedge()
let ms_wedge = TALLY_LIBRARY.median(Unit.Call, Operation.Wedge, Measure.Time).get / 1000.0
for _ in 1..31: timeUnitize()
let ms_unitize = TALLY_LIBRARY.median(Unit.Call, Operation.Unitize, Measure.Time).get / 1000.0
TALLY_LIBRARY.stop()
```

- **The name keeps the operations apart.** `median(Unit.Call, Measure.Time)` takes each batch, of
  any operation. With a name, it takes the batches in which that name ran. A batch inside a stage of
  that name counts too, so give the operations an enum of their own.
- **`{.apart.}` keeps the compiler out.** On the call, it neither drops a call nor joins two. On the
  routine that holds the batch, it keeps the loop as it is.
- **One routine holds one batch.** gcc judges the whole routine around a loop. With six batches in
  one, the later loops divided for each call, and 3.4 ns read 6.1 ns at pga_benchmark.
- **The body only calls the work.** An operand that it chooses counts in each call.
- **Read each operation before you time the next.** By default, tallier keeps the names of 64
  batches in all. `count` bounds those first, and the name then chooses among them.

These hold for each type of project:

- **An act whose result comes later** takes `TALLY_PAGE.begin(Stage.Undo)` and
  `TALLY_PAGE.finish(Stage.Undo)`. Where two of one name can overlap, as two loads, keep the number
  that `begin` gives, and pass it to `finish`. Eight acts, runs and batches can stand open beside
  the frame, and one more pushes the oldest act out. A sum by its name takes such an act only where
  a stage of that name ran in it.
- **A stage holds no `await`.** Stages nest, so a stage that waits takes in those that open
  meanwhile. Use an act for such work.
- **Counts slow what they count.** Small copies on a page run about three times slower while tallier
  counts them. For times as they are, use `TALLY_PAGE.start(is_counting = false)`. A tally that
  measures already ignores a second `start`, so stop it before you change this.
- **Let a stage be the last act of a destructor.** While an exception flies, Nim leaves a destructor
  after each `try`, and a stage holds one. So what follows it there is lost, as it is after any call
  that can raise.
- **A stage that waits, or that runs on several cores,** shows by the time of the processor. Ask for
  it with `TALLY_PAGE.start(should_time_processor = true)`, with counts or without. Divide
  `Measure.TimeProcessor` by `Measure.Time` to get the cores at work. A stage that waits for another
  program reads about 0, and one that runs three threads reads about 3. The figure adds up each
  thread of the program, so a stage that only waits reads about 1 while another thread works. It
  costs 0.35 µs more for each stage, and it needs Linux.
- **A slow stage of a page with no copies** may force layout. `Measure.TimeLayoutForced` then gives
  its milliseconds, and `Measure.SizesRead` counts the calls that can force it, as `offsetWidth`,
  `focus` and a scroll. `callers(Measure.SizesRead)` names the routines behind them.
- **A second cut of the same time** is a second `Tally`, over an enum of its own. So is an act that
  comes far more often than the others, as each word of a stream. In one tally, `times` and `shares`
  mix it with them, and it pushes their rows out.
- **`count` is a pure routine**, so a `func` that takes the `Tally` as a `var` parameter can call
  it.
- **`Instrument.unseen` names the work that no figure shows**, such as painting. Say it in your
  panel, so that nobody takes silence for health.
- **A page with a loop of its own closes its frames itself.** Start with
  `TALLY_PAGE.follow(is_closed_by_page = true)`. Then call `TALLY_PAGE.frame()` as the first act of
  the callback that draws, once in each animation frame, and nowhere else. Else that callback can
  read as a long task and as a script, beside your stages.
- **A page that draws only on demand** takes plain `follow`, which closes each animation frame. Else
  each wait reads as one long frame.
- **An act from a key to the painted frame** takes `TALLY_PAGE.actPainted(Stage.Undo, event)` on a
  page.
- **The routine behind each count** takes `TALLY_PAGE.start(should_trace = true)`. After the act and
  the stop, `TALLY_PAGE.callers(Measure.Copies)` names each routine that copied, busiest first. It
  also names two routines that called it, and gives the count and the bytes. The same call takes
  fills, allocations, elements and reads of a size.
- **Trace one act, and trust no time beside it.** Each count then reads the stack: 1.1 to 1.7 µs in
  a compiled program, and 13 to 24 µs on a page.
- **Work in a pool of threads counts in the stage that waits for the pool**, from each thread. The
  trace then names the routines on each thread too. A `Tally` belongs to one thread, so no job on
  another thread may call it. For the time of each kind of job, run the pool with one thread, as the
  caller itself, and name a stage inside the job.
- **One trace stands at a time.** Tallies that trace at once share it. The next trace forgets it,
  and the older tally then gives no callers. So read them before you start another trace.
- **Sums stay in tallier.** `mean`, `median` and `most` take the last readings, and `as_ran = true`
  takes only those in which the stage ran. Acts and batches do so by themselves. In place of a
  stage, they take `Part.Rest`, which no stage holds, and `Part.Browser`, which is style, layout and
  paint. `times` and `shares` give the line and the curve of the times, and the count of readings
  behind it. Never build a reading for each frame, since one takes 0.15 ms on a page.
- **A `Worker` of a page** holds a `Tally` of its own. Send `toObject` of its reading as a message,
  and take it back with `toReading(Stage)`.
- **You choose how far back each unit reaches.** `TALLY_PAGE.keep(Unit.Act, rows = 500)` before
  `start` keeps 500 acts with their rows, for `reading`, `slowest`, `mean`, `median` and `most`.
  `times = 10_000` beside it keeps more times alone, for `times` and `shares`. The choice holds for
  each later start.
- **Without that call,** a tally keeps 480 frames with their rows, 64 of each other unit, and 2,048
  times of each. With 10 stages, a row takes 2.4 kB, and a time takes 8 bytes.
- **A press of a person can start a tally.** On a page, the first start of each kind takes 5 to
  16 ms, as one with counts or one with times alone. Each later one of that kind takes about 2 ms
  at most.
- **Give both the same reach where one picture takes both.** Else a curve of `shares` can hold a
  slow act that `most` or `slowest` lost, and its axis ends too soon.

### Where a name of yours meets a name of tallier

- **A local or a parameter named `stage`, `act`, `run` or `batch` hides the call of that name.** Nim
  2.4.4 then says `expression 'draw()' has no type (or is ambiguous)`, and names neither. Give your
  local another name, or write `tallier.stage(TALLY_PAGE, Stage.Draw): draw()`.
- **The import brings 15 types**: `Caller`, `Coverage`, `Figures`, `Gap`, `Instrument`, `Measure`,
  `Opening`, `Part`, `Reading`, `Routine`, `Row`, `Tally`, `Task`, `Unit` and `Unseen`. Where
  another module of yours holds a type of that name, Nim says `undeclared field` at its members.
  Leave out those that you name yourself, as `import tallier except Part, Row`. You still reach each
  one as `tallier.Part`.

## What it counts

| Measure | Page | Compiled program on Linux |
| --- | --- | --- |
| `Time` | whole, in steps of 0.1 ms in Chromium | whole |
| `TimeProcessor` | absent | whole, where `start` asks for it |
| `Copies`, `BytesCopied` | at least | at least |
| `Fills`, `BytesFilled` | absent | at least |
| `Allocations` | at least: typed arrays alone | whole, at least or absent, by the build |
| `BytesAllocated` | at least: typed arrays alone | whole or absent, by the build |
| `BytesHeld` | absent | at least: the thread that asks. Absent with `-d:useMalloc` |
| `Elements`, `SizesRead`, `TimeLayoutForced` | at least | absent |

- **Some routines have no name.** A compiler can put a routine inline, or jump to its last call, and
  its caller is then named. A stripped program names nobody, and nor do blocks that Nim counts
  itself, so build with `-d:useMalloc` for those. A page that locks its `Error` names nobody too.
- **A name can be that of a twin.** With `-d:lto`, gcc merges routines whose code is the same, and
  one name then stands for each of them. Build without it where a name surprises you.
- **What escapes in a compiled program** is a copy or a fill that the compiler writes inline. With
  `--opt:size`, gcc writes each one so, and both measures then read absent.
- **On a page, some copies and blocks escape.** They are a part of a list passed as an open array,
  and the `slice` of a typed array.
- **On a page, some elements escape.** The parser of the page makes them, or `DOMParser`,
  `outerHTML`, `insertRow` or `new Image()`. Others stand in a `<template>`.
- **On a page, the time of a style escapes.** `getComputedStyle` counts as one read. But the layout
  comes later, as the page reads `width` from what it gave. Read `offsetWidth` right before it, and
  the time moves there. Do so only for a value that needs a layout, as a size. Before a colour, that
  read can add a layout of its own.
- **On a page, some calls that force layout escape whole**, as `showModal`, `execCommand`, and a
  read of `visualViewport`. So does a read of `innerWidth` in a frame inside a page.
- **One case counts too many elements.** An element of its own kind can take older ones in as it
  joins the page. Markup that makes it counts those too.
- **A typed array names its real constructor while tallier counts.** So a comparison of its
  `constructor` with the global name fails then. `instanceof` holds.
- **Two scripts of one page can both import tallier.** Each one keeps its counts, whoever stops
  first. It also sees the few calls that the other one makes at each start.

**To count blocks, build the compiled program once more with a flag, and ship it without.** A
default build of Nim takes its memory where no import can see it, so allocations are absent there.

- **`-d:useMalloc` counts them whole**, with their bytes and the routine behind each. The program
  then runs on the allocator of the C library.
- **`-d:nimAllocStats` keeps the allocator of Nim, and counts at least**, since it counts no block
  that grows. A list of a million numbers, added one by one, reads 1 there, and 25 with
  `-d:useMalloc`. With `--mm:refc` it counts none.
- **Never ship `-d:nimAllocStats`, and trust no time beside it.** It slows each block, also while
  tallier is stopped. Four threads that make short texts then took 11 times as long.

On Windows and macOS the import gives times alone, and nobody ran it there. With a C library other
than glibc, as musl, the linker stops at `__real___memcpy_chk`.

## Inspect one routine, down to its instructions

`stage` and `callers` say which routine costs most. Inspect then says what that routine costs the
machine, and which line causes it. Write a small program that does the work once:

```nim
import tallier/probes

type Many = object
  floats: array[16, float]
var A, B, SUM: Many

func add(a, b: Many): Many {.apart.} =          # kept out of sight of the optimiser
  for index in 0..<16: result.floats[index] = a.floats[index] + b.floats[index]

SUM = add(A, B)
probe negate:                                   # same, for work that is no routine yet
  for index in 0..<16: SUM.floats[index] = -SUM.floats[index]
```

Then run `nim r <folder of tallier>/tools/inspect.nim join.nim add`. Where no `nim.cfg` of yours
gives the path of tallier, add `--flags:"--path:<folder of tallier>/src"` before the program. This
is a part of its answer, with shorter names:

```text
add of join              instructions   bytes read      written  one float  two, more
  itself                           66          264          264          0         32

  C of add_u0__join
       25 |    51      nimZeroMem(((void*) Result), sizeof(tyObject_Many));
       32 |    76      (*Result).floats[i] = (*a_p0).floats[i] + (*b_p1).floats[i];

  Machine code, with runs of each instruction and its line of C
       16 |    42  rep stos %rax,%es:(%rdi)
```

So 25 of the 66 instructions fill the result with zeros, which the loop then writes over. With
`noinit` beside `apart`, the routine takes 42 instructions and writes 128 bytes.

- **It counts the arithmetic on floats too**, as products, sums, differences, quotients and roots.
  One instruction on two floats gives two of them. The count is that of the machine, so `a * 2.0`
  can read as a sum, since the compiler writes `a + a`.
- **With no name, it lists each routine that ran**, dearest first, with the libraries that you
  import. It leaves out the runtime of Nim and routines of C. It counts a routine with no mark too.
  A routine that the compiler put inline has no machine code of its own, and the command says so.
- **A count opens at the first instruction of the routine, and holds its return.** The call itself
  counts in the caller. Where a routine ends by a jump to its last call, it holds that call too.
- **`--flags:"-d:danger --cc:clang"`** builds with those flags beside `-d:release`. For a build with
  checks and no optimiser, give `--flags:"--opt:none --checks:on"`. The flags decide the answer, so
  use those of the build that you ship. valgrind knows no AVX-512, so a build with `-march=native`
  can stop there.
- **The program gets no input and no arguments**, and runs in the folder where you are. Where it
  ends with an exit code, the command says so, and gives the counts up to there.
- **A program reads the same figures from `inspect` of `tallier/inspections`**, as data. `Build`
  names the compilers, the flags, the tracer and the commit, so compare no counts of two builds.
- **Count to find a cause, then time the change.** Fewer instructions are no promise of less time.
- **Keep the program short.** The command reads about 3 million instructions in a second.
- **With threads, trust the row `itself` alone.** The trace does not say which thread ran an
  instruction, and the command warns of it.

It needs Linux on x86-64, with valgrind, binutils and `setpriv`.

### A routine of a page

With `--script` before the program, the command compiles it to a script and runs it once in Node. It
then prints each line of the routine with how often it ran. Here is a part, with shorter names:

```text
drawAll of drawn, calls: 1
      101 |   230    if (!(i_1 < length_1))
        1 |   230                           break Label3;
      100 |   232      var shape_1 = nimCopy(null, SHAPES_1[0][index_1], NTI1);
```

- **A copy that the source does not show stands there with its count.** The counts are those of the
  engine itself. The build takes `--flags:-d:danger` here, beside its own `-d:release`.
- **A line whose parts ran unlike is cut into them**, each at its column. So a branch that Nim
  writes beside its condition has a count of its own.
- **Node has no `document`**, so take the work out of the page first. The build holds `-d:nodejs`,
  so code that asks for it is that of Node.
- **With no name, it lists each routine that ran**, those that you export among them.
- **`inspectScript` of `tallier/scripts`** gives the same as data. It needs Linux, with Node and
  `setpriv`.

## Guard the counts, so that no change makes a routine dearer unseen

Give the path of tallier in the `nim.cfg` of your project, as `--path:"<folder of tallier>/src"`.
Mark each routine that matters with `{.apart.}` in a small program, or use `probe`. Then write its
baseline, a module of Nim, and commit it:

```sh
nim r <folder of tallier>/tools/guard.nim tests/probes.nim tests/costs.nim
```

A test holds the program to it. Run it from the folder where you wrote the baseline, since the path
of the program counts from there:

```nim
import std/unittest
import tallier/guards
import ./costs                                  # written by the command, and holds `COSTS`

test "no routine got dearer":
  check guard("tests/probes.nim", COSTS).findings == newSeq[string]()
```

One more turn of a loop then fails the test, with a line for each count that rose:

```text
`countUp of probes` got dearer in Instructions; got `30` for `27`.
`countUp of probes` got dearer in BytesRead; got `152` for `144`.
```

- **It holds each count of your own code to the last instruction.** These are the calls, the
  instructions, the bytes read and written, and the calls into the allocator and into libraries.
- **It names a call that is slow only now and then.** Have the program call the routine ten times or
  more, with equal input. `InstructionsMost` is then the dearest call, and `InstructionsMiddle` the
  middle one. A change that slows one call in ten raises the first, and leaves the second.
- **The first call stands apart, as `InstructionsFirst`**, since it can fill a table that later
  calls read. Where a routine ran once, that call stands in all three. Guard then tells its rise
  once.
- **It leaves the work inside the allocator of Nim out**, since that hangs on each block that the
  program took before. So a block that got larger shows only by the bytes that your code writes.
- **A copy, a comparison and a search of memory count as your own code.** Guard builds the program
  with plain routines in place of `memcpy`, `memcmp`, `strlen` and their kin. So a longer text shows
  in `Instructions`, and no place and no processor moves a count. They take more instructions than
  the C library that your program ships with.
- **Bytes in any other routine of a shared library can move by 160 for each call unseen**, since the
  library chooses its code by processor. `band_library` changes that.
- **A routine must read no address, no time and no random number.** Else its count moves by itself,
  as that of a table with addresses as keys.
- **A count that falls is no finding.** `cheaper` lists it, so write the baseline again to keep it.
- **Write the baseline again after a new gcc**, or where you change the order of two routines of one
  name. Guard refuses counts of another build. Do so too where a new tallier holds more counts, as
  your compiler then says. Then read the difference in git.
- **It refuses what it could not hold**: a program with no mark, a marked routine that never runs, a
  second thread, or an exit code. Nim drops a routine that your program names nowhere, so Guard
  cannot know of that one.
- **`--flags:"-d:danger"`** adds flags to those of Guard. It refuses `--debugger:native` and
  `--backend:cpp` in most programs, since it cannot tell the allocator from your own code there.

### The acts of a page

Guard holds a page too, as it ships. Write a small program whose marked routines do what a person
does. It runs in your built page, after each script of that page:

```nim
import std/dom
import tallier/probes

proc pressButton() {.apart.} =
  document.querySelector("button").click()
  passTime(16)                                  # page draws one frame in 16 ms

for _ in 0..<11: pressButton()                  # first call stands apart from ten later ones
```

Name your Chromium and your built page, and write the baseline:

```sh
nim r <folder of tallier>/tools/guard.nim --chromium:<path> --page:build/page/works.html \
  tests/probes_page.nim tests/costs_page.nim
```

Then have your drive hold the page to it. It needs no Node and no Playwright:

```nim
import tallier/guards_page
import ../tests/costs_page                      # written by the command, and holds `COSTS`

let host = Host(chromium: path_chromium, page: "build/page/works.html")
for finding in guardPage("tests/probes_page.nim", host, COSTS).findings: echo finding
```

| Count | What it holds, while the marked routine runs |
| --- | --- |
| `Calls`, `CallsInside` | calls of the routine itself, and of each function of a script |
| `Words` | names and numbers of the script that ran; each turn of a loop adds those of its body |
| `WordsFirst` | words of the first call |
| `WordsMiddle`, `WordsMost` | words of the middle later call, and of the dearest one |
| `Copies` | values that Nim copied |
| `Nodes` | elements and texts that the browser made |
| `Styles`, `Layouts` | times that the browser worked out styles, and laid the page out |
| `ElementsStyled` | elements whose styles it worked out then, as a wide rule asks for more |

- **Each count is the same in each fresh browser**, so none takes a band. Guard counts twice before
  it writes a baseline, and refuses a page whose counts differ. Such a page draws from `crypto`,
  reads a mark of `performance`, or opens a frame in a call. It can also hang on the order in which
  two files come as it opens.
- **A call that leaves much garbage counts no `Nodes`**, since the engine takes nodes with it. The
  baseline then says `uncounted: {Nodes}`. Typed arrays of 70 MB in one call did so, and 50 MB did
  not. Each other count stands.
- **Styles that a layout works out itself count too**, as where a rule asks how wide its container
  is. A page with `position-try-fallbacks` can be refused, since its work hangs on the last picture.
- **The head of a loop counts once each time that the loop starts.** So a loop with no body shows no
  turn, as `while (list[++index] !== 9);`.
- **The clock of the page stands still**, and `passTime` alone moves it. Timers then run in order of
  their time, and each animation frame that the page asked for runs once at the end. So a page that
  waits for its first frame needs a `passTime` before the first probe.
- **A start of a tally in a guarded page** looks for no step of the clock, and reads no cost of a
  stage. So its count holds neither, where the first start of a real page does both.
- **The first probe waits until the page has loaded each file that it asks for by itself.** What the
  page does after a timer or a frame waits for your `passTime`.
- **An error stops Guard.** It can be one that no code of the page catches, or a script or a style
  that does not come as the page opens. A page that leaves for another one is an error too.
- **A script that never ends stops Guard too**, once the browser has told nothing for 120 seconds.
  So does a page that still asks for files after that time. `seconds` of `Host` changes it.
- **Give a program that waits to `followProgram`**, as below. Guard refuses `awaitPage` in any other
  program, and a marked routine that is `async`. A program that waits for a timer waits in vain,
  since `passTime` alone moves the clock.
- **Give `script` of `Host`, or `--script:<path>`, what must stand before the page opens.** That
  is a storage that is full, or an object of your own in place of `Worker`. This script counts no
  call and no word, and the baseline names its file.
- **Leave out `--page` for a library.** The program then runs in a blank document, and calls the
  routines that it imports.
- **An event of a script types no letter, captures no pointer, and opens no audio.** So a marked
  routine writes the text itself, and sends the event that your page listens for. A program that
  waits can send input as a person does, as below. A page that waits for its audio answers that
  input alone. A wait after `click()` then never ends, unless `arguments` of `Host` holds
  `--autoplay-policy=no-user-gesture-required`.
- **Sound comes by the clock of the audio**, so each piece of it can fall into another count. Where
  the page listens to a microphone, have your `script` open one that gives no sound.
- **A `PerformanceObserver` hears of marks and measures alone.** Each other entry tells the time of
  the browser, as a slow task or a first picture, and would move a count by itself.
- **What escapes is work that runs outside the routine**: a promise, a message, an observer, a
  `Worker`, and a frame inside the page. So a page that draws after an `await` draws nothing inside
  `passTime`. `probePage` holds the first three, as below. Paint escapes too, as a blur.
- **`ElementsStyled` counts elements, and not the work for each.** On one page, 124 rules under
  `body:has(…)` that matched nothing added 56 ms to a click. They moved no count.
- **Work inside the browser counts as the word that asks for it.** So a longer list shows no rise
  where one `slice` copies it. Guard of a page counts no bytes.
- **Mark no routine that runs inside another marked one.** Guard refuses it, since the inner one
  would cut the count of the outer one.
- **Write the baseline again after a new browser.** Guard refuses counts of another one, of another
  window or of other `arguments` of `Host`.
- **A dialog is turned down**, as a person does with `Escape`, and an animation of styles stands
  still.

**A probe can wait for an answer of the page**, as that of a `Worker`. The page goes on while the
program waits, and its clock stands still. So mark the routine that draws the answer, and not the
wait:

```nim
import std/[asyncjs, dom]
import tallier/probes

proc answers(): int {.importjs: "globalThis.ANSWERS@".}  # page raises it with each answer

proc drawAnswer() {.apart.} = passTime(16)      # page draws answer in its next frame

proc main() {.async.} =
  for number in 1..11:
    document.querySelector("button").click()
    await awaitPage(proc (): bool = answers() == number)
    drawAnswer()

followProgram main()
```

- **Wait for a sign that the page sets with its answer.** That is a button that is on again, an
  `aria-busy` that turns back, or a count. What the page draws in a later frame comes only in
  `passTime`, so a wait for that never ends.
- **A page that draws its answer in the same turn** has drawn it before the wait ends. So no marked
  routine holds that drawing, and `probePage` does, as below.
- **`awaitPage` asks at each picture of the browser**, so its question only reads. It ends one
  picture after the yes, so each observer of the page ran. The program may also await a promise of
  the page, which gives no such picture.
- **Give `followProgram` the promise of the program itself**, and one for each helper that you do
  not await. Guard refuses a wait that is open at the end. But a helper that nobody follows, and
  that awaits a promise of the page alone, can lose its later calls in silence.
- **`seconds` of `Host` bounds all waits** between two marked calls together.
- **Start a `ResizeObserver` inside `probePage`, or in a routine with no mark**, where the program
  waits for it. The browser often loses its answer while Guard stops the page for a marked routine,
  and Guard then refuses the program.

**`probePage` counts all that the script of the page does between two moments**, with the drawing of
an answer among it. Put the act and its wait into the block:

```nim
proc isBusy(): bool = document.querySelector("button").getAttribute("aria-busy") == "true"

proc main() {.async.} =
  for _ in 1..11:
    probePage drawAnswer:
      document.querySelector("button").click()
      await awaitPage(proc (): bool = not isBusy())

followProgram main()
```

- **No call and no word of the program counts there**, since a wait asks the page again and again.
  So it holds no work of a library that the program itself imports. A node that the program makes
  counts, as each other one.
- **Ask the document in that wait, and no function of the page.** The wait asks again and again, so
  such a function counts each time, and Guard then refuses the page as it counts in two browsers.
- **Close the block with a wait** where the page draws in a promise. Such work runs after a block
  with no wait, and counts in no block or in the next one.
- **Pass a frame of the page between two questions** where the page draws in a frame of its own. Its
  clock stands still in a wait, so the sign of such a drawing would never come:

  ```nim
  while not isDrawn():
    passTime(16)                               # frame that page asked for
    await awaitPage(proc (): bool = true)      # turn in which its answer can come
  ```

- **Nobody counts styles and layouts there**, and the baseline says so by `uncounted: {Styles,
  Layouts, ElementsStyled}`. The browser draws by its own time while the program waits, so one pass
  more falls into some runs. A script that forces a layout still shows by its words, since
  `offsetWidth` is one.
- **The inside of a `Worker` counts nowhere.**
- **Mark no routine inside the block**, since Guard refuses one count in another.

**`probeLoad` counts what the page does as it opens**, in a program that waits or in one that does
not:

```nim
probeLoad openPage                              # stands at any place in program, once
```

- **It ends one picture after the files and the messages of the page came.** So it holds the
  scripts, the promises, and the observers that run with that picture. What the page asks of a timer
  or a frame comes in `passTime`.
- **Its cost names `Nodes`, `Styles`, `Layouts` and `ElementsStyled` under `uncounted`.**
- **Some loads count otherwise in two browsers.** The answer of a `Worker` or of a database can come
  before the count ends, or after. And an observer of size in a long page runs with each picture
  that the browser draws meanwhile. Guard refuses such a program in most runs, and in the others its
  baseline can move with no change of the page. So leave this line out there.
- **Guard refuses a load that goes on to another page**, or that reloads itself.

**`sendMouse`, `sendWheel`, `sendTouch` and `sendKey` give the page the input of a person.** A drag
can capture its pointer so, two fingers go down at once, and `Tab` moves the focus:

```nim
probePage turnView:
  await sendMouse(Press, 400, 300)              # places count from corner of window
  for step in 1..10: await sendMouse(Move, 400 + 10 * float(step), 300)
  await sendMouse(Release, 500, 300)

probePage pinchView:
  await sendTouch(Press, [(200.0, 300.0), (600.0, 300.0)])
  await sendTouch(Move, [(300.0, 300.0), (500.0, 300.0)])
  await sendTouch(Release, [])

probePage zoomIn: await sendWheel(400, 300, -120)  # 120 pixels up, as one notch

probePage moveFocus: await sendKey("Tab")         # down and up at once

probePage flyView:
  await sendKey(Press, "w")                     # stays down until its release
  for _ in 1..10: passTime(16)
  await sendKey(Release, "w")
```

- **Each one ends one picture after the page took it.** So its handlers ran, and those of what the
  browser derives from it, as a hover or a new selection. What they ask of a frame comes in
  `passTime`, as after each other act.
- **Await each one**, since the browser joins moves that wait together.
- **Close an act before the block with a wait**, as `focus()`. Else the browser can tell the page of
  it inside the block.
- **`sendKey` takes a letter, a digit, or a key that moves**, as `Enter`, `Escape` or `ArrowDown`.
  `is_shifted = true` types a capital, and it refuses a digit. No key of Shift goes down with it,
  and a key that is held never repeats.
- **Each event of a touch comes a second after the last one**, by the time that it bears. So two
  taps never join, and a page follows the finger and never rolls on.
- **`sendMouse(Press, x, y, Right)` holds the right button** until the next release, so moves
  between both drag with it. Guard refuses a second button beside it, and a press outside the
  window. No double click is there.

It needs Linux with `setpriv`, and Chromium 159 was tried.

## Build and test

```sh
nim r koch check                  # from repository root: every check a pull request runs
nim r koch test contributor/common/tallier   # suites of this project alone
nim r koch drive contributor/common/tallier  # pages in real Chromium
```

The suites need gcc, Node, binutils and valgrind, and the drive needs Chromium. `nim r
tools/build.nim system` lists the packages. This project publishes no page.

## Status

The import works on a page and in a compiled program on Linux, with Nim 2.4.4 and 2.4.0. Inspect
counts what a compiled routine ran, or how often each line of a script ran. Guard holds the calls,
the instructions and the bytes of compiled routines, and the work of a page. Unreviewed by a
human.
