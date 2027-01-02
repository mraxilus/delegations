# Select one grade of any type, on the Nimony port

This is P19 written on P21 and P04. Each selection gives the type and the values of `change.md`.

- **A template names the set of the grade.** A parameter of a function is no build-time value in
  Nimony either. So `m{Grade(2)}` is a template, which hands the set of grade 2 to `selectBases`.
  `selected` of the plugin then gives the type.
- **The run-time form walks the bases.** For Nim 2, a macro writes one loop for each grade.
- **The message for a grade that is too high changes.** It comes from the selection now, so the file
  `grade_missing.msgs` of `tests/refused` changes with it. It names a line of
  `pga/multivectors.nim`, which an edit above that line moves.

```text
tests/refused/grade_missing.nim(4, 15) Trace: instantiation from here
pga/multivectors.nim(167, 53) Error: Type mismatch at [position]
selectBases(e1(1.0))
[1] <type error> does not match constraint Bases (declared in pga/multivectors.nim(154, 1))
```

### Evidence

The program of `comparison.md` selects each grade and antigrade from seven types, at build time and
at run time, and through both aliases. It prints the same bits as P19 for Nim 2 at all nine
algebras, and the same sizes but for the type of no bases. A type with the bases of every grade
shows in this program.

The program of P04 agrees with P19 for Nim 2 too, over each named type, at all nine algebras and at
cga3d with 32-bit floats. So does the program of P21, over whole multivectors, at rga3d, rga4d,
cga3d and cga5d. The size of the type of no bases alone differs, as P04 says. The suites of the
library pass at all nine.

## Edit `pga.nim`

```nim
func selectElement*(m: Multivector, b: Basis): Coefficient {.inline.} = m[b]
  ## Select specific basis element from multivector.

func selectGrade*(m: Multivector, g: Grade): Multivector {.inline.} = m{g}
  ## Select grade-vector part from multivector.

func selectGradeAnti*(m: Multivector, g: GradeAnti): Multivector {.inline.} = m{g}
  ## Select antigrade-vector part from multivector.
```

```nim
template selectElement*[B: static Bases](m: MultivectorOf[B], b: Basis): Coefficient = m[b]
  ## Select specific basis element from multivector.
  ##   Basis that type lacks fails at build time where build knows it, and stops program otherwise.

template selectGrade*[B: static Bases](m: MultivectorOf[B], g: Grade): untyped {.untyped.} = m{g}
  ## Select grade-vector part from multivector.
  ##   Grade known at build time gives type of that grade alone; else result keeps type of 𝐦.
  ##   Template, as parameter of function is no build-time value inside it.

template selectGradeAnti*[B: static Bases](m: MultivectorOf[B], g: GradeAnti): untyped
  {.untyped.} = m{g}
  ## Select antigrade-vector part from multivector, in type that `selectGrade` gives.
```

## Edit `pga/deps/emitters.nim`

```nim
##   result holds (`union`, `reached`, `widened`), and for lines that write them
```

```nim
##   result holds (`union`, `reached`, `selected`, `widened`), and for lines that write them
```

## Edit `pga/deps/emitters.nim`

```nim
  of "reached": result.bases = basesReached(terms, sets[0].bases, sets[1].bases)
```

```nim
  of "reached": result.bases = basesReached(terms, sets[0].bases, sets[1].bases)
  of "selected":
    if sets[0].bases != sets[2].bases: result.bases = sets[0].bases * sets[1].bases
```

## Edit `pga/deps/emitters.nim`

```nim
  ##   takes its set twice, or `(stmts widened <element> <operand> <whole>)`.
```

```nim
  ##   takes its set twice, `(stmts selected <operand> <grade> <whole>)`, or
  ##   `(stmts widened <element> <operand> <whole>)`.
```

## Edit `pga/deps/emitters.nim`

```nim
  of "union", "reached", "widened": result = emitSet(n)
```

```nim
  of "union", "reached", "selected", "widened": result = emitSet(n)
```

## Edit `pga/multivectors.nim`

```nim
func `{}`*[G: Grade | GradeAnti](m: Multivector, grade: G): Multivector {.
  requires: 0 <= int(grade) and int(grade) <= DIMENSIONS, untyped
.} =
  ## Select (anti)grade-vector part from multivector, i.e. ⟨𝐦⟩k or ⟨𝐦⟩𝕜.
  ##   `untyped` has compiler check body for each kind of grade, where `when` picks one branch.
  let g = when G is GradeAnti: grade.toBase else: grade
  result = default(Multivector)
  for b in LUT_BASES_BY_GRADE[g]:
    result[b] = m[b]
```

```nim
template selected(operand, grade, whole: Bases): Bases {.plugin: "deps/emitters".}
  ## Keep bases of operand that lie in set of one grade, as parameter of type.
  ##   Whole operand keeps its type, as each operator on it does.


func `{}`*[B: static Bases; G: Grade | GradeAnti](
  m: MultivectorOf[B], grade: G
): MultivectorOf[B] {.
  noinit, untyped, requires: 0 <= int(grade) and int(grade) <= DIMENSIONS
.} =
  ## Select (anti)grade-vector part from multivector, i.e. ⟨𝐦⟩k or ⟨𝐦⟩𝕜.
  ##   Grade known at runtime alone names no type, so result keeps type of 𝐦.
  ##   `untyped` has compiler check body for each kind of grade, where `when` picks one branch.
  let g = when G is GradeAnti: grade.toBase else: grade
  var i = 0
  for b in B:
    result.elements[i] = (if b.grade == g: m.elements[i] else: 0.0)
    inc i


func selectBases[B, G: static Bases](
  m: MultivectorOf[B]
): MultivectorOf[selected(B, G, static(SETS_NAMED.all))] {.untyped.} =
  ## Select coefficients of 𝐦 on bases of set `G`, e.g. those of one grade.
  result = default(typeof(result))
  for b in G:
    if b in B: result[b] = m[b]


template `{}`*[B: static Bases](m: MultivectorOf[B], grade: static Grade): untyped {.untyped.} =
  ## Select grade-vector part at grade known at build time, i.e. ⟨𝐦⟩k.
  ##   Result holds bases of 𝐦 in that grade alone, and whole multivector keeps its type.
  ##   Template, as parameter of function is no build-time value inside it.
  selectBases[B, static(SETS_NAMED.by_grade[grade])](m)


template `{}`*[B: static Bases](m: MultivectorOf[B], grade: static GradeAnti): untyped {.untyped.} =
  ## Select antigrade-vector part at antigrade known at build time, i.e. ⟨𝐦⟩𝕜.
  ##   Spells `toBase` out, since call in `static` would build and run program over library.
  selectBases[B, static(SETS_NAMED.by_grade[DIMENSIONS - int(grade)])](m)
```
