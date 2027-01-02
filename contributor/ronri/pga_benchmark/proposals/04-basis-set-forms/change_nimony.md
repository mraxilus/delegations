# Forms of basis-set types, on the Nimony port

This is P04 written on P21. The values and the types are those of `change.md`, and the means differ.
It quotes the port with the proposals of layer 0 in it. `change.md` stays beside it while the
proposals above P04 still build on the form for Nim 2.

- **One function for each operator.** `defineOperator` now defines a generic function, which serves
  whole multivectors and typed ones. For Nim 2, each operator has two forms, and Nim picks the one
  that is not generic. The calls of `defineOperator` stay as the library writes them.
- **The plugin gives the type of the result.** `MultivectorOf[reached("…", A, B)]` is the return
  type, as `union` is for the sums. So `basesMapped`, `basesMultiplied` and the three templates of
  the form for Nim 2 go. So do its three macros, `emitMappedByBasis`, `emitMultipliedByBasis` and
  `emitScaledByBasis`.
- **Each operator carries its terms as text.** The plugin reads a table once, where the operator is
  defined. It then writes `16 0*0+0 0*1+1 …` into the function, and each use hands over that text.
  Where each use handed over the table itself, a build at rga5d filled the disk.
- **Each alias states its type.** `func bulk*[B: static Bases](m: MultivectorOf[B]): typeof(∙m)`
  takes the place of `auto`, which Nimony lacks.
- **The supports stand in `pga/compounds.nim`.** Their types name operators that the plugin writes.
  Nimony reads the signatures of a module before it runs the plugin there, so they need a module of
  their own. Each has one form, because `widened` gives 𝐞ₙ every basis beside a whole operand.
- **A type of no bases takes no bytes.** Under Nim 2 it takes 8. Its value still widens to zero.
- **No alignment.** Nimony starts each block of its allocator at 16 bytes, as for P05. So
  `alignment` of the form for Nim 2 stays out.
- **The tests spell their own chains.** One function serves whole and typed operands here, so a
  whole result is no reference for a typed one. The suite spells each operator built from others
  over whole multivectors. One more test holds the exact type that each gives for a vector.

### Evidence

The programs of `comparison.md`, and of `regress.md` of P21, run over P04 for Nim 2 and over this
text:

- **Each operator and alias over each named type,** with a vector on the right of each operator of
  two operands. All nine algebras give the same bits, in 467 to 912 lines each. Only the size of the
  type of no bases differs, as above. At rga4d, each pair of named types gives the same bits too, in
  1 453 lines.
- **Each operator over whole multivectors.** All nine algebras give the same bits. So do a release
  build and a build with no checks at rga4d, and a build of 32-bit floats at cga3d. JavaScript,
  WebAssembly and native code with no C library give the same bits at rga4d, cga3d and cga5d.

The suites of the library pass at all nine algebras, with the seven tests of the suite
`Typed operators`. Each of three planted faults fails one test: a sign of the partner, a sign of the
horizon, and a support that is too wide.

**Run time.** Each time below is in ns for one call, on an Intel Xeon at 2.10 GHz, on 2027-01-01. It
is the least of 7 runs in C, and of 3 runs in Node for the other two. The results are equal.

| Call at rga4d | Nim 2, C | Port, C | Nim 2, JavaScript | Port, WebAssembly |
|---------------|---------:|--------:|------------------:|------------------:|
| `p ∧ q`, two points | 3.3 | 2.5 | 88 | 34 |
| `p ∨ q`, two planes | 3.4 | 2.4 | 148 | 40 |
| `p ⟇ q`, two motors | 10.6 | 11.1 | 127 | 48 |
| `q ⟇ p ⟇ ~∘q`, a point by a motor | 17.0 | 14.9 | 198 | 79 |
| `m ⟑ n`, two whole multivectors | 44.4 | 50.0 | 673 | 115 |

The last row reads the same on P21 alone. So the compiler makes that difference, and not P04.

**Build time.** A program that imports the library alone takes 8.7 s to build at rga4d, against 8.0
on P21. At cga5d it takes 14.1 s against 15.7, inside the spread. The suite at rga4d takes 35 s,
where Nim 2 takes 16 s for the suite of its form. Each pair of types in the suite runs the plugin
twice. Each figure is the median of 3 to 5 clean builds in turns, on 2027-01-01.

## Edit `pga.nim`

```nim
## This file serves as documentation for underlying operators provided in `operators.nim`.
```

```nim
## This file serves as documentation for underlying operators provided in `operators.nim`.
##   Those built from others stand in `compounds.nim`.
```

## Edit `pga.nim`

```nim
import ./pga/[algebra, cayleys, multivectors, operators]
export algebra except BasisDigits, BasisFlags, countSetBits, toBasis, toDigits, toFlags, `and`,
  `not`, `xor`
export cayleys except CAYLEYS, CayleysAll
export multivectors except BasesNamed, SETS_NAMED
```

```nim
import ./pga/[algebra, cayleys, compounds, multivectors, operators]
export algebra except BasisDigits, BasisFlags, countSetBits, toBasis, toDigits, toFlags, `and`,
  `not`, `xor`
export cayleys except CAYLEYS, CayleysAll
export compounds
export multivectors except BasesNamed, combineOperands, SETS_NAMED, stored
```

## Edit `pga.nim`

```nim
  func bulk*(m: Multivector): Multivector {.inline.} = ∙m
    ## Extract bulk of multivector.
    ##   Bulk contains object's position.

  func weight*(m: Multivector): Multivector {.inline.} = ∘m
```

```nim
  func bulk*[B: static Bases](m: MultivectorOf[B]): typeof(∙m) {.inline, untyped.} = ∙m
    ## Extract bulk of multivector.
    ##   Bulk contains object's position.

  func weight*[B: static Bases](m: MultivectorOf[B]): typeof(∘m) {.inline, untyped.} = ∘m
```

## Edit `pga.nim`

```nim
  func bulkFlat*(m: Multivector): Multivector {.inline.} = ■m
    ## Extract flat bulk of multivector.
    ##   Bulk contains object's position.

  func bulkRound*(m: Multivector): Multivector {.inline.} = ∙m
    ## Extract round bulk of multivector.
    ##   Bulk contains object's position.

  func weightFlat*(m: Multivector): Multivector {.inline.} = □m
    ## Extract flat weight of multivector.
    ##   Weight contains object's attitude and orientation.

  func weightRound*(m: Multivector): Multivector {.inline.} = ∘m
```

```nim
  func bulkFlat*[B: static Bases](m: MultivectorOf[B]): typeof(■m) {.inline, untyped.} = ■m
    ## Extract flat bulk of multivector.
    ##   Bulk contains object's position.

  func bulkRound*[B: static Bases](m: MultivectorOf[B]): typeof(∙m) {.inline, untyped.} = ∙m
    ## Extract round bulk of multivector.
    ##   Bulk contains object's position.

  func weightFlat*[B: static Bases](m: MultivectorOf[B]): typeof(□m) {.inline, untyped.} = □m
    ## Extract flat weight of multivector.
    ##   Weight contains object's attitude and orientation.

  func weightRound*[B: static Bases](m: MultivectorOf[B]): typeof(∘m) {.inline, untyped.} = ∘m
```

## Edit `pga.nim`

```nim
func norm*(m: Multivector): MultivectorScalars {.inline.} = |m
  ## Get geometric norm of multivector as distance from origin.

func normalizeBulk*(m: Multivector): Multivector {.inline.} = ^∙m
  ## Normalize multivector so bulk norm has unit scalar magnitude (𝟏).

func normalizeWeight*(m: Multivector): Multivector {.inline.} = ^∘m
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. |𝐦|∘ = 𝟙.

func unitize*(m: Multivector): Multivector {.inline.} = ^m
```

```nim
func norm*[B: static Bases](m: MultivectorOf[B]): typeof(|m) {.inline, untyped.} = |m
  ## Get geometric norm of multivector as distance from origin.

func normalizeBulk*[B: static Bases](m: MultivectorOf[B]): typeof(^∙m) {.inline, untyped.} = ^∙m
  ## Normalize multivector so bulk norm has unit scalar magnitude (𝟏).

func normalizeWeight*[B: static Bases](m: MultivectorOf[B]): typeof(^∘m) {.inline, untyped.} = ^∘m
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. |𝐦|∘ = 𝟙.

func unitize*[B: static Bases](m: MultivectorOf[B]): typeof(^m) {.inline, untyped.} = ^m
```

## Edit `pga.nim`

```nim
  func normBulk*(m: Multivector): MultivectorScalars {.inline.} = |∙m
    ## Get bulk norm of multivector as size of bulk components.

  func normWeight*(m: Multivector): MultivectorScalars {.inline.} = |∘m
```

```nim
  func normBulk*[B: static Bases](m: MultivectorOf[B]): typeof(|∙m) {.inline, untyped.} = |∙m
    ## Get bulk norm of multivector as size of bulk components.

  func normWeight*[B: static Bases](m: MultivectorOf[B]): typeof(|∘m) {.inline, untyped.} = |∘m
```

## Edit `pga.nim`

```nim
  func normBulkRound*(m: Multivector): MultivectorScalars {.inline.} = |∙m
    ## Get round bulk norm of multivector as size of round bulk components.

  func normWeightRound*(m: Multivector): MultivectorScalars {.inline.} = |∘m
    ## Get round weight norm of multivector as size of round weight components.

  func normBulkFlat*(m: Multivector): MultivectorScalars {.inline.} = |■m
    ## Get flat bulk norm of multivector as size of flat bulk components.

  func normWeightFlat*(m: Multivector): MultivectorScalars {.inline.} = |□m
```

```nim
  func normBulkRound*[B: static Bases](m: MultivectorOf[B]): typeof(|∙m) {.inline, untyped.} = |∙m
    ## Get round bulk norm of multivector as size of round bulk components.

  func normWeightRound*[B: static Bases](m: MultivectorOf[B]): typeof(|∘m) {.inline, untyped.} = |∘m
    ## Get round weight norm of multivector as size of round weight components.

  func normBulkFlat*[B: static Bases](m: MultivectorOf[B]): typeof(|■m) {.inline, untyped.} = |■m
    ## Get flat bulk norm of multivector as size of flat bulk components.

  func normWeightFlat*[B: static Bases](m: MultivectorOf[B]): typeof(|□m) {.inline, untyped.} = |□m
```

## Edit `pga.nim`

```nim
  func normRadius*(m: Multivector): MultivectorScalars {.inline.} = |⊘m
```

```nim
  func normRadius*[B: static Bases](m: MultivectorOf[B]): typeof(|⊘m) {.inline, untyped.} = |⊘m
```

## Edit `pga.nim`

```nim
func attitude*(m: Multivector): Multivector {.inline.} = ⊖m
  ## Get attitude of multivector as intersection with horizon.

when IS_RIGID:
  func support*(m: Multivector): Multivector {.inline.} = ∩m
    ## Perform orthogonal projection of origin (i.e. eₙ) onto multivector.

  func supportAnti*(m: Multivector): Multivector {.inline.} = ∪m
    ## Perform orthogonal projection of horizon (i.e. e̅ₙ) onto multivector.

when IS_CONFORMAL:
  func carrier*(m: Multivector): Multivector {.inline.} = ⊟m
```

```nim
func attitude*[B: static Bases](m: MultivectorOf[B]): typeof(⊖m) {.inline, untyped.} = ⊖m
  ## Get attitude of multivector as intersection with horizon.

when IS_RIGID:
  func support*[B: static Bases](m: MultivectorOf[B]): typeof(∩m) {.inline, untyped.} = ∩m
    ## Perform orthogonal projection of origin (i.e. eₙ) onto multivector.

  func supportAnti*[B: static Bases](m: MultivectorOf[B]): typeof(∪m) {.inline, untyped.} = ∪m
    ## Perform orthogonal projection of horizon (i.e. e̅ₙ) onto multivector.

when IS_CONFORMAL:
  func carrier*[B: static Bases](m: MultivectorOf[B]): typeof(⊟m) {.inline, untyped.} = ⊟m
```

## Edit `pga.nim`

```nim
  func carrierCo*(m: Multivector): Multivector {.inline.} = ⊞m
```

```nim
  func carrierCo*[B: static Bases](m: MultivectorOf[B]): typeof(⊞m) {.inline, untyped.} = ⊞m
```

## Edit `pga.nim`

```nim
  func center*(m: Multivector): Multivector {.inline.} = ⊙m
    ## Get center of multivector as round point with same position and radius, i.e. 𝐦⊞ ∨ 𝐦.
    ##   Center of real object is real, center of imaginary object is imaginary.

  func container*(m: Multivector): Multivector {.inline.} = ⊡m
```

```nim
  func center*[B: static Bases](m: MultivectorOf[B]): typeof(⊙m) {.inline, untyped.} = ⊙m
    ## Get center of multivector as round point with same position and radius, i.e. 𝐦⊞ ∨ 𝐦.
    ##   Center of real object is real, center of imaginary object is imaginary.

  func container*[B: static Bases](m: MultivectorOf[B]): typeof(⊡m) {.inline, untyped.} = ⊡m
```

## Edit `pga.nim`

```nim
  func partner*(m: Multivector): Multivector {.inline.} = ⊛m
```

```nim
  func partner*[B: static Bases](m: MultivectorOf[B]): typeof(⊛m) {.inline, untyped.} = ⊛m
```

## Edit `pga.nim`

```nim
func complementLeft*(m: Multivector): Multivector {.inline.} = \m
  ## Get left complement of multivector.

func complementRight*(m: Multivector): Multivector {.inline.} = /m
  ## Get right complement of multivector.

func dualBulk*(m: Multivector): Multivector {.inline.} = ★m
  ## Get right dual of multivector's bulk components.

func dualWeight*(m: Multivector): Multivector {.inline.} = ☆m
  ## Get right dual of multivector's weight components.

func negate*(m: Multivector): Multivector {.inline.} = -m
  ## Negate multivector.

func reverse*(m: Multivector): Multivector {.inline.} = ~m
  ## Reverse multivector.
  ##   I.e. rearrange vector element factors so they wedge in reverse order.

func reverseAnti*(m: Multivector): Multivector {.inline.} = ~∘m
```

```nim
func complementLeft*[B: static Bases](m: MultivectorOf[B]): typeof(\m) {.inline, untyped.} = \m
  ## Get left complement of multivector.

func complementRight*[B: static Bases](m: MultivectorOf[B]): typeof(/m) {.inline, untyped.} = /m
  ## Get right complement of multivector.

func dualBulk*[B: static Bases](m: MultivectorOf[B]): typeof(★m) {.inline, untyped.} = ★m
  ## Get right dual of multivector's bulk components.

func dualWeight*[B: static Bases](m: MultivectorOf[B]): typeof(☆m) {.inline, untyped.} = ☆m
  ## Get right dual of multivector's weight components.

func negate*[B: static Bases](m: MultivectorOf[B]): typeof(-m) {.inline, untyped.} = -m
  ## Negate multivector.

func reverse*[B: static Bases](m: MultivectorOf[B]): typeof(~m) {.inline, untyped.} = ~m
  ## Reverse multivector.
  ##   I.e. rearrange vector element factors so they wedge in reverse order.

func reverseAnti*[B: static Bases](m: MultivectorOf[B]): typeof(~∘m) {.inline, untyped.} = ~∘m
```

## Edit `pga.nim`

```nim
func add*(m, n: Multivector): Multivector {.inline.} = m + n
  ## Add multivectors.

func add*(m: Multivector, s: Coefficient): Multivector {.inline.} = s + m
  ## Add multivector and scalar.

func add*(s: Coefficient, m: Multivector): Multivector {.inline.} = s + m
  ## Add scalar and multivector.

func dot*(m, n: Multivector): Multivector {.inline.} = m ∙ n
  ## Multiply multivectors through inner product between bulks.

func dotAnti*(m, n: Multivector): Multivector {.inline.} = m ∘ n
  ## Multiply multivectors through inner product between weights.

func subtract*(m, n: Multivector): Multivector {.inline.} = m - n
  ## Subtract multivectors.

func subtract*(m: Multivector, s: Coefficient): Multivector {.inline.} = m - s
  ## Subtract scalar from multivector.

func subtract*(s: Coefficient, m: Multivector): Multivector {.inline.} = s - m
  ## Subtract multivector from scalar.

func wedge*(m, n: Multivector): Multivector {.inline.} = m ∧ n
```

```nim
func add*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m + n) {.inline, untyped.} = m + n
  ## Add multivectors.

func add*[B: static Bases](
  m: MultivectorOf[B], s: Coefficient
): typeof(s + m) {.inline, untyped.} = s + m
  ## Add multivector and scalar.

func add*[B: static Bases](
  s: Coefficient, m: MultivectorOf[B]
): typeof(s + m) {.inline, untyped.} = s + m
  ## Add scalar and multivector.

func dot*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ∙ n) {.inline, untyped.} = m ∙ n
  ## Multiply multivectors through inner product between bulks.

func dotAnti*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ∘ n) {.inline, untyped.} = m ∘ n
  ## Multiply multivectors through inner product between weights.

func subtract*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m - n) {.inline, untyped.} = m - n
  ## Subtract multivectors.

func subtract*[B: static Bases](
  m: MultivectorOf[B], s: Coefficient
): typeof(m - s) {.inline, untyped.} = m - s
  ## Subtract scalar from multivector.

func subtract*[B: static Bases](
  s: Coefficient, m: MultivectorOf[B]
): typeof(s - m) {.inline, untyped.} = s - m
  ## Subtract multivector from scalar.

func wedge*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ∧ n) {.inline, untyped.} = m ∧ n
```

## Edit `pga.nim`

```nim
func wedge*(m: Multivector, s: Coefficient): Multivector {.inline.} = s ∧ m
  ## Multiply multivector and scalar via exterior product.
  ##   Equivalent to standard scalar product.

func wedge*(s: Coefficient, m: Multivector): Multivector {.inline.} = s ∧ m
  ## Multiply scalar and multivector via exterior product.
  ##   Equivalent to standard scalar product.

func wedgeAnti*(m: Multivector, n: Multivector): Multivector {.inline.} = m ∨ n
```

```nim
func wedge*[B: static Bases](
  m: MultivectorOf[B], s: Coefficient
): typeof(s ∧ m) {.inline, untyped.} = s ∧ m
  ## Multiply multivector and scalar via exterior product.
  ##   Equivalent to standard scalar product.

func wedge*[B: static Bases](
  s: Coefficient, m: MultivectorOf[B]
): typeof(s ∧ m) {.inline, untyped.} = s ∧ m
  ## Multiply scalar and multivector via exterior product.
  ##   Equivalent to standard scalar product.

func wedgeAnti*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ∨ n) {.inline, untyped.} = m ∨ n
```

## Edit `pga.nim`

```nim
func wedgeDot*(m, n: Multivector): Multivector {.inline.} = m ⟑ n
  ## Multiply multivectors through geometric product.
  ##   Incorporates wedge product, adding information.

func wedgeDotAnti*(m, n: Multivector): Multivector {.inline.} = m ⟇ n
```

```nim
func wedgeDot*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ⟑ n) {.inline, untyped.} = m ⟑ n
  ## Multiply multivectors through geometric product.
  ##   Incorporates wedge product, adding information.

func wedgeDotAnti*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ⟇ n) {.inline, untyped.} = m ⟇ n
```

## Edit `pga.nim`

```nim
func contractBulk*(m, n: Multivector): Multivector {.inline.} = m ∨★ n
  ## Multiply multivectors through right inner product bulk contraction, i.e. 𝐦 ∨ 𝐧★.

func contractWeight*(m, n: Multivector): Multivector {.inline.} = m ∨☆ n
  ## Multiply multivectors through right inner product weight contraction, i.e. 𝐦 ∨ 𝐧☆.

func expandBulk*(m, n: Multivector): Multivector {.inline.} = m ∧★ n
  ## Multiply multivectors through right inner product bulk expansion, i.e. 𝐦 ∧ 𝐧★.

func expandWeight*(m, n: Multivector): Multivector {.inline.} = m ∧☆ n
  ## Multiply multivectors through right inner product weight expansion, i.e. 𝐦 ∧ 𝐧☆.

func projectCentral*(m, n: Multivector): Multivector {.inline.} = n ∨ (m ∧★ n)
  ## Project multivector centrally onto another, i.e. 𝐧 ∨ (𝐦 ∧ 𝐧★).

func projectCentralAnti*(m, n: Multivector): Multivector {.inline.} = n ∧ (m ∨★ n)
  ## Project multivector anticentrally onto another, i.e. 𝐧 ∧ (𝐦 ∨ 𝐧★).

func projectOrthogonal*(m, n: Multivector): Multivector {.inline.} = n ∨ (m ∧☆ n)
```

```nim
func contractBulk*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ∨★ n) {.inline, untyped.} = m ∨★ n
  ## Multiply multivectors through right inner product bulk contraction, i.e. 𝐦 ∨ 𝐧★.

func contractWeight*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ∨☆ n) {.inline, untyped.} = m ∨☆ n
  ## Multiply multivectors through right inner product weight contraction, i.e. 𝐦 ∨ 𝐧☆.

func expandBulk*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ∧★ n) {.inline, untyped.} = m ∧★ n
  ## Multiply multivectors through right inner product bulk expansion, i.e. 𝐦 ∧ 𝐧★.

func expandWeight*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ∧☆ n) {.inline, untyped.} = m ∧☆ n
  ## Multiply multivectors through right inner product weight expansion, i.e. 𝐦 ∧ 𝐧☆.

func projectCentral*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(n ∨ (m ∧★ n)) {.inline, untyped.} = n ∨ (m ∧★ n)
  ## Project multivector centrally onto another, i.e. 𝐧 ∨ (𝐦 ∧ 𝐧★).

func projectCentralAnti*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(n ∧ (m ∨★ n)) {.inline, untyped.} = n ∧ (m ∨★ n)
  ## Project multivector anticentrally onto another, i.e. 𝐧 ∧ (𝐦 ∨ 𝐧★).

func projectOrthogonal*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(n ∨ (m ∧☆ n)) {.inline, untyped.} = n ∨ (m ∧☆ n)
```

## Edit `pga.nim`

```nim
func projectOrthogonalAnti*(m, n: Multivector): Multivector {.inline.} = n ∧ (m ∨☆ n)
```

```nim
func projectOrthogonalAnti*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(n ∧ (m ∨☆ n)) {.inline, untyped.} = n ∧ (m ∨☆ n)
```

## Add `pga/compounds.nim`

```nim
## Define operators that compound operators of Cayley tables.
##
## Each takes type of its own expression, e.g. that of 𝐦⊞ ∨ 𝐦, so it holds bases that tables reach.
##   Module is apart from `operators`, since Nimony types signatures of module before plugin there
##     has written operators that they name.

import std/[math, options]

import ./[algebra, constructions, multivectors, operators]



#[ Basis Elements ]#

template widened(element, operand, whole: Bases): Bases {.plugin: "deps/emitters".}
  ## Widen bases of element to `whole` where operand is whole, as parameter of type.
  ##   So whole operand gives whole result, and any other one exactly bases reached.
  ##   Each set is field of one constant. Call in `static` would build and run program over library.


when IS_RIGID:
  func elementOrigin[B: static Bases](
    m: MultivectorOf[B]
  ): MultivectorOf[widened(static(SETS_NAMED.origin), B, static(SETS_NAMED.all))]
    {.inline, untyped.} =
    ## Give 𝐞ₙ beside operand, which tells its type alone.
    result = default(typeof(result))
    result[Basis.origin] = 1.0


  func elementHorizon[B: static Bases](
    m: MultivectorOf[B]
  ): MultivectorOf[widened(static(SETS_NAMED.horizon), B, static(SETS_NAMED.all))]
    {.inline, untyped.} =
    ## Give 𝐞̄ₙ beside operand, which tells its type alone.
    result = default(typeof(result))
    result[Basis.horizon.basis] = (if Basis.horizon.is_negated: -1.0 else: 1.0)


when IS_CONFORMAL:
  func elementInfinity[B: static Bases](
    m: MultivectorOf[B]
  ): MultivectorOf[widened(static(SETS_NAMED.infinity), B, static(SETS_NAMED.all))]
    {.inline, untyped.} =
    ## Give 𝐞ₙ beside operand, which tells its type alone.
    result = default(typeof(result))
    result[Basis.infinity] = 1.0



#[ Supports ]#

when IS_RIGID:
  func `∩`*[B: static Bases](m: MultivectorOf[B]): typeof(m ∨ (elementOrigin(m) ∧ ☆m))
    {.inline, untyped.} =
    ## Get right support of multivector, i.e. 𝐦∩ = 𝐦 ∨ (𝐞ₙ ∧ 𝐦☆).
    m ∨ (elementOrigin(m) ∧ ☆m)


  func `∪`*[B: static Bases](m: MultivectorOf[B]): typeof(m ∧ (elementHorizon(m) ∨ ★m))
    {.inline, untyped.} =
    ## Get right antisupport of multivector, i.e. 𝐦∪ = 𝐦 ∧ (𝐞̄ₙ ∨ 𝐦★).
    m ∧ (elementHorizon(m) ∨ ★m)



#[ Conformal Compounds ]#

when IS_CONFORMAL:
  func `⊞`*[B: static Bases](m: MultivectorOf[B]): typeof(☆m ∧ elementInfinity(m))
    {.inline, untyped.} =
    ## Get cocarrier of multivector, i.e. 𝐦☆ ∧ 𝐞ₙ.
    ☆m ∧ elementInfinity(m)

  func `⊙`*[B: static Bases](m: MultivectorOf[B]): typeof(⊞m ∨ m) {.inline, untyped.} = ⊞m ∨ m
    ## Get center of multivector, i.e. 𝐦⊞ ∨ 𝐦.

  func `⊡`*[B: static Bases](m: MultivectorOf[B]): typeof(m ∧ ☆(⊟m)) {.inline, untyped.} =
    ## Get container of multivector, i.e. 𝐦 ∧ (𝐦⊟)☆.
    m ∧ ☆(⊟m)


  func `⊛`*[B: static Bases](m: MultivectorOf[B]): typeof(⊡(☆m) ∨ ⊟m) {.untyped.} =
    ## Get partner of multivector, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
    let exponent = int(m.toMultivector.grade.get) + 1
    {.assume: exponent >= 0.}  # Power takes natural exponent, and grade counts bases.
    let sign = Coefficient(-1^exponent)
    sign * ⊡(☆m) ∨ ⊟m
```

## Replace `pga/deps/emitters.nim` from `ac25042db8d6d7d0`

```nim
## Plugin backing `defineBasis`, `defineBasisElementConstructors`, and operators of multivectors.
##
## Each operator asks twice at each use, where types of its operands are known: for bases that its
##   result holds (`union`, `reached`, `widened`), and for lines that write them
##   (`combineOperands`, `computeTerms`).
##
## Spells each declaration as source, and parses it. So output reads as what one writes by hand.
##   `&` on tuple is form that Nimony has for text with values in it.
##   Cost: plugin carries parser of Nim, where one that builds trees needs none.

import std/[assertions, strutils]
import plugins, nimparser
import ../digits

proc toTree(code: string; info: LineInfo): NifBuilder =
  ## Parse source, positioned at call that asked for it.
  var tree = parseStmt(code, info)
  result = createTree()
  result.takeTree tree



#[ Bases ]#

proc names(dimensions: int): seq[string] =
  ## Spell every basis, in canonical order.
  result = @[]
  for bases in constructAlgebra(dimensions):
    for digits in bases: result.add toBasisName(digits)

proc emitBasis(n: NifCursor): NifBuilder =
  ## Emit enum of every basis.
  ##
  ## Input: `(stmts defineBasis <dimensions>)`.
  ##
  ## Output, as at 2D:
  ##
  ##   type Basis* = enum S, E1, E2, E12
  let names = names(int(intValue(firstChild(callArgs(n)))))
  result = toTree("type Basis* = enum " & names.join(", "), n.info)

proc emitBasisElementConstructors(n: NifCursor): NifBuilder =
  ## Emit two constructors of each basis element.
  ##
  ## Input: `(stmts defineBasisElementConstructors <dimensions>)`.
  ##
  ## Output, for each basis but scalar:
  ##
  ##   func e1*(f: Coefficient): Multivector = initElement(E1, f)
  ##     ## Initialize multivector as singular E1 basis element via UFCS shorthand.
  ##   func e1*(s: static[string]): Multivector = initElement(E1, s.toCoefficient)
  ##     ## Initialize multivector as singular E1 basis element via literal shorthand.
  var code = ""
  for name in names(int(intValue(firstChild(callArgs(n))))):
    if name == "S": continue
    let constructor = name.toLowerAscii
    code.add &(
      "func ", constructor, "*(f: Coefficient): Multivector = initElement(", name, ", f)\n",
      "  ## Initialize multivector as singular ", name, " basis element via UFCS shorthand.\n",
      "func ", constructor, "*(s: static[string]): Multivector = ",
      "initElement(", name, ", s.toCoefficient)\n",
      "  ## Initialize multivector as singular ", name, " basis element via literal shorthand.\n",
    )
  result = toTree(code, n.info)



#[ Sets of Bases ]#

proc rows(constant: NifCursor): NifCursor =
  ## Enter `(aconstr <type> <row>…)` or `(oconstr <type> <field>…)`, at its first row or field.
  result = firstChild(constant)
  skip result

proc literal(field: NifCursor): NifCursor = firstChild(rows(field))
  ## Enter `(kv <name> (suf <value> <type>))`, at its value.

proc literalType(field: NifCursor): NifCursor =
  ## Enter `(kv <name> (suf <value> <type>))`, at its type.
  result = literal(field)
  skip result

proc mask(bases: NifCursor): uint64 = uintValue(literal(rows(bases)))
  ## Read mask of `(oconstr Bases (kv mask <value>) (kv len <value>))`.

proc isIn(basis: int; mask: uint64): bool = ((mask shr basis) and 1'u64) == 1'u64
  ## Determine if mask holds basis.

proc countBelow(mask: uint64; basis: int): int =
  ## Count bases of mask before basis, i.e. position of basis in multivector of that type.
  result = 0
  for other in 0 ..< basis:
    if other.isIn(mask): inc result

proc emitBases(like: NifCursor; bases: uint64; info: LineInfo): NifBuilder =
  ## Emit `Bases` of mask, in symbols and literal types of other one.
  ##   So importer needs no name of library, and compiler compares both as spelled.
  let field_mask = rows(like)
  var field_len = field_mask
  skip field_len

  result = createTree()
  result.withTree OconstrX, info:
    result.addSubtree firstChild(like)
    result.withTree KvU, info:
      result.addSubtree firstChild(field_mask)
      result.withTree SufX, info:
        result.addUIntLit bases
        result.addSubtree literalType(field_mask)
    result.withTree KvU, info:
      result.addSubtree firstChild(field_len)
      result.withTree SufX, info:
        result.addIntLit countBelow(bases, 64)
        result.addSubtree literalType(field_len)



#[ Terms of Operators ]#

proc field(n: NifCursor; name: string): NifCursor =
  ## Read value of `(oconstr <type> (kv <name> <value>)…)`.
  result = rows(n)
  while symBasename(firstChild(result).symId) != name: skip result
  result = rows(result)

proc addTerms(text: var string; names: seq[string]; cell: NifCursor; factors: string) =
  ## Add each term of cell to text, as factors, sign and position of basis that it reaches.
  var term = rows(field(cell, "terms"))
  for i in 0 ..< int(intValue(firstChild(field(cell, "count")))):
    let sign = if field(term, "is_negated").exprKind == TrueX: "-" else: "+"
    text.add &(" ", factors, sign, names.find(symBasename(field(term, "basis").symId)))
    skip term

proc spellTerms(names: seq[string]; table: NifCursor): string =
  ## Spell constant table as count of bases, then each term, as `16 0*0+0 0*1+1 …`.
  ##   Term `1*2-5` takes product of elements 1 of 𝐦 and 2 of 𝐧 from basis 5. Map has one factor.
  ##   Each use of operator hands this to plugin, and table itself would be 30 times longer.
  result = $names.len
  var row = rows(table)
  for a in 0 ..< names.len:
    if row.exprKind == AconstrX:
      var cell = rows(row)
      for b in 0 ..< names.len:
        result.addTerms names, cell, &(a, "*", b)
        skip cell
    else: result.addTerms names, row, $a
    skip row

type Term = object  ## Define one term of operator, by position of each basis.
  left, right, target: int  ## Right factor of map is its left one.
  is_negated: bool

proc toNumber(digits: string): int =
  ## Read number that `spellTerms` wrote, so `parseInt` and its error are not needed.
  result = 0
  for digit in digits: result = 10 * result + ord(digit) - ord('0')

proc toTerms(text: string): (int, seq[Term]) =
  ## Read count of bases and terms of operator, as `spellTerms` writes them.
  let words = text.split(' ')
  var terms: seq[Term] = @[]
  for i in 1 ..< words.len:
    let
      word = words[i]
      at = if '-' in word: word.find('-') else: word.find('+')
      factors = word.substr(0, at - 1).split('*')
    terms.add Term(
      left: toNumber(factors[0]),
      right: toNumber(factors[factors.len-1]),
      target: toNumber(word.substr(at + 1)),
      is_negated: word[at] == '-',
    )
  (toNumber(words[0]), terms)

proc basesReached(text: string; left, right: uint64): uint64 =
  ## Gather bases that operator reaches from those of its operands.
  ##   Whole operands give whole result, as operator of library does.
  let
    (count, terms) = toTerms(text)
    whole = high(uint64) shr (64 - count)
  if left == whole and right == whole: return whole
  result = 0'u64
  for term in terms:
    if term.left.isIn(left) and term.right.isIn(right): result = result or (1'u64 shl term.target)



#[ Types of Results ]#

type Evaluation = object  ## Define set of bases that call gives, once each of its sets has value.
  is_known: bool
  bases: uint64
  like: NifCursor  ## Hold literal of one of its sets, whose symbols and types result takes.

proc evaluate(name: string; arguments: NifCursor): Evaluation

proc evaluate(bases: NifCursor): Evaluation =
  ## Evaluate set of bases: literal, call that gives one, or parameter of routine, not known yet.
  ##   Calls nest, as type of 𝐧 ∨ (𝐦 ∧ 𝐧★) names call for 𝐦 ∧ 𝐧★ inside call for whole.
  case bases.exprKind
  of OconstrX: result = Evaluation(is_known: true, bases: mask(bases), like: bases)
  of CallX:
    var arguments = firstChild(bases)
    let name = symBasename(arguments.symId)
    skip arguments
    result = evaluate(name, arguments)
  else: result = Evaluation(is_known: false, bases: 0'u64, like: bases)

proc evaluate(name: string; arguments: NifCursor): Evaluation =
  ## Evaluate call over sets, where that of `reached` takes terms of operator before them.
  var
    args = arguments
    terms = ""
    sets: seq[Evaluation] = @[]
  while args.hasMore:
    if args.kind == StrLit: terms = stringValue(args)
    else: sets.add evaluate(args)
    skip args

  result = sets[0]
  for evaluation in sets:
    if not evaluation.is_known: return evaluation
  case name
  of "union": result.bases = sets[0].bases or sets[1].bases
  of "reached": result.bases = basesReached(terms, sets[0].bases, sets[1].bases)
  of "widened":
    if sets[1].bases == sets[2].bases: result.bases = sets[2].bases
  else: raiseAssert("`emitters` gives no set by this name: `" & name & "`.")

proc emitSet(n: NifCursor): NifBuilder =
  ## Emit set of bases that result of operator holds, as parameter of its type.
  ##
  ## Input: `(stmts union <bases> <bases>)`, `(stmts reached <terms> <bases> <bases>)`, where map
  ##   takes its set twice, or `(stmts widened <element> <operand> <whole>)`.
  ##
  ## Output: `Bases` with its value, or request for call in instance, where routine is generic.
  var args = callArgs(n)
  let evaluation = evaluate(pluginName(n), args)
  if evaluation.is_known: return emitBases(evaluation.like, evaluation.bases, n.info)

  # Set is its own union, so generic routine of importer knows type of `m + m`.
  let left = args
  skip args
  if left.kind == Symbol and args.kind == Symbol and left.symId == args.symId:
    result = createTree()
    result.addSubtree left
  else: result = deferExpansion()



#[ Operators ]#

proc emitOperator(n: NifCursor): NifBuilder =
  ## Emit function of Cayley table over multivectors of any type.
  ##
  ## Input: `(stmts defineFunction <dimensions> <symbols> <docs> <table> <as_unary>)`, where table
  ##   is constant `(aconstr <type> <row>…)`, whose rows are cells of map, or rows of product.
  ##
  ## Output, as of `∧` at 2D:
  ##
  ##   func `∧`*[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]):
  ##       MultivectorOf[reached("4 0*0+0 0*1+1 …", A, B)] {.inline, noinit, untyped.} =
  ##     ## Multiply multivectors through exterior product, i.e. 𝐦 ∧ 𝐧.
  ##     computeTerms("4 0*0+0 0*1+1 …", A, m, B, n)
  var args = callArgs(n)
  let names = names(int(intValue(firstChild(args))))
  skip args
  let symbols = stringValue(args)
  skip args
  let docs = stringValue(args)
  skip args
  let
    terms = spellTerms(names, args)
    is_product = rows(args).exprKind == AconstrX
  skip args
  let
    has_two = is_product and args.exprKind == FalseX
    sets = if has_two: "A, B" else: "A"
    operands = if has_two: "m: MultivectorOf[A], n: MultivectorOf[B]" else: "m: MultivectorOf[A]"
    (right, factor) = if has_two: ("B", "n") else: ("A", "m")
  result = toTree(&(
    "func `", symbols, "`*[", sets, ": static Bases](", operands, "): MultivectorOf[reached(\"",
    terms, "\", A, ", right, ")] {.inline, noinit, untyped.} =\n",
    "  ## ", docs, "\n",
    "  computeTerms(\"", terms, "\", A, m, ", right, ", ", factor, ")\n",
  ), n.info)

proc spellElement(operand: NifCursor; position: int): string =
  ## Spell element of operand, where scalar `s` is element itself.
  ##   Names it by position, since index of basis runs at each call in WebAssembly.
  result = symBasename(operand.symId)
  if result != "s": result.add &(".stored[", position, "]")

proc emitComputation(n: NifCursor): NifBuilder =
  ## Emit lines that compute operator, one for each basis that it reaches.
  ##
  ## Input: `(stmts computeTerms <terms> <bases> <m> <bases> <n>)`.
  ##
  ## Output, as of `∧` over two vectors at 3D:
  ##
  ##   result.stored[0] = m.stored[1] * n.stored[2] + -(m.stored[2] * n.stored[1])
  ##   …
  var args = callArgs(n)
  let text = stringValue(args)
  skip args
  let left = mask(args)
  skip args
  let operand_left = args
  skip args
  let right = mask(args)
  skip args
  let operand_right = args

  let
    (count, terms) = toTerms(text)
    is_product = '*' in text
  var sums = newSeq[string](count)
  for term in terms:
    if not (term.left.isIn(left) and term.right.isIn(right)): continue
    var product = spellElement(operand_left, countBelow(left, term.left))
    if is_product:
      product.add &(" * ", spellElement(operand_right, countBelow(right, term.right)))
    if sums[term.target].len > 0: sums[term.target].add " + "
    sums[term.target].add(if term.is_negated: &("-(", product, ")") else: product)

  let reached = basesReached(text, left, right)
  var code = ""
  for basis, sum in sums:
    if not basis.isIn(reached): continue
    let value = if sum.len > 0: sum else: "0.0"
    code.add &("result.stored[", countBelow(reached, basis), "] = ", value, "\n")
  result = toTree(code, n.info)

proc emitCombination(n: NifCursor): NifBuilder =
  ## Emit lines that combine two operands, one for each basis of either.
  ##
  ## Input: `(stmts combineOperands <op> <bases> <m> <bases> <n>)`.
  ##
  ## Output, as of `-` over `{S, E1}` and `{E1, E2}`:
  ##
  ##   result.stored[0] = m.stored[0]
  ##   result.stored[1] = m.stored[1] - n.stored[0]
  ##   result.stored[2] = -n.stored[1]
  ##
  ## `-` negates basis that left operand lacks, so zero there gives −0, where 0 − 0 gives +0.
  ##   Both compare as equal.
  ## `*` scales: left operand is scalar `s`, over same bases as right one.
  var args = callArgs(n)
  let op = stringValue(args)
  skip args
  let left = mask(args)
  skip args
  let operand_left = args
  skip args
  let right = mask(args)
  skip args
  let operand_right = args

  let union = left or right
  var code = ""
  for basis in 0..63:
    if not basis.isIn(union): continue
    code.add &("result.stored[", countBelow(union, basis), "] = ")
    if basis.isIn(left):
      code.add spellElement(operand_left, countBelow(left, basis))
      if basis.isIn(right): code.add &(" ", op, " ")
    elif op == "-": code.add op
    if basis.isIn(right): code.add spellElement(operand_right, countBelow(right, basis))
    code.add "\n"
  result = toTree(code, n.info)



proc transform(n: NifCursor): NifBuilder =
  ## Emit what template asks for.
  case pluginName(n)
  of "defineBasis": result = emitBasis(n)
  of "defineBasisElementConstructors": result = emitBasisElementConstructors(n)
  of "union", "reached", "widened": result = emitSet(n)
  of "defineFunction": result = emitOperator(n)
  of "computeTerms": result = emitComputation(n)
  of "combineOperands": result = emitCombination(n)
  else: result = errorTree("`emitters` backs no template of this name", n)

saveTree transform(loadPluginInput())
```

## Edit `pga/multivectors.nim`

```nim
import ./algebra
```

```nim
import ./[algebra, constructions]
```

## Edit `pga/multivectors.nim`

```nim
  all*, scalars*, even*, odd*: Bases
```

```nim
  all*, scalars*, even*, odd*: Bases
  origin*, horizon*, infinity*: Bases  # One basis each. In RGA, `infinity` is 𝐞ₙ too.
```

## Edit `pga/multivectors.nim`

```nim
    odd: default(Bases),
```

```nim
    odd: default(Bases),
    origin: toBases(Basis.origin),
    horizon: toBases(Basis.horizon.basis),
    infinity: toBases(Basis.vectorLast),
```

## Edit `pga/multivectors.nim`

```nim
  else: m.elements[index[B](b)] = s
```

```nim
  else: m.elements[index[B](b)] = s


template stored*[B: static Bases](m: MultivectorOf[B]): untyped = m.elements
  ## Reach coefficients by position, as lines of plugin in `operators` do.
  ##   Umbrella hides it, so importer names basis, which contract of `index` checks.
```

## Edit `pga/multivectors.nim`

```nim
template combineOperands(
```

```nim
template combineOperands*(
```

## Edit `pga/operators.nim`

```nim
import std/[math, options]

import ./[algebra, cayleys, constructions, multivectors]
```

```nim
import std/math

import ./[algebra, cayleys, multivectors]
```

## Edit `pga/operators.nim`

```nim
# TODO: Can actually filter operands/product at cayley table step.
#   That way can filter by grade or basis.
#   Similar to merge/negate.
template defineFunction(
  dimensions: static[int]; symbols, docs: static[string]; cayley: typed; as_unary: static[bool]
) {.plugin: "deps/emitters".}
  ## Define function that computes evaluated Cayley table.
```

```nim
template reached(terms: static[string]; a, b: Bases): Bases {.plugin: "deps/emitters".}
  ## Gather bases that operator reaches from those of its operands, as parameter of type.
  ##   Map takes its set twice. Whole operands keep whole type, also where table reaches few bases.
  ##   Sets are no `static` parameters, since type of 𝐧 ∨ (𝐦 ∧ 𝐧★) names call inside call.


template computeTerms(
  terms: static[string]; a: static Bases; m: untyped; b: static Bases; n: untyped
) {.plugin: "deps/emitters".}
  ## Write `result` of caller, one line for each basis that operator reaches.


template defineFunction(
  dimensions: static[int]; symbols, docs: static[string]; cayley: typed; as_unary: static[bool]
) {.plugin: "deps/emitters".}
  ## Define function that computes evaluated Cayley table, over multivectors of any type.
```

## Edit `pga/operators.nim`

```nim
  ##   Table of two operands takes same operand twice with `as_unary`, e.g. for squared norms.
```

```nim
  ##   Table of two operands takes same operand twice with `as_unary`, e.g. for squared norms.
  ##   Each type, or pair of types, takes function of its own, which names exactly bases reached.
```

## Edit `pga/operators.nim`

```nim
func `∧`*(s: Coefficient, m: Multivector): Multivector {.inline, noinit.} =
  ## Multiply scalar and multivector via exterior product, i.e. 𝐬 ∧ 𝐦.
  for b in Basis:
    result[b] = s * m[b]


template `∧`*(m: Multivector, s: Coefficient): Multivector =
```

```nim
func `∧`*[B: static Bases](s: Coefficient, m: MultivectorOf[B]): MultivectorOf[B]
  {.alwaysInline, noinit, untyped.} =
  ## Multiply scalar and multivector via exterior product, i.e. 𝐬 ∧ 𝐦.
  combineOperands("*", B, s, B, m)


template `∧`*[B: static Bases](m: MultivectorOf[B], s: Coefficient): MultivectorOf[B] =
```

## Edit `pga/operators.nim`

```nim
template `*`*(s: Coefficient, m: Multivector): Multivector =
```

```nim
template `*`*[B: static Bases](s: Coefficient, m: MultivectorOf[B]): MultivectorOf[B] =
```

## Edit `pga/operators.nim`

```nim
template `*`*(m: Multivector, s: Coefficient): Multivector =
```

```nim
template `*`*[B: static Bases](m: MultivectorOf[B], s: Coefficient): MultivectorOf[B] =
```

## Edit `pga/operators.nim`

```nim
func `|∙`*(m: Multivector): MultivectorScalars {.inline.} =
  ## Get (round) bulk norm of multivector as size of (round) bulk components.
  ##   I.e. ‖𝐦‖∙ = √(𝐦∙𝐦).
  result = default(MultivectorScalars)
  result[Basis.scalar] = (`|∙²`m)[Basis.scalar].sqrt


func `|∘`*(m: Multivector): MultivectorScalars {.inline.} =
  ## Get (round) weight norm of multivector as size of (round) weight components.
  ##   I.e. ‖𝐦‖∘ = √(𝐦∘𝐦).
  result = default(MultivectorScalars)
  result[Basis.scalarAnti] = (`|∘²`m)[Basis.scalarAnti].sqrt


when IS_CONFORMAL:
  func `|■`*(m: Multivector): MultivectorScalars {.inline.} =
    ## Get flat bulk norm of multivector.
    result = default(MultivectorScalars)
    result[Basis.scalar] = (`|■²`m)[Basis.scalar].sqrt


  func `|□`*(m: Multivector): MultivectorScalars {.inline.} =
    ## Get flat weight norm of multivector.
    result = default(MultivectorScalars)
    result[Basis.scalarAnti] = (`|□²`m)[Basis.scalarAnti].sqrt


  func `|⊘`*(m: Multivector): MultivectorScalars {.inline.} =
    ## Get radius norm of multivector.
    ##   Taken from antidot to avoid square root of negative.
    result = default(MultivectorScalars)
    result[Basis.scalarAnti] = (`|⊘²`m)[Basis.scalarAnti].sqrt


func `|`*(m: Multivector): MultivectorScalars {.inline.} =
```

```nim
template coefficientOr[B: static Bases](m: MultivectorOf[B]; b: Basis): Coefficient =
  ## Read coefficient of basis, or zero where type of multivector lacks it.
  ##   Spells `b in B` by its operations, since only those fold.
  when (B.mask and (1'u64 shl ord(b))) != 0'u64: m[b] else: 0.0


func `|∙`*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline, untyped.} =
  ## Get (round) bulk norm of multivector as size of (round) bulk components.
  ##   I.e. ‖𝐦‖∙ = √(𝐦∙𝐦).
  result = default(MultivectorScalars)
  result[Basis.scalar] = (`|∙²`m).coefficientOr(Basis.scalar).sqrt


func `|∘`*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline, untyped.} =
  ## Get (round) weight norm of multivector as size of (round) weight components.
  ##   I.e. ‖𝐦‖∘ = √(𝐦∘𝐦).
  result = default(MultivectorScalars)
  result[Basis.scalarAnti] = (`|∘²`m).coefficientOr(Basis.scalarAnti).sqrt


when IS_CONFORMAL:
  func `|■`*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline, untyped.} =
    ## Get flat bulk norm of multivector.
    result = default(MultivectorScalars)
    result[Basis.scalar] = (`|■²`m).coefficientOr(Basis.scalar).sqrt


  func `|□`*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline, untyped.} =
    ## Get flat weight norm of multivector.
    result = default(MultivectorScalars)
    result[Basis.scalarAnti] = (`|□²`m).coefficientOr(Basis.scalarAnti).sqrt


  func `|⊘`*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline, untyped.} =
    ## Get radius norm of multivector.
    ##   Taken from antidot to avoid square root of negative.
    result = default(MultivectorScalars)
    result[Basis.scalarAnti] = (`|⊘²`m).coefficientOr(Basis.scalarAnti).sqrt


func `|`*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline, untyped.} =
```

## Edit `pga/operators.nim`

```nim
func `^∙`*(m: Multivector): Multivector {.inline, noinit.} =
  ## Normalize multivector so bulk norm has unit scalar magnitude (𝟏), i.e. 𝐦̂∙ = 𝐦 ÷ ‖𝐦‖∙.
  ##   Performs no-op where bulk norm is 0.
  let
    norm_bulk_m = (`|∙²`m)[Basis.scalar].sqrt
    reciprocal = if norm_bulk_m != 0.0: 1.0 / float(norm_bulk_m) else: 1.0  # As Nim 2 widens.
  for b in Basis:
    result[b] = Coefficient(float(m[b]) * reciprocal)


func `^∘`*(m: Multivector): Multivector {.inline, noinit.} =
```

```nim
func `^∙`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B] {.inline, noinit, untyped.} =
  ## Normalize multivector so bulk norm has unit scalar magnitude (𝟏), i.e. 𝐦̂∙ = 𝐦 ÷ ‖𝐦‖∙.
  ##   Performs no-op where bulk norm is 0.
  let
    norm_bulk_m = (`|∙²`m).coefficientOr(Basis.scalar).sqrt
    reciprocal = if norm_bulk_m != 0.0: 1.0 / float(norm_bulk_m) else: 1.0  # As Nim 2 widens.
  for i in 0..<B.len:  # By position, since walk over bases is slower in C.
    result.stored[i] = Coefficient(float(m.stored[i]) * reciprocal)


func `^∘`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B] {.inline, noinit, untyped.} =
```

## Edit `pga/operators.nim`

```nim
    norm_weight_m = (`|∘²`m)[Basis.scalarAnti].sqrt
    reciprocal = if norm_weight_m != 0.0: 1.0 / float(norm_weight_m) else: 1.0  # As Nim 2 widens.
  for b in Basis:
    result[b] = Coefficient(float(m[b]) * reciprocal)

template `^`*(m: Multivector): Multivector = ^∘m
  ## Normalize multivector so weight norm has unit antiscalar magnitude (𝟙).
  ##   I.e. 𝐦̂ = 𝐦 ÷ ‖𝐦‖∘.
  ##   Shorthand for weight normalization, i.e. unitization.



#[ Support ]#

when IS_RIGID:
  func `∩`*(m: Multivector): Multivector =
    ## Get right support of multivector, i.e. 𝐦∩ = 𝐦 ∨ (𝐞ₙ ∧ 𝐦☆).
    let 𝐞ₙ = initElement(Basis.origin)
    m ∨ (𝐞ₙ ∧ ☆m)


  func `∪`*(m: Multivector): Multivector =
    ## Get right antisupport of multivector, i.e. 𝐦∪ = 𝐦 ∧ (𝐞̄ₙ ∨ 𝐦★).
    let 𝐞̄ₙ = block:
      let h = Basis.horizon
      initElement(h.basis, Coefficient(if h.is_negated: -1.0 else: 1.0))
    m ∧ (𝐞̄ₙ ∨ ★m)


when IS_CONFORMAL:
  func `⊞`*(m: Multivector): Multivector =
    ## Get cocarrier of multivector, i.e. 𝐦☆ ∧ 𝐞ₙ.
    let 𝐞ₙ = initElement(Basis.infinity)
    ☆m ∧ 𝐞ₙ

  func `⊙`*(m: Multivector): Multivector = ⊞m ∨ m
    ## Get center of multivector, i.e. 𝐦⊞ ∨ 𝐦.

  func `⊡`*(m: Multivector): Multivector = m ∧ ☆(⊟m)
    ## Get container of multivector, i.e. 𝐦 ∧ (𝐦⊟)☆.


  func `⊛`*(m: Multivector): Multivector =
    ## Get partner of multivector, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
    let exponent = int(m.grade.get) + 1
    {.assume: exponent >= 0.}  # Power takes natural exponent, and grade counts bases.
    let sign = Coefficient(-1^exponent)
    sign * ⊡(☆m) ∨ ⊟m
```

```nim
    norm_weight_m = (`|∘²`m).coefficientOr(Basis.scalarAnti).sqrt
    reciprocal = if norm_weight_m != 0.0: 1.0 / float(norm_weight_m) else: 1.0  # As Nim 2 widens.
  for i in 0..<B.len:  # By position, since walk over bases is slower in C.
    result.stored[i] = Coefficient(float(m.stored[i]) * reciprocal)

template `^`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B] = ^∘m
  ## Normalize multivector so weight norm has unit antiscalar magnitude (𝟙).
  ##   I.e. 𝐦̂ = 𝐦 ÷ ‖𝐦‖∘.
  ##   Shorthand for weight normalization, i.e. unitization.
```

## Edit `tests/suites.nim`

```nim
  scalar*, scalar_anti*, vector_first*, vectors_first*, scattered*: Bases

const SETS = BasesSampled(  # One constant, since each one runs program of its own.
```

```nim
  empty*, scalar*, scalar_anti*, vector_first*, vectors_first*, scattered*: Bases

const SETS = BasesSampled(  # One constant, since each one runs program of its own.
  empty: default(Bases),
```

## Edit `tests/suites.nim`

```nim
    checkNegated(VECTORS)
```

```nim
    checkNegated(VECTORS)


template checkSame(typed, full: untyped) {.untyped.} =
  ## Check typed result equals full result exactly at each basis.
  ##   NaN matches NaN alone: conformal norms take root of negative square, typed and full alike.
  block:
    let (t, f) = (typed.toMultivector, full.toMultivector)
    for b in Basis: check t[b] == f[b] or (t[b].isNaN and f[b].isNaN)


template checkTyped(operator, reference, a: untyped; as_exact: bool) {.untyped.} =
  ## Check `operator` on samples over `a` equals `reference` on full samples, exactly at each basis.
  ##   Also check its type holds each basis that it reaches there, and with `as_exact` no other.
  block:
    var reached = default(Bases)
    for _ in 0..<SAMPLES:
      let
        m = sampleOf[static(a)]()
        full = reference(m.toMultivector).toMultivector
      checkSame(operator(m), full)
      for b in Basis:
        if full[b] != 0.0: reached.incl(b)
    let held = basesType(operator(sampleOf[static(a)]()))
    for b in reached: check b in held
    when as_exact: check held.len == reached.len


template checkTyped(operator, a, b: untyped) {.untyped.} =
  ## Check `operator` on samples over `a` and `b` equals it on full samples, exactly.
  ##   Also check its type holds each basis that it reaches there, and no other.
  block:
    var reached = default(Bases)
    for _ in 0..<SAMPLES:
      let
        m = sampleOf[static(a)]()
        n = sampleOf[static(b)]()
        full = operator(m.toMultivector, n.toMultivector)
      checkSame(operator(m, n), full)
      for basis in Basis:
        if full[basis] != 0.0: reached.incl(basis)
    check basesType(operator(sampleOf[static(a)](), sampleOf[static(b)]())).mask == reached.mask


# Spell each operator built from others over full multivectors, with basis elements of its own.
#   One generic function serves typed and full operands, so it gives no reference for itself.
when IS_RIGID:
  func chainSupport(m: Multivector): Multivector =
    ## Spell right support, i.e. 𝐦 ∨ (𝐞ₙ ∧ 𝐦☆).
    m ∨ (initElement(Basis.origin) ∧ ☆m)

  func chainSupportAnti(m: Multivector): Multivector =
    ## Spell right antisupport, i.e. 𝐦 ∧ (𝐞̄ₙ ∨ 𝐦★).
    m ∧ (/initElement(Basis.origin) ∨ ★m)


when IS_CONFORMAL:
  func chainCarrierCo(m: Multivector): Multivector = ☆m ∧ initElement(Basis.infinity)
    ## Spell cocarrier, i.e. 𝐦☆ ∧ 𝐞ₙ.

  func chainCenter(m: Multivector): Multivector = chainCarrierCo(m) ∨ m
    ## Spell center, i.e. 𝐦⊞ ∨ 𝐦.

  func chainContainer(m: Multivector): Multivector = m ∧ ☆(⊟m)
    ## Spell container, i.e. 𝐦 ∧ (𝐦⊟)☆.

  func chainPartnerVector(m: Multivector): Multivector = chainContainer(☆m) ∨ ⊟m
    ## Spell partner of vector, whose sign is (-1)², i.e. (𝐦☆)⊡ ∨ 𝐦⊟.

  func chainPartnerBivector(m: Multivector): Multivector = -chainPartnerVector(m)
    ## Spell partner of bivector, whose sign is (-1)³.


template checkTypedCompounds(a: untyped) {.untyped.} =
  ## Check each operator built from others on samples over `a` equals its chain, partner aside.
  ##   Its terms can cancel, so its type can hold basis that it never reaches.
  when IS_RIGID:
    checkTyped(`∩`, chainSupport, a, as_exact = false)
    checkTyped(`∪`, chainSupportAnti, a, as_exact = false)
  when IS_CONFORMAL:
    checkTyped(`⊞`, chainCarrierCo, a, as_exact = false)
    checkTyped(`⊙`, chainCenter, a, as_exact = false)
    checkTyped(`⊡`, chainContainer, a, as_exact = false)


template checkTypedMap(operator, a: untyped) {.untyped.} =
  ## Check map on samples over `a` equals it on full samples, and its type is exact.
  checkTyped(operator, operator, a, as_exact = true)


template checkTypedMaps(a: untyped) {.untyped.} =
  ## Check each map on samples over `a`.
  checkTypedMap(`∙`, a)
  checkTypedMap(`∘`, a)
  checkTypedMap(`/`, a)
  checkTypedMap(`\`, a)
  checkTypedMap(`~`, a)
  checkTypedMap(`~∘`, a)
  checkTypedMap(`★`, a)
  checkTypedMap(`☆`, a)
  checkTypedMap(`⊖`, a)
  checkTypedMap(`|∙²`, a)
  checkTypedMap(`|∘²`, a)
  when IS_CONFORMAL:
    checkTypedMap(`■`, a)
    checkTypedMap(`□`, a)
    checkTypedMap(`⊟`, a)
    checkTypedMap(`|■²`, a)
    checkTypedMap(`|□²`, a)
    checkTypedMap(`|⊘²`, a)


template checkTypedProducts(a, b: untyped) {.untyped.} =
  ## Check each product on samples over `a` and `b`.
  checkTyped(`∧`, a, b)
  checkTyped(`∨`, a, b)
  checkTyped(`∙`, a, b)
  checkTyped(`∘`, a, b)
  checkTyped(`⟑`, a, b)
  checkTyped(`⟇`, a, b)
  checkTyped(`∧★`, a, b)
  checkTyped(`∧☆`, a, b)
  checkTyped(`∨★`, a, b)
  checkTyped(`∨☆`, a, b)


template checkTypedScaling(a: untyped) {.untyped.} =
  ## Check scaling, norms and unitizing on samples over `a` equal those on full samples, exactly.
  ##   Also check scaling and unitizing keep type of sample.
  for _ in 0..<SAMPLES:
    let
      m = sampleOf[static(a)]()
      f = m.toMultivector
      s = Coefficient(gauss(0.0, 1.0))
    check typeof(s ∧ m) is typeof(m)
    check typeof(m ∧ s) is typeof(m)
    check typeof(s * m) is typeof(m)
    check typeof(m * s) is typeof(m)
    check typeof(^∙m) is typeof(m)
    check typeof(^∘m) is typeof(m)
    check typeof(^m) is typeof(m)
    checkSame(s ∧ m, s ∧ f)
    checkSame(m ∧ s, f ∧ s)
    checkSame(s * m, s * f)
    checkSame(m * s, f * s)
    checkSame(^∙m, ^∙f)
    checkSame(^∘m, ^∘f)
    checkSame(^m, ^f)
    checkSame(|∙m, |∙f)
    checkSame(|∘m, |∘f)
    checkSame(|m, |f)
    when IS_CONFORMAL:
      checkSame(|■m, |■f)
      checkSame(|□m, |□f)
      checkSame(|⊘m, |⊘f)



suite "Typed operators":
  test "Maps: equal full maps exactly, typed by bases their tables reach":
    checkTypedMaps(VECTORS)
    checkTypedMaps(BIVECTORS)
    checkTypedMaps(SETS_NAMED.even)
    checkTypedMaps(SETS_NAMED.odd)
    checkTypedMaps(SETS.scattered)
    checkTypedMaps(SETS.empty)


  test "Products: equal full products exactly, typed by bases their tables reach":
    checkTypedProducts(VECTORS, VECTORS)
    checkTypedProducts(VECTORS, BIVECTORS)
    checkTypedProducts(BIVECTORS, VECTORS)
    checkTypedProducts(SETS_NAMED.even, SETS_NAMED.even)
    checkTypedProducts(SETS_NAMED.even, SETS_NAMED.odd)
    checkTypedProducts(SETS.scattered, VECTORS)
    checkTypedProducts(SETS.scalar, SETS_NAMED.all)
    checkTypedProducts(VECTORS, SETS.empty)


  test "Products: take named type where table reaches one, empty type where it reaches none":
    let
      v = sampleOf[static(VECTORS)]()
      a = sampleOf[static(SETS.scalar_anti)]()
    check typeof(v ∧ v) is Multivector2
    check typeof(v ∙ v) is Multivector0
    check basesType(v ∧ a).len == 0
    check (v ∧ a).toMultivector =~ default(Multivector)
    check typeof((v ∧ a) + v) is Multivector1


  test "Whole operands give whole result, also where operator reaches few bases":
    let m = sampleOf[static(SETS_NAMED.all)]()
    check typeof(m ∙ m) is Multivector
    check typeof(∘m) is Multivector
    check typeof(`|∙²`m) is Multivector
    when IS_RIGID:
      check typeof(∩m) is Multivector
      check typeof(∪m) is Multivector
    when IS_CONFORMAL:
      check typeof(⊞m) is Multivector
      check typeof(⊙m) is Multivector
      check typeof(⊡m) is Multivector


  test "Operators built from others: equal their chains over full forms exactly":
    checkTypedCompounds(SETS_NAMED.all)
    checkTypedCompounds(VECTORS)
    checkTypedCompounds(BIVECTORS)
    checkTypedCompounds(SETS_NAMED.even)
    checkTypedCompounds(SETS_NAMED.odd)
    checkTypedCompounds(SETS.scattered)
    when IS_CONFORMAL:
      # Partner reads grade of its operand, so k-vectors alone.
      checkTyped(`⊛`, chainPartnerVector, VECTORS, as_exact = false)
      checkTyped(`⊛`, chainPartnerBivector, BIVECTORS, as_exact = false)


  test "Operators built from others: take type of grade that vector gives":
    let
      v = sampleOf[static(VECTORS)]()
      hyperplanes = SETS_NAMED.by_grade[Grade(DIMENSIONS - 1)]
    when IS_RIGID:
      check typeof(∩v) is Multivector1
      check basesType(∪v).mask == hyperplanes.mask
    when IS_CONFORMAL:
      check basesType(⊞v).mask == SETS_NAMED.by_grade[Grade(DIMENSIONS)].mask
      check typeof(⊙v) is Multivector1
      check basesType(⊡v).mask == hyperplanes.mask
      check typeof(⊛v) is Multivector1


  test "Scaling, norms and unitizing: equal full forms exactly, scaling keeps type":
    checkTypedScaling(VECTORS)
    checkTypedScaling(SETS_NAMED.even)
    checkTypedScaling(SETS.scattered)
```
