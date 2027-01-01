# Program that compares P09 under both compilers

This program prints the bases of each object name. It builds over P09 for Nim 2, and over P09 on the
port. Two lines are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `names.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one there.

```nim
## Print each object name: bytes and bases that its type holds, and types of products over it.
import std/syncio
import pga
proc show[B: static Bases](name: string, m: MultivectorOf[B]) =
  ## Print size of value, then each basis that its type holds.
  var line = name & " " & $sizeof(m)
  for b in B: line.add " " & $b
  echo line
template object2(name: string; T: untyped) {.untyped.} =
  ## Print name: bases and bytes of its type, and of three products over it.
  block:
    let m = default(T)
    show(name, m)
    show(name & " ∧ self", m ∧ m)
    show(name & " ☆", ☆m)
    show(name & " ~∘", ~∘m)
object2("MultivectorEvenAnti", MultivectorEvenAnti)
object2("MultivectorOddAnti", MultivectorOddAnti)
when DIMENSIONS in [3, 4] and IS_RIGID:
  object2("Point", Point)
  object2("Line", Line)
  object2("Motor", Motor)
  object2("Flector", Flector)
when DIMENSIONS == 4 and IS_RIGID:
  object2("Plane", Plane)
  let (p, l, g) = (default(Point), default(Line), default(Plane))
  echo typeof(p ∧ p) is Line, " ", typeof(l ∧ p) is Plane, " ", typeof(g ∨ g) is Line
  echo typeof(default(Motor) ⟇ default(Motor)) is Motor
when DIMENSIONS in [4, 5] and IS_CONFORMAL:
  object2("PointRound", PointRound)
  object2("Dipole", Dipole)
  object2("Circle", Circle)
  object2("PointFlat", PointFlat)
  object2("LineFlat", LineFlat)
  object2("Motor", Motor)
  object2("Flector", Flector)
  let p = default(PointRound)
  echo typeof(p ∧ p) is Dipole, " ", typeof(⊟p) is PointFlat
  echo typeof(⊟default(Dipole)) is LineFlat
when DIMENSIONS == 5 and IS_CONFORMAL:
  object2("Sphere", Sphere)
  object2("PlaneFlat", PlaneFlat)
  echo typeof(⊟default(Circle)) is PlaneFlat
```
