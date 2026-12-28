## Carry motors `pga` has not written yet, spelled as library's own operators define them.
##
## Motor is rigid motion of space held as one value.
## That motion is turn about line, and slide along that same line, together.
## Camera's stance is one.
##
## Transitional, and states its own end.
## At pinned pga head library declares no motor, no `exp` and no sandwich.
## Library names motor among compact types it has yet to write (`multivectors.nim`).
## Project needs them now, so bodies stand here until library's return.
##   Library already carries every part these are built from.
##     Parts: geometric antiproduct (`⟇`), antireverse (`~∘`), weight and bulk split, and `unitize`.
##   Nothing here reimplements one.
##   Guard below refuses to compile once pinned pga carries own `exp`.
##     So stand-in can never quietly shadow real thing.
##     Moving pin is what removes this module.
##
## Motor lives in antiproduct's algebra rather than base product's. Table below was read off
## pinned tree by probe, never assumed, and suite pins every row:
##
##   |-----------------|---------------------------------------------------------------|
##   | Identity        | 𝟙 (`E1234`), since `⟇` is product motors compose through.     |
##   | Turn generator  | line direction (`E41`, `E42`, `E43`), which antisquares to -𝟙.|
##   | Slide generator | line moment (`E23`, `E31`, `E12`), which antisquares to 0.    |
##   | Sandwich        | `Q ⟇ m ⟇ ~∘Q`, one form for point, line and plane alike.      |
##   | Turn by +θ      | `exp((θ/2)𝐋̂)`, right-handed about line's own direction.      |
##   | Slide by 𝐭      | `𝟙 + ½𝐭` with 𝐭 as moment, which `motorSliding` writes.       |
##   |-----------------|---------------------------------------------------------------|
##
##   Base product is not this algebra.
##     Under `⟑` it is line *moment* that squares to -1.
##     So sandwich built there turns about line at infinity rather than about line meant.
##   Trap worth one line, since both products compile.
##
## Normalisation is library's `unitize`: weight norm of unit motor reads 1, for turn, slide
## and screw alike. Nothing here normalises, and finding against `unitize` belongs to library.
##
## Cost: every operation is dense 16-coefficient multivector, about 1 to 2 µs on JS backend.
##   See `PROVENANCE.md`, Algebra boundary.
##   Sandwich is two antiproducts, so about twice that.
##   Library names this as where geometric algebra falls behind linear algebra.
##     It names compact even-grade storage as its own remedy.
## Cost: `exp` and `log` split bivector through coefficient reads, not `weight` and `bulk`.
##   Both halves are wanted as three numbers.
##   Named split would cost two more dense multivectors for each call.

{.experimental: "strictFuncs".}

import std/[math, options]

import pga

import ./objects



#[ Withdrawal ]#

const HAS_OWN_MOTORS = compiles((block:
  var m: Multivector
  discard pga.exp(m)))
  ## Report whether pinned pga carries own motor exponential, i.e. whether module is spent.

when HAS_OWN_MOTORS:
  {.error: "pga at this pin defines its own `exp`; delete `motors.nim` and take motors " &
    "from `pga` in every module that imports it.".}



#[ Motor Configuration ]#

const  #  Name bases of turn and slide, and bound half-angle that series takes.
  BASES_TURN = [Basis.E41, Basis.E42, Basis.E43]
    ## Name bases carrying line's direction, which is half of bivector that turns.
  BASES_SLIDE = [Basis.E23, Basis.E31, Basis.E12]
    ## Name bases carrying line's moment, which is half of bivector that slides.
  ANGLE_SERIES = 0.1
    ## Take series below this half-angle, in radians, rather than closed form.
    ##   `a*cos(a) - sin(a)` subtracts two values near `a` to reach one near `a³/3`.
    ##     So it loses about `3ε/a²` of its digits: 7e-14 here, and 7e-8 at 1e-4.
    ##   Series runs through `a⁶`, so its next term, `a⁸/1330560` of second, is under 1e-14 here.
    ##   Crossing stands near where two errors meet, 0.12, so each arm holds 1e-13 of truth.

const MOTOR_IDENTITY* = 1.0.e1234
  ## Hold motor that moves nothing, i.e. 𝟙.
  ##   Antiscalar rather than scalar: `⟇` is product motors compose through.



#[ Bivector Split ]#

func halfTurn(b_line: Multivector): array[3, float] =
  ## Read direction of bivector, which is part that turns.
  for index, basis in BASES_TURN: result[index] = b_line[basis]


func halfSlide(b_line: Multivector): array[3, float] =
  ## Read moment of bivector, which is part that slides.
  for index, basis in BASES_SLIDE: result[index] = b_line[basis]


func initBivector(turn, slide: array[3, float]): Multivector =
  ## Build bivector back from its two halves.
  for index, basis in BASES_TURN: result[basis] = turn[index]
  for index, basis in BASES_SLIDE: result[basis] = slide[index]


func magnitude(v: array[3, float]): float =
  ## Measure length of one half of bivector.
  sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])


func alignment(a, b: array[3, float]): float =
  ## Measure how far one half of bivector runs along other, i.e. their dot product.
  ##   For motor's bivector this is pitch times turn's magnitude: slide along axis itself.
  a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


func scales(angle: float): (float, float) =
  ## Read two series that motor's exponential and logarithm share.
  ##   First is `sin(a)/a`, second is `(a*cos(a) - sin(a))/a³`. Both are finite at zero,
  ##   where they read 1 and -1/3, so neither `exp` nor `log` needs degenerate branch.
  ##   Series below `ANGLE_SERIES`, closed form above; see that constant for why.
  if abs(angle) < ANGLE_SERIES:
    let square = angle * angle
    (
      1.0 - square / 6.0 * (1.0 - square / 20.0 * (1.0 - square / 42.0)),
      -1.0 / 3.0 + square / 30.0 * (1.0 - square / 28.0 * (1.0 - square / 54.0)),
    )
  else:
    let (cosine, sine) = (cos(angle), sin(angle))
    (sine / angle, (angle * cosine - sine) / (angle * angle * angle))



#[ Motors ]#

func exp*(b_line: Multivector): Multivector =
  ## Raise `e` to bivector, giving motor that carries screw it names.
  ##   Bivector's direction is half-angle turned, and its moment is half-distance slid.
  ##   `𝟙 cos(a) + sin(a)/a * 𝐁`, with dual angle `a + εb` carrying pitch; scalar term is
  ##   that dual part, which `log` reads back.
  ##   Total: pure slide falls out of same expression.
  ##     Its direction is zero, and both series stay finite there.
  ##   No branch, so no branch to get wrong.
  ##   Fails where `b_line` holds part outside bivector: such value names no line, so no motor.
  ##     Reading six coefficients alone would drop that part in silence.
  doAssert b_line.isWithin(Multivector2.bases),
    "Exponential must take bivector alone; got `" & $b_line & "`."
  let
    (turn, slide) = (b_line.halfTurn, b_line.halfSlide)
    angle = turn.magnitude
    along = alignment(turn, slide)
    (scale_turn, scale_slide) = scales(angle)
  var turned, slid: array[3, float]
  for index in 0..2:
    turned[index] = scale_turn * turn[index]
    slid[index] = scale_turn * slide[index] + along * scale_slide * turn[index]
  result = initBivector(turned, slid)
  result[Basis.E1234] = cos(angle)
  result[Basis.scalar] = -along * scale_turn


func log*(motor: Multivector): Multivector =
  ## Read bivector whose exponential is motion `motor` names.
  ##   Reads motor at any weight through its unit form, library's `unitize`.
  ##     Multiple of motor other than zero names same motion, so its logarithm is same bivector.
  ##   Takes short way round: motor and its negation carry every point alike.
  ##     So one with negative antiscalar is read through its negation.
  ##     `exp(log(q))` is then same *motion* as `q`.
  ##       It has same coefficients only where `q` is unit and turns by less than half turn.
  ##     Without it `log` of motor near full turn divides by `sin(a)/a` at `a` of π, which is zero.
  ##       Full turn names no axis to return.
  ##   Unit form's antiscalar and direction square to one together.
  ##     So `cos(a)` and `sin(a)` are read straight off rather than solved.
  ##   Fails where `motor` holds odd-grade part, which names no motion.
  ##   Fails too where `unitize` leaves its weight off one.
  ##     Weight zero names no motion, and `unitize` leaves it as it stands rather than refuse.
  ##     Weight whose square leaves range of doubles fails too, as `unitize` squares it.
  ##       `camera.motorRigid` alone takes typed motor, and scales it first.
  doAssert motor.isWithin(MultivectorEven.bases),
    "Logarithm must take motor of even grade alone; got `" & $motor & "`."
  let
    unit = unitize(motor)
    held = if unit[Basis.E1234] < 0.0: -unit else: unit
    (turn, slide) = (held.halfTurn, held.halfSlide)
    magnitude_turn = turn.magnitude
  doAssert abs(held[Basis.E1234] * held[Basis.E1234] + magnitude_turn * magnitude_turn - 1.0) <=
      TOLERANCE_ABS,
    "Logarithm must take motor whose weight `unitize` scales to one; got `" & $motor & "`."
  let
    angle = arctan2(magnitude_turn, held[Basis.E1234])
    (scale_turn, scale_slide) = scales(angle)
    # Recover pitch from scalar term `exp` wrote, which carried it alone.
    #   `scale_turn` never vanishes here: short way round holds `a` at or under π/2, where
    #   `sin(a)/a` stays above 0.63.
    along = -held[Basis.scalar] / scale_turn
  var turned, slid: array[3, float]
  for index in 0..2:
    turned[index] = turn[index] / scale_turn
    slid[index] = (slide[index] - along * scale_slide * turned[index]) / scale_turn
  initBivector(turned, slid)


func turnAbout*(axis: Multivector, radians: float): Option[Multivector] =
  ## Build motor turning `radians` about line `axis`, right-handed about its direction.
  ##   None where `axis` has no direction, i.e. where it lies in horizon and names no axis
  ##   to turn about. `unitize` would return such line unchanged rather than refuse.
  ##     Weight judged against bulk, as `objects.isHorizon` judges it: line metre long is
  ##     axis, whatever its own scale.
  ##   Half-angle and its sign live here, so no caller holds either.
  if normWeight(axis)[Basis.scalarAnti] <= TOLERANCE_ABS * normBulk(axis)[Basis.scalar]: return
  some(exp(wedge(0.5 * radians, unitize(axis))))



#[ Carry ]#

# Carry takes its motor as name or slot on both backends, since JS form reads it twice.
#   Call handed as motor fails to build, and twin below names fix.
#   C takes same rule, so one caller builds alike on both.
when defined(js):
  template carried*(m: Multivector, motor: Multivector{sym|lvalue}): Multivector =
    ## Carry `m` through rigid motion `motor`, i.e. 𝐐 ⟇ 𝐦 ⟇ ~∘𝐐; see C twin below.
    ##   Template on JS backend: func copies its answer there, and frame carries eye and axes.
    ##     Expansion is product, which `let` binds uncopied (read in JS).
    ##   `motor` is read twice, so call handed as motor would ask library twice.
    (motor ⟇ m) ⟇ ~∘motor
else:
  func carried*(m: Multivector, motor: Multivector{sym|lvalue}): Multivector =
    ## Carry `m` through rigid motion `motor`, i.e. 𝐐 ⟇ 𝐦 ⟇ ~∘𝐐.
    ##   One form for point, line and plane alike, since sandwich reads grade from `m`.
    ##   Expects unit motor: antireverse is inverse only there.
    ##   Takes antireverse itself, so no caller hands in one that disagrees with `motor`.
    ##     Caller carrying several operands through one motor pays one antireverse each.
    ##     Rejected: pair holding motor beside its antireverse, built once.
    ##       On JS backend each build copies motor into pair.
    ##       Frame still copied 30 to 79 times more, over counted bounds (`PROVENANCE.md`, Motors).
    ##     Operator antireverse copies nothing.
    ##   Spelled with operators: JS backend inlines neither `wedgeDotAnti` nor `reverseAnti`.
    ##     So each named call allocates and copies one more result (read in emitted JS).
    (motor ⟇ m) ⟇ ~∘motor

func carried*(m: Multivector, motor: Multivector{~(sym|lvalue)}): Multivector {.error:
  "Bind motor to name first, as `let motor = turn.get`: JS form of `carried` reads it twice."
.}
  ## Refuse motor handed as call, which JS form of `carried` would evaluate twice.
