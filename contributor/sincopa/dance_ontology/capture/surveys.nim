## Take films of phone picture by picture, and say where phone stood and what stands round it.
##
##   |---------|--------------------------------------------------------------------------|
##   | Code    | Meaning                                                                  |
##   |---------|--------------------------------------------------------------------------|
##   | Survey  | all that is kept of films while their pictures come                      |
##   | wants   | next picture that survey waits for: its film, and its place there        |
##   | add     | next picture, whose marks are followed and which is kept where it counts |
##   | solved  | room and path that all pictures and chip tell together, and its verdict  |
##   | pathed  | path of camera as stream, for file of session                            |
##   |---------|--------------------------------------------------------------------------|
##
##   Caller hands pictures over in order, so program reads file and page reads its own film.
##   Room is solved in three steps, each off one before:
##     - marks that were followed give path of each film, and chip lays films beside each other;
##     - films are joined by marks that they share, and solved anew;
##     - each mark is found again in every picture, and solved again, `RETURNS` times.

{.experimental: "strictFuncs".}

import std/[math, options, tables]

import ./[returns, rooms, transcripts, verdicts, walks]
from ../src/dance_ontology/measure import cos, sin

export rooms, transcripts, verdicts


type  #  Define what is kept of films, and what they tell.
  Survey* = object  ## Define all that is kept of films while their pictures come.
    size: Size
    takes*: seq[Take]
    felt*: Felt
    told: array[Lens, Told]
    chosen*: seq[int]  ## List takes that are solved for.
    next: int  ## Hold place of take that comes next.
    trailing: Trailing
    glimpses*: seq[Glimpse]  ## Hold where each mark that was followed fell in each picture.
    pictures: seq[Halvings]  ## Hold picture of each moment that is solved for.

  Solution* = object  ## Define what films and chip tell together.
    room*: Room
    looks*: seq[Look]
    verdict*: Verdict  ## Hold what path was judged by; caller shows no path that does not hold.

const
  APART = 0.2  ## Solve for pictures so many seconds apart.
  SIZES = 3  ## Keep picture at so many sizes.
  PACE = 30.0  ## Say so many times each second where camera was.
  RETURNS = 3  ## Look for marks again so many times: each finds what last one put right.
  LOOSE = 12.0 / 1920.0  ## Drop look that misses by more than this once room is rough.
  TIGHT = 5.0 / 1920.0  ## Drop it past this once room is good.


func initSurvey*(recording: Recording; size: Size; apart = APART): Survey =
  ## Open survey of films, whose pictures come at such size.
  result = Survey(
    size: size, takes: recording.takes(size), felt: recording.motion.initFelt)
  result.told = recording.told(result.takes)
  result.chosen = result.takes.moments(apart)


func isDone*(survey: Survey): bool = survey.next > survey.takes.high
  ## Say whether each picture has come.

func wants*(survey: Survey): Take = survey.takes[survey.next]
  ## Name picture that comes next, by its film and its place in recording.


func add*(survey: var Survey, grey: sink Grey) =
  ## Take picture that survey wants.
  let i = survey.next
  if i == 0 or survey.takes[i].film != survey.takes[i-1].film: survey.trailing.break
  if survey.pictures.len < survey.chosen.len and survey.chosen[survey.pictures.len] == i:
    survey.pictures.add halvings(grey, SIZES)
  survey.glimpses.add survey.trailing.follow(survey.takes, i, grey, survey.felt)
  inc survey.next


func settledInSteps(survey: Survey; room: Room; looks: var seq[Look]): Room =
  ## Settle room from rough guess: strays go first, then floor is held level, then all settles.
  result = room.settled(looks, survey.felt, 4)
  looks = result.trimmed(looks, LOOSE)
  result = result.settled(looks, survey.felt, 4)
  looks = result.trimmed(looks, TIGHT)
  for _ in 1..3: result = result.settled(looks, survey.felt, 5).floored
  result = result.settled(looks, survey.felt)


func rough*(survey: Survey; glimpses: openArray[Glimpse]; looks: var seq[Look]): Room =
  ## Solve room from marks that were followed alone.
  looks = glimpses.looks(survey.takes, survey.chosen, survey.felt, float(survey.size.height))
  let begun = looks.begun(
    survey.takes, survey.chosen, survey.felt, survey.told, float(survey.size.width))
  survey.settledInSteps(begun, looks)


func joined*(survey: Survey; room: Room; looks: seq[Look]): seq[Glimpse] =
  ## Give one number to marks that are one in several films.
  let names = room.joined(looks, survey.takes, survey.pictures)
  result = survey.glimpses
  for glimpse in result.mitems: glimpse.mark = names.getOrDefault(glimpse.mark, glimpse.mark)


func returned*(survey: Survey; room: Room; looks: var seq[Look]): Room =
  ## Find each mark in every picture, and settle room on that.
  looks = room.refound(looks, survey.takes, survey.pictures, survey.felt)
  result = room
  looks = result.trimmed(looks, LOOSE)
  result = result.settled(looks, survey.felt, 5)
  looks = result.trimmed(looks, TIGHT)
  result = result.floored.settled(looks, survey.felt)


func solved*(survey: Survey): Solution =
  ## Solve room and path from all pictures, and judge them.
  ##   Room is turned so that its edges run along its axes, and its floor lies at nought.
  var looks: seq[Look]
  result.room = survey.rough(survey.glimpses, looks)
  let glimpses = survey.joined(result.room, looks)
  result.room = survey.rough(glimpses, looks)
  for _ in 1..RETURNS: result.room = survey.returned(result.room, looks)
  result.room = result.room.tied(looks, survey.takes)
  let edges = result.room.edges(survey.takes, survey.pictures, survey.felt)
  result.verdict = result.room.judged(
    looks, glimpses, survey.takes, survey.chosen, edges, survey.felt, float(survey.size.height))
  result.room = result.room.headed(edges)
  result.looks = looks


func pathed*(survey: Survey, room: Room): Stream[Stand, 3] =
  ## Say where camera was, and which ways it looked, all through recording.
  ##   Camera is that of picture that stands upright, as phone was held when last film began.
  ##   Moment that nothing tells says nothing, and trust falls where chip alone carries phone.
  let span = survey.felt.span
  var ats: seq[float]
  for i in 0..int((span.b - span.a) * PACE): ats.add span.a + float(i) / PACE
  let walk = room.walked(survey.felt, ats)
  result = initStream[Stand, 3](ats.len, toSpan(2.0 / PACE))
  var i = 0  # Hold take of picture that came last.
  for k, at in ats:
    if walk[k].isNone: continue
    while i < survey.takes.high and survey.takes[i+1].seenAtMiddle <= at: inc i
    let
      take = survey.takes[i]
      glass = room.glasses[take.lens]
      phone = walk[k].get
      camera = phone.axes * take.camera * toAxes(glass.lean)
      (c, s) = (cos(take.turned), sin(take.turned))
      trust = float32(room.unsure(at)).toTrust
    var sample = Sample[Stand, 3](at: Tick(0) + toSpan(at))
    for stand, way in [
      Stand.At: phone.place + phone.axes.outward(glass.place),
      # Picture is turned clockwise until it stands upright, so its right was up or down before.
      Stand.Right: camera[0] * c - camera[1] * s,
      Stand.Up: -camera[1] * c - camera[0] * s,
      Stand.Ahead: camera[2],
    ]:
      sample.row[stand] = some(Reading[3](
        value: [float32(way.x), float32(way.y), float32(way.z)], trust: trust))
    discard result.add(sample)  # Moments come in order, and hold numbers alone.
