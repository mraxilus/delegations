# Query and print a multivector of any type, on the Nimony port

This is P20 written on P21, P04 and P07. Each query gives the value of `change.md`.

- **One `$`.** It is now generic, and walks the bases of its type. For Nim 2, a second form widens
  its operand. `write` takes any type too, since `echo` calls it here.
- **`gradeAnti` moved with P07.** So this change holds no edit of it.

### Evidence

The program of `comparison.md` prints 60 samples of each named type with their antigrade, and says
whether each mixes grades. The lines are those of P20 for Nim 2, at each of the nine algebras. A
wrong name of the scalar shows in this program.

The program of P04 agrees with P20 for Nim 2 too, over each named type, at all nine algebras and at
cga3d with 32-bit floats. So does the program of P21, over whole multivectors, at rga3d, rga4d,
cga3d and cga5d. The size of the type of no bases alone differs, as P04 says. The suites of the
library pass at all nine.

## Edit `pga.nim`

```nim
  func normCenter*(m: Multivector): MultivectorScalars {.inline, error: "TODO:  |⊙m".}
```

```nim
  func normCenter*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.
    inline, error: "TODO:  |⊙m"
  .}
```

## Edit `pga/multivectors.nim`

```nim
func `$`*(m: Multivector): string =
  ## Convert multivector to readable string representation.
  result = ""

  # Format all non-scalar elements.
  for b in Basis:
```

```nim
func `$`*[B: static Bases](m: MultivectorOf[B]): string {.untyped.} =
  ## Convert multivector of any type to readable string representation, as it reads widened.
  result = ""

  # Format all non-scalar elements.
  for b in B:
```

## Edit `pga/multivectors.nim`

```nim
proc write*(f: File; m: Multivector) = f.write($m)
```

```nim
proc write*[B: static Bases](f: File; m: MultivectorOf[B]) {.untyped.} = f.write($m)
```

## Edit `pga/multivectors.nim`

```nim
template isMixed*(m: Multivector): bool = m.grade.isNone
```

```nim
template isMixed*[B: static Bases](m: MultivectorOf[B]): bool = m.grade.isNone
```
