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
##     It gives each picture that film holds with its time there, since decoder can drop one.
##     Film that ends early, never comes or is black costs its own pictures alone.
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
    recorded: seq[Picture]  ## Hold each picture that recorder noted.
    places_by_film: seq[seq[int]]  ## Hold place in recording of each picture of film.
    film, came: int  ## Hold film that comes now, and place of its next picture there.
    left: seq[int]  ## List films that caller leaves out.
    passed*: int  ## Count pictures past `FILMED_MOST`, which are left out.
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
  FILMED_MOST = 360.0
    ## Solve for so many seconds of film at most: 900 moments hold 0.5 GB in each copy of sums.
  ALONG_MOST = 0.004
    ## Take picture of decoder for one that phone noted, where their times in film part by less:
    ##     pictures come 0.008 apart or more, and first real phone noted them within 0.0003.
  DARK_MOST = 0.5  ## Leave film out where larger share of its pictures holds fewer.
  UNSURE_MOST = 0.5
    ## Say nothing of camera where it may be off by more metres: room is some few metres wide.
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
  # Leave out what would take hours and more memory than computer has.
  var filmed = 0.0
  for i in 1..result.takes.high:
    if result.takes[i].film == result.takes[i-1].film:
      filmed += result.takes[i].at - result.takes[i-1].at
    if filmed <= FILMED_MOST: continue
    result.passed = result.takes.len - i
    result.takes.setLen i
    break

  result.recorded = recording.pictures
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


func add*(survey: var Survey; film: int; along: float; grey: sink Grey) =
  ## Take next picture of film, which stands so many seconds after its first one.
  ##   Films come in order of recording.
  ##   Picture that camera told no lens of is passed over, and so is one that recorder never noted.
  if film != survey.film: (survey.film, survey.came) = (film, 0)
  template noted(k: int): float = float(survey.recorded[survey.places_by_film[film][k]].along) / 1e6
    ## Read seconds in film that recorder noted for picture.
  while survey.came < survey.places_by_film[film].len and
      noted(survey.came) < along - ALONG_MOST: inc survey.came
  if survey.came == survey.places_by_film[film].len or
      noted(survey.came) > along + ALONG_MOST: return

  # Leave out pictures that stand before this one and never came.
  let place = survey.places_by_film[film][survey.came]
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


func leave*(survey: var Survey, film: int) = survey.left.add film
  ## Leave film out, since caller cannot say when its pictures were taken.


func finish*(survey: var Survey) =
  ## End films, so each picture that never came is left out.
  ##   So is each film that caller left, and each one most of whose pictures show too few marks, as
  ##       one that is black.
  survey.skip survey.takes.len - survey.next
  var
    counts = newSeq[int](survey.takes.len)
    dark, all = newSeq[int](survey.places_by_film.len)
  for glimpse in survey.glimpses: inc counts[glimpse.take]
  for i, take in survey.takes:
    inc all[take.film]
    if counts[i] < MARKS_LEAST: inc dark[take.film]
  for film in survey.left: dark[film] = all[film]
  func isDark(film: int): bool = float(dark[film]) > DARK_MOST * float(all[film])
    ## Say whether film shows too little to hold phone, or is left.

  # Give each take that is left its new place, and lay all that names takes on that.
  var
    takes: seq[Take]
    chosen, place_by_take: seq[int]
    pictures: seq[Halvings]
    glimpses: seq[Glimpse]
  for take in survey.takes:
    place_by_take.add takes.len
    if not take.film.isDark: takes.add take
  for k, i in survey.chosen:
    if survey.takes[i].film.isDark: continue
    chosen.add place_by_take[i]
    pictures.add survey.pictures[k]
  for glimpse in survey.glimpses:
    if survey.takes[glimpse.take].film.isDark: continue
    glimpses.add glimpse
    glimpses[^1].take = place_by_take[glimpse.take]
  (survey.takes, survey.next) = (takes, takes.len)
  (survey.chosen, survey.pictures, survey.glimpses) = (chosen, pictures, glimpses)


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
  ##   Long film is begun by turn that chip was found to add in its first part.
  ##     Pull that it adds is left to guess, since that is where weight shows whether size is right.
  looks = glimpses.looks(survey.takes, survey.chosen, survey.felt, float(survey.size.height))
  let width = float(survey.size.width)
  var bias: Bias
  if survey.chosen.len > MOMENTS_FIRST:
    var near = looks.filterIt(it.moment < MOMENTS_FIRST)
    let begun = near.begun(
      survey.takes, survey.chosen[0..<MOMENTS_FIRST], survey.felt, survey.told, width)
    bias[Instrument.Turn] = survey.settledInSteps(begun, near).bias[Instrument.Turn]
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
  if survey.takes.len == 0: return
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
  ##   Trust falls where chip alone carries phone.
  ##     Nothing is said of moment past `UNSURE_MOST`, as in film that is joined to no other one.
  let span = survey.felt.span
  var ats: seq[float]
  for i in 0..int((span.b - span.a) * PACE): ats.add span.a + float(i) / PACE
  let walk = room.walked(survey.felt, ats)
  result = initStream[Stand, 3](ats.len, toSpan(2.0 / PACE))
  var i = 0  # Hold take of picture that came last.
  for k, at in ats:
    let unsure = room.unsure(at)
    if walk[k].isNone or unsure > UNSURE_MOST: continue
    while i < survey.takes.high and survey.takes[i+1].seenAtMiddle <= at: inc i
    let
      take = survey.takes[i]
      glass = room.glasses[take.lens]
      phone = walk[k].get
      camera = phone.axes * take.camera * toAxes(glass.lean)
      (c, s) = (cos(take.turned), sin(take.turned))
      trust = float32(unsure).toTrust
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
