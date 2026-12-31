# Figures of the port

This file holds what the runs of the port measured on 2026-12-31, where `proposal.md` gives the
result alone. The sources, the compilers and the machine are those of its Evidence.

## Build and run of each suite

Each row is one clean build and run of the suite of that algebra, alone on the machine. `Lines`
counts the lines that the program of `regress.md` prints. Both compilers print the same bytes there.

| Algebra | Lines | Nim 2, s | Nimony, s | Ratio | Nimony, CPU s | Nim 2 again, s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| rga2d | 6 642 | 2.2 | 3.8 | ×1.7 | 10.5 | 1.1 |
| rga3d | 11 186 | 2.3 | 4.7 | ×2.0 | 12.3 | 1.2 |
| rga4d | 21 334 | 2.5 | 5.6 | ×2.2 | 13.3 | 1.6 |
| rga5d | 47 694 | 3.7 | 9.8 | ×2.6 | 16.2 | 2.8 |
| rga6d | 125 850 | 8.7 | 34.0 | ×3.9 | 42.8 | 7.5 |
| cga3d | 11 620 | 2.1 | 4.7 | ×2.2 | 12.5 | 1.3 |
| cga4d | 21 982 | 2.7 | 5.6 | ×2.1 | 12.5 | 1.8 |
| cga5d | 48 732 | 4.7 | 11.7 | ×2.5 | 18.8 | 6.6 |
| cga6d | 127 630 | 12.2 | 39.7 | ×3.3 | 48.2 | 10.7 |

A second run of the same source takes Nimony 0.0 s to 0.1 s, since it builds and links nothing
again. Nim 2 links and runs again, as the last column gives.

The port of 2026-11 took 40.4 s at rga4d where Nim 2 took 4.0 s, on another machine. So its ratio
was ×10.1, and the ratio is ×2.2 now.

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
| 4D | `wedgeDot` | 37.7 | 38.3 | ×1.01 |
| 4D | `wedge` | 17.1 | 17.3 | ×1.01 |
| 4D | `antiwedge` | 17.7 | 18.2 | ×1.03 |
| 4D | `complement` | 2.8 | 2.8 | ×0.97 |
| 4D | `unitize` | 5.3 | 5.3 | ×1.01 |
| 4D | `+` | 3.4 | 3.2 | ×0.94 |
| 4D | `-` | 2.7 | 2.7 | ×1.00 |
| 4D | `grade` | 22.2 | 4.5 | ×0.20 |
| 5D | `wedgeDot` | 171.9 | 176.2 | ×1.02 |
| 5D | `wedge` | 49.0 | 49.2 | ×1.00 |
| 5D | `antiwedge` | 49.4 | 50.2 | ×1.02 |
| 5D | `complement` | 4.0 | 4.1 | ×1.03 |
| 5D | `unitize` | 9.6 | 9.5 | ×0.98 |
| 5D | `+` | 5.1 | 5.3 | ×1.04 |
| 5D | `-` | 3.8 | 4.1 | ×1.07 |
| 5D | `grade` | 39.9 | 25.5 | ×0.64 |
| 6D | `wedgeDot` | 832.1 | 861.2 | ×1.03 |
| 6D | `wedge` | 191.9 | 176.3 | ×0.92 |
| 6D | `antiwedge` | 186.0 | 172.6 | ×0.93 |
| 6D | `complement` | 24.9 | 12.0 | ×0.48 |
| 6D | `unitize` | 42.6 | 49.5 | ×1.16 |
| 6D | `+` | 65.6 | 28.5 | ×0.43 |
| 6D | `-` | 35.0 | 21.9 | ×0.62 |
| 6D | `grade` | 58.8 | 30.8 | ×0.52 |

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

| Kernel | JavaScript of Nim 2 | JavaScript of Nimony | Ratio | WebAssembly | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| `wedgeDot` | 565 | 231 | ×0.41 | 103 | ×0.18 |
| `wedge` | 379 | 135 | ×0.36 | 51 | ×0.14 |
| `antiwedge` | 374 | 132 | ×0.35 | 46 | ×0.12 |
| `complement` | 288 | 84 | ×0.29 | 25 | ×0.09 |
| `unitize` | 534 | 1906 | ×3.57 | 76 | ×0.14 |
| `+` | 865 | 93 | ×0.11 | 41 | ×0.05 |
| `-` | 324 | 67 | ×0.21 | 18 | ×0.06 |
| `grade` | 284 | 325 | ×1.14 | 56 | ×0.20 |

- **Why Nim 2 is slow there.** Its JavaScript copies each result and each `let` of a multivector.
  This is likely the cause, and nobody traced it for these kernels.
- **Why `unitize` is slow as JavaScript.** Nimony computes `sqrt` in software there (Y54 of
  `upstream.md`).
- **Size.** The program of one kernel takes 55 KB as JavaScript of Nim 2, 514 KB as JavaScript of
  Nimony, and 46 KB as WebAssembly. Compressed by gzip, that is 7 KB, 47 KB and 15 KB.

## Forms of the plugin

| Form | Lines | Result |
| --- | ---: | --- |
| Port of 2026-11, one program that builds trees | 490 | replaced |
| Operators alone, built as trees | 145 | same code, longer |
| Two programs that write text | 128 | same code, and 0.3 s slower to build |
| One program that writes text | 133 | in the port, with the docs of each routine |

## What the tests do not see

Three faults were set by hand in the port at rga4d, one at a time:

- **No negation in the plugin.** 6 tests of the suite fail, and 5971 of the 21 334 regression lines
  differ.
- **`13` in place of `31` in the order of the bases.** The suite passes whole. The regression
  program does not build, since it names each basis.
- **One bit more in the count of swaps.** Nothing fails. The bit is always 0 there, since the two
  bases share no factor, so this fault changes no result.
