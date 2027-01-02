# Figures of the port

This file holds what the runs of the port measured, where `proposal.md` gives the result alone. The
sources, the compilers and the machine are those of its Evidence. The times of the suites and of the
kernels are of 2027-01-02, with the proposals of layer 0 on both sides. Those of layer 0 and of
forced inlining are of 2027-01-01, when `Bases` held a mask. A figure of 2026-12-31 says so.

## Build and run of each suite

Each row is the clean build and run of the suite of that algebra, alone on the machine, as the
median of 3 rounds. One round differs from it by up to 14% with Nimony, and by 29% with Nim 2.
`Lines` counts the lines that the program of `regress.md` prints, where both compilers print the
same bytes.

| Algebra | Lines | Nim 2, s | Nimony, s | Ratio | Nimony, CPU s | Nim 2 again, s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| rga2d | 7 194 | 3.5 | 12.3 | ×3.5 | 32.2 | 1.7 |
| rga3d | 11 942 | 3.8 | 13.0 | ×3.4 | 33.1 | 2.0 |
| rga4d | 22 430 | 4.7 | 15.2 | ×3.2 | 35.3 | 2.9 |
| rga5d | 49 402 | 7.4 | 25.8 | ×3.5 | 46.5 | 5.5 |
| rga6d | 128 714 | 17.4 | 69.4 | ×4.0 | 90.8 | 15.2 |
| cga3d | 12 376 | 3.8 | 13.0 | ×3.4 | 32.5 | 2.1 |
| cga4d | 23 078 | 4.9 | 17.7 | ×3.6 | 37.8 | 3.2 |
| cga5d | 50 440 | 9.4 | 34.2 | ×3.7 | 55.4 | 7.5 |
| cga6d | 130 494 | 25.9 | 108.2 | ×4.2 | 131.1 | 24.1 |

A second run of the same source takes Nimony 0.1 s at most, since it builds and links nothing
again. Nim 2 links and runs again, as the last column gives.

**The tests of P14 cause most of the extra time over Nim 2.** The port as it stood
before layer 0 took 5.3 s at rga4d and 31.5 s at rga6d (2026-12-31). Its library alone builds as
fast now: a program of three sums takes 5.0 s at rga4d, where Nim 2 takes 2.1 s. But each pair of
types that a program adds runs the plugin twice, and the suite adds many pairs.

The port of 2026-11 took 40.4 s at rga4d where Nim 2 took 4.0 s, on another machine.

## What the constants cost

These figures are of 2026-12-31, before layer 0. Nimony builds one program for each constant that
calls a function. A module that imports such a constant evaluates it again (Y50 of `upstream.md`).
So the first layout of this port took 38 s for a clean build of the library at rga4d, with a
constant in most modules. With two constants that need a program, both in the last module that must
read them, it takes 4.6 s.

One chain of modules shows the growth. Each module holds one constant, computed from the one before:

| Modules | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Programs that run | 1 | 3 | 7 | 15 | 31 | 63 |
| Clean build, s | 0.4 | 1.0 | 2.2 | 4.7 | 10.0 | 20.7 |

## Kernels

Each row is one kernel of a danger build of the rigid algebra at that dimension, in ns for each
call. The routine of a kernel is not inlined, and both compilers run the same source. The figure is
the least of 9 runs in turns, on one fixed core. The sums of the results are equal.

The sums of P14 gain more under Nimony than under Nim 2 at 6D. Nim 2 hands a routine a pointer to
its result, which can overlap an operand for all that gcc knows. Nimony returns the result itself.

| Dimension | Kernel | Nim 2, ns | Nimony, ns | Nimony to Nim 2 |
| --- | --- | ---: | ---: | ---: |
| 4D | `wedgeDot` | 45.4 | 45.3 | ×1.00 |
| 4D | `wedge` | 19.2 | 19.7 | ×1.02 |
| 4D | `antiwedge` | 20.4 | 20.5 | ×1.00 |
| 4D | `complement` | 3.1 | 3.0 | ×0.98 |
| 4D | `unitize` | 5.7 | 5.7 | ×0.99 |
| 4D | `+` | 2.8 | 2.8 | ×0.98 |
| 4D | `-` | 2.8 | 2.4 | ×0.87 |
| 4D | `grade` | 22.3 | 5.4 | ×0.24 |
| 5D | `wedgeDot` | 202.0 | 202.4 | ×1.00 |
| 5D | `wedge` | 55.8 | 58.3 | ×1.04 |
| 5D | `antiwedge` | 58.1 | 57.5 | ×0.99 |
| 5D | `complement` | 4.4 | 4.5 | ×1.02 |
| 5D | `unitize` | 10.7 | 11.1 | ×1.04 |
| 5D | `+` | 5.0 | 5.2 | ×1.06 |
| 5D | `-` | 4.4 | 4.0 | ×0.91 |
| 5D | `grade` | 42.1 | 14.9 | ×0.35 |
| 6D | `wedgeDot` | 977.8 | 1003.6 | ×1.03 |
| 6D | `wedge` | 227.9 | 205.5 | ×0.90 |
| 6D | `antiwedge` | 224.2 | 206.4 | ×0.92 |
| 6D | `complement` | 28.4 | 13.7 | ×0.48 |
| 6D | `unitize` | 49.1 | 56.4 | ×1.15 |
| 6D | `+` | 26.7 | 11.6 | ×0.44 |
| 6D | `-` | 27.1 | 11.2 | ×0.41 |
| 6D | `grade` | 70.1 | 35.6 | ×0.51 |

`grade` reads the grade of each basis, and then tests whether a multivector has mixed grades. Each
input of the kernel has mixed ones, so that test ends at the second basis.

Three forms of the port were slow at first (2026-12-31), and the table holds the repaired ones:

- **`for b in Basis`.** The loop of Nimony made `unitize` 6 times slower at 4D, and a negation with
  such a loop 9 times. L8 of `deviations.md` gives the cause and the repair.
- **`+` over the bases of a type.** It took 3 times the time of Nim 2 at 5D. The lines of P14 stand
  there now (S11).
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
| `wedgeDot` | 655 | 158 | ×0.24 | 102 | ×0.16 |
| `wedge` | 444 | 133 | ×0.30 | 49 | ×0.11 |
| `antiwedge` | 448 | 131 | ×0.29 | 51 | ×0.11 |
| `complement` | 335 | 98 | ×0.29 | 27 | ×0.08 |
| `unitize` | 615 | 2246 | ×3.65 | 90 | ×0.15 |
| `+` | 347 | 79 | ×0.23 | 17 | ×0.05 |
| `-` | 342 | 63 | ×0.18 | 18 | ×0.05 |
| `grade` | 34 | 135 | ×4.01 | 29 | ×0.86 |

- **Why Nim 2 is slow there.** Each result is an array of 128 bytes, which costs a browser about 0.5
  µs to allocate (`trial.md`). Its JavaScript also copies each result and each `let` of a
  multivector. Nobody split the two for these kernels.
- **Why `grade` is fast under Nim 2.** It makes no array, and P17 took its copies away. Before P17
  it took 283 ns (2026-12-31). The port takes the same time as WebAssembly with `magnitude` (B5),
  and took 60 without it. A value of one grade gains more, since all 16 numbers are then read. Its
  test for mixed grades falls from 1 396 to 160 ns as JavaScript, and from 346 to 55 as WebAssembly.
- **Why `unitize` is slow as JavaScript.** Nimony computes `sqrt` in software there (Y54 of
  `upstream.md`).
- **Size.** The program of one kernel takes 45 KB as JavaScript of Nim 2, 485 KB as JavaScript of
  Nimony, and 41 KB as WebAssembly.

## What each proposal of layer 0 does here

Each row compares two forms of the port at rga4d, in ns for one call. In a browser the figure is the
least of 4 runs of 1 million calls in turns. In C it is the least of 7 longer ones.

| Proposal | Two forms | C | JavaScript | WebAssembly |
| --- | --- | ---: | ---: | ---: |
| P05 | Sums over 1 024 objects, which start 0 or 48 bytes into a line | 5.36, 5.38 | | |
| P14 | `m + n` by a loop, or by lines | 4.0, 2.9 | 142, 103 | 37, 17 |
| P14 | `-m` by a loop, or by lines | 3.1, 2.4 | 101, 93 | 20, 21 |
| P14 | `m + s` by a loop, or by lines | | 97, 83 | 21, 17 |
| P17 | `isMixed`, with `some` at once or at the end, before B5 | | 1 374, 1 403 | 350, 344 |
| P18 | `/m`, or its alias `complementRight(m)` | | 128, 131 | 28, 26 |

- **P05.** A large `seq` starts 48 bytes into a cache line, with or without an alignment of 16. No
  load of two numbers crosses a line from there. At pin under Nim 2 it starts 56 bytes in, where
  every fourth one does.
- **P14** has each sum inlined, as the port has it. As calls, the lines of `m + n`, `-m` and `m + s`
  take 140, 136 and 122 ns as JavaScript, and 27, 27 and 17 as WebAssembly.
- **P17 and P18** mend copies that the JavaScript of Nim 2 makes of each object. Nimony keeps its
  objects in memory and makes none there.

**Forced inlining helps a single operator, and not a frame.** Each row is the port with
`alwaysInline` on the routines that it names. Its first columns give the least of 4 runs in ns, as
above. Its last ones give `moveScene` of `trial.md` in ms, at 512 satellites and at 2 048, as
medians of 5 rounds.

| On | `/m`, JavaScript | `m ⟑ n`, JavaScript | Scene, 512 | Scene, 2 048 | Bytes of scene |
| --- | ---: | ---: | ---: | ---: | ---: |
| sums alone, as the port had it then | 126 | 351 | 0.56 | 2.08 | 58 190 |
| sums and operators of one operand | 101 | 359 | 0.58 | 2.26 | 59 096 |
| every operator | 93 | 293 | 0.47 | not timed | 134 477 |

The last row takes 0.84 times the time of the first, and 2.3 times its bytes. At 6D one geometric
product has 4 096 terms, which each use would then repeat. So the port leaves it, and a program that
needs the speed can take it.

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
| One `[]` that returns `var` | allows `m[b] += x`, and doubles a read in a browser | no (L7) |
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
| One program that writes text | 138 | the port before layer 0 |
| The same, with the types and the lines of sums | 251 | in the port |

## What the tests do not see

Three faults were set by hand in the port at rga4d, one at a time:

- **No negation in the plugin.** 6 tests of the suite fail, and 5971 of the 22 430 regression lines
  differ.
- **`13` in place of `31` in the order of the bases.** The suite passes whole. The regression
  program does not build, since it names each basis.
- **One bit more in the count of swaps.** Nothing fails. The bit is always 0 there, since the two
  bases share no factor, so this fault changes no result.

Six more were set in the sums at rga3d, on 2027-01-02. The suite or its build fails on each of them:

- **No negation of a basis that the left operand lacks.** 8 of its 40 tests fail.
- **The first element of the right operand for each basis.** 15 tests fail.
- **Bases of both operands in place of either.** The library does not build.
- **One more in the count of bases before one.** The library does not build, since a position then
  lies past the last element.
- **`s - m` with its operands swapped.** 1 test fails.
- **No answer for a set united with itself.** The suite does not build, since one test adds in a
  generic routine.

One more stands in `[]`, and no suite sees it:

- **A contract that always holds.** All 40 tests pass, since each test reads a basis that its type
  stores. `basis_missing` of `tests/refused` then builds, and `hastur` reports it. So the refused
  programs belong to each check of the port.
