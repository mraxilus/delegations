# Examples

Worked examples that `CONSTITUTION.md` and `STYLE.md` point into. Each section names the rule
that it shows. Read an example where a rule alone does not settle a case. Transfer the
decision, and not the syntax.

The excerpts come from `lengyel/projective_geometric_algebra_illuminated` in the replications
repository, at commit `16dbc17`. An excerpt is verbatim, except where its note says what
changed. Where the reference holds nothing for a rule, the section carries an example
constructed in its vocabulary, and its note opens with "Constructed".

## I.6: An internal that a sibling reaches

```nim
func `and`(a, b: BasisFlags): BasisFlags {.borrow, compileTime, used.}  # Used in `cayleys.nim`.
```

Changed from `algebra.nim`, where the reference puts one space before the comment marker and
writes the path bare. X.9 asks for two spaces, and VI.10 asks for backticks. The function stays
private, and `cayleys.nim` reaches it through `{.all.}`. The pragma silences the unused warning,
and the comment names the sibling that uses it.

## II.6: A restore issues a new revision

```nim
func restoreFrom*(frame: var Frame, snapshot: Frame) =
  ## Replace frame's whole content with snapshot, at revision no earlier state carried.
  ##   Every whole-frame replacement, i.e. undo, redo, clear, load, comes through here.
  ##     Revision only ever rises, so no two states any cache derived from share one.
  let revision_live = frame.count_edits
  frame = snapshot
  frame.count_edits = max(revision_live, snapshot.count_edits) + 1
```

Constructed. A `Frame` holds the multivectors that a page draws, and a cache of their unitized
forms is keyed on `count_edits`. The snapshot carries an old revision. A cache keyed on that
revision would serve the forms of the undone state. So the restore issues a revision newer
than any other.

## II.7: A retreat records its cost

```text
4268078 refactor(pga): remove ast generation of cayleys due to compile times
```

The subject names what was removed, and the cost that forced the removal. A later reader can
review the decision when that cost changes.

## II.9: A copy names its sibling

```ts
/* Basis names of 3D RGA as union type, mirroring `Basis` in `algebra.nim` exactly. */
type Basis = 'S' | 'E1' | 'E2' | 'E3' | 'E23' | 'E31' | 'E12' | 'E321'
```

Constructed. A page in TypeScript cannot import the enum. A union type is a check that its
compiler makes over the whole file, and an exported array of names gives no such check. So the
names are copied, and the comment names the sibling, so that a fix to one reaches the other.

## III.3: Related glyphs show their relation

```nim
## List glyph, name and notation of each operator:
##   | ∙   | bulk(Round)   (†) | 𝐦∙          |
##   | ∘   | weight(Round) (†) | 𝐦∘          |
##   | ■   | bulkFlat       †  | 𝐦■          |
##   | □   | weightFlat     †  | 𝐦□          |
##   | ★   | dualBulk          | 𝐦★          |
##   | ☆   | dualWeight        | 𝐦☆          |
```

From the operator tables in `pga.nim`, rows from two tables put together under a constructed summary
line, since VI.1 opens each doc with a verb. A filled glyph is the bulk, and a hollow glyph is its
weight. The shape of the pair carries the relation, so that a reader learns one rule and not six
glyphs.

## IV.4 and IV.5: The special case lives in the return type

```nim
func grade*(b: Basis): Grade {.inline.} =
  ## Count number of vector basis elements present in factorization of basis.


func multiplyExterior(
  a, b: BasisSigned
): tuple[basis: BasisSigned, is_degenerate: bool] {.compileTime.} =
  ## Perform exterior product of two bases, reducing to its standard basis form.
  ##   If duplicate 1-vectors are present, `is_degenerate` returns true.

func grade*(m: Multivector): Option[Grade] =
  ## Get grade of multivector, if k-vector.
```

Three routines from `algebra.nim`, `cayleys.nim` and `multivectors.nim`, with their bodies left
out. The tuple takes commas between its fields, where the reference writes semicolons. Every
basis has a grade, so the first returns the plain value. A degenerate product still carries a
basis, so the second returns it beside a named flag. A mixed multivector has no grade, so the
third returns an `Option`.

## IV.6: Arenas, a scratch arena, and handles

```nim
Pool* = object  ## Define fixed-capacity arena of multivectors, addressed by stable handle.
  elements: array[HANDLES_MAX, Multivector]  ## Hold geometry of each handle.
  grades: array[HANDLES_MAX, Option[Grade]]  ## Cache grade of each handle, once per revision.
  bound: int  ## Mark live extent, where every walk stops, never at `HANDLES_MAX`.
```

```nim
## Allocate everything at runtime from two arenas, each with its own lifetime:
##
##   |--------|--------------------------------|-------------------------------------|
##   | Arena  | Reset                          | Backs                               |
##   |--------|--------------------------------|-------------------------------------|
##   | Frame  | On next frame's swap, so last  | Draw loop's scratch: coefficients   |
##   |        | frame's bytes survive this one | one projection step assembles       |
##   |        |                                | before emitting them.               |
##   | Export | After each unit of work, i.e.  | One rendered table of products,     |
##   |        | one table written              | built once, read once.              |
##   |--------|--------------------------------|-------------------------------------|
```

Constructed. The pool is a fixed arena, and a caller holds a handle into it and never a
reference. Each dynamic buffer has one arena, and the arena owns its lifetime. A step that
needs a temporary takes it from a scratch arena that is reset as a whole.

## IV.8 and IX.2: The types of the operands select the form

```nim
func `⟇⟇~∘`*[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]): auto {.inline.} =
  ## Transform 𝐦 by 𝐧, each of any type, i.e. 𝐧 ⟇ 𝐦 ⟇ 𝐧̰.
  ##   Narrower type takes table of bases of `A` and `B` alone, built when code compiles.
  ##     E.g. for motor type at rga4d, reads 8 of 16 bases of 𝐧.
  ##   Whole `Multivector` keeps chain of three steps, i.e. (𝐧 ⟇ 𝐦) ⟇ 𝐧̰.
  ...

# Not antieven table for every `Multivector`: transform by flector would give zero.
```

Constructed, in the types of `multivectors.nim` at `3d9696e`, since the reference at `16dbc17`
holds no `MultivectorOf`. The operator takes every instance. A narrower type takes a table built
from its bases when the code compiles, and the whole `Multivector` keeps the chain of three steps.
At rga4d the motor type is `MultivectorEven`, so its table reads 8 bases of 𝐧 and not 16. One
table of antieven pairs for every `Multivector` reads no antiodd part, so each transform by a
flector gives zero. The law of IX.2 gives one dense 𝐧 to the operator and to the chain, so it
trips on that table.

## V.9: Acronyms a layman knows, and paths in full

```text
3D  ID  JSON  URL                                          stay, the root glossary lists them
PGA  RGA  CGA                                              stay, the root glossary defines them
SoA  AoS                                                   spelled out
projective_geometric_algebra_illuminated/  tests/rga3d/  test_rga3d.nim
```

Constructed. The first row holds acronyms that a layman meets at school, on the web and in
data, and the root glossary lists them. The second row holds the names of the algebras, which
the root glossary defines under the conventions of Lengyel. The third row holds acronyms of a
field that no glossary defines, so a name spells them out. The path line follows the reference
library at `3121342`. The test file carries its word before its name.

## VI.7 and VIII.1: A claim names its register

```nim
## Allocate nothing on heap, so user can fully control memory management.
##   NOTE: Partially true in current implementation, but should be at end state.
```

```nim body
  # TODO: Create LUT for all possible valid basisflags instead of computing each call.
  #   Not even sure if this will provide speed-up.
```

From the header of `pga.nim`, and changed from `isNegatedByJoinLexicographic` in `cayleys.nim`,
where the reference writes "a speed-up" and VI.5 drops the article. The header opens with a verb, as
VI.1 asks, where the reference writes "Heap usage avoided". The second line of the TODO indents two
spaces from `TODO:`, as VI.2 asks, where the reference counts from the text after it. The first
claim is intended, and it says so. The second cost is expected but not measured, and it says so.

## VIII.2: The convention of the authority, and its cost

```nim
func constructAlgebra(dimensions: int): Algebra {.compileTime.} =
  ## Construct algebra of given dimensions.
  ##   Follow Lengyel's basis convention as opposed to lexicographic ordering.
  ##     For pedagogical interop with standard linear algebra and related math.
  ##   Cost of deviation from lexicographical ordering:
  ##     Exterior product must round-trip bases through lexicographical ordering.
```

```nim body
  #   I.e. must first map from canonical to lexicographical, compute parity, then map back.
  #   All due to using Lengyel's ordering, chosen for interop with standard linear algebra.
```

From `algebra.nim`, with the list of differences left out, and from `multiplyExterior` in
`cayleys.nim`. The definition gives the choice, the reason and the cost. The place where the
cost falls names the convention again.

## IX.3: A guard, and a floor on what passed

```nim
test "Equation 2.99":
  var passed = 0
  for 𝐦, 𝐧, _ in multivectorsRandom():
    if 𝐦.grade.isNone or 𝐧.grade.isNone: continue
    if 𝐦.grade.get + 𝐧.grade.get != Grade.high: continue
    inc passed
    ...
  check passed >= SAMPLES_FLOOR
```

Changed from `tests/suites.nim`. The iterator takes its full word by V.6, and its head first by
V.2. The counter and the floor are the form that IX.3 asks for, where the reference has only
the guards. The guards pass between one sample in eight and one in five, by dimension. Without
the floor, a guard that rejects every sample leaves a test that passes with no evidence.

## X.2: Two tiers of banner

```nim
#[ Dynamic Operators ]#


#[[ Wedge ]]#

func `∧`*(s: float, m: Multivector): Multivector {.inline, noinit.} =
  ## Multiply scalar and multivector through exterior product, i.e. 𝐬 ∧ 𝐦.
```

Changed from `operators.nim`: the reference writes the second tier as `#[ Wedge ]#`, and X.2
marks it with `#[[ ]]#`. A child that follows its parent at once keeps its own two blank
lines.

## X.11: A configuration block beside its family

```nim
defineOperator(symbols = "∙", …)
defineOperator(symbols = "∘", …)
when IS_CONFORMAL:
  defineOperator(symbols = "■", …)
  defineOperator(symbols = "□", …)
⋮
when IS_RIGID:
  defineOperator(symbols = "|∙²", …)
  defineOperator(symbols = "|∘²", …)
when IS_CONFORMAL:
  defineOperator(symbols = "|∙²", …)
  defineOperator(symbols = "|∘²", …)
  defineOperator(symbols = "|■²", …)
```

Shortened from `operators.nim` at `3d9696e`. The flat parts `■` and `□` exist only in the
conformal build. They sit beside the round parts `∙` and `∘`, and not in one block with the
norms. The squared norms differ by configuration, so their two blocks stand together, and the
rigid build, which a build gets by default, comes first.

## STYLE, section 2: A push over foreign bindings

```nim
{.push header: "reference/cayley.h".}
type  #  Define foreign types header declares.
  EntryCayley* {.bycopy, importc: "cayley_entry".} = object
...
proc wedgeReference*(a, b: cint): EntryCayley {.importc: "cayley_wedge".}
{.pop.}
```

Constructed. The reference binds no foreign code, so this oracle for the tests, a C table of
the wedge product, is invented. One header binds every foreign declaration in the block, and
`{.pop.}` closes it. An ordinary pragma is never pushed, so that the pragmas of a routine stay
visible where it is defined.
