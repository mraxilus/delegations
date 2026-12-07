## Name each measure of rotation this project keeps, so value of one unit cannot reach slot of
##   another (Article IV.2), and compare computed angles through one tolerance (Article IV.5).
##
##   Half turn is grain of workbook, and quarter turn is grain facing needs.  Both were plain
##     `int`, so count of quarters passed where count of halves was meant reads twice as far, and
##     nothing refused it.  Each is now `distinct`, and no operation crosses between them.
##   Each operation granted is one some routine uses, with its reason beside it.  Quarter turns
##     are only read, so they are granted their literal alone.
##   Cost: explicit conversion, as `HalfTurns(x)`, still takes float or count of quarters, since
##     Nim lets distinct type refuse no conversion.
##   Drawing measures each bearing and wind in degrees, where workbench winds in turns, and both
##     were plain `float`.  `Degrees` is distinct, and its exact `==` fails at build time, since
##     angle drawing computes carries rounding: it compares through `=~`.
##   Tolerance is library's, since checks of pages compare computed angles through it.  Count
##     of decimal places comes from build, so one figure sets checks and tests alike.
##   `=~` on plain floats is tests' alone, so it lives in `tests/fixtures.nim` (Article IX.11).

{.experimental: "strictFuncs".}

import std/[math, strutils]


const
  TOLERANCE_PLACES* {.intdefine: "dance_ontology.tolerance_places".} = 9
    ## Count decimal places two computed floats agree to; build sets it.
  TOLERANCE_ABS* = 10.0.pow(-float(TOLERANCE_PLACES))
    ## Set absolute floor of tolerance, and its scale per unit of size.


type
  Degrees* = distinct float  ## Define angle in degrees, as drawing measures bearing and wind.
  HalfTurns* = distinct int  ## Define count of rotation in half turns, grain workbook uses.
  QuarterTurns* = distinct int  ## Define count of rotation in quarter turns, grain facing needs.

const
  NO_TURN* = HalfTurns(0)  ## Count rotation of nothing at all.
  HALF_TURN* = HalfTurns(1)  ## Count rotation of half turn, grain of workbook.
  WHOLE_TURN* = HalfTurns(2)  ## Count rotation of one whole turn.


func `'ht`*(digits: string): HalfTurns {.compileTime.} =
  ## Read literal count of half turns, as `3'ht`.
  HalfTurns(parseInt(digits))


func `'qt`*(digits: string): QuarterTurns {.compileTime.} =
  ## Read literal count of quarter turns, as `2'qt`.
  QuarterTurns(parseInt(digits))


func `+`*(a, b: HalfTurns): HalfTurns {.borrow.}
  ## Add two turns, since twist couple stores is sum of what each dancer turned.
func `-`*(a, b: HalfTurns): HalfTurns {.borrow.}
  ## Subtract twist from twist, since turn is how far landing lies from start.
func `-`*(a: HalfTurns): HalfTurns {.borrow.}
  ## Negate turn, since each turn has twin other way and mirror twin turns back.
func `*`*(by: int, amount: HalfTurns): HalfTurns = HalfTurns(by * int(amount))
  ## Scale turn by way or count, since each size is offered either way.
func `mod`*(amount: HalfTurns, by: int): int {.borrow.}
  ## Read remainder, since parity of twist says whether couple faces.
func `==`*(a, b: HalfTurns): bool {.borrow.}
  ## Compare counts exactly, since counts are whole.
func `<`*(a, b: HalfTurns): bool {.borrow.}
  ## Order turns, since hold and arm each bound twist.
func `<=`*(a, b: HalfTurns): bool {.borrow.}
  ## Order turns, since hold and arm each bound twist.
func abs*(amount: HalfTurns): HalfTurns {.borrow.}
  ## Measure size of turn, since bound holds either way.
func `$`*(amount: HalfTurns): string {.borrow.}
  ## Write count, since key of frame state and name of turn carry it.


func `'deg`*(digits: string): Degrees {.compileTime.} =
  ## Read literal angle in degrees, as `90'deg`.
  Degrees(parseFloat(digits))


func radians*(angle: Degrees): float = degToRad(float(angle))
  ## Read angle in radians, since `sin` and `cos` take them.
func fromRadians*(radians: float): Degrees = Degrees(radToDeg(radians))
  ## Read angle that `arctan2` gives in radians as degrees.
  ##   Named for what it takes, since `degrees(90.0)` would read as angle already in degrees.


func `+`*(a, b: Degrees): Degrees {.borrow.}
  ## Add two angles, since wind adds to bearing.
func `-`*(a, b: Degrees): Degrees {.borrow.}
  ## Subtract angle from angle, since turn is how far one bearing lies from another.
func `-`*(a: Degrees): Degrees {.borrow.}
  ## Negate angle, since each side of body mirrors other.
func `*`*(by: float, angle: Degrees): Degrees = Degrees(by * float(angle))
  ## Scale angle by ratio or sign, since frames of motion are fractions of whole.
func `/`*(a, b: Degrees): float = float(a) / float(b)
  ## Read ratio of two angles, since part of turn is fraction of whole.
func `<`*(a, b: Degrees): bool {.borrow.}
  ## Order angles, since bound holds on angle.
func `<=`*(a, b: Degrees): bool {.borrow.}
  ## Order angles, since bound holds on angle.
func abs*(angle: Degrees): Degrees {.borrow.}
  ## Measure size of angle, since bound holds either way.
func `$`*(angle: Degrees): string {.borrow.}
  ## Write angle, since message of check names what it measured.
func `=~`*(a, b: Degrees): bool =
  ## Compare angles through tolerance at scale of whole round, since bearing is taken modulo it.
  ##   Near nought, angle computed from two bearings carries their rounding, so floor of
  ##     tolerance scales with round, and not with unit.
  abs(float(a) - float(b)) <= TOLERANCE_ABS * max(360.0, max(abs(float(a)), abs(float(b))))
func `==`*(a, b: Degrees): bool {.error: "compare computed angles through `=~` (Article IV.5)".}
  ## Refuse exact equality, since computed angle carries rounding.
