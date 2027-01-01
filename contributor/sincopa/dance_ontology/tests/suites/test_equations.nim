## Hold step that many small claims give to what makes it best: no unknown can ease them further.
##
##   Claims are drawn, and name moments, what those share, and marks, as rooms do.
##     Counts of moments stand on both sides of tile in which sums are split.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, options, random, unittest]

import ../../capture/equations
import ../../simulation/vector


type
  Sight = object  ## Define what both claims of one look are.
    mark, moment: int
    values: array[2, float]
    own: array[2, Own]
    touches: Touches
    shared: array[2, Touched]
    marked: array[2, Vector]

  Claims = object  ## Define claims that were drawn: one for each unknown, and those of looks.
    moments: int
    values: seq[float]  ## Hold what each unknown misses by alone.
    ties: seq[float]  ## Hold how firmly that ties it.
    sights: seq[Sight]

const
  MOMENTS = [1, 2, 5, 11, 30]  ## Draw claims about so many moments: 57 to 318 unknowns.
  MARKS = 12
  LOOKS = 8  ## Let each mark be seen so many times.
  LEFT_MOST = 1e-7  ## Let claims still pull at unknown by so much, where each slope is about one.
  LEFT_EASED = 1e-2  ## Let them pull by so much where split of other claims gave step.
  NUDGE = 0.05  ## Move each slope by such share of its size from one round to next.
  LOOSE = 1e-5  ## Hold unknowns of first moment by such share of what ties others.


proc vector(rng: var Rand): Vector =
  ## Draw vector of about unit size.
  (rng.gauss, rng.gauss, rng.gauss)


proc drawn(rng: var Rand, moments: int): Claims =
  ## Draw one claim for each unknown, which ties it, and looks at marks, which tie all of them.
  result.moments = moments
  for _ in 1..EACH * moments + SHARED:
    result.values.add rng.gauss
    result.ties.add 1.0
  for mark in 0..<MARKS:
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


proc nudged(rng: var Rand, claims: Claims): Claims =
  ## Move each claim some, as round of solver does.
  result = claims
  for value in result.values.mitems: value = rng.gauss
  for sight in result.sights.mitems:
    for axis in 0..1:
      sight.values[axis] = rng.gauss
      for slope in sight.own[axis].mitems: slope += NUDGE * rng.gauss
      for slope in sight.shared[axis].mitems: slope += NUDGE * rng.gauss
      sight.marked[axis] = sight.marked[axis] + rng.vector * NUDGE


func loosened(claims: Claims): Claims =
  ## Leave first moment nearly free: no look names it, and little ties it.
  result = claims
  for i in 0..<EACH: result.ties[i] = LOOSE
  for sight in result.sights.mitems:
    if sight.moment == 0: sight.own = default(array[2, Own])


func toEquations(claims: Claims): Equations =
  ## Add up all claims.
  result = initEquations(claims.moments, MARKS)
  for i, value in claims.values: result.claim(value, [(i, claims.ties[i])])
  for sight in claims.sights:
    result.claim(sight.mark, sight.moment, sight.values, sight.own, sight.touches, sight.shared,
      sight.marked)


func left(claims: Claims, step: Step): float =
  ## Get most that all claims together still pull at one unknown, once step is made.
  var
    pulls = newSeq[float](claims.values.len)
    pulls_mark = newSeq[Vector](MARKS)
  let base = EACH * claims.moments
  for i, value in claims.values:
    let moved = if i < base: step.moments[i div EACH][i mod EACH] else: step.shared[i-base]
    pulls[i] = claims.ties[i] * (value + claims.ties[i] * moved)
  for sight in claims.sights:
    for axis in 0..1:
      var left = sight.values[axis] + dot(sight.marked[axis], step.marks[sight.mark])
      for a in 0..<EACH: left += sight.own[axis][a] * step.moments[sight.moment][a]
      for k, a in sight.touches: left += sight.shared[axis][k] * step.shared[a]
      for a in 0..<EACH: pulls[EACH*sight.moment+a] += left * sight.own[axis][a]
      for k, a in sight.touches: pulls[base+a] += left * sight.shared[axis][k]
      pulls_mark[sight.mark] = pulls_mark[sight.mark] + sight.marked[axis] * left
  for pull in pulls: result = max(result, abs(pull))
  for pull in pulls_mark: result = max(result, norm(pull))



suite "Internal: Equations":
  test "step is one from which no unknown can ease claims, for each count of moments":
    for moments in MOMENTS:
      var rng = initRand(moments)
      let
        claims = rng.drawn(moments)
        step = claims.toEquations.solved(0.0)
      checkpoint $moments & " moments"
      check step.isSome
      check claims.left(step.get) < LEFT_MOST


  test "step is same one by split of round before, and by one that fits nothing":
    for moments in MOMENTS:
      var
        rng = initRand(moments)
        half: Triangle
      let
        before = rng.drawn(moments)
        claims = rng.nudged(before)
        other = rng.drawn(moments)
      checkpoint $moments & " moments"
      check before.toEquations.solved(0.0, half).isSome
      for next in [claims, other]:
        let step = next.toEquations.solved(0.0, half)
        check step.isSome
        check next.left(step.get) < LEFT_EASED


  test "step is same one by split that left some unknowns nearly free":
    for moments in MOMENTS:
      var
        rng = initRand(moments)
        half: Triangle
      let claims = rng.drawn(moments)
      checkpoint $moments & " moments"
      check claims.loosened.toEquations.solved(0.0, half).isSome
      let step = claims.toEquations.solved(0.0, half)
      check step.isSome
      check claims.left(step.get) < LEFT_EASED


  test "sums are split anew only where they changed much":
    var
      rng = initRand(MOMENTS[^1])
      half: Triangle
    let before = rng.drawn(MOMENTS[^1])
    check before.toEquations.solved(0.0, half).isSome
    let first = half
    check rng.nudged(before).toEquations.solved(0.0, half).isSome
    check half == first
    check rng.drawn(MOMENTS[^1]).toEquations.solved(0.0, half).isSome
    check half != first


  test "unknown that no claim names stays where it is, and claim that is no number gives no step":
    var equations = initEquations(1, 0)
    for i in 1..<EACH + SHARED: equations.claim(1.0, [(i, 1.0)])
    let step = equations.solved(0.0)
    check step.isSome
    check step.get.moments[0][0] == 0.0  # Exact: nothing pulls at it.
    equations.claim(1.0, [(0, NaN)])
    check equations.solved(0.0).isNone
