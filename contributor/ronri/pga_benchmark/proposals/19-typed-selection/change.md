# Select one grade of a multivector of any type

At pin, `m{g}` selects the part of one grade or antigrade of a whole multivector alone, and so do
its aliases. So a caller with a typed value widens it, selects, and then narrows the result. The
narrowing checks each coefficient that it drops, although the selection just made each one zero.

This change adds the selection of a value of any basis-set type, in two forms. Where the grade is
known at runtime alone, it names no type, so the result keeps the type of the operand. Where the
grade is known at build time, the result holds the bases of that grade alone, as each form of P04
holds the bases that it reaches. So `m{Grade(2)}` of an even multivector is a `Multivector2`.

Basis order sorts by grade, so the coefficients of one grade stand side by side in each type. The
first form takes one loop for each grade of the type, at bounds that the build knows. It copies the
run of the grade, and writes zero to each other. A grade that the algebra lacks stops it, as at pin.
The second form copies one run.

A whole multivector keeps its type in both forms, as each operator on it does. The form of pin stays
for a grade known at runtime. Nim prefers the new form where the grade is known at build time. There
it runs the loop of pin, at constant bounds.

`selectGrade`, `selectGradeAnti` and `selectElement` take any type through the operators that they
name. Each is a template, as `[]` of pin is. A parameter of a routine is no build-time value inside
it, so a function would lose the type. A template passes a build-time argument on as one. So
`selectElement` of a basis that its type lacks fails at build time.

This change builds on P04, `basis-set-forms`, whose type of no bases it returns. It names its result
types through `zeroNamed` of P14, `typed-sums`, which P04 builds on.

## Edit `pga/multivectors.nim`

```nim
#[ Multivector Queries ]#
```

```nim
#[ Multivector Selection ]#

func basesSelected(B: Bases, grade: Grade): Bases {.compileTime.} =
  ## Collect bases of `B` that lie in grade.
  for b in B:
    if b.grade == grade: result.incl(b)


macro emitSelectedByGrade(B: static Bases, r, m, g: untyped): untyped =
  ## Emit one loop per grade of `B` over its run of storage, at constant bounds.
  ##   Basis order sorts by grade, so bases of one grade stand side by side in storage.
  ##   No table is read at runtime: Nim puts table in C file of library, so gcc cannot fold its
  ##     entries into caller.
  result = newStmtList()
  var offset = 0
  for grade in Grade.low..Grade.high:
    let count = basesSelected(B, grade).card
    if count == 0: continue
    let
      i = genSym(nskForVar, "i")
      (first, last, grade_run) = (newLit(offset), newLit(offset + count - 1), newLit(int(grade)))
    result.add quote do:
      if `g` == `grade_run`:
        for `i` in `first`..`last`: `r`.elements[`i`] = `m`.elements[`i`]
      else:
        for `i` in `first`..`last`: `r`.elements[`i`] = 0
    offset += count


func `{}`*[B: static Bases; G: Grade | GradeAnti](
  m: MultivectorOf[B], grade: G,
): MultivectorOf[B] {.inline, noinit.} =
  ## Select (anti)grade-vector part from multivector of any type, i.e. ⟨𝐦⟩k or ⟨𝐦⟩𝕜.
  ##   Grade known at runtime alone names no type, so result keeps type of 𝐦.
  ##   Grade that algebra lacks stops program, as it stops form of whole multivector.

  # Bound grade, as type of grade holds any integer.
  let g = range[int(Grade.low)..int(Grade.high)](
    int(when G is GradeAnti: grade.toBase else: grade)
  )

  # Write each coefficient once: keep those of grade, and set each other to zero.
  emitSelectedByGrade(B, result, m, g)


func zeroSelected[B: static Bases, grade: static Grade](): auto {.inline.} =
  ## Get zero of type of grade-vector part of multivector with bases `B`.
  ##   Whole multivector keeps its type, as each operator on it does.
  when Bases(B) == {Basis.scalar..Basis.scalarAnti}: default(MultivectorOf[B])
  else: zeroNamed[basesSelected(B, grade)]()


func `{}`*[B: static Bases](
  m: MultivectorOf[B], grade: static Grade,
): typeof(zeroSelected[B, grade]()) {.inline.} =
  ## Select grade-vector part at grade known at build time, i.e. ⟨𝐦⟩k.
  ##   Result holds bases of 𝐦 in that grade alone, named where a named type has them.
  ##   Result is filled with zero first, since whole multivector writes one grade alone.
  const slice = LUT_BASES_BY_GRADE[grade]
  when Bases(B) == {Basis.scalar..Basis.scalarAnti}:
    for b in slice:
      result[b] = m[b]
  else:
    # Copy one run of storage, as basis order sorts by grade.
    const offset = card(Bases(B) * ({Basis.scalar..slice.a} - {slice.a}))
    for i in 0..<result.elements.len:
      result.elements[i] = m.elements[offset+i]


template `{}`*[B: static Bases](m: MultivectorOf[B], grade: static GradeAnti): auto =
  ## Select antigrade-vector part at antigrade known at build time, i.e. ⟨𝐦⟩𝕜.
  m{static(grade.toBase)}



#[ Multivector Queries ]#
```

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
template selectElement*[A: static Bases](m: MultivectorOf[A], b: Basis): Coefficient = m[b]
  ## Select specific basis element from multivector.
  ##   Basis that type lacks fails at build time where build knows it, and stops program otherwise.

template selectGrade*[A: static Bases](m: MultivectorOf[A], g: Grade): auto = m{g}
  ## Select grade-vector part from multivector.
  ##   Grade known at build time gives type of that grade alone; else result keeps type of 𝐦.
  ##   Template, as parameter of function is no build-time value inside it.

template selectGradeAnti*[A: static Bases](m: MultivectorOf[A], g: GradeAnti): auto = m{g}
  ## Select antigrade-vector part from multivector, in type that `selectGrade` gives.
```
