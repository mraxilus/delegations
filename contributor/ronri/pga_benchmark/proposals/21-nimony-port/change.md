# Port of the library to Nimony

This change ports the library to Nimony 6.0.0, the compiler that follows Nim 2. It starts from the
library at pin with the proposals of layer 0 in it: P05, P12, P14, P17, P18 and P22. Each public
name stays, apart from the private helpers that Nimony must export between modules. The umbrella
hides those again.

- **New modules.** `pga/bases.nim` holds the configuration and declares `Basis`, and
  `pga/digits.nim` holds the order of the bases. `pga/tables.nim` holds the types of the tables, and
  `pga/constructions.nim` holds the code that fills them.
- **One constant for all tables.** `pga/cayleys.nim` builds every table in one constant, and gives
  each one its name of the library.
- **One plugin.** `pga/deps/emitters.nim` keeps its name, and becomes the plugin behind the five
  templates that write code or give a type.
- **One file to delete.** Nothing reads `pga/emitters.nim` of the library any more. This form of a
  change holds no deletion, so a person deletes that file.
- **Tests.** The suites run on `tests/unittest.nim`, since Nimony has no such module.
- **Refused programs.** `tests/refused` holds five programs that must not build. Beside each one
  stands a file `.msgs` with the message that it must give, and `hastur` of Nimony compares the two.

The change builds under Nimony alone, with no patch of the compiler. `deviations.md` gives each
difference from the library, with its reason, and what the port does with each proposal of layer 0.

Each file `.msgs` holds one line, which is too wide for this text. Here each message stands in
parts, where an indented line continues the line above it after one space.

```text
tests/refused/basis_missing.nim(5, 1) Error: contract violated: card(set[Basis], Bases(bases:
    {E1, E4}).bases * {b}) == 1 [pass --verbose for the Final IR]
tests/refused/comparison_exact.nim(4, 16) Error: Use approximate comparison, `=~`, or compare
    elements directly. (got <MultivectorOf[]>)
tests/refused/grade_missing.nim(4, 15) Error: contract violated: 0 <= grade and grade <=
    DIMENSIONS [pass --verbose for the Final IR]
tests/refused/index_cell.nim(6, 9) Error: contract violated: 0 <= i and i < cell.count [pass
    --verbose for the Final IR]
tests/refused/index_integer.nim(4, 22) Error: Index a Cayley table by a `Basis`, as in
    `table[Basis.E1]`. (got <array[0..15, array[0..15, BasesSigned]]>)
```

## Replace `pga.nim` from `a8113e987e5bcb74`

```nim
## Expose Projective Geometric Algebra reference library supporting rigid and conformal metrics.
##
## Up to 6D PGAs supported; however, potential for up to 9D (untested).
##   Due to extremely slow performance on higher dimensions, limit is practical choice.
##     Limit also enfored by compiler depending on number of VM iterations allowed (Nim 2).
##   Library theoretically allows up to 9D PGAs, however, compile/run times are increasingly slow.
##     Restriction by implementation as bases are encoded as single decimal digits.
##       Higher dimensionality supportable by including alphanumeric bases (e.g. Eca41).
##         Skipping `e` and `s` due to their pre-existing usage as prefixes.
##
## All operators derived from (anti)metric and exterior product definitions.
## Cayley tables defined for each major operator where possible.
## Operators' tables are used to automatically construct their associated functions.
##   Enables both inspection/validation of cayleys and optmized runtime.
##
## Tests ordered to match as closely with equations in Lengyel's PGAI as possible.
##
## Heap usage avoided completely so user can fully control memory management.
##   NOTE: Partially true in current implementation, but should be at end state.
##
## Operator precedence remains pre-determined by Nim.
##   E.g. `∨` is additive, `∧` is multiplicative.
##   Means that `a ∨ b ∧ c` parses as `a ∨ (b ∧ c)`, instead of `(a ∨ b) ∧ c`.
##   Recommend to always parenthesize complex operations, or used named aliases.
##
## Source files ordered to be read as reference, with optimized compiled representation.
## This file serves as documentation for underlying operators provided in `operators.nim`.
##   Each operator is also documented in case symbols are non-obvious for those unfamiliar.
## Each operator has human readable aliases for external use.
##   Operators use symbols as base form to simplify equations at cost of typability.
##   E.g. `(∙𝐦 + ∘𝐦) ∨ (∙𝐧 + ∘𝐧)` equals `(bulk(𝐦) + weight(𝐦)).antiWedge(bulk(𝐧) + weight(𝐧))`.
##   All operators and aliases should have documentation.
##     Operators' documentation should specify what operator is and is called.
##     Alias' documentation should specify what operator means/represents/how it's used.
##
## Extraction operators († = conformal only):
##   |-----|-------------------|-------------|
##   |Oper.| Name              | Lengyel     |
##   |-----|-------------------|-------------|
##   | ∙   | bulk(Round)   (†) | 𝐦∙          |
##   | ∘   | weight(Round) (†) | 𝐦∘          |
##   | ■   | bulkFlat       †  | 𝐦■          |
##   | □   | weightFlat     †  | 𝐦□          |
##   | {}  | selectGrade       | ⟨𝐦⟩         |
##   | {}  | selectGradeAnti   | ⟨𝐦⟩         |
##   | []  | selectPart        | 𝐦ₑ          |
##   |-----|-------------------|-------------|
##
## Unary operators:
##   |-----|-------------------|-------------|
##   |Oper.| Name              | Lengyel     |
##   |-----|-------------------|-------------|
##   | \   | complementLeft    | 𝐦̲           |
##   | /   | complementRight   | 𝐦̅           |
##   | ★   | dualBulk          | 𝐦★          |
##   | ☆   | dualWeight        | 𝐦☆         |
##   | -   | negate            | -𝐦          |
##   | ~   | reverse           | 𝐦̃           |
##   | ~∘  | reverseAnti       | 𝐦̰           |
##   |-----|-------------------|-------------|
##
## Binary operators:
##   |-----|-------------------|-------------|
##   |Oper.| Name              | Lengyel     |
##   |-----|-------------------|-------------|
##   | +   | add               | 𝐦 + 𝐧       |
##   | ∙   | dot               | 𝐦 ∙ 𝐧       |
##   | ∘   | dotAnti           | 𝐦 ∘ 𝐧       |
##   | -   | subtract          | 𝐦 - 𝐧       |
##   | ∧   | wedge             | 𝐦 ∧ 𝐧       |
##   | ∨   | wedgeAnti         | 𝐦 ∨ 𝐧       |
##   | ⟑   | wedgeDot          | 𝐦 ⟑ 𝐧       |
##   | ⟇   | wedgeDotAnti      | 𝐦 ⟇ 𝐧       |
##   |-----|-------------------|-------------|
##
## Norm operators:
##   |-----|-------------------|-------------|
##   |Oper.| Name              | Lengyel     |
##   |-----|-------------------|-------------|
##   | |   | norm              | ‖𝐦‖         |
##   | |∙  | normBulk          | ‖𝐦‖∙        |
##   | |∘  | normWeight        | ‖𝐦‖∘        |
##   | |⊙ | normCenter      † | ‖𝐦‖⊙        |
##   | |⊘ | normRadius      † | ‖𝐦‖⊘        |
##   | ^   | unitize           | 𝐦̂           |
##   | ^∙  | normalizeBulk     | 𝐦 ÷ ‖𝐦‖∙    |
##   | ^∘  | normalizeWeight   | 𝐦 ÷ ‖𝐦‖∘    |
##   |-----|-------------------|-------------|
##
## Property operators:
##   |-----|-------------------|-------------|
##   |Oper.| Name              | Lengyel     |
##   |-----|-------------------|-------------|
##   | ⊖  | attitude          | att(𝐦)      |
##   | ⊟  | carrier         † | car(𝐦)      |
##   | ⊞  | cocarrier       † | ccr(𝐦)      |
##   | ⊙  | center          † | cen(𝐦)      |
##   | ⊡  | container       † | con(𝐦)      |
##   | ⊛  | partner         † | par(𝐦)      |
##   | ∩   | support           | sup(𝐦)      |
##   | ∪   | supportAnti       | asp(𝐦)      |
##   |-----|-------------------|-------------|
##
## Compound operators:
##   |-----|-----------------------|---------------|
##   |Oper.| Name                  | Lengyel       |
##   |-----|-----------------------|---------------|
##   | ∨★  | contractBulk          | 𝐦 ∨ 𝐧★        |
##   | ∨☆  | contractWeight        | 𝐦 ∨ 𝐧☆       |
##   | ∧★  | expandBulk            | 𝐦 ∧ 𝐧★        |
##   | ∧☆  | expandWeight          | 𝐦 ∧ 𝐧☆       |
##   | ∨∧★ | projectCentral        | 𝐧 ∨ (𝐦 ∧ 𝐧★)  |
##   | ∧∨★ | projectCentralAnti    | 𝐧 ∧ (𝐦 ∨ 𝐧★)  |
##   | ∨∧☆ | projectOrthogonal     | 𝐧 ∨ (𝐦 ∧ 𝐧☆) |
##   | ∧∨☆ | projectOrthogonalAnti | 𝐧 ∧ (𝐦 ∨ 𝐧☆) |
##   |-----|-----------------------|---------------|
##

import ./pga/[algebra, cayleys, multivectors, operators]
export algebra except BasisDigits, BasisFlags, countSetBits, toBasis, toDigits, toFlags, `and`,
  `not`, `xor`
export cayleys except CAYLEYS, CayleysAll
export multivectors except BasesNamed, SETS_NAMED, stored
export operators

# TODO: Make all alias functions based on generated mutlivector subtypes.
#   Aliased by present dimensions, i.e. Point, Line, Plane, Rotor, Flector, etc.
#     From Multivector1-(N-1), MultivectorEven, MutivectorOdd.



#[ Extraction Operators ]#

func selectElement*(m: Multivector, b: Basis): Coefficient {.inline.} = m[b]
  ## Select specific basis element from multivector.

func selectGrade*(m: Multivector, g: Grade): Multivector {.inline.} = m{g}
  ## Select grade-vector part from multivector.

func selectGradeAnti*(m: Multivector, g: GradeAnti): Multivector {.inline.} = m{g}
  ## Select antigrade-vector part from multivector.

when IS_RIGID:
  func bulk*(m: Multivector): Multivector {.inline.} = ∙m
    ## Extract bulk of multivector.
    ##   Bulk contains object's position.

  func weight*(m: Multivector): Multivector {.inline.} = ∘m
    ## Extract weight of multivector.
    ##   Weight contains object's attitude and orientation.
    ##   Where weight is 0, object is contained by (N-1)D object at infinity.

when IS_CONFORMAL:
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
    ## Extract round weight of multivector.
    ##   Weight contains object's attitude and orientation.



#[ Norm Operators ]#

func norm*(m: Multivector): MultivectorScalars {.inline.} = |m
  ## Get geometric norm of multivector as distance from origin.

func normalizeBulk*(m: Multivector): Multivector {.inline.} = ^∙m
  ## Normalize multivector so bulk norm has unit scalar magnitude (𝟏).

func normalizeWeight*(m: Multivector): Multivector {.inline.} = ^∘m
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. |𝐦|∘ = 𝟙.

func unitize*(m: Multivector): Multivector {.inline.} = ^m
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. 𝐦̂ = 𝐦 / ‖𝐦‖∘.
  ##   Shorthand for weight normalization, i.e. weight has magnitude of one.
  ##   Projects higher-dimensional representations of objects into Eucledian space.
  ##     By scaling weight of 𝐦 to unit magnitude.

when IS_RIGID:
  func normBulk*(m: Multivector): MultivectorScalars {.inline.} = |∙m
    ## Get bulk norm of multivector as size of bulk components.

  func normWeight*(m: Multivector): MultivectorScalars {.inline.} = |∘m
    ## Get weight norm of multivector as size of weight components.
    ##   Interpreted as collective magnitude of components that extend in direction of eₙ.

when IS_CONFORMAL:
  func normBulkRound*(m: Multivector): MultivectorScalars {.inline.} = |∙m
    ## Get round bulk norm of multivector as size of round bulk components.

  func normWeightRound*(m: Multivector): MultivectorScalars {.inline.} = |∘m
    ## Get round weight norm of multivector as size of round weight components.

  func normBulkFlat*(m: Multivector): MultivectorScalars {.inline.} = |■m
    ## Get flat bulk norm of multivector as size of flat bulk components.

  func normWeightFlat*(m: Multivector): MultivectorScalars {.inline.} = |□m
    ## Get flat weight norm of multivector as size of flat weight components.

  func normCenter*(m: Multivector): MultivectorScalars {.inline, error: "TODO:  |⊙m".}
    ## Get center norm of multivector.

  func normRadius*(m: Multivector): MultivectorScalars {.inline.} = |⊘m
    ## Get radius norm of multivector.



#[ Property Operators ]#

func attitude*(m: Multivector): Multivector {.inline.} = ⊖m
  ## Get attitude of multivector as intersection with horizon.

when IS_RIGID:
  func support*(m: Multivector): Multivector {.inline.} = ∩m
    ## Perform orthogonal projection of origin (i.e. eₙ) onto multivector.

  func supportAnti*(m: Multivector): Multivector {.inline.} = ∪m
    ## Perform orthogonal projection of horizon (i.e. e̅ₙ) onto multivector.

when IS_CONFORMAL:
  func carrier*(m: Multivector): Multivector {.inline.} = ⊟m
    ## Get carrier of multivector as lowest dimensional flat object containing it, i.e. 𝐦 ∧ eₙ.
    ##   Has effect of annihilating flat part of multivector as eₙ ∧ eₙ = 0.
    ##   Also adds eₙ to each round component, making it flat geometry.
    ##   Carrrier contains center of original multivector.

  func carrierCo*(m: Multivector): Multivector {.inline.} = ⊞m
    ## Get cocarrier of multivector as carrier of multivector's antidual, i.e. 𝐦☆ ∧ eₙ.
    ##   Antidual used over dual to make signs more favourable.
    ##   Cocarrrier contains center of original multivector.

  func center*(m: Multivector): Multivector {.inline.} = ⊙m
    ## Get center of multivector as round point with same position and radius, i.e. 𝐦⊞ ∨ 𝐦.
    ##   Center of real object is real, center of imaginary object is imaginary.

  func container*(m: Multivector): Multivector {.inline.} = ⊡m
    ## Get container of multivector as smallest sphere containing it, i.e. 𝐦 ∧ (𝐦⊟)☆.
    ##   Antidual used over dual to be consistent with expansions.
    ##   Container of real object is real, container of imaginary object is imaginary.

  func partner*(m: Multivector): Multivector {.inline.} = ⊛m
    ## Get partner of multivector as same object with squared radius of opposite sign.
    ##   I.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.



#[ Unary Operators ]#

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
  ## Reverse complement of multivector.
  ##   I.e. rearrange antivector element factors so they antiwedge in reverse order.



#[ Binary Operators ]#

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
  ## Multiply multivectors by combining jointly present dimensions.
  ##   I.e. multiply through exterior product.
  ##   Also called join operation, analogous to union.

func wedge*(m: Multivector, s: Coefficient): Multivector {.inline.} = s ∧ m
  ## Multiply multivector and scalar via exterior product.
  ##   Equivalent to standard scalar product.

func wedge*(s: Coefficient, m: Multivector): Multivector {.inline.} = s ∧ m
  ## Multiply scalar and multivector via exterior product.
  ##   Equivalent to standard scalar product.

func wedgeAnti*(m: Multivector, n: Multivector): Multivector {.inline.} = m ∨ n
  ## Multiply multivectors by combining jointly abscent dimensions.
  ##   I.e. multiply through exterior antiproduct.
  ##   Also called meet operation, analogous to intersection.

func wedgeDot*(m, n: Multivector): Multivector {.inline.} = m ⟑ n
  ## Multiply multivectors through geometric product.
  ##   Incorporates wedge product, adding information.

func wedgeDotAnti*(m, n: Multivector): Multivector {.inline.} = m ⟇ n
  ## Multiply multivectors through geometric antiproduct.
  ##   Incorporates antiwedge proudct, adding information.



#[ Compound Operators ]#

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
  ## Project multivector orthogonally onto another, i.e. 𝐧 ∨ (𝐦 ∧ 𝐧☆).
  ##   Moves lower-dimensional object onto higher one.
  ##   𝐦 ∧ 𝐧☆ first constructs object 𝐩, perpendicular to 𝐧, that contains 𝐦.
  ##     𝐧 ∨ 𝐩 then produces object at intersection of 𝐩 and 𝐧, being perpendicular to 𝐧.

func projectOrthogonalAnti*(m, n: Multivector): Multivector {.inline.} = n ∧ (m ∨☆ n)
  ## Project multivector antiorthogonally onto another, i.e. 𝐧 ∧ (𝐦 ∨ 𝐧☆).
  ##   Moves higher-dimensional object onto lower one.
```

## Replace `pga/algebra.nim` from `19b94149a2c1b077`

```nim
## Construct specific PGA's `Basis` enum and related types/procedures.
##
## Example resulting interpretation of 4D RGA (3D Euclidean):
##
##   |---------|-------------------|-----|------------------------|-----|
##   | Basis   | Base Space        |Coef.| Anti Space             |Coef.|
##   |---------|-------------------|-----|------------------------|-----|
##   | S       | 𝟏 (scalar)        | s   | 𝟙 (anti-scalar)        | t   |
##   | E1      | point position  x | pˣ  | anti-plane normal    x | gˣ  |
##   | E2      | point position  y | pʸ  | anti-plane normal    y | gʸ  |
##   | E3      | point position  z | pᶻ  | anti-plane normal    z | gᶻ  |
##   | E4      | point weight      | pʷ  | anti-plane position    | gʷ  |
##   | E41     | line  direction x | lᵛˣ | anti-line  moment    x | lᵐˣ |
##   | E42     | line  direction y | lᵛʸ | anti-line  moment    y | lᵐʸ |
##   | E43     | line  direction z | lᵛᶻ | anti-line  moment    z | lᵐᶻ |
##   | E23     | line  moment    x | lᵐˣ | anti-line  direction x | lᵛˣ |
##   | E31     | line  moment    y | lᵐʸ | anti-line  direction y | lᵛʸ |
##   | E12     | line  moment    z | lᵐᶻ | anti-line  direction z | lᵛᶻ |
##   | E423    | plane normal    x | gˣ  | anti-point position  x | pˣ  |
##   | E431    | plane normal    y | gʸ  | anti-point position  y | pʸ  |
##   | E412    | plane normal    z | gᶻ  | anti-point position  z | pᶻ  |
##   | E321    | plane position    | gʷ  | anti-point weight      | pʷ  |
##   | E1234   | 𝟙 (anti-scalar)   | t   | 𝟏 (scalar)             | s   |
##   |---------|-------------------|-----|------------------------|-----|
##
##
## Example resulting interpretation of 5D CGA (3D Euclidean), antispace derived as above:
##
##   |--------|----------------------------|-----|--------------------|-------------------|---|
##   | Basis  | Base Space                 |Coef.| Round Part         |  Flat Part        |...|
##   |--------|----------------------------|-----|--------------------|-------------------|---|
##   | S      | 𝟏 (scalar)                 | s   | 𝟏 (scalar)         | s = 0             |...|
##   | E1     | point  carrier position  x | aˣ  | point  position x  | aˣ = 0            |...|
##   | E2     | point  carrier position  y | aʸ  | point  position y  | aʸ = 0            |...|
##   | E3     | point  carrier position  z | aᶻ  | point  position z  | aᶻ = 0            |...|
##   | E4     | point  carrier weight      | aʷ  | point  weight      | aʷ = 0            |...|
##   | E5     | point  flat    bulk        | aᵘ  | aᵘ = 0             | infinity          |...|
##   | E41    | dipole carrier direction x | dᵛˣ | line   direction x | dᵛˣ = 0           |...|
##   | E42    | dipole carrier direction y | dᵛʸ | line   direction y | dᵛʸ = 0           |...|
##   | E43    | dipole carrier direction z | dᵛᶻ | line   direction z | dᵛᶻ = 0           |...|
##   | E23    | dipole carrier moment    x | dᵐˣ | line   moment    x | dᵐˣ = 0           |...|
##   | E31    | dipole carrier moment    y | dᵐʸ | line   moment    y | dᵐʸ = 0           |...|
##   | E12    | dipole carrier moment    z | dᵐᶻ | line   moment    z | dᵐᶻ = 0           |...|
##   | E15    | dipole flat    position  x | dᵖˣ | dᵖˣ = 0            | point position  x |...|
##   | E25    | dipole flat    position  y | dᵖʸ | dᵖʸ = 0            | point position  y |...|
##   | E35    | dipole flat    position  z | dᵖᶻ | dᵖᶻ = 0            | point position  z |...|
##   | E45    | dipole flat    weight      | dᵖʷ | dᵖʷ = 0            | point weight      |...|
##   | E423   | circle carrier normal    x | cᵍˣ | plane  normal    x | cᵍˣ = 0           |...|
##   | E431   | circle carrier normal    y | cᵍʸ | plane  normal    y | cᵍʸ = 0           |...|
##   | E412   | circle carrier normal    z | cᵍᶻ | plane  normal    z | cᵍᶻ = 0           |...|
##   | E321   | circle carrier position  w | cᵍʷ | plane  position    | cᵍʷ = 0           |...|
##   | E415   | circle flat    direction x | cᵛˣ | cᵛˣ = 0            | line  direction x |...|
##   | E425   | circle flat    direction y | cᵛʸ | cᵛʸ = 0            | line  direction y |...|
##   | E435   | circle flat    direction z | cᵛᶻ | cᵛᶻ = 0            | line  direction z |...|
##   | E235   | circle flat    moment    x | cᵐˣ | cᵐˣ = 0            | line  moment    x |...|
##   | E315   | circle flat    moment    y | cᵐʸ | cᵐʸ = 0            | line  moment    y |...|
##   | E125   | circle flat    moment    z | cᵐᶻ | cᵐᶻ = 0            | line  moment    z |...|
##   | E1234  | sphere carrier weight      | sᵘ  | space              | sᵘ = 0            |...|
##   | E4235  | sphere flat    normal    x | sˣ  | sˣ = 0             | plane normal    x |...|
##   | E4315  | sphere flat    normal    y | sʸ  | sʸ = 0             | plane normal    y |...|
##   | E4125  | sphere flat    normal    z | sᶻ  | sᶻ = 0             | plane normal    z |...|
##   | E3215  | sphere flat    position    | sʷ  | sʷ = 0             | plane position    |...|
##   | E12345 | 𝟙 (anti-scalar)            | t   | t = 0              | 𝟙 (anti-scalar)   |...|
##   |--------|----------------------------|-----|--------------------|-------------------|---|
##

import std/[assertions, bitops]

import ./[bases, digits]
export bases
export digits except Algebra, constructAlgebra, toBasisName



#[ Type Definitions ]#

type
  BasisFlags* = distinct uint  ## Define binary representation of 1-vectors present in basis.
  Grade* = distinct int  ## Define grade selector for multivectors.
  GradeAnti* = distinct int  ## Define antigrade selector for multivectors.


# Borrow necessary functions for using distinct types (i.e. for added type safety).
func `and`*(a, b: BasisFlags): BasisFlags {.borrow.}
func `not`*(a: BasisFlags): BasisFlags {.borrow.}
func `xor`*(a, b: BasisFlags): BasisFlags {.borrow.}
func countSetBits*(b: BasisFlags): int {.borrow.}


template borrowOperationsGrade(T: untyped) {.dirty, untyped.} =
  ## Borrow functions for performing basic operations on grades.
  ##   `untyped` has compiler check body at each call, where `T` is known.
  ##   `dirty` keeps names of functions, so importer can call them.
  func `-`*(g, h: T): T {.borrow.}
  func `*`*(g, h: T): T {.borrow.}
  func `+`*(g, h: T): T {.borrow.}
  func `<`*(g, h: T): bool {.borrow.}
  func `<=`*(g, h: T): bool {.borrow.}
  func `==`*(g, h: T): bool {.borrow.}
borrowOperationsGrade(Grade)
borrowOperationsGrade(GradeAnti)



#[ Basis Iteration ]#

iterator items*(t: typedesc[Basis]): Basis =
  ## Iterate over every basis, in canonical order.
  ##   Own loop, since one of Nimony takes its first step apart. So gcc writes result that is
  ##     shifted by one coefficient, and stalls as it reads that back.
  for i in 0..<(1 shl DIMENSIONS): yield Basis(i)



#[ Basis Conversion ]#

func toDigits*(b: Basis): BasisDigits =
  ## Convert basis to ordered digit representation.
  BasisDigits(($b).substr(1))


func toFlags*(b: BasisDigits): BasisFlags =
  ## Convert digits to binary flag representation of present 1-vectors.
  var flags = 0'u
  for d in b: flags = flags or (1'u shl (ord(d) - ord('1')))
  BasisFlags(flags)


func toFlags*(b: Basis): BasisFlags = b.toDigits.toFlags
  ## Convert basis to binary flag representation of present 1-vectors.


func toBasis*(b: BasisFlags): Basis =
  ## Convert binary flag representation of basis to associated basis.
  for basis in Basis:
    if uint(basis.toFlags) == uint(b): return basis
  raiseAssert(&("Found invalid basis flags: `", uint(b), "`."))


func toBasis*(b: BasisDigits): Basis = b.toFlags.toBasis
  ## Convert digit representation of basis to associated basis.



#[ Grade Aliasing ]#

template low*[G: Grade | GradeAnti](t: typedesc[G]): G = G(0)
  ## Alias (anti)scalar's (anti)grade index.

template high*[G: Grade | GradeAnti](t: typedesc[G]): G = G(DIMENSIONS)
  ## Alias (anti)antiscalar's (anti)grade index (where antiantiscalar is scalar).



#[ Basis Aliasing ]#

when IS_CONFORMAL:
  template infinity*(t: typedesc[Basis]): Basis = t.vectorLast
    ## Alias basis representing point at infinity (i.e. eₙ).


template origin*(t: typedesc[Basis]): Basis =
  ## Alias basis representing origin (i.e. eₙ in RGA; 𝐞ₙ₋₁ in CGA).
  when IS_RIGID: t.vectorLast else: t.vectorLast.pred


template scalar*[I: Basis | Grade | GradeAnti](t: typedesc[I]): I {.untyped.} =
  ## Alias scalar's basis and (anti)grade indices.
  when I is GradeAnti: I.high else: I.low


template scalarAnti*[I: Basis | Grade | GradeAnti](t: typedesc[I]): I {.untyped.} =
  ## Alias antiscalar's basis and (anti)grade indices.
  when I is GradeAnti: I.low else: I.high


template vector*[G: Grade | GradeAnti](t: typedesc[G]): G =
  ## Alias grade of (anti)vectors.
  when G is GradeAnti: G(DIMENSIONS - 1) else: G(1)


template vectorAnti*[G: Grade | GradeAnti](t: typedesc[G]): G =
  ## Alias antigrade of (anti)vectors.
  when G is GradeAnti: G(1) else: G(DIMENSIONS - 1)

template vectorLast*(t: typedesc[Basis]): Basis = Basis(DIMENSIONS)
  ## Alias basis representing last vector, i.e. last grade 1 multivector element, eₙ.



#[ Basis Grading ]#

let LUT_GRADE_BY_BASIS = block:
  ## Count vector factors of each basis.
  ##   Computed at start, since constant would run program of its own in each module above.
  var lut = default(array[Basis, Grade])
  for b in Basis: lut[b] = Grade(b.toFlags.countSetBits)
  lut


func grade*(b: Basis): Grade {.inline, noinit.} = LUT_GRADE_BY_BASIS[b]
  ## Count number of vector basis elements present in factorization of basis.
  ##   I.e. number of full dimensions occupied by given basis.


func gradeAnti*(b: Basis): GradeAnti {.inline, noinit.} =
  ## Count number of vector basis elements absent in factorization of basis.
  ##   I.e. number of empty dimensions unoccupied by basis.
  GradeAnti(Grade.high - b.grade)

func toAnti*(grade: Grade): GradeAnti {.inline, noinit.} = GradeAnti(Grade.high - grade)
  ## Convert grade to equivalent antigrade form.

func toBase*(grade: GradeAnti): Grade {.inline, noinit.} = Grade(GradeAnti.high - grade)
  ## Convert antigrade to equivalent grade form.
```

## Add `pga/bases.nim`

```nim
## Configure library and generate `Basis` enum of selected PGA.
##
## Separate from `algebra.nim` since Nimony checks signatures of module before it expands plugins.
##   So module that generates type never names it in its own signatures.

import std/[assertions, math]



#[ Library Configuration ]#

const  #  Allow importer to configure PGA variant and options. (e.g. `--define:pga.dimensions=3`).
  DIMENSIONS* {.intdefine: "pga.dimensions".} = 4  ## TODO: Document.
  IS_CONFORMAL* {.booldefine: "pga.is_conformal".} = false  ## TODO: Document.
  IS_RIGID* = not IS_CONFORMAL  ## TODO: Document.

const  #  Allow importer to configure float precision/tolerance for coefficient comparison.
  FLOAT_WIDTH* {.intdefine: "pga.float_width".} = 64  ## TODO: Document.
when FLOAT_WIDTH == 32:
  const FLOAT_TOLERANCE* {.intdefine: "pga.float_tolerance".} = 4  ## TODO: Document.
    # Avoid small-value comparison failures.
else:
  const FLOAT_TOLERANCE* {.intdefine: "pga.float_tolerance".} = 9  ## TODO: Document.

# Validate configuration options are within library scope.
when DIMENSIONS < 2 or DIMENSIONS > 6:  # Range test would run program of its own.
  {.error: "Dimensionality should be in the range 2..6; got `" & $DIMENSIONS & "`.".}
when IS_CONFORMAL and DIMENSIONS < 3:
  {.error: "Conformal Geometric Algebras must have dimensionality of 3 or more " &
    "(2 Conformal + 1 Euclidean); got `" & $DIMENSIONS & "`.".}
when FLOAT_WIDTH != 32 and FLOAT_WIDTH != 64:
  {.error: "Float width should be either 32 or 64; got `" & $FLOAT_WIDTH & "`.".}

type Coefficient* = (when FLOAT_WIDTH == 32: float32 else: float64)
  ## Define coefficient size based on configured precision.

let TOLERANCE_ABS* = Coefficient(pow(10.0, -float(FLOAT_TOLERANCE)))
  ## Set absolute tolerance for small coefficient comparisons.
  ##   Computed at start, since constant would run program of its own in each module above.



#[ Basis Generation ]#

template defineBasis(dimensions: static[int]) {.plugin: "deps/emitters".}
  ## Define bases for `dimensions`-dimensional PGA.

defineBasis(static(DIMENSIONS))
```

## Replace `pga/cayleys.nim` from `d0e6c285c7433a7a`

```nim
## Define Cayley tables for any PGA.
##
## Cayleys exposed to importer so they can inspect algebra's definition.
##
## One constant holds all tables, since Nimony builds and runs one program for each constant.
##   Each table keeps name of its own through template that reads its field.

import ./[algebra, constructions, tables]
export tables except Order, TERMS_CELL



#[ Type Definitions ]#

type CayleysAll* = object
  ## Define all Cayley tables of algebra, where each depends on tables before it alone.
  complement*: Chiral[Cayley1D]
  parts*: Partial[Formal[Cayley1D]]
  reverse*: Spatial[Cayley1D]
  metric*: Cayley1D
  exomorphism_metric*: Spatial[Cayley1D]
  wedge*: Spatial[Cayley2D]
  dual*: Spatial[Chiral[Cayley1D]]
  wedges_trans*: Spatial[array[Order, Cayley2D]]
  interior*: Spatial[Partial[Chiral[Cayley2D]]]
  dot*: Spatial[Cayley2D]
  wedge_dot*: Spatial[Cayley2D]
  norm_squared*: Partial[Formal[Cayley2D]]
  attitude*: Cayley1D
  norm_squared_radius*: Cayley2D  # Conformal only.
  carrier*: Cayley1D  # Conformal only.



#[ Cayley Definitions ]#

const CAYLEYS* = block:
  ## Define all Cayley tables, starting from metric and exterior product.
  let
    complement = Chiral[Cayley1D](
      left: constructComplement(Chirality.Left),
      right: constructComplement(Chirality.Right),
    )
    parts = Partial[Formal[Cayley1D]](
      bulk: constructParts(Partiality.Bulk),
      weight: constructParts(Partiality.Weight),
    )
    metric = constructMetric()
    exomorphism_metric = constructSpatial(constructExomorphismMetric(metric), complement)
    wedge = constructSpatial(constructProductExterior(complement, Spatiality.Base), complement)
    dual = constructDuals(exomorphism_metric, complement)
    wedges_trans = Spatial[array[Order, Cayley2D]](
      base: constructProductsTransitional(
        complement.left, dual.base.right, wedge, Chirality.Right, Spatiality.Base
      ),
      anti: constructProductsTransitional(
        complement.left, dual.anti.right, wedge, Chirality.Right, Spatiality.Anti
      ),
    )
    # TODO: Filter grade of bulk contraction instead of using transwedge.
    dot = constructSpatial(
      constructProductInterior(wedges_trans.base, Spatiality.Base, as_inner = true), complement
    )
  CayleysAll(
    complement: complement,
    parts: parts,
    metric: metric,
    exomorphism_metric: exomorphism_metric,
    wedge: wedge,
    dual: dual,
    wedges_trans: wedges_trans,
    dot: dot,
    reverse: Spatial[Cayley1D](
      base: constructReverse(Spatiality.Base),
      anti: constructReverse(Spatiality.Anti),
    ),
    # TODO: Derive from base operators.
    interior: Spatial[Partial[Chiral[Cayley2D]]](
      base: constructProductsInterior(dual, wedge, Spatiality.Base),
      anti: constructProductsInterior(dual, wedge, Spatiality.Anti),
    ),
    wedge_dot: Spatial[Cayley2D](
      base: constructProductGeometric(wedges_trans.base),
      anti: constructProductGeometric(wedges_trans.anti),
    ),
    norm_squared: Partial[Formal[Cayley2D]](
      bulk: constructNormsSquared(parts, Partiality.Bulk),
      weight: constructNormsSquared(parts, Partiality.Weight),
    ),
    norm_squared_radius: constructNormSquaredRadius(dot.anti),
    attitude: constructAttitude(wedge.anti),
    carrier: constructCarrier(wedge.base),
  )



#[ Cayley Names ]#

template CAYLEYS_COMPLEMENT*: Chiral[Cayley1D] = CAYLEYS.complement  ## TODO: Document.
template CAYLEYS_PARTS*: Partial[Formal[Cayley1D]] = CAYLEYS.parts  ## TODO: Document.
template CAYLEYS_REVERSE*: Spatial[Cayley1D] = CAYLEYS.reverse  ## TODO: Document.
template CAYLEY_METRIC*: Cayley1D = CAYLEYS.metric  ## TODO: Document.
template CAYLEYS_EXOMORPHISM_METRIC*: Spatial[Cayley1D] = CAYLEYS.exomorphism_metric
  ## TODO: Document.
template CAYLEYS_WEDGE*: Spatial[Cayley2D] = CAYLEYS.wedge  ## TODO: Document.
template CAYLEYS_DUAL*: Spatial[Chiral[Cayley1D]] = CAYLEYS.dual  ## TODO: Document.
template CAYLEYS_WEDGES_TRANS*: Spatial[array[Order, Cayley2D]] = CAYLEYS.wedges_trans
  ## TODO: Document.
template CAYLEYS_INTERIOR*: Spatial[Partial[Chiral[Cayley2D]]] = CAYLEYS.interior
  ## TODO: Document.
template CAYLEYS_DOT*: Spatial[Cayley2D] = CAYLEYS.dot  ## TODO: Document.
template CAYLEYS_WEDGE_DOT*: Spatial[Cayley2D] = CAYLEYS.wedge_dot  ## TODO: Document.
template CAYLEYS_NORM_SQUARED*: Partial[Formal[Cayley2D]] = CAYLEYS.norm_squared
  ## TODO: Document.
template CAYLEY_ATTITUDE*: Cayley1D = CAYLEYS.attitude  ## TODO: Document.
when IS_CONFORMAL:
  template CAYLEYS_NORM_SQUARED_RADIUS*: Cayley2D = CAYLEYS.norm_squared_radius
    ## TODO: Document.
  template CAYLEY_CARRIER*: Cayley1D = CAYLEYS.carrier  ## TODO: Document.
```

## Add `pga/constructions.nim`

```nim
## Construct Cayley tables of any PGA from its metric and exterior product.
##
## Ordinary code that runs at compile time, as constant of `cayleys.nim` calls it.
##   Separate from it, since constant of Nimony cannot reach iterators of its own module.
## Umbrella does not export it, so importer sees tables and not their construction.

import std/[assertions, bitops]

import ./[algebra, tables]



#[ Type Definitions ]#

type  #  Define type definitions for algebraic distinctions.
  Chirality* {.pure.} = enum Left, Right  ## Define distinction between PGA operation orientations.
  Partiality* {.pure.} = enum Bulk, Weight  ## Define distinction between PGA's disjoint parts.
  Spatiality* {.pure.} = enum Base, Anti  ## Define distinction between PGA's spacial duality.



#[ Cell Operations ]#

func add(cell: var BasesSigned, term: BasisSigned) =
  ## Add term to cell; cell already full stops build.
  doAssert cell.count < TERMS_CELL, &(
    "Attempt to add `", term, "` to full cell `", cell, "`; cell holds at most `", TERMS_CELL, "`."
  )
  cell.terms[cell.count] = term
  inc cell.count


func add(cell: var BasesSigned, terms: BasesSigned) =
  ## Add each term of another cell to cell.
  for term in terms: cell.add(term)


func find(cell: BasesSigned, term: BasisSigned): int =
  ## Find position of term in cell; -1 where absent.
  for i in 0..<cell.count:
    if cell.terms[i] == term: return i
  -1


func delete(cell: var BasesSigned, i: int) =
  ## Delete term of cell by position, keeping order of rest.
  ##   Slot freed takes default term, so equality of objects stays equality of cells.
  doAssert i < cell.count, &(
    "Attempt to delete term `", i, "` of cell of length `", cell.count, "`."
  )
  for j in i ..< cell.count - 1: cell.terms[j] = cell.terms[j+1]
  dec cell.count
  cell.terms[cell.count] = default(BasisSigned)


func toBasesSigned(term: BasisSigned): BasesSigned =
  ## Convert signed basis to singleton cayley product cell.
  result = default(BasesSigned)
  result.add(term)



#[ Operation Construction ]#

func constructComplement*(chirality: Chirality): Cayley1D =
  ## Construct Cayley table for left and right complements.
  result = default(Cayley1D)
  for b in Basis:
    result[b] = b.complement(chirality).toBasesSigned


func constructParts*(partiality: Partiality): Formal[Cayley1D] =
  ## Construct Cayley table for (round/flat) bulk/weight.
  ##   We can derive RGA parts from metric instead, however, CGA requires explicit construction.
  ##   E.g. this is, in RGA, equivalent to applying exomporphism as 𝐆𝐦 or 𝔾𝐦.

  func constructPart(inclusions, exclusions: seq[Basis]): Cayley1D =
    ## Construct sub-slice of Cayley table respresenting identity map.
    result = default(Cayley1D)
    for b in Basis:
      result[b] = b.toSigned.toBasesSigned
    result.filterFactors(inclusions)
    result.filterFactors(exclusions, as_exclusions = true)

  let
    inclusions: seq[Basis] = case partiality
      of Partiality.Bulk: @[]
      of Partiality.Weight: @[Basis.origin]
    exclusions: seq[Basis] = case partiality
      of Partiality.Bulk: @[Basis.origin]
      of Partiality.Weight: @[]

  when IS_RIGID:
    Formal[Cayley1D](round: constructPart(inclusions, exclusions))
  else:
    Formal[Cayley1D](
      round: constructPart(inclusions, exclusions & @[Basis.infinity]),
      flat: constructPart(inclusions & @[Basis.infinity], exclusions),
    )


func constructNormsSquared*(
  parts: Partial[Formal[Cayley1D]],
  partiality: Partiality,
): Formal[Cayley2D] =
  ## Construct unary 2D cayley tables for squared norms from parts.

  func constructNormSquared(part: Cayley1D, partiality: Partiality): Cayley2D =
    ## Construct unary 2D cayley table for squared norm from specific part.
    result = default(Cayley2D)
    let destination = case partiality:
        of Partiality.Bulk: Basis.scalar
        of Partiality.Weight: Basis.scalarAnti
    for b in Basis:
      if part[b].len == 0: continue
      assert part[b].toSigned == b.toSigned,
        &("Provided part that is not 1-1 mapping; got `", part[b], "` for `", b, "`.")
      result[b][b].add(destination.toSigned)

  let parts_partial = case partiality
      of Partiality.Bulk: parts.bulk
      of Partiality.Weight: parts.weight
  when IS_RIGID:
    Formal[Cayley2D](round: constructNormSquared(parts_partial.round, partiality))
  else:
    Formal[Cayley2D](
      round: constructNormSquared(parts_partial.round, partiality),
      flat: constructNormSquared(parts_partial.flat, partiality),
    )


func constructReverse*(spatiality: Spatiality): Cayley1D =
  ## Construct Cayley table for (anti)reverse.
  result = default(Cayley1D)
  for b in Basis:
    result[b] = b.reverse(spatiality).toBasesSigned


func constructAnti(cayley: Cayley1D, complements: Chiral[Cayley1D]): Cayley1D =
  ## Construct anti version of 1D cayley table by applying right (left) complement before (after).
  result = default(Cayley1D)
  for m in Basis:
    let operand = complements.right[m].toSigned

    for term in cayley[operand.basis]:
      let product = complements.left[term.basis].toSigned
      result[m].add BasisSigned(
        basis: product.basis,
        is_negated: operand.is_negated xor term.is_negated xor product.is_negated,
      )


func constructAnti(cayley: Cayley2D, complements: Chiral[Cayley1D]): Cayley2D =
  ## Construct anti version of 2D cayley table by applying right (left) complement before (after).
  result = default(Cayley2D)
  for m in Basis:
    let m_from = complements.right[m].toSigned

    for n in Basis:
      let n_from = complements.right[n].toSigned

      for term in cayley[m_from.basis][n_from.basis]:
        let product_to = complements.left[term.basis].toSigned
        result[m][n].add BasisSigned(
          basis: product_to.basis,
          is_negated: (
            m_from.is_negated xor
            n_from.is_negated xor
            term.is_negated xor
            product_to.is_negated
          ),
        )


func constructSpatial*(base: Cayley1D, complements: Chiral[Cayley1D]): Spatial[Cayley1D] =
  ## Construct both spaces of 1D cayley table from its base space.
  Spatial[Cayley1D](base: base, anti: base.constructAnti(complements))


func constructSpatial*(base: Cayley2D, complements: Chiral[Cayley1D]): Spatial[Cayley2D] =
  ## Construct both spaces of 2D cayley table from its base space.
  Spatial[Cayley2D](base: base, anti: base.constructAnti(complements))


func constructMetric*(): Cayley1D =
  ## Construct metric 𝖌 simplified as 1D cayley table.
  result = default(Cayley1D)
  let 𝐞ₙ = Basis.vectorLast
  for b in Basis:
    if b.grade <= Grade.vector and b != 𝐞ₙ:
      result[b] = b.toSigned.toBasesSigned

  # Adjust metric to conformal structure if necessary.
  when IS_CONFORMAL:
    let 𝐞ₙ₋₁ = 𝐞ₙ.pred
    result[𝐞ₙ] = BasisSigned(basis: 𝐞ₙ₋₁, is_negated: true).toBasesSigned
    result[𝐞ₙ₋₁] = BasisSigned(basis: 𝐞ₙ, is_negated: true).toBasesSigned


func constructExomorphismMetric*(metric: Cayley1D): Cayley1D =
  ## Construct metric exomorphism 𝐆 from metric 𝖌 simplified as 1D cayley table.
  ##   𝖌 expands to 𝐆 via 𝐆(𝐦 ∧ 𝐧) = (𝐆𝐦) ∧ (𝐆𝐧).
  ##   Likewise with `constructAnti` applied on output:
  ##     𝔾 via 𝔾𝐦 = 𝐆̲𝐦̲̅, i.e. right complement of 𝐦, left complement of result.
  ##     Equivalent to expanding as 𝔾 via 𝔾(𝐦 ∨ 𝐧) = (𝔾𝐦) ∨ (𝔾𝐧).
  result = metric

  # TODO: Describe stage's purpose.
  for operand in Basis:
    if operand.grade <= Grade.vector: continue
    var
      bases: seq[BasisSigned] = @[]
      is_degenerate = false

    # Determine if any vector component of basis is degenerate.
    for d in operand.toDigits:
      let basis = BasisDigits($d).toBasis
      if result[basis].len == 0:
        is_degenerate = true
        break
      bases.add(result[basis].toSigned)
    if is_degenerate: continue

    # Reconstruct resulting signed basis from vector components.
    var product = multiplyExterior(bases[0], bases[1])
    assert not product.is_degenerate
    if len(bases) > 2:
      for i in 2..<bases.len:
        product = multiplyExterior(product.basis, bases[i])

    result[operand] = product.basis.toBasesSigned


func constructDual(
  exomorphisms: Spatial[Cayley1D],
  complements: Chiral[Cayley1D],
  spatiality: Spatiality,
  chirality: Chirality,
): Cayley1D =
  ## Construct Cayley table for left/right (anti)dual.
  result = default(Cayley1D)
  let
    exomorphism = case spatiality
      of Spatiality.Base: exomorphisms.base
      of Spatiality.Anti: exomorphisms.anti
    complement = case chirality
      of Chirality.Left: complements.left
      of Chirality.Right: complements.right

  for operand in Basis:
    let product = exomorphism[operand]
    if product.len == 0: continue
    let
      product_signed = product.toSigned
      product_complement = complement[product_signed.basis].toSigned
    result[operand] = BasisSigned(
      basis: product_complement.basis,
      is_negated: product_signed.is_negated xor product_complement.is_negated,
    ).toBasesSigned


func constructDuals*(
  exomorphisms: Spatial[Cayley1D], complements: Chiral[Cayley1D]
): Spatial[Chiral[Cayley1D]] =
  ## Construct Cayley tables for left and right duals in each space.

  template constructDualsChiral(spatiality: Spatiality): Chiral[Cayley1D] =
    ## Construct left and right dual of one space.
    Chiral[Cayley1D](
      left: constructDual(exomorphisms, complements, spatiality, Chirality.Left),
      right: constructDual(exomorphisms, complements, spatiality, Chirality.Right),
    )

  Spatial[Chiral[Cayley1D]](
    base: constructDualsChiral(Spatiality.Base),
    anti: constructDualsChiral(Spatiality.Anti),
  )


func constructProductExterior*(
  complements: Chiral[Cayley1D], spatiality: Spatiality
): Cayley2D =
  ## Construct Cayley table for specific exterior/(anti)wedge product.
  result = default(Cayley2D)
  for m in Basis:
    for n in Basis:
      # Retrieve product reduction if not degenerate.
      let product = case spatiality
        of Spatiality.Base: multiplyExterior(m.toSigned, n.toSigned)
        of Spatiality.Anti: multiplyExterior(
          complements.right[m].toSigned,
          complements.right[n].toSigned,
        )
      if product.is_degenerate: continue

      # Construct exterior product mappings.
      result[m][n].add(case spatiality
        of Spatiality.Base: product.basis
        of Spatiality.Anti:
          let product_complement = complements.left[product.basis.basis].toSigned
          BasisSigned(
            basis: product_complement.basis,
            is_negated: product.basis.is_negated xor product_complement.is_negated,
          )
      )


func constructProductInterior*(
  duals: Spatial[Chiral[Cayley1D]],
  wedges: Spatial[Cayley2D],
  space_dual: Spatiality,
  space_wedge: Spatiality,
  chirality: Chirality,
): Cayley2D =
  ## Construct Cayley table for specific interior product.
  result = default(Cayley2D)
  let
    dual = case space_dual
      of Spatiality.Base:
        case chirality
        of Chirality.Left: duals.base.left
        of Chirality.Right: duals.base.right
      of Spatiality.Anti:
        case chirality
        of Chirality.Left: duals.anti.left
        of Chirality.Right: duals.anti.right
    wedge = case space_wedge
      of Spatiality.Base: wedges.base
      of Spatiality.Anti: wedges.anti

  # TODO: Describe stage's purpose.
  for m in Basis:
    for n in Basis:
      # Skip if necessary dual is degenerate.
      let is_degenerate = case chirality
        of Chirality.Left: dual[m].len == 0
        of Chirality.Right: dual[n].len == 0
      if is_degenerate: continue

      # Retrieve product reduction.
      let
        dual_signed = case chirality
          of Chirality.Left: dual[m].toSigned
          of Chirality.Right: dual[n].toSigned
        product = case chirality
          of Chirality.Left: wedge[dual_signed.basis][n]
          of Chirality.Right: wedge[m][dual_signed.basis]

      # Construct interior product mappings.
      for term in product:
        result[m][n].add BasisSigned(
          basis: term.basis,
          is_negated: dual_signed.is_negated xor term.is_negated,
        )


func constructProductInterior*(
  wedges_trans: array[Order, Cayley2D], spatiality: Spatiality, as_inner = false
): Cayley2D =
  ## Construct Cayley table for specific interior product.
  ##   Note: space must agree with provided transwedges.
  result = default(Cayley2D)
  for k in Order:
    for m in Basis:

      # Reduce transwedge to interior.
      let order_m = case spatiality
        of Spatiality.Base: Order(m.grade)
        of Spatiality.Anti: Order(m.gradeAnti)
      if order_m != k: continue

      # TODO: Describe stage's purpose.
      for n in Basis:
        if as_inner and m.grade == n.grade:  # Reduce interior to inner.
          result[m][n].add(wedges_trans[k][m][n])
        elif not as_inner:
          result[n][m].add(wedges_trans[k][m][n])


func constructProductsInterior*(
  duals: Spatial[Chiral[Cayley1D]], wedges: Spatial[Cayley2D], space_wedge: Spatiality
): Partial[Chiral[Cayley2D]] =
  ## Construct Cayley tables for all interior products of one wedge.

  template constructChiral(space_dual: Spatiality): Chiral[Cayley2D] =
    ## Construct left and right interior product of one dual.
    Chiral[Cayley2D](
      left: constructProductInterior(duals, wedges, space_dual, space_wedge, Chirality.Left),
      right: constructProductInterior(duals, wedges, space_dual, space_wedge, Chirality.Right),
    )

  Partial[Chiral[Cayley2D]](
    bulk: constructChiral(Spatiality.Base),
    weight: constructChiral(Spatiality.Anti),
  )


func constructProductGeometric*(wedges_trans: array[Order, Cayley2D]): Cayley2D =
  ## Construct Cayley table for specific geometric product.
  result = default(Cayley2D)
  for order in Order:
    let
      k = int(order)
      is_negated = (k * (k - 1) div 2 and 1) == 1
    result.merge(wedges_trans[order], as_negated = is_negated)


func constructProductsTransitional*(
  complement: Cayley1D,
  dual: Cayley1D,
  wedges: Spatial[Cayley2D],
  chirality: Chirality,
  spatiality: Spatiality,
): array[Order, Cayley2D] =
  ## Construct Cayley tables for each order of specific transitional product.
  result = default(array[Order, Cayley2D])
  for order in Order:
    result[order] = constructProductTransitional(
      order,
      complement,
      dual,
      wedges,
      chirality,
      spatiality,
    )


func constructProductTransitional(
  order: Order,
  complement: Cayley1D,
  dual: Cayley1D,
  wedges: Spatial[Cayley2D],
  chirality: Chirality,
  spatiality: Spatiality,
): Cayley2D =
  ## Construct Cayley table for selected order of specific transitional product.
  result = default(Cayley2D)

  # Determine orientation of wedges.
  let
    wedge_outer = case spatiality
      of Spatiality.Base: wedges.anti
      of Spatiality.Anti: wedges.base
    wedge_inner = case spatiality
      of Spatiality.Base: wedges.base
      of Spatiality.Anti: wedges.anti

  for c in Basis:  # Note: Nesting likely required due to nature of transitive product.

    # Skip over grades of different orders.
    let order_c = case spatiality
      of Spatiality.Base: Order(c.grade)
      of Spatiality.Anti: Order(c.gradeAnti)
    if order_c != order: continue

    # Detect if dual degenerates.
    if dual[c].len == 0: continue

    # Determine sides for each operator.
    let
      c_complement = complement[c].toSigned
      c_dual = dual[c].toSigned
      operators = case chirality
        of Chirality.Left: Chiral[Basis](left: c_dual.basis, right: c_complement.basis)
        of Chirality.Right: Chiral[Basis](left: c_complement.basis, right: c_dual.basis)

    for m in Basis:

      # Reduce left side product.
      let products_left = wedge_outer[operators.left][m]
      if products_left.len == 0: continue

      for n in Basis:

        # Reduce right side product.
        let products_right = wedge_outer[n][operators.right]
        if products_right.len == 0: continue

        # Reduce product between both sides.
        let
          product_left = products_left.toSigned
          product_right = products_right.toSigned
          products_center = wedge_inner[product_left.basis][product_right.basis]
        if products_center.len == 0: continue

        # Construct transitional product mappings.
        let
          product_center = products_center.toSigned
          is_negated = (
            c_dual.is_negated xor
            c_complement.is_negated xor
            product_left.is_negated xor
            product_center.is_negated xor
            product_right.is_negated
          )
        result[m][n].add BasisSigned(basis: product_center.basis, is_negated: is_negated)



func constructNormSquaredRadius*(dot_anti: Cayley2D): Cayley2D =
  ## Construct Cayley table for squared radius norm, i.e. antidot of grade N alone.
  result = dot_anti
  result.filterGrades(products = @[Grade.high])


func constructAttitude*(wedge_anti: Cayley2D): Cayley1D =
  ## Construct Cayley table for attitude, i.e. antiwedge with horizon.
  var cayley = wedge_anti
  cayley.applyConstant(Basis.horizon, Chirality.Right)


func constructCarrier*(wedge: Cayley2D): Cayley1D =
  ## Construct Cayley table for carrier, i.e. wedge with infinity.
  var cayley = wedge
  cayley.applyConstant(Basis.vectorLast.toSigned, Chirality.Right)



#[ Basis Transformations ]#

func complement(b: Basis, chirality: Chirality): BasisSigned =
  ## Get complement of basis (right by default).
  let
    mask = Basis.scalarAnti.toFlags
    b_anti = toBasis(not b.toFlags and mask).toSigned
    b_vee_b_anti = case chirality
      of Chirality.Left: multiplyExterior(b_anti, b.toSigned)
      of Chirality.Right: multiplyExterior(b.toSigned, b_anti)
  BasisSigned(basis: b_anti.basis, is_negated: b_vee_b_anti.basis.is_negated)


func reverse(b: Basis, spatiality: Spatiality): BasisSigned =
  ## Get specific reverse of basis.
  let
    grade = case spatiality
      of Spatiality.Base: int(b.grade)
      of Spatiality.Anti: int(b.gradeAnti)
    parity = ((int(grade * (grade - 1)) div 2) and 1) == 1
  BasisSigned(basis: b, is_negated: parity)


func multiplyExterior(
  a, b: BasisSigned
): tuple[basis: BasisSigned, is_degenerate: bool] =
  ## Perform exterior product of two bases, reducing to its standard basis form.
  ##   If duplicate 1-vectors are present, `is_degenerate` returns true.
  ##   Uses bit operations instead of inverting vectors anti-commutively, remaining equivalent.

  result = (basis: default(BasisSigned), is_degenerate: false)

  # Degenerate in presence of duplicate vectors.
  let (a_flags, b_flags) = (a.basis.toFlags, b.basis.toFlags)
  if countSetBits(a_flags) + countSetBits(b_flags) != countSetBits(a_flags xor b_flags):
    result.is_degenerate = true
    return

  # Determine parity in parts (equivalent to counting inversions and anti-commuting).
  #   If lexicographical ordering, this would simplify to parity of joining left and right inputs.
  #   Instead parity of two inputs and final output must be found relative to canonical ordering.
  #   I.e. must first map from canonical to lexicographical, compute parity, then map back.
  #   All due to using Lengyel's ordering, chosen for interop with standard linear algebra.
  let
    parity_a = isNegatedFromOrderLexicographic(a.basis) xor a.is_negated
    parity_b = isNegatedFromOrderLexicographic(b.basis) xor b.is_negated
    parity_order = isNegatedByJoinLexicographic(a_flags, b_flags)
    basis_product = toBasis(a_flags xor b_flags)
    parity_product = isNegatedFromOrderLexicographic(basis_product)
  result.basis = BasisSigned(
    basis: basis_product,
    is_negated: parity_a xor parity_b xor parity_order xor parity_product,
  )

func toSigned(b: Basis): BasisSigned = BasisSigned(basis: b)
  ## Convert basis to signed basis assuming positive.


func toSigned(product: BasesSigned): BasisSigned =
  ## Convert cayley product cell to signed basis where is singleton.
  assert product.len == 1, &("Attempt to extract singular product term from `", product, "`.")
  product[0]



#[ Cayley Transformations ]#

func applyConstant(
  cayley: var Cayley2D, basis: BasisSigned, chirality: Chirality
): Cayley1D =
  ## Collapse 2D cayley into 1D by applying contstant unit basis to left or right operand.
  result = default(Cayley1D)

  case chirality
    of Chirality.Left:
      cayley.filterBases(operands_m = @[basis.basis])
    of Chirality.Right:
      cayley.filterBases(operands_n = @[basis.basis])

  result = cayley.slice(basis.basis, chirality)

  for operand in Basis:
    if result[operand].len == 0: continue
    let product_signed = result[operand].toSigned
    result[operand] = BasisSigned(
      basis: product_signed.basis,
      is_negated: product_signed.is_negated xor basis.is_negated,
    ).toBasesSigned


func filterBases(
  cayley: var Cayley1D,
  operands: seq[Basis] = default(seq[Basis]),
  products: seq[Basis] = default(seq[Basis]),
  as_exclusions = false,
) =
  ## Filter out specific operands/products from 1D cayley table by bases.
  for operand in Basis:
    if cayley[operand].len == 0: continue

    # Filter by operand.
    if (operands.len != 0 and operand notin operands) or (as_exclusions and operand in operands):
      cayley[operand] = default(BasesSigned)
      continue

    # Filter by product.
    let product_signed = cayley[operand].toSigned
    if (products.len != 0 and product_signed.basis notin products) or
        (as_exclusions and product_signed.basis in products):
      cayley[operand] = default(BasesSigned)


func filterBases(
  cayley: var Cayley2D,
  operands_m: seq[Basis] = default(seq[Basis]),
  operands_n: seq[Basis] = default(seq[Basis]),
  products: seq[Basis] = default(seq[Basis]),
  as_exclusions = false,
) =
  ## Filter out specific operands/products from 2D cayley table by bases.
  for m in Basis:

    # Filter by m operands.
    if (operands_m.len != 0 and m notin operands_m) or (as_exclusions and m in operands_m):
      for n in Basis:
        cayley[m][n] = default(BasesSigned)

    for n in Basis:
      if cayley[m][n].len == 0: continue

      # Filter by n operands.
      if (operands_n.len != 0 and n notin operands_n) or (as_exclusions and n in operands_n):
        cayley[m][n] = default(BasesSigned)
        continue

      # Filter by product.
      for b in cayley[m][n]:
        if (products.len != 0 and b.basis notin products) or
            (as_exclusions and b.basis in products):
          cayley[m][n] = default(BasesSigned)  # TODO: Remove only matching elements.
          break


func filterGrades(
  cayley: var Cayley1D,
  operands: seq[Grade] = default(seq[Grade]),
  products: seq[Grade] = default(seq[Grade]),
  as_exclusions = false,
) =
  ## Filter out specific operands/products from 1D cayley table by grades.
  for operand in Basis:
    if cayley[operand].len == 0: continue

    # Filter by operand grade.
    if (operands.len != 0 and operand.grade notin operands) or
        (as_exclusions and operand.grade in operands):
      cayley[operand] = default(BasesSigned)
      continue

    # Filter by product grade.
    let product_signed = cayley[operand].toSigned
    if (products.len != 0 and product_signed.basis.grade notin products) or
        (as_exclusions and product_signed.basis.grade in products):
      cayley[operand] = default(BasesSigned)


func filterGrades(
  cayley: var Cayley2D,
  operands_m: seq[Grade] = default(seq[Grade]),
  operands_n: seq[Grade] = default(seq[Grade]),
  products: seq[Grade] = default(seq[Grade]),
  as_exclusions = false,
) =
  ## Filter out specific operands/products from 2D cayley table by bases.
  for m in Basis:

    # Filter by m operands.
    if (operands_m.len != 0 and m.grade notin operands_m) or
        (as_exclusions and m.grade in operands_m):
      for n in Basis:
        cayley[m][n] = default(BasesSigned)

    for n in Basis:
      if cayley[m][n].len == 0: continue

      # Filter by n operands.
      if (operands_n.len != 0 and n.grade notin operands_n) or
          (as_exclusions and n.grade in operands_n):
        cayley[m][n] = default(BasesSigned)
        continue

      # Filter by product.
      for b in cayley[m][n]:
        if (products.len != 0 and b.basis.grade notin products) or
            (as_exclusions and b.basis.grade in products):
          cayley[m][n] = default(BasesSigned)  # TODO: Remove only matching elements.
          break


func filterFactors(
  cayley: var Cayley1D, factors: seq[Basis], as_exclusions = false
) =
  ## Filter out specific operands/products from 1D cayley table.
  for f in factors:
    assert countSetBits(f.toFlags) == 1,
      &("Attempt to filter with non-grade 1 basis factor: `", f, "`.")

  for operand in Basis:

    # Determine if basis contains filtered vector factor.
    let operand_flags = operand.toFlags
    var should_filter = false
    for f in factors:
      let flags_overlap = f.toFlags and operand_flags
      if (as_exclusions and int(flags_overlap) != 0) or
          (not as_exclusions and int(flags_overlap) == 0):
        should_filter = true
        break
    if should_filter:
      cayley[operand] = default(BasesSigned)


func merge(destination: var Cayley2D, source: Cayley2D, as_negated = false) =
  ## Merge two 2D cayley tables in place, simplifying/cancelling opposing terms.
  for m in Basis:
    for n in Basis:
      for term in source[m][n]:

        # Cancel out opposing (or matching) terms found after merge.
        #   Cancels matching where `as_negated=true`.
        let
          is_negated = not term.is_negated xor as_negated
          term_cancel = BasisSigned(basis: term.basis, is_negated: is_negated)
          position = destination[m][n].find(term_cancel)
        if position != -1:
          destination[m][n].delete(position)
          continue

        # Add term if not cancelled.
        destination[m][n].add BasisSigned(
          basis: term.basis,
          is_negated: term.is_negated xor as_negated,
        )


func negate(cayley: var Cayley1D) =  # Not used; provided for completion.
  ## Negate all signed basis of 1D cayley table in place.
  for operand in Basis:
    if cayley[operand].len == 0: continue
    cayley[operand].terms[0].is_negated = not cayley[operand].toSigned.is_negated


func negate(cayley: var Cayley2D) =
  ## Negate all signed basis of 2D cayley table in place.
  for m in Basis:
    for n in Basis:
      for term in 0..<cayley[m][n].len:
        cayley[m][n].terms[term].is_negated = not cayley[m][n][term].is_negated


func slice(cayley: Cayley2D, operand: Basis, chirality: Chirality): Cayley1D =
  ## Extract vertical slice of 2D cayley as 1D map.
  result = default(Cayley1D)
  for b in Basis:
    let terms = case chirality
      of Chirality.Left: cayley[operand][b]
      of Chirality.Right: cayley[b][operand]
    assert terms.len <= 1,
      &("Attempt to convert 2D cayley to 1D with non-singleton product values;",
        " got `", terms, "` for `", chirality, "` `", operand, "`.")
    result[b] = terms



#[ Basis Ordering ]#

func isNegatedFromOrderLexicographic(b: Basis): bool =
  ## Determine if canonically ordered basis is negated relative to lexicographical order.
  let digits = b.toDigits
  var inversions = 0
  for i in 0..<digits.len:
    for j in i + 1 ..< digits.len:
      if digits[i] > digits[j]: inversions += 1

  # Determine if parity (negation) bit set.
  (inversions and 1) == 1


func isNegatedByJoinLexicographic(a, b: BasisFlags): bool =
  ## Determine if joining two lexicographically ordered bases negates result.
  let a_flags = uint(a)
  var
    b_flags_remaining = uint(b)
    swaps = 0

  # Count `a` flags greater than each `b` flag (i.e. requires swap).
  while b_flags_remaining != 0:
    let
      offset_b_flags_min = trailingZeroBits(b_flags_remaining)
      count_flags_where_a_greater = countSetBits(a_flags shr (offset_b_flags_min + 1))
    swaps += count_flags_where_a_greater

    # Clear `b` flags already accounted for.
    b_flags_remaining = b_flags_remaining and (b_flags_remaining - 1)

  # Determine if parity (negation) bit remains set.
  (swaps and 1) == 1



#[ Basis Aliasing ]#

func horizon*(t: typedesc[Basis]): BasisSigned =
  ## Alias basis representing horizon (i.e. 𝐞̄ₙ in RGA; 𝐞̄ₙ₋₁ in CGA).
  ##   TODO: Is 𝐞̄ₙ₋₁ horizion in conformal?
  Basis.origin.complement(Chirality.Right)
```

## Add `pga/deps/emitters.nim`

```nim
## Plugin backing `defineBasis`, `defineBasisElementConstructors`, `defineOperator`, and sums of
##   multivectors through `union` and `combineOperands`.
##
## Spells each declaration as source, and parses it. So output reads as what one writes by hand.
##   `&` on tuple is form that Nimony has for text with values in it.
##   Cost: plugin carries parser of Nim, where one that builds trees needs none.

import std/strutils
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



#[ Operators ]#

proc rows(table: NifCursor): NifCursor =
  ## Enter `(aconstr <type> <row>…)`, at its first row.
  result = firstChild(table)
  skip result

proc field(n: NifCursor; name: string): NifCursor =
  ## Read value of `(oconstr <type> (kv <name> <value>)…)`.
  result = rows(n)
  while symBasename(firstChild(result).symId) != name: skip result
  result = rows(result)

proc addTerms(sums: var seq[string]; bases: seq[string]; cell: NifCursor; product: string) =
  ## Add product to sum of each basis that cell names.
  var term = rows(field(cell, "terms"))
  for i in 0 ..< int(intValue(firstChild(field(cell, "count")))):
    let target = bases.find(symBasename(field(term, "basis").symId))
    if sums[target].len > 0: sums[target].add " + "
    if field(term, "is_negated").exprKind == TrueX: sums[target].add &("-(", product, ")")
    else: sums[target].add product
    skip term

proc emitOperator(n: NifCursor): NifBuilder =
  ## Emit function that computes Cayley table.
  ##
  ## Input: `(stmts defineFunction <dimensions> <symbols> <docs> <table> <as_unary>)`, where table
  ##   is constant `(aconstr <type> <row>…)`, whose rows are cells of map, or tables of product.
  ##
  ## Output, as of `∧` at 2D:
  ##
  ##   func `∧`*(m, n: Multivector): Multivector {.inline, noinit.} =
  ##     ## Multiply multivectors through exterior product, i.e. 𝐦 ∧ 𝐧.
  ##     result.stored[0] = m.stored[0]*n.stored[0]
  ##     result.stored[1] = m.stored[0]*n.stored[1] + m.stored[1]*n.stored[0]
  ##     …
  var args = callArgs(n)
  let bases = names(int(intValue(firstChild(args))))
  skip args
  let symbols = stringValue(args)
  skip args
  let docs = stringValue(args)
  skip args
  let table = args
  skip args
  let is_product = rows(table).exprKind == AconstrX
  let has_operands = is_product and args.exprKind == FalseX

  var sums = newSeq[string](bases.len)
  var row = rows(table)
  for a in 0 ..< bases.len:
    if is_product:
      var cell = rows(row)
      for b in 0 ..< bases.len:
        let factor = if has_operands: "n" else: "m"
        sums.addTerms bases, cell, &("m.stored[", a, "]*", factor, ".stored[", b, "]")
        skip cell
    else:
      sums.addTerms bases, row, &("m.stored[", a, "]")
    skip row

  let operands = if has_operands: "m, n" else: "m"
  var code = &(
    "func `", symbols, "`*(", operands, ": Multivector): Multivector {.inline, noinit.} =\n",
    "  ## ", docs, "\n",
  )
  for i, sum in sums:
    code.add &("  result.stored[", i, "] = ", if sum.len > 0: sum else: "0.0", "\n")
  result = toTree(code, n.info)



#[ Typed Sums ]#

proc setOf(bases: NifCursor): NifCursor = rows(rows(bases))
  ## Enter `(oconstr Bases (kv bases (setconstr (set Basis) <basis>…)))`, at its set.

proc enumOf(bases: NifCursor): SymId = firstChild(firstChild(setOf(bases))).symId
  ## Read symbol of `Basis` from set.

proc every(basis: SymId): seq[SymId] =
  ## List every basis in order of its enum, or none where compiler has yet to send declaration.
  result = @[]
  let declaration = findTypeDecl(loadTypeDefinitions(), basis)
  if not declaration.hasMore: return
  for field in children(asTypeDecl(declaration).body):
    if field.otherKind == EfldU: result.add firstChild(field).symId

type Position = range[0..63]  ## Define position of basis in its enum, which holds 64 at 6D.

proc positions(bases: NifCursor; every: seq[SymId]): set[Position] =
  ## Convert set to positions of its bases in enum.
  result = {}
  for basis in children(setOf(bases)):
    if basis.kind == Symbol: result.incl every.find(basis.symId)

proc index(bases: set[Position]; basis: int): int =
  ## Convert basis to its position in multivector over set, i.e. count bases stored before it.
  result = 0
  for other in bases:
    if other < basis: inc result

proc emitUnion(n: NifCursor): NifBuilder =
  ## Emit union of two sets of bases, or ask for call in instance where sets are still parameters.
  ##
  ## Input: `(stmts union <bases> <bases>)`, or parameters of generic routine, so far without value.
  ##
  ## Output: `Bases` of both, in order of enum, since compiler compares sets as spelled.
  ##   Keeps symbols of its input, so importer needs no name of library.
  var args = callArgs(n)
  let left = args
  skip args
  let right = args
  if left.kind == Symbol and right.kind == Symbol and left.symId == right.symId:
    # Set is its own union, so generic routine of importer knows type of `m + m`.
    result = createTree()
    result.addSubtree left
    return
  if left.exprKind != OconstrX or right.exprKind != OconstrX: return deferExpansion()
  let every = every(enumOf(left))
  if every.len == 0: return needTypes(enumOf(left))

  let union = positions(left, every) + positions(right, every)
  result = createTree()
  result.withTree OconstrX, n.info:
    result.addSubtree firstChild(left)
    result.withTree KvU, n.info:
      result.addSubtree firstChild(rows(left))
      result.withTree SetconstrX, n.info:
        result.addSubtree firstChild(setOf(left))
        for basis in union: result.addSymUse every[basis], n.info

proc spellElement(operand: NifCursor; position: int): string =
  ## Spell element of operand, where scalar `s` is element itself.
  result = symBasename(operand.symId)
  if result != "s": result.add &(".stored[", position, "]")

proc emitCombination(n: NifCursor): NifBuilder =
  ## Emit lines that write sum or difference of two operands.
  ##
  ## Input: `(stmts combineOperands <op> <bases> <m> <bases> <n>)`.
  ##
  ## Output, one line for each basis of either operand, as of `-` over `{S, E1}` and `{E1, E2}`:
  ##
  ##   result.stored[0] = m.stored[0]
  ##   result.stored[1] = m.stored[1] - n.stored[0]
  ##   result.stored[2] = -n.stored[1]
  ##
  ## Names each element by its position, since index of basis runs at each call in WebAssembly.
  ##   `-` negates basis that left operand lacks, so zero there gives −0, where 0 − 0 gives +0.
  ##     Both compare as equal.
  var args = callArgs(n)
  let op = stringValue(args)
  skip args
  let every = every(enumOf(args))
  if every.len == 0: return needTypes(enumOf(args))
  let left = positions(args, every)
  skip args
  let operand_left = args
  skip args
  let right = positions(args, every)
  skip args
  let operand_right = args

  var code = ""
  for basis in left + right:
    code.add &("result.stored[", index(left + right, basis), "] = ")
    if basis in left: code.add spellElement(operand_left, index(left, basis))
    if basis in left * right: code.add &(" ", op, " ")
    elif basis in right and op == "-": code.add op
    if basis in right: code.add spellElement(operand_right, index(right, basis))
    code.add "\n"
  result = toTree(code, n.info)



proc transform(n: NifCursor): NifBuilder =
  ## Emit what template asks for.
  case pluginName(n)
  of "defineBasis": result = emitBasis(n)
  of "defineBasisElementConstructors": result = emitBasisElementConstructors(n)
  of "defineFunction": result = emitOperator(n)
  of "union": result = emitUnion(n)
  of "combineOperands": result = emitCombination(n)
  else: result = errorTree("`emitters` backs no template of this name", n)

saveTree transform(loadPluginInput())
```

## Add `pga/digits.nim`

```nim
## Order bases of any PGA, each spelled by digits of its vector factors, e.g. `412` for 𝐞₄₁₂.
##
## Free of configuration, so plugin that declares `Basis` runs same code as library.

import std/assertions



#[ Type Definitions ]#

type
  BasisDigits* = distinct string  ## Define digit representation of basis.
  Algebra* = seq[seq[BasisDigits]]  ## Define data structure for generating algebras, by grade.


# Borrow necessary functions for using distinct types (i.e. for added type safety).
func `&`*(a, b: BasisDigits): BasisDigits {.borrow.}
func `$`*(b: BasisDigits): string {.borrow.}
func len*(b: BasisDigits): int {.borrow.}
iterator items*(b: BasisDigits): char =
  for d in string(b): yield d
template `[]`*(b: BasisDigits; i: int): char = string(b)[i]



#[ Basis Order ]#

func toDigits*(bases: varargs[string]): seq[BasisDigits] =
  ## Convert strings to digit representation of bases.
  result = @[]
  for digits in bases: result.add(BasisDigits(digits))


func constructAlgebra*(dimensions: int): Algebra =
  ## Construct algebra for `dimensions`-dimensional PGA.
  ##   Limited to 9 dimensions as relies on single digit representation.
  ##   Follow Lengyel's basis convention as opposed to lexicographic ordering.
  ##     For pedagogical interop with standard linear algebra and related math.
  ##   Differences from lexicographical ordering:
  ##     Order 3D 2-vectors by which basis does NOT appear (e₂₃, e₃₁, e₁₂).
  ##       Matches with quaternion imaginary units i, j, k.
  ##     Order 3D antiscalar in decending order (e₃₂₁),
  ##         so motors can be sum of sin/cos instead of difference.
  ##     Order 4D 2/3-vectors to align as right complements of basis vectors,
  ##         to consider 4x4 transformation matrix rows as planes, columns as points.
  ##       TODO: Understand statement above better.
  ##   Cost of deviation from lexicographical ordering:
  ##     Exterior product must round-trip bases through lexicographical ordering.
  ##       Required by parity-based compute optimization (see `multiplyExterior`).
  assert dimensions in 2..9, "Order of bases relies on single digits."
  result = case dimensions
    of 2: @[toDigits(""), toDigits("1", "2"), toDigits("12")]
    of 3: @[toDigits(""), toDigits("1", "2", "3"), toDigits("23", "31", "12"), toDigits("321")]
    else: @[
      toDigits(""),
      toDigits("1", "2", "3", "4"),
      toDigits("41", "42", "43", "23", "31", "12"),
      toDigits("423", "431", "412", "321"),
      toDigits("1234"),
    ]

  # Extend by one dimension at a time.
  for dimension in 5..dimensions:
    let
      prev = result
      digit_new = BasisDigits($dimension)
    result = @[toDigits("")]

    # Construct non-(anti)scalar bases.
    for i in 1..<prev.len:
      var bases = prev[i]
      for b in prev[i-1]: bases.add(b & digit_new)
      result.add(bases)

    # Construct antiscalar.
    result.add(@[prev[^1][0] & digit_new])


func toBasisName*(b: BasisDigits): string =
  ## Convert basis' digits to string (with S/E prefix).
  if b.len == 0: "S" else: "E" & $b
```

## Replace `pga/multivectors.nim` from `e81ee916aa726e73`

```nim
## Define fundamental geometric types of PGA.

# TODO: Represent multivector primitives using more compact data types.
#   E.g. Point, Line, Plane, Volume, Motor, Flector.
#   At cost of additional meta-programming, this affords:
#     - More optimization with SoA (how much more over SIMD of multivectors?),
#     - Simpler reasoning about objects resulting from operations.
#     - IDE support for recognizing resulting objects from operations.
#   Perhaps base library should only contain full multivector operations for simplicity?
#     I.e. to serve more as learning reference, optimising where necessary.
# TODO: Implement SIMD cayley table based macros for operating on arrays of Multivectors.

import std/[assertions, bitops, math, options, strutils, syncio, unicode]

import ./algebra



#[ Type Definition ]#

type
  Bases* = object
    ## Define set of bases that multivector stores.
    ##   Object, since `static` parameter of Nimony cannot be set itself.
    ##   Field is exported, since constant is spelled by its fields wherever it is read.
    bases*: set[Basis]
  MultivectorOf*[B: static Bases] = object  ## TODO: Document.
    elements: array[B.bases.card, Coefficient]  ## TODO: Document.


func toBases*(bases: set[Basis]): Bases = Bases(bases: bases)
  ## Convert set to parameter of type, as in `MultivectorOf[static toBases({E1, E2})]`.
  ##   Type holds its parameter as written, so `{E1, E2}` and `{E2, E1}` would differ.
  ##     Call in `static` runs as program builds, and spells set in canonical order.

func contains*(bases: Bases; b: Basis): bool {.inline.} = b in bases.bases
  ## Determine if set holds basis.

iterator items*(bases: Bases): Basis =
  ## Yield each basis of set, in canonical order.
  for b in bases.bases: yield b


type BasesNamed* = object
  ## Define sets of bases that name multivector type.
  all*, scalars*, even*, odd*: Bases
  by_grade*: array[Grade.low..Grade.high, Bases]

const SETS_NAMED* = block:
  ## Collect named sets of bases in one constant, since each constant runs program of its own.
  var bases = BasesNamed(
    all: toBases({Basis.low..Basis.high}),
    scalars: toBases({Basis.scalar, Basis.scalarAnti}),
    even: toBases({}),
    odd: toBases({}),
    by_grade: default(array[Grade.low..Grade.high, Bases]),
  )
  for b in Basis:
    bases.by_grade[b.grade].bases.incl(b)
    if int(b.grade) mod 2 == 0: bases.even.bases.incl(b) else: bases.odd.bases.incl(b)
  bases

type
  Multivector* = MultivectorOf[static(SETS_NAMED.all)]
    ## Define generalised multivector for n-dimensional PGA.
  MultivectorScalars* = MultivectorOf[static(SETS_NAMED.scalars)]
    ## Define generalised dual numbers for n-dimensional PGA.
  MultivectorEven* = MultivectorOf[static(SETS_NAMED.even)]
    ## Define multivectors of even grade, i.e. motors.
  MultivectorOdd* = MultivectorOf[static(SETS_NAMED.odd)]
    ## Define multivectors of odd grade, i.e. flectors.
  Multivector0* = MultivectorOf[static(SETS_NAMED.by_grade[Grade(0)])]
  Multivector1* = MultivectorOf[static(SETS_NAMED.by_grade[Grade(1)])]
  Multivector2* = MultivectorOf[static(SETS_NAMED.by_grade[Grade(2)])]
when DIMENSIONS >= 3:
  type Multivector3* = MultivectorOf[static(SETS_NAMED.by_grade[Grade(3)])]
when DIMENSIONS >= 4:
  type Multivector4* = MultivectorOf[static(SETS_NAMED.by_grade[Grade(4)])]
when DIMENSIONS >= 5:
  type Multivector5* = MultivectorOf[static(SETS_NAMED.by_grade[Grade(5)])]
when DIMENSIONS >= 6:
  type Multivector6* = MultivectorOf[static(SETS_NAMED.by_grade[Grade(6)])]



#[ Multivector Accessors ]#

type Mask =  ## Define number of same size as set of bases.
  when DIMENSIONS <= 3: uint8 elif DIMENSIONS == 4: uint16 elif DIMENSIONS == 5: uint32 else: uint64

func index[B: static Bases](b: Basis): int {.inline, noinit.} =
  ## Convert basis to its position in multivector, i.e. count bases stored before it.
  ##   Browser folds no set, so bits of set as number are 5 times faster there.
  ##   C folds set of constant basis, and walk over bases is 15 times faster than with bits.
  when defined(js) or defined(wasm32):
    countSetBits(cast[Mask](B.bases) and ((Mask(1) shl ord(b)) - Mask(1)))
  else: card(B.bases * {Basis.low..b}) - 1


func `[]`*[B: static Bases](m: MultivectorOf[B]; b: Basis): Coefficient {.
  alwaysInline, noinit, requires: card(B.bases * {b}) == 1
.} =
  ## Get coefficient of specific basis from multivector.
  ##   Contract refuses basis that multivector lacks, constant one already when program builds.
  ##     It spells `b in B` by its count, since Nimony folds that and not membership.
  ##   Function, so broken contract names line of caller.
  ##   Forced inline, since Nimony lets routine gain 1000 tokens, or its own size, then keeps calls.
  ##     Routine of 162 reads then kept 65 calls, and took 2 to 4 times as long in browser.
  when B.bases.card == Basis.high.ord + 1: m.elements[ord(b)]
  else: m.elements[index[B](b)]


func `[]=`*[B: static Bases](m: var MultivectorOf[B]; b: Basis; s: Coefficient) {.
  alwaysInline, requires: card(B.bases * {b}) == 1
.} =
  ## Set coefficient of specific basis of multivector.
  when B.bases.card == Basis.high.ord + 1: m.elements[ord(b)] = s
  else: m.elements[index[B](b)] = s


template stored*[B: static Bases](m: MultivectorOf[B]): untyped = m.elements
  ## Reach coefficients by position, as lines of plugin do.
  ##   Umbrella hides it, so importer names basis, which contract of `[]` checks.


template LUT_BASES_BY_GRADE*: array[Grade.low..Grade.high, Bases] = SETS_NAMED.by_grade
  ## Read bases of each grade.


func `{}`*[G: Grade | GradeAnti](m: Multivector, grade: G): Multivector {.
  requires: 0 <= int(grade) and int(grade) <= DIMENSIONS, untyped
.} =
  ## Select (anti)grade-vector part from multivector, i.e. ⟨𝐦⟩k or ⟨𝐦⟩𝕜.
  ##   `untyped` has compiler check body for each kind of grade, where `when` picks one branch.
  let g = when G is GradeAnti: grade.toBase else: grade
  result = default(Multivector)
  for b in LUT_BASES_BY_GRADE[g]:
    result[b] = m[b]



#[ Multivector Construction ]#

func initElement*(b: Basis; scalar: Coefficient = 1.0): Multivector =
  ## Construct multivector with single basis element.
  result = default(Multivector)
  result[b] = scalar


func toCoefficient(literal: string): Coefficient =
  ## Convert literal of basis element constructor to coefficient, e.g. `2.5` of `e1"2.5"`.
  try: result = Coefficient(parseFloat(literal))
  except: raiseAssert(&("Found invalid coefficient literal: `", literal, "`."))


template defineBasisElementConstructors(dimensions: static[int]) {.plugin: "deps/emitters".}
  ## Define UFCS and literal constructors for each basis element, e.g. `2.5.e1` and `e1"2.5"`.

defineBasisElementConstructors(static(DIMENSIONS))



#[ Multivector Comparison ]#

func magnitude(s: Coefficient): Coefficient {.inline.} =
  ## Get magnitude of coefficient, i.e. |𝐬|.
  ##   `abs` of Nimony clears sign bit of integer, which is fastest in C.
  ##     Browser copies number through memory three times for it.
  ##   Form for browser keeps −0, which no comparison tells from 0.
  when defined(js) or defined(wasm32): (if s < 0.0: -s else: s) else: abs(s)



func `==`*(m, n: Multivector): bool {.error:
  "Use approximate comparison, `=~`, or compare elements directly."
.}


func `=~`(a, b: Coefficient): bool =
  ## Compare approximate equality between scalars, i.e. 𝐬 ≈ 𝐬.
  (a - b).magnitude <= TOLERANCE_ABS * max(1.0, max(a.magnitude, b.magnitude))


func `=~`*(m: Multivector, s: Coefficient): bool =
  ## Compare approximate equality between multivector and scalar, i.e. 𝐦 ≈ 𝐬.

  # TODO: Scale tolerance based on max of parts in isolation (not max overall).
  if not (m[Basis.scalar] =~ s):
    return false
  for b in Basis.scalar.succ..Basis.scalarAnti:
    if not (m[b] =~ 0.0):
      return false
  true


template `=~`*(s: Coefficient, m: Multivector): bool =
  ## Compare approximate equality between scalar and multivector, i.e. 𝐬 ≈ 𝐦.
  m =~ s


# func `=~`*(m, n: Multivector): bool =
#   ## Compare approximate equality between multivectors, i.e. 𝐦 ≈ 𝐧.
#   for b in Basis:
#     if not (m[b] =~ n[b]):
#       return false
#   true


func `=~`*[B: static Bases](m, n: MultivectorOf[B]): bool =
  ## Compare approximate equality between multivectors, i.e. 𝐦 ≈ 𝐧.
  for b in B:
    if not (m[b] =~ n[b]):
      return false
  true



#[ Multivector Conversion ]#

func toMultivectorOf*[A, B: static Bases](m: MultivectorOf[A]): MultivectorOf[B] {.inline.} =
  ## Convert between compatible multivector forms.
  result = default(MultivectorOf[B])
  for b in A:
    if b in B:
      result[b] = m[b]
    else:
      doAssert m[b] =~ 0.0,
        &("Attempt to convert multivector with coefficient conflict; got `", m[b],
          "` for `", b, "`.")


# TODO: Define to converters for every compatible multivector forms.
#   I.e. for all compatible demotions and promotion to full multivector.

func toMultivector*[B: static Bases](m: MultivectorOf[B]): Multivector {.inline.} =
  ## Convert to generalised multivector, where absent bases hold 0.
  toMultivectorOf[B, static(SETS_NAMED.all)](m)


func toMultivectorScalars*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline.} =
  ## Convert to dual number, where all other coefficients must be 0.
  toMultivectorOf[B, static(SETS_NAMED.scalars)](m)



#[ Multivector Arithmetic ]#

const  #  Hold sets that sums name, as literals, since call would run program of its own.
  NOTHING = Bases(bases: {})
  SCALAR = Bases(bases: {Basis.scalar})

template union(a, b: static Bases): Bases {.plugin: "deps/emitters".}
  ## Unite two sets of bases, as parameter of type.
  ##   Type holds set of its bases, so union that named type holds gives that type.


template combineOperands(
  op: static[string]; a: static Bases; m: untyped; b: static Bases; n: untyped
) {.plugin: "deps/emitters".}
  ## Write `result` of caller from `m` over `a` and `n` over `b`, one line for each basis.
  ##   Each caller is `alwaysInline`. Nimony inlines no body past 200 tokens without it, and call
  ##     copies its result twice in browser. Cost: each use of sum takes line for each basis.


func `+`*[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]): MultivectorOf[union(A, B)]
  {.alwaysInline, noinit, untyped.} =
  ## Add multivectors, i.e. 𝐦 + 𝐧.
  ##   Different types give exact union of their bases, named where a named type has them.
  combineOperands("+", A, m, B, n)


func `+`*[B: static Bases](
  s: Coefficient, m: MultivectorOf[B]
): MultivectorOf[union(static(SCALAR), B)] {.alwaysInline, noinit, untyped.} =
  ## Add scalar and multivector, i.e. 𝐬 + 𝐦.
  ##   Result holds bases of 𝐦 and scalar, named where a named type has them.
  combineOperands("+", static(SCALAR), s, B, m)


func `+`*[B: static Bases](
  m: MultivectorOf[B], s: Coefficient
): MultivectorOf[union(B, static(SCALAR))] {.alwaysInline, noinit, untyped.} =
  ## Add multivector and scalar, i.e. 𝐦 + 𝐬.
  ##   Result holds bases of 𝐦 and scalar, named where a named type has them.
  combineOperands("+", B, m, static(SCALAR), s)


func `-`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B]
  {.alwaysInline, noinit, untyped.} =
  ## Negate multivector, i.e. −𝐦.
  combineOperands("-", static(NOTHING), m, B, m)


func `-`*[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]): MultivectorOf[union(A, B)]
  {.alwaysInline, noinit, untyped.} =
  ## Subtract multivectors, i.e. 𝐦 − 𝐧.
  ##   Different types give exact union of their bases, named where a named type has them.
  combineOperands("-", A, m, B, n)


func `-`*[B: static Bases](
  s: Coefficient, m: MultivectorOf[B]
): MultivectorOf[union(static(SCALAR), B)] {.alwaysInline, noinit, untyped.} =
  ## Subtract multivector from scalar, i.e. 𝐬 − 𝐦.
  ##   Result holds bases of 𝐦 and scalar, named where a named type has them.
  combineOperands("-", static(SCALAR), s, B, m)


func `-`*[B: static Bases](
  m: MultivectorOf[B], s: Coefficient
): MultivectorOf[union(B, static(SCALAR))] {.alwaysInline, noinit, untyped.} =
  ## Subtract scalar from multivector, i.e. 𝐦 − 𝐬.
  ##   Result holds bases of 𝐦 and scalar, named where a named type has them.
  combineOperands("-", B, m, static(SCALAR), s)



#[ Multivector Queries ]#

func toSubscript(b: Basis): string =
  ## Convert basis' digits to subscript digits.
  result = ""
  for d in b.toDigits:
    result.add($Rune(0x2080 + ord(d) - ord('0')))


func formatSigned(s: Coefficient): string =
  ## Convert coefficient to text, always signed, i.e. as `+1G` of Nim formats it.
  result = formatFloat(float(s), precision = -1).toUpperAscii
  if not result.startsWith("-"): result = "+" & result


func `$`*(m: Multivector): string =
  ## Convert multivector to readable string representation.
  result = ""

  # Format all non-scalar elements.
  for b in Basis:
    if m[b].magnitude > TOLERANCE_ABS:
      let postfix =
        if b == Basis.scalar: "𝟏"
        elif b == Basis.scalarAnti: "𝟙"
        else: "𝐞" & b.toSubscript
      result.add(" " & formatSigned(m[b]) & postfix)

  # Handle case where all elements are epsilon.
  if result == "": return "0𝟏"

  # Cleanup formatting.
  for e in ["𝟏", "𝐞", "𝟙"]:  # Simplify unit vectors.
    result = result.replace("+1" & e, "+" & e).replace("-1" & e, "-" & e)
  if result.startsWith(" +"): result = result.substr(2)  # Clean up prefix.
  result = result.replace(" +", " + ").replace(" -", " - ")  # Add sign spacing.


proc write*(f: File; m: Multivector) = f.write($m)
  ## Write multivector to file, as `echo` does with each argument.


func grade*(m: Multivector): Option[Grade] =
  ## Get grade of multivector, if k-vector.
  result = none[Grade]()
  for b in Basis:
    if m[b].magnitude <= TOLERANCE_ABS: continue
    if result.isNone: result = some(b.grade)
    elif result.get != b.grade: return none[Grade]()  # Detect mixed grade.
  if result.isNone: result = some(Grade.low)  # Assume 0𝟏 is grade 0.


func gradeAnti*(m: Multivector): Option[GradeAnti] =
  ## Get antigrade of multivector, if k-antivector.
  let grade = m.grade
  if grade.isNone: none[GradeAnti]() else: some(grade.get.toAnti)

template isMixed*(m: Multivector): bool = m.grade.isNone
  ## Determine if multivector is mixed grade.
```

## Replace `pga/operators.nim` from `7d4f0d2ee3931c95`

```nim
## Define operators of PGA, each from its Cayley table.

# TODO: Implement in-place options for unary operators.
#   Maybe best to use template for defining both at once?

import std/[math, options]

import ./[algebra, cayleys, constructions, multivectors]



#[ Operator Plugin ]#

# TODO: Can actually filter operands/product at cayley table step.
#   That way can filter by grade or basis.
#   Similar to merge/negate.
template defineFunction(
  dimensions: static[int]; symbols, docs: static[string]; cayley: typed; as_unary: static[bool]
) {.plugin: "deps/emitters".}
  ## Define function that computes evaluated Cayley table.


template defineOperator(symbols, docs, cayley: untyped; as_unary = false) =
  ## Define operator that computes Cayley table, of one operand or of two.
  ##   Table of two operands takes same operand twice with `as_unary`, e.g. for squared norms.
  defineFunction(static(DIMENSIONS), symbols, static(docs), static(cayley), as_unary)



#[ Operator Definitions ]#

defineOperator(
  symbols = "∙",
  docs = "Extract (round) bulk of multivector, i.e. 𝐦∙.",
  cayley = CAYLEYS_PARTS.bulk.round,
)
defineOperator(
  symbols = "∘",
  docs = "Extract (round) weight of multivector, i.e. 𝐦∘.",
  cayley = CAYLEYS_PARTS.weight.round,
)
when IS_CONFORMAL:
  defineOperator(
    symbols = "■",
    docs = "Extract flat bulk of multivector, i.e. 𝐦■.",
    cayley = CAYLEYS_PARTS.bulk.flat,
  )
  defineOperator(
    symbols = "□",
    docs = "Extract flat weight of multivector, i.e. 𝐦□.",
    cayley = CAYLEYS_PARTS.weight.flat,
  )

defineOperator(
  symbols = "/",
  docs = "Get right complement of multivector, i.e. 𝐦̅.",
  cayley = CAYLEYS_COMPLEMENT.right,
)
defineOperator(
  symbols = r"\",
  docs = "Get left complement of multivector, i.e. 𝐦̲.",
  cayley = CAYLEYS_COMPLEMENT.left,
)
defineOperator(
  symbols = "~",
  docs = "Get reverse of multivector, i.e. 𝐦̃.",
  cayley = CAYLEYS_REVERSE.base,
)
defineOperator(
  symbols = r"~∘",
  docs = "Get antireverse of multivector, i.e. 𝐦̰.",
  cayley = CAYLEYS_REVERSE.anti,
)

defineOperator(
  symbols = "★",
  docs = "Get right dual of multivector's bulk components, i.e. 𝐦★.",
  cayley = CAYLEYS_DUAL.base.right,
)

defineOperator(
  symbols = "☆",
  docs = "Get right dual of multivector's weight components, i.e. 𝐦☆.",
  cayley = CAYLEYS_DUAL.anti.right,
)

defineOperator(
  symbols = "∧",
  docs = "Multiply multivectors through exterior product, i.e. 𝐦 ∧ 𝐧.",
  cayley = CAYLEYS_WEDGE.base,
)
defineOperator(
  symbols = "∨",
  docs = "Multiply multivectors through exterior antiproduct, i.e. 𝐦 ∨ 𝐧.",
  cayley = CAYLEYS_WEDGE.anti,
)

defineOperator(
  symbols = "∙",
  docs = "Multiply multivectors through inner product, i.e. 𝐦∙𝐧 = (𝐦ᵀ𝐆𝐧)𝟏.",
  cayley = CAYLEYS_DOT.base,
)
defineOperator(
  symbols = "∘",
  docs = "Multiply multivectors through inner antiproduct, i.e. 𝐦∘𝐧 = (𝐦ᵀ𝔾𝐧)𝟙.",
  cayley = CAYLEYS_DOT.anti,
)

when IS_RIGID:
  defineOperator(
    symbols = "|∙²",
    docs = """Get bulk squared norm of multivector, i.e. ‖𝐦‖∙² = 𝐦∙𝐦.""",
    cayley = CAYLEYS_NORM_SQUARED.bulk.round,
    as_unary = true,
  )
  defineOperator(
    symbols = "|∘²",
    docs = """Get weight squared norm of multivector, i.e. ‖𝐦‖∘² = 𝐦∘𝐦.""",
    cayley = CAYLEYS_NORM_SQUARED.weight.round,
    as_unary = true,
  )
when IS_CONFORMAL:
  defineOperator(
    symbols = "|∙²",
    docs = """Get round bulk squared norm of multivector.""",
    cayley = CAYLEYS_NORM_SQUARED.bulk.round,
    as_unary = true,
  )
  defineOperator(
    symbols = "|∘²",
    docs = "Get round weight squared norm of multivector, " &
        "as squared size of round weight components.",
    cayley = CAYLEYS_NORM_SQUARED.weight.round,
    as_unary = true,
  )
  defineOperator(
    symbols = "|■²",
    docs = """Get flat bulk squared norm of multivector.""",
    cayley = CAYLEYS_NORM_SQUARED.bulk.flat,
    as_unary = true,
  )
  defineOperator(
    symbols = "|□²",
    docs = """Get flat weight squared norm of multivector.""",
    cayley = CAYLEYS_NORM_SQUARED.weight.flat,
    as_unary = true,
  )
  defineOperator(
    symbols = "|⊘²",
    docs = """Get squared radius norm of multivector, i.e. ‖𝐦‖⊘² = 𝐦∘𝐦.""",
    cayley = CAYLEYS_NORM_SQUARED_RADIUS,
    as_unary = true,
  )
defineOperator(
  symbols = "⊖",
  docs = "Get attitude of multivector, i.e. ⊖𝐦 = 𝐦 ∨ 𝐞̄ₙ.",
  cayley = CAYLEY_ATTITUDE,
)
when IS_CONFORMAL:
  defineOperator(
    symbols = "⊟",
    docs = "Get carrier of multivector, i.e. 𝐦 ∧ 𝐞ₙ.",
    cayley = CAYLEY_CARRIER,
  )

defineOperator(
  symbols = "⟑",
  docs = "Multiply multivectors through geometric product, i.e. 𝐦 ⟑ 𝐧.",
  cayley = CAYLEYS_WEDGE_DOT.base,
)
defineOperator(
  symbols = "⟇",
  docs = "Multiply multivectors through geometric antiproduct, i.e. 𝐦 ⟇ 𝐧.",
  cayley = CAYLEYS_WEDGE_DOT.anti,
)

defineOperator(
  symbols = "∧★",
  docs = "Multiply multivectors through right inner product bulk expansion, i.e. 𝐦 ∧ 𝐧★.",
  cayley = CAYLEYS_INTERIOR.base.bulk.right,
)

defineOperator(
  symbols = "∧☆",
  docs = "Multiply multivectors through right interior product expansion, i.e. 𝐦 ∧ 𝐧☆.",
  cayley = CAYLEYS_INTERIOR.base.weight.right,
)

defineOperator(
  symbols = "∨★",
  docs = "Multiply multivectors through right interior product contraction, i.e. 𝐦 ∨ 𝐧★.",
  cayley = CAYLEYS_INTERIOR.anti.bulk.right,
)

defineOperator(
  symbols = "∨☆",
  docs = "Multiply multivectors through right inner product weight contraction, i.e. 𝐦 ∨ 𝐧☆.",
  cayley = CAYLEYS_INTERIOR.anti.weight.right,
)



#[ Dynamic Operators ]#


#[ Wedge ]#

func `∧`*(s: Coefficient, m: Multivector): Multivector {.inline, noinit.} =
  ## Multiply scalar and multivector via exterior product, i.e. 𝐬 ∧ 𝐦.
  for b in Basis:
    result[b] = s * m[b]


template `∧`*(m: Multivector, s: Coefficient): Multivector =
  ## Multiply multivector and scalar via exterior product, i.e. 𝐦 ∧ 𝐬.
  s ∧ m


template `*`*(s: Coefficient, m: Multivector): Multivector =
  ## Multiply scalar and multivector via exterior product, i.e. 𝐬 ∧ 𝐦.
  s ∧ m


template `*`*(m: Multivector, s: Coefficient): Multivector =
  ## Multiply multivector and scalar via exterior product, i.e. 𝐦 ∧ 𝐬.
  s ∧ m



#[ Norms ]#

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
  ## Get geometric norm of multivector as distance from origin.
  ##   I.e. for all objects in RGA, ‖𝐦‖ = ‖𝐦‖∙ + ‖𝐦‖∘,
  ##       or for equivalent flat objects in CGA, ‖𝐦‖ = ‖𝐦‖■ + ‖𝐦‖□.
  result = default(MultivectorScalars)
  when IS_RIGID:
    result[Basis.scalar] = (|∙m)[Basis.scalar]
    result[Basis.scalarAnti] = (|∘m)[Basis.scalarAnti]
  else:
    # TODO: Does conformal even have base geometric norm?
    #   From reading it should be, for objects which are:
    #     Flat - Geonorm is ratio between flat bulk and weight norms.
    #       I.e. distance form flat object to origin.
    #     Round - Geonorm is ration between round bulk and weight norms.
    #       I.e. distance from object to carrier geometry.
    result[Basis.scalar] = (|■m)[Basis.scalar]
    result[Basis.scalarAnti] = (|□m)[Basis.scalarAnti]



#[ Unitize ]#

func `^∙`*(m: Multivector): Multivector {.alwaysInline, noinit.} =
  ## Normalize multivector so bulk norm has unit scalar magnitude (𝟏), i.e. 𝐦̂∙ = 𝐦 ÷ ‖𝐦‖∙.
  ##   Performs no-op where bulk norm is 0.
  ##   Forced inline, since body spells bases of type, and Nimony inlines none past 200 tokens.
  let
    norm_bulk_m = (`|∙²`m)[Basis.scalar].sqrt
    reciprocal = if norm_bulk_m != 0.0: 1.0 / float(norm_bulk_m) else: 1.0  # As Nim 2 widens.
  for b in Basis:
    result[b] = Coefficient(float(m[b]) * reciprocal)


func `^∘`*(m: Multivector): Multivector {.alwaysInline, noinit.} =
  ## Normalize multivector so weight norm has unit antiscalar magnitude (𝟙).
  ##   I.e. 𝐦̂∘ = 𝐦 ÷ ‖𝐦‖∘.
  ##   Performs no-op where weight norm is 0.
  ##   Forced inline, since body spells bases of type, and Nimony inlines none past 200 tokens.
  let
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

## Add `pga/tables.nim`

```nim
## Define types of Cayley tables, which hold product of every pair of bases.

import std/assertions

import ./algebra



#[ Type Definitions ]#

const TERMS_CELL* = when IS_CONFORMAL: 2 else: 1
  ## Define most terms cell of Cayley table holds.
  ##   Metric pairs no vectors but 𝐞ₙ₋₁ and 𝐞ₙ.
  ##   Product of two bases thus has two terms at most under conformal metric, one under rigid.

type  #  Define type definitions dependent on `Basis`.
  BasisSigned* = object  ## Define signed representation of basis.
    basis*: Basis  ## TODO: Document.
    is_negated*: bool  ## TODO: Document.
  BasesSigned* = object  ## Define cell of Cayley table, held in place with count of its terms.
    ##   Slots past count hold default term, so equality of objects is equality of cells.
    ##     `add` fills next slot, and `delete` resets slot it frees.
    ##   Fields are exported, since constant is spelled by its fields wherever it is read.
    terms*: array[TERMS_CELL, BasisSigned]
    count*: int
  Cayley1D* =  ## Define data structure for constructing unary algebra operations (map).
    array[Basis, BasesSigned]
  Cayley2D* =  ## Define data structure for constructing binary algebra operations.
    array[Basis, array[Basis, BasesSigned]]

type  #  Define type defintions for containers of algebraic distinctions.
  Chiral*[T] = object  ## TODO: Document.
    left*, right*: T  ## TODO: Document.
  Formal*[T] = object  ## TODO: Document.
    when IS_RIGID:
      round*: T  ## TODO: Document.
    else:
      flat*, round*: T  ## TODO: Document.
  Partial*[T] = object  ## TODO: Document.
    bulk*, weight*: T  ## TODO: Document.
  Spatial*[T] = object  ## TODO: Document.
    base*, anti*: T  ## TODO: Document.

type Order* = distinct range[0..DIMENSIONS]  ## Define type definition for transwedge order.


func `==`*(a, b: Order): bool {.borrow.}


iterator items*(t: typedesc[Order]): Order =
  ## TODO: Document.
  for i in 0..DIMENSIONS: yield Order(i)



#[ Cell Operations ]#

func len*(cell: BasesSigned): int = cell.count
  ## Count terms of cell.


func `[]`*(cell: BasesSigned, i: int): BasisSigned {.requires: 0 <= i and i < cell.count.} =
  ## Get term of cell by position.
  cell.terms[i]


iterator items*(cell: BasesSigned): BasisSigned =
  ## Yield each term of cell, in order.
  for i in 0..<cell.count: yield cell.terms[i]


# Object has no text of its own in Nimony, so both give that of tuple and of sequence.
func `$`*(term: BasisSigned): string =
  ## Convert signed basis to readable string representation.
  $(basis: term.basis, is_negated: term.is_negated)


func `$`*(cell: BasesSigned): string =
  ## Convert cell to string of its terms, as `seq` of same terms reads.
  var terms: seq[BasisSigned] = @[]
  for term in cell: terms.add(term)
  $terms



const INDEX_LOOSE = "Index a Cayley table by a `Basis`, as in `table[Basis.E1]`."
  ## Name remedy for integer index, which array of Nimony takes whatever its own index is.

func `[]`*[I: SomeInteger](table: Cayley1D; i: I): var BasesSigned {.error: INDEX_LOOSE.}
func `[]`*[I: SomeInteger](table: Cayley2D; i: I): var Cayley1D {.error: INDEX_LOOSE.}
func `[]=`*[I: SomeInteger](table: Cayley1D; i: I; cell: BasesSigned) {.error: INDEX_LOOSE.}
func `[]=`*[I: SomeInteger](table: Cayley2D; i: I; cells: Cayley1D) {.error: INDEX_LOOSE.}
```

## Replace `tests/suites.nim` from `b3dc451c89cd1efa`

```nim
## TODO: Document.
# TODO: Check which tests should be modified for CGA (after full CGA support).

import std/[assertions, math, options, random]

import ./unittest
import ../pga
import ../pga/[digits, multivectors]

randomize(0)


const SAMPLES = 512  ## TODO: Document.

#  TODO: Document.
let ELEMENTS = block:
  var elements = default(array[Basis, Multivector])
  for b in Basis: elements[b] = initElement(b)
  elements

let  #  TODO: Document.
  𝟏 = ELEMENTS[Basis.scalar]  ## TODO: Document.
  𝐞ₙ₋₁ = ELEMENTS[Basis.vectorLast.pred]  ## TODO: Document.
  𝐞ₙ = ELEMENTS[Basis.vectorLast]  ## TODO: Document.
  𝟙 = ELEMENTS[Basis.scalarAnti]  ## TODO: Document.


proc gauss(mu, sigma: float): float =
  ## Sample normal distribution through ratio of uniforms, as `gauss` of Nim does.
  let K = sqrt(2.0 / E)
  var a, b = 0.0
  while true:
    a = rand(1.0)
    b = (2.0 * rand(1.0) - 1.0) * K
    if b * b <= -4.0 * a * a * ln(a): break
  mu + sigma * (b / a)


proc sampleMultivector*(grades: seq[Grade]; mu = 0.0; sigma = 1.0): Multivector =
  ## TODO: Document.
  result = default(Multivector)
  for b in Basis:
    if len(grades) == 0 or b.grade in grades:
      result[b] = Coefficient(gauss(mu, sigma))

let MULTIVECTORS = block:  ## TODO: Document.
  var multivectors = default(array[SAMPLES, Multivector])
  for i in 1..ELEMENTS.len: multivectors[i] = ELEMENTS[Basis(i-1)]
    # First element intentionally 0.
  for i in len(ELEMENTS) + 1 ..< SAMPLES:
    # TODO: Sample likely troublesome values with small probability.
    #   E.g. 0, NaNs, (-)inf, basis elements.

    # Sample kvectors with small probability, otherwise mixed grade.
    #   E.g. vectors (points), bivectors (lines), trivectors (planes), etc.
    let grades = if rand(1.0) > 0.1: @[Grade(rand(DIMENSIONS - 1))] else: @[]
    multivectors[i] = sampleMultivector(grades)
  multivectors


iterator enumerateBasis(): (Basis, lent Multivector) =
  ## TODO: Document.
  for b in Basis: yield (b, ELEMENTS[b])


iterator enumerateBasisPair(): (Basis, Basis, lent Multivector, lent Multivector) =
  ## TODO: Document.
  for b in Basis:
    for c in Basis:
      yield (b, c, ELEMENTS[b], ELEMENTS[c])


iterator sampleMultivectors(
  count: int = SAMPLES,
): (lent Multivector, lent Multivector, lent Multivector) {.sideEffect.} =
  ## TODO: Document.
  const i_max = len(MULTIVECTORS) - 1
  var c = count
  while c > 0:
    yield (MULTIVECTORS[rand(i_max)], MULTIVECTORS[rand(i_max)], MULTIVECTORS[rand(i_max)])
    dec c


# TODO: Add sqrt, abs, div, exp, etc. to library when homogeneous scalars are in.
func sqrt[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline.} =
  ## Find square root of dual number via geometric product, i.e. ⟑√𝐦.
  let
    m_scalars = m.toMultivectorScalars
    s = m_scalars[Basis.scalar]
    t = m_scalars[Basis.scalarAnti]
  result = default(MultivectorScalars)
  if s != 0.0:
    result[Basis.scalar] = s.sqrt
    result[Basis.scalarAnti] = t / (2.0 * s.sqrt)


func sqrtAnti[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline.} =
  ## Find square root of dual number via geometric antiproduct, i.e. ⟇√𝐦.
  let
    m_scalars = m.toMultivectorScalars
    s = m_scalars[Basis.scalar]
    t = m_scalars[Basis.scalarAnti]
  result = default(MultivectorScalars)
  if t != 0.0:
    result[Basis.scalar] = s / (2.0 * t.sqrt)
    result[Basis.scalarAnti] = t.sqrt


func abs(m: Multivector): Multivector {.noinit.} =
  ## Find absolute value of multivector elementwise, i.e. |𝐦|.
  for b in Basis: result[b] = m[b].abs


func negateParity(exponent: int): Coefficient {.requires: exponent >= 0.} =
  ## Raise -1 to power, i.e. (-1)ᵏ, where contract states what `^` asks of its exponent.
  Coefficient(-1^exponent)


func `div`*(m: Multivector, norm: Coefficient): Multivector =
  ## Divide multivector by scalar norm magnitude.
  ##   No-op if `norm` magnitude is 0.
  result = m
  if abs(norm) <= TOLERANCE_ABS: return
  for b in Basis:
    result[b] = m[b] / norm


func `div`*(m: Multivector, norm: MultivectorScalars): Multivector =
  ## Divide multivector by bulk xor weight norm magnitude.
  ##   I.e. 𝐦 / `norm` = 𝐦 / (‖𝐧‖𝟏 + ‖𝐧‖𝟙).
  ##   `norm` should have singular non-zero value at either 𝟏 or 𝟙.
  ##   No-op if `norm`'s magnitude is 0.
  let
    s = norm[Basis.scalar]
    t = norm[Basis.scalarAnti]
  assert s == 0.0 or t == 0.0, "Provide bulk xor weight norm, not geometric norm; got `" &
    $norm.toMultivector & "`."
  m div (s + t)



suite "Internal":
  test "`$`(b: BasisDigits): string":
    let
      a = $BasisDigits("")
      b = $BasisDigits("1")
      c = $BasisDigits("412")
    check a == ""
    check b == "1"
    check c == "412"


  test "`$`(m: Multivector): string":
    let 𝐞₁ = initElement(Basis.scalar.succ)
    check $𝟏 == "𝟏"
    check $𝐞₁ == "𝐞₁"
    check $(𝟏 + 𝐞₁) == "𝟏 + 𝐞₁"


  test "toBasisName(b: BasisDigits): string":
    let
      a = BasisDigits("").toBasisName
      b = BasisDigits("1").toBasisName
      c = BasisDigits("412").toBasisName
    check a == "S"
    check b == "E1"
    check c == "E412"



suite "Chapter 2":
  test "Equation 2.1":
    for b, 𝐮 in enumerateBasis():
      if b.grade == Grade.vector:
        check 𝐮 ∧ 𝐮 =~ 0


  test "Equation 2.2-4":
    for b, c, 𝐮, 𝐯 in enumerateBasisPair():
      if b.grade == Grade.vector and c.grade == Grade.vector:
        check (𝐮 + 𝐯) ∧ (𝐮 + 𝐯) =~ 0  # 2.2a
        check (𝐮 ∧ 𝐮) + (𝐮 ∧ 𝐯) + (𝐯 ∧ 𝐮) + (𝐯 ∧ 𝐯) =~ 0  # 2.2b
        check (𝐮 ∧ 𝐯) + (𝐯 ∧ 𝐮) =~ 0  # 2.3
        check 𝐮 ∧ 𝐯 =~ -(𝐯 ∧ 𝐮)  # 2.4


  test "Equation X.X":
    for b, 𝐮 in enumerateBasis():
      if b == Basis.scalar:
        check 𝐮 ∧ 𝐮 =~ 𝟏
      elif b == Basis.scalarAnti:
        check 𝐮 ∨ 𝐮 =~ 𝟙
      else:
        check 𝐮 ∧ 𝐮 =~ 0
        check 𝐮 ∨ 𝐮 =~ 0


  test "Equation 2.13":
    var 𝐦 = ELEMENTS[Basis.scalar.succ]  # `1'e1`
    for b in Basis:
      if b.grade == Grade.vector and b != Basis.scalar.succ:
        𝐦 = 𝐦 ∧ ELEMENTS[b]  # `1'e1 ∧ 1'e2 ∧ ... ∧ 1'en`

    # Handle special case due to Lengyel's choice of basis order.
    let scalar_anti_signed = when DIMENSIONS != 3: 𝟙 else: -𝟙

    check 𝐦 =~ scalar_anti_signed


  test "Equation 2.16":
    for b, _ in enumerateBasis():
      check int(b.grade) + int(b.gradeAnti) == DIMENSIONS
      check b.grade >= Grade.low and b.grade <= Grade.high
      check b.gradeAnti >= GradeAnti.low and b.gradeAnti <= GradeAnti.high


  test "Equation 2.17":
    for b, c, 𝐮, 𝐯 in enumerateBasisPair():
      let grade_expect = b.grade + c.grade
      if int(grade_expect) in 0..DIMENSIONS:
        check (𝐮 ∧ 𝐯){grade_expect} =~ 𝐮 ∧ 𝐯
      else:
        check 𝐮 ∧ 𝐯 =~ 0


  test "Equation 2.18":
    for b, c, 𝐮, 𝐯 in enumerateBasisPair():
      let sign = negateParity(int(b.grade) * int(c.grade))
      check 𝐮 ∧ 𝐯 =~ sign ∧ (𝐯 ∧ 𝐮)


  test "Equation 2.19-20":
    for _, 𝐮 in enumerateBasis():
      check 𝐮 ∧ /𝐮 =~ 𝟙  # 2.19
      check \𝐮 ∧ 𝐮 =~ 𝟙  # 2.20


  test "Equation 2.21":
    for b, 𝐮 in enumerateBasis():
      var 𝐮̅ = /𝐮
      for c in Basis:
        𝐮̅[c] = negateParity(int(b.grade) * int(b.gradeAnti)) * 𝐮̅[c]
      check \𝐮 =~ 𝐮̅


  test "Equation 2.22-23":
    for b, 𝐮 in enumerateBasis():
      check \(/𝐮) =~ 𝐮  # 2.22a
      check /(\𝐮) =~ 𝐮  # 2.22b
      check /(/𝐮) =~ \(\𝐮)  # 2.23a
      check /(/𝐮) =~ negateParity(int(b.grade) * int(b.gradeAnti)) ∧ 𝐮  # 2.23b


  test "Equation 2.24":
    let 𝑠 = Coefficient(123.0)
    for 𝐦, 𝐧, _ in sampleMultivectors():
      check /(𝑠 ∧ 𝐦) =~ 𝑠 ∧ /𝐦  # 2.24a
      check /(𝐦 + 𝐧) =~ /𝐦 + /𝐧  # 2.24b


  test "Equation 2.25-27":
    for _, _, 𝐮, 𝐯 in enumerateBasisPair():
      check 𝐮 ∨ 𝐯 =~ \(/𝐮 ∧ /𝐯)  # 2.25
      check /(𝐮 ∨ 𝐯) =~ /𝐮 ∧ /𝐯  # 2.26a
      check \(𝐮 ∨ 𝐯) =~ \𝐮 ∧ \𝐯  # 2.26b
      check /(𝐮 ∧ 𝐯) =~ /𝐮 ∨ /𝐯  # 2.27a
      check \(𝐮 ∧ 𝐯) =~ \𝐮 ∨ \𝐯  # 2.27b


  test "Equation 2.28":
    var 𝐦 = /ELEMENTS[Basis.scalar.succ]  # `1'e1`
    for b in Basis:
      if b.grade == Grade.vector and b != Basis.scalar.succ:
        𝐦 = 𝐦 ∨ /ELEMENTS[b]  # `1'e1 ∨ 1'e2 ∨ ... ∨ 1'en`

    # Handle special case due to Lengyel's choice of basis order.
    let scalar = when DIMENSIONS != 3: 𝟏 else: -𝟏

    check 𝐦 =~ scalar


  test "Equation 2.29-30":
    for b, c, 𝐮, 𝐯 in enumerateBasisPair():
      if 𝐮.isMixed or 𝐯.isMixed: continue
      let u_vee_v = 𝐮 ∨ 𝐯
      if u_vee_v =~ 0: continue
      check u_vee_v.gradeAnti.get == 𝐮.gradeAnti.get + 𝐯.gradeAnti.get  # 2.29
      check u_vee_v.grade.get == 𝐮.grade.get + 𝐯.grade.get - Grade.high  # 2.30


  test "Equation 2.31":
    for b, c, 𝐮, 𝐯 in enumerateBasisPair():
      if b.gradeAnti == GradeAnti.vectorAnti and c.gradeAnti == GradeAnti.vectorAnti:
        check 𝐮 ∨ 𝐯 =~ -(𝐯 ∨ 𝐮)


  test "Equation 2.32":
    for b, c, 𝐮, 𝐯 in enumerateBasisPair():
      let sign = negateParity(int(b.gradeAnti) * int(c.gradeAnti))
      check 𝐮 ∨ 𝐯 =~ sign ∧ (𝐯 ∨ 𝐮)


  test "Equation 2.68-70":
    for 𝐦, 𝐧, _ in sampleMultivectors():
      when IS_RIGID:
        check (∙𝐦 + ∘𝐦) ∧ (∙𝐧 + ∘𝐧) =~ 𝐦 ∧ 𝐧  # 2.68
        check (∙𝐦 ∧ ∙𝐧) + (∙𝐦 ∧ ∘𝐧) + (∘𝐦 ∧ ∙𝐧) =~ (𝐦 ∧ 𝐧)  # 2.69
        check ∙𝐦 ∧ ∙𝐧 =~ ∙(𝐦 ∧ 𝐧)  # 2.70a
        check (∙𝐦 ∧ ∘𝐧) + (∘𝐦 ∧ ∙𝐧) =~ ∘(𝐦 ∧ 𝐧)  # 2.70b

      when IS_CONFORMAL:
        check (∙𝐦 + ∘𝐦 + ■𝐦 + □𝐦) ∧ (∙𝐧 + ∘𝐧 + ■𝐧 + □𝐧) =~ 𝐦 ∧ 𝐧  # 2.68
        check 𝐦 ∧ 𝐧 =~ (
          (∙𝐦 ∧ ∙𝐧) + (∙𝐦 ∧ ∘𝐧) + (∙𝐦 ∧ ■𝐧) + (∙𝐦 ∧ □𝐧) + (∘𝐦 ∧ ∙𝐧) +
          (∘𝐦 ∧ ∘𝐧) + (∘𝐦 ∧ ■𝐧) + (∘𝐦 ∧ □𝐧) + (■𝐦 ∧ ∙𝐧) + (■𝐦 ∧ ∘𝐧) +
          (■𝐦 ∧ ■𝐧) + (■𝐦 ∧ □𝐧) + (□𝐦 ∧ ∙𝐧) + (□𝐦 ∧ ∘𝐧) + (□𝐦 ∧ ■𝐧) +
          (□𝐦 ∧ □𝐧)
        )  # 2.69
        check ∙𝐦 ∧ ∙𝐧 =~ ∙(𝐦 ∧ 𝐧)  # 2.70a
        # TODO: Find out how other parts should distribute (2.70b/c/d).


  test "Equation 2.71-72":
    for 𝐦, 𝐧, _ in sampleMultivectors():
      when IS_RIGID:
        check (∙𝐦 + ∘𝐦) ∨ (∙𝐧 + ∘𝐧) =~ 𝐦 ∨ 𝐧  # 2.71a
        check (∙𝐦 ∨ ∘𝐧) + (∘𝐦 ∨ ∙𝐧) + (∘𝐦 ∨ ∘𝐧) =~ 𝐦 ∨ 𝐧  # 2.71b
        check (∙𝐦 ∨ ∘𝐧) + (∘𝐦 ∨ ∙𝐧) =~ ∙(𝐦 ∨ 𝐧)  # 2.72a
        check ∘𝐦 ∨ ∘𝐧 =~ ∘(𝐦 ∨ 𝐧)  # 2.72b

      when IS_CONFORMAL:
        check (∙𝐦 + ∘𝐦 + ■𝐦 + □𝐦) ∨ (∙𝐧 + ∘𝐧 + ■𝐧 + □𝐧) =~ 𝐦 ∨ 𝐧  # 2.71a
        check 𝐦 ∨ 𝐧 =~ (
          (∙𝐦 ∨ ∙𝐧) + (∙𝐦 ∨ ∘𝐧) + (∙𝐦 ∨ ■𝐧) + (∙𝐦 ∨ □𝐧) + (∘𝐦 ∨ ∙𝐧) +
          (∘𝐦 ∨ ∘𝐧) + (∘𝐦 ∨ ■𝐧) + (∘𝐦 ∨ □𝐧) + (■𝐦 ∨ ∙𝐧) + (■𝐦 ∨ ∘𝐧) +
          (■𝐦 ∨ ■𝐧) + (■𝐦 ∨ □𝐧) + (□𝐦 ∨ ∙𝐧) + (□𝐦 ∨ ∘𝐧) + (□𝐦 ∨ ■𝐧) +
          (□𝐦 ∨ □𝐧)
        )  # 2.69
        check □𝐦 ∨ □𝐧 =~ □(𝐦 ∨ 𝐧)  # 2.70a
      # TODO: Find out how other parts should distribute (2.70a/b/c/d).


  test "Equation 2.73":
    let horizon = when IS_RIGID: 𝐞ₙ else: 𝐞ₙ₋₁
    for 𝐦, _, _ in sampleMultivectors():
      check ⊖𝐦 =~ 𝐦 ∨ /horizon


  test "Equation 2.76":
    for 𝐦, 𝐧, _ in sampleMultivectors():
      check 𝐦 ∘ 𝐧 =~ /(\𝐦 ∙ \𝐧)


  test "Equation 2.87-89":
    when IS_RIGID:
      for 𝐦, _, _ in sampleMultivectors():
        check |∙𝐦 =~ sqrt(𝐦 ∙ 𝐦)  # 2.87
        check |∘𝐦 =~ sqrtAnti(𝐦 ∘ 𝐦)  # 2.88
        check ^𝐦 =~ 𝐦 div |∘𝐦  # 2.89a
        check ^𝐦 =~ 𝐦 div sqrtAnti(𝐦 ∘ 𝐦)  # 2.89b

    when IS_CONFORMAL: skip()


  test "Equation 2.90-94":
    when IS_RIGID:
      for 𝐦, _, _ in sampleMultivectors():
        let
          𝐬 = (|𝐦)[Basis.scalar]
          𝑡 = (|𝐦)[Basis.scalarAnti]
        check |𝐦 =~ |∙𝐦 + |∘𝐦  # 2.90a
        check |𝐦 =~ sqrt(𝐦 ∙ 𝐦) + sqrtAnti(𝐦 ∘ 𝐦)  # 2.90b
        if 𝑡 != 0:
          check ^toMultivector(|𝐦) =~ initElement(Basis.scalar, 𝐬 / 𝑡) + 𝟙  # 2.94

    when IS_CONFORMAL: skip()


  test "Equation 2.97-98":
    when IS_RIGID:
      for 𝐦, 𝐧, _ in sampleMultivectors():
        let
          distance_a = toMultivector(|∙(⊖(𝐦 ∧ 𝐧))) div |∙(⊖𝐦 ∧ ⊖𝐧)
          distance_b = |∙(⊖(𝐦 ∧ 𝐧)) + |∘(𝐦 ∧ ⊖𝐧)
          distance_b_unitized = (^distance_b.toMultivector){Grade.scalar}
        check distance_a =~ distance_b_unitized

    when IS_CONFORMAL: skip()


  test "Equation 2.99":
    when IS_RIGID:
      for 𝐦, 𝐧, _ in sampleMultivectors():
        if 𝐦.grade.isNone or 𝐧.grade.isNone: continue
        if 𝐦.grade.get + 𝐧.grade.get != Grade.high: continue
        let
          distance_a = (𝐦 ∨ 𝐧) + toMultivector(|∘(𝐦 ∧ ⊖𝐧))
          distance_b = |∙(⊖(𝐦 ∧ 𝐧)) + |∘(𝐦 ∧ ⊖𝐧)
        check abs(^distance_a) =~ ^distance_b.toMultivector

    when IS_CONFORMAL: skip()


  test "Equation 2.103":
    when IS_RIGID:
      for 𝐦, _, _ in sampleMultivectors():
        check ★𝐦 =~ /(∙𝐦)  # 2.103a
        check ☆𝐦 =~ /(∘𝐦)  # 2.103b

    when IS_CONFORMAL: skip()


  test "Equation 2.107-109":
    for 𝐦, 𝐧, _ in sampleMultivectors():
      check ★(𝐦 ∧ 𝐧) =~ ★𝐦 ∨ ★𝐧  # 2.107
      check ☆(𝐦 ∨ 𝐧) =~ ☆𝐦 ∧ ☆𝐧  # 2.109


  test "Equation 2.119-120":
    for 𝐦, 𝐧, _ in sampleMultivectors():
      if 𝐦.grade.isNone or 𝐧.grade.isNone: continue
      let (grade_𝐦, grade_𝐧) = (𝐦.grade.get, 𝐧.grade.get)
      if grade_𝐦 != grade_𝐧: continue
      check 𝐦 ∨ ★𝐧 =~ 𝐦 ∙ 𝐧  # 2.119
      check 𝐦 ∨ ☆𝐧 =~ (𝐦 ∘ 𝐧) ∨ 𝟏  # 2.120


  test "Equation 2.121":
    for 𝐦, 𝐧, 𝐨 in sampleMultivectors():
      check 𝐦 ∨ ★(𝐧 ∧ 𝐨) =~ 𝐦 ∨ ★𝐧 ∨ ★𝐨


  test "Equation 2.122":
    for 𝐦, 𝐧, 𝐨 in sampleMultivectors():
      if 𝐦.grade.isNone or 𝐧.grade.isNone or 𝐨.grade.isNone: continue
      let (grade_𝐦, grade_𝐧, grade_𝐨) = (𝐦.grade.get, 𝐧.grade.get, 𝐨.grade.get)
      if grade_𝐦 - grade_𝐧 != grade_𝐨: continue
      check (𝐦 ∨★ 𝐧) ∙ 𝐨 =~ 𝐦 ∨ ★𝐧 ∨ ★𝐨  # 2.122a
      check (𝐦 ∨★ 𝐧) ∙ 𝐨 =~ 𝐦 ∨ ★(𝐧 ∧ 𝐨)  # 2.122b


  test "Equation 2.123":
    for 𝐦, 𝐧, 𝐨 in sampleMultivectors():
      if 𝐦.grade.isNone or 𝐧.grade.isNone or 𝐨.grade.isNone: continue
      let (grade_𝐦, grade_𝐧, grade_𝐨) = (𝐦.grade.get, 𝐧.grade.get, 𝐨.grade.get)
      if grade_𝐦 != grade_𝐧 + grade_𝐨: continue
      check (𝐦 ∨★ 𝐧) ∙ 𝐨 =~ 𝐦 ∙ (𝐧 ∧ 𝐨)

  test "TODO: Add remaining chapter 2 tests":
    skip()



suite "Chapter 3":
  test "TODO: Add remaining chapter 3 tests":
    skip()



suite "Chapter 4":
  test "Equation 4.45":
    skip()
    # TODO: Implement correct versions of dual number operators.
    # when IS_RIGID: skip()
    # when IS_CONFORMAL:
    #   for 𝐦, 𝐧, 𝐨 in sampleMultivectors():
    #     if not(|⊘𝐦 =~ sqrtAnti(𝐦 ∘ 𝐦)):
    #       Echo &"{𝐦=}, {𝐦 ∘ 𝐦=}, {|⊘𝐦=}, {`|⊘²`(𝐦)=}, {sqrtAnti(𝐦 ∘ 𝐦)=}".
    #     check |⊘𝐦 =~ sqrtAnti(𝐦 ∘ 𝐦)


  test "TODO: Add remaining chapter 4 tests":
    skip()



suite "Chapter 5":
  test "TODO: Add remaining chapter 5 tests":
    skip()



func unite(a, b: Bases): set[Basis] = a.bases + b.bases
  ## Unite two sets of bases, as reference for union that plugin writes.


proc sampleOf[B: static Bases](): MultivectorOf[B] =
  ## Sample multivector over bases `B` alone.
  result = default(MultivectorOf[B])
  for b in B: result[b] = Coefficient(gauss(0.0, 1.0))


func basesType[B: static Bases](m: MultivectorOf[B]): Bases = B
  ## Read bases of type of multivector.


func coefficientOr[B: static Bases](m: MultivectorOf[B], b: Basis): Coefficient =
  ## Read coefficient of basis, or zero where type lacks it.
  if b in B: m[b] else: 0.0


func isRestored[B: static Bases](m: MultivectorOf[B]): bool = m + m - m =~ m
  ## Compare sum with its operand in generic routine, which builds only where sum keeps type.


template checkUnion(a, b: untyped) {.untyped.} =
  ## Check sum and difference of samples over `a` and `b` hold exact union, exact at each basis.
  for _ in 0..<SAMPLES:
    let
      m = sampleOf[static(a)]()
      n = sampleOf[static(b)]()
      sum = m + n
      difference = m - n
    check basesType(sum).bases == unite(a, b)
    check typeof(difference) is typeof(sum)
    for basis in Basis:
      let (x, y) = (m.coefficientOr(basis), n.coefficientOr(basis))
      check sum.coefficientOr(basis) == x + y
      check difference.coefficientOr(basis) == x - y


template checkNamed(a, b, R: untyped) {.untyped.} =
  ## Check sum of samples over `a` and `b` has named type `R`.
  check typeof(sampleOf[static(a)]() + sampleOf[static(b)]()) is R
  checkUnion(a, b)


template checkScaled(a: untyped) {.untyped.} =
  ## Check sums and differences of scalar and sample over `a` hold `a` and scalar, exact.
  for _ in 0..<SAMPLES:
    let
      m = sampleOf[static(a)]()
      s = Coefficient(gauss(0.0, 1.0))  # Round as library does, so 32-bit reference stays exact.
    check basesType(s + m).bases == unite(SETS.scalar, a)
    check typeof(m + s) is typeof(s + m)
    check typeof(s - m) is typeof(s + m)
    check typeof(m - s) is typeof(s + m)
    for basis in Basis:
      let (x, t) = (m.coefficientOr(basis), if basis == Basis.scalar: s else: 0.0)
      check (s + m).coefficientOr(basis) == t + x
      check (m + s).coefficientOr(basis) == x + t
      check (s - m).coefficientOr(basis) == t - x
      check (m - s).coefficientOr(basis) == x - t


template checkNegated(a: untyped) {.untyped.} =
  ## Check negation of samples over `a` keeps type, exact at each basis.
  for _ in 0..<SAMPLES:
    let m = sampleOf[static(a)]()
    check typeof(-m) is typeof(m)
    for basis in a: check (-m)[basis] == -m[basis]


template VECTORS: Bases = SETS_NAMED.by_grade[Grade(1)]  ## Alias bases of vectors.
template BIVECTORS: Bases = SETS_NAMED.by_grade[Grade(2)]  ## Alias bases of bivectors.

type BasesSampled = object
  ## Define sets of bases that tests name beside `SETS_NAMED`.
  scalar*, scalar_anti*, vector_first*, vectors_first*, scattered*: Bases

const SETS = BasesSampled(  # One constant, since each one runs program of its own.
  scalar: toBases({Basis.scalar}),
  scalar_anti: toBases({Basis.scalarAnti}),
  vector_first: toBases({Basis.scalar.succ}),
  vectors_first: toBases({Basis.scalar.succ, Basis.scalar.succ.succ}),
  scattered: toBases({Basis.scalar.succ, Basis.scalarAnti}),
)



suite "Arithmetic":
  test "`+`, `-`(m, n: MultivectorOf[B]): keep type of both, exact at each basis":
    checkNamed(SETS_NAMED.all, SETS_NAMED.all, Multivector)
    checkNamed(VECTORS, VECTORS, Multivector1)
    checkNamed(SETS_NAMED.even, SETS_NAMED.even, MultivectorEven)
    checkNamed(SETS_NAMED.odd, SETS_NAMED.odd, MultivectorOdd)
    checkNamed(SETS.scattered, SETS.scattered, MultivectorOf[static(SETS.scattered)])


  test "`+`, `-`(m: MultivectorOf[A], n: MultivectorOf[B]): take named type of exact union":
    checkNamed(SETS.scalar, SETS.scalar_anti, MultivectorScalars)
    checkNamed(VECTORS, SETS_NAMED.odd, MultivectorOdd)
    checkNamed(SETS.vectors_first, VECTORS, Multivector1)
    checkNamed(SETS_NAMED.odd, SETS_NAMED.even, Multivector)


  test "`+`, `-`(m: MultivectorOf[A], n: MultivectorOf[B]): else take exact union":
    checkUnion(SETS.scalar, VECTORS)
    checkUnion(SETS.scalar, BIVECTORS)
    checkUnion(VECTORS, BIVECTORS)
    checkUnion(SETS.vector_first, SETS.vectors_first)
    checkUnion(SETS.scalar, SETS.scattered)


  test "`+`, `-`(m: MultivectorOf[A], n: MultivectorOf[B]): give one type in either order":
    let
      s = sampleOf[static(SETS.scalar)]()
      v = sampleOf[static(VECTORS)]()
      w = sampleOf[static(SETS.scattered)]()
    check typeof(s + v) is typeof(v + s)
    check typeof(s - v) is typeof(v - s)
    check typeof(w + v) is typeof(v + w)


  test "`+`, `-`(s: Coefficient, m: MultivectorOf[B]): hold bases of 𝐦 and scalar, exact":
    checkScaled(SETS_NAMED.all)
    checkScaled(VECTORS)
    checkScaled(SETS_NAMED.even)
    checkScaled(SETS.scattered)
    checkScaled(SETS.scalar)


  test "`+`(m, n: MultivectorOf[B]): keep type inside generic routine":
    for _ in 0..<SAMPLES:
      check isRestored(sampleOf[static(SETS.scattered)]())


  test "`-`(m: MultivectorOf[B]): keep type, exact at each basis":
    checkNegated(SETS.scattered)
    checkNegated(VECTORS)
```

## Add `tests/unittest.nim`

```nim
## Provide part of `std/unittest` that suite uses, since Nimony has no such module yet.
##
## Suite and test print as they run, and program ends with exit code 1 where any check failed.

import std/[exitprocs, syncio]

{.feature: "assumeSync".}

var
  checks_failed = 0  ## Count failed checks of current test.
  checks_passed = 0  ## Count passed checks of current test.
  is_skipped = false  ## Note whether current test skipped.


proc startSuite*(name: string) = echo "[Suite] ", name
  ## Print name of suite.


proc startTest*() =
  ## Forget outcome of test before.
  checks_failed = 0
  checks_passed = 0
  is_skipped = false


proc finishTest*(name: string) =
  ## Print outcome of test with its count of checks, and have program fail where one failed.
  if checks_failed > 0: setProgramResult(1)
  let state = if checks_failed > 0: "FAILED" elif is_skipped: "SKIPPED" else: "OK"
  echo "  [", state, "] ", name, " (", checks_passed, ")"


proc recordCheck*(is_passed: bool; expression: string) =
  ## Count check, and print its expression where it fails first.
  if is_passed: inc checks_passed
  else:
    if checks_failed == 0: echo "    Check failed: ", expression
    inc checks_failed


proc skip*() = is_skipped = true
  ## Mark current test as skipped.


template suite*(name: string; body: untyped) {.untyped.} =
  ## Group tests under one name.
  startSuite(name)
  body


template test*(name: string; body: untyped) {.untyped.} =
  ## Run test in scope of its own.
  startTest()
  block:
    body
  finishTest(name)


template check*(condition: untyped) {.untyped.} =
  ## Check condition, and go on where it fails.
  recordCheck(condition, astToStr(condition))
```

## Replace `tests/cga3d/test_cga3d.nim` from `6938a17df2823dba`

```nim
discard """
action: run
cmd: "nimony c -r $options $file"
matrix: "-d:pga.dimensions=3 -d:pga.is_conformal=true"
"""

include "../suites.nim"
```

## Replace `tests/cga4d/test_cga4d.nim` from `cbfbaaf3b2803b78`

```nim
discard """
action: run
cmd: "nimony c -r $options $file"
matrix: "-d:pga.dimensions=4 -d:pga.is_conformal=true"
"""

include "../suites.nim"
```

## Replace `tests/cga5d/test_cga5d.nim` from `cb8da34a3e0c5657`

```nim
discard """
action: run
cmd: "nimony c -r $options $file"
matrix: "-d:pga.dimensions=5 -d:pga.is_conformal=true"
"""

include "../suites.nim"
```

## Replace `tests/cga6d/test_cga6d.nim` from `beb122c1e1b5518e`

```nim
discard """
action: run
cmd: "nimony c -r $options $file"
matrix: "-d:pga.dimensions=6 -d:pga.is_conformal=true"
"""

include "../suites.nim"
```

## Add `tests/refused/basis_missing.nim`

```nim
## Check build refuses basis that type of multivector lacks, at line that names it.
import pga

var v = default(MultivectorOf[static toBases({Basis.E1, Basis.E4})])
v[Basis.E12] = 1.0
```

## Add `tests/refused/comparison_exact.nim`

```nim
## Check build refuses exact comparison of multivectors.
import pga

discard 1.0.e1 == 1.0.e2
```

## Add `tests/refused/grade_missing.nim`

```nim
## Check build refuses grade past highest one.
import pga

discard 1.0.e1{Grade(7)}
```

## Add `tests/refused/index_cell.nim`

```nim
## Check build refuses constant index past terms of cell.
import pga
import pga/tables

const CELL = BasesSigned(terms: [BasisSigned(basis: Basis.E1, is_negated: false)], count: 1)
discard CELL[1]
```

## Add `tests/refused/index_integer.nim`

```nim
## Check build refuses integer as index of Cayley table.
import pga

discard CAYLEYS_WEDGE.base[1]
```

## Replace `tests/rga2d/test_rga2d.nim` from `9db27779dfb6331c`

```nim
discard """
action: run
cmd: "nimony c -r $options $file"
matrix: "-d:pga.dimensions=2 -d:pga.is_conformal=false"
"""

include "../suites.nim"
```

## Replace `tests/rga3d/test_rga3d.nim` from `e99f2cb038d4b093`

```nim
discard """
action: run
cmd: "nimony c -r $options $file"
matrix: "-d:pga.dimensions=3 -d:pga.is_conformal=false"
"""

include "../suites.nim"
```

## Replace `tests/rga4d/test_rga4d.nim` from `00334c9d4cfa5c11`

```nim
discard """
action: run
cmd: "nimony c -r $options $file"
matrix: "-d:pga.dimensions=4 -d:pga.is_conformal=false"
"""

include "../suites.nim"
```

## Replace `tests/rga5d/test_rga5d.nim` from `ec90e59a28aa37d6`

```nim
discard """
action: run
cmd: "nimony c -r $options $file"
matrix: "-d:pga.dimensions=5 -d:pga.is_conformal=false"
"""

include "../suites.nim"
```

## Replace `tests/rga6d/test_rga6d.nim` from `48bb7f48e62b0346`

```nim
discard """
action: run
cmd: "nimony c -r $options $file"
matrix: "-d:pga.dimensions=6 -d:pga.is_conformal=false"
"""

include "../suites.nim"
```
