## Name operand kinds every measurand speaks in, and sizes every measurement is scaled by.
##   Kinds are typed objects Lengyel's reference carries for one algebra, and two more.
##   `General` is kind of library's full multivector, and `Scalar` is kind of plain float.
##   Algebra decides which
##   kinds exist, so each branch of `when` holds one complete enum. Enum cannot hold `when`.
##
##   |-------|-------------------------------------------------------------------|
##   | Name  | Typed kinds beside `General` and `Scalar`, by module of reference |
##   |-------|-------------------------------------------------------------------|
##   | rga3d | Point, Line, Motor; `reference/rigid2.nim`                        |
##   | rga4d | Point, Line, Plane, Motor, Flector; `reference/rigid3.nim`        |
##   | cga4d | PointRound, Dipole, Circle, PointFlat, LineFlat;                  |
##   |       | `reference/conformal2.nim`                                        |
##   | cga5d | PointRound, Dipole, Circle, Sphere, PointFlat, LineFlat,          |
##   |       | PlaneFlat; `reference/conformal3.nim`                             |
##   |-------|-------------------------------------------------------------------|
##
##   Each module's header table spells components of its kinds against library's basis.
##   `General` is any multivector, 2^n floats; `Scalar` is float.
##   Cost: Lengyel's typed reference exists for 2D and 3D Euclidean space alone here.
##     So algebras of other dimension carry only `General` and `Scalar` measurands. Scaling
##     sweep measures those dense against dense.

{.experimental: "strictFuncs".}

import pga


when IS_RIGID and DIMENSIONS == 4:
  type Kind* {.pure.} = enum  ## Define operand kinds of 4D rigid algebra.
    General, Scalar, Point, Line, Plane, Motor, Flector
elif IS_CONFORMAL and DIMENSIONS == 5:
  type Kind* {.pure.} = enum  ## Define operand kinds of 5D conformal algebra.
    General, Scalar, PointRound, Dipole, Circle, Sphere, PointFlat, LineFlat, PlaneFlat
elif IS_RIGID and DIMENSIONS == 3:
  type Kind* {.pure.} = enum  ## Define operand kinds of 3D rigid algebra.
    General, Scalar, Point, Line, Motor
elif IS_CONFORMAL and DIMENSIONS == 4:
  type Kind* {.pure.} = enum  ## Define operand kinds of 4D conformal algebra.
    General, Scalar, PointRound, Dipole, Circle, PointFlat, LineFlat
else:
  type Kind* {.pure.} = enum
    ## Define operand kinds of algebra without typed reference: dense and scalar only.
    General, Scalar


func basesEvenAnti(): Bases {.compileTime.} =
  ## Choose bases of even antigrade, which motion operator holds alone.
  for b in Basis:
    if int(b.gradeAnti) mod 2 == 0: result.incl b


const  # Size pools and rounds, and name bases and stems of multivector and motor.
  OBJECTS* {.define: "pga_benchmark.objects".} = (when defined(testing): 64 else: 1024)
    ## Count objects per sample pool; small under `-d:testing` so suites stay quick.
    ##   Two pools and results of 1024 take 384 KiB at rga4d: past first cache of host that timed
    ##     baselines, and inside second (48 KiB and 2 MiB, by `lscpu`).
    ##   Suites need 64, whose fewest objects of one sign are 5 (`FLOOR_OBJECTS_IMAGINARY`).
    ##   Machine build takes 2, least that pool allows.
  ROUNDS* {.define: "pga_benchmark.rounds".} = (when defined(testing): 3 else: 40)
    ## Count timed rounds per measurand; median and minimum over rounds are measurements reported.
    ##   40 is chosen by hand, and no count was measured against others.
    ##   Suites need shape of document alone, so 3 serve.
  SIZE_MULTIVECTOR* = sizeof(Multivector)
    ## Count bytes one dense multivector occupies, i.e. 8 × 2^DIMENSIONS.
  BASES_MOTOR* = basesEvenAnti()
    ## List bases of motor, of even antigrade; transform reads motor at this type where library can.
  STEM_MOTOR* = "MultivectorMotor"
    ## Name stem inspector gives typed motor by its count, half of every basis; model sizes it so.
  STEMS_MULTIVECTOR* = [
    (sizeof(Multivector) div sizeof(Coefficient), "Multivector"),
    (sizeof(MultivectorScalars) div sizeof(Coefficient), "MultivectorScalars"),
    (card(BASES_MOTOR), STEM_MOTOR),
  ]
    ## Name type of each element count, since C names every `MultivectorOf` alike.
    ##   Cost: count names first stem that holds it. So motor reads as scalars at rga2d, which
    ##     hold same two bases. Elsewhere each type of half of bases reads as motor at same bytes.
    ##     So stem does not tell motor from flector part, or from any other type of half of bases.

static:
  doAssert OBJECTS >= 2, "Pool should hold at least two objects; got `" & $OBJECTS & "`."
  doAssert ROUNDS >= 1, "Measurand should time at least one round; got `" & $ROUNDS & "`."
