# Figures of the port

This file holds what the runs of the port measured on 2026-12-31, where `proposal.md` gives the
result alone. The sources, the compilers and the machine are those of its Evidence.

## Build and run of each suite

Each row is one clean build and run of the suite of that algebra, alone on the machine. `Lines`
counts the lines that the program of `regress.md` prints. Both compilers print the same bytes there.

| Algebra | Lines | Nim 2, s | Nimony, s | Ratio | Nimony, CPU s | Nim 2 again, s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| rga2d | 6 642 | 2.0 | 3.8 | ×1.9 | 10.6 | 1.1 |
| rga3d | 11 186 | 2.2 | 4.2 | ×1.9 | 11.4 | 1.2 |
| rga4d | 21 334 | 2.5 | 5.3 | ×2.1 | 12.0 | 1.5 |
| rga5d | 47 694 | 3.7 | 10.4 | ×2.8 | 17.6 | 2.8 |
| rga6d | 125 850 | 9.4 | 31.5 | ×3.4 | 38.8 | 8.8 |
| cga3d | 11 620 | 2.1 | 4.2 | ×2.0 | 11.1 | 1.3 |
| cga4d | 21 982 | 3.2 | 5.7 | ×1.8 | 12.4 | 1.7 |
| cga5d | 48 732 | 4.7 | 12.4 | ×2.6 | 19.4 | 3.4 |
| cga6d | 127 630 | 10.7 | 37.9 | ×3.5 | 45.3 | 9.7 |

A second run of the same source takes Nimony 0.0 s to 0.1 s, since it builds and links nothing
again. Nim 2 links and runs again, as the last column gives.

The port of 2026-11 took 40.4 s at rga4d where Nim 2 took 4.0 s, on another machine. So its ratio
was ×10.1, and the ratio is ×2.1 now.

## What the constants cost

Nimony builds one program for each constant that calls a function. A module that imports such a
constant evaluates it again (Y50 of `upstream.md`). So the first layout of this port took 38 s for a
clean build of the library at rga4d, with a constant in most modules. With two constants that need a
program, both in the last module that must read them, it takes 4.6 s.

One chain of modules shows the growth. Each module holds one constant, computed from the one before:

| Modules | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Programs that run | 1 | 3 | 7 | 15 | 31 | 63 |
| Clean build, s | 0.4 | 1.0 | 2.2 | 4.7 | 10.0 | 20.7 |

## Kernels

Each row is one kernel of a danger build of the rigid algebra at that dimension, in ns for each
call. The routine of a kernel is not inlined, and both compilers run the same source. The figure is
the least of 9 runs in turns, on one fixed core. The sums of the results are equal.

| Dimension | Kernel | Nim 2, ns | Nimony, ns | Nimony to Nim 2 |
| --- | --- | ---: | ---: | ---: |
| 4D | `wedgeDot` | 38.1 | 38.0 | ×1.00 |
| 4D | `wedge` | 16.5 | 16.3 | ×0.99 |
| 4D | `antiwedge` | 17.9 | 17.5 | ×0.98 |
| 4D | `complement` | 2.7 | 2.6 | ×0.96 |
| 4D | `unitize` | 4.9 | 4.9 | ×1.00 |
| 4D | `+` | 3.3 | 3.0 | ×0.91 |
| 4D | `-` | 2.6 | 2.6 | ×1.00 |
| 4D | `grade` | 22.3 | 5.1 | ×0.23 |
| 5D | `wedgeDot` | 170.2 | 166.4 | ×0.98 |
| 5D | `wedge` | 49.2 | 48.0 | ×0.98 |
| 5D | `antiwedge` | 47.7 | 48.5 | ×1.02 |
| 5D | `complement` | 3.7 | 3.8 | ×1.03 |
| 5D | `unitize` | 9.3 | 9.4 | ×1.01 |
| 5D | `+` | 5.1 | 5.1 | ×1.00 |
| 5D | `-` | 3.7 | 3.9 | ×1.05 |
| 5D | `grade` | 34.9 | 24.5 | ×0.70 |
| 6D | `wedgeDot` | 821.9 | 836.3 | ×1.02 |
| 6D | `wedge` | 187.3 | 168.8 | ×0.90 |
| 6D | `antiwedge` | 184.3 | 169.2 | ×0.92 |
| 6D | `complement` | 23.9 | 11.3 | ×0.47 |
| 6D | `unitize` | 39.6 | 49.7 | ×1.26 |
| 6D | `+` | 54.6 | 23.3 | ×0.43 |
| 6D | `-` | 34.9 | 20.7 | ×0.59 |
| 6D | `grade` | 57.3 | 30.2 | ×0.53 |

`grade` reads the grade of each basis, and then tests whether a multivector has mixed grades.

Three forms of the port were slow at first, and the table holds the repaired ones:

- **`for b in Basis`.** The loop of Nimony made `-` 9 times slower at 4D, and `unitize` 6 times. L8
  of `deviations.md` gives the cause and the repair.
- **`+` over the bases of a type.** It took 3 times the time of Nim 2 at 5D (L9).
- **Grade from the name of a basis.** It took twice the time of Nim 2. A table that the program
  fills at its start takes a fifth (L3).

## In a browser

Nimony also builds for a browser, as JavaScript through `nimony j`, and as WebAssembly through
`nimony w`. The pages of this project run the JavaScript of Nim 2. The port builds for both with no
change, and the program of `regress.md` prints the bytes of Nim 2:

| Build | Algebras | Lines that differ |
| --- | --- | ---: |
| `nimony j` in Node | rga3d, rga4d, cga3d, cga5d | 0 |
| `nimony w` in Node | rga3d, rga4d, cga5d | 0 |
| `nimony n`, native with no libc | rga4d, cga5d | 0 |

Each row below is one kernel at rga4d, in danger builds, in ns for each call in Node 22.24.0. The
figure is the least of 3 runs of 2 million calls, less the start of Node. The sums are equal.
`trial.md` holds what a whole page gains from them.

| Kernel | JavaScript of Nim 2 | JavaScript of Nimony | Ratio | WebAssembly | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| `wedgeDot` | 549 | 228 | ×0.41 | 102 | ×0.19 |
| `wedge` | 367 | 134 | ×0.36 | 55 | ×0.15 |
| `antiwedge` | 360 | 134 | ×0.37 | 50 | ×0.14 |
| `complement` | 280 | 81 | ×0.29 | 25 | ×0.09 |
| `unitize` | 528 | 1847 | ×3.49 | 80 | ×0.15 |
| `+` | 857 | 98 | ×0.11 | 41 | ×0.05 |
| `-` | 284 | 67 | ×0.24 | 21 | ×0.07 |
| `grade` | 283 | 277 | ×0.98 | 52 | ×0.18 |

- **Why Nim 2 is slow there.** Each result is an array of 128 bytes, which costs a browser about 0.5
  µs to allocate (`trial.md`). Its JavaScript also copies each result and each `let` of a
  multivector. Nobody split the two for these kernels.
- **Why `unitize` is slow as JavaScript.** Nimony computes `sqrt` in software there (Y54 of
  `upstream.md`).
- **Size.** The program of one kernel takes 55 KB as JavaScript of Nim 2, 514 KB as JavaScript of
  Nimony, and 46 KB as WebAssembly. Compressed by gzip, that is 8 KB, 50 KB and 15 KB.

## The mode for Nim 2

`nimony --compat` reads a source as Nim 2 does, so that a library can move in steps. It does not
build this library, by a run at `a02d1c5c4` on 2026-12-31. `pga/algebra.nim` alone gives 107 errors,
and `pga/operators.nim` 189. With `{.feature: "v2".}` in each module, they give 80 and 188.

The operators fail for reasons that no option lifts. A small program showed each one:

- **A table reaches a macro as a tree.** A macro with a parameter `static[int]`, or with a `static`
  table, gets the tree of its argument, and no value.
- **A macro sees no type of its module.** It finds neither an enum of its own module nor one of the
  module that calls it.
- **Parts of `std/macros` are missing**, as `quote`, `newEnum` and `newLit`. So is `std/strformat`.
- **A constant finds no routine below it.** A routine can call a later one, and a constant cannot.
- **A `static` parameter cannot be a set**, as in the mode of Nimony itself.

So the plugin and the order of the constants come first under each mode. A macro that takes its
number as `untyped` works, and so does `parseStmt` from another module.

## Forms of Nimony, and which the port takes

Nimony has a form of its own for many things that the library does. Each row gives one, and what a
trial showed on 2026-12-31.

| Form | Trial | In the port |
| --- | --- | --- |
| `&` on a tuple, for text with values | each message builds and reads the same | yes (B1) |
| `{.dirty, untyped.}` on a template that borrows | an importer calls each operator | yes (L5) |
| `{.untyped.}` on a generic routine with `when` | each kind of grade takes its branch | yes (L6) |
| `write` for a type, which `echo` calls | `echo m` prints a multivector | yes (B3) |
| `$` of a tuple, for the text of an object | gives the text of Nim 2 | yes (B3) |
| Folder `deps` for a plugin | builds as before | yes (S4) |
| `{.assume.}` for a natural exponent | the power builds | yes (L12) |
| One `[]` that returns `var` | refused, since a multivector is a plain value | no (L7) |
| A constant of a `range` type, as a check | stops the build, and gives no reason | no (L2) |
| `{.feature: "staticContracts".}` | refuses each `array[Basis, T]` read by a parameter | no |
| Plugin `avoidtemps`, against temporary values | 0.93 to 1.05 times the time | no |
| Operators of `std/broadcast` | not timed | no |

- **`staticContracts`** asks for a proof of each bound. The compiler does not take it as known that
  a value of `Basis` lies in `Basis`. So 5 of the 6 modules fail that a trial marked.
- **`avoidtemps`** turns `m + n - p` into sums in place. gcc removes those temporary values already.
  The times are those of two chains of three sums, at 4D and 5D, in danger builds. It also asks for
  five operators that the library lacks.
- **`std/broadcast`** fills each result with zeros before it writes it, as its source shows.

## Forms of the plugin

| Form | Lines | Result |
| --- | ---: | --- |
| Port of 2026-11, one program that builds trees | 490 | replaced |
| Operators alone, built as trees | 145 | same code, longer |
| Two programs that write text | 128 | same code, and 0.3 s slower to build |
| One program that writes text | 138 | in the port, with the docs of each routine |

## What the tests do not see

Three faults were set by hand in the port at rga4d, one at a time:

- **No negation in the plugin.** 6 tests of the suite fail, and 5971 of the 21 334 regression lines
  differ.
- **`13` in place of `31` in the order of the bases.** The suite passes whole. The regression
  program does not build, since it names each basis.
- **One bit more in the count of swaps.** Nothing fails. The bit is always 0 there, since the two
  bases share no factor, so this fault changes no result.
