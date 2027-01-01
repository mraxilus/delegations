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
##     - marks that were followed give path of each stretch of films, through which chip carries
##         phone;
##     - films are joined by marks that they share, however far apart, and solved anew at once;
##     - each mark is found again in every picture, and room is solved once more.
##       That is done again only where it moved path far, as in film of 20 min. Three times over,
##           path of short film was 0.1 cm further off on mean of 24 drawn rooms.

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
    passed*: int  ## Count pictures past `MOMENTS_MOST`, which are left out.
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
    height*: Option[tuple[far, unsure: float]]
      ## Hold how high phone stood over floor, and one spread of that, in metres.
      ##   None where room has no floor, as where phone moved too little to tell how large it is.

const
  APART = 0.2  ## Solve for pictures so many seconds apart.
  APART_MOST = 0.4
    ## Solve for them so far apart at most, where film is long: at 0.8 first real path broke.
  MOMENTS_PIECE = 25
    ## Learn turns of phone over so many moments at once: 5 to 10 s of film in hand, and up to 100 s
    ##     at rest, where chip adds nothing by then.
    ##   Chip can turn phone by quarter degree each second, which bends longer piece past mending.
    ##   Of 40 drawn hands, none came out bent over two minutes, and one did with pieces of 40.
  BEGUN_MOST = 5  ## Begin piece so many times at most.
  TURN_LEAST = 0.0003
    ## Begin it anew where it learned more turn of chip than this, in radians per second: over 10 s
    ##     rest bends it by 3 mrad, which is less than `LOOSE`.
  MOMENTS_SHARED = 10  ## Let piece hold so many moments of one before, so that it lies on that.
  MOMENTS_FINE = 300.0
    ## Keep them near each other up to so many, since each costs time. Past that they stand further
    ##     apart, as far as they may in film of 7 min, which came out 0.4 cm off.
  SIZES = 3  ## Keep picture at so many sizes.
  MOMENTS_MOST = 3000
    ## Solve for so many of them at most, which is 20 min of film for phone that moves, and three
    ##     hours for phone that lies still. Their pictures alone hold 2 GB.
  ALONG_MOST = 0.004
    ## Take picture of decoder for one that phone noted, where their times in film part by less:
    ##     pictures come 0.008 apart or more, and first real phone noted them within 0.0003.
  DARK_MOST = 0.5  ## Leave film out where larger share of its pictures holds fewer.
  UNSURE_MOST = 0.5
    ## Say nothing of camera where it may be off by more metres: room is some few metres wide.
  HEIGHT_MOST = 0.1
    ## Take room as without floor where height over it is unsure by larger share, since size of room
    ##     is as unsure then, and dancers of 1.7 m would stand 17 cm off.
    ##   Phone that lay still from start gives path that holds, and room of any size.
  PACE = 30.0  ## Say so many times each second where camera was.
  STRAY_ROUGH = 8.0
    ## Count look for half that is off by so many spreads, while guess is rough: that is 0.02
    ##     radians, and turns of long film come out bent by up to 0.033.
  ROUNDS_ROUGH = 4  ## Settle so many rounds while looks that stray are still among them.
  MOVED_MOST = 0.03
    ## Find marks again where that moved path by more metres than this on mean. Mark 2 m away then
    ##     lay past edge of what `returns` searches (`FAR`), so many marks were missed.
    ##   Drawn film of 20 min moved by 22 cm, and 25 shorter ones by 2.6 cm at most.
  RETURNS_MOST = 3  ## Find marks so many times at most: drawn film of 20 min took all.
  LOOSE = 12.0 / 1920.0  ## Drop look that misses by more than this once room is rough.
  TIGHT = 5.0 / 1920.0  ## Drop it past this once room is good.


func apart(takes: openArray[Take], felt: Felt): float =
  ## Say how many seconds apart to solve for pictures: more where phone moves through long films.
  var stirred = 0.0
  for i in 1..takes.high:
    if takes[i].film == takes[i-1].film: stirred += felt.stirred(takes[i-1].at..takes[i].at)
  clamp(stirred / MOMENTS_FINE, APART, APART_MOST)


func initSurvey*(recording: Recording; size: Size): Survey =
  ## Open survey of films, whose pictures come at such size.
  result = Survey(
    size: size, takes: recording.takes(size), felt: recording.motion.initFelt)
  result.chosen = result.takes.moments(result.felt, result.takes.apart(result.felt))
  # Leave out what would take hours and more memory than computer has.
  if result.chosen.len > MOMENTS_MOST:
    result.chosen.setLen MOMENTS_MOST
    result.passed = result.takes.high - result.chosen[^1]
    result.takes.setLen result.chosen[^1] + 1

  result.recorded = recording.pictures
  result.places_by_film.setLen recording.films.len
  for i, picture in recording.pictures: result.places_by_film[picture.film].add i
  result.told = recording.told(result.takes)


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
  var kept: Kept
  result = room.settled(looks, survey.felt, kept, ROUNDS_ROUGH, STRAY_ROUGH)
  result = result.settled(looks, survey.felt, kept, ROUNDS_ROUGH)
  looks = result.trimmed(looks, LOOSE)
  result = result.settled(looks, survey.felt, kept, ROUNDS_ROUGH)
  looks = result.trimmed(looks, TIGHT)
  for _ in 1..3: result = result.settled(looks, survey.felt, kept, 5).floored
  result = result.settled(looks, survey.felt, kept)


func isBare(room: Room, looks: openArray[Look]): bool =
  ## Say whether looks tell fewer numbers than room and phone hold, as in film that is black.
  ##   Look tells two; mark holds three, and phone six at each moment.
  2 * looks.len < 3 * room.marks.len + 6 * room.moments.len or looks.len == 0


func piece(
  survey: Survey; chosen: openArray[int]; looks: openArray[Look]; moments: Slice[int]; bias: Bias
): Option[Room] =
  ## Solve piece of film as film of its own, roughly, since its turns alone are wanted.
  ##   It is begun anew until turn that chip adds stays, since guess bends by rest of it.
  ##   None where piece shows too little.
  var all: seq[Look]
  for look in looks:
    if look.moment notin moments: continue
    all.add look
    all[^1].moment -= moments.a

  # Keep turn that each round learned, and nothing else of it.
  var
    learned = bias
    kept: Kept
  for _ in 1..BEGUN_MOST:
    var
      near = all
      room = near.begun(survey.takes, chosen[moments], survey.felt, survey.told,
        float(survey.size.width), learned)
    if room.isBare(near): return
    room = room.settled(near, survey.felt, kept, ROUNDS_ROUGH)
    near = room.trimmed(near, LOOSE)
    if room.isBare(near): return
    room = room.settled(near, survey.felt, kept, ROUNDS_ROUGH)
    let more = room.bias[Instrument.Turn] - learned[Instrument.Turn]
    learned[Instrument.Turn] = room.bias[Instrument.Turn]
    result = some(room)
    if norm(more) < TURN_LEAST: return


func turned(
  survey: Survey; chosen: openArray[int]; looks: openArray[Look]
): tuple[axes: seq[Axes], bias: Bias] =
  ## Say which way phone pointed at each moment, piece of film by piece, and what chip adds.
  ##   Each piece begins by turn that chip was found to add in one before, and learns it anew.
  ##   Piece that shows too little is turned by chip alone.
  let count = chosen.len
  template done: int = result.axes.len
    ## Count moments that are turned.
  while done < count:
    let
      first = clamp(done - MOMENTS_SHARED, 0, max(count - MOMENTS_PIECE, 0))
      moments = first ..< min(first + MOMENTS_PIECE, count)
      piece = survey.piece(chosen, looks, moments, result.bias)
    if piece.isNone:
      if done == 0: result.axes.add AXES_ROOM
      for i in done..moments.b:
        let (before, after) = (survey.takes[chosen[i-1]], survey.takes[chosen[i]])
        result.axes.add result.axes[^1] *
          survey.felt.carry(before.seenAtMiddle, after.seenAtMiddle, result.bias).axes
      continue

    # Lay it on moments before by one in middle of those that both hold.
    let
      room = piece.get
      shared = (first + done - 1) div 2
      lay =
        if done == 0: AXES_ROOM
        else: result.axes[shared] * room.moments[shared-first].axes.flipped
    for i in done..moments.b: result.axes.add lay * room.moments[i-first].axes
    result.bias[Instrument.Turn] = room.bias[Instrument.Turn]


func stretches(survey: Survey): seq[Slice[int]] =
  ## List moments that chip carries into each other, group by group.
  template at(k: int): float = survey.takes[survey.chosen[k]].seenAtMiddle
    ## Read when picture of moment was taken.
  for k in 0..survey.chosen.high:
    if k == 0 or at(k) - at(k - 1) > CARRIED_MOST: result.add k..k
    else: result[^1].b = k


func roughAlone(survey: Survey; looks: var seq[Look]): Room =
  ## Solve each stretch of films as if there were no other one.
  ##   Each stands upright by its own weight, and where it began: nothing says yet how they lie.
  ##   What all share, as how lens bends, comes from stretch that shows most.
  let all = looks
  looks.setLen 0
  var most = -1  # Hold count of looks that widest stretch left.
  for stretch in survey.stretches:
    var own: seq[Look]
    for look in all:
      if look.moment notin stretch: continue
      own.add look
      own[^1].moment -= stretch.a
    let
      chosen = survey.chosen[stretch]
      (turns, bias) = survey.turned(chosen, own)
    var room = own.begun(survey.takes, chosen, survey.felt, survey.told, float(survey.size.width),
      bias, turns)
    if room.isBare(own):
      # It shows too little, so its moments are kept as chip turned them, and nothing else.
      own.setLen 0
      room = Room(width: float(survey.size.width), told: survey.told)
      for k, i in chosen:
        room.moments.add Moment(take: i, at: survey.takes[i].seenAtMiddle, axes: turns[k])
    else: room = survey.settledInSteps(room, own)

    # Put it behind ones before it.
    for look in own:
      looks.add look
      looks[^1].moment += stretch.a
      looks[^1].mark += result.marks.len
    let (moments, marks, names) =
      (result.moments & room.moments, result.marks & room.marks, result.names & room.names)
    if own.len > most: (result, most) = (room, own.len)
    (result.moments, result.marks, result.names) = (moments, marks, names)
  result.floor = none(float)
  result.on_floor.setLen 0


func rough*(
  survey: Survey; glimpses: openArray[Glimpse]; looks: var seq[Look]; before = Room()
): Room =
  ## Solve room from marks that were followed alone.
  ##   It is begun by turns of room that was solved before, or else by those that pieces of film
  ##       tell. Pull that chip adds is left to guess, since that is where weight shows whether size
  ##       is right.
  looks = glimpses.looks(survey.takes, survey.chosen, survey.felt, float(survey.size.height))
  if before.moments.len == 0: return survey.roughAlone(looks)
  let
    bias: Bias = [Instrument.Pull: default(Vector), Instrument.Turn: before.bias[Instrument.Turn]]
    begun = looks.begun(survey.takes, survey.chosen, survey.felt, survey.told,
      float(survey.size.width), bias, before.moments.mapIt(it.axes))
  survey.settledInSteps(begun, looks)


func joined*(survey: Survey; room: var Room; looks: seq[Look]): seq[Glimpse] =
  ## Give one number to marks that are one in several films, and turn films as those tell.
  let joints = room.joined(looks, survey.takes, survey.pictures)
  for moment in room.moments.mitems:
    moment.axes = joints.turns[survey.takes[moment.take].reel] * moment.axes
  result = survey.glimpses
  for glimpse in result.mitems: glimpse.mark = joints.names.getOrDefault(glimpse.mark, glimpse.mark)


func strayed(a, b: Room): float =
  ## Say how many metres path of one room lies from path of other on mean, moment by moment.
  ##   Median says nothing where less than half of film moved.
  ##   Film that shares no mark with others moves at no cost, so it can ask for look that gains
  ##       nothing.
  for i, moment in a.moments:
    result += distance(moment.place, b.moments[i].place) / float(a.moments.len)


func returned*(survey: Survey; room: Room; looks: var seq[Look]): Room =
  ## Find each mark in every picture, and settle room on that, until path moves little by it.
  result = room
  for _ in 1..RETURNS_MOST:
    let before = result
    looks = result.refound(looks, survey.takes, survey.pictures, survey.felt)
    looks = result.trimmed(looks, LOOSE)
    var kept: Kept
    result = result.settled(looks, survey.felt, kept, 5)
    looks = result.trimmed(looks, TIGHT)
    result = result.floored.settled(looks, survey.felt, kept)
    if result.isBare(looks) or result.strayed(before) <= MOVED_MOST: return


func grounded(
  room: var Room; looks: openArray[Look]; takes: openArray[Take]; felt: Felt
): Option[tuple[far, unsure: float]] =
  ## Say how high phone stood over floor, and take floor away whose height nothing tells well.
  result = room.height(looks, takes, felt)
  if result.isSome and result.get.unsure <= HEIGHT_MOST * result.get.far: return
  result = none((float, float))
  room.floor = none(float)
  room.on_floor.setLen 0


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
  result.room = survey.rough(glimpses, looks, result.room)
  if result.room.isBare(looks): return
  result.room = survey.returned(result.room, looks)
  if result.room.isBare(looks): return
  result.room = result.room.tied(looks, survey.takes)
  result.height = result.room.grounded(looks, survey.takes, survey.felt)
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
  let walks = room.walked(survey.felt, ats)
  result = initStream[Stand, 3](ats.len, toSpan(2.0 / PACE))
  var i = 0  # Hold take of picture that came last.
  for k, at in ats:
    if walks[k].isNone or walks[k].get.unsure > UNSURE_MOST: continue
    while i < survey.takes.high and survey.takes[i+1].seenAtMiddle <= at: inc i
    let
      take = survey.takes[i]
      glass = room.glasses[take.lens]
      phone = walks[k].get.phone
      camera = phone.axes * take.camera * toAxes(glass.lean)
      (c, s) = (cos(take.turned), sin(take.turned))
      trust = float32(walks[k].get.unsure).toTrust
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
