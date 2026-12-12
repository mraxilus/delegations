## Test laws of where reaches cross, of breaking one under other, and of length drawn run reports.
##   Break says which connection is under (rule 14), and nothing else in picture says so.
##     So it has two jobs at once.
##     It must fall where lines cross, and it must leave reach still reaching both its hands.
##     Reach stopping short of hand reads as unfinished line, never as line passing under another.
##   Break can only fall where crossing is found, so finding them all is first of two jobs.
##     That job has its own suite below.
##   Laws are stated over every place crossing can fall, not over one awkward place (Article IX.2).

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, unittest]

import ../../src/dance_ontology/draw/[body, geometry, route, terms]
from ../../design/checks import BREAK


const  #  Count samples, lay line, reaches across it and waves, and bound gain that laws below read.
  SAMPLES_TURN_PAGE = 1000  ## Count turns of page round trip of degrees draws, seeded.
  SAMPLES_TURN_SIMULATION = 1000  ## Count turns of simulation round trip of radians draws, seeded.
  SAMPLES_LENGTH = 1000  ## Count pairs of lengths law of metres reckons with, seeded.
  SAMPLES_TURNING = 200  ## Count turnings law of `continuous` draws, seeded.
  STEP = 2.0  ## Set spacing of sampled line, close to what reach uses.
  POINT_COUNT = 33  ## Count points in it, which is `COUNT_ROUTE`.
  LINE_SAMPLED = (0..<POINT_COUNT).mapIt((x: float(it) * STEP, y: 0.0))
    ## Stand in for reach with straight sampled line.
    ##   Laws below are about where gap falls along line, and shape of line does not enter them.
  REACH_SQUARE = @[(x: 0.0, y: -20.0), (x: 0.0, y: 20.0)]
    ## Reach crossing it square on, so gap it asks for is plain shadow.
  WAVE_HEIGHT = 8.0  ## Set how far waved reach swings either side of `LINE_SAMPLED`.
  SPAN = float(POINT_COUNT - 1) * STEP  ## Measure length `LINE_SAMPLED` runs over.
  ON_ZEROS = 4 * STEP  ## Set wavelength whose zeros land on sampled points.
    ##   Cosine of this wavelength is nought at every second sample.
    ##     So each crossing sits on vertex, and both segments sharing it meet it.
    ##     That is duplicate fold exists to drop.
  WAVELENGTHS = [ON_ZEROS, 12.0, 16.0, 24.0]
    ## List wavelengths laws below are stated over.
    ##   First meets every crossing twice, and rest meet each once.
    ##   Spacing runs from under stroke's width to well over `BREAK`.
  GAIN_PRINTED = 0.0005  ## Allow half of third place doc of `EASE_SWAN_OPEN` prints gain to.


func crossingAt(where: float): seq[Point] =
  ## Get reach crossing line square on, this far along it.
  REACH_SQUARE.mapIt (x: where, y: it.y)


func crossedBy(wavelength: float): seq[Point] =
  ## Get reach waving across `LINE_SAMPLED`, crossing at every zero of its cosine.
  (0..<POINT_COUNT).mapIt(
    (x: float(it) * STEP, y: WAVE_HEIGHT * cos(float(it) * STEP * 2 * PI / wavelength))
  )


func countZeros(wavelength: float): int =
  ## Count places cosine of this wavelength crosses nought over sampled span.
  ##   Derived from wavelength rather than counted off picture.
  ##     So law is stated against arithmetic, and never against what drawing did.
  var at = wavelength / 4
  while at < SPAN:
    inc result
    at += wavelength / 2



suite "Internal: Reach breaks":
  test "a break never eats either end of a reach":
    for i in 0..<POINT_COUNT:
      let runs = cutGapsAt(LINE_SAMPLED, crossingAt(float(i) * STEP), @[LINE_SAMPLED[i]])
      check runs.len > 0
      check runs[0][0] == LINE_SAMPLED[0]
      check runs[^1][^1] == LINE_SAMPLED[^1]


  test "a break falls where the lines cross":
    # Crossing within `RUN_SEEN + WIDTH_LINK / 2` (5.1) of either hand gets no
    #     break (`gapFor`); every other one is covered.  `BREAK / 2` skips that and more.
    for i in 0..<POINT_COUNT:
      let at = float(i) * STEP
      if at < BREAK / 2 or at > SPAN - BREAK / 2:
        continue
      let
        runs = cutGapsAt(LINE_SAMPLED, crossingAt(float(i) * STEP), @[LINE_SAMPLED[i]])
        gap = gapFor(at, SPAN, hidesAt(LINE_SAMPLED, crossingAt(at), LINE_SAMPLED[i]))
        drawn = runs.mapIt(lengthPolyline(it)).foldl(a + b, 0.0)
      check runs.len == 2
      # Reach loses exactly its gap, no more and no less.
      #   Bare test of crossing in no run passes gap cut to whole samples, which takes too much.
      check drawn =~ SPAN - (gap.shuts - gap.opens)


  test "a reach that crosses nothing is not broken":
    # Break says this line passes under that one.
    #   Where no crossing is, nothing is there to pass under.
    #     So break there states something no picture means.
    let beside = LINE_SAMPLED.mapIt((x: it.x, y: 20.0))
    check cutGap(LINE_SAMPLED, beside) == @[LINE_SAMPLED]


  test "a reach that is crossed is broken where it is crossed":
    let
      crossing = 30.0
      across = @[(x: crossing, y: -20.0), (x: crossing, y: 20.0)]
      runs = cutGap(LINE_SAMPLED, across)
    check runs.len == 2
    check runs[0][0] == LINE_SAMPLED[0]
    check runs[^1][^1] == LINE_SAMPLED[^1]
    check runs[0][^1].x < crossing and runs[1][0].x > crossing  # Gap spans crossing.


  test "a break sits on its crossing, not beside it":
    # Break says this line passes under that one, and it says it where
    #     they cross.  Gap pushed off to one side leaves crossing drawn whole
    #     and puts hole in line where nothing happens.
    for i in 0..<POINT_COUNT:
      let
        at = float(i) * STEP
        gap = gapFor(at, SPAN, hidesAt(LINE_SAMPLED, crossingAt(at), LINE_SAMPLED[i]))
      if gap.shuts <= gap.opens:
        continue
      check (gap.opens + gap.shuts) / 2 =~ at


  test "an uncrossed reach is drawn whole":
    let runs = cutGapsAt(LINE_SAMPLED, REACH_SQUARE, @[])
    check runs.len == 1
    check runs[0] == LINE_SAMPLED



suite "Internal: Crossings found":
  test "crossings close together are still separate crossings":
    # Crossing is where two reaches swap which side of one another they lie.
    #   So count of crossings is count of those swaps, and each earns break, whatever its spacing.
    #   Reach held as `COUNT_ROUTE` points doubles back inside handful of them.
    #     That puts two crossings within stroke of each other.
    #     Picture merging them states one over-under for two, opposite of what rule 14 asks.
    # First wavelength, `ON_ZEROS`, meets each crossing twice at one vertex.
    #   So it holds that duplicate fold drops second meeting and no more.
    for wavelength in WAVELENGTHS:
      let met = crossings(LINE_SAMPLED, crossedBy(wavelength))
      check met.len == countZeros(wavelength)  # rule 14


  test "crossings come out in order along first reach":
    # Which arm dives alternates from first crossing to last (rule 27).
    #   So order is load-bearing and not incidental.
    for wavelength in WAVELENGTHS:
      let met = crossings(LINE_SAMPLED, crossedBy(wavelength))
      for i in 1..<met.len:
        check met[i-1].x < met[i].x  # rule 27



#[ Drawn Length ]#

const  #  Lay run whose length compiler's virtual machine takes.
  SQUARE: seq[Point] = @[(0.0, 0.0), (3.0, 0.0), (3.0, 4.0)]
    ## Hold three corners: three-four-five triangle's two short sides.
  WALKED = lengthPolyline(SQUARE)
    ## Take length in compiler's virtual machine, which is what this suite is for.
    ##   Scene table is built as `const` (`draw/scene.nim`), so length runs there.
    ##     That is path ordinary call at run time never touches.
    ##   Nim 2.2.8 to 2.2.12 crashed there on float `result` nothing assigned first (issue 106).



suite "Internal: Drawn run":
  test "length of run is sum of its steps, taken at compile time":
    check WALKED =~ 7.0


  test "length of run is same taken at run time":
    check lengthPolyline(SQUARE) =~ WALKED


  test "run of one point, or none, is no length at all":
    check lengthPolyline(@[]) == 0.0
    check lengthPolyline(@[(1.0, 2.0)]) == 0.0
    const nothing = lengthPolyline(@[])
    check nothing == 0.0



suite "Internal: Angles of the drawing":
  test "an angle compares only through tolerance, and divides only by an angle":
    # Article IV.5: computed angle carries rounding, so exact `==` fails at build time.  Angle over
    #     plain number would stay degrees where turns are meant, so ratio takes angle under it.
    #   Calls that compile stand beside each refusal, so refusal is of operation, and not of call.
    check not compiles(90'deg == 90'deg) and not compiles(90'deg / 360.0)
    check not compiles(90'deg + 1.0)
    check compiles(90'deg =~ 90'deg) and 90'deg / 360'deg =~ 0.25


  test "a wind in turns is refused where an angle or a plain number is meant":
    # Article IV.2: workbench winds in whole turns, and drawing bears in degrees.
    #   So wind read as angle reads 360 times too short.
    #   `degrees` and `turns` cross between them.
    #   Calls that compile stand beside each refusal, so refusal is of type, and not of call.
    check not compiles(polar(0.0, 0.0, 1.0, 0.25'turns)) and compiles(polar(0.0, 0.0, 1.0, 90'deg))
    check not compiles(armOver(0.5)) and compiles(armOver(0.5'turns))
    check not compiles(1'turns == 1'turns) and not compiles(1'turns + 1.0)
    check degrees(0.25'turns) =~ 90'deg and turns(90'deg) =~ 0.25'turns


  test "a turn of the page crosses to degrees and back, over every whole degree and seeded turns":
    # Article IX.2: `degrees` and `turns` are inverses of each other.
    #   So each round trip gives back what it took, through tolerance.
    for whole in -720..720:
      let angle = Degrees(float(whole))
      check degrees(turns(angle)) =~ angle
    var random = initRand(31)
    for _ in 0..<SAMPLES_TURN_PAGE:
      let turn = Turns(random.rand(-4.0..4.0))
      check turns(degrees(turn)) =~ turn


  test "a wound reach takes its angles in degrees, and refuses radians as a plain number":
    # Article IV.2: `sin` takes radians, and drawing bears in degrees.
    #   So radians passed as plain number read 57 times too short.
    #   `wound` reads radians only inside itself.
    let (a, b) = ((x: 0.0, y: 0.0), (x: 10.0, y: 0.0))
    check not compiles(wound(a, b, b, 0.5, PI)) and not compiles(wound(a, b, b, 30'deg, PI))
    check compiles(wound(a, b, b, 30'deg, 180'deg))


  test "a turning without jump keeps each angle, steps short way round, and takes no angle at all":
    # Article IV.8: `continuous` read first angle of its input.
    #   So turning of none failed with index error (issue 1068, list of `src/`, row 41).
    # Each angle it gives is angle it took, modulo round.
    #   And it stands no more than half round from one before.
    var random = initRand(37)
    check continuous(@[]).len == 0
    for _ in 1..SAMPLES_TURNING:
      let
        angles = (0..<random.rand(1..8)).mapIt(Degrees(random.rand(-720.0..720.0)))
        turning = continuous(angles)
      check turning.len == angles.len
      for i, angle in turning:
        check wrap180(angle - angles[i]) =~ 0'deg
        if i > 0: check abs(angle - turning[i-1]) <= 180'deg



suite "Internal: Angles of the simulation":
  test "an angle in radians compares only through tolerance, at scale of whole round":
    # Article IV.5: computed angle carries rounding, so exact `==` fails at build time.
    #   Facing is taken modulo round, so floor of tolerance is whole round: 2π, as `Degrees` 360.
    #   Each angle stands half or twice tolerance off bound, since rounding decides there.
    #   Calls that compile stand beside each refusal, so refusal is of operation, and not of call.
    let edge = TOLERANCE_ABS * TAU
    check not compiles(Radians(PI) == Radians(PI)) and not compiles(Radians(PI) + 1.0)
    check compiles(Radians(PI) =~ Radians(PI)) and compiles(Radians(PI) + Radians(1.0))
    check Radians(0.5 * edge) =~ Radians(0.0) and not (Radians(2 * edge) =~ Radians(0.0))
    check Radians(PI + 0.5 * edge) =~ Radians(PI) and not (Radians(PI + 2 * edge) =~ Radians(PI))
    for far in [10.0 * TAU, -100.0 * TAU]:
      let scaled = TOLERANCE_ABS * abs(far)
      check Radians(far + 0.5 * scaled) =~ Radians(far)
      check not (Radians(far + 2 * scaled) =~ Radians(far))


  test "an angle in radians crosses to degrees and turns and back, as simulation reckoned it":
    # Article IV.2: simulation turns by radians, its tables give degrees, and it counts turns.
    #   So each crosses by name alone.
    #   `toRadians` keeps simulation's arithmetic to last bit: `x * PI / 180.0`, `2.0 * PI * turn`.
    #     Planner is chaotic, so that bit is expected to move its path, unmeasured.
    #   Trap: `degToRad` rounds 6 degrees one bit off it.
    #   Page's turns reach no radians, since page counts them other way about.
    check not compiles(sin(30'deg)) and not compiles(sin(0.25'turnsSimulation))
    check not compiles(toRadians(0.25'turns)) and compiles(toRadians(0.25'turnsSimulation))
    check compiles(sin(Radians(PI))) and compiles(sin(toRadians(30'deg)))
    check not compiles(toRadians(30.0)) and not compiles(Radians(PI) =~ 180'deg)
    check float(toRadians(6'deg)) == 6.0 * PI / 180.0  # Exact: simulation's arithmetic.
    check float(toRadians(6'deg)) != degToRad(6.0)  # Trap: one bit off.
    for whole in -720..720:
      let angle = Degrees(float(whole))
      check float(toRadians(angle)) == float(whole) * PI / 180.0  # Exact: simulation's arithmetic.
      check toDegrees(toRadians(angle)) =~ angle
      check toRadians(TurnsSimulation(angle / 360'deg)) =~ toRadians(angle)
      check float(toTurnsSimulation(toRadians(angle))) =~ angle / 360'deg
    var random = initRand(29)
    for _ in 0..<SAMPLES_TURN_SIMULATION:
      let turn = TurnsSimulation(random.rand(-4.0..4.0))
      check float(toRadians(turn)) == 2.0 * PI * float(turn)  # Exact: simulation's arithmetic.
      check toTurnsSimulation(toRadians(turn)) =~ turn
      check toRadians(float(turn) * 360'deg) =~ toRadians(turn)
      check toDegrees(toRadians(turn)) =~ float(turn) * 360'deg


  test "a turn of the simulation is refused where the page's turn, an angle or a number is meant":
    # Article IV.2: page counts turns clockwise seen from above, and simulation anticlockwise.
    #   So turn of one read as other turns couple other way about.
    #   `asks.toTurnsSimulation` alone crosses, and flips sign (`suites/test_asks.nim`).
    #   Calls that compile stand beside each refusal, so refusal is of type, and not of call.
    let (page, simulation) = (0.5'turns, 0.5'turnsSimulation)
    check not compiles(armOver(simulation)) and compiles(armOver(page))
    check not compiles(page + simulation) and not compiles(page =~ simulation)
    check not compiles(page < simulation) and compiles(simulation < simulation)
    check not compiles(polar(0.0, 0.0, 1.0, simulation)) and not compiles(Metres(1.0) =~ simulation)
    check not compiles(simulation == simulation) and not compiles(simulation + 1.0)
    check compiles(simulation =~ simulation) and compiles(simulation + simulation)



suite "Internal: Lengths of the simulation":
  test "a length in metres compares only through tolerance, with floor of one metre":
    # Article IV.5: computed length carries rounding, so exact `==` fails at build time.
    #   Floor of tolerance is one metre, as plain floats take it (STYLE.md §4).
    #   Each length stands half or twice tolerance off bound, since rounding decides there.
    #   Calls that compile stand beside each refusal, so refusal is of operation, and not of call.
    let edge = TOLERANCE_ABS
    check not compiles(Metres(1.0) == Metres(1.0)) and not compiles(Metres(1.0) + 1.0)
    check compiles(Metres(1.0) =~ Metres(1.0)) and compiles(Metres(1.0) + Metres(1.0))
    check not compiles(Metres(1.0) + Radians(1.0)) and not compiles(Metres(1.0) =~ 1'turns)
    check Metres(0.5 * edge) =~ Metres(0.0) and not (Metres(2 * edge) =~ Metres(0.0))
    check Metres(1.0 + 0.5 * edge) =~ Metres(1.0) and not (Metres(1.0 + 2 * edge) =~ Metres(1.0))
    for far in [10.0, -100.0]:
      let scaled = TOLERANCE_ABS * abs(far)
      check Metres(far + 0.5 * scaled) =~ Metres(far)
      check not (Metres(far + 2 * scaled) =~ Metres(far))


  test "a length in metres keeps the arithmetic the simulation reckoned it with as plain float":
    # Article IV.2: length crosses to plain float and back by conversion alone.
    #   Each operation on metres is float's own, so recording simulation writes moves by no bit.
    #   Ratio of two lengths is plain number, and only number scales or divides length.
    check not compiles(Metres(1.0) * Metres(1.0)) and not compiles(Metres(1.0) * 2.0)
    check compiles(2.0 * Metres(1.0)) and compiles(Metres(1.0) / 2.0)
    check Metres(1.0) / Metres(4.0) =~ 0.25
    var random = initRand(31)
    for _ in 0..<SAMPLES_LENGTH:
      let (a, b, by) = (random.rand(-3.0..3.0), random.rand(0.01..3.0), random.rand(-4.0..4.0))
      check float(Metres(a)) == a  # Exact: conversion alone.
      check float(Metres(a) + Metres(b)) == a + b  # Exact: float's arithmetic.
      check float(Metres(a) - Metres(b)) == a - b  # Exact: float's arithmetic.
      check float(by * Metres(a)) == by * a  # Exact: float's arithmetic.
      check float(Metres(a) / b) == a / b  # Exact: float's arithmetic.
      check Metres(a) / Metres(b) == a / b  # Exact: float's arithmetic.
      check float(min(Metres(a), Metres(b))) == min(a, b)  # Exact: float's arithmetic.
      check float(max(Metres(a), Metres(b))) == max(a, b)  # Exact: float's arithmetic.
      check float(abs(Metres(a))) == abs(a) and float(-Metres(a)) == -a  # Exact: sign alone.
      check (Metres(a) < Metres(b)) == (a < b) and (Metres(a) <= Metres(b)) == (a <= b)
      check $Metres(a) == $a



suite "Internal: Lengths of the drawing":
  test "a length is nought within tolerance of one body, and a reach of none is its point":
    # Article IV.5: zero test of drawing takes radius of one body as its scale.
    #   So tolerance grows with what drawing measures.
    #   Reach of nought length takes distance to its one point.
    #   Each length stands half or twice tolerance off bound, since rounding decides length on it.
    let
      edge = TOLERANCE_ABS * RADIUS_BODY
      (inside, outside) = (0.5 * edge, 2 * edge)
      (p, q) = ((x: 3.0, y: 4.0), (x: 0.0, y: 0.0))
    check isNought(inside, RADIUS_BODY) and isNought(-inside, RADIUS_BODY)
    check not isNought(outside, RADIUS_BODY)
    check isNoughtSquare(inside^2, RADIUS_BODY^2) and not isNoughtSquare(outside^2, RADIUS_BODY^2)
    check nearestOn(@[p, p], q) =~ 5.0



suite "Internal: Crest of a reach":
  test "a reach crests where it stands furthest off its chord, and a reach along it has no crest":
    # Hold rule 24's reading through `crestReach`.
    #   Offset that rounding could give, or chord of no length, is no crest.
    #   Each offset stands half or twice tolerance of one body off bound.
    let
      edge = TOLERANCE_ABS * RADIUS_BODY
      crest = crestReach(@[(x: 0.0, y: 0.0), (x: 10.0, y: 30.0), (x: 40.0, y: 0.0)])
    check crest.isSome and crest.get.at =~ 0.25 and crest.get.offset =~ 30.0
    check crestReach(@[(x: 0.0, y: 0.0), (x: 20.0, y: 0.5 * edge), (x: 40.0, y: 0.0)]).isNone
    check crestReach(@[(x: 0.0, y: 0.0), (x: 20.0, y: 2 * edge), (x: 40.0, y: 0.0)]).isSome
    check crestReach(@[(x: 0.0, y: 0.0), (x: 20.0, y: 30.0), (x: 0.0, y: 0.0)]).isNone



suite "Internal: Hand-over to swan":
  test "the snake gains about a quarter of its swing over the last hundredth of a turn":
    # Hold cost that doc of `EASE_SWAN_OPEN` gives, at either facing of swan.
    for is_face_to_back in [false, true]:
      let
        snake = other(straightArm(1.5'turns, is_face_to_back))
        gain = shareWind(1.5'turns, snake, is_face_to_back) -
            shareWind(1.49'turns, snake, is_face_to_back)
      check abs(gain - 0.262) < GAIN_PRINTED  # `draw/route.nim`, `EASE_SWAN_OPEN`
