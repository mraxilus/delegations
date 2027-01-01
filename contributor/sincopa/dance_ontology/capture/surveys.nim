## Take films of phone picture by picture, and say where phone stood and what stands round it.
##
##   |---------|--------------------------------------------------------------------------|
##   | Code    | Meaning                                                                  |
##   |---------|--------------------------------------------------------------------------|
##   | Survey  | all that is kept of films while their pictures come                      |
##   | add     | next picture of film, whose marks are followed, kept where it counts     |
##   | finish  | end of films, so picture that never came is left out                     |
##   | solved  | room and path that all pictures and chip tell together, and its verdict  |
##   | pathed  | path of camera as stream, for file of session                            |
##   |---------|--------------------------------------------------------------------------|
##
##   Caller hands pictures over in order, so program reads file and page reads its own film.
##     It gives each picture that film holds, and survey knows which one camera told nothing of.
##     Film that ends early, or never comes, costs its own pictures alone.
##   Room is solved in three steps, each off one before:
##     - marks that were followed give path of each film, and chip lays films beside each other;
##     - films are joined by marks that they share, and solved anew;
##     - each mark is found again in every picture, and solved again, `RETURNS` times.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils, tables]

import ./[returns, rooms, transcripts, verdicts, walks]
from ../src/dance_ontology/measure import cos, sin

export rooms, transcripts, verdicts


type  #  Define what is kept of films, and what they tell.
  Survey* = object  ## Define all that is kept of films while their pictures come.
    size: Size
    places_by_film: seq[seq[int]]  ## Hold place in recording of each picture of film.
    film, came: int  ## Hold film that comes now, and how many of its pictures came.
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
  APART_MOST = 0.4
    ## Solve for them so far apart at most, where film is long: at 0.8 first real path broke.
  MOMENTS_FIRST = 75
    ## Learn what chip adds from so many moments first, 15 to 30 s of film: it can turn phone by
    ##     quarter degree each second, which bends guess of longer film past mending.
  MOMENTS_FINE = 300.0  ## Keep them near each other up to so many, since time grows with cube.
  SIZES = 3  ## Keep picture at so many sizes.
  PACE = 30.0  ## Say so many times each second where camera was.
  RETURNS = 3  ## Look for marks again so many times: each finds what last one put right.
  LOOSE = 12.0 / 1920.0  ## Drop look that misses by more than this once room is rough.
  TIGHT = 5.0 / 1920.0  ## Drop it past this once room is good.


func apart(takes: openArray[Take]): float =
  ## Say how many seconds apart to solve for pictures: more where films are long.
  var filmed = 0.0
  for i in 1..takes.high:
    if takes[i].film == takes[i-1].film: filmed += takes[i].at - takes[i-1].at
  clamp(filmed / MOMENTS_FINE, APART, APART_MOST)


func initSurvey*(recording: Recording; size: Size): Survey =
  ## Open survey of films, whose pictures come at such size.
  result = Survey(
    size: size, takes: recording.takes(size), felt: recording.motion.initFelt)
  result.places_by_film.setLen recording.films.len
  for i, picture in recording.pictures: result.places_by_film[picture.film].add i
  result.told = recording.told(result.takes)
  result.chosen = result.takes.moments(result.takes.apart)


func isDone(survey: Survey): bool = survey.next > survey.takes.high
  ## Say whether each picture came, or was left out.


func skip(survey: var Survey, count: int) =
  ## Leave out so many pictures that come next, since film does not hold them.
  if count == 0: return
  let first = survey.next
  survey.takes.delete first ..< first + count
  var chosen: seq[int]
  for i in survey.chosen:
    if i < first: chosen.add i
    elif i >= first + count: chosen.add i - count
  survey.chosen = chosen


func add*(survey: var Survey; film: int; grey: sink Grey) =
  ## Take next picture of film; films come in order of recording.
  ##   Picture that camera told no lens of is passed over, and so is one that recorder never noted.
  if film != survey.film: (survey.film, survey.came) = (film, 0)
  let k = survey.came
  inc survey.came
  if k > survey.places_by_film[film].high: return

  # Leave out pictures that stand before this one and never came.
  let place = survey.places_by_film[film][k]
  var count = 0
  while survey.next + count < survey.takes.len and
      survey.takes[survey.next+count].picture < place: inc count
  survey.skip count
  if survey.isDone or survey.takes[survey.next].picture != place: return

  # Follow marks into it, and keep it where room is solved for it.
  let i = survey.next
  if i == 0 or survey.takes[i].film != survey.takes[i-1].film: survey.trailing.break
  if survey.pictures.len < survey.chosen.len and survey.chosen[survey.pictures.len] == i:
    survey.pictures.add halvings(grey, SIZES)
  survey.glimpses.add survey.trailing.follow(survey.takes, i, grey, survey.felt)
  inc survey.next


func finish*(survey: var Survey) =
  ## End films, so each picture that never came is left out.
  survey.skip survey.takes.len - survey.next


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
  ##   Long film is begun by what chip was found to add in its first part.
  looks = glimpses.looks(survey.takes, survey.chosen, survey.felt, float(survey.size.height))
  let width = float(survey.size.width)
  var bias: Bias
  if survey.chosen.len > MOMENTS_FIRST:
    var near = looks.filterIt(it.moment < MOMENTS_FIRST)
    let begun = near.begun(
      survey.takes, survey.chosen[0..<MOMENTS_FIRST], survey.felt, survey.told, width)
    bias = survey.settledInSteps(begun, near).bias
  let begun = looks.begun(
    survey.takes, survey.chosen, survey.felt, survey.told, width, bias)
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


func isBare(room: Room, looks: openArray[Look]): bool =
  ## Say whether looks tell fewer numbers than room and phone hold, as in film that is black.
  ##   Look tells two; mark holds three, and phone six at each moment.
  2 * looks.len < 3 * room.marks.len + 6 * room.moments.len or looks.len == 0


func solved*(survey: Survey): Solution =
  ## Solve room and path from all pictures, and judge them.
  ##   Film that shows too little gets no verdict, so its path is refused.
  ##   Room is turned so that its edges run along its axes, and its floor lies at nought.
  doAssert survey.isDone, "Survey must be finished before it is solved."
  var looks: seq[Look]
  result.room = survey.rough(survey.glimpses, looks)
  if result.room.isBare(looks): return
  let glimpses = survey.joined(result.room, looks)
  result.room = survey.rough(glimpses, looks)
  for _ in 1..RETURNS:
    if result.room.isBare(looks): return
    result.room = survey.returned(result.room, looks)
  if result.room.isBare(looks): return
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
