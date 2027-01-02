# P21: Port of the library to Nimony

**What it is.** The library, ported to Nimony 6.0.0, the first stable release of the new compiler of
the Nim language. It starts from pin `681633c` with the six proposals of layer 0 in it. Each
operator stays, and each public name but one. One plugin of 251 lines takes the place of the
macros, and the compiler needs no patch.

**What it is for.** It shows what the library gains and loses under Nimony. For 9 algebras the
suites pass as under Nim 2, and 436 070 regression lines have the same bytes. The port also builds
for a browser. There, each frame of a page that moves 512 objects takes a third of the time of the
JavaScript of Nim 2. Nim 2 to WebAssembly gains more, and P04 alone gains less.

**What it costs.** A clean build of a suite takes 3.2 to 4.2 times as long as under Nim 2. A second
build of the same source takes no time. The kernels run at the speed of Nim 2. The tests hold a
small `unittest` and a `gauss` of their own, since Nimony lacks both.

## Problem

The library builds under Nim 2 alone. Nimony is to follow Nim 2, and has three differences that the
library meets at once:

- **Constants.** Nimony compiles and runs a program for each constant that calls a function. It
  does so where the constant stands, so its functions come first.
- **Macros.** A plugin takes the place of a macro. It is a program of its own, which reads and
  writes trees, and which sees no code of the library but what it imports.
- **Sets as parameters.** A `static` parameter cannot be a set, and `MultivectorOf` takes one.

## Idea

- **The text of the library stays.** The umbrella, the operators and the functions behind the
  tables keep their words and their order. `deviations.md` gives each difference, in 32 rows.
- **One plugin.** `defineBasis`, `defineBasisElementConstructors` and `defineOperator` keep their
  names and their calls. `pga/deps/emitters.nim` spells each declaration as Nim text, and parses it.
- **A plugin that gives a type.** The sum of two types has the type `MultivectorOf[union(A, B)]`, so
  the signature says what the result holds. Five routines of P14 go, which find the named type of a
  set under Nim 2 (S11).
- **Two of the six proposals go in.** P12 and P14 change what the library is, so the port takes
  them. P05, P17, P18 and P22 mend costs that Nim 2 alone has, so the port leaves their text out.
- **Forms of Nimony where it has them.** Two pragmas, `untyped` and `dirty`, keep the generic
  routines and the borrowed operators of the library as they are (L5, L6). `&` on a tuple takes the
  place of `strformat` (B1). `write` for a multivector lets an importer call `echo m` (B3).
- **One constant for all tables.** Each constant costs a program, and each module above it runs
  that program again. So the port has two constants that need one: the tables and the sets of bases.
- **Contracts for bounds.** `{.requires.}` refuses a basis that a type does not store. It also
  refuses a grade above the highest one, and a term that a cell lacks. A constant one stops the
  build, at the line of the caller.
- **Refused programs as tests.** `tests/refused` holds five programs that must not build, with the
  message of each. `hastur`, the test runner of Nimony, compares them.

**What becomes simpler.** The reference library works around limits of Nim 2 in these places, and
the port needs no such thing:

| In the library at pin | In the port |
| --- | --- |
| `codeReordering`, and a limit on steps of the VM | constants run as native code |
| macro `defineMultivectors`, with its note on indirection | plain aliases of a type |
| two macros `defineOperator`, over trees of `NimNode` | one template, over Nim text |
| `when compiles(static(b))` in `[]`, for a fast constant index | a contract, and an inline index |
| `seq` cells, with a TODO for an array | an array with a count, read by the plugin |
| `{.compileTime.}` on each helper of the tables | plain functions, which a test can call |
| six routines and three macros for the sums of P14 | two templates, over one plugin |
| `privateAccess` to write an option in place (P17) | `some` |
| a macro and a pragma on each alias (P18) | a plain alias |

## Alternatives

- **The port of 2026-11.** It built on a commit of Nimony before the release. It needed nine patches
  of the compiler, and a plugin of 490 lines. A clean build of the rga4d suite took ten times as
  long as under Nim 2. This port replaces it. It keeps the regression program, and the names of the
  tables.
- **A plugin that builds trees.** It gave the same code in more lines, and it reads worse.
- **A bit mask in `Bases`.** It builds as fast, within 1% at rga4d and rga6d. But a message about a
  missing basis then gives a number, and a walk over the bases of a type takes 23 times as long in C
  (S9).
- **One `[]` that returns `var`.** `m[b] += x` then works, as the library allows. But in a browser a
  read by a constant basis then takes twice as long (L7).
- **Nim 2 to WebAssembly, through C.** `clang` compiles the library as it is, and a page takes less
  time with it than with the port (`trial.md`). It costs a C compiler and a C library for
  WebAssembly, which Nimony does without.
- **P04 alone, in JavaScript.** It gives a page 2.3 times, against 3.1 for the port, and needs no
  new tool.
- **Typed operators in the port.** They halve what the library takes in a frame of that page
  (`typed.md`). The port leaves them out, since P04 brings them, and is written on the port next.
- **More forms of Nimony.** `report.md` lists each one that the port leaves, with its reason.
- **Macros of Nimony.** Nimony compiles a macro apart from its module. So a parameter of a type of
  that module fails, as a table would be.

## Costs

- **Build.** A clean build and run of the rga4d suite takes 15.2 s, against 4.7 s under Nim 2. At
  rga6d it takes 69.4 s, against 17.4 s. The tests of P14 take most of that, since each pair of
  types in a sum runs the plugin twice. The library alone takes 5.0 s at rga4d, against 2.1 s. A
  second run of the same source takes 0.1 s at most.
- **Kernels.** In danger builds at 4D and 5D, seven of eight kernels take 0.87 to 1.06 times the
  time of Nim 2. At 6D they take 0.41 to 1.15 times. The eighth reads grades, and takes 0.24 to 0.51
  times. `report.md` gives each one.
- **Kernels in a browser.** As WebAssembly, seven of eight kernels take 0.05 to 0.16 times the time
  of the JavaScript of Nim 2 in Node. `grade` takes 0.86 times. As JavaScript of Nimony, six take
  0.18 to 0.30 times, `unitize` 3.65 and `grade` 4.01 times. `sqrt` runs in software there (Y54 of
  `upstream.md`).
- **Sets of an importer.** `MultivectorOf[{E1, E2}]` becomes
  `MultivectorOf[static toBases({E1, E2})]` (S9).
- **No change in place.** `m[b] += x` fails, and a person writes `m[b] = m[b] + x` (L7).
- **Support.** The tests hold their own `unittest` and `gauss` (B2).

## Open decisions

- **What to report upstream.** Nobody posted a fault yet. `upstream.md` holds each one, with its
  test in its issue.

## Landing

- **Order** (#2205D1, #2205D2). P05, P12, P14, P17, P18 and P22 go into the library first. This text
  starts from the library with them in it, so it then goes in whole as it stands. Each later
  proposal is written again on it, one layer at a time. Nim 2 and Nimony cannot share one source,
  since each refuses pragmas of the other. So `pga_visualiser` and the bench stay on the library of
  before, until they move to Nimony too.
- **Pages** (#2171D1). A page then takes the library as WebAssembly, by Nimony. The trial of
  `trial.md` measured that route beside the others. The port gains 3.1 times on the whole frame, P04
  gains 2.3 times, and Nim 2 through C gains 4.0 times. With typed values, the port gains 3.6 times,
  and Nim 2 through C 4.1 times. So speed in a browser is no reason for the port alone.
- **Pin.** The change replaces files by their digests, at pin `681633c` with the six proposals in
  it. So a new pin makes it stale, and so does an edit of one of the six.
- **Check.** `applyChange` of `changes.nim` applies the change to a copy of the library at pin,
  after the changes of the six proposals. Each suite then builds with `nimony c -r`, and the options
  that its header gives. The program of `regress.md` must print the same bytes under both compilers.
- **Not in an evaluation.** An evaluation of this project builds with Nim 2 alone. So no page shows
  verdicts for this proposal. `drive` still applies the change, after the six.

## Evidence

The checks ran on 2027-01-02, on `linux amd64, 4 cores`, an Intel Xeon at 2.10 GHz, with gcc 13.3.0.
The compiler is Nimony 6.0.0, commit `a02d1c5c4`, built by Nim 2.4.4 with no patch. Nim 2.4.4 builds
the library with the six proposals in it for each comparison. The sources of `change.md` hash to
`9420b275cb47444f`, by SHA-256 of their text in the order of their paths.

- **Suites of the library**, at each of the 9 algebras from rga2d to cga6d. 40 tests pass and 5 skip
  in each RGA, and 35 pass and 10 skip in each CGA. Nim 2 passes 39 and 34, since the port has one
  test more, of a sum inside a generic routine.
- **Regression program of `regress.md`**, in debug builds at the 9 algebras. Its 436 070 lines have
  the same bytes as under Nim 2. They hold sums and differences of 6 pairs of types, and of 2 types
  with a scalar.
- **Same program in other builds.** Two release builds, at rga4d and cga5d, give the bytes of Nim 2.
  So do a danger build at rga3d, and 32-bit builds at rga3d, cga3d and cga5d.
- **Same program in a browser.** Built as JavaScript and as WebAssembly, it runs in Node 22.24.0 and
  gives the bytes of Nim 2. It ran so at rga3d, rga4d and cga5d, and as JavaScript at cga3d too.
- **Trial on a page.** Six builds of one scene ran in Chromium 159.0.8154.112. They write the same
  vertices, bit for bit. `trial.md` holds the figures, the commands and the scene. One of them takes
  the typed values of `typed.md`. It ran on 2026-12-31, with the port before layer 0, at 2.30 GHz.
- **Newest Nimony.** The port as it stood before layer 0 passed its suites at rga4d and cga5d on
  master `a86153b3` of 2026-12-31. Nobody ran this text there.
- **Refused programs.** `hastur` of Nimony passes all five at rga4d.
- **Hidden names.** 80 names stay undeclared for an importer, as under Nim 2.
- **Faults set by hand.** With no negation in the plugin, 6 tests of the suite fail at rga4d, and so
  do 5 971 of the 22 430 regression lines. With two digits of one basis swapped, the suite passes
  whole, and the regression program does not build. So the suites alone do not hold the order of the
  digits, and the regression does. Seven more faults stand in `report.md`. The suites catch the six
  in the sums, and only a refused program catches the one in the contract of `[]`.
