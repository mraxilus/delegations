# P09: Name the geometric objects

**What it is.** `pga/multivectors.nim` names the geometric objects of the book, each as an alias
of one basis-set type.

**What it is for.** A caller writes the object of the book, and not `Multivector1` or a set of
bases.
So the code reads line by line beside the book.

**What it costs.** Nothing at run time, but a compiler message prints the basis-set type, such as
`Multivector2`, and not the object name. At rga4d, a `Motor` applied to a `Point` returns the
type named `Flector`, and not `Point`. The names cover the four algebras of the book. Each parity
also takes a name by antigrade, so it has two names at every algebra.

## Problem

At pin, the library names no geometric object of the book. It names basis-set types such as
`Multivector1` and `MultivectorEven`. So a caller writes `Multivector1` or a set of bases, where
the book writes a point or a line.

## Idea

Each name is an alias of one basis-set type of the library. It stands in
`pga/multivectors.nim`, right after the call that defines those types, under `when` on the
dimensions and the metric.

- **Parity names.** At each of the nine algebras, `MultivectorEvenAnti` names the bases of even
  antigrade, and `MultivectorOddAnti` those of odd antigrade. The antigrade of a basis is the
  dimension count n less its grade. Each name is an alias of a grade type, chosen by the parity of
  n. Where n is even, `MultivectorEvenAnti` is
  `MultivectorEven`, and where n is odd, it is `MultivectorOdd`. The grade pair stays as it is.
- **Rigid names.** At rga4d, `Point` is `Multivector1`, `Line` is `Multivector2` and `Plane` is
  `Multivector3`. At rga3d, `Point` and `Line` name the same types, and no `Plane` stands.
- **Motor and flector.** A motor is the product ⟇ of two reflections, and a flector the product
  of one or three. Each reflection has antigrade 1, and ⟇ gives the parity of the sum of the
  antigrades, as ⟑ gives that of the grades. So a motor has even antigrade at every algebra, as
  the book gives it. At each of the four, `Motor` is `MultivectorEvenAnti`, and `Flector` is
  `MultivectorOddAnti`.
- **Conformal names.** At cga5d, `PointRound` is `Multivector1`, `Dipole` is `Multivector2`,
  `Circle` is `Multivector3` and `Sphere` is `Multivector4`. At cga4d, the first three stand, and
  no `Sphere`.
- **Conformal motor.** At cga4d each reflection is an inversion in a circle, and at cga5d in a
  sphere. Chapter 5 of the book calls a sphere a flector and the dilation operator a motor, on
  pages 240 and 246. On page 244, a motor at cga5d has 16 components of even antigrade.
- **Flat names.** A flat object holds the bases of one grade that hold e₅, or e₄ at cga4d.
  `PointFlat` names those of grade 2, and `LineFlat` those of grade 3, at cga4d and cga5d. At
  cga5d, `PlaneFlat` names those of grade 4. The library names no type for these sets, so each
  flat name is an alias of `MultivectorOf` of its set, as `MultivectorOf[{Basis.E15..Basis.E45}]`.
- **No new type.** An alias adds no type, so each name has the size, the alignment and the
  products of its basis-set type. Each product of P04 that reaches the bases of an object returns
  that object. So the wedge of two points already is a `Line`, with no conversion.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| `RoundPoint`, in the word order of the domain | V.2 puts the head first, as in `PointRound` |
| The names in `pga.nim` | Its code holds aliases of operators alone, as its header says (D25 b) |
| Flat names once the library names flat types | Products of P04 reach each flat set now (D24) |
| A flat set spelled as a list, as `{Basis.E41, Basis.E42, Basis.E43}` | No product returns it |
| `Motor` and `Flector` at the rigid algebras alone | The book names the conformal ones too (D23) |
| `Motor` as a grade type, as `MultivectorOdd` at rga3d | Its type changes with the parity of n |
| `MultivectorAntieven`, in the word order of the domain | V.2 puts the head first |
| The antigrade pair alone, with no grade pair | P04, P14 and P21 name the grade pair |
| A name for each operator of chapter 5, as `Dilation` | Rigid ones name no subset either (D23) |

## Costs

- **Four algebras.** The names cover rga3d, rga4d, cga4d and cga5d, the algebras of 2D and 3D
  space that the book uses.
- **Two names for each parity.** `MultivectorEvenAnti` and `MultivectorEven` name one type where
  n is even, and `MultivectorEvenAnti` and `MultivectorOdd` where n is odd. A reader who meets a
  grade name must know n to tell the antigrade. The grades of a motor still change between
  algebras, and only its antigrade stays. `laws.nim` holds each alias at all nine algebras.
- **Operators of chapter 5.** The book also names operators whose bases are subsets of those of
  `Motor` and `Flector`, such as the rigid motor, the translation and the dilation operator. The
  three circle rotations share one set of bases. This change names none of them (D23), and a later
  proposal can name them.
- **Guard on the dimension.** At pin, each module-level `when` of the library tests the metric
  alone, or a compile option. The library generates all that depends on the dimension. The guard
  of this change on one value of `DIMENSIONS`, joined with the metric, is the first of its form in
  the library. The change holds four of them, and one more on the parity of `DIMENSIONS`.
- **Place.** The names stand beside the basis-set types, where a TODO of the author lists `Point,
  Line, Plane, Volume, Motor, Flector`. Their five guards are the first module-level `when` of
  `pga/multivectors.nim`. A TODO of `pga.nim` also lists the objects, and this change leaves it as
  it stands. A caller reaches the names through `pga`, which exports that module whole.
- **Spelling of a flat set.** Nim matches a static set by the form that its literal folds to, and
  not by its value. A set that P04 computes folds to runs of the `Basis` enum, but a literal list
  keeps its form. So each flat set is spelled in runs, as `{Basis.E15..Basis.E45}`. A set spelled
  as a list compiles, but no product returns its type, and a product does not bind to it.
  `laws.nim` holds that each product lands on its flat name, so a wrong spelling stops it.
- **Flat types.** A later change that generates flat basis-set types in the library (D8) makes
  each flat name an alias of one of them.
- **Printed name.** A product of P04 returns the named basis-set type, so a compiler message prints
  it as `Multivector2`, and not as `Line`. The name of an object shows only where the importer
  writes it. A law holds that two types are equal, and no law holds the name that a compiler message
  prints.
- **Moved objects.** A product returns what its table can reach, as P04 states. At rga4d, a
  `Motor` applied to a `Point` or a `Plane` returns `MultivectorOdd`, named `Flector`, and applied
  to a `Line` it returns `Motor`. At rga3d, a `Motor` applied to a `Point` returns `Motor`, and
  applied to a `Line` it returns `Flector`. The antiproduct `⟇` of two planes holds 7 bases, so it
  is no `Motor`, but `⟇` of two lines at rga3d is one. A caller narrows each result with
  `toMultivectorOf`, and widens an object for the norms, `unitize` and `-`, which take a whole
  `Multivector` alone.
- **Callers.** No function or test of the library names an object, so none migrates there.
- **Callers in this project.** `src/pga_benchmark/widening.nim` imports `pga` and exports the
  typed references. These declare their own `Point`, `Line`, `Plane`, `Motor`, `PointRound`,
  `Dipole`, `Circle`, `Sphere`, `PointFlat`, `LineFlat` and `PlaneFlat`. If a module sees both,
  it reads each bare name as ambiguous, and the bench of the evaluation does not build. So
  `widening.nim`, `pools.nim`, `measurements.nim` and `machine.nim` import `pga` except the twelve
  object names of this change, and the typed references keep theirs. Nim takes `except` of a name
  that the library lacks, so the same line builds at pin. The two parity names clash with no name
  of this project.

## Open decisions

None. The Architect ruled each decision of this proposal on
[the list of decisions (#921)](https://github.com/mraxilus/delegations/issues/921). The rulings
are D20 a, D21 a, D22 a, D23 other, D24 other and D25 b. So the names stand at the four algebras
of the book, `Motor` and `Flector` among them, and the flat objects take names now. The names
stand beside the basis-set types. The Architect also ruled a name for each parity by antigrade, so
that `Motor` names one type at every algebra, and kept the grade pair.

## Landing

- **Order.** P04 lands first, since the laws of these names need its products, which return
  these types. This proposal holds the names apart from P04, so that P04 holds its return rule
  alone.
- **Quotes.** The one quote of this change is the call `defineMultivectors()` of
  `pga/multivectors.nim`, with the banner `#[ Multivector Accessors ]#` after it. No other
  proposal or change quotes those lines. So this proposal lands after P04 in any order with the
  rest. P10 applies on top of it in either order.
- **P21, `nimony-port`.** `change_nimony.md` holds this proposal as edits to the port, above P04.
  There each flat set is derived beside the sets of the grades, and no set is spelled by hand.

## Evidence

`laws.nim` imports the library with P04 and this change applied, and nothing else. It holds these
laws on 256 seeded samples:

- At rga3d and rga4d, the wedge of two points is a `Line`. At rga4d, the wedge of three points is
  a `Plane`.
- At each of the nine algebras, `MultivectorEvenAnti` holds the bases of even antigrade, and
  `MultivectorOddAnti` those of odd antigrade. Each is the grade type of the same bases.
- At each of the nine, the product ⟇ of two samples of odd antigrade is of type
  `MultivectorEvenAnti`, and of three `MultivectorOddAnti`. The first equals that of the library.
- At each of the four, `Motor` is `MultivectorEvenAnti`, and `Flector` is `MultivectorOddAnti`.
  The product of two reflections lies in `Motor`, and one reflection and the product of three lie
  in `Flector`. A reflection is in a line at rga3d, a plane at rga4d, a circle at cga4d and a
  sphere at cga5d.
- `Motor` holds 4 coefficients at rga3d, 8 at rga4d and cga4d, and 16 at cga5d. `Flector` holds
  as many.
- At cga5d, the bases of each operator of chapter 5 lie in the type that its text names. The rigid
  motor, the translation, the circle rotation and the dilation lie in `Motor`. The rigid flector
  and the sphere lie in `Flector`.
- At cga4d and cga5d, the wedge of two round points is a `Dipole`, and of three a `Circle`. At
  cga5d, the wedge of four is a `Sphere`.
- At cga4d and cga5d, a round point wedge e₅ is a `PointFlat`, with e₄ at cga4d. A round point
  wedge a flat point, and two round points wedge e₅, are a `LineFlat`.
- At cga5d, a round point wedge a flat line is a `PlaneFlat`, and a flat line meets a flat plane at
  a `PointFlat`. At cga4d, two flat lines meet at a `PointFlat`.
- Each flat name holds the bases of its object, as the typed references hold them.
- Each wedge and each meet equals that of the library, on a whole `Multivector`.
- Of the four algebras, `Plane` stands at rga4d alone, and `Sphere` and `PlaneFlat` at cga5d
  alone. `Motor` and `Flector` stand at all four. At rga2d, rga5d, rga6d, cga3d and cga6d, no
  object name stands, and the two parity names stand.

A copy of this change with no names at rga3d and cga4d makes `laws.nim` stop at both. A copy that
declares `Motor` at cga3d makes it stop there. A copy that swaps `Motor` and `Flector` at rga3d,
cga4d or cga5d makes it stop too. So does a copy that spells the flat point of cga5d as a list. A
copy that swaps the two branches of the guard on the parity of n makes it stop at rga2d and cga5d.

`laws.nim` also prints the type of each first wedge, and of a binding declared with the object
name. At each of the four algebras, it prints the type of the first wedge as `Multivector2`, the
basis-set type. It prints a binding declared as `Line` or `Dipole` with that name. At cga5d, the
wedge of a round point and a flat point prints as `MultivectorOf[{Basis.E415..Basis.E125}]`, and
a binding declared as `LineFlat` prints as `LineFlat`. These prints are evidence, and never guard.
