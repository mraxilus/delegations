# Figures of the port

This file holds what the runs of the port measured on 2026-11-15, where `proposal.md` gives the
result alone. The sources, the compiler and the machine are those of its Evidence. `deviations.md`
gives each cause that a row names, as R4 or X3. Where a figure comes from an earlier port, its text
says so. All times come from one shared machine.

## Build of each suite

Each row is one clean build of the suite of that algebra, on 4 cores. The builds of Nimony shared
the machine with other runs until the last algebra began, so their wall times include waits. The
processor time, the peak of memory and the cache are those of Nimony. The last two columns give the
size of each binary. `Lines` counts the lines that the program of `regress.md` prints. Both
compilers print the same bytes there.

| Algebra | Lines | Nim 2, s | Nimony, s | CPU, s | Peak, MB | Cache, MB | Nim 2, KB | Nimony, KB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| rga2d | 6642 | 3.9 | 38.5 | 121.6 | 80 | 180 | 752 | 141 |
| rga3d | 11186 | 3.9 | 39.5 | 120.5 | 117 | 187 | 755 | 177 |
| rga4d | 21334 | 4.8 | 37.3 | 112.1 | 101 | 214 | 772 | 173 |
| rga5d | 47694 | 8.6 | 47.6 | 126.8 | 134 | 328 | 798 | 225 |
| rga6d | 125850 | 17.7 | 92.2 | 177.5 | 432 | 806 | 874 | 245 |
| cga3d | 11620 | 5.6 | 40.9 | 125.6 | 111 | 194 | 718 | 171 |
| cga4d | 21982 | 5.4 | 47.7 | 141.8 | 95 | 235 | 732 | 172 |
| cga5d | 48732 | 9.2 | 55.7 | 140.0 | 160 | 406 | 761 | 228 |
| cga6d | 127630 | 19.6 | 119.3 | 210.7 | 657 | 1200 | 840 | 256 |

On a quiet machine, rga4d takes 40.4 s against 4.0 s, and rga6d takes 96.5 s against 11.1 s. A build
of the same source again takes 0.0 s, where Nim 2 takes 2.7 s and 9.8 s. After a touch of the test
file, rga4d takes 1.4 s and rga6d 2.9 s. After an edit of `emitters.nim`, they take 23.6 s and
44.8 s, and each checks 10 of 75 modules again.

## Where the build time goes

One traced build of rga4d gives the processor time of each group of programs.

| Program | CPU, s | Share | Programs |
| --- | ---: | ---: | ---: |
| Program that you build | 6.5 | 5.7% | 1 |
| Plugin program `emitters` | 12.2 | 10.6% | 1 |
| Constant programs | 95.8 | 83.3% | 41 |
| `nimony`, `nifmake` and `sh` | 0.6 | 0.5% | 1 |
| Total | 115.1 | 100% |  |

- **Constants take most of it.** Nimony compiles one program for each constant that needs a call,
  and each one compiles the C of its whole import closure again. The C compiler takes 54% of the
  total.
- **`let` in place of `const` saves about a quarter.** With the values of X3 as `let`, 42 programs
  replace 51. Then rga4d takes 35.8 s in place of 46.9 s, and rga6d 83.6 s in place of 121.0 s. This
  pair ran on an earlier layout of the port.
- **One plugin program replaced four.** The nine suites take 1277 s of processor time. An earlier
  layout took 3904 s, with one program for each macro and a `seq` for each cell. Nobody measured
  each of the two changes alone.

## Copies of C, and a compiler cache

These builds used an earlier port, sources `fef11774c3c8eb52`, in which `cayleys.nim` was one file.

One rga4d build left 1126 C files, and 240 of them are distinct. In another traced build, the
copies take 38.9 s of the 55.3 s of the C compiler. A compiler cache removes a part of that. These
clean builds used `ccache` 4.9.1, through a wrapper that runs each call from the folder of its file:

| Cache | rga4d, wall | rga4d, CPU | rga6d, wall | rga6d, CPU |
| --- | ---: | ---: | ---: | ---: |
| No cache | 34.6 s | 102.5 s | 84.8 s | 158.5 s |
| Empty cache, with wrapper | 29.8 s (−14%) | 80.5 s (−21%) | 82.5 s (−3%) | 137.1 s (−14%) |
| Full cache, with wrapper | 21.7 s (−37%) | 56.8 s (−45%) | 69.7 s (−18%) | 107.7 s (−32%) |
| Empty cache, no wrapper | 49.8 s (+44%) | 152.9 s (+49%) | – | – |

The first two rows of rga4d are means of 2 builds, and each other figure is one build. So a change
of 3% or less is no change. With the cache that rga4d filled, rga6d takes 79.4 s of wall time and
122.9 s of processor time.

With the wrapper, an empty cache answers 80% of the 1171 calls of rga4d. Without it, `ccache`
compares the path of each file, so a copy in another folder misses. Then 45 calls hit, and the build
is slower than with no cache.

## Kernels

Each row is one kernel of a release build of the rigid algebra at that dimension, in ns for each
operation. It is the median of 10 runs in turns, on one fixed core. Each checksum is the same under
both compilers. Half of the medians lie within 0.5% of their minimum, and all within 13%. The last
column adds `-d:useLibcIo`, so that Nimony calls the `sqrt` of libc.

| Dimension | Kernel | Nim 2, ns | Nimony, ns | Nimony to Nim 2 | With libc |
| --- | --- | ---: | ---: | ---: | ---: |
| 4D | `wedgeDot` | 44.1 | 44.4 | ×1.01 | ×1.00 |
| 4D | `wedge` | 22.4 | 18.3 | ×0.82 | ×0.81 |
| 4D | `antiwedge` | 17.1 | 17.2 | ×1.01 | ×1.00 |
| 4D | `complement` | 2.4 | 2.4 | ×1.00 | ×1.00 |
| 4D | `unitize` | 19.8 | 34.1 | ×1.72 | ×0.98 |
| 4D | `subset` | 43.5 | 44.6 | ×1.02 | ×1.37 |
| 5D | `wedgeDot` | 193.0 | 211.4 | ×1.10 | ×1.10 |
| 5D | `wedge` | 60.4 | 65.0 | ×1.08 | ×1.08 |
| 5D | `antiwedge` | 58.1 | 66.2 | ×1.14 | ×1.12 |
| 5D | `complement` | 6.5 | 21.6 | ×3.31 | ×3.50 |
| 5D | `unitize` | 27.9 | 58.7 | ×2.10 | ×1.52 |
| 5D | `subset` | 69.6 | 135.5 | ×1.95 | ×1.94 |
| 6D | `wedgeDot` | 1358.5 | 1597.2 | ×1.18 | ×1.18 |
| 6D | `wedge` | 237.6 | 213.9 | ×0.90 | ×0.90 |
| 6D | `antiwedge` | 251.3 | 214.1 | ×0.85 | ×0.90 |
| 6D | `complement` | 63.6 | 35.0 | ×0.55 | ×0.74 |
| 6D | `unitize` | 90.5 | 108.5 | ×1.20 | ×1.05 |
| 6D | `subset` | 179.3 | 314.6 | ×1.75 | ×1.77 |

- `unitize` is slow through the own `sqrt` of Nimony (B15, R1).
- At 5D, a result takes 256 bytes, and gcc keeps copies of it in memory (R4, R5).
- `subset` counts bits at each access (L8, R2). Nobody examined the rest of its gap at 5D and 6D, or
  why it is slower with libc at 4D.
- Nobody examined why `wedge` runs faster than under Nim 2 at 4D and 6D, and `antiwedge` and
  `complement` at 6D.

## Tests of Nimony with the patches

Ten folders of the tests of Nimony lie nearest to the code that `compiler.md` patches. They are
`const`, `consteval`, `iter`, `generics`, `templates`, `object`, `modules`, `errmsgs`, `plugins` and
`borrows`. Each one passes with the nine patches and without them. The full suite did not run.

## Port on Nimony master

A copy of the port ran on master `1df3edf5` (2026-11-14).

- Master fixes six of the nine patches: C1, C4, C5, C6, C7 and C9.
- Its rule on a `range` parameter forces 3 small changes of the source.
- With C2, C3 and C8, the copy passes all nine algebras, with the same bytes as Nim 2.
- With 5 more changed lines it needs C2 alone, and with 31 more lines it needs no patch. Both ran at
  rga3d and cga3d alone.
- A clean build takes 2.3 to 2.6 times the processor time of the pinned compiler, on a loaded
  machine. Each module that evaluates a constant builds its imports again, by the design of master.

## What the suites do not see

The review changed 22 parts of the port on purpose, one at a time. The suites and the regression
program of rga3d missed 20 of them. One was a `check` that does nothing, and another was an `=~`
that loses its scale. So `regress.md` also prints the configuration, the arithmetic of grades, each
constructor in both forms, and `=~` at five magnitudes. A self-test compares the failure paths. Now
each of the 20 changes fails a check, apart from two that only weaken the tests.

## Optional changes

The review kept these 20 changes out of the port, since each one is a trade-off, or undoes a choice
of the Architect. Each one is a patch in the archive of the port, which the Architect holds. O3 did
not run, since it needs a fix of Nimony. O17 and O19 fail only where they change on purpose what the
check expects. Each other one passes its check at rga3d and cga3d.

- **O1.** `FLOAT_WIDTH notin [32, 64]` in the check of the float width. For it: it is nearer to the
  text of the library. Against it: it compiles one more program.
- **O2.** `TOLERANCE_ABS` as `1.0 / 10.0^FLOAT_TOLERANCE`. For it: it gives the bits of Nim 2 at
  each tolerance, where 9 differ today (B15). Against it: it leaves the text of the library.
- **O3.** No constant `BASIS_NAMES`. For it: it is one statement, as in the library. Against it: it
  needs the fix of nested routines (S10).
- **O4.** The comment "Used in" of the library. For it: it keeps the words of the library. Against
  it: one line is 102 characters long.
- **O5.** The tables back in `cayleys.nim`. For it: 179 lines equal those of the library. Against
  it: it undoes the split into modules that the Architect chose.
- **O6.** `[]=` of a table that takes a `seq`. For it: 21 places keep `@[...]`. Against it: it moves
  away from P12, `cayley-cells`.
- **O7.** Public fields of `BasesSigned`. For it: patch C3 goes. Against it: it adds 2 public names,
  which P12 keeps private.
- **O8.** `slice` takes its cell as it is. For it: it is the line of P12. Against it: it moves away
  from the library at pin.
- **O9.** The `static(...)` branch of `[]` back. For it: it is the text of the library. Against it:
  that branch never runs under Nimony (X2), unless candidate 1 of `proposal.md` lands.
- **O10.** No helper `formatSigned`. For it: no routine stands that the library lacks. Against it:
  one line becomes three.
- **O11.** `lenientFloats` in two modules of the library. For it: two loops equal those of the
  library. Against it: it allows each silent narrowing of a float there.
- **O12.** `lenientFloats` in the suite. For it: the line of `gauss` equals that of the library.
  Against it: it loosens each narrowing in the tests (L26).
- **O13.** A template `defineOperator` around a plugin template. For it: the 29 calls have the text
  of the library. Against it: it adds two declarations.
- **O14.** O13, with the table in a `static` block. For it: patch C2 goes, and C3 too with O7.
  Against it: rga3d compiles 21 more programs, and cga3d 27.
- **O15.** `const ELEMENTS` in the suite. For it: it is the text of the library. Against it: it
  compiles one more program (X3).
- **O16.** `const` in two tests. For it: it is the text of the library. Against it: it compiles 6
  more programs (X3).
- **O17.** An exit hook through `atexit` of C. For it: the suite ends as in the library. Against it:
  the tests then need libc.
- **O18.** Other words in four comments of the emitters. For it: they are the words that the port
  had. Against it: nothing of weight.
- **O19.** The cell in the text of P12, as at `bcd548af`, which holds O8 too. For it: the library
  and the port share one cell once P12 lands. Against it: it moves away from the library at pin, and
  a check of a cell gives the message of P12.
- **O20.** `%+G` through `snprintf` of C. For it: `$` takes 0.74 of the time of Nim 2, where it
  takes 1.12 now (R7). Against it: it imports libc.
