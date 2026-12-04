# Names of geometric objects

`pga/multivectors.nim` names the geometric objects of rga3d, rga4d, cga4d and cga5d, the
algebras of 2D and 3D space that the book uses. Each name is an alias of a basis-set type of the
library, and stands right after the call that defines those types (D25 b). P04,
`basis-set-forms`, gives the products that return these types, so this change builds on it.

## Edit `pga/multivectors.nim`

```nim
defineMultivectors()



#[ Multivector Accessors ]#
```

```nim
defineMultivectors()

when DIMENSIONS == 3 and IS_RIGID:
  type
    Point* = Multivector1  ## Define point of 2D space, grade 1.
    Line* = Multivector2  ## Define line, grade 2.
    Motor* = MultivectorOdd  ## Define motor, odd grades: product of two reflections in lines.
    Flector* = MultivectorEven  ## Define flector, even grades: product of one or three.

when DIMENSIONS == 4 and IS_RIGID:
  type
    Point* = Multivector1  ## Define point of 3D space, grade 1.
    Line* = Multivector2  ## Define line, grade 2.
    Plane* = Multivector3  ## Define plane, grade 3.
    Motor* = MultivectorEven  ## Define motor, even grades.
    Flector* = MultivectorOdd  ## Define flector, odd grades.

when DIMENSIONS == 4 and IS_CONFORMAL:
  type
    PointRound* = Multivector1  ## Define round point of 2D space, grade 1.
    Dipole* = Multivector2  ## Define dipole, grade 2.
    Circle* = Multivector3  ## Define circle, grade 3.
    # Spell each flat set, here and at cga5d, in runs: P04 returns sets folded to runs.
    PointFlat* = MultivectorOf[{Basis.E41..Basis.E43}]  ## Define flat point, grade 2 with e₄.
    LineFlat* = MultivectorOf[{Basis.E423..Basis.E412}]  ## Define flat line, grade 3 with e₄.
    Motor* = MultivectorEven  ## Define motor, even grades: product of two inversions in circles.
    Flector* = MultivectorOdd  ## Define flector, odd grades: product of one or three.

when DIMENSIONS == 5 and IS_CONFORMAL:
  type
    PointRound* = Multivector1  ## Define round point of 3D space, grade 1.
    Dipole* = Multivector2  ## Define dipole, grade 2.
    Circle* = Multivector3  ## Define circle, grade 3.
    Sphere* = Multivector4  ## Define sphere, grade 4.
    PointFlat* = MultivectorOf[{Basis.E15..Basis.E45}]  ## Define flat point, grade 2 with e₅.
    LineFlat* = MultivectorOf[{Basis.E415..Basis.E125}]  ## Define flat line, grade 3 with e₅.
    PlaneFlat* = MultivectorOf[{Basis.E4235..Basis.E3215}]  ## Define flat plane, grade 4 with e₅.
    Motor* = MultivectorOdd  ## Define motor, odd grades: product of two inversions in spheres.
    Flector* = MultivectorEven  ## Define flector, even grades: product of one or three.



#[ Multivector Accessors ]#
```
