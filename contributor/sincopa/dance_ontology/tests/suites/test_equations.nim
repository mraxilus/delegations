## Hold step that many small claims give to what makes it best: no unknown can ease them further.
##
##   Claims are drawn, and name moments, what those share, and marks, as rooms do.
##     Counts of moments stand on both sides of tile in which sums are split.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, random, unittest]

import ../../capture/equations
import ../../simulation/vector


const
  MOMENTS = [1, 2, 5, 11, 30]  ## Draw claims about so many moments: 57 to 318 unknowns.
  MARKS = 12
  LOOKS = 8  ## Let each mark be seen so many times.
  LEFT_MOST = 1e-7  ## Let claims still pull at unknown by so much, where each slope is about one.


proc vector(rng: var Rand): Vector =
  ## Draw vector of about unit size.
  (rng.gauss, rng.gauss, rng.gauss)


suite "Internal: Equations":
  test "step is one from which no unknown can ease claims, for each count of moments":
    for moments in MOMENTS:
      var
        rng = initRand(moments)
        equations = initEquations(moments, MARKS)
        pulls = newSeq[float](EACH * moments + SHARED)  # Hold how claims pull after step.
        pulls_mark = newSeq[Vector](MARKS)
      type Sight = object  # Define what both claims of one look were.
        mark, moment: int
        values: array[2, float]
        own: array[2, Own]
        shared: array[2, Common]
        marked: array[2, Vector]
      var sights: seq[Sight]

      # Tie each unknown by one claim of its own, and then all of them by looks at marks.
      var own_values = newSeq[float](pulls.len)
      for i, value in own_values.mpairs:
        value = rng.gauss
        equations.claim(value, [(i, 1.0)])
      for mark in 0..<MARKS:
        for _ in 1..LOOKS:
          var sight = Sight(mark: mark, moment: rng.rand(moments - 1))
          for axis in 0..1:
            sight.values[axis] = rng.gauss
            for slope in sight.own[axis].mitems: slope = rng.gauss
            for slope in sight.shared[axis].mitems: slope = rng.gauss
            sight.marked[axis] = rng.vector
          equations.claim(
            sight.mark, sight.moment, sight.values, sight.own, sight.shared, sight.marked)
          sights.add sight
      let step = equations.solved(0.0)
      check step.isSome

      # Add up how each claim still pulls at each unknown.
      for i, value in own_values:
        let moved =
          if i < EACH * moments: step.get.moments[i div EACH][i mod EACH]
          else: step.get.shared[i-EACH*moments]
        pulls[i] += value + moved
      for sight in sights:
        for axis in 0..1:
          var left = sight.values[axis] + dot(sight.marked[axis], step.get.marks[sight.mark])
          for a in 0..<EACH: left += sight.own[axis][a] * step.get.moments[sight.moment][a]
          for a in 0..<SHARED: left += sight.shared[axis][a] * step.get.shared[a]
          for a in 0..<EACH: pulls[EACH*sight.moment+a] += left * sight.own[axis][a]
          for a in 0..<SHARED: pulls[EACH*moments+a] += left * sight.shared[axis][a]
          pulls_mark[sight.mark] = pulls_mark[sight.mark] + sight.marked[axis] * left
      checkpoint $moments & " moments"
      for pull in pulls: check abs(pull) < LEFT_MOST
      for pull in pulls_mark: check norm(pull) < LEFT_MOST
