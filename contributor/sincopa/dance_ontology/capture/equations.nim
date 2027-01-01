## Weigh many small claims about moments of phone and marks of room, and find what suits all best.
##
##   |-----------|-----------------------------------------------------------------------|
##   | Code      | Meaning                                                               |
##   |-----------|-----------------------------------------------------------------------|
##   | Equations | sums of all claims, for moments, for what they share, and for marks   |
##   | claim     | one number that should be nought, and how each unknown moves it       |
##   | solved    | step of each unknown that brings all claims nearest to nought         |
##   | spread    | how far number may be off that unknowns make                          |
##   | Triangle  | sums of one round, or lower half that they split into                 |
##   |-----------|-----------------------------------------------------------------------|
##
##   Claim about mark names one moment at most, so marks hang on moments alone and never on
##       each other. Each mark is then solved away first, which leaves moments (Schur).
##     Room of 1,400 marks and 71 moments is then 650 unknowns, and not 4,850.
##   What is left is dense, since marks that are seen again tie moments that lie far apart.
##     To split it takes time that grows with cube of moments (`split`).
##     So it is split once in some rounds, and split of earlier round eases step of those that
##         follow (`eased`). Cost: that split is held beside sums and their copy, as third square.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector


const
  EACH* = 9  ## Count unknowns of each moment: place, speed and turn.
  SHARED* = 48  ## Count unknowns that all moments share.
  EACH_SIGHT* = 11  ## Count those of them that one sight moves: one lens, and clock.
  BLOCK = 48  ## Take so many columns at once, so that they stay near processor.
  LEAST = 1e-6  ## Add so much to each unknown that is damped, so that none stands free there.
  LEAST_ALWAYS = 1e-12  ## Add so much to each unknown in any case, so that none stands free at all.
  DAMPING_SPREAD = 1e-9
    ## Damp sums so when they are asked how sure they are. Undamped, rounding alone broke one split
    ##     of ten; from 1e-10 to 1e-8, spreads moved by less than 1%.
  LANES = 4  ## Add up so many sums side by side, which processor then takes at once.
  EASES_MOST = 30  ## Ease step so many times by split of earlier round, before sums are split anew.
  EASED_LEFT = 1e-3
    ## Take step as solved once such share of it is left. Of 250 steps of film whose phone lay
    ##     still, each came within 0.4% of exact one.


type  #  Define claims, and their sums.
  Own* = array[EACH, float]  ## Define how each unknown of one moment moves claim.
  Common* = array[SHARED, float]  ## Define step of each unknown that is shared.
  Touches* = array[EACH_SIGHT, int]
    ## Define which shared unknowns one sight moves, each once, and lesser place first.
  Touched* = array[EACH_SIGHT, float]  ## Define how each of those moves claim.

  Tie = object  ## Define how claim ties one moment to one mark.
    moment: int
    gives: array[3, Own]  ## Hold how each unknown of moment pulls at mark, by each way of room.

  Mark = object  ## Define sums of claims about one mark.
    push: Vector
    gives: array[3, Vector]
    shared: array[SHARED, Vector]
    ties: seq[Tie]

  Equations* = object  ## Define sums of all claims.
    count: int  ## Count unknowns of moments, and of what they share, which come last.
    gives: seq[float]  ## Hold how those give under each other, row by row, up to its middle.
    push: seq[float]
    marks: seq[Mark]

  Triangle* = object  ## Define numbers on and below middle of square; empty before first round.
    gives: seq[float]  ## Hold them row by row, in place for whole square.
    starts: seq[int]  ## Hold first column of each row that holds anything.

  Step* = object  ## Define step of each unknown.
    moments*: seq[Own]
    shared*: Common
    marks*: seq[Vector]


func initEquations*(moments, marks: int): Equations =
  ## Open sums for so many moments and marks.
  let count = EACH * moments + SHARED
  Equations(
    count: count, gives: newSeq[float](count * count), push: newSeq[float](count),
    marks: newSeq[Mark](marks))


func shared(equations: Equations): int = equations.count - SHARED
  ## Find place of first unknown that is shared.


func claim*(
  equations: var Equations; value: float; unknowns: openArray[tuple[at: int, slope: float]]
) =
  ## Add claim about moments and what they share; each unknown is named by its place.
  for (i, slope) in unknowns:
    if slope == 0.0: continue
    equations.push[i] -= slope * value
    for (j, other) in unknowns:
      if j <= i: equations.gives[i*equations.count+j] += slope * other


func at*(equations: Equations; moment, unknown: int): int = EACH * moment + unknown
  ## Name unknown of moment by its place.

func atShared*(equations: Equations, unknown: int): int = equations.shared + unknown
  ## Name unknown that is shared by its place.


func claim*(
  equations: var Equations; mark, moment: int; values: array[2, float]; own: array[2, Own];
  touches: Touches; shared: array[2, Touched]; marked: array[2, Vector]
) =
  ## Add both claims of one sight: across and down of mark in picture of moment.
  ##   Hot path: runs once for each sight in each round, 500,000 times for 4 min of film.
  ##     Allocates only where mark meets moment for first time in round.
  let (row, count, base) = (EACH * moment, equations.count, equations.shared)
  template sums: untyped = equations.marks[mark]
    ## Alias sums of mark.
  var tie = Tie(moment: moment)
  for axis in 0..1:
    let value = values[axis]
    for a in 0..<EACH:
      let slope = own[axis][a]
      equations.push[row+a] -= slope * value
      for b in 0..a: equations.gives[(row+a)*count+row+b] += slope * own[axis][b]
      tie.gives[0][a] += marked[axis].x * slope
      tie.gives[1][a] += marked[axis].y * slope
      tie.gives[2][a] += marked[axis].z * slope
    for k, a in touches:
      let slope = shared[axis][k]
      equations.push[base+a] -= slope * value
      for b in 0..<EACH: equations.gives[(base+a)*count+row+b] += slope * own[axis][b]
      for l in 0..k: equations.gives[(base+a)*count+base+touches[l]] += slope * shared[axis][l]
      sums.shared[a] = sums.shared[a] + marked[axis] * slope
    sums.push = sums.push - marked[axis] * value
    sums.gives[0] = sums.gives[0] + marked[axis] * marked[axis].x
    sums.gives[1] = sums.gives[1] + marked[axis] * marked[axis].y
    sums.gives[2] = sums.gives[2] + marked[axis] * marked[axis].z
  sums.ties.add tie


func claim*(
  equations: var Equations; mark: int; value: float; marked: Vector; unknown: int; slope: float
) =
  ## Add claim about mark and one unknown that is shared, as height of floor.
  let (count, i) = (equations.count, equations.shared + unknown)
  template sums: untyped = equations.marks[mark]
    ## Alias sums of mark.
  equations.push[i] -= slope * value
  equations.gives[i*count+i] += slope * slope
  sums.shared[unknown] = sums.shared[unknown] + marked * slope
  sums.push = sums.push - marked * value
  sums.gives[0] = sums.gives[0] + marked * marked.x
  sums.gives[1] = sums.gives[1] + marked * marked.y
  sums.gives[2] = sums.gives[2] + marked * marked.z


func inverse(rows: array[3, Vector]): array[3, Vector] =
  ## Turn round three equations whose rows are even about their middle.
  let
    (a, b, c) = (cross(rows[1], rows[2]), cross(rows[2], rows[0]), cross(rows[0], rows[1]))
    share = 1.0 / dot(rows[0], a)
  [a * share, b * share, c * share]


func `*`(rows: array[3, Vector], v: Vector): Vector {.inline.} =
  ## Multiply rows and vector.
  (dot(rows[0], v), dot(rows[1], v), dot(rows[2], v))


func product(a, b: openArray[float]): float {.inline.} =
  ## Add up products of numbers that stand side by side, `LANES` at once.
  var sums: array[LANES, float]
  let whole = a.len - a.len mod LANES
  for i in countup(0, whole - 1, LANES):
    for k in 0..<LANES: sums[k] += a[i+k] * b[i+k]
  for sum in sums: result += sum
  for i in whole..a.high: result += a[i] * b[i]


func starts(gives: openArray[float], count: int): seq[int] =
  ## Find first column of each row that holds anything.
  result.setLen count
  for i, start in result.mpairs:
    while start < i and gives[i*count+start] == 0.0: inc start


func split(sums: var Triangle): bool =
  ## Split sums into lower half times itself, in place (Cholesky); false where they do not hold.
  ##   Takes `BLOCK` columns at once, and as many rows, so that both tiles stay near processor.
  ##     2,748 unknowns took 0.9 s. Going over all rows for each column took 2.7 s, 2027-01-01.
  ##   Row stays empty up to its first number, so blocks before that are passed over.
  ##     Moment shares marks with its neighbours alone until films are joined, so most are.
  template gives: untyped = sums.gives
    ## Alias numbers that are split.
  template starts: untyped = sums.starts
    ## Alias first column of each row.
  let count = starts.len
  var tile: array[BLOCK * BLOCK, float]  # Hold rows of block, turned, so inner loop is straight.
  for first in countup(0, count - 1, BLOCK):
    let last = min(first + BLOCK, count) - 1

    # Take each block that is done off this one, tile by tile.
    let start = min(starts.toOpenArray(first, last))
    for done in countup(start - start mod BLOCK, first - 1, BLOCK):
      for k in 0..<BLOCK:
        for j in first..last: tile[k*BLOCK+j-first] = gives[j*count+done+k]
      for i in first..<count:
        if starts[i] >= done + BLOCK: continue
        var less: array[BLOCK, float]
        for k in 0..<BLOCK:
          let share = gives[i*count+done+k]
          for j in 0..<BLOCK: less[j] += share * tile[k*BLOCK+j]
        for j in first..min(last, i): gives[i*count+j] -= less[j-first]

    # Split what is left of this block, then scale each row below it.
    for i in first..<count:
      for j in first..min(last, i):
        var sum = gives[i*count+j]
        for k in first..<j: sum -= gives[i*count+k] * gives[j*count+k]
        if i > j: gives[i*count+j] = sum / gives[j*count+j]
        elif sum > 0.0: gives[i*count+j] = sqrt(sum)
        else: return false
  true


func solved(half: Triangle, push: seq[float]): seq[float] =
  ## Solve sums that were split: once down through lower half, and once up through it turned.
  let count = push.len
  result = push
  for i in 0..<count:
    let (row, start) = (i * count, half.starts[i])
    if start < i:
      result[i] -= product(
        half.gives.toOpenArray(row + start, row + i - 1), result.toOpenArray(start, i - 1))
    result[i] = result[i] / half.gives[row+i]
  for i in countdown(count - 1, 0):
    let row = i * count
    result[i] = result[i] / half.gives[row+i]
    let share = result[i]
    for j in half.starts[i]..<i: result[j] -= half.gives[row+j] * share


func multiplied(sums: Triangle, way: seq[float]): seq[float] =
  ## Say how sums pull at each unknown once all move so. They are even about their middle.
  let count = way.len
  result.setLen count
  for i in 0..<count:
    let (row, start, share) = (i * count, sums.starts[i], way[i])
    result[i] += sums.gives[row+i] * share
    if start == i: continue
    result[i] += product(
      sums.gives.toOpenArray(row + start, row + i - 1), way.toOpenArray(start, i - 1))
    for j in start..<i: result[j] += sums.gives[row+j] * share


func eased(sums, half: Triangle; push: seq[float]): Option[seq[float]] =
  ## Solve sums by split of earlier round, which is nearly theirs (conjugate gradients).
  ##   None where it is too far from theirs, so that they are better split anew.
  ##   Step is done once last two eases gained little, and little still pulls at any unknown.
  ##     Pull alone misses ways in which all gives little, and gain alone stalls in midst.
  ##     How split weighs what is left says nothing: one that left some unknown nearly free calls
  ##         step done that is not begun.
  func strength(pulls: seq[float]): float =
    ## Add up how hard claims pull, each unknown by how little it gives.
    for i, pull in pulls: result += pull * pull / sums.gives[i*pulls.len+i]
  let strength_most = EASED_LEFT * EASED_LEFT * push.strength
  var
    step = newSeq[float](push.len)
    left = push
    way = half.solved(left)
    pull = product(left, way)
    (gained, before) = (0.0, Inf)
  for _ in 1..EASES_MOST:
    let
      moved = sums.multiplied(way)
      share = pull / product(way, moved)
      gain = share * pull
    if not (gain > 0.0): return  # Sums hold no step here, or split fits them nowhere.
    for i, value in step.mpairs: value += share * way[i]
    for i, value in left.mpairs: value -= share * moved[i]
    gained += gain
    if max(gain, before) <= EASED_LEFT * EASED_LEFT * gained and left.strength <= strength_most:
      return some(step)
    before = gain
    let
      next = half.solved(left)
      pull_next = product(left, next)
    for i, value in way.mpairs: value = next[i] + pull_next / pull * value
    pull = pull_next


func solved*(equations: Equations; damping: float; half: var Triangle): Option[Step] =
  ## Find step that brings all claims nearest to nought, each shorter by so much of its own give.
  ##   None where claims say nothing sound, as where phone told no number.
  ##     Unknown that no claim names stays where it is (`LEAST_ALWAYS`).
  ##   `half` is split of earlier round, and is made anew only where it serves no more.
  let (count, base) = (equations.count, equations.shared)
  var
    sums = Triangle(gives: equations.gives)
    push = equations.push
    inverses = newSeq[array[3, Vector]](equations.marks.len)
    touched = newSeqOfCap[int](SHARED)
  template gives: untyped = sums.gives
    ## Alias sums that are left once marks are solved away.
  for i in 0..<count:
    gives[i*count+i] += damping * (gives[i*count+i] + LEAST) + LEAST_ALWAYS

  # Solve each mark away, and leave what that does to moments that see it.
  #   Hot path: linear in marks, and for each of them in square of its looks. Allocates nothing.
  for m in 0..equations.marks.high:
    template mark: untyped = equations.marks[m]
      ## Alias sums of mark.
    var rows = mark.gives
    rows[0].x += damping * (rows[0].x + LEAST) + LEAST_ALWAYS
    rows[1].y += damping * (rows[1].y + LEAST) + LEAST_ALWAYS
    rows[2].z += damping * (rows[2].z + LEAST) + LEAST_ALWAYS
    inverses[m] = rows.inverse
    # Most marks are seen through one lens, so most of what is shared leaves them alone.
    touched.setLen 0
    for a in 0..<SHARED:
      if mark.shared[a] != default(Vector): touched.add a
    for a in touched:
      let own = inverses[m] * mark.shared[a]
      push[base+a] -= dot(own, mark.push)
      for b in touched:
        if b <= a: gives[(base+a)*count+base+b] -= dot(own, mark.shared[b])
      for tie in mark.ties:
        let row = (base + a) * count + EACH * tie.moment
        for b in 0..<EACH:
          gives[row+b] -=
            own.x * tie.gives[0][b] + own.y * tie.gives[1][b] + own.z * tie.gives[2][b]
    for tie in mark.ties:
      for a in 0..<EACH:
        let
          own = inverses[m] * (tie.gives[0][a], tie.gives[1][a], tie.gives[2][a])
          row = (EACH * tie.moment + a) * count
        push[EACH*tie.moment+a] -= dot(own, mark.push)
        for other in mark.ties:
          if other.moment > tie.moment: continue
          let column = row + EACH * other.moment
          for b in 0..<EACH:
            gives[column+b] -=
              own.x * other.gives[0][b] + own.y * other.gives[1][b] + own.z * other.gives[2][b]

  # Solve moments, by split that is at hand where it serves.
  sums.starts = gives.starts(count)
  var solution = none(seq[float])
  if half.starts.len == count: solution = sums.eased(half, push)
  if solution.isNone:
    if not sums.split: return
    half = move(sums)
    solution = some(half.solved(push))

  # Solve each mark off them.
  let moved = solution.get
  var step = Step(
    moments: newSeq[Own](base div EACH), marks: newSeq[Vector](equations.marks.len))
  for i in 0..<base: step.moments[i div EACH][i mod EACH] = moved[i]
  for a in 0..<SHARED: step.shared[a] = moved[base+a]
  for m in 0..equations.marks.high:
    var left = equations.marks[m].push
    for a in 0..<SHARED: left = left - equations.marks[m].shared[a] * step.shared[a]
    for tie in equations.marks[m].ties:
      template own: untyped = step.moments[tie.moment]
        ## Alias step of moment.
      for a in 0..<EACH:
        left = left - (tie.gives[0][a], tie.gives[1][a], tie.gives[2][a]) * own[a]
    step.marks[m] = inverses[m] * left
  some(step)


func solved*(equations: Equations, damping: float): Option[Step] =
  ## Find same step, with no split at hand.
  var half: Triangle
  equations.solved(damping, half)


func spread*(equations: sink Equations, slopes: Step): Option[float] =
  ## Say how far number may be off that unknowns make, each by such slope: one spread of it.
  ##   Claims are taken as off by one each, and apart from each other. Solver that weighs them so
  ##       says by that how sure it is (Gauss and Markov).
  ##   None where claims say nothing sound.
  for i, pull in equations.push.mpairs:
    pull = if i < equations.shared: slopes.moments[i div EACH][i mod EACH]
           else: slopes.shared[i-equations.shared]
  for i, mark in equations.marks.mpairs: mark.push = slopes.marks[i]
  let moved = equations.solved(DAMPING_SPREAD)
  if moved.isNone: return
  var square = 0.0
  for i, own in moved.get.moments:
    for k, value in own: square += value * slopes.moments[i][k]
  for k, value in moved.get.shared: square += value * slopes.shared[k]
  for i, mark in moved.get.marks: square += dot(mark, slopes.marks[i])
  some(sqrt(max(square, 0.0)))
