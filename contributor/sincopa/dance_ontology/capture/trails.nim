## Follow small marks of room from picture to picture of film, off what phone felt between them.
##
##   |----------|------------------------------------------------------------------------|
##   | Code     | Meaning                                                                |
##   |----------|------------------------------------------------------------------------|
##   | Glimpse  | where mark of room falls in one picture                                |
##   | Trailing | follower: last picture, and marks that it still holds there            |
##   | follow   | next picture of film: marks that are found again, and new ones         |
##   | break    | end of film: nothing in next picture is same                           |
##   |----------|------------------------------------------------------------------------|
##
##   Chip that feels turn says where each mark falls next, but for step of phone.
##     So follower looks there, and hand may shake as fast as it likes.
##   Mark that is lost is never given its number again here: `returns` finds it once path is known.

{.experimental: "strictFuncs".}

import std/options

import ./[axes, carries, greys, lenses]

export carries, greys, lenses


type  #  Define what follower gives, and what it keeps.
  Glimpse* = object  ## Define where mark of room falls in one picture.
    take*: int  ## Hold place of picture among takes.
    mark*: int  ## Hold number of mark, which no other mark has.
    spot*: Spot

  Trailing* = object  ## Define follower of marks through one film after other.
    last: Halvings  ## Hold last picture; empty at start of film.
    take: int
    marks: seq[Glimpse]  ## Hold marks that last picture shows.
    count: int  ## Count marks that were ever given number.

const  #  Set how many marks are followed, and how near each other. Lengths are shares of width.
  MARKS_MOST = 450
  MARKS_LEAST = 350  ## Look for new marks where picture shows fewer than this.
  APART = 28.0 / 1920.0  ## Ask marks to stand so far apart.
  EDGE = 8.0 / 1920.0  ## Drop mark so near edge.
  SIZES = 4  ## Draw picture so many times, each half as wide as one before.
  NO_BIAS: Bias = default(Bias)


func spotTurned*(before, after: Take; turn: Axes; spot: Spot): Spot =
  ## Say where spot falls in later picture, where phone only turned between both.
  ##   `turn` holds axes of phone after turn, in those that it had before.
  let
    way = before.camera.outward(spot.toRay(before.focal, before.middle))
    ray = after.camera.inward(turn.inward(way))
    ahead = max(ray.z, 1e-3)  # Mark that turns out of sight falls far outside picture.
  Spot(x: float32(ray.x / ahead * after.focal + after.middle.x),
    y: float32(ray.y / ahead * after.focal + after.middle.y))


func `break`*(trailing: var Trailing) =
  ## End film: next picture shares no mark with last one.
  trailing.last.setLen 0
  trailing.marks.setLen 0


func follow*(
  trailing: var Trailing; takes: openArray[Take]; i: int; grey: sink Grey; felt: Felt
): seq[Glimpse] =
  ## Find marks of last picture in this one, and new ones where few are left.
  ##   Linear in marks, and in points of picture where new ones are looked for.
  let
    (width, height) = (grey.width, grey.height)
    edge = float32(EDGE * float(width))
    picture = grey.halvings(SIZES)
  if trailing.last.len > 0:
    let before = trailing.take
    if takes[i].reel != takes[before].reel: trailing.break
    else:
      # Look for each mark where turn of phone puts it.
      let turn = felt.carry(
        takes[before].seenAtMiddle, takes[i].seenAtMiddle, NO_BIAS).axes
      var held: seq[Glimpse]
      for mark in trailing.marks:
        let
          guess = takes[before].spotTurned(takes[i], turn, mark.spot)
          found = trailing.last.followed(
            picture, mark.spot, guess, float32(takes[before].focal / takes[i].focal))
        if found.isSome and picture[0].isWithin(found.get, edge):
          held.add Glimpse(take: i, mark: mark.mark, spot: found.get)
      trailing.marks = held

  # Look for new marks, away from ones that are held.
  if trailing.marks.len < MARKS_LEAST:
    var taken: seq[Spot]
    for mark in trailing.marks: taken.add mark.spot
    for spot in picture[0].corners(
      taken, MARKS_MOST - taken.len, float32(APART * float(width))
    ):
      if not picture[0].isWithin(spot, edge): continue
      trailing.marks.add Glimpse(take: i, mark: trailing.count, spot: spot)
      inc trailing.count
  trailing.last = picture
  trailing.take = i
  trailing.marks
