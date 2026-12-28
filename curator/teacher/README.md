# teacher

The domain-neutral worked example under the curator root. A teacher shows others how. So a new
project copies this one, which carries the full project shape. It has two parts.

## The ring

`src/teacher.nim` is the small part, and a project with no page copies it alone. It exercises the
compile-time mechanisms that the constitution asks for:

- a build-time configuration validated statically;
- a distinct type over a range;
- a symbolic operator with a named alias, and a poisoned operator;
- a Unicode identifier, and a section banner;
- a test matrix over two ring sizes;
- a nimble file, provenance and glossary.

It replicates no authority. The static pass reads it on every run, and `koch list-projects` names
it when its own code changes.

## The works

`src/works.nim` is the part for a project with a page or a long-running program. It draws three
pictures, an attractor, a Julia set and a lace, and it searches a list of 20,000 short texts.
**Each work can plant a fault in its frame.** The picture then stays the same, and the frame costs
more.

**`curator/tallier` measures each stage of a frame,** and the works show how a project takes it:

- The page draws a curve of its frame times, and a list of the stages with their time. Each row also
  says what its stage copied, built or read. So a fault shows by name.
- The terminal program prints the same figures as a table.
- Inspect counts what each routine calls and writes, where those figures stand still. The test
  `tests/test_works_inspected.nim` runs it on `tests/programs/frame.nim`.
- A test fails where tallier names no fault. `PROVENANCE.md`, Planted faults, maps each fault to the
  count that names it, and gives the reason of each gap.

To import tallier in your own project, read `app/counts.nim`, `app/costs.nim` and `app/panel.nim`,
in that order.

To copy the ring alone, leave out `src/works.nim`, `src/works/`, `app/`, `pages/`, `tools/`,
`tests/browser/`, `tests/programs/`, `tests/suites_works.nim` and the stubs
`tests/test_works*.nim`. Leave out `nim.cfg`, `atlas.config` and `atlas.lock` too, and the
requirement of tallier in `teacher.nimble`.

## Build and test

```sh
nim r koch check                 # from repository root: every check a pull request runs
nim r koch test curator/teacher  # this project alone, each stub
nim r koch drive curator/teacher # page in Chromium, and its font faces
```

These run in this folder:

```sh
nim r tools/build.nim page       # build/page/works.html, one file that loads nothing else
nim r tools/build.nim measure    # time of frame for each picture and fault, in Chromium
nim r tools/build.nim terminal   # binaries/works
nim r tools/build.nim blocks     # binaries/works_blocks, which counts blocks of memory
binaries/works --work:lace --picture
binaries/works --work:texts --fault:all           # each stage: time, steps, copies, memory held
binaries/works_blocks --work:texts --fault:built  # blocks; its times are not those of `works`
```

Inspect prints each routine that a small program ran, with its calls, instructions and bytes. The
program prepares each work and then draws one frame, so compare a fault with `Lean`. Name either one
in `works.form`:

```sh
nim r dependencies/tallier/curator/tallier/tools/inspect.nim \
  --flags:"-d:release -d:teacher.modulus=5 -d:works.side=32 -d:works.points=100 \
  -d:works.texts=100 -d:works.form=Called" tests/programs/frame.nim
```

This needs the compiler that the project pins in `teacher.nimble`, and git. `nim r tools/build.nim
system` lists the other packages. The tests run as a matrix over `-d:teacher.modulus=4` and
`-d:teacher.modulus=5`. The works need the ring of five steps, and `app/nim.cfg` sets it for the
page and the program.

## Published pages

| Built file, under `build/` | Page |
| --- | --- |
| `page/works.html` | https://claude.ai/artifact/LrWZayQawMQo94pWs1xRgn |

## Status

Every ring law is verified by exhaustive enumeration, in both ring sizes. The laws of the works
hold in C and in JavaScript. Tallier names 13 of the 14 faults, and one of them by Inspect alone.
Nothing counts the last one, a blur that nobody sees. Unreviewed by a human.
