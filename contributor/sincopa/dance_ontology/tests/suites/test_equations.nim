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
    values: seq[float]
    sights: seq[Sight]

const
  MOMENTS = [1, 2, 5, 11, 30]  ## Draw claims about so many moments: 57 to 318 unknowns.
  MARKS = 12
  LOOKS = 8  ## Let each mark be seen so many times.
  LEFT_MOST = 1e-7  ## Let claims still pull at unknown by so much, where each slope is about one.
  LEFT_EASED = 1e-2  ## Let them pull by so much where split of other claims gave step.
  NUDGE = 0.05  ## Move each slope by such share of its size from one round to next.


proc vector(rng: var Rand): Vector =
  ## Draw vector of about unit size.
  (rng.gauss, rng.gauss, rng.gauss)


proc drawn(rng: var Rand, moments: int): Claims =
  ## Draw one claim for each unknown, which ties it, and looks at marks, which tie all of them.
  result.moments = moments
  for _ in 1..EACH * moments + SHARED: result.values.add rng.gauss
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


func toEquations(claims: Claims): Equations =
  ## Add up all claims.
  result = initEquations(claims.moments, MARKS)
  for i, value in claims.values: result.claim(value, [(i, 1.0)])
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
    pulls[i] = value +
      (if i < base: step.moments[i div EACH][i mod EACH] else: step.shared[i-base])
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


  test "claims that leave unknown free give no step":
    var equations = initEquations(1, 0)
    for i in 1..<EACH + SHARED: equations.claim(1.0, [(i, 1.0)])
    equations.claim(1.0, [(0, NaN)])
    check equations.solved(0.0).isNone
