## Hold step that many small claims give to what makes it best: no unknown can ease them further.
##
##   Claims are drawn, and name moments, what those share, and marks, as rooms do.
##     Counts of moments stand on both sides of piece of film that is solved by itself.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, importutils, math, options, random, unittest]

import ../../capture/equations {.all.}
import ../../simulation/vector

privateAccess(Equations)
privateAccess(Guide)
privateAccess(Piece)
privateAccess(Square)
privateAccess(Tie)


type
  Sight = object  ## Define what both claims of one look are.
    mark, moment: int
    values: array[2, float]
    own: array[2, Own]
    touches: Touches
    shared: array[2, Touched]
    marked: array[2, Vector]

  Bond = object  ## Define claim about two moments beside each other.
    value: float
    slopes: seq[tuple[at: int, slope: float]]

  Claims = object  ## Define claims that were drawn: of each unknown, of neighbours, and of looks.
    standings: seq[Standing]  ## Hold how moments go as film moves as one body.
    marks: int
    values: seq[float]  ## Hold what each unknown misses by alone.
    ties: seq[float]  ## Hold how firmly that ties it.
    bonds: seq[Bond]
    sights: seq[Sight]

const
  MOMENTS = [1, 2, 6, 7, 25, 80]
    ## Draw claims about so many moments: 57 to 768 unknowns, in one piece of film to 14.
  LOOKS = 8  ## Let each mark be seen so many times.
  LEFT_LITTLE = 1e-10  ## Ask for step until such share of it is left.
  LEFT_MOST = 1e-6  ## Let claims still pull at unknown by so much then, where slopes are about one.
  LEFT_EASED: array[bool, float] = [1e-3, 3e-3]
    ## Let step of one round miss such share of what best one gains, where guide hides what is free,
    ##     and more where claims are those of film: 0.0016 when set. Of 60 other films, one missed
    ##     0.019, and nine in ten missed 0.003 at most.
  DAMPINGS = [0.0, 0.1, 10.0]
  NUDGE = 0.1  ## Weigh each look by so much more or less from one round to next.
  DRAWS = 2000  ## Draw claims so many times: their spread is then known within 2%, one spread.
  LOOSE = 1e-5  ## Hold unknowns of first moment by such share of what ties others.

const  #  Set how film is drawn.
  LENGTHS = [60, 240, 1500]  ## Draw films of so many moments: 12 seconds to five minutes.
  LENGTHS_STALE = [30, 60, 120, 240]
  WAYS_MOST: array[bool, array[3, int]] = [[31, 57, 74], [31, 57, 74]]
    ## Let step of each ask for so many ways at most, where moments stand even and where film
    ##     pauses: 28, 53 and 70 when set, and one more with pauses. Without any one part of guide,
    ##     first one asked for 38 to 400.
  LENGTH_LONGEST = 3000
  LENGTH_CUT = 600
    ## Draw film so long that its step is cut short where nothing says how it moves as one body: at
    ##     240, one of two steps was.
  LENGTHS_ROUND = [30, 60, 120]
  MISSED_ROUND = 3e-4  ## Let step of one round of film miss such share of what best one gains.
  SPREAD_OFF = 0.005
  LEFT_LONG = 1e-5  ## Ask for so much that step takes more ways than tire guide by themselves.
  APART = 0.2  ## Let moments be so many seconds apart.
  PAUSE = (each: 40, seconds: 8.0)  ## Let film pause for so long after each so many moments.
  START: Vector = (2.9, 1.1, 1.7)  ## Let phone begin there.
  STEP = 0.1  ## Let phone move by about so many metres from one to next.
  FAR = 3.0  ## Let marks stand about so many metres off.
  FREE = 1e-3  ## Hold each unknown by so little that only its neighbours and looks tie it.
  FIRMNESS = 30.0  ## Let chip tie moments so much more firmly than one look does.
  SHARE_FILM = 0.1  ## Let what all share move looks by such share of what place does.


proc vector(rng: var Rand): Vector =
  ## Draw vector of about unit size.
  (rng.gauss, rng.gauss, rng.gauss)


proc drawn(rng: var Rand, moments: int): Claims =
  ## Draw claims that tie each unknown, those beside it, and looks at marks, which tie all of them.
  result = Claims(standings: newSeq[Standing](moments), marks: moments + 11)
  for _ in 1..EACH * moments + SHARED:
    result.values.add rng.gauss
    result.ties.add 1.0
  for moment in 1..<moments:
    for a in 0..<EACH:
      result.bonds.add Bond(value: rng.gauss, slopes: @[
        (EACH * moment + a, rng.gauss), (EACH * (moment - 1) + rng.rand(EACH - 1), rng.gauss)])
  for mark in 0..<result.marks:
    for _ in 1..LOOKS:
      var
        sight = Sight(mark: mark, moment: rng.rand(moments - 1))
        places: seq[int]
      for place in 0..<SHARED: places.add place
      rng.shuffle places
      for k, place in sorted(places.toOpenArray(0, EACH_SIGHT - 1)): sight.touches[k] = place
      for axis in 0..1:
        sight.values[axis] = rng.gauss
        for slope in sight.own[axis].mitems: slope = rng.gauss
        for slope in sight.shared[axis].mitems: slope = rng.gauss
        sight.marked[axis] = rng.vector
      result.sights.add sight


func standing(at: float; place, speed: Vector): Standing =
  ## Say how moment goes as film moves as one body; turns of phone are told in axes of room here.
  result.at = at
  for k, axis in [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)]:
    let
      axis: Vector = axis
      (round, round_speed) = (cross(axis, place), cross(axis, speed))
    result.body[k][k] = 1.0
    result.body[3+k] = [round.x, round.y, round.z, round_speed.x, round_speed.y, round_speed.z,
      axis.x, axis.y, axis.z]


proc filmed(rng: var Rand; moments: int; is_paused = false): Claims =
  ## Draw claims as film and chip make them, so that film bends, turns and grows at little cost.
  ##   Mark is seen across line of sight alone, by moments that stand close together.
  ##   Moments stand even, or film pauses now and then, as solver sees phone that lies still.
  result = rng.drawn(moments)
  for i in 0..<EACH * moments: result.ties[i] = FREE

  # Let phone wander, and put marks round it.
  var
    ats: seq[float]
    path: seq[Vector]
    marks: seq[Vector]
  for i in 0..<moments:
    ats.add APART * float(i) + (if is_paused: PAUSE.seconds * float(i div PAUSE.each) else: 0.0)
  for i in 0..<moments: path.add (if i > 0: path[^1] else: START) + rng.vector * STEP
  for mark in 0..<result.marks:
    marks.add path[clamp(mark - 5, 0, moments - 1)] + rng.vector.unit.get * FAR
  for i, sight in result.sights.mpairs:
    sight.moment = clamp(sight.mark - 9, 0, moments - LOOKS) + i mod LOOKS
    let
      way = marks[sight.mark] - path[sight.moment]
      side = way.unit.get.perpendicular
    for axis, across in [side, cross(way.unit.get, side)]:
      let turned = cross(across, way)
      sight.marked[axis] = across
      sight.own[axis] = [
        -across.x, -across.y, -across.z, 0.0, 0.0, 0.0, turned.x, turned.y, turned.z]
      for slope in sight.shared[axis].mitems: slope = SHARE_FILM * slope

  # Let chip carry it from each moment to next: speed tells place.
  result.bonds.setLen 0
  for moment in 1..<moments:
    for a in 0..<EACH:
      let (now, before) = (EACH * moment + a, EACH * (moment - 1) + a)
      var bond = Bond(value: rng.gauss, slopes: @[(now, FIRMNESS), (before, -FIRMNESS)])
      if a < 3: bond.slopes.add (before + 3, -FIRMNESS * (ats[moment] - ats[moment-1]))
      result.bonds.add bond

  for i, place in path:
    let speed = if i == path.high: default(Vector)
                else: (path[i+1] - place) * (1.0 / (ats[i+1] - ats[i]))
    result.standings[i] = standing(ats[i], place, speed)


func weigh(sight: var Sight, weight: float) =
  ## Let look pull so many times as hard.
  for axis in 0..1:
    for slope in sight.own[axis].mitems: slope *= weight
    for slope in sight.shared[axis].mitems: slope *= weight
    sight.marked[axis] = sight.marked[axis] * weight


proc nudged(rng: var Rand, claims: Claims): Claims =
  ## Draw anew what each claim misses by, and weigh each look anew, as round of solver does.
  result = claims
  for value in result.values.mitems: value = rng.gauss
  for bond in result.bonds.mitems: bond.value = rng.gauss
  for sight in result.sights.mitems:
    sight.weigh 1.0 + NUDGE * rng.gauss
    for value in sight.values.mitems: value = rng.gauss


func loosened(claims: Claims): Claims =
  ## Leave first moment nearly free: no look and no neighbour names it, and little ties it.
  result = claims
  for i in 0..<EACH: result.ties[i] = LOOSE
  for bond in result.bonds.mitems:
    if bond.slopes[1].at < EACH: bond.slopes.setLen 0
  for sight in result.sights.mitems:
    if sight.moment == 0: sight.own = default(array[2, Own])


func toEquations(claims: Claims): Equations =
  ## Add up all claims.
  result = initEquations(claims.standings, claims.marks)
  for i, value in claims.values: result.claim(value, [(i, claims.ties[i])])
  for bond in claims.bonds: result.claim(bond.value, bond.slopes)
  for sight in claims.sights:
    result.claim(sight.mark, sight.moment, sight.values, sight.own, sight.touches, sight.shared,
      sight.marked)


func moved(step: Step, i: int): float =
  ## Get step of unknown by its place.
  let base = EACH * step.moments.len
  if i < base: step.moments[i div EACH][i mod EACH] else: step.shared[i-base]


func still(claims: Claims): Step =
  ## Get step that moves nothing.
  Step(moments: newSeq[Own](claims.standings.len), marks: newSeq[Vector](claims.marks))


func left(claims: Claims, step: Step): tuple[pull, cost: float] =
  ## Get most that all claims together still pull at one unknown, once step is made, and what they
  ##     miss by then, each squared.
  var
    pulls = newSeq[float](claims.values.len)
    pulls_mark = newSeq[Vector](claims.marks)
  let base = EACH * claims.standings.len
  for i, value in claims.values:
    let left = value + claims.ties[i] * step.moved(i)
    pulls[i] = claims.ties[i] * left
    result.cost += left * left
  for bond in claims.bonds:
    var left = bond.value
    for (at, slope) in bond.slopes: left += slope * step.moved(at)
    for (at, slope) in bond.slopes: pulls[at] += left * slope
    result.cost += left * left
  for sight in claims.sights:
    for axis in 0..1:
      var left = sight.values[axis] + dot(sight.marked[axis], step.marks[sight.mark])
      for a in 0..<EACH: left += sight.own[axis][a] * step.moments[sight.moment][a]
      for k, a in sight.touches: left += sight.shared[axis][k] * step.shared[a]
      for a in 0..<EACH: pulls[EACH*sight.moment+a] += left * sight.own[axis][a]
      for k, a in sight.touches: pulls[base+a] += left * sight.shared[axis][k]
      pulls_mark[sight.mark] = pulls_mark[sight.mark] + sight.marked[axis] * left
      result.cost += left * left
  for pull in pulls: result.pull = max(result.pull, abs(pull))
  for pull in pulls_mark: result.pull = max(result.pull, norm(pull))



suite "Internal: Equations":
  test "step is one from which no unknown can ease claims, for each count of moments":
    for moments in MOMENTS:
      var
        rng = initRand(moments)
        guide: Guide
      let
        claims = rng.drawn(moments)
        step = claims.toEquations.solved(0.0, guide, LEFT_LITTLE)
      checkpoint $moments & " moments, " & $guide.ways & " ways"
      check step.isSome
      check claims.left(step.get).pull < LEFT_MOST


  test "step says by how much it eases claims, also where it is damped or guide is made anew":
    for moments in MOMENTS:
      for damping in DAMPINGS:
        var
          rng = initRand(moments)
          guide: Guide
        let claims = rng.drawn(moments)
        check claims.loosened.toEquations.solved(damping, guide).isSome  # It fits claims badly.
        for step in [claims.toEquations.solved(damping, LEFT_LITTLE),
            claims.toEquations.solved(damping, guide, LEFT_LITTLE)]:
          let gain = claims.left(claims.still).cost - claims.left(step.get).cost
          checkpoint $moments & " moments, damped by " & $damping & ": " & $step.get.gain & " of " &
            $gain
          check abs(step.get.gain / gain - 1.0) < 1e-6


  test "step of one round gains nearly what best one does, whatever guide tells its ways":
    for moments in LENGTHS_ROUND:
      var
        rng = initRand(moments)
        guide: Guide
      let
        before = rng.filmed(moments)
        claims = rng.nudged(before)
        best = claims.left(claims.toEquations.solved(0.0, LEFT_LITTLE).get).cost
        whole = claims.left(claims.still).cost - best
      var guides = @[guide]
      check before.toEquations.solved(0.0, guide).isSome
      guides.add guide
      check rng.drawn(moments).toEquations.solved(0.0, guide).isSome
      guides.add guide
      for guide in guides.mitems:
        let step = claims.toEquations.solved(0.0, guide).get
        checkpoint $moments & " moments: misses " & $((claims.left(step).cost - best) / whole)
        check step.is_near
        check claims.left(step).cost - best < MISSED_ROUND * whole


  test "step is same one by guide of round before, and by one that fits nothing":
    for moments in MOMENTS:
      var
        rng = initRand(moments)
        guide: Guide
      let
        before = rng.drawn(moments)
        claims = rng.nudged(before)
        other = rng.drawn(moments)
      checkpoint $moments & " moments"
      check before.toEquations.solved(0.0, guide).isSome
      for next in [claims, other]:
        let step = next.toEquations.solved(0.0, guide, LEFT_LITTLE)
        check step.isSome
        check next.left(step.get).pull < LEFT_MOST


  test "step gains what best one does by guide that left some unknowns nearly free":
    for is_film in [false, true]:
      for moments in (if is_film: @LENGTHS_STALE else: @MOMENTS):
        var
          rng = initRand(moments)
          guide: Guide
        let
          claims = if is_film: rng.filmed(moments) else: rng.drawn(moments)
          best = claims.left(claims.toEquations.solved(0.0, LEFT_LITTLE).get).cost
        check claims.loosened.toEquations.solved(0.0, guide).isSome
        let
          step = claims.toEquations.solved(0.0, guide)
          missed = (claims.left(step.get).cost - best) / (claims.left(claims.still).cost - best)
        checkpoint $moments & " moments, film " & $is_film & ": misses " & $missed
        check missed < LEFT_EASED[is_film]


  test "guide that tires gives way to new one, which asks for no more ways than one that is first":
    for moments in LENGTHS_ROUND:
      var
        rng = initRand(moments)
        guide, fresh: Guide
      let claims = rng.filmed(moments)
      check claims.loosened.toEquations.solved(0.0, guide).isSome
      let before = guide.pieces
      check claims.toEquations.solved(0.0, guide).isSome
      check claims.toEquations.solved(0.0, fresh).isSome
      checkpoint $moments & " moments, " & $guide.ways & " ways, and first " & $fresh.ways
      check (guide.pieces != before)  # Parentheses keep numbers of both out of report.
      check guide.ways <= fresh.ways


  test "step of film asks for few ways, however long it is, and also where it pauses":
    for is_paused in [false, true]:
      for i, moments in LENGTHS:
        var
          rng = initRand(moments)
          guide: Guide
        let step = rng.filmed(moments, is_paused).toEquations.solved(0.0, guide)
        checkpoint $moments & " moments, paused " & $is_paused & ": " & $guide.ways & " ways"
        check step.isSome
        check guide.ways <= WAYS_MOST[is_paused][i]


  test "picture that shows mark twice weighs in piece as both looks together":
    var
      rng = initRand(1)
      ties = [Tie(moment: 0), Tie(moment: 1), Tie(moment: 1)]
      both = [Tie(moment: 0), Tie(moment: 1)]
    for i, tie in ties.mpairs:
      for axis in 0..2:
        for a in 0..<EACH:
          tie.gives[axis][a] = rng.gauss
          both[min(i, 1)].gives[axis][a] += tie.gives[axis][a]
    var apart, together = @[Piece(
      moments: 0..1, square: Square(count: 2 * EACH, gives: newSeq[float](4 * EACH * EACH)))]
    apart.ease ties, [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)]
    together.ease both, [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)]
    for i, give in apart[0].square.gives: check abs(give - together[0].square.gives[i]) < 1e-12


  test "film has so many joints at most, however long it is":
    var rng = initRand(LENGTH_LONGEST)
    for moments in [LENGTHS[1], JOINTS_MOST * (MOMENTS_PIECE + 1) - 1, LENGTH_LONGEST]:
      let (bends, joints) = rng.filmed(moments).toEquations.toBends
      checkpoint $moments & " moments, " & $joints & " joints"
      check bends.len == moments
      check joints in min(moments div MOMENTS_PIECE, JOINTS_MOST div 2) .. JOINTS_MOST


  test "number is said to be off by as much as it strays once each claim is off by one":
    var rng = initRand(3)
    let claims = rng.drawn(MOMENTS[1])
    var slopes = claims.still
    for own in slopes.moments.mitems:
      for slope in own.mitems: slope = rng.gauss
    for slope in slopes.shared.mitems: slope = rng.gauss
    for mark in slopes.marks.mitems: mark = rng.vector

    # Draw what each claim misses by anew each time, and read number off step.
    var strays = 0.0
    for _ in 1..DRAWS:
      var drawn = claims
      for value in drawn.values.mitems: value = rng.gauss
      for bond in drawn.bonds.mitems: bond.value = rng.gauss
      for sight in drawn.sights.mitems:
        for value in sight.values.mitems: value = rng.gauss
      let step = drawn.toEquations.solved(0.0).get
      var number = 0.0
      for i, own in step.moments:
        for k, value in own: number += value * slopes.moments[i][k]
      for k, value in step.shared: number += value * slopes.shared[k]
      for i, mark in step.marks: number += dot(mark, slopes.marks[i])
      strays += number * number / float(DRAWS)
    let spread = claims.toEquations.spread(slopes)
    checkpoint $spread & " of " & $sqrt(strays)
    check abs(spread.get / sqrt(strays) - 1.0) < 4.0 / sqrt(2.0 * float(DRAWS))


  test "number of film is said to be off by what best step says, though ways end sooner":
    var rng = initRand(LENGTHS[0])
    let claims = rng.filmed(LENGTHS[0])
    for at in [0, LENGTHS[0] div 2, LENGTHS[0] - 1]:  # Ask how far one moment is along film.
      var
        slopes = claims.still
        asked = claims
      slopes.moments[at][0] = 1.0
      for value in asked.values.mitems: value = 0.0
      for bond in asked.bonds.mitems: bond.value = 0.0
      for sight in asked.sights.mitems: sight.values = [0.0, 0.0]
      var equations = asked.toEquations
      equations.push[EACH*at] = 1.0
      let
        best = sqrt(equations.solved(1e-9, LEFT_LITTLE).get.gain)
        spread = claims.toEquations.spread(slopes).get
      checkpoint "moment " & $at & ": " & $spread & " of " & $best
      check abs(spread / best - 1.0) < SPREAD_OFF


  test "step that is cut short says so, and then nothing says how far number may be off":
    var
      rng = initRand(LENGTH_CUT)
      claims = rng.filmed(LENGTH_CUT)
    for standing in claims.standings.mitems: standing.body = default(Standing).body
    let step = claims.toEquations.solved(0.0, LEFT_LITTLE)
    check step.isSome and not step.get.is_near
    var slopes = claims.still
    slopes.moments[0][0] = 1.0
    check claims.toEquations.spread(slopes).isNone


  test "guide is made anew only where claims changed much":
    var
      rng = initRand(LENGTHS[0])
      guide: Guide
    let before = rng.filmed(LENGTHS[0])
    check before.toEquations.solved(0.0, guide, LEFT_LONG).isSome
    let
      first = guide.pieces
      ways = guide.ways
    check rng.nudged(before).toEquations.solved(0.0, guide, LEFT_LONG).isSome
    checkpoint $guide.ways & " ways after " & $ways
    check guide.ways > WAYS_TIRED  # Else it could not be told from guide that tires by itself.
    check (guide.pieces == first)  # Parentheses keep numbers of both out of report.
    check rng.drawn(LENGTHS[0]).toEquations.solved(0.0, guide, LEFT_LONG).isSome
    check (guide.pieces != first)


  test "unknown that no claim names stays where it is, and claim that is no number gives no step":
    var equations = initEquations([Standing()], 0)
    for i in 1..<EACH + SHARED: equations.claim(1.0, [(i, 1.0)])
    let step = equations.solved(0.0)
    check step.isSome
    check step.get.moments[0][0] == 0.0  # Exact: nothing pulls at it.
    equations.claim(1.0, [(0, NaN)])
    check equations.solved(0.0).isNone
