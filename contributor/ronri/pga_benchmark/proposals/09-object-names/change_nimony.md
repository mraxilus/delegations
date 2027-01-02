# Names of geometric objects, on the Nimony port

This is P09 written on P21 and on P04. Each name stands for the same bases as in `change.md`.

- **Each flat set is derived.** A flat object of one grade holds the bases of that grade with 𝐞ₙ in
  them. `SETS_NAMED` gathers those bases beside the bases of each grade. For Nim 2, `change.md`
  spells each flat set by hand, in the runs that P04 returns.
- **A set has one form.** The port holds a set as a mask of bits, so the product that gives a flat
  point and the name `PointFlat` are one type, however each is spelled.

### Evidence

The program of `comparison.md` prints the bases of each name, and of its wedge with itself, its
weight dual and its antireverse. It gives the same lines as P09 for Nim 2 at all nine algebras, but
for the size of the type of no bases. A flat set planted wrong shows in this program.

The program of P04 agrees with P09 for Nim 2 too, over each named type, at all nine algebras and at
cga3d with 32-bit floats. So does the program of P21, over whole multivectors, at rga3d, rga4d,
cga3d and cga5d. The size of the type of no bases alone differs, as P04 says. The suites of the
library pass at all nine.

## Edit `pga/multivectors.nim`

```nim
  by_grade*: array[Grade.low..Grade.high, Bases]
```

```nim
  by_grade*: array[Grade.low..Grade.high, Bases]
  by_grade_flat*: array[Grade.low..Grade.high, Bases]  # Conformal only: bases with 𝐞ₙ.
```

## Edit `pga/multivectors.nim`

```nim
    by_grade: default(array[Grade.low..Grade.high, Bases]),
```

```nim
    by_grade: default(array[Grade.low..Grade.high, Bases]),
    by_grade_flat: default(array[Grade.low..Grade.high, Bases]),
```

## Edit `pga/multivectors.nim`

```nim
    bases.by_grade[b.grade].incl(b)
```

```nim
    bases.by_grade[b.grade].incl(b)
    when IS_CONFORMAL:
      let has_infinity = (uint(b.toFlags) and uint(Basis.infinity.toFlags)) != 0'u
      if has_infinity: bases.by_grade_flat[b.grade].incl(b)
```

## Edit `pga/multivectors.nim`

```nim
  type Multivector6* = MultivectorOf[static(SETS_NAMED.by_grade[Grade(6)])]
```

```nim
  type Multivector6* = MultivectorOf[static(SETS_NAMED.by_grade[Grade(6)])]

# Name each parity by antigrade too, n less grade, so `Motor` names one type at every n.
when DIMENSIONS mod 2 == 0:
  type  #  Define parity names by antigrade at even n.
    MultivectorEvenAnti* = MultivectorEven  ## Define even antigrade: even grades at even n.
    MultivectorOddAnti* = MultivectorOdd  ## Define odd antigrade: odd grades at even n.
else:
  type  #  Define parity names by antigrade at odd n.
    MultivectorEvenAnti* = MultivectorOdd  ## Define even antigrade: odd grades at odd n.
    MultivectorOddAnti* = MultivectorEven  ## Define odd antigrade: even grades at odd n.

when DIMENSIONS == 3 and IS_RIGID:
  type  #  Define object names at rga3d.
    Point* = Multivector1  ## Define point of 2D space, grade 1.
    Line* = Multivector2  ## Define line, grade 2.
    Motor* = MultivectorEvenAnti  ## Define motor: product of two reflections in lines.
    Flector* = MultivectorOddAnti  ## Define flector: product of one or three.

when DIMENSIONS == 4 and IS_RIGID:
  type  #  Define object names at rga4d.
    Point* = Multivector1  ## Define point of 3D space, grade 1.
    Line* = Multivector2  ## Define line, grade 2.
    Plane* = Multivector3  ## Define plane, grade 3.
    Motor* = MultivectorEvenAnti  ## Define motor: product of two reflections in planes.
    Flector* = MultivectorOddAnti  ## Define flector: product of one or three.

when DIMENSIONS == 4 and IS_CONFORMAL:
  type  #  Define object names at cga4d.
    PointRound* = Multivector1  ## Define round point of 2D space, grade 1.
    Dipole* = Multivector2  ## Define dipole, grade 2.
    Circle* = Multivector3  ## Define circle, grade 3.
    PointFlat* = MultivectorOf[static(SETS_NAMED.by_grade_flat[Grade(2)])]
      ## Define flat point, grade 2 with e₄.
    LineFlat* = MultivectorOf[static(SETS_NAMED.by_grade_flat[Grade(3)])]
      ## Define flat line, grade 3 with e₄.
    Motor* = MultivectorEvenAnti  ## Define motor: product of two inversions in circles.
    Flector* = MultivectorOddAnti  ## Define flector: product of one or three.

when DIMENSIONS == 5 and IS_CONFORMAL:
  type  #  Define object names at cga5d.
    PointRound* = Multivector1  ## Define round point of 3D space, grade 1.
    Dipole* = Multivector2  ## Define dipole, grade 2.
    Circle* = Multivector3  ## Define circle, grade 3.
    Sphere* = Multivector4  ## Define sphere, grade 4.
    PointFlat* = MultivectorOf[static(SETS_NAMED.by_grade_flat[Grade(2)])]
      ## Define flat point, grade 2 with e₅.
    LineFlat* = MultivectorOf[static(SETS_NAMED.by_grade_flat[Grade(3)])]
      ## Define flat line, grade 3 with e₅.
    PlaneFlat* = MultivectorOf[static(SETS_NAMED.by_grade_flat[Grade(4)])]
      ## Define flat plane, grade 4 with e₅.
    Motor* = MultivectorEvenAnti  ## Define motor: product of two inversions in spheres.
    Flector* = MultivectorOddAnti  ## Define flector: product of one or three.
```
