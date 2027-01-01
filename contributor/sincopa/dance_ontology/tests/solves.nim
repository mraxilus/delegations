## Solve recording that was drawn, and lay path that comes out on true one.
##
##   Suites of rooms share this (Article IX.11): one holds good recordings (`test_rooms.nim`), and
##       other one those that lie (`test_lies.nim`). It is no suite itself.

{.experimental: "strictFuncs".}

import std/[math, sequtils]

import ./chambers
import ../capture/surveys
from ../src/dance_ontology/measure import Radians

export chambers, surveys


const  #  Set how near path has to come.
  APART_MOST* = 0.02  ## Let place be off by so many metres at median.
  SIZE_MOST* = 0.03  ## Let size of path be off by such share.
  HEIGHT_MOST* = 0.04  ## Let height over floor be off by so many metres at median.


type Outcome* = object  ## Define what survey made of one drawn recording.
  chamber*: Chamber
  survey*: Survey
  room*: Room
  looks*: seq[Look]
  verdict*: Verdict


func count*(chamber: Chamber, film: int): int =
  ## Count pictures of film that were drawn.
  chamber.recording.pictures.countIt(it.film == film)


proc surveyed*(
  chamber: Chamber; recording: Recording; gone: openArray[int] = []; blacks: set[uint8] = {}
): Outcome =
  ## Give each picture to survey of recording, and solve it.
  ##   Pictures at such places never come, and those of such films are black.
  result.chamber = chamber
  result.survey = recording.initSurvey(SIZE)
  var black = chamber.pictures[0]
  for cell in black.cells.mitems: cell = 0
  for i, picture in chamber.pictures:
    let film = chamber.recording.pictures[i].film
    if i in gone: continue
    let along = float(chamber.recording.pictures[i].along) / 1e6
    result.survey.add(film, along, if uint8(film) in blacks: black else: picture)
  result.survey.finish
  let solved = result.survey.solved
  (result.room, result.looks, result.verdict) = (solved.room, solved.looks, solved.verdict)


func laid*(room: Room, sway: Sway): tuple[off, size, height: float] =
  ## Lay path on true one by heading and place, since nothing tells those.
  ##   Give how far it is off at median, how large it is as share of true one, and how far its
  ##       heights over floor are off at median.
  var
    truths, places: seq[Vector]
    middle, middle_true: Vector
    heights, offs: seq[float]
  let share = 1.0 / float(room.moments.len)
  for moment in room.moments:
    places.add moment.place
    truths.add sway.at(moment.at).at
    middle = middle + places[^1] * share
    middle_true = middle_true + truths[^1] * share
    heights.add places[^1].z - truths[^1].z
  var (along, across, square, square_true) = (0.0, 0.0, 0.0, 0.0)
  for i in 0..places.high:
    let (a, b) = (places[i] - middle, truths[i] - middle_true)
    along += a.x * b.x + a.y * b.y
    across += a.x * b.y - a.y * b.x
    square += dot(a, a)
    square_true += dot(b, b)
  let turn = Radians(arctan2(across, along))
  for i in 0..places.high:
    offs.add distance(
      (places[i] - middle).spun((0.0, 0.0, 1.0), turn), truths[i] - middle_true)
  (offs.median, sqrt(square / square_true), heights.median)
