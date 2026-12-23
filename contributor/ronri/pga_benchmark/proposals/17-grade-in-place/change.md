# Write grade into its result in place

At pin, `grade` builds its result through `some` of `std/options`. On the JS backend, an object
that a routine assigns to its result is copied. So each read of a k-vector copies its option twice,
once inside `some` and once in `grade`. `gradeAnti` copies it twice more.

This change keeps the grade in a local while it walks the bases. Once the walk ends, `fill` writes
the grade into the result in place. A mixed element returns before that, so its result stays empty.
`gradeAnti` fills its result the same way. No routine calls `some` or `none`, so none copies an
option.

`fill` writes the two private fields of `Option`, which `privateAccess` of `std/importutils` opens
to it alone. The result type, the signatures and each verdict stay as at pin.

## Edit `pga/multivectors.nim`

```nim
import std/[macros, math, options, strformat, strutils, unicode]
```

```nim
import std/[importutils, macros, math, options, strformat, strutils, unicode]
```

## Edit `pga/multivectors.nim`

```nim
func grade*(m: Multivector): Option[Grade] =
  ## Get grade of multivector, if k-vector.
  var found_grade = false
  for b in Basis:
    if abs(m[b]) <= TOLERANCE_ABS: continue

    if result.isNone:
      found_grade = true
      result = some(b.grade)
    elif result.get != b.grade:  # Detect mixed grade.
      return none[Grade]()

  if not found_grade: result = some(Grade.low)  # Assume 0𝟏 is grade 0.


func gradeAnti*(m: Multivector): Option[GradeAnti] =
  ## Get antigrade of multivector, if k-antivector.
  let grade = m.grade
  if grade.isNone: return
  some(GradeAnti(Grade.high - grade.get))
```

```nim
func fill[T](option: var Option[T], value: T) {.inline.} =
  ## Write value into option in place, so JS backend copies no option.
  ##   Cost: this writes private fields of `Option`, so change to them there fails build here.
  privateAccess(Option[T])
  option.has = true
  option.val = value


func grade*(m: Multivector): Option[Grade] =
  ## Get grade of multivector, if k-vector.
  var
    grade = Grade.low  # Assume 0𝟏 is grade 0.
    found_grade = false
  for b in Basis:
    if abs(m[b]) <= TOLERANCE_ABS: continue

    if not found_grade:
      found_grade = true
      grade = b.grade
    elif grade != b.grade: return  # Mixed grade leaves result empty.

  result.fill(grade)


func gradeAnti*(m: Multivector): Option[GradeAnti] =
  ## Get antigrade of multivector, if k-antivector.
  let grade = m.grade
  if grade.isSome: result.fill(GradeAnti(Grade.high - grade.get))
```
