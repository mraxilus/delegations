## Weigh many small claims about moments of phone and marks of room, and find what suits all best.
##
##   |-----------|---------------------------------------------------------------------|
##   | Code      | Meaning                                                             |
##   |-----------|---------------------------------------------------------------------|
##   | Equations | sums of all claims, for moments, for what they share, and for marks |
##   | claim     | one number that should be nought, and how each unknown moves it     |
##   | solved    | step of each unknown that brings all claims nearest to nought       |
##   | spread    | how far number may be off that unknowns make                        |
##   | Guide     | sums that are solved at once, and tell which way to step            |
##   |-----------|---------------------------------------------------------------------|
##
##   Claim about mark names one moment at most, so marks hang on moments alone and never on
##       each other. Each mark is then solved away first, which leaves moments (Schur).
##     Room of 1,400 marks and 71 moments is then 650 unknowns, and not 4,850.
##   What is left is dense, since marks that are seen again tie moments that lie far apart.
##     So it is never written down: each mark says by itself what it does to step (`moved`).
##     Time and memory then grow with looks, and so with length of film, and never with its cube.
##   Step is found by going down one way after other, where none undoes those before it (`descend`).
##     Cost: step is near best one, and not that one. Round after it takes off what is left.
##   Two guesses tell each way together (`Guide`).
##     - Each piece of film is solved by itself, as if all else stood still.
##     - Whole film is solved as if it bent at joints alone, smoothly between them, as beam does.
##         Each joint moves as one body, since film that slides, turns or grows so costs nothing.
##     Cost: caller has to say how film goes as one body (`swing`). Else long film asks for hundreds
##         of ways.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector


const
  EACH* = 9  ## Count unknowns of each moment: place, speed and turn.
  SHARED* = 48  ## Count unknowns that all moments share.
  EACH_SIGHT* = 11  ## Count those of them that one sight moves: one lens, and clock.
  EACH_BODY* = 7  ## Count ways in which film moves as one body: along, round, and larger.
  EACH_JOINT = EACH_BODY + 3  ## Count unknowns of each joint: those, and how fast it goes along.
  LANES = 4  ## Add up so many sums side by side, which processor then takes at once.
  LEAST = 1e-6  ## Add so much to each unknown that is damped, so that none stands free there.
  LEAST_ALWAYS = 1e-12  ## Add so much to each unknown in any case, so that none stands free at all.
  DAMPING_SPREAD = 1e-9
    ## Damp sums so when they are asked how sure they are. Undamped, rounding alone broke one split
    ##     of ten; from 1e-10 to 1e-8, spreads moved by less than 1%.
  MOMENTS_PIECE = 6
    ## Let so many moments be piece of film that is solved by itself, and let film have joint at
    ##     each end of one. Steps of film of 60 s took longer with 12, and as long with 4 and 8.
  MOMENTS_LAP = 3
    ## Let piece hold so many moments more to each side, which its neighbours hold too. Else bend
    ##     crosses no edge, and film asks for more ways.
  JOINTS_MOST = 200
    ## Let film have so many joints at most, and further apart where it is long. Time to split whole
    ##     grows with their cube, and so many take one second.
  WAYS_TIRED = 30
    ## Make guide anew where that of earlier round asks for so many ways more than it first did.
    ##     They take as long as making one does.
  LEFT_ROUND = 1e-2
    ## Take step as solved once last way made so small share of it, since next round goes on from
    ##     there. What share of gain is left is square of that.
    ##   Share of step alone says so, and never share of cost. Soft ways gain next to nothing, and
    ##       move path most: phone that lay in dark came out 2 cm off by share of cost.
  LEFT_SPREAD = 1e-3  ## Ask for less where nothing comes after it.
  WAYS_MOST = 400  ## Go down by so many ways at most. Step that stops there still leads down.


type  #  Define claims, and their sums.
  Own* = array[EACH, float]  ## Define how each unknown of one moment moves claim.
  Common* = array[SHARED, float]  ## Define step of each unknown that is shared.
  Touches* = array[EACH_SIGHT, int]
    ## Define which shared unknowns one sight moves, each once, and lesser place first.
  Touched* = array[EACH_SIGHT, float]  ## Define how each of those moves claim.
  Body* = array[EACH_BODY, Own]
    ## Define how unknowns of one moment go as film moves as one body: along and round each axis of
    ##     room, and larger.

  Tie = object  ## Define how claim ties one moment to one mark.
    moment: int
    gives: array[3, Own]  ## Hold how each unknown of moment pulls at mark, by each way of room.

  Mark = object  ## Define sums of claims about one mark.
    push: Vector
    gives: array[3, Vector]
    touched: set[range[0..SHARED-1]]  ## Hold which shared unknowns any claim of it moves.
    shared: array[SHARED, Vector]
    ties: seq[Tie]

  Moment = object  ## Define sums of claims about one moment.
    own: array[EACH, Own]  ## Hold how its unknowns give under each other.
    before: array[EACH, Own]  ## Hold how they give under those of moment before.
    shared: array[SHARED, Own]  ## Hold how what is shared gives under them.
    at: float
    body: Body

  Equations* = object  ## Define sums of all claims. Unknowns stand moment by moment, shared last.
    moments: seq[Moment]
    shared: array[SHARED, Common]
    push: seq[float]
    marks: seq[Mark]

  Square = object  ## Define numbers on and below middle of square, row by row, each row whole.
    count: int
    gives: seq[float]

  Piece = object  ## Define sums of one piece of film, and of what all share, which come last.
    moments: Slice[int]
    square: Square

  Bend = tuple[joint: int, goes: array[EACH_JOINT, Own]]
    ## Define how unknowns of one moment go along with those of one joint.

  Tug = object  ## Define how joint pulls at mark, by each way of room.
    joint: int
    gives: array[3, array[EACH_JOINT, float]]

  Guide* = object  ## Define sums that tell about which step to take, each split in halves.
    pieces: seq[Piece]
    bends: seq[array[2, Bend]]  ## Hold how each moment goes with joints before and after it.
    whole: Square  ## Hold sums of film that bends at joints alone, and of what all share.
    ways*: int  ## Hold how many ways last step asked for.
    ways_first: int  ## Hold how many it asked for when it was made.

  Step* = object  ## Define step of each unknown.
    moments*: seq[Own]
    shared*: Common
    marks*: seq[Vector]
    gain*: float  ## Hold by how much it eases all claims, each squared, if slopes stay as they are.


func initEquations*(moments, marks: int): Equations =
  ## Open sums for so many moments and marks.
  Equations(
    moments: newSeq[Moment](moments), push: newSeq[float](EACH * moments + SHARED),
    marks: newSeq[Mark](marks))


func base(equations: Equations): int = EACH * equations.moments.len
  ## Find place of first unknown that is shared.


func claim*(
  equations: var Equations; value: float; unknowns: openArray[tuple[at: int, slope: float]]
) =
  ## Add claim about moments and what they share; each unknown is named by its place.
  ##   Moments that one claim names stand beside each other, as chip carries phone.
  let base = equations.base
  for (i, slope) in unknowns:
    if slope == 0.0: continue
    equations.push[i] -= slope * value
    for (j, other) in unknowns:
      let give = slope * other
      if i >= base:
        if j >= base: equations.shared[i-base][j-base] += give
        else: equations.moments[j div EACH].shared[i-base][j mod EACH] += give
        continue
      if j >= base: continue  # Other order of both adds it.
      let (moment, other_moment) = (i div EACH, j div EACH)
      assert abs(moment - other_moment) <= 1, "Claim should name moments beside each other; got `" &
        $moment & "` and `" & $other_moment & "`."
      if moment == other_moment: equations.moments[moment].own[i mod EACH][j mod EACH] += give
      elif moment > other_moment: equations.moments[moment].before[i mod EACH][j mod EACH] += give


func swing*(equations: var Equations; moment: int; at: float; body: Body) =
  ## Say when moment is, and how its unknowns go as film moves as one body.
  ##   Claims hardly pull against that, so solver has to know it (`Guide`).
  (equations.moments[moment].at, equations.moments[moment].body) = (at, body)


func at*(equations: Equations; moment, unknown: int): int = EACH * moment + unknown
  ## Name unknown of moment by its place.

func atShared*(equations: Equations, unknown: int): int = equations.base + unknown
  ## Name unknown that is shared by its place.


func claim*(
  equations: var Equations; mark, moment: int; values: array[2, float]; own: array[2, Own];
  touches: Touches; shared: array[2, Touched]; marked: array[2, Vector]
) =
  ## Add both claims of one sight: across and down of mark in picture of moment.
  ##   Hot path: runs once for each sight in each round, 890,000 times for 7 min of film.
  ##     Allocates only where mark meets moment for first time in round.
  let (row, base) = (EACH * moment, equations.base)
  template sums: untyped = equations.marks[mark]
    ## Alias sums of mark.
  template here: untyped = equations.moments[moment]
    ## Alias sums of moment.
  var tie = Tie(moment: moment)
  for axis in 0..1:
    let value = values[axis]
    for a in 0..<EACH:
      let slope = own[axis][a]
      equations.push[row+a] -= slope * value
      for b in 0..<EACH: here.own[a][b] += slope * own[axis][b]
      tie.gives[0][a] += marked[axis].x * slope
      tie.gives[1][a] += marked[axis].y * slope
      tie.gives[2][a] += marked[axis].z * slope
    for k, a in touches:
      let slope = shared[axis][k]
      equations.push[base+a] -= slope * value
      for b in 0..<EACH: here.shared[a][b] += slope * own[axis][b]
      for l, b in touches: equations.shared[a][b] += slope * shared[axis][l]
      sums.shared[a] = sums.shared[a] + marked[axis] * slope
      sums.touched.incl a
    sums.push = sums.push - marked[axis] * value
    sums.gives[0] = sums.gives[0] + marked[axis] * marked[axis].x
    sums.gives[1] = sums.gives[1] + marked[axis] * marked[axis].y
    sums.gives[2] = sums.gives[2] + marked[axis] * marked[axis].z
  sums.ties.add tie


func claim*(
  equations: var Equations; mark: int; value: float; marked: Vector; unknown: int; slope: float
) =
  ## Add claim about mark and one unknown that is shared, as height of floor.
  template sums: untyped = equations.marks[mark]
    ## Alias sums of mark.
  equations.push[equations.base+unknown] -= slope * value
  equations.shared[unknown][unknown] += slope * slope
  sums.shared[unknown] = sums.shared[unknown] + marked * slope
  sums.touched.incl unknown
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
  ## Add up products of numbers that stand side by side.
  var sums: array[LANES, float]
  let whole = a.len - a.len mod LANES
  for i in countup(0, whole - 1, LANES):
    for lane in 0..<LANES: sums[lane] += a[i+lane] * b[i+lane]
  for i in whole..a.high: result += a[i] * b[i]
  for sum in sums: result += sum



#[ Guide ]#

func split(square: var Square): bool =
  ## Split square into lower half times itself, in place (Cholesky); false where it does not hold.
  template gives: untyped = square.gives
    ## Alias numbers that are split.
  let count = square.count
  for i in 0..<count:
    for j in 0..i:
      let sum = gives[i*count+j] - product(
        gives.toOpenArray(i * count, i * count + j - 1),
        gives.toOpenArray(j * count, j * count + j - 1))
      if i > j: gives[i*count+j] = sum / gives[j*count+j]
      elif sum > 0.0: gives[i*count+j] = sqrt(sum)
      else: return false
  true


func solve(square: Square; push: openArray[float]; into: var openArray[float]) =
  ## Solve square that was split: once down through lower half, and once up through it turned.
  let count = square.count
  template gives: untyped = square.gives
    ## Alias numbers on and below middle.
  for i in 0..<count:
    let sum = push[i] -
      product(gives.toOpenArray(i * count, i * count + i - 1), into.toOpenArray(0, i - 1))
    into[i] = sum / gives[i*count+i]
  for i in countdown(count - 1, 0):
    into[i] = into[i] / gives[i*count+i]
    let share = into[i]
    for k in 0..<i: into[k] -= gives[i*count+k] * share


func firmed(give, damping: float): float = damping * (give + LEAST) + LEAST_ALWAYS
  ## Say how much less unknown gives by damping, off what it gives by itself.


func toBends(equations: Equations): tuple[bends: seq[array[2, Bend]], joints: int] =
  ## Hang each moment between two joints, one piece of film apart, so that film bends smoothly.
  ##   Joint moves as one body with what stands near it, and tells besides how fast it goes along.
  ##     Place goes by both as beam bends (Hermite), and speed goes as place does.
  ##   Stretches that no claim ties share no joint, since each moves by itself.
  template moments: untyped = equations.moments
    ## Alias moments.
  let apart = max(MOMENTS_PIECE, moments.len div JOINTS_MOST)
  var first = 0
  while first < moments.len:
    var last = first
    while last < moments.high and moments[last+1].before != default(array[EACH, Own]): inc last
    let parts = max((last - first) div apart, 1)
    for i in first..last:
      let
        part = min((i - first) * parts div max(last - first, 1), parts - 1)
        begun = moments[first + part * (last - first) div parts].at
        long = moments[first + (part + 1) * (last - first) div parts].at - begun
        s = if long > 0.0: (moments[i].at - begun) / long else: 0.0
        each_second = if long > 0.0: 1.0 / long else: 0.0
        # Hold share of joint, and how fast that grows, and same of its speed.
        sides = [
          ((1.0 + 2.0 * s) * (1.0 - s)^2, 6.0 * s * (s - 1.0),
            s * (1.0 - s)^2, (1.0 - s) * (1.0 - 3.0 * s)),
          (s^2 * (3.0 - 2.0 * s), 6.0 * s * (1.0 - s), s^2 * (s - 1.0), s * (3.0 * s - 2.0))]
      var bends: array[2, Bend]
      for side, (share, grows, drift, drift_grows) in sides:
        bends[side].joint = result.joints + part + side
        for k in 0..<EACH_JOINT:
          let (body, by, by_grows) =
            if k < EACH_BODY: (moments[i].body[k], share, grows)
            else: (moments[i].body[k-EACH_BODY], drift, drift_grows)
          for a in 0..<EACH: bends[side].goes[k][a] = by * body[a]
          for a in 0..2: bends[side].goes[k][a+3] += by_grows * each_second * body[a]
      result.bends.add bends
    result.joints += parts + 1
    first = last + 1


func toWhole(
  equations: Equations; bends: openArray[array[2, Bend]]; joints: int; firms: openArray[float]
): Square =
  ## Lay claims about moments, and about what they share, on film that bends at joints alone.
  let (base, base_whole) = (equations.base, EACH_JOINT * joints)
  result.count = base_whole + SHARED
  result.gives.setLen result.count * result.count
  template whole(a, b: int): float = result.gives[(a)*result.count+(b)]
    ## Alias sum of two unknowns.
  for i, moment in equations.moments:
    for bend in bends[i]:
      let row = EACH_JOINT * bend.joint
      for k in 0..<EACH_JOINT:
        var pulls, pulls_before: Own
        for a in 0..<EACH:
          for b in 0..<EACH:
            pulls[b] += bend.goes[k][a] * moment.own[a][b]
            pulls_before[b] += bend.goes[k][a] * moment.before[a][b]
          pulls[a] += bend.goes[k][a] * firms[EACH*i+a]
        for other in bends[i]:
          for l in 0..<EACH_JOINT:
            whole(row + k, EACH_JOINT * other.joint + l) += product(pulls, other.goes[l])
        if i > 0:
          for other in bends[i-1]:
            for l in 0..<EACH_JOINT:
              let give = product(pulls_before, other.goes[l])
              whole(row + k, EACH_JOINT * other.joint + l) += give
              whole(EACH_JOINT * other.joint + l, row + k) += give
        for a in 0..<SHARED:
          whole(base_whole + a, row + k) += product(moment.shared[a], bend.goes[k])
  for k in 0..<base_whole: whole(k, k) += LEAST_ALWAYS
  for a in 0..<SHARED:
    for b in 0..a: whole(base_whole + a, base_whole + b) = equations.shared[a][b]
    whole(base_whole + a, base_whole + a) += firms[base+a]


func toPieces(equations: Equations, firms: openArray[float]): seq[Piece] =
  ## Lay claims about moments on each piece of film.
  let count = equations.moments.len
  for first in countup(0, count - 1, MOMENTS_PIECE):
    let moments = max(first - MOMENTS_LAP, 0) .. min(first + MOMENTS_PIECE + MOMENTS_LAP, count) - 1
    var square = Square(count: EACH * moments.len)
    square.gives.setLen square.count * square.count
    for i in moments:
      template moment: untyped = equations.moments[i]
        ## Alias sums of moment.
      let row = EACH * (i - moments.a)
      for a in 0..<EACH:
        let at = (row + a) * square.count + row
        for b in 0..a: square.gives[at+b] = moment.own[a][b]
        square.gives[at+a] += firms[EACH*i+a]
        if row == 0: continue
        for b in 0..<EACH: square.gives[at-EACH+b] = moment.before[a][b]
    result.add Piece(moments: moments, square: square)


func ease(pieces: var seq[Piece]; mark: Mark; inverse: array[3, Vector]) =
  ## Take off each piece what mark does to it, by going where moments leave it.
  for tie in mark.ties:
    var own: array[EACH, Vector]
    for a in 0..<EACH: own[a] = inverse * (tie.gives[0][a], tie.gives[1][a], tie.gives[2][a])
    for k in max((tie.moment - MOMENTS_LAP) div MOMENTS_PIECE, 0)..pieces.high:
      template piece: untyped = pieces[k]
        ## Alias piece.
      if tie.moment < piece.moments.a: break
      if tie.moment > piece.moments.b: continue
      let row = EACH * (tie.moment - piece.moments.a)
      for other in mark.ties:
        if other.moment > tie.moment or other.moment < piece.moments.a: continue
        let column = EACH * (other.moment - piece.moments.a)
        for a in 0..<EACH:
          let at = (row + a) * piece.square.count + column
          for b in 0..<EACH:
            piece.square.gives[at+b] -= own[a].x * other.gives[0][b] +
              own[a].y * other.gives[1][b] + own[a].z * other.gives[2][b]


func ease(
  whole: var Square; mark: Mark; inverse: array[3, Vector]; bends: openArray[array[2, Bend]];
  seen: var seq[Tug]
) =
  ## Take off film that bends at joints alone what mark does to it.
  ##   `seen` is storage that caller keeps from mark to mark, so that none is allocated for each.
  # Add up how each joint pulls at mark.
  seen.setLen 0
  for tie in mark.ties:
    for bend in bends[tie.moment]:
      var k = 0
      while k < seen.len and seen[k].joint != bend.joint: inc k
      if k == seen.len: seen.add Tug(joint: bend.joint)
      for axis in 0..2:
        for l in 0..<EACH_JOINT: seen[k].gives[axis][l] += product(tie.gives[axis], bend.goes[l])

  # Let each pair of them, and what all share, ease each other.
  template ease(row: int; own: Vector; one: Tug) =
    ## Take off row what joint does by mark that goes so.
    let at = row * whole.count + EACH_JOINT * one.joint
    for l in 0..<EACH_JOINT:
      whole.gives[at+l] -=
        own.x * one.gives[0][l] + own.y * one.gives[1][l] + own.z * one.gives[2][l]
  for one in seen:
    for k in 0..<EACH_JOINT:
      let own = inverse * (one.gives[0][k], one.gives[1][k], one.gives[2][k])
      for other in seen:
        if other.joint <= one.joint: ease EACH_JOINT * one.joint + k, own, other
  let base = whole.count - SHARED
  for a in mark.touched:
    let own = inverse * mark.shared[a]
    for one in seen: ease base + a, own, one
    for b in mark.touched:
      if b <= a: whole.gives[(base+a)*whole.count+base+b] -= dot(own, mark.shared[b])


func toGuide(
  equations: Equations; inverses: openArray[array[3, Vector]]; firms: openArray[float]
): Option[Guide] =
  ## Solve marks away from sums of each piece and of whole, and split all; none where one holds not.
  ##   Hot path: linear in marks, and for each of them in pairs of its looks within one piece, and
  ##       in pairs of joints that see it. Split of whole grows with cube of joints.
  let (bends, joints) = equations.toBends
  var
    guide = Guide(
      pieces: equations.toPieces(firms), bends: bends,
      whole: equations.toWhole(bends, joints, firms))
    seen: seq[Tug]
  for m, mark in equations.marks:
    guide.pieces.ease mark, inverses[m]
    guide.whole.ease mark, inverses[m], bends, seen
  for piece in guide.pieces.mitems:
    if not piece.square.split: return
  if guide.whole.split: return some(guide)


func guided(guide: Guide, left: seq[float]): seq[float] =
  ## Say which step each piece of film would take by itself, and film that bends at joints alone.
  result.setLen left.len
  for piece in guide.pieces:
    let first = EACH * piece.moments.a
    var answer = newSeq[float](piece.square.count)
    piece.square.solve(left.toOpenArray(first, first + answer.high), answer)
    for k, move in answer: result[first+k] += move

  # Pull at joints as moments beside them are pulled, and let those go along.
  let (base, base_whole) = (left.len - SHARED, guide.whole.count - SHARED)
  var pulls, moves = newSeq[float](guide.whole.count)
  for i, bends in guide.bends:
    for (joint, goes) in bends:
      for k in 0..<EACH_JOINT:
        pulls[EACH_JOINT*joint+k] +=
          product(goes[k], left.toOpenArray(EACH * i, EACH * i + EACH - 1))
  for k in 0..<SHARED: pulls[base_whole+k] = left[base+k]
  guide.whole.solve(pulls, moves)
  for i, bends in guide.bends:
    for (joint, goes) in bends:
      for k in 0..<EACH_JOINT:
        for a in 0..<EACH: result[EACH*i+a] += goes[k][a] * moves[EACH_JOINT*joint+k]
  for k in 0..<SHARED: result[base+k] = moves[base_whole+k]



#[ Step ]#

func moved(
  equations: Equations; inverses: openArray[array[3, Vector]]; firms, way: seq[float]
): seq[float] =
  ## Say how claims pull at each unknown once all move so, while marks go where that leaves them.
  ##   Hot path: runs once for each way, linear in looks. Allocates its answer alone.
  let base = equations.base
  result.setLen way.len
  for i, firm in firms: result[i] = firm * way[i]
  for i, moment in equations.moments:
    let row = EACH * i
    for a in 0..<EACH:
      var sum = 0.0
      for b in 0..<EACH: sum += moment.own[a][b] * way[row+b]
      if i > 0:
        for b in 0..<EACH:
          sum += moment.before[a][b] * way[row-EACH+b]
          result[row-EACH+b] += moment.before[a][b] * way[row+a]
      result[row+a] += sum
    for a in 0..<SHARED:
      let share = way[base+a]
      var sum = 0.0
      for b in 0..<EACH:
        sum += moment.shared[a][b] * way[row+b]
        result[row+b] += moment.shared[a][b] * share
      result[base+a] += sum
  for a in 0..<SHARED:
    for b in 0..<SHARED: result[base+a] += equations.shared[a][b] * way[base+b]

  for m, mark in equations.marks:
    var pulls: array[3, array[2, float]]  # Hold two sums side by side, so that both go at once.
    for a in mark.touched:
      for axis, part in [mark.shared[a].x, mark.shared[a].y, mark.shared[a].z]:
        pulls[axis][0] += part * way[base+a]
    for tie in mark.ties:
      let row = EACH * tie.moment
      for axis in 0..2:
        for a in countup(0, EACH - 2, 2):
          pulls[axis][0] += tie.gives[axis][a] * way[row+a]
          pulls[axis][1] += tie.gives[axis][a+1] * way[row+a+1]
        pulls[axis][0] += tie.gives[axis][EACH-1] * way[row+EACH-1]
    let gone = inverses[m] * (pulls[0][0] + pulls[0][1], pulls[1][0] + pulls[1][1],
      pulls[2][0] + pulls[2][1])
    for a in mark.touched: result[base+a] -= dot(mark.shared[a], gone)
    for tie in mark.ties:
      let row = EACH * tie.moment
      for a in 0..<EACH:
        result[row+a] -= tie.gives[0][a] * gone.x + tie.gives[1][a] * gone.y +
          tie.gives[2][a] * gone.z


func alone(equations: Equations; firms, pulls: seq[float]): float =
  ## Say most that one unknown by itself could still gain, which no guide can hide.
  let base = equations.base
  for i, pull in pulls:
    let give = if i < base: equations.moments[i div EACH].own[i mod EACH][i mod EACH]
               else: equations.shared[i-base][i-base]
    result = max(result, pull * pull / (give + firms[i]))


func descend(
  step, pulls: var seq[float]; equations: Equations; guide: Guide;
  inverses: openArray[array[3, Vector]]; firms: seq[float]; left: float; ways_most: int
): tuple[ways: int, gained: float] =
  ## Go down from step by one way after other, each told by guide, and none undoing any before it,
  ##     until such share of step is left (conjugate gradients). Count ways, and what they gain.
  ##   Step is empty where sums hold none.
  ##   Guide that left some unknown nearly free says that nothing is left where step is not begun.
  ##       So it is asked besides what each unknown could gain `alone`.
  var
    way = guide.guided(pulls)
    pull = product(pulls, way)
    before = Inf
  for count in 1..ways_most:
    result.ways = count
    if pull == 0.0: return  # Exact: nothing pulls any more.
    let
      moved = equations.moved(inverses, firms, way)
      share = pull / product(way, moved)
      gain = share * pull
    if not (gain > 0.0):
      if not (result.gained > 0.0): step.setLen 0
      return
    for i, value in step.mpairs: value += share * way[i]
    for i, value in pulls.mpairs: value -= share * moved[i]
    result.gained += gain
    let little = left * left * result.gained
    if max(gain, before) <= little and equations.alone(firms, pulls) <= little: return
    before = gain
    let
      next = guide.guided(pulls)
      pull_next = product(pulls, next)
    for i, value in way.mpairs: value = next[i] + pull_next / pull * value
    pull = pull_next


func solved*(
  equations: Equations; damping: float; guide: var Guide; left = LEFT_ROUND
): Option[Step] =
  ## Find step that brings all claims nearest to nought, each shorter by so much of its own give.
  ##   It is that step within such share of it.
  ##   None where claims say nothing sound, as where phone told no number.
  ##     Unknown that no claim names stays where it is (`LEAST_ALWAYS`).
  ##   Guide of earlier round serves, and is made anew only where it asks for many ways.
  let base = equations.base
  var
    firms = newSeq[float](equations.push.len)  # Hold how much less each unknown gives.
    inverses = newSeq[array[3, Vector]](equations.marks.len)
    pulls = equations.push  # Hold how claims pull at each unknown that is left.
    gained = 0.0
  for i, moment in equations.moments:
    for a in 0..<EACH: firms[EACH*i+a] = moment.own[a][a].firmed(damping)
  for a in 0..<SHARED: firms[base+a] = equations.shared[a][a].firmed(damping)
  for m, mark in equations.marks:
    var rows = mark.gives
    rows[0].x += rows[0].x.firmed(damping)
    rows[1].y += rows[1].y.firmed(damping)
    rows[2].z += rows[2].z.firmed(damping)
    inverses[m] = rows.inverse
    let gone = inverses[m] * mark.push
    gained += dot(mark.push, gone)
    for a in 0..<SHARED: pulls[base+a] -= dot(mark.shared[a], gone)
    for tie in mark.ties:
      for a in 0..<EACH:
        pulls[EACH*tie.moment+a] -= tie.gives[0][a] * gone.x + tie.gives[1][a] * gone.y +
          tie.gives[2][a] * gone.z

  # Go down by guide of earlier round, and go on by new one where that one is tired.
  var step = newSeq[float](pulls.len)
  template descend(most: int) =
    ## Go down by guide from where step stands.
    let went = step.descend(pulls, equations, guide, inverses, firms, left, most)
    guide.ways = went.ways
    gained += went.gained
  let tired = guide.ways_first + WAYS_TIRED
  guide.ways = tired
  if guide.bends.len == equations.moments.len: descend(tired)
  if step.len == 0 or guide.ways == tired:
    let made = equations.toGuide(inverses, firms)
    if made.isNone: return
    guide = made.get
    step.setLen pulls.len
    descend(WAYS_MOST)
    guide.ways_first = guide.ways
  if step.len == 0: return

  # Solve each mark off them.
  var answer = Step(
    moments: newSeq[Own](equations.moments.len), marks: newSeq[Vector](equations.marks.len),
    gain: gained)
  for i in 0..<base: answer.moments[i div EACH][i mod EACH] = step[i]
  for a in 0..<SHARED: answer.shared[a] = step[base+a]
  for m, mark in equations.marks:
    var rest = mark.push
    for a in 0..<SHARED: rest = rest - mark.shared[a] * answer.shared[a]
    for tie in mark.ties:
      template own: untyped = answer.moments[tie.moment]
        ## Alias step of moment.
      for a in 0..<EACH:
        rest = rest - (tie.gives[0][a], tie.gives[1][a], tie.gives[2][a]) * own[a]
    answer.marks[m] = inverses[m] * rest
  some(answer)


func solved*(equations: Equations, damping: float, left = LEFT_ROUND): Option[Step] =
  ## Find same step, with no guide at hand.
  var guide: Guide
  equations.solved(damping, guide, left)


func spread*(equations: sink Equations, slopes: Step): Option[float] =
  ## Say how far number may be off that unknowns make, each by such slope: one spread of it.
  ##   Claims are taken as off by one each, and apart from each other. Solver that weighs them so
  ##       says by that how sure it is (Gauss and Markov).
  ##   None where claims say nothing sound.
  for i, pull in equations.push.mpairs:
    pull = if i < equations.base: slopes.moments[i div EACH][i mod EACH]
           else: slopes.shared[i-equations.base]
  for i, mark in equations.marks.mpairs: mark.push = slopes.marks[i]
  # Claims that pull so gain by step just what pulls and step make, which is square of spread.
  let moved = equations.solved(DAMPING_SPREAD, LEFT_SPREAD)
  if moved.isSome: return some(sqrt(moved.get.gain))
