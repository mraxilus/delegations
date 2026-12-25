# Return each alias's result without a copy on the JS backend

At pin, `pga.nim` gives each operator a named alias, as `func unitize*(m) = ^m`. On the JS backend,
such a function builds a second result, and copies the result of its operator into it. So each call
of an alias makes one more multivector than its operator does, and one copy.

This change adds one macro, `forwardResult`, to `pga/emitters.nim`. As a pragma on an alias, it
makes the function return the result of its operator itself on the JS backend. On the C backend it
leaves the alias as written, so the C of each alias is that of pin.

Each alias stays a function of the same name, parameters and result type. `selectElement` gives one
number, which costs no copy, so it takes no pragma. `normCenter` takes none too, since it is
declared to fail with its TODO.

## Edit `pga/emitters.nim`

```nim
func emitMultivectorOf*(bases: set[Basis]): NimNode {.compileTime.} =
  ## Emit AST of `MultivectorOf` from presecibed set of bases.
  var elements = newNimNode(nnkCurly)
  for b in bases:
    elements.add nnkDotExpr.newTree(ident"Basis", ident($b))
  nnkBracketExpr.newTree(ident"MultivectorOf", elements)
```

```nim
func emitMultivectorOf*(bases: set[Basis]): NimNode {.compileTime.} =
  ## Emit AST of `MultivectorOf` from presecibed set of bases.
  var elements = newNimNode(nnkCurly)
  for b in bases:
    elements.add nnkDotExpr.newTree(ident"Basis", ident($b))
  nnkBracketExpr.newTree(ident"MultivectorOf", elements)


macro forwardResult*(alias: untyped): untyped =
  ## Return result of operator from alias itself on JS backend; leave alias as written on C.
  ##   JS backend of Nim builds second result for alias, and copies result of operator into it.
  ##     `asmNoStackFrame` drops second result, and `emit` returns first one.
  ##     No Nim source reaches either, so one word of JS stands here.
  ##   Alias then returns value that its body names, so its body is call of one operator alone.
  ##     Each operator of library builds its result, so no caller shares value with operand.
  ##       No build checks that, since guard reads form of body, and not what operator returns.
  ##     Any other body could return operand, or lose statement on JS, so it fails on each backend.
  ##   Compile time runs no JS, so alias assigns its result there.
  ##   Cost: alias leaves trace that Nim prints on JS backend; its operator stays there.
  let statements = if alias.body.kind == nnkStmtList: alias.body else: newStmtList(alias.body)
  var operation = newEmptyNode()
  for statement in statements:
    if statement.kind == nnkCommentStmt: continue
    if operation.kind != nnkEmpty or statement.kind notin {nnkCurlyExpr, nnkInfix, nnkPrefix}:
      error("Body of alias calls one operator, and holds no more; got `" & statement.repr & "`.",
        statement)
    operation = statement

  # Return value on JS alone; typing it first converts as assignment to result does.
  result = alias
  when defined(js):
    result.addPragma ident"asmNoStackFrame"
    result.body = quote do:
      when nimvm: result = `operation`
      else:
        let value: typeof(result) = `operation`
        {.emit: ["return ", value, ";"].}
```

## Edit `pga.nim`

```nim
##     Alias' documentation should specify what operator means/represents/how it's used.
```

```nim
##     Alias' documentation should specify what operator means/represents/how it's used.
##   Each alias of operator that builds multivector takes pragma `forwardResult`.
##     Without it, JS backend builds second result at each call, and copies first into it.
```

## Edit `pga.nim`

```nim
import ./pga/[algebra, cayleys, multivectors, operators]
```

```nim
import ./pga/[algebra, cayleys, emitters, multivectors, operators]
```

## Edit `pga.nim`

```nim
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
```

```nim
func selectGrade*(m: Multivector, g: Grade): Multivector {.forwardResult, inline.} = m{g}
  ## Select grade-vector part from multivector.

func selectGradeAnti*(m: Multivector, g: GradeAnti): Multivector {.forwardResult, inline.} = m{g}
  ## Select antigrade-vector part from multivector.

when IS_RIGID:
  func bulk*(m: Multivector): Multivector {.forwardResult, inline.} = ∙m
    ## Extract bulk of multivector.
    ##   Bulk contains object's position.

  func weight*(m: Multivector): Multivector {.forwardResult, inline.} = ∘m
    ## Extract weight of multivector.
    ##   Weight contains object's attitude and orientation.
    ##   Where weight is 0, object is contained by (N-1)D object at infinity.

when IS_CONFORMAL:
  func bulkFlat*(m: Multivector): Multivector {.forwardResult, inline.} = ■m
    ## Extract flat bulk of multivector.
    ##   Bulk contains object's position.

  func bulkRound*(m: Multivector): Multivector {.forwardResult, inline.} = ∙m
    ## Extract round bulk of multivector.
    ##   Bulk contains object's position.

  func weightFlat*(m: Multivector): Multivector {.forwardResult, inline.} = □m
    ## Extract flat weight of multivector.
    ##   Weight contains object's attitude and orientation.

  func weightRound*(m: Multivector): Multivector {.forwardResult, inline.} = ∘m
    ## Extract round weight of multivector.
    ##   Weight contains object's attitude and orientation.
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
```

```nim
func norm*(m: Multivector): MultivectorScalars {.forwardResult, inline.} = |m
  ## Get geometric norm of multivector as distance from origin.

func normalizeBulk*(m: Multivector): Multivector {.forwardResult, inline.} = ^∙m
  ## Normalize multivector so bulk norm has unit scalar magnitude (𝟏).

func normalizeWeight*(m: Multivector): Multivector {.forwardResult, inline.} = ^∘m
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. |𝐦|∘ = 𝟙.

func unitize*(m: Multivector): Multivector {.forwardResult, inline.} = ^m
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. 𝐦̂ = 𝐦 / ‖𝐦‖∘.
  ##   Shorthand for weight normalization, i.e. weight has magnitude of one.
  ##   Projects higher-dimensional representations of objects into Eucledian space.
  ##     By scaling weight of 𝐦 to unit magnitude.

when IS_RIGID:
  func normBulk*(m: Multivector): MultivectorScalars {.forwardResult, inline.} = |∙m
    ## Get bulk norm of multivector as size of bulk components.

  func normWeight*(m: Multivector): MultivectorScalars {.forwardResult, inline.} = |∘m
    ## Get weight norm of multivector as size of weight components.
    ##   Interpreted as collective magnitude of components that extend in direction of eₙ.

when IS_CONFORMAL:
  func normBulkRound*(m: Multivector): MultivectorScalars {.forwardResult, inline.} = |∙m
    ## Get round bulk norm of multivector as size of round bulk components.

  func normWeightRound*(m: Multivector): MultivectorScalars {.forwardResult, inline.} = |∘m
    ## Get round weight norm of multivector as size of round weight components.

  func normBulkFlat*(m: Multivector): MultivectorScalars {.forwardResult, inline.} = |■m
    ## Get flat bulk norm of multivector as size of flat bulk components.

  func normWeightFlat*(m: Multivector): MultivectorScalars {.forwardResult, inline.} = |□m
    ## Get flat weight norm of multivector as size of flat weight components.

  func normCenter*(m: Multivector): MultivectorScalars {.inline, error: "TODO:  |⊙m".}
    ## Get center norm of multivector.

  func normRadius*(m: Multivector): MultivectorScalars {.forwardResult, inline.} = |⊘m
    ## Get radius norm of multivector.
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
```

```nim
func attitude*(m: Multivector): Multivector {.forwardResult, inline.} = ⊖m
  ## Get attitude of multivector as intersection with horizon.

when IS_RIGID:
  func support*(m: Multivector): Multivector {.forwardResult, inline.} = ∩m
    ## Perform orthogonal projection of origin (i.e. eₙ) onto multivector.

  func supportAnti*(m: Multivector): Multivector {.forwardResult, inline.} = ∪m
    ## Perform orthogonal projection of horizon (i.e. e̅ₙ) onto multivector.

when IS_CONFORMAL:
  func carrier*(m: Multivector): Multivector {.forwardResult, inline.} = ⊟m
    ## Get carrier of multivector as lowest dimensional flat object containing it, i.e. 𝐦 ∧ eₙ.
    ##   Has effect of annihilating flat part of multivector as eₙ ∧ eₙ = 0.
    ##   Also adds eₙ to each round component, making it flat geometry.
    ##   Carrrier contains center of original multivector.

  func carrierCo*(m: Multivector): Multivector {.forwardResult, inline.} = ⊞m
    ## Get cocarrier of multivector as carrier of multivector's antidual, i.e. 𝐦☆ ∧ eₙ.
    ##   Antidual used over dual to make signs more favourable.
    ##   Cocarrrier contains center of original multivector.

  func center*(m: Multivector): Multivector {.forwardResult, inline.} = ⊙m
    ## Get center of multivector as round point with same position and radius, i.e. 𝐦⊞ ∨ 𝐦.
    ##   Center of real object is real, center of imaginary object is imaginary.

  func container*(m: Multivector): Multivector {.forwardResult, inline.} = ⊡m
    ## Get container of multivector as smallest sphere containing it, i.e. 𝐦 ∧ (𝐦⊟)☆.
    ##   Antidual used over dual to be consistent with expansions.
    ##   Container of real object is real, container of imaginary object is imaginary.

  func partner*(m: Multivector): Multivector {.forwardResult, inline.} = ⊛m
    ## Get partner of multivector as same object with squared radius of opposite sign.
    ##   I.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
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
  ## Reverse complement of multivector.
  ##   I.e. rearrange antivector element factors so they antiwedge in reverse order.
```

```nim
func complementLeft*(m: Multivector): Multivector {.forwardResult, inline.} = \m
  ## Get left complement of multivector.

func complementRight*(m: Multivector): Multivector {.forwardResult, inline.} = /m
  ## Get right complement of multivector.

func dualBulk*(m: Multivector): Multivector {.forwardResult, inline.} = ★m
  ## Get right dual of multivector's bulk components.

func dualWeight*(m: Multivector): Multivector {.forwardResult, inline.} = ☆m
  ## Get right dual of multivector's weight components.

func negate*(m: Multivector): Multivector {.forwardResult, inline.} = -m
  ## Negate multivector.

func reverse*(m: Multivector): Multivector {.forwardResult, inline.} = ~m
  ## Reverse multivector.
  ##   I.e. rearrange vector element factors so they wedge in reverse order.

func reverseAnti*(m: Multivector): Multivector {.forwardResult, inline.} = ~∘m
  ## Reverse complement of multivector.
  ##   I.e. rearrange antivector element factors so they antiwedge in reverse order.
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
```

```nim
func add*(m, n: Multivector): Multivector {.forwardResult, inline.} = m + n
  ## Add multivectors.

func add*(m: Multivector, s: Coefficient): Multivector {.forwardResult, inline.} = s + m
  ## Add multivector and scalar.

func add*(s: Coefficient, m: Multivector): Multivector {.forwardResult, inline.} = s + m
  ## Add scalar and multivector.

func dot*(m, n: Multivector): Multivector {.forwardResult, inline.} = m ∙ n
  ## Multiply multivectors through inner product between bulks.

func dotAnti*(m, n: Multivector): Multivector {.forwardResult, inline.} = m ∘ n
  ## Multiply multivectors through inner product between weights.

func subtract*(m, n: Multivector): Multivector {.forwardResult, inline.} = m - n
  ## Subtract multivectors.

func subtract*(m: Multivector, s: Coefficient): Multivector {.forwardResult, inline.} = m - s
  ## Subtract scalar from multivector.

func subtract*(s: Coefficient, m: Multivector): Multivector {.forwardResult, inline.} = s - m
  ## Subtract multivector from scalar.

func wedge*(m, n: Multivector): Multivector {.forwardResult, inline.} = m ∧ n
  ## Multiply multivectors by combining jointly present dimensions.
  ##   I.e. multiply through exterior product.
  ##   Also called join operation, analogous to union.

func wedge*(m: Multivector, s: Coefficient): Multivector {.forwardResult, inline.} = s ∧ m
  ## Multiply multivector and scalar via exterior product.
  ##   Equivalent to standard scalar product.

func wedge*(s: Coefficient, m: Multivector): Multivector {.forwardResult, inline.} = s ∧ m
  ## Multiply scalar and multivector via exterior product.
  ##   Equivalent to standard scalar product.

func wedgeAnti*(m: Multivector, n: Multivector): Multivector {.forwardResult, inline.} = m ∨ n
  ## Multiply multivectors by combining jointly abscent dimensions.
  ##   I.e. multiply through exterior antiproduct.
  ##   Also called meet operation, analogous to intersection.

func wedgeDot*(m, n: Multivector): Multivector {.forwardResult, inline.} = m ⟑ n
  ## Multiply multivectors through geometric product.
  ##   Incorporates wedge product, adding information.

func wedgeDotAnti*(m, n: Multivector): Multivector {.forwardResult, inline.} = m ⟇ n
  ## Multiply multivectors through geometric antiproduct.
  ##   Incorporates antiwedge proudct, adding information.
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
```

```nim
func contractBulk*(m, n: Multivector): Multivector {.forwardResult, inline.} = m ∨★ n
  ## Multiply multivectors through right inner product bulk contraction, i.e. 𝐦 ∨ 𝐧★.

func contractWeight*(m, n: Multivector): Multivector {.forwardResult, inline.} = m ∨☆ n
  ## Multiply multivectors through right inner product weight contraction, i.e. 𝐦 ∨ 𝐧☆.

func expandBulk*(m, n: Multivector): Multivector {.forwardResult, inline.} = m ∧★ n
  ## Multiply multivectors through right inner product bulk expansion, i.e. 𝐦 ∧ 𝐧★.

func expandWeight*(m, n: Multivector): Multivector {.forwardResult, inline.} = m ∧☆ n
  ## Multiply multivectors through right inner product weight expansion, i.e. 𝐦 ∧ 𝐧☆.
```

## Edit `pga.nim`

```nim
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

```nim
func projectCentral*(m, n: Multivector): Multivector {.forwardResult, inline.} = n ∨ (m ∧★ n)
  ## Project multivector centrally onto another, i.e. 𝐧 ∨ (𝐦 ∧ 𝐧★).

func projectCentralAnti*(m, n: Multivector): Multivector {.forwardResult, inline.} = n ∧ (m ∨★ n)
  ## Project multivector anticentrally onto another, i.e. 𝐧 ∧ (𝐦 ∨ 𝐧★).

func projectOrthogonal*(m, n: Multivector): Multivector {.forwardResult, inline.} = n ∨ (m ∧☆ n)
  ## Project multivector orthogonally onto another, i.e. 𝐧 ∨ (𝐦 ∧ 𝐧☆).
  ##   Moves lower-dimensional object onto higher one.
  ##   𝐦 ∧ 𝐧☆ first constructs object 𝐩, perpendicular to 𝐧, that contains 𝐦.
  ##     𝐧 ∨ 𝐩 then produces object at intersection of 𝐩 and 𝐧, being perpendicular to 𝐧.

func projectOrthogonalAnti*(m, n: Multivector): Multivector {.forwardResult, inline.} = n ∧ (m ∨☆ n)
  ## Project multivector antiorthogonally onto another, i.e. 𝐧 ∧ (𝐦 ∨ 𝐧☆).
  ##   Moves higher-dimensional object onto lower one.
```
