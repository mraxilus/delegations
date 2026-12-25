# Notes in the margin

Each note quotes lines of the library at pin, and says what a reader finds there. Status
`open` is work that nobody has proposed yet. Status `decide` is a choice for the Architect.
Status `proposal` names a proposal that explores the note. Status `ruled` is a choice that the
Architect made, with what it costs.

`drive` holds each quote to the pin. A quote that does not occur once at pin is a finding, so
a note never points at lines that say something else.

## Every operand is dense

`pga/multivectors.nim` · proposal

```nim
  MultivectorOf*[B: static Bases] = object  ## TODO: Document.
    elements: array[B.card, Coefficient]  ## TODO: Document.
```

Each product takes and returns `Multivector`, the instance over all 2^D bases. A point carries
all 2^D coefficients, and each product reads every coefficient. Of the measurands with a typed
reference, most spend more multiplies than the reference, and this is why.

An instance holds only the coefficients of its own bases, and the norms return two of them. Grade
restriction still lives in the emission of each product, and the tables stay whole. Proposal P04,
`basis-set-forms`, explores products that return only the bases they reach.

## What an out-of-range grade does

`pga/multivectors.nim` · decide

```nim
func `{}`*[G: Grade | GradeAnti](m: Multivector, grade: G): Multivector =
  ## Select (anti)grade-vector part from multivector, i.e. ⟨𝐦⟩k or ⟨𝐦⟩𝕜.
  let g = when G is GradeAnti: grade.toBase else: grade
  for b in LUT_BASES_BY_GRADE[g]:
    result[b] = m[b]
```

`m{Grade(5)}` in a 4D algebra indexes `LUT_BASES_BY_GRADE` past its end, and raises
`IndexDefect` in debug and in release. That can be the right contract, but the doc string does
not say so.

The Architect decides: raise, return zero, or reject at compile time.

## Scalar-valued products return a whole multivector

`pga/operators.nim` · proposal

```nim
    docs = """Get bulk squared norm of multivector, i.e. ‖𝐦‖∙² = 𝐦∙𝐦.""",
```

`∙ ∘` and the squared norms each write a full multivector to carry one coefficient. For those
operations, the result alone puts them above the byte bound. The norms return
`MultivectorScalars`, which holds 𝟏 and 𝟙 alone.

An emitter that returns that pair, for a table whose products all land in 𝟏 or 𝟙, closes the rest.
Proposal P04, `basis-set-forms`, returns the kind of exactly the bases that the result reaches,
which here is one coefficient.

## What the conformal norms compute

`pga.nim` · proposal

```nim
  func normCenter*(m: Multivector): MultivectorScalars {.inline, error: "TODO:  |⊙m".}
    ## Get center norm of multivector.
```

Each of the four norms of the book measures the size of its own part, from `CAYLEYS_PARTS`, as
in Table 4.12. The radius norm takes a float root of 𝐦 ∘ 𝐦 on 𝟙, as in (4.45), so it is NaN for an
imaginary object. Two parts of Section 4.3 are not in the library. The center norm, (4.43), is a
stub. Unitization divides by the round weight norm, which is zero for a flat object, so a flat
object stays as it is.

Change `conformal-norms` fills `|⊙`. Proposal P11, `unitize-general`, unitizes any element by one
rule. A round object divides by its round weight norm, and any other element by √|𝐦 ∘ 𝐦|, which
is the flat weight norm of a flat object.

## Why five conformal law suites fail

`tests/suites.nim` · ruled

```nim
  test "Equation 2.87-89":
```

Each norm law of Chapter 2 skips under the conformal metric. With those gates removed at pin,
five suites fail: 2.87-89, 2.90-94, 2.97-98, 2.99 and 2.103. 2.87 and 2.88 take each norm as the
root of the whole dot or antidot, and 2.90 takes `|` as the sum of the round norms. Under the
conformal metric each norm is the size of one part, as Table 4.12 defines, and `|` adds the flat
norms. So those laws do not hold there, and the gates are correct.

2.89a holds, since `^` divides by `|∘`. 2.103 is `★𝐦 =~ /(∙𝐦)`, which is not a norm law. The
gates stay, by a ruling of the Architect on 2026-10-11, so no change removes them. To test them
again, remove the gates of these suites, and run the conformal stubs.

## Open import of `algebra.nim` in `cayleys.nim`

`pga/cayleys.nim` · open

```nim
import ./algebra {.all.}
```

`import ./[algebra {.all.}]` opens the module boundary. This file needs `complement`,
`toFlags`, `toDigits` and the `BasisFlags` operations. They are private in `algebra.nim`, and
marked `{.used.}`.

Export them with a doc line that says they are internal. Change `imports-narrow` does the same
for `operators.nim`.

## Whether the squared norms are public

`pga/operators.nim` · decide

```nim
  defineOperator(
    symbols = "|∙²",
    docs = """Get bulk squared norm of multivector, i.e. ‖𝐦‖∙² = 𝐦∙𝐦.""",
    cayley = CAYLEYS_NORM_SQUARED.bulk.round,
    as_unary = true,
  )
```

`|∙²` and `|∘²`, and under the conformal metric `|■²`, `|□²` and `|⊘²`, are useful in their own
right. None has an alias or a row in the operator tables of `pga.nim`. `²` is not an operator
character, so a caller must spell each in backticks.

If they are public, they need aliases and table rows. If they only serve other operators,
make them private.

## Projections chain full products through intermediates

`pga.nim` · open

```nim
func projectCentral*(m, n: Multivector): Multivector {.inline.} = n ∨ (m ∧★ n)
```

Each projection chains a dual product and a full product. So it fills, holds intermediates
and copies. Its multiplies are at the bound, and its bytes are not. A generated two-step chain
removes the intermediates; the docket shows each projection against the bound.

## Each call fills its temporary with zeros

`pga/operators.nim` · proposal

```nim
  func `⊙`*(m: Multivector): Multivector = ⊞m ∨ m
```

A multivector is larger than three floats, so a call returns it through a hidden pointer. Where
the callee is `noinit`, the pinned compiler fills the temporary of the call with zeros before the
call. Each product writes every coefficient, so the fill does no work. Where the callee fills its
own result, as `⊞` does, the caller fills nothing. The last step of a chain writes the result in
place. So the support `∩` fills two temporaries for its three steps, and the center `⊙` fills
none for its two.

A local declared `noinit` and then assigned takes the result in place, with no fill. A `let`
does not, where an argument of the call has its type. The alias check of the compiler,
`isPartOf`, counts a `var` as a fresh location, and not a `let`. Nimony fills nothing, since it
proves that each location is assigned before use.

The compound operators are not inline, and gcc keeps fills in their machine code. The support at
`rga4d` clears its two temporaries with `rep stos`. Proposal P08, `compound-tables`, gives each
compound operator one table and no step. Proposal P03, `partner-sign`, writes the first step of
its partner into such a local.

## `Formal.round` under the rigid metric

`pga/cayleys.nim` · decide

```nim
  Formal*[T] = object  ## TODO: Document.
    when IS_RIGID:
      round*: T  ## TODO: Document.
    else:
      flat*, round*: T  ## TODO: Document.
```

Under the rigid metric, `Formal` has one field, `round`, and nothing in a rigid algebra is
round. Change `doc-comments-2` says so in a comment. A rename moves every `CAYLEYS_PARTS`
call site with it, so the Architect decides.

## Unary part extractions against their fill

`pga/operators.nim` · open

```nim
      ident"Multivector",
      nnkIdentDefs.newTree(ident"m", ident"Multivector", newEmptyNode()),
    ),
    pragma = nnkPragma.newTree(ident"inline", ident"noinit"),
```

Unary operators write every coefficient, with `noinit`. The bench fills each result array with
zeros once, and the compiler can delete each store of zero that repeats that fill. So the
bench can favour a form that fills over one that writes every coefficient. Timed alone, the form
that writes every coefficient does not lose.

## Binary products against their fill

`pga/operators.nim` · open

```nim
    params = nnkFormalParams.newTree(ident"Multivector", ident_defs),
    pragma = nnkPragma.newTree(ident"inline", ident"noinit"),
```

Binary products also write every coefficient, with `noinit`. The same effect of the bench applies:
`∨★` measured slower than a form with a fill, and timed alone it does not lose.

## Partner scans grade at run time

`pga/operators.nim` · open

```nim
  func `⊛`*(m: Multivector): Multivector =
    ## Get partner of multivector, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
    let sign = Coefficient(-1^(int(m.grade.get) + 1))
    sign * ⊡(☆m) ∨ ⊟m
```

`⊛` reads `m.grade.get`, which scans every coefficient. The sign (−1)^(grade+1) can fold into the
first table, by the grade of the first factor of each term. That is exact under the
homogeneity that `⊛` already asserts.

Partner is then a two-step chain of generated products. Change `partner-guard` asserts the
precondition until then.

## Whether 𝐞̄ₙ₋₁ is the conformal horizon

`pga/cayleys.nim` · decide

```nim
func horizon(t: typedesc[Basis]): BasisSigned {.compileTime.} =
  ## Alias basis representing horizon (i.e. 𝐞̄ₙ in RGA; 𝐞̄ₙ₋₁ in CGA).
  ##   TODO: Is 𝐞̄ₙ₋₁ horizion in conformal?
  Basis.origin.complement(Chirality.Right)
```

The library asks this in a TODO. At 5D, the typed reference defines the attitude as
`𝐚 ∨ 𝐞̄₄`, and the generated attitude passes the conformal suite against it. The other conformal
dimensions are unchecked.

## Norm returns a pair with no arithmetic

`pga.nim` · proposal

```nim
func norm*(m: Multivector): MultivectorScalars {.inline.} = |m
  ## Get geometric norm of multivector as distance from origin.
```

The book writes ‖𝐦‖ = s𝟏 + t𝟙, and `MultivectorScalars` holds that pair and no other coefficient.
The library gives the pair no root, division or exponential. So the library's suites define `sqrt`,
`sqrtAnti` and `div` of their own, beside a TODO to move them into the library. Proposal P10,
`homogeneous-scalar`, gives such a pair a root and a division of its own.

## Support is three dense products

`pga.nim` · proposal

```nim
  func support*(m: Multivector): Multivector {.inline.} = ∩m
    ## Perform orthogonal projection of origin (i.e. eₙ) onto multivector.

  func supportAnti*(m: Multivector): Multivector {.inline.} = ∪m
    ## Perform orthogonal projection of horizon (i.e. e̅ₙ) onto multivector.
```

`∩` is `m ∨ (𝐞ₙ ∧ ☆ m)`: a dual, a wedge with a constant basis element, and an antiwedge.
The wedge with one basis element is a signed selection, not a full product. Proposal P01,
`cayley-derivation`, generates `∩` and `∪` as one table each, through map operators.

## Unitization keeps the sign of the weight

`pga.nim` · ruled

```nim
func unitize*(m: Multivector): Multivector {.inline.} = ^m
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. 𝐦̂ = 𝐦 / ‖𝐦‖∘.
  ##   Shorthand for weight normalization, i.e. weight has magnitude of one.
  ##   Projects higher-dimensional representations of objects into Eucledian space.
  ##     By scaling weight of 𝐦 to unit magnitude.
```

`^` divides by the weight norm, which is a root and so positive. So a negative weight stays
negative, and w = −2 unitizes to w = −1. The book asks only that the round weight norm have unit
magnitude, in Section 4.3, and the wiki asks only w² = 1 of a point. `unitize` projects into
Euclidean space only where the weight is positive. Elsewhere (x, y, z) holds the mirror image of
the position, and a caller divides by w to read it. The order of operands sets the sign: planes
x = 1, y = 2 and z = 3 meet at (1, 2, 3, 1) as g1 ∨ g2 ∨ g3, and at (−1, −2, −3, −1) as
g2 ∨ g1 ∨ g3. `^` leaves both as they are.

Lengyel's code fixes the sign where the weight is one coordinate. `Unitize` divides a point and a
round point by the signed w, so w = 1, and for a point it returns `Point3D`, three floats with an
implicit w. It multiplies a sphere by −1/u, so u = −1, since `Dual` of a round point with w = 1 is
the sphere with u = −1 and the same center. Lines, planes, dipoles and circles keep their sign in
both. The Architect chose the rule of the book on 2026-10-10, since `unitize` takes any
multivector, and the sign of the code needs the type of the object. The typed reference here takes
the same rule.

In 64-bit floats, a unitized point takes 24 bytes in place of 32, and it spends less:

| Operation | Homogeneous | Unitized | Saved |
|-----------|-------------|----------|-------|
| Join of two points | 12 mul, 6 sub | 6 mul, 6 sub | 6 mul |
| Join of line and point | 12 mul, 8 add | 9 mul, 8 add | 3 mul |
| Meet of point and plane | 4 mul, 3 add | 3 mul, 3 add | 1 mul |
| Antisupport | 6 mul, 2 add | 3 mul, 2 add | 3 mul |
| Transform by motor | 25 mul, 18 add | 21 mul, 18 add | 4 mul |
| Unitize, book against code | 1 abs, 1 div, 4 mul | 1 div, 3 mul | 1 abs, 1 mul |

The verb `unitized` times each pair twice, and `baseline/unitized.json` holds the medians, taken
on 2026-12-25 on linux amd64, 4 cores, a Xeon of family 6 model 167. Each ratio is unitized time
over homogeneous time, over 1024 points in cache and 1,048,576 streamed from memory. Padded is the
unitized point in 32 bytes, so it shows the saved arithmetic apart from the smaller layout.

| Operation | In cache | Padded, in cache | From memory | Padded, from memory |
|-----------|----------|------------------|-------------|---------------------|
| Join of two points | ×0.76 | ×0.79 to ×0.80 | ×0.88 | ×0.89 to ×0.95 |
| Join of line and point | ×0.81 | ×0.84 to ×0.85 | ×0.90 to ×0.93 | ×1.02 to ×1.06 |
| Meet of point and plane | ×0.98 | ×1.00 | ×0.86 to ×0.96 | ×0.97 |
| Antisupport | ×0.88 | ×0.88 to ×0.89 | ×0.82 to ×1.01 | ×1.04 to ×1.05 |
| Transform by motor | ×1.00 to ×1.01 | ×1.03 | ×0.87 to ×0.91 | ×1.04 to ×1.05 |
| Unitize, code against book | ×0.85 to ×0.99 | ×0.92 to ×1.02 | ×0.87 to ×0.92 | ×0.99 |

The null pair reads ×0.99 to ×1.00 in cache, and ×0.89 to ×1.01 from memory. In cache, the unitized
joins and the antisupport run faster, by an eighth to a quarter, and padded points keep most of that
gain. So there the saved arithmetic carries it. The meet and the transform run about as fast as
their homogeneous forms. The unitize moved by a seventh between the two takes, so its figure in
cache is weak alone.

From memory, three floats in place of four run the two joins at ×0.88 to ×0.93. Padded, they run
×0.89 to ×1.06, against ×0.89 to ×1.01 for the null pair. So from memory the bytes carry most of
that gain, and it is no larger than what the null pair strays. A take of 2026-10-10, whose processor
no stamp names, read those joins at ×0.90 to ×1.00 in cache and ×0.63 to ×0.86 from memory. So the
saving depends on the machine, and only a typed point with an implicit weight reaches it.
