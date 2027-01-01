## Hold marks that are found again to those that plain search over all of them finds.
##
##   Faces are drawn: some are alike in most of what they show, as marks of one room are.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, math, random, unittest]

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
