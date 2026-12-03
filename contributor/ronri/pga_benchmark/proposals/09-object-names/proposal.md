# P09: Name the geometric objects

**What it is.** `pga/multivectors.nim` names the geometric objects of the book, each as an alias
of one basis-set type.

**What it is for.** A caller writes the object of the book, and not `Multivector1` or a set of
bases.
So the code reads line by line beside the book.

**What it costs.** Nothing at run time, but a compiler message prints the basis-set type, such as
`Multivector2`, and not the object name. A `Motor` applied to a `Point` returns the type named
`Flector`, and not `Point`. The names cover rga4d and cga5d alone.

## Problem

At pin, the library names no geometric object of the book. It names basis-set types such as
`Multivector1` and `MultivectorEven`. So a caller writes `Multivector1` or a set of bases, where
the book writes a point or a line.

## Idea

Each name is an alias of one named basis-set type of the library. It stands in
`pga/multivectors.nim`, right after the call that defines those types, under `when` on the
dimensions and the metric.

- **Rigid names.** At rga4d, `Point` is `Multivector1`, `Line` is `Multivector2` and `Plane` is
  `Multivector3`. `Motor` is `MultivectorEven`, and `Flector` is `MultivectorOdd`.
- **Conformal names.** At cga5d, `PointRound` is `Multivector1`, `Dipole` is `Multivector2`,
  `Circle` is `Multivector3` and `Sphere` is `Multivector4`.
- **No new type.** An alias adds no type, so each name has the size, the alignment and the
  products of its basis-set type. Each product of P04 that reaches the bases of an object returns
  that object. So the wedge of two points already is a `Line`, with no conversion.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| `RoundPoint`, in the word order of the domain | V.2 puts the head first, as in `PointRound` |
| The names in `pga.nim` | Its code holds aliases of operators alone, as its header says (D25 b) |

## Costs

- **Two algebras.** The names cover rga4d and cga5d alone, the algebras of 3D space that the book
  uses. At rga3d and cga4d, `laws.nim` holds that no name stands.
- **Guard on the dimension.** At pin, each module-level `when` of the library tests the metric
  alone, or a compile option. The library generates all that depends on the dimension. The guard
  of this change on one value of `DIMENSIONS`, joined with the metric, is the first of its form in
  the library.
- **Place.** The names stand beside the basis-set types, where a TODO of the author lists `Point,
  Line, Plane, Volume, Motor, Flector`. Their guard is the first module-level `when` of
  `pga/multivectors.nim`. A TODO of `pga.nim` also lists the objects, and this change leaves it as
  it stands. A caller reaches the names through `pga`, which exports that module whole.
- **No flat objects.** The flat objects wait on the flat basis-set types, which the library does
  not name yet.
- **Printed name.** A product of P04 returns the named basis-set type, so a compiler message prints
  it as `Multivector2`, and not as `Line`. The name of an object shows only where the importer
  writes it. A law holds that two types are equal, and no law holds the name that a compiler message
  prints.
- **Moved objects.** A product returns what its table can reach, as P04 states. So a `Motor`
  applied to a `Point` or a `Plane` returns `MultivectorOdd`, which this change names `Flector`,
  and applied to a `Line` it returns `Motor`. The antiproduct `⟇` of two planes holds 7 bases, so
  it is no `Motor`. A caller narrows each result with `toMultivectorOf`. The norms, `unitize` and
  `-` take a whole `Multivector` alone, so a caller widens an object for them.
- **Callers.** No function or test of the library names an object, so none migrates there.
- **Callers in this project.** `src/pga_benchmark/widening.nim` imports `pga` and exports the
  typed references. These declare their own `Point`, `Line`, `Plane`, `Motor`, `PointRound`,
  `Dipole`, `Circle` and `Sphere`. If a module sees both, it reads each bare name as ambiguous,
  and the bench of the evaluation does not build. So `widening.nim`, `pools.nim`,
  `measurements.nim` and `machine.nim` import `pga` except the nine names of this change, and the
  typed references keep theirs. Nim takes `except` of a name that the library lacks, so the same
  line builds at pin.

## Open decisions

None. The Architect ruled each decision of this proposal on [the list of decisions
(#921)](https://github.com/mraxilus/delegations/issues/921). The rulings are D20 a, D21 b, D22 b,
D23 a, D24 a and D25 b. No name stands at rga3d or at cga4d until a later change adds names with
their laws. `MultivectorOdd` and `MultivectorEven` stay unnamed at cga5d, where the motion operator
is antieven. The names of flat objects wait for the flat types, and the names stand beside the
basis-set types.

## Landing

- **Order.** P04 lands first, since the laws of these names need its products, which return
  these types. This proposal holds the names apart from P04, so that P04 holds its return rule
  alone.
- **Quotes.** The one quote of this change is the call `defineMultivectors()` of
  `pga/multivectors.nim`, with the banner `#[ Multivector Accessors ]#` after it. No other
  proposal or change quotes those lines. So this proposal lands after P04 in any order with the
  rest, but P99, which replaces the file whole. P10 applies on top of it in either order.

## Evidence

`laws.nim` imports the library with P04 and this change applied, and nothing else. It holds these
laws on 256 seeded samples:

- At rga4d, the wedge of two points is a `Line`, and the wedge of three points is a `Plane`.
- At rga4d, `Motor` holds 8 coefficients of even grades, and `Flector` holds 8 of odd grades.
- At cga5d, the wedge of two round points is a `Dipole`, of three a `Circle`, and of four a
  `Sphere`.
- Each wedge equals the wedge of the library, on a whole `Multivector`.
- At rga3d and cga4d, no name stands. A copy of this change whose two guards test the metric
  alone declares `Point` at rga3d and `PointRound` at cga4d, and `laws.nim` stops on both.

`laws.nim` also prints the type of each first wedge, and of a binding declared with the object
name. At rga4d, it prints the type of `p ∧ q` as `Multivector2`, the basis-set type, and a
binding declared as `Line` as `Line`. These prints are evidence, and never guard.
