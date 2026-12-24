# Select one grade of a multivector of any type

At pin, `m{g}` selects the part of one grade or antigrade of a whole multivector alone, and so do
its aliases. So a caller with a typed value widens it, selects, and then narrows the result. The
narrowing checks each coefficient that it drops, although the selection just made each one zero.

This change adds the selection of a value of any basis-set type, in two forms. Where the grade is
known at runtime alone, it names no type, so the result keeps the type of the operand. Where the
grade is known at build time, the result holds the bases of that grade alone, as each form of P04
holds the bases that it reaches. So `m{Grade(2)}` of an even multivector is a `Multivector2`.

The first form walks the storage of the operand, and writes each coefficient once. A table that the
build derives from the type gives the grade of each one. Basis order sorts by grade, so the
coefficients of one grade stand side by side in each type. The second form copies that run of
storage, at bounds that the build knows.

A whole multivector keeps its type in both forms, as each operator on it does. The form of pin stays
for a grade known at runtime. Nim prefers the new form where the grade is known at build time. There
it runs the loop of pin, at constant bounds.

`selectGrade`, `selectGradeAnti` and `selectElement` take any type through the operators that they
name. Each stands twice, since a parameter of a routine is no build-time value inside it. So the
form for a build-time argument passes it on as one, and `selectElement` of a basis that its type
lacks fails at build time.

This change builds on P04, `basis-set-forms`, whose type of no bases it returns. It names its result
types through `zeroNamed` of P14, `typed-sums`, which P04 builds on.

## Edit `pga/multivectors.nim`

```nim
  let g = when G is GradeAnti: grade.toBase else: grade
  for b in LUT_BASES_BY_GRADE[g]:
    result[b] = m[b]
```

```nim
  let g = when G is GradeAnti: grade.toBase else: grade
  for b in LUT_BASES_BY_GRADE[g]:
    result[b] = m[b]


func `{}`*[B: static Bases; G: Grade | GradeAnti](
  m: MultivectorOf[B], grade: G,
): MultivectorOf[B] {.inline, noinit.} =
  ## Select (anti)grade-vector part from multivector of any type, i.e. ⟨𝐦⟩k or ⟨𝐦⟩𝕜.
  ##   Grade known at runtime alone names no type, so result keeps type of 𝐦.
  ##   Every coefficient is written once, as walk of storage reads no index of basis.
  const lut_grade_by_index = block:
    var (lut, i) = (default(array[Bases(B).card, Grade]), 0)
    for b in B:
      lut[i] = b.grade
      inc i
    lut

  let g = when G is GradeAnti: grade.toBase else: grade
  for i in low(m.elements)..high(m.elements):
    result.elements[i] = if lut_grade_by_index[i] == g: m.elements[i] else: 0
```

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
func selectElement*[A: static Bases](m: MultivectorOf[A], b: Basis): Coefficient {.inline.} = m[b]
  ## Select specific basis element from multivector.
  ##   Basis that type lacks stops program.

func selectElement*[A: static Bases](
  m: MultivectorOf[A], b: static Basis,
): Coefficient {.inline.} = m[b]
  ## Select basis element known at build time from multivector.
  ##   Basis that type lacks fails at build time.

func selectGrade*[A: static Bases](m: MultivectorOf[A], g: Grade): auto {.inline.} = m{g}
  ## Select grade-vector part from multivector, in type of multivector.

func selectGrade*[A: static Bases](m: MultivectorOf[A], g: static Grade): auto {.inline.} = m{g}
  ## Select grade-vector part known at build time from multivector, in type of that grade alone.

func selectGradeAnti*[A: static Bases](m: MultivectorOf[A], g: GradeAnti): auto {.inline.} = m{g}
  ## Select antigrade-vector part from multivector, in type of multivector.

func selectGradeAnti*[A: static Bases](
  m: MultivectorOf[A], g: static GradeAnti,
): auto {.inline.} = m{g}
  ## Select antigrade-vector part known at build time from multivector, in type of it alone.
```
