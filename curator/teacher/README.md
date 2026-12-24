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
more. So the works show which reading of a profiler names which fault. `PROVENANCE.md`, Planted
faults, maps each one.

To copy the ring alone, leave out `src/works.nim`, `src/works/`, `app/`, `pages/`, `tools/`,
`tests/browser/`, `tests/suites_works.nim` and the two stubs `tests/test_works*.nim`.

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
binaries/works --work:lace --picture
binaries/works --work:texts --fault:all
```

This needs the compiler that the project pins in `teacher.nimble`, and git. The tests run as
a matrix over `-d:teacher.modulus=4` and `-d:teacher.modulus=5`. The works need the ring of five
steps, and `app/nim.cfg` sets it for the page and the program.

## Status

Every ring law is verified by exhaustive enumeration, in both ring sizes. The laws of the works
hold in C and in JavaScript. No profiler reads the works yet: that waits for `curator/tallier`.
Unreviewed by a human.
