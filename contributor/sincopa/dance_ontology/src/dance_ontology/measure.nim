## Name each kept measure of rotation and length, and compare computed ones through one tolerance.
##   Each name keeps value of one unit out of slot of another (Article IV.2).
##   Computed angles and lengths compare through one tolerance (Article IV.5).
##
##   Half turn is grain of workbook, and quarter turn is grain facing needs.
##     Both were plain `int`, and nothing refused one passed for other.
##       So count of quarters passed where count of halves was meant reads twice as far.
##     Each is now `distinct`, and no operation crosses between them.
##   Each operation granted is one some routine uses, with its reason beside it.  Quarter turns
##       are only read, so they are granted their literal alone.
##   Cost: explicit conversion, as `HalfTurns(x)`, still takes float or count of quarters.
##     Nim lets distinct type refuse no conversion.
##   Drawing bears in degrees, and simulation turns joints and bodies in radians.
##   Drawing and workbench count whole turns clockwise seen from above (`Turns`).
##   Simulation counts whole turns anticlockwise (`TurnsSimulation`).
##     So turn of one sense in slot of other fails at build time.
##     `asks.toTurnsSimulation` alone crosses, page to simulation, and flips sign.
##     No routine crosses back: page reads simulation's answers as figures of its recordings.
##   `Degrees`, `Radians`, `Turns` and `TurnsSimulation` are distinct.
##     So value of one read as other is refused.
##   Exact `==` on each fails at build time, since what each computes carries rounding.
##     Each compares through `=~`, or reaches its bound through `isAtLeast`.
##   `degrees` and `turns` cross between degrees and turns, with arithmetic each had as float.
##   `toRadians`, `toDegrees` and `toTurnsSimulation` cross into radians and out, likewise.
##     Turns of page cross into no radians, since page counts other way about.
##     `toRadians` reads turn as 2π · turn, rounded once, since product with 2.0 is exact.
##     `toRadians` reads degrees as `x * PI / 180.0`, as simulation wrote it by hand.
##       Not through `degToRad`, which rounds x · (π / 180): last bit differs at 6 degrees.
##       Planner is chaotic, so that bit is expected to move its path, unmeasured.
##     Cost: `radians` and `fromRadians` of drawing round through `degToRad` and `radToDeg`.
##       So one angle in degrees may cross to two radians one bit apart, one for each side.
##   Cost: explicit conversion, as `Turns(angle)`, still crosses and reads 360 times off.
##     So does `TurnsSimulation(float(wind))`, which crosses sense and flips no sign.
##     So does chain through degrees, as `toTurnsSimulation(toRadians(degrees(wind)))`.
##     Nim lets distinct type refuse no conversion.
##   Simulation measures each length in metres (`Metres`).
##     So length in slot of angle or wind is refused.
##     Exact `==` on two lengths fails at build time.
##     Its `=~` takes floor of one metre, as `=~` of plain floats does (STYLE.md §4).
##     Each operation keeps arithmetic simulation had as float, so no length moves by one bit.
##       Held by `suites/test_route.nim` at `SAMPLES_LENGTH` seeded pairs, and by record's paths.
##     Drawing keeps its own lengths as plain floats.
##   Tolerance is library's, since checks of pages compare computed angles through it.
##     Simulation and its rig viewer test their lengths, angles and turns through it too.
##     Count of decimal places comes from build.
##       So one figure sets checks, simulation and tests alike.
##   `=~` on plain floats is library's too.
##     Drawing and checks compare lengths and fractions through it.
##   Zero test takes scale of what it tests (`isNought`).
##     For length of drawing, that scale is radius of one body.
##       Floor of one unit is no scale there.
##   Square tests as its root does (`isNoughtSquare`).
##     Tolerance times square passes root about 31,600 times longer, at 9 places.
##   Count of turns reaches its bound through `isAtLeast`, one-sided, at scale of bound alone.
##     Operator `=~` holds infinity near every finite value.
##     Walk holds infinity as turns of no rest.
##   Each test is inline.
##     Planner tests every near pair of capsules through them each time it weighs pose.
##     Build joins no two modules.
##     Object code of `closest` calls `clamp` alone.
##       Read 2026-12-08 at `-d:danger`, with Nim 2.4.0 and 2.4.2 and gcc 13.3.
##     Square of tolerance is product, which compiler folds, and not `^`, which C calls in
##         `std/math` each time.
##     Cost: each module that calls one compiles its own copy.

{.experimental: "strictFuncs".}

import std/[math, strutils]


const  #  Set tolerance of each compare of computed floats, from count of places build sets.
  TOLERANCE_PLACES* {.intdefine: "dance_ontology.tolerance_places".} = 9
    ## Count decimal places two computed floats agree to; build sets it.
  TOLERANCE_ABS* = 10.0.pow(-float(TOLERANCE_PLACES))
    ## Set absolute floor of tolerance, and its scale per unit of size.

# Validate that tolerance is within what every suite holds at.
#   Below 6, arm folded back on itself reads twist that it has not (`test_limb`).
#   Above 13, rounding of float alone breaks law of shoulder (`test_shoulder`, Equation 3.5.1).
#   `test_suites` ran at each count from 3 to 16 but 4, on 2026-12-28.
#     To go further, scale those two laws to sizes that they compare.
static:
  doAssert TOLERANCE_PLACES in 6..13,
    "Tolerance should keep 6 to 13 decimal places; got `" & $TOLERANCE_PLACES & "`."

type  #  Define units of rotation and length, so value of one is refused in slot of another.
  Degrees* = distinct float  ## Define angle in degrees, as drawing measures bearing and wind.
  Radians* = distinct float  ## Define angle in radians, as simulation turns joints and bodies.
  Turns* = distinct float
    ## Define wind and twist in whole turns clockwise seen from above, as workbench counts them.
  TurnsSimulation* = distinct float
    ## Define whole turns anticlockwise seen from above, as simulation counts turn and twist.
  Metres* = distinct float  ## Define length in metres, as simulation measures bodies and stance.
  HalfTurns* = distinct int  ## Define count of rotation in half turns, grain workbook uses.
  QuarterTurns* = distinct int  ## Define count of rotation in quarter turns, grain facing needs.

template nought*(t: typedesc[HalfTurns]): HalfTurns = HalfTurns(0)
  ## Count rotation of nothing at all.

template half*(t: typedesc[HalfTurns]): HalfTurns = HalfTurns(1)
  ## Count rotation of half turn, grain of workbook.

template whole*(t: typedesc[HalfTurns]): HalfTurns = HalfTurns(2)
  ## Count rotation of one whole turn.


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
  ##   Trace of shoulder's edge halves its crossings with it too.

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
  ##   Near nought, angle computed from two bearings carries their rounding.
  ##     So floor of tolerance scales with round, and not with unit.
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


func `'turnsSimulation`*(digits: string): TurnsSimulation {.compileTime.} =
  ## Read literal count of whole turns of simulation, as `0.5'turnsSimulation`.
  TurnsSimulation(parseFloat(digits))

func `+`*(a, b: TurnsSimulation): TurnsSimulation {.borrow.}
  ## Add turn to turn, since plan strides on from turn it reached.

func `-`*(a, b: TurnsSimulation): TurnsSimulation {.borrow.}
  ## Subtract turn from turn, since stride is no longer than turn left.

func `-`*(a: TurnsSimulation): TurnsSimulation {.borrow.}
  ## Negate turn, since each way about mirrors other.


func `*`*(by: float, amount: TurnsSimulation): TurnsSimulation =
  ## Scale turn by sign or count, since plan strides either way and report reads sweep by halves.
  TurnsSimulation(by * float(amount))

func `/`*(a, b: TurnsSimulation): float = float(a) / float(b)
  ## Read ratio of two turns, since hands rise by share of turn.

func `<`*(a, b: TurnsSimulation): bool {.borrow.}
  ## Order turns, since sign picks way, and walk and plan bound turn.

func `<=`*(a, b: TurnsSimulation): bool {.borrow.}
  ## Order turns, since sign picks way, and walk and plan bound turn.

func abs*(amount: TurnsSimulation): TurnsSimulation {.borrow.}
  ## Measure size of turn, since bound holds either way.

func `$`*(amount: TurnsSimulation): string {.borrow.}
  ## Write turn, since key of kept answer and message of check name it.

func `=~`*(a, b: TurnsSimulation): bool = float(a) =~ float(b)
  ## Compare turns through tolerance of scalars, with its floor of one turn.

func `==`*(a, b: TurnsSimulation): bool
    {.error: "compare computed turns through `=~` (Article IV.5)".}
  ## Refuse exact equality, since computed turn carries rounding.


func isAtLeast*(value, bound: TurnsSimulation): bool {.inline.} =
  ## Test count of turns against bound it should reach, since walk and plan stop there.
  isAtLeast(float(value), float(bound))

func `+=`*(amount: var TurnsSimulation, by: TurnsSimulation) {.inline.} = amount = amount + by
  ## Step turn on, since walk turns couple step by step.


func `/`*(amount: TurnsSimulation, by: float): TurnsSimulation {.inline.} =
  ## Divide turn by number, since plan halves stride that fails, and moment's window is half step.
  TurnsSimulation(float(amount) / by)

func min*(a, b: TurnsSimulation): TurnsSimulation {.borrow.}
  ## Take nearer turn, since plan strides no further than turn left.

func max*(a, b: TurnsSimulation): TurnsSimulation {.borrow.}
  ## Take further turn, since stance search keeps furthest turn carried.

func toRadians*(angle: Degrees): Radians {.inline.} = Radians(float(angle) * PI / 180.0)
  ## Read angle in degrees as radians, since tables of joints and shoulder's edge give degrees.

func toDegrees*(angle: Radians): Degrees {.inline.} = Degrees(float(angle) * 180.0 / PI)
  ## Read angle in radians as degrees, since report and shoulder's figure give degrees.

func toRadians*(amount: TurnsSimulation): Radians {.inline.} = Radians(2.0 * PI * float(amount))
  ## Read turn as angle, since facing of simulation, and `sin`, take radians.


func toTurnsSimulation*(angle: Radians): TurnsSimulation {.inline.} =
  ## Read angle as count of turns, since engine gives twist in radians.
  TurnsSimulation(float(angle) / (2.0 * PI))

func `+`*(a, b: Radians): Radians {.borrow.}
  ## Add two angles, since turn adds to facing and give adds to end.

func `-`*(a, b: Radians): Radians {.borrow.}
  ## Subtract angle from angle, since twist and lean are how far one angle lies from another.

func `-`*(a: Radians): Radians {.borrow.}
  ## Negate angle, since left arm's ends mirror right arm's.

func `*`*(by: float, angle: Radians): Radians {.inline.} = Radians(by * float(angle))
  ## Scale angle by ratio or sign, since grip widens with depth and each side mirrors other.

func `/`*(a, b: Radians): float {.inline.} = float(a) / float(b)
  ## Read ratio of two angles, since discomfort and margin are fractions of ease.

func `<`*(a, b: Radians): bool {.borrow.}
  ## Order angles, since ends bound joint.

func `<=`*(a, b: Radians): bool {.borrow.}
  ## Order angles, since ends bound joint.

func abs*(angle: Radians): Radians {.borrow.}
  ## Measure size of angle, since twist from rest counts either way.

func min*(a, b: Radians): Radians {.borrow.}
  ## Take nearer angle, since wall holds arm no further than men's edge.

func max*(a, b: Radians): Radians {.borrow.}
  ## Take further angle, since union of men's edges is furthest of ten.

func `mod`*(angle, round: Radians): Radians {.borrow.}
  ## Fold angle into one round, since couple face to face whatever whole turns lie between.


func floorMod*(angle, round: Radians): Radians {.inline.} =
  ## Fold angle into one round from nought, since meridian and bearing run round once.
  Radians(floorMod(float(angle), float(round)))

func sin*(angle: Radians): float {.inline.} = sin(float(angle))
  ## Read sine of angle, since each turn of body and arm is laid through it.

func cos*(angle: Radians): float {.inline.} = cos(float(angle))
  ## Read cosine of angle, since each turn of body and arm is laid through it.

func `$`*(angle: Radians): string {.borrow.}
  ## Write angle, since message of check names what it measured.


func `=~`*(a, b: Radians): bool {.inline.} =
  ## Compare angles through tolerance at scale of whole round, as `Degrees` does.
  ##   Facing is taken modulo round, so floor of tolerance scales with round, and not with unit.
  abs(float(a) - float(b)) <= TOLERANCE_ABS * max(TAU, max(abs(float(a)), abs(float(b))))

func `==`*(a, b: Radians): bool {.error: "compare computed angles through `=~` (Article IV.5)".}
  ## Refuse exact equality, since computed angle carries rounding.

func `+`*(a, b: Metres): Metres {.borrow.}
  ## Add two lengths, since reach adds link to link and band adds room to its edge.

func `-`*(a, b: Metres): Metres {.borrow.}
  ## Subtract length from length, since gap is how far one length lies short of another.

func `-`*(a: Metres): Metres {.borrow.}
  ## Negate length, since depth into body is separation read other way.

func `*`*(by: float, length: Metres): Metres {.inline.} = Metres(by * float(length))
  ## Scale length by ratio or sign, since each side of body mirrors other and band rises by share.

func `/`*(a, b: Metres): float {.inline.} = float(a) / float(b)
  ## Read ratio of two lengths, since grip's freedom and arm's room are fractions of length.

func `/`*(length: Metres, by: float): Metres {.inline.} = Metres(float(length) / by)
  ## Divide length by number, since grip at palm is half palm and girth is round over 2π.

func `<`*(a, b: Metres): bool {.borrow.}
  ## Order lengths, since band and clearance bound length.

func `<=`*(a, b: Metres): bool {.borrow.}
  ## Order lengths, since band and clearance bound length.

func abs*(length: Metres): Metres {.borrow.}
  ## Measure size of length, since hand settled within slack either way.

func min*(a, b: Metres): Metres {.borrow.}
  ## Take shorter length, since hand reaches no further than its own length.

func max*(a, b: Metres): Metres {.borrow.}
  ## Take longer length, since deeper of two grips sets their freedom.

func `$`*(length: Metres): string {.borrow.}
  ## Write length, since key of kept answer and message of check name it.

func `=~`*(a, b: Metres): bool {.inline.} = float(a) =~ float(b)
  ## Compare lengths through tolerance of scalars, with its floor of one metre.

func `==`*(a, b: Metres): bool {.error: "compare computed lengths through `=~` (Article IV.5)".}
  ## Refuse exact equality, since computed length carries rounding.
