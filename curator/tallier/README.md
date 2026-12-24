# tallier

A tallier is a person who keeps count. This project is the profiler that each project can import. It
times each stage that the importer names. It also counts what that stage copies, fills and
allocates. On a page, it counts the elements that the stage makes and the sizes that it reads.

- **It is always built in, and it measures only between `start` and `stop`.** While it is stopped,
  a release build of gcc runs no instruction more for any copy, fill or block. One of clang runs
  about one more for each. On a page, the routines of the page stand again at the stop.
- **It draws nothing and holds no word.** Each figure comes as data, and the importer shows it in
  its own style, with its own words.
- **A figure that it cannot take is absent, and never 0.** `Instrument` says how far each count
  reaches, and why it reaches no further.

It works for a page, for a window, for a program in the terminal and for a library. [The shared
issue on profilers (#1698)](https://github.com/mraxilus/delegations/issues/1698) holds the faults
that it must show.

## How to use it

Name your stages, hold one `Tally`, and start it when a person opens your panel:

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
| Library | `TALLY_PAGE.batch(1000): operator()` in a test | `reading(Unit.Call)` |

- **An act whose result comes later** takes `TALLY_PAGE.begin(Stage.Undo)` and
  `TALLY_PAGE.finish(Stage.Undo)`. Where two of one name can overlap, as two loads, keep the number
  that `begin` gives, and pass it to `finish`.
- **A stage holds no `await`.** Stages nest, so a stage that waits takes in those that open
  meanwhile. Use an act for such work.
- **Counts slow what they count.** Small copies on a page run about three times slower while tallier
  counts them. For times as they are, use `TALLY_PAGE.start(is_counting = false)`. A tally that
  measures already ignores a second `start`, so stop it before you change this.
- **A second cut of the same time** is a second `Tally`, over an enum of its own.
- **`count` is a pure routine**, so a `func` that takes the `Tally` as a `var` parameter can call
  it.
- **`Instrument.unseen` names the work that no figure shows**, such as painting. Say it in your
  panel, so that nobody takes silence for health.
- **An act from a key to the painted frame** takes `TALLY_PAGE.actPainted(Stage.Undo, event)` on a
  page.
- **Sums stay in tallier.** `mean`, `median` and `most` take the last readings, and `as_ran = true`
  takes only those in which the stage ran. `times` and `shares` give the line and the curve of frame
  times, and the count of readings behind it. Never build a reading for each frame, since one takes
  0.15 ms on a page.
- **A `Worker` of a page** holds a `Tally` of its own. Send `toObject` of its reading as a message,
  and take it back with `toReading(Stage)`.
- **`-d:tallier.readings=960`** keeps more frames with their rows than the 480 of the default.
  `-d:tallier.times` does the same for the 2,048 times.

## What it counts

| Measure | Page | Compiled program on Linux |
| --- | --- | --- |
| `Time` | whole, in steps of 0.1 ms in Chromium | whole |
| `Copies`, `BytesCopied` | at least | at least |
| `Fills`, `BytesFilled` | absent | at least |
| `Allocations` | at least: typed arrays alone | whole or absent, by the build |
| `BytesAllocated` | at least: typed arrays alone | whole or absent, by the build |
| `BytesHeld` | absent | at least: the thread that asks. Absent with `-d:useMalloc` |
| `Elements`, `SizesRead` | at least | absent |

- **What escapes in a compiled program** is a copy or a fill that the compiler writes inline.
- **What escapes on a page, among copies and blocks,** is a part of a list passed as an open array,
  and the `slice` of a typed array.
- **What escapes on a page, among elements,** is one that the parser of the page makes, one from
  `outerHTML` or `new Image()`, and what a `<template>` holds. The size of the window escapes too.
- **A typed array names its real constructor while tallier counts.** So a comparison of its
  `constructor` with the global name fails then. `instanceof` holds.
- **Two scripts of one page can both import tallier.** Each one counts whole, whoever stops first.
- **Allocations are whole with `-d:nimAllocStats`,** and with `-d:useMalloc`, which gives their
  bytes too.

**Set `-d:nimAllocStats` in the `nim.cfg` of a compiled program**, since a default build of Nim
takes its memory where no import can see it. On Windows and macOS the import gives times alone, and
nobody ran it there. With a C library other than glibc, as musl, the linker stops at
`__real___memcpy_chk`.

## Build and test

```sh
nim r koch check                  # from repository root: every check a pull request runs
nim r koch test curator/tallier   # suites of this project alone
nim r koch drive curator/tallier  # page in real Chromium
```

The suites need gcc, Node, `nm` and valgrind, and the drive needs Chromium. `nim r tools/build.nim
system` lists the packages. This project publishes no page.

## Status

The import works on a page and in a compiled program on Linux, with Nim 2.4.4 and 2.4.0. The command
that counts one function alone, and the test that holds its counts, come next. Unreviewed by a
human.
