## Trace motion through time several ways at once, and keep easiest one that nothing blocks.
##
##   Hand that goes over head may come down on either side of it, and only what follows says which.
##     So several poses are kept at each moment, and history of each is one way motion could go.
##     Rejected: carry one pose.  It picks side once, on what was easy then, and stays caught there.
##   Every few moments joined hands are also tried on each side of each head.
##     Step that takes arm through body is found by `clear`, and weighed past any other way.
##       So side is changed where hands go over heads, unless score leaves no such way.
##   Easiest history is found by dynamic programming: total of each pose, and of each step.
##     Cost: `WAYS_MOST` poses are settled for each moment, where one would do on straight road.
##   What comes out is laid on `band`, which evens it.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector
import ./[ask, braid, clear, figure, settle]


type  #  Define what is asked, and ways that lead through it.
  Moment* = object  ## Define what one moment asks: guide, and which figure couple wear.
    guide*: Guide
    worn*: int

  Sown* = object  ## Define pose offered to one moment, beside those carried there.
    at*: int
    pose*: Pose
    is_held*: bool  ## Say whether moment stands so, and no other way is asked there.

  Way = object  ## Define one pose of one moment, and best way to it.
    pose: Pose
    places: Places
    cost, total: float
    came_from: int

  Fan = object  ## Define poses kept at one moment.
    ways: array[10, Way]
    bound: int

const  #  Bound ways, and weigh steps.
  WAYS_MOST = Fan.ways.len
  SAME = 0.05  ## Take two poses as one where no point stands further apart than this.
  KEEPING = 0.3  ## Keep carried pose near where body takes it by this weight.
  STEPS_CARRY = 14
  STEPS_TRY = 25
  TRY_SECONDS* = 0.1  ## Try other sides this often.
  AROUND = 0.26  ## Try grips this far from middle of head.
  BLOCKED = 40.0  ## Weigh step that passes through something, so it is taken last of all.
  EFFORT = 6.0  ## Weigh square of what moves in one step.
  FALLEN = 3.0  ## Weigh pose that breaks limit.


func carried*(pose: Pose; guide_from, guide_to: Guide): Pose =
  ## Take pose along as each dancer turns and travels: arms go with their own body.
  ##   Grips stay, since both dancers hold them.
  result = pose
  let (ahead, aside) =
    if guide_to.is_placed: (guide_to.apart, guide_to.aside) else: (pose[APART], pose[ASIDE])
  result[APART] = ahead
  result[ASIDE] = aside
  for who in Dancer:
    let
      before = pose.chest(who, guide_from.turned, guide_from.stoops, 1.0)
      after = result.chest(who, guide_to.turned, guide_to.stoops, 1.0)
    for side in Side:
      for at in [arm(who, side).elbow, arm(who, side).wrist]:
        result.setPoint(at, after.toRoom(before.toOwn(pose.point(at))))


func stride*(a, z: Pose): float =
  ## Measure furthest any point moves from one pose to other.
  for i in 0..<(SIZE - POINTS) div 3:
    result = max(result, distance(a.point(POINTS + 3 * i), z.point(POINTS + 3 * i)))


func effort(a, z: Pose): float =
  ## Measure all that moves from one pose to other, squared and summed.
  for q in POINTS..<SIZE:
    let apart = z[q] - a[q]
    result += apart * apart


func join(pose: var Pose, before, after: Figure) =
  ## Start each new grip midway between two hands that take it.
  for link in Side:
    if after.hold[link].isNone or before.hold[link] == after.hold[link]: continue
    let
      lead = pose.point(arm(Dancer.Lead, link).wrist)
      follow = pose.point(arm(Dancer.Follow, after.hold[link].get).wrist)
    pose.setPoint(link.grip, (lead + follow) * 0.5)


iterator sides(pose: Pose, figure: Figure, guide: Guide): Pose =
  ## Yield pose with each joined hand on each side of each head in turn.
  for link in Side:
    if figure.hold[link].isNone: continue
    for who in Dancer:
      let
        chest = pose.chest(who, guide.turned, guide.stoops, 1.0)
        head = chest.head(guide.stoops[who]).toRoom((0.0, 0.0, TOP_HEAD))
      for quarter in 0..3:
        let
          angle = PI * 0.25 + PI * 0.5 * float(quarter)
          grip: Vector = (
            head.x + AROUND * cos(angle),
            head.y + AROUND * sin(angle),
            max(pose[link.grip+2], guide.seat[link].z),
          )
        var tried = pose
        tried.setPoint(link.grip, grip)
        for arm in [arm(Dancer.Lead, link), arm(Dancer.Follow, figure.hold[link].get)]:
          tried.reachTo(arm, grip, guide.turned, guide.stoops)
        yield tried


func keep(fan: var Fan, way: Way) =
  ## Keep pose, unless one like it is kept or all kept are easier.
  for i in 0..<fan.bound:
    if stride(fan.ways[i].pose, way.pose) >= SAME: continue
    if way.total < fan.ways[i].total: fan.ways[i] = way
    return
  if fan.bound < WAYS_MOST:
    fan.ways[fan.bound] = way
    inc fan.bound
    return
  var hardest = 0
  for i in 1..<WAYS_MOST:
    if fan.ways[i].total > fan.ways[hardest].total: hardest = i
  if way.total < fan.ways[hardest].total: fan.ways[hardest] = way


func uneasy(settled: Settled): float =
  ## Weigh pose: its cost, and more where it breaks limit.
  settled.cost + (if settled.is_standing: 0.0 else: FALLEN)


proc trace*(
  desk: var Desk, figures_whole: seq[Figure], moments: seq[Moment], sowns: seq[Sown], every: int
): seq[Pose] =
  ## Find easiest way through every moment, from poses offered to it.
  ##   `every` says after how many moments other sides are tried.
  ##   Free arms are in way of nothing here; `free` plans them after.
  ##   Kept whole past sixty lines: way forth and way back read same fans.
  var
    figures = figures_whole
    fans = newSeq[Fan](moments.len)
    sown = 0
  for figure in figures.mitems: figure = figure.bare
  for i in 0..<moments.len:
    template here: untyped = fans[i]
      ## Alias fan, since `let` of object copies it.
    template figure: untyped = figures[moments[i].worn]
      ## Alias figure couple wear.

    # Carry every way kept at last moment here, and offer other sides.
    var tries: seq[tuple[pose: Pose, steps: int]]
    if i > 0:
      for k in 0..<fans[i-1].bound:
        var moved = carried(fans[i-1].ways[k].pose, moments[i-1].guide, moments[i].guide)
        if moments[i].worn != moments[i-1].worn:
          moved.join(figures[moments[i-1].worn], figure)
        tries.add (moved, STEPS_CARRY)
      if i mod every == 0:
        var best = 0
        for k in 1..<fans[i-1].bound:
          if fans[i-1].ways[k].total < fans[i-1].ways[best].total: best = k
        let from_pose = tries[best].pose
        for pose in from_pose.sides(figure, moments[i].guide): tries.add (pose, STEPS_TRY)
    var is_held = false
    while sown < sowns.len and sowns[sown].at == i:
      if sowns[sown].is_held:
        is_held = true
        tries.setLen 0
      tries.add (sowns[sown].pose, STEPS_TRY)
      inc sown

    # Settle each, and find easiest way kept that leads to it.
    for tried in tries:
      let settled =
        if is_held: Settled(pose: tried.pose, is_standing: true)
        else:
          desk.settle(figure, moments[i].guide, tried.pose, tried.pose, KEEPING, tried.steps)
      figure.place(moments[i].guide.turned, moments[i].guide.stoops, settled.pose)
      var way = Way(
        pose: settled.pose, places: figure.places, cost: settled.uneasy, total: Inf)
      if i == 0: way.total = way.cost
      else:
        for a in 0..<fans[i-1].bound:
          template last: untyped = fans[i-1].ways[a]
            ## Alias way it may come from.
          let total = last.total + way.cost + EFFORT * effort(last.pose, way.pose)
          if total >= way.total: continue
          let
            is_clear = clearance(figure, last.places, way.places).is_clear
            blocked = if is_clear: 0.0 else: BLOCKED
          if total + blocked >= way.total: continue
          way.total = total + blocked
          way.came_from = a
      here.keep way

  # Read easiest history back.
  result.setLen moments.len
  var at = 0
  for k in 1..<fans[^1].bound:
    if fans[^1].ways[k].total < fans[^1].ways[at].total: at = k
  for i in countdown(moments.high, 0):
    result[i] = fans[i].ways[at].pose
    at = fans[i].ways[at].came_from
