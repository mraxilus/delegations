# Program that compares P09 under both compilers

This program prints the bases of each object name.

Its name is `names.nim`. `proposals/21-nimony-port/regress.md`, How to run it, says how to write the
libraries, build this program over each and compare the outputs.

```nim
## Print each object name: bytes and bases that its type holds, and types of products over it.
import std/syncio
import pga

proc show[B: static Bases](name: string, m: MultivectorOf[B]) =
  ## Print size of value, then each basis that its type holds.
  var line = name & " " & $sizeof(m)
  for b in B: line.add " " & $b
  echo line

template each(name: string; T: untyped) {.untyped.} =
  ## Print name: bases and bytes of its type, and of three products over it.
  block:
    let m = default(T)
    show(name, m)
    show(name & " ∧ self", m ∧ m)
    show(name & " ☆", ☆m)
    show(name & " ~∘", ~∘m)

each("MultivectorEvenAnti", MultivectorEvenAnti)
each("MultivectorOddAnti", MultivectorOddAnti)
when DIMENSIONS in [3, 4] and IS_RIGID:
  each("Point", Point)
  each("Line", Line)
  each("Motor", Motor)
  each("Flector", Flector)
when DIMENSIONS == 4 and IS_RIGID:
  each("Plane", Plane)
  let (p, l, g) = (default(Point), default(Line), default(Plane))
  echo typeof(p ∧ p) is Line, " ", typeof(l ∧ p) is Plane, " ", typeof(g ∨ g) is Line
  echo typeof(default(Motor) ⟇ default(Motor)) is Motor
when DIMENSIONS in [4, 5] and IS_CONFORMAL:
  each("PointRound", PointRound)
  each("Dipole", Dipole)
  each("Circle", Circle)
  each("PointFlat", PointFlat)
  each("LineFlat", LineFlat)
  each("Motor", Motor)
  each("Flector", Flector)
  let p = default(PointRound)
  echo typeof(p ∧ p) is Dipole, " ", typeof(⊟p) is PointFlat
  echo typeof(⊟default(Dipole)) is LineFlat
when DIMENSIONS == 5 and IS_CONFORMAL:
  each("Sphere", Sphere)
  each("PlaneFlat", PlaneFlat)
  echo typeof(⊟default(Circle)) is PlaneFlat
```
