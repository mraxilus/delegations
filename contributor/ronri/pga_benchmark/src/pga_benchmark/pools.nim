## Fill sample pools once, seeded, so every suite and measurand reads same objects.
##   Dense pool holds Gaussian components on every basis. Graded pools hold one grade
##   each, for operations that read grade. Typed pools hold objects built as geometry
##   builds them, beside their dense images. Lines are built as joins of points, and planes as
##   joins of line and point. Motors are built as translation composed with rotation.
##   Conformal flats are carriers of round objects, drawn after every round one. So
##     round pools hold same objects with flats as without.
##     Order of draws in `fillPools` holds it, and no test. It is measured by share of NaN of
##     each round radius row, same before and after flats.
##   Pools are module globals sized by `OBJECTS`, filled by one proc, walked by `lent`.
##   Nothing on timed path allocates or reseeds.
##   Each pool starts page, so dense and typed objects read same layout in every build, and
##     results stand at one distance from each (`Results`). Linker alone puts pool anywhere 8
##     bytes apart.
##
##   Cost: memory is `OBJECTS` × every pool, i.e. few megabytes at 6D; taken once.

{.experimental: "strictFuncs".}

import std/[math, options, random]

# Typed references name objects that P09, `object-names`, names in `pga`; reference wins.
import pga except Circle, Dipole, Flector, Line, LineFlat, Motor, Plane, PlaneFlat, Point,
  PointFlat, PointRound, Sphere

import ./[kinds, widening]

export widening


const BYTES_PAGE* = 4_096
  ## Count bytes of page, which low 12 bits of address count through.
  ##   Intel counts load that "got blocked due to false dependencies due to partial compare on
  ##     address", on host of baselines too (`LD_BLOCKS_PARTIAL.ADDRESS_ALIAS`, model 167).
  ##     So load can wait for store of another page whose low 12 bits match.
  ##     That it explains times here is expected, since cloud host lets no guest read counter.

type Results*[T] = object
  ## Define results of one round, which start half page past start of page.
  ##   Every pool starts page. So results stand at one distance from operands in each run and build.
  ##     Result and operand of one width then stay half page apart, as far as they can. Those of
  ##     two widths meet in low 12 bits, and at same indices in each run.
  ##   Results on stack stood at new distance in each run before. Of 182 timed loops at rga4d, 59
  ##     then spread by more than 5% over 41 runs, and 13 do so here (2027-01-01). Distance from
  ##     1 024 to 3 840 bytes serves alike, and one of 512 bytes or less spreads more.
  padding {.align(BYTES_PAGE).}: array[BYTES_PAGE div 2, byte]  ## Hold first half of page apart.
  elements*: array[OBJECTS, T]  ## Hold result of each object.


var  # Hold dense pools of every algebra, mutable since sampling fills them at start.
  POOL_GENERAL* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
    ## Hold dense multivectors, every component Gaussian.
  POOL_GRADED* {.align(BYTES_PAGE).}: array[0..DIMENSIONS, array[OBJECTS, Multivector]]
    ## Hold dense multivectors of one grade each.
  POOL_SCALAR* {.align(BYTES_PAGE).}: array[OBJECTS, float]  ## Hold scalars, Gaussian.

when IS_RIGID and DIMENSIONS == 4:
  var  # Hold pools of objects at rga4d, and their dense and typed images.
    POOL_POINT* {.align(BYTES_PAGE).}: array[OBJECTS, Point]  ## Hold points with weight near one.
    POOL_LINE* {.align(BYTES_PAGE).}: array[OBJECTS, Line]  ## Hold lines joining two points.
    POOL_PLANE* {.align(BYTES_PAGE).}: array[OBJECTS, Plane]  ## Hold planes joining line and point.
    POOL_MOTOR* {.align(BYTES_PAGE).}: array[OBJECTS, Motor]
      ## Hold unit motors, translation composed with rotation.
    POOL_POINT_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_POINT`.
    POOL_LINE_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_LINE`.
    POOL_PLANE_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_PLANE`.
    POOL_MOTOR_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_MOTOR`.
    POOL_MOTOR_TYPED* {.align(BYTES_PAGE).}: array[OBJECTS, MultivectorOf[BASES_MOTOR]]
      ## Hold images of `POOL_MOTOR` at library's type of motor, its part of even antigrade.

when IS_CONFORMAL and DIMENSIONS == 5:
  var  # Hold pools of round and flat objects at cga5d, and their dense images.
    POOL_POINTROUND* {.align(BYTES_PAGE).}: array[OBJECTS, PointRound]
      ## Hold round points with weight near one and Gaussian flat bulk.
    POOL_DIPOLE* {.align(BYTES_PAGE).}: array[OBJECTS, Dipole]
      ## Hold dipoles joining two round points.
    POOL_CIRCLE* {.align(BYTES_PAGE).}: array[OBJECTS, Circle]
      ## Hold circles joining dipole and round point.
    POOL_SPHERE* {.align(BYTES_PAGE).}: array[OBJECTS, Sphere]
      ## Hold spheres joining circle and round point.
    POOL_POINTROUND_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_POINTROUND`.
    POOL_DIPOLE_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_DIPOLE`.
    POOL_CIRCLE_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_CIRCLE`.
    POOL_SPHERE_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_SPHERE`.
    POOL_POINTFLAT* {.align(BYTES_PAGE).}: array[OBJECTS, PointFlat]
      ## Hold flat points, each carrier of round point, i.e. 𝐚 ∧ 𝐞₅.
    POOL_LINEFLAT* {.align(BYTES_PAGE).}: array[OBJECTS, LineFlat]
      ## Hold lines, each carrier of dipole.
    POOL_PLANEFLAT* {.align(BYTES_PAGE).}: array[OBJECTS, PlaneFlat]
      ## Hold planes, each carrier of circle.
    POOL_POINTFLAT_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_POINTFLAT`.
    POOL_LINEFLAT_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_LINEFLAT`.
    POOL_PLANEFLAT_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_PLANEFLAT`.

when IS_RIGID and DIMENSIONS == 3:
  var  # Hold pools of objects at rga3d, and their dense and typed images.
    POOL_POINT* {.align(BYTES_PAGE).}: array[OBJECTS, Point]  ## Hold points with weight near one.
    POOL_LINE* {.align(BYTES_PAGE).}: array[OBJECTS, Line]  ## Hold lines joining two points.
    POOL_MOTOR* {.align(BYTES_PAGE).}: array[OBJECTS, Motor]
      ## Hold unit motors, translation composed with rotation.
    POOL_POINT_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_POINT`.
    POOL_LINE_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_LINE`.
    POOL_MOTOR_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_MOTOR`.
    POOL_MOTOR_TYPED* {.align(BYTES_PAGE).}: array[OBJECTS, MultivectorOf[BASES_MOTOR]]
      ## Hold images of `POOL_MOTOR` at library's type of motor, its part of even antigrade.

when IS_CONFORMAL and DIMENSIONS == 4:
  var  # Hold pools of round and flat objects at cga4d, and their dense images.
    POOL_POINTROUND* {.align(BYTES_PAGE).}: array[OBJECTS, PointRound]
      ## Hold round points with weight near one and Gaussian flat bulk.
    POOL_DIPOLE* {.align(BYTES_PAGE).}: array[OBJECTS, Dipole]
      ## Hold dipoles joining two round points.
    POOL_CIRCLE* {.align(BYTES_PAGE).}: array[OBJECTS, Circle]
      ## Hold circles joining dipole and round point.
    POOL_POINTROUND_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_POINTROUND`.
    POOL_DIPOLE_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_DIPOLE`.
    POOL_CIRCLE_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_CIRCLE`.
    POOL_POINTFLAT* {.align(BYTES_PAGE).}: array[OBJECTS, PointFlat]
      ## Hold flat points, each carrier of round point, i.e. 𝐚 ∧ 𝐞₄.
    POOL_LINEFLAT* {.align(BYTES_PAGE).}: array[OBJECTS, LineFlat]
      ## Hold lines, each carrier of dipole.
    POOL_POINTFLAT_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_POINTFLAT`.
    POOL_LINEFLAT_WIDENED* {.align(BYTES_PAGE).}: array[OBJECTS, Multivector]
      ## Hold dense images of `POOL_LINEFLAT`.


func toUpperAscii(s: string): string {.compileTime.} =
  ## Convert ASCII letters to upper case; local so runtime imports no string library.
  for c in s:
    result.add (if c in 'a'..'z': char(ord(c) - 32) else: c)


func namePoolLibrary*(kind: Kind, grade: Option[int], is_typed = false): string {.compileTime.} =
  ## Name pool feeding library implementation of measurand: dense image, graded dense or scalar.
  ##   Pool is typed image where measurand reads operand at its own type.
  ##   Algebras without typed kinds leave typed branch unreachable, and compiler would say so.
  ##   So it branches as `if` rather than `case`.
  ##   Motor alone has typed pool, so typed name of any other kind stops build. `$kind` is
  ##     compared since conformal kinds hold no motor.
  if kind == Kind.General:
    if grade.isSome: "POOL_GRADED[" & $grade.get & "]" else: "POOL_GENERAL"
  elif kind == Kind.Scalar: "POOL_SCALAR"
  elif is_typed:
    doAssert $kind == "Motor", "Typed pool exists for motor alone; got `" & $kind & "`."
    "POOL_" & toUpperAscii($kind) & "_TYPED"
  else: "POOL_" & toUpperAscii($kind) & "_WIDENED"


func namePoolReference*(kind: Kind): string {.compileTime.} =
  ## Name pool feeding reference implementation of measurand: typed object, or library's.
  if kind == Kind.General: "POOL_GENERAL"
  elif kind == Kind.Scalar: "POOL_SCALAR"
  else: "POOL_" & toUpperAscii($kind)



#[ Filling ]#

proc multivectorRandom(grade = none(int)): Multivector =
  ## Draw dense multivector, every component Gaussian, or one grade alone.
  for b in Basis:
    if grade.isNone or int(b.grade) == grade.get:
      result[b] = gauss(0.0, 1.0)


when IS_RIGID and DIMENSIONS == 4:
  proc pointRandom(): Point =
    ## Draw point with Gaussian position and weight near one.
    Point(x: gauss(0.0, 1.0), y: gauss(0.0, 1.0), z: gauss(0.0, 1.0), w: gauss(1.0, 0.25))

  proc axisUnitRandom(): Vector3 =
    ## Draw unit vector, Gaussian direction normalized.
    let
      v = Vector3(x: gauss(0.0, 1.0), y: gauss(0.0, 1.0), z: gauss(0.0, 1.0))
      f = 1.0 / sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
    Vector3(x: v.x * f, y: v.y * f, z: v.z * f)

  proc motorRandom(): Motor =
    ## Draw unit motor: translation by Gaussian vector after rotation by Gaussian angle.
    let t = Vector3(x: gauss(0.0, 1.0), y: gauss(0.0, 1.0), z: gauss(0.0, 1.0))
    wedgeDotAnti(translator(t), rotor(axisUnitRandom(), gauss(0.0, 1.5)))


when IS_CONFORMAL and DIMENSIONS == 5:
  proc pointRoundRandom(): PointRound =
    ## Draw round point with Gaussian position and flat bulk, weight near one.
    PointRound(
      x: gauss(0.0, 1.0),
      y: gauss(0.0, 1.0),
      z: gauss(0.0, 1.0),
      w: gauss(1.0, 0.25),
      u: gauss(0.0, 1.0),
    )


when IS_RIGID and DIMENSIONS == 3:
  proc pointRandom(): Point =
    ## Draw point with Gaussian position and weight near one.
    Point(x: gauss(0.0, 1.0), y: gauss(0.0, 1.0), w: gauss(1.0, 0.25))

  proc motorRandom(): Motor =
    ## Draw unit motor: translation by Gaussian offset after rotation about Gaussian center.
    let center = Point(x: gauss(0.0, 1.0), y: gauss(0.0, 1.0), w: 1.0)
    wedgeDotAnti(translator(gauss(0.0, 1.0), gauss(0.0, 1.0)), rotor(center, gauss(0.0, 1.5)))


when IS_CONFORMAL and DIMENSIONS == 4:
  proc pointRoundRandom(): PointRound =
    ## Draw round point with Gaussian position and flat bulk, weight near one.
    PointRound(x: gauss(0.0, 1.0), y: gauss(0.0, 1.0), w: gauss(1.0, 0.25), u: gauss(0.0, 1.0))


proc fillPools*(seed = 0) =
  ## Fill every pool from seed; deterministic, so suites and measurands agree across runs.
  randomize(seed)
  for i in 0..<OBJECTS:
    POOL_GENERAL[i] = multivectorRandom()
    for g in 0..DIMENSIONS:
      POOL_GRADED[g][i] = multivectorRandom(some(g))
    POOL_SCALAR[i] = gauss(0.0, 1.0)
  when IS_RIGID and DIMENSIONS == 4:
    for i in 0..<OBJECTS:
      POOL_POINT[i] = pointRandom()
      POOL_LINE[i] = wedge(pointRandom(), pointRandom())
      POOL_PLANE[i] = wedge(wedge(pointRandom(), pointRandom()), pointRandom())
      POOL_MOTOR[i] = motorRandom()
      POOL_POINT_WIDENED[i] = POOL_POINT[i].widen
      POOL_LINE_WIDENED[i] = POOL_LINE[i].widen
      POOL_PLANE_WIDENED[i] = POOL_PLANE[i].widen
      POOL_MOTOR_WIDENED[i] = POOL_MOTOR[i].widen
      for b in BASES_MOTOR: POOL_MOTOR_TYPED[i][b] = POOL_MOTOR_WIDENED[i][b]
  when IS_CONFORMAL and DIMENSIONS == 5:
    for i in 0..<OBJECTS:
      POOL_POINTROUND[i] = pointRoundRandom()
      POOL_DIPOLE[i] = wedge(pointRoundRandom(), pointRoundRandom())
      POOL_CIRCLE[i] = wedge(wedge(pointRoundRandom(), pointRoundRandom()), pointRoundRandom())
      POOL_SPHERE[i] = wedge(
        wedge(wedge(pointRoundRandom(), pointRoundRandom()), pointRoundRandom()),
        pointRoundRandom(),
      )
      POOL_POINTROUND_WIDENED[i] = POOL_POINTROUND[i].widen
      POOL_DIPOLE_WIDENED[i] = POOL_DIPOLE[i].widen
      POOL_CIRCLE_WIDENED[i] = POOL_CIRCLE[i].widen
      POOL_SPHERE_WIDENED[i] = POOL_SPHERE[i].widen
    # Draw flats after every round object, so round pools keep objects they held before.
    for i in 0..<OBJECTS:
      POOL_POINTFLAT[i] = carrier(pointRoundRandom())
      POOL_LINEFLAT[i] = carrier(wedge(pointRoundRandom(), pointRoundRandom()))
      POOL_PLANEFLAT[i] =
        carrier(wedge(wedge(pointRoundRandom(), pointRoundRandom()), pointRoundRandom()))
      POOL_POINTFLAT_WIDENED[i] = POOL_POINTFLAT[i].widen
      POOL_LINEFLAT_WIDENED[i] = POOL_LINEFLAT[i].widen
      POOL_PLANEFLAT_WIDENED[i] = POOL_PLANEFLAT[i].widen
  when IS_RIGID and DIMENSIONS == 3:
    for i in 0..<OBJECTS:
      POOL_POINT[i] = pointRandom()
      POOL_LINE[i] = wedge(pointRandom(), pointRandom())
      POOL_MOTOR[i] = motorRandom()
      POOL_POINT_WIDENED[i] = POOL_POINT[i].widen
      POOL_LINE_WIDENED[i] = POOL_LINE[i].widen
      POOL_MOTOR_WIDENED[i] = POOL_MOTOR[i].widen
      for b in BASES_MOTOR: POOL_MOTOR_TYPED[i][b] = POOL_MOTOR_WIDENED[i][b]
  when IS_CONFORMAL and DIMENSIONS == 4:
    for i in 0..<OBJECTS:
      POOL_POINTROUND[i] = pointRoundRandom()
      POOL_DIPOLE[i] = wedge(pointRoundRandom(), pointRoundRandom())
      POOL_CIRCLE[i] = wedge(wedge(pointRoundRandom(), pointRoundRandom()), pointRoundRandom())
      POOL_POINTROUND_WIDENED[i] = POOL_POINTROUND[i].widen
      POOL_DIPOLE_WIDENED[i] = POOL_DIPOLE[i].widen
      POOL_CIRCLE_WIDENED[i] = POOL_CIRCLE[i].widen
    # Draw flats after every round object, so round pools keep objects they held before.
    for i in 0..<OBJECTS:
      POOL_POINTFLAT[i] = carrier(pointRoundRandom())
      POOL_LINEFLAT[i] = carrier(wedge(pointRoundRandom(), pointRoundRandom()))
      POOL_POINTFLAT_WIDENED[i] = POOL_POINTFLAT[i].widen
      POOL_LINEFLAT_WIDENED[i] = POOL_LINEFLAT[i].widen
