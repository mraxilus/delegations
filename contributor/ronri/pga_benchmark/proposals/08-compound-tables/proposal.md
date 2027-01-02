# P08: Give each chain of the book one table

**What it is.** Five operators of the book each read one table, which the library folds from their
chain of products as it compiles. So four of them run as one product, and the cocarrier as one
map. An operand of each basis-set type of P04 reads the same table as the whole multivector.

**What it is for.** Each of the five runs with no intermediate multivector, so it runs faster. The
partner `⊛` calls one of them, so it runs faster too. An operand of a basis-set type takes one
call in place of several, and at most the multiplies of the chain that P04 writes for it.

**What it costs.** Each build of the library derives two more tables under the rigid metric, or
three under the conformal metric. Their cost in compile time is unmeasured.

## Problem

At pin, five operators of the book each run as a chain of two or three steps. One or two maps
come first, then one or two dense products. They are the support `∩`, the antisupport `∪`, the
cocarrier `⊞`, the center `⊙` and the container `⊡`. Each step of a chain fills a whole
intermediate multivector. The partner `⊛` calls `⊡`, so it runs that chain too.

P04 gives a form for each basis-set type to each operator that the library builds from one table.
The five have no table at pin, so P04 writes their typed forms through the steps of each chain.
Each typed form then fills an intermediate between its steps too.

## Idea

- **Tables.** Under the rigid metric, `CAYLEYS_SUPPORT` holds the support as `base` and the
  antisupport as `anti`, as each pair of tables at pin does. Under the conformal metric,
  `CAYLEY_CARRIER_CO`, `CAYLEY_CENTER` and `CAYLEY_CONTAINER` hold one table each. Each table
  folds the maps and products of its chain as the library compiles.
- **Example.** `CAYLEY_CARRIER_CO` folds the weight dual `☆` into `CAYLEY_CARRIER` of pin, so
  the cocarrier is one map. `CAYLEY_CENTER` then folds that map into the left read of `∨`. So the
  center 𝐦⊞ ∨ 𝐦 is one product.
- **Interior products.** Three tables start from an interior product of pin, which already
  folds a dual into a wedge. `CAYLEY_CONTAINER` folds `CAYLEY_CARRIER` into the right read of
  𝐦 ∧ 𝐧☆.
- **Constants.** The support starts from 𝐦 ∧ 𝐧☆, and the antisupport from 𝐦 ∨ 𝐧★. Each fixes
  the left operand through `applyConstant` of the library, to the origin or to the horizon. That
  gives a map, which then folds into the right read of `∨` or `∧`.
- **Operators.** `∩`, `∪`, `⊙` and `⊡` read their table with both operands 𝐦, through the
  `as_unary` argument of the emitter at pin. `⊞` reads a map of one operand. Each operator is one
  call of `defineOperator`, under the same `when` guard as at pin. Each emitted function is
  `{.inline, noinit.}`, as every generated operator at pin is.
- **Typed forms.** Each of the five takes any `MultivectorOf[B]` through its table, as each other
  operator of one table does in P04. `∩`, `∪`, `⊙` and `⊡` take the template that P04 gives the
  squared norms, which reads its one operand on both sides of a product table. So this proposal
  names that template `defineProductUnaryTyped`. `⊞` takes `defineMapTyped` of P04. Each typed
  form returns the bases that its table reaches from the bases of its operand. The whole
  multivector keeps the whole form.
- **Place of the operators.** The five calls stand under `#[ Operator Definitions ]#` with their
  family. `∩` and `∪` follow `⊖`, and `⊞`, `⊙` and `⊡` follow `⊟`. So `#[ Support ]#` keeps
  only `⊛`, which stays written by hand.
- **Place of the tables.** `CAYLEYS_SUPPORT` takes a `when IS_RIGID` block of its own after
  `CAYLEY_ATTITUDE`. The conformal tables join the const section of `CAYLEY_CARRIER`, since they
  read it. So the rigid block comes first, as everywhere in the library. No table carries a doc
  comment, as at pin.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| Chains of pin, by hand | Each step fills a whole intermediate. Evidence gives the cost in time. |
| From `CAYLEYS_WEDGE` and `CAYLEYS_DUAL` | Equal tables, but 8 calls of `applyMap` in place of 5 |
| Typed forms through each chain, as P04 writes them | More multiplies and calls, by Evidence |

## Costs

- **Compile time.** Each build of the library derives two or three more tables. No evaluation
  measures that cost.
- **Callers.** Each operator keeps its signature `(m: Multivector): Multivector`. So `support`,
  `supportAnti`, `carrierCo`, `center` and `container` of `pga.nim` compile with no edit. `⊛`
  reads the new table with no edit too.
- **Types.** Each typed form returns the type that the form of P04 returns, which it replaces. A
  probe outside the tree printed the bases of each result type, with and without this proposal,
  on 2026-12-08. It read each named type at each of the nine algebras, 182 pairs of operator and
  type in all, and the two sets are equal at each pair. So no caller of P04 sees a new type.
- **Docs.** Each typed form takes the one doc of its template, which names no operator. A template
  of Nim 2.4.0 puts no parameter into a doc comment, so a doc for each operator needs a macro. The
  alias of each operator in `pga.nim` names it.
- **Values.** `∩`, `∪`, `⊞` and `⊡` keep their value bit for bit. `⊙` sums its terms in another
  order, so its value differs from the chain by rounding. The difference stays within the
  comparison tolerance of `=~` that `laws.nim` checks. On 256 seeded dense samples at cga5d, it
  is 1.8e-15 at most. Each typed form equals the whole form, which reads the same table.
- **Tests.** P04's suite checks the five among the operators built from others, so it holds
  only that each type includes the bases that a sample reaches. This proposal moves them to the
  check of maps in that suite, which holds each type exactly, the empty type included. The test of
  that check takes the name `Maps and unary products`.

## Open decisions

- Adopt the tables into the library with P01 and P04, or after both.

## Landing

- **Order.** P14, `typed-sums`, P04, `basis-set-forms`, P12, `cayley-cells`, and P01,
  `cayley-derivation`, land first. P14 lands before P04, which reads its `zeroNamed`. P12 lands
  before P01, which builds each cell with its builder. Every table reads `applyMap` of P01. This
  proposal holds the tables apart from P01, so that P01 holds its derivation alone, as the
  Architect ruled on 2026-10-07.
- **Quotes.** Of the two edits of `pga/cayleys.nim`, only the edit of the header line quotes text
  of P01. The other edit quotes the block of `CAYLEY_CARRIER`, which is the same at pin. The first
  two edits of `pga/operators.nim` quote the call of `⊟` and the hand-written operators of
  `#[ Support ]#` at pin. The last four quote text of P04: its template of the squared norms, its
  typed form of `⊟`, its calls of that template, and its typed forms through each chain. The four
  edits of `tests/suites.nim` quote the suite of P04. No other proposal or change edits those
  lines.
- **P03, `partner-sign`.** It quotes `CAYLEY_CONTAINER` and the call of `⊡`, so it lands after
  this proposal. It then folds the partner further. Since this proposal builds on P04, P03 stacks
  on P04 too. Its edits apply on that stack, but two faults show:
  - At cga5d, its suite fails the test `Partner, built from others: equals full form exactly`.
    The typed partner of P04 keeps its chain, so it differs from the whole partner that P03
    folds.
  - A caller that does not import `std/options` stops on `undeclared field: 'get'` at the typed
    partner of P04, since P03 drops `options` from the imports of `pga/operators.nim`.

  So P03 is written again on this base before it lands.
- **P12, `cayley-cells`.** It lands first, and P01 builds on it (#1385D1 a). The edits of this
  proposal build no cell, so they apply on P01 as written.
- **P21, `nimony-port`.** `change_nimony.md` holds this proposal as edits to the port, above
  P04 and P01. There one call for each chain serves whole and typed operands, so the edits of the
  typed forms go.
- **Change `cayleys-hygiene`.** Its edits are void once P01 lands.
- **Changes `doc-comments` and `doc-comments-2`.** They edit other lines of `pga/cayleys.nim`, and
  each is quoted again against P01 or carried in its text. `doc-comments` also writes in the
  header of `pga/operators.nim` that the support is written by hand. That line is stale once this
  proposal lands, since a table then generates the support. So whichever of `doc-comments` and
  this proposal lands second drops `support` from that line.
- **Change `imports-narrow`.** It names each symbol that `pga/operators.nim` imports, so with both
  applied, in either order, the build stops on `undeclared identifier: 'CAYLEYS_SUPPORT'` under the
  rigid metric. Under the conformal metric, it stops on `undeclared identifier:
  'CAYLEY_CARRIER_CO'`. Whichever of the two lands second writes the merged import below, with the
  new tables and `items`. The operators read each cell of P12 through `items`, and without it the
  build stops on `type mismatch`. The import drops `origin`, `horizon` and `infinity`, which no
  operator reads once this proposal lands. On 2026-12-12, under Nim 2.4.0, it builds with P14, P04,
  P12, P01 and this proposal at library commit `7ef9f4d`. The suites and `laws.nim` pass at rga4d
  and cga5d, and no run checks it at the other algebras.

```nim
import ./[emitters, multivectors]
from ./algebra {.all.} import
  Basis, Coefficient, Grade, GradeAnti, DIMENSIONS, IS_CONFORMAL, IS_RIGID,
  grade, gradeAnti, scalar, scalarAnti, high, low, `==`
from ./cayleys {.all.} import
  Cayley1D, Cayley2D, BasisSigned, Chiral, Formal, Partial, Spatial, complement, items,
  CAYLEYS_COMPLEMENT, CAYLEYS_DOT, CAYLEYS_DUAL, CAYLEYS_INTERIOR, CAYLEYS_PARTS,
  CAYLEYS_REVERSE, CAYLEYS_WEDGE, CAYLEYS_WEDGE_DOT, CAYLEYS_NORM_SQUARED, CAYLEY_ATTITUDE
when IS_RIGID:
  from ./cayleys {.all.} import CAYLEYS_SUPPORT
when IS_CONFORMAL:
  from ./cayleys {.all.} import
    CAYLEY_CARRIER, CAYLEY_CARRIER_CO, CAYLEY_CENTER, CAYLEY_CONTAINER,
    CAYLEYS_NORM_SQUARED_RADIUS
```

## Evidence

Each of the five operators takes ×0.17 to ×0.49 of its time at pin, for one operand of kind General.
The two supports gain least at rga3d, at ×0.46 and ×0.49. The partner takes ×0.69 to ×0.71 of pin at
cga5d, for each kind of its operand. The evaluation of 2027-01-01 took these times on the stack of
P14, P04, P12, P01 and this proposal.

The evaluations of P14 and P04 alone time each of these operators for kind General at ×0.99 to
×1.01 of pin. So does the evaluation of P01 on P12. So the gain belongs to this proposal.

Five count claims hold the multiplies of each operator. `∩` and `∪` take 54 each at rga4d,
against 162 at pin. At cga5d, `⊞` takes none against 243, and `⊙` and `⊡` take 162 each against
486 and 243. So a count claim fails if one of the five keeps its chain.

No measurand of the bench takes a typed operand, so no count claim holds the typed forms. A
probe outside the tree exported one function for each operator and named type, and the
inspector counted its emitted C. It took the count once with the typed forms through each chain,
as P04 writes them, and once with this proposal. Both builds ran Nim 2.4.0 with `-d:release`,
on 2026-12-08. Each typed form takes as many adds as before, and one call in place of 3 to 5.

| Operator | Algebra | Multiplies at even type | Multiplies at odd type |
|----------|---------|-------------------------|------------------------|
| `∩` | rga4d | 17 → 13 | 18 → 14 |
| `∪` | rga4d | 17 → 13 | 18 → 14 |
| `⊞` | cga5d | 8 → 0 | 8 → 0 |
| `⊙` | cga5d | 48 → 40 | 49 → 41 |
| `⊡` | cga5d | 41 → 41 | 40 → 40 |

At each type of one grade, the multiplies of the first four fall or stay at zero, and those of `⊡`
stay equal. The C compiler can fold a product by the constant 1 of a chain, so its machine code can
gain less than these counts show. No evaluation times a typed operand.

`laws.nim` holds each operator equal to the chain that pin spells, on 256 seeded dense samples. It
spells each chain through operators that this proposal leaves alone. So it spells the center through
`☆` and `∧`, and not through `⊞`, which this proposal replaces too. It also holds each typed form
equal to the whole form, and its type to the bases that its table reaches. It checks each named
type, and its claim names each of the nine algebras. A second claim runs the walk of P12 at the
nine algebras on the stack of this proposal. So each slot past the count of each table that it
adds holds the default term.
