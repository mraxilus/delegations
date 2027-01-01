## Weigh many small claims about moments of phone and marks of room, and find what suits all best.
##
##   |-----------|-----------------------------------------------------------------------|
##   | Code      | Meaning                                                               |
##   |-----------|-----------------------------------------------------------------------|
##   | Equations | sums of all claims, for moments, for what they share, and for marks   |
##   | claim     | one number that should be nought, and how each unknown moves it       |
##   | solved    | step of each unknown that brings all claims nearest to nought         |
##   |-----------|-----------------------------------------------------------------------|
##
##   Claim about mark names one moment at most, so marks hang on moments alone and never on
##       each other. Each mark is then solved away first, which leaves moments (Schur).
##     Room of 1,400 marks and 71 moments is then 650 unknowns, and not 4,850.
##   What is left is dense, since marks that are seen again tie moments that lie far apart.
##     Cost: time grows with cube of moments (`split`).

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector


const
  EACH* = 9  ## Count unknowns of each moment: place, speed and turn.
  SHARED* = 48  ## Count unknowns that all moments share.
  BLOCK = 48  ## Take so many columns at once, so that they stay near processor.
  LEAST = 1e-6  ## Add so much to each unknown that is damped, so that none stands free.


type  #  Define claims, and their sums.
  Own* = array[EACH, float]  ## Define how each unknown of one moment moves claim.
  Common* = array[SHARED, float]  ## Define how each unknown that is shared moves claim.

  Tie = object  ## Define how claim ties one moment to one mark.
    moment: int
    gives: array[EACH, Vector]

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
  shared: array[2, Common]; marked: array[2, Vector]
) =
  ## Add both claims of one sight: across and down of mark in picture of moment.
  ##   Hot path: runs once for each sight in each round, some 20,000 times.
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
      tie.gives[a] = tie.gives[a] + marked[axis] * slope
    for a in 0..<SHARED:
      let slope = shared[axis][a]
      if slope == 0.0: continue
      equations.push[base+a] -= slope * value
      for b in 0..<EACH: equations.gives[(base+a)*count+row+b] += slope * own[axis][b]
      for b in 0..a: equations.gives[(base+a)*count+base+b] += slope * shared[axis][b]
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


func split(gives: var seq[float]; count: int): bool =
  ## Split sums into lower half times itself, in place (Cholesky); false where they do not hold.
  ##   Takes `BLOCK` columns at once, and as many rows, so that both tiles stay near processor.
  ##     2,748 unknowns took 0.9 s. Going over all rows for each column took 2.7 s, 2027-01-01.
  ##   Row stays empty up to its first number, so blocks before that are passed over.
  ##     Moment shares marks with its neighbours alone until films are joined, so most are.
  var
    tile: array[BLOCK * BLOCK, float]  # Hold rows of this block, turned, so inner loop is straight.
    starts = newSeq[int](count)  # Hold first column of each row that holds anything.
  for i, start in starts.mpairs:
    while start < i and gives[i*count+start] == 0.0: inc start
  for first in countup(0, count - 1, BLOCK):
    let last = min(first + BLOCK, count) - 1

    # Take each block that is done off this one, tile by tile.
    let start = min(starts.toOpenArray(first, last))
    for done in countup(start - start mod BLOCK, first - 1, BLOCK):
      for k in 0..<BLOCK:
        for j in first..last: tile[k*BLOCK+j-first] = gives[j*count+done+k]
      for i in first..<count:
        if starts[i] >= done + BLOCK: continue
        var sums: array[BLOCK, float]
        for k in 0..<BLOCK:
          let share = gives[i*count+done+k]
          for j in 0..<BLOCK: sums[j] += share * tile[k*BLOCK+j]
        for j in first..min(last, i): gives[i*count+j] -= sums[j-first]

    # Split what is left of this block, then scale each row below it.
    for i in first..<count:
      for j in first..min(last, i):
        var sum = gives[i*count+j]
        for k in first..<j: sum -= gives[i*count+k] * gives[j*count+k]
        if i > j: gives[i*count+j] = sum / gives[j*count+j]
        elif sum > 0.0: gives[i*count+j] = sqrt(sum)
        else: return false
  true


func solved*(equations: Equations, damping: float): Option[Step] =
  ## Find step that brings all claims nearest to nought, each shorter by so much of its own give.
  ##   None where claims leave some unknown free, or say nothing sound of it.
  let (count, base) = (equations.count, equations.shared)
  var
    gives = equations.gives
    push = equations.push
    inverses = newSeq[array[3, Vector]](equations.marks.len)
  for i in 0..<count: gives[i*count+i] += damping * gives[i*count+i] + damping * LEAST + 1e-12

  # Solve each mark away, and leave what that does to moments that see it.
  for m in 0..equations.marks.high:
    template mark: untyped = equations.marks[m]
      ## Alias sums of mark.
    var rows = mark.gives
    rows[0].x += damping * (rows[0].x + LEAST) + 1e-12
    rows[1].y += damping * (rows[1].y + LEAST) + 1e-12
    rows[2].z += damping * (rows[2].z + LEAST) + 1e-12
    inverses[m] = rows.inverse
    var shared_own: array[SHARED, Vector]
    for a in 0..<SHARED:
      shared_own[a] = inverses[m] * mark.shared[a]
      push[base+a] -= dot(shared_own[a], mark.push)
      for b in 0..a: gives[(base+a)*count+base+b] -= dot(shared_own[a], mark.shared[b])
    for tie in mark.ties:
      var own: array[EACH, Vector]
      let row = EACH * tie.moment
      for a in 0..<EACH:
        own[a] = inverses[m] * tie.gives[a]
        push[row+a] -= dot(own[a], mark.push)
      for a in 0..<SHARED:
        for b in 0..<EACH: gives[(base+a)*count+row+b] -= dot(shared_own[a], tie.gives[b])
      for other in mark.ties:
        if other.moment > tie.moment: continue
        let column = EACH * other.moment
        for a in 0..<EACH:
          for b in 0..<EACH: gives[(row+a)*count+column+b] -= dot(own[a], other.gives[b])

  # Solve moments, then each mark off them.
  if not gives.split(count): return
  for i in 0..<count:
    for j in 0..<i: push[i] -= gives[i*count+j] * push[j]
    push[i] = push[i] / gives[i*count+i]
  for i in countdown(count - 1, 0):
    push[i] = push[i] / gives[i*count+i]
    for j in 0..<i: push[j] -= gives[i*count+j] * push[i]
  var step = Step(
    moments: newSeq[Own](base div EACH), marks: newSeq[Vector](equations.marks.len))
  for i in 0..<base: step.moments[i div EACH][i mod EACH] = push[i]
  for a in 0..<SHARED: step.shared[a] = push[base+a]
  for m in 0..equations.marks.high:
    var left = equations.marks[m].push
    for a in 0..<SHARED: left = left - equations.marks[m].shared[a] * step.shared[a]
    for tie in equations.marks[m].ties:
      for a in 0..<EACH: left = left - tie.gives[a] * step.moments[tie.moment][a]
    step.marks[m] = inverses[m] * left
  some(step)
