## Hold marks that are found again to those that plain search over all of them finds.
##
##   Faces are drawn: some are alike in most of what they show, as marks of one room are.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, math, options, random, sequtils, unittest]

import ../../capture/[axes, rooms]
import ../../capture/returns {.all.}


const
  FACES = 1500  ## Draw so many faces: more than are compared at once.
  MARKS = 400  ## Draw them off so many marks, so each has some.
  ASKED = 60
  APART = 10  ## Let marks differ along so many ways above all, as faces of film do.
  REST = 0.1  ## Let them differ every other way by such share of that.
  SPREADS = [0.02, 0.2, 2.0]
    ## Let faces of one mark part by so much: nearly one, as in film, and like any other one.
  OPEN_MOST = 0.1  ## Let gists leave such share of faces to be compared whole, once next is found.

const  #  Set how pictures are drawn among marks.
  PLACES = 200  ## Take so many pictures among marks.
  SHOWN = 40  ## Let each show so many of them.
  TURN_MOST = 0.05  ## Let guess have picture turned so many radians off.
  OFF_MOST = 1e-6  ## Let place and turn come out so far off, in metres and in radians.

privateAccess(Ballot)
privateAccess(Pair)
privateAccess(Seen)


proc faces(rng: var Rand; count: int; spread: float): seq[Seen] =
  ## Draw faces of marks, each one long, which share most of what they show.
  var
    common: array[128, float]
    ways: array[APART, array[128, float]]
    marks = newSeq[array[128, float]](MARKS)
  for value in common.mitems: value = 2.0 + rng.rand(1.0)
  for way in ways.mitems:
    for value in way.mitems: value = rng.gauss(0.0, 1.0 / sqrt(float(APART)))
  for mark in marks.mitems:
    var shares: array[APART, float]
    for share in shares.mitems: share = rng.gauss
    for k, value in mark.mpairs:
      value = common[k] + REST * rng.gauss
      for n, share in shares: value += share * ways[n][k]
  for _ in 1..count:
    var seen = Seen(mark: rng.rand(MARKS - 1))
    for k, value in seen.face.mpairs:
      value = float32(abs(marks[seen.mark][k] + spread * rng.gauss))
    let long = sqrt(product(seen.face, seen.face))
    for value in seen.face.mitems: value = value / long
    result.add seen


proc place(rng: var Rand): Vector =
  ## Draw place in room some metres wide.
  (rng.rand(-2.0..2.0), rng.rand(-2.0..2.0), rng.rand(-1.2..1.2))


proc shown(rng: var Rand; stance: Stance; count: int): tuple[room: Room, pairs: seq[Pair]] =
  ## Draw marks of other film, and ray at which picture from stance shows each.
  while result.pairs.len < count:
    let
      mark = rng.place
      way = (mark - stance.place).unit
    if way.isNone or distance(mark, stance.place) < 0.5: continue
    result.pairs.add Pair(ray: stance.turn.inward(way.get), mark: result.room.marks.len)
    result.room.marks.add mark


func apart(a, b: Stance): float =
  ## Say how far two stances lie apart, by place or by turn, whichever is more.
  max(distance(a.place, b.place), norm((a.turn.flipped * b.turn).toTurn))


proc heading(rng: var Rand): Axes = toAxes((0.0, 0.0, rng.rand(-3.0..3.0)))
  ## Draw turn about upright.


func nearestPlain(one: Seen, faces: seq[Seen]): tuple[mark: int, best, next: float32] =
  ## Find nearest mark by comparing each face whole.
  result = (-1, -1'f32, -1'f32)
  for other in faces:
    let likeness = product(one.face, other.face)
    if likeness > result.best:
      if other.mark != result.mark: result.next = result.best
      (result.best, result.mark) = (likeness, other.mark)
    elif likeness > result.next and other.mark != result.mark: result.next = likeness



suite "Internal: Returns":
  test "no two faces are more alike than their gists allow":
    for spread in SPREADS:
      var rng = initRand(7)
      let
        faces = rng.faces(FACES, spread)
        directions = faces.directions
      for i in 0..<ASKED:
        for other in faces:
          check product(faces[i].face, other.face) <=
            product(faces[i].face.gist(directions), other.face.gist(directions)) + ROUNDED


  test "mark that looks most like one asked is same one that plain search finds":
    for spread in SPREADS:
      var rng = initRand(8)
      let
        faces = rng.faces(FACES, spread)
        asked = rng.faces(ASKED, spread)
        directions = faces.directions
      var gists: seq[Gist]
      for one in faces: gists.add one.face.gist(directions)
      for i, found in asked.nearest(faces, gists, directions):
        checkpoint $spread & ", " & $i
        check found == asked[i].nearestPlain(faces)


  test "gists pass over most faces, where faces of one mark look alike":
    var
      rng = initRand(8)
      open = 0
    let
      faces = rng.faces(FACES, SPREADS[0])
      asked = rng.faces(ASKED, SPREADS[0])
      directions = faces.directions
    var gists: seq[Gist]
    for one in faces: gists.add one.face.gist(directions)
    for i, found in asked.nearest(faces, gists, directions):
      for gist in gists: open += int(isOpen(asked[i].face.gist(directions), gist, found.next))
    checkpoint $open & " of " & $(FACES * ASKED)
    check float(open) < OPEN_MOST * float(FACES * ASKED)


  test "two rays tell place and heading of picture, where upright alone is known":
    var
      rng = initRand(9)
      count = 0
    for _ in 1..PLACES:
      let
        stance: Stance = (rng.place, toAxes((0.0, 0.0, rng.rand(-3.0..3.0))))
        (room, pairs) = rng.shown(stance, 2)
        found = room.stances(pairs[0], pairs[1])
      if max(abs(pairs[0].ray.z), abs(pairs[1].ray.z)) < RISE_LEAST: continue
      inc count
      checkpoint $stance & " " & $found
      check found.anyIt(it.apart(stance) < OFF_MOST)
    check count > PLACES div 2


  test "picture that was guessed some off is settled among marks":
    var rng = initRand(10)
    for _ in 1..PLACES:
      let
        (heading, off) = (rng.rand(-3.0..3.0), rng.rand(-TURN_MOST..TURN_MOST))
        stance: Stance = (rng.place, toAxes((0.0, 0.0, heading)))
        (room, pairs) = rng.shown(stance, SHOWN)
        guess: Stance = (stance.place + (0.05, -0.04, 0.03), toAxes((0.0, 0.0, heading + off)))
        found = room.settled(pairs, toSeq(0..<SHOWN), guess)
      checkpoint $stance & " " & $found
      check found.apart(stance) < OFF_MOST


  test "film is turned as most marks of its pictures say, and one in no picture shares none":
    var rng = initRand(11)
    let
      turn = rng.heading
      near = toAxes((0.0, 0.0, 0.5 * TURN_SAME)) * turn
      other = toAxes((0.0, 0.0, 1.0)) * turn
    func ballot(turn: Axes, count: int): Ballot =
      ## Draw what picture says that has so many pairs.
      result.turn = turn
      for k in 1..count: result.pairs.add (k, FACES + k)
    let found = [ballot(other, 30), ballot(turn, 20), ballot(near, 20)].toSeq.elected
    check found.held == @[1, 2]
    check found.count == 40
    check norm((found.turn.flipped * turn).toTurn) < TURN_SAME
    check newSeq[Ballot]().elected.held.len == 0


  test "films stand as first one, through other films that they share marks with":
    # Third film shares marks with both others, and those share none. Fourth one shares none, but
    #   lies in stretch of second. Fifth one shares none, and lies alone.
    var rng = initRand(12)
    const stretches = @[0, 1, 2, 1, 3]
    for is_back in [false, true]:
      var
        (shared, turns) = (newSeq[int](25), newSeq[Axes](25))
        truths = @[AXES_ROOM, rng.heading, rng.heading]
      for (a, b, count) in [(2, 0, 50), (1, 2, 30), (1, 0, 5)]:
        # Few marks that first two share say wrong, so they must not count.
        let turn = if count < VOTES_LEAST: rng.heading else: truths[b].flipped * truths[a]
        shared[if is_back: b*5+a else: a*5+b] = count
        turns[if is_back: b*5+a else: a*5+b] = if is_back: turn.flipped else: turn
      truths.add [truths[1], AXES_ROOM]
      for film, found in turned(shared, turns, stretches):
        checkpoint $is_back & ", " & $film
        check norm((found.flipped * truths[film]).toTurn) < OFF_MOST
