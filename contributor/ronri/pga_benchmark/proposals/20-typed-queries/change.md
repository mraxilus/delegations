# Query and print a multivector of any type

P07, `part-scale`, lets `grade` take any basis-set type. `gradeAnti` and `isMixed` read `grade`, and
they still take a whole multivector alone. `$` does too, so `$` of a typed value reaches the `$` of
Nim for objects, which prints the raw storage: `(elements: [3.0, 4.0, 0.0, 1.0])`.

This change lets `gradeAnti` and `isMixed` take any type through the typed `grade`, with the bodies
of pin. It adds a form of `$` for each other type, which widens its operand and prints that. So a
typed value prints as the same value prints in the whole type. The `$` of pin stays as it is, and
Nim prefers it for a whole multivector.

`normCenter` declares a norm that the library does not hold yet, and stops the build with its TODO.
It now does so for a value of any type, where a typed value met a type mismatch before.

This change builds on P07, `part-scale`, whose typed `grade` it reads.

## Edit `pga/multivectors.nim`

```nim
  result = result.replace(" +", " + ").replace(" -", " - ")  # Add sign spacing.
```

```nim
  result = result.replace(" +", " + ").replace(" -", " - ")  # Add sign spacing.


func `$`*[B: static Bases](m: MultivectorOf[B]): string = $m.toMultivector
  ## Convert multivector of any type to readable string representation, as it reads widened.
  ##   Without this form, `$` of Nim for objects prints raw storage.
```

## Edit `pga/multivectors.nim`

```nim
func gradeAnti*(m: Multivector): Option[GradeAnti] =
  ## Get antigrade of multivector, if k-antivector.
```

```nim
func gradeAnti*[B: static Bases](m: MultivectorOf[B]): Option[GradeAnti] =
  ## Get antigrade of multivector of any type, if k-antivector.
```

## Edit `pga/multivectors.nim`

```nim
template isMixed*(m: Multivector): bool = m.grade.isNone
  ## Determine if multivector is mixed grade.
```

```nim
template isMixed*[B: static Bases](m: MultivectorOf[B]): bool = m.grade.isNone
  ## Determine if multivector of any type is mixed grade.
```

## Edit `pga.nim`

```nim
  func normCenter*(m: Multivector): MultivectorScalars {.inline, error: "TODO:  |⊙m".}
    ## Get center norm of multivector.
```

```nim
  func normCenter*[A: static Bases](
    m: MultivectorOf[A],
  ): MultivectorScalars {.inline, error: "TODO:  |⊙m".}
    ## Get center norm of multivector.
```
