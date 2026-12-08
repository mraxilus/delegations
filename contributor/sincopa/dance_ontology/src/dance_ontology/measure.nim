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
##   Drawing bears in degrees, and drawing, workbench and simulation wind in whole turns.
##     `Degrees` and `Turns` are distinct, so turn read as angle is refused, and exact `==` on
##     either fails at build time, since what each computes carries rounding: each compares
##     through `=~`, or reaches its bound through `isAtLeast`.
##   `degrees` and `turns` cross between two, with arithmetic each crossing had as plain float.
##     `radians` reads wind as angle simulation faces by, i.e. 2π · wind, rounded once, since
##       product with 2.0 is exact.
##   Cost: explicit conversion, as `Turns(angle)`, still crosses and reads 360 times off, since
##     Nim lets distinct type refuse no conversion.
##   Tolerance is library's, since checks of pages compare computed angles through it, and
##     simulation and its rig viewer test their lengths, angles and turns through it.  Count of
##     decimal places comes from build, so one figure sets checks, simulation and tests alike.
##   `=~` on plain floats is library's too, since drawing and checks compare lengths and
##     fractions through it.
##   Zero test takes scale of what it tests (`isNought`), as radius of one body for length of
##     drawing, since floor of one unit is no scale there.  Square tests as its root does
##     (`isNoughtSquare`), since tolerance times square passes root about 31,600 times longer, at
##     9 places.
##   Count of turns reaches its bound through `isAtLeast`, one-sided, at scale of bound alone: `=~`
##     holds infinity near every finite value, and walk holds infinity as turns of no rest.
##   Each test is inline, since planner tests every near pair of capsules through them each time it
##     weighs pose, and build joins no two modules.  Object code of `closest` read, 2026-12-08, at
##     `-d:danger` with Nim 2.4.0 and 2.4.2 and gcc 13.3: it calls `clamp` alone.
##     Square of tolerance is product, which compiler folds, and not `^`, which C calls in
##       `std/math` each time.
##     Cost: each module that calls one compiles its own copy.

{.experimental: "strictFuncs".}

import std/[math, strutils]


const
  TOLERANCE_PLACES* {.intdefine: "dance_ontology.tolerance_places".} = 9
    ## Count decimal places two computed floats agree to; build sets it.
  TOLERANCE_ABS* = 10.0.pow(-float(TOLERANCE_PLACES))
    ## Set absolute floor of tolerance, and its scale per unit of size.


type
  Degrees* = distinct float  ## Define angle in degrees, as drawing measures bearing and wind.
  Turns* = distinct float  ## Define wind and twist in whole turns, as workbench counts them.
  HalfTurns* = distinct int  ## Define count of rotation in half turns, grain workbook uses.
  QuarterTurns* = distinct int  ## Define count of rotation in quarter turns, grain facing needs.

const
  NO_TURN* = HalfTurns(0)  ## Count rotation of nothing at all.
  HALF_TURN* = HalfTurns(1)  ## Count rotation of half turn, grain of workbook.
  WHOLE_TURN* = HalfTurns(2)  ## Count rotation of one whole turn.


func `=~`*(a, b: float): bool {.inline.} =
  ## Compare computed scalars through tolerance, with floor of one, as STYLE.md §4 gives.
  ##   Near nought, tolerance falls to its absolute floor.
  abs(a - b) <= TOLERANCE_ABS * max(1.0, max(abs(a), abs(b)))


func isNought*(value, scale: float): bool {.inline.} = abs(value) <= TOLERANCE_ABS * scale
  ## Test computed value against nought at scale of what it measures, as radius of one body.


func isNoughtSquare*(square, scale_square: float): bool {.inline.} =
  ## Test computed square against nought as `isNought` tests its root, so no root is taken.
  square <= TOLERANCE_ABS * TOLERANCE_ABS * scale_square


func isAtLeast*(value, bound: float): bool {.inline.} =
  ## Test computed value against bound it should reach, within tolerance at scale of bound.
  ##   Scale is bound's alone, with floor of one as `=~` has, so infinite value passes on its sign.
  ##   Infinite bound is reached by infinity alone, since infinity less its tolerance is no number.
  ##   `=~` holds infinity near every finite value, since their gap and its scale are both infinite.
  value >= bound or value >= bound - TOLERANCE_ABS * max(1.0, abs(bound))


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


func `'turns`*(digits: string): Turns {.compileTime.} =
  ## Read literal count of whole turns, as `1.5'turns`.
  Turns(parseFloat(digits))


func degrees*(amount: Turns): Degrees = float(amount) * 360'deg
  ## Read turns as angle, since drawing bears hand round rim in degrees.
func turns*(angle: Degrees): Turns = Turns(angle / 360'deg)
  ## Read angle as turns, since check holds measured wind against workbench's.


func `+`*(a, b: Turns): Turns {.borrow.}
  ## Add two winds, since phase adds to wind.
func `-`*(a, b: Turns): Turns {.borrow.}
  ## Subtract wind from wind, since edge of chain is how far one position lies from next.
func `-`*(a: Turns): Turns {.borrow.}
  ## Negate wind, since each way round mirrors other.
func `*`*(by: float, amount: Turns): Turns = Turns(by * float(amount))
  ## Scale wind by ratio or sign, since frames of motion are fractions of whole.
func `/`*(a, b: Turns): float = float(a) / float(b)
  ## Read ratio of two winds, since part of swan is fraction of half turn.
func `<`*(a, b: Turns): bool {.borrow.}
  ## Order winds, since chain bounds wind.
func `<=`*(a, b: Turns): bool {.borrow.}
  ## Order winds, since chain bounds wind.
func abs*(amount: Turns): Turns {.borrow.}
  ## Measure size of wind, since bound holds either way.
func `$`*(amount: Turns): string {.borrow.}
  ## Write wind, since message of check names what it measured.
func `=~`*(a, b: Turns): bool = float(a) =~ float(b)
  ## Compare winds through tolerance of scalars, with its floor of one turn.
func `==`*(a, b: Turns): bool {.error: "compare computed winds through `=~` (Article IV.5)".}
  ## Refuse exact equality, since computed wind carries rounding.
func isAtLeast*(value, bound: Turns): bool {.inline.} = isAtLeast(float(value), float(bound))
  ## Test count of turns against bound it should reach, since walk and plan stop there.
func `+=`*(amount: var Turns, by: Turns) {.inline.} = amount = amount + by
  ## Step wind on, since walk turns couple step by step.
func `/`*(amount: Turns, by: float): Turns {.inline.} = Turns(float(amount) / by)
  ## Divide wind by number, since plan halves stride that fails, and moment's window is half step.
func min*(a, b: Turns): Turns {.borrow.}
  ## Take nearer wind, since plan strides no further than turn left.
func max*(a, b: Turns): Turns {.borrow.}
  ## Take further wind, since stance search keeps furthest turn carried.
func radians*(amount: Turns): float {.inline.} = 2.0 * PI * float(amount)
  ## Read wind in radians, since facing of simulation and `sin` take them.
