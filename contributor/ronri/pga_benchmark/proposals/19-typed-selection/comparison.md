# Program that compares P19 under both compilers

This program prints each selection of a grade and an antigrade. It builds over P19 for Nim 2, and
over P19 on the port. Two lines are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `select.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one there.

```nim
## Print selection of each grade from each named type, at grade of build time and of run time.
import std/syncio
import pga

proc bits(c: Coefficient): string = $cast[int64](float64(c) + 0.0)
  ## Spell coefficient as its raw bits, where both zeros read alike.

proc show[B: static Bases](name: string, m: MultivectorOf[B]) =
  ## Print size of value, then each coefficient as whole multivector holds it.
  var line = name & " " & $sizeof(m)
  let whole = m.toMultivector
  for b in Basis: line.add " " & bits(whole[b])
  echo line

proc next(state: var uint64): Coefficient =
  ## Draw coefficient in [−2, 2), by xorshift.
  state = state xor (state shl 13)
  state = state xor (state shr 7)
  state = state xor (state shl 17)
  Coefficient(float(state shr 11) / float(1'u64 shl 53) * 4.0 - 2.0)

proc fill[B: static Bases](m: var MultivectorOf[B]; state: var uint64) =
  ## Draw coefficient for each basis that type holds.
  for b in B: m[b] = next(state)

var STATE = 88172645463325252'u64  ## Hold state of generator, from fixed seed.

template each(name: string; T: untyped) {.untyped.} =
  ## Print each selection from sample of type, by grade of build time and of run time.
  block:
    var m = default(T)
    m.fill(STATE)
    show(name & " S0", m{Grade(0)})
    show(name & " S1", m{Grade(1)})
    show(name & " S2", m{Grade(2)})
    when DIMENSIONS >= 3: show(name & " S3", m{Grade(3)})
    when DIMENSIONS >= 4: show(name & " S4", m{Grade(4)})
    when DIMENSIONS >= 5: show(name & " S5", m{Grade(5)})
    when DIMENSIONS >= 6: show(name & " S6", m{Grade(6)})
    show(name & " A0", m{GradeAnti(0)})
    show(name & " A1", m{GradeAnti(1)})
    show(name & " A2", m{GradeAnti(2)})
    when DIMENSIONS >= 3: show(name & " A3", m{GradeAnti(3)})
    when DIMENSIONS >= 4: show(name & " A4", m{GradeAnti(4)})
    when DIMENSIONS >= 5: show(name & " A5", m{GradeAnti(5)})
    when DIMENSIONS >= 6: show(name & " A6", m{GradeAnti(6)})
    show(name & " alias", m.selectGrade(Grade(2)))
    show(name & " alias anti", m.selectGradeAnti(GradeAnti(2)))
    for g in 0..DIMENSIONS:
      show(name & " run " & $g, m{Grade(g)})
      show(name & " run anti " & $g, m{GradeAnti(g)})
      show(name & " run alias " & $g, m.selectGrade(Grade(g)))
      show(name & " run alias anti " & $g, m.selectGradeAnti(GradeAnti(g)))

each("whole", Multivector)
each("scalars", MultivectorScalars)
each("even", MultivectorEven)
each("odd", MultivectorOdd)
each("zero", Multivector0)
each("one", Multivector1)
each("two", Multivector2)
echo bits(default(Multivector2).selectElement(Basis.E12))
```
