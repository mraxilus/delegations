discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:danger --boundChecks:on"
"""
## Hold path of phone that program finds to path along which film was drawn.
##
##   Program is told what real phone writes, and nothing of path, of room, or of how lens bends.
##     Its films part, its lens changes, its zoom grows and light doubles (`chambers.nim`).
##   Recording that lies is refused, with nobody to look at picture (`test_lies.nim`).
##   One room is drawn for each seed, and followed once, so each law reads what stands already.
##     First one is told of its lenses. Other one lacks end of first film and two pictures of
##         second, and camera told nothing of one more.
##     Phone of one more film is laid down, and little of its view shows anything.
##   Built for speed, but with check of each index, which program itself drops.
##   Not covered: real phone. Record gives figures of first real recording.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, importutils, math, options, random, sequtils, strformat, unittest]

import ./solves
import ../capture/[equations {.all.}, rooms {.all.}, walks]
from ../capture/surveys {.all.} import grounded, MOMENTS_MOST, MOVED_MOST, strayed
import ../simulation/vector
from ../src/dance_ontology/measure import `=~`


const  #  Set what is drawn.
  SEEDS = [11, 12]
  LACKING = 6  ## Let first film of second room end so many pictures early.
  LOST = [0, 12]  ## Let decoder drop these pictures of its second film.
  UNTOLD = 20  ## Let camera tell nothing of this one.
  SEEDS_LONG = [11, 15, 17]
    ## Draw hands for which guess off chip alone ended hundreds of metres off, and one whose size
    ##     comes out by small gains alone.
  LONG = [(0.6, 120.6)]  ## Let one film last two minutes.
  FAR = [(0.6, 4.6), (124.6, 127.6)]
    ## Let films part so far that chip knows neither place nor turn any more.
  WIDE = [(0.6, 4.6), (14.6, 17.6)]
    ## Let them part so that chip carries phone over all of gap, but from one side at each moment.
  SEED_LOOSE = 13  ## Draw hand for which film of other room comes out half metre off.
  LAID = 5.0  ## Lay phone down at this second, so that second film shows all from one place.
  HUSHED = 60.0  ## Let chip say nothing for one second from here on, in midst of gap.
  NEAR = 3.0  ## Ask for path so many seconds from film.
  BEYOND = 9.0  ## Ask for none from so many seconds on.
  EACH_SECOND = 10.0  ## Ask so many times each second where phone is.
  UNSURES_MOST = 3.0  ## Let it stand off by so many spreads of what path says.
  STEP_MOST = 0.1  ## Let hand move phone by so many metres from one of those times to next.
  WALKED_LEAST = 120  ## Ask for so many of those at least that path says something of.
  STILL = (seed: 12, films: [(8.6, 32.6)], rests: @[10.0..Inf], pace: 5, shown: 0.12)
    ## Let phone be laid down after so many seconds, and film on through one lens, with only such
    ##     share of its view not bare.
  BARE = 90'u8  ## Paint what is bare so dark.
  HELD_BY = 50
    ## Ask half of its pictures for so many looks: limit for each mark alone gives some 40.

  BENT = 0.4  ## Bend path by so many metres from its first moment to its last.
  BENT_OFF = (begun: 0.1, after: 0.01)
    ## Let that put it off by so many metres at least, and come out so near: 0.11 and 0.006 when
    ##     set, and 0.016 where marks were found once alone.
  DARK = 8..16  ## Let light be out from so many seconds of that film on to so many.
  DARK_OFF_MOST = 0.003
    ## Let phone that rests in dark come out so many metres off: 0.001 when set, and 0.009 to 0.021
    ##     where chip alone carries it.
  SLIDING = (films: [(0.6, 14.6)], rests: @[4.0..Inf], slide: (at: 5.0, pace: 0.05), pace: 5,
    dark: 7..12)
    ## Let phone be laid down, and then slide evenly on, with light out from so many seconds of
    ##     film on to so many.
  SLID_OFF_MOST: array[bool, float] = [0.006, 0.02]
    ## Let it come out so many metres off at any moment, in light and where light goes out: 0.005
    ##     and 0.012 at most of 20 drawn films each.
  HOUR = [(0.6, 3600.6)]  ## Let phone film for so long.
  SEED_ADDING = 16  ## Draw chip that wanders past what `CALM_TURN` lets turn stray, in first hour.
  ADDED_LEFT = 2e-4  ## Let chip add so many radians each second once that is taken off.
  TREMOR = (size: 0.01, rate: 4.0 * PI)
    ## Let hand that holds phone as still as it can sway by so many metres and radians, and go round
    ##     by so many radians in second: once in each time of which chip asks whether it lay still.
  HAND = [(0.6, 1600.6)]  ## Let hand that moves film for longer than is solved for.
  MARKS_SHOWN = 500  ## Let each picture of it show so many marks.
  MARK_LASTS = [5, 20]  ## Let half of marks stay in so many pictures, and other half in so many.
  LASTING_LEAST = 0.9  ## Ask for so many of looks that are kept to be at marks that stay long.
  DANCED = [(0.6, 8.6)]  ## Let couple dance before phone for so long.
  PACE_DANCED = 10  ## Take so many pictures each second then, so that law takes less long.
  RESTS_DANCED = 2.6  ## Lay phone down after two seconds of that, as one who films dance does.
  RESTS_ROUNDED = 1.0
    ## Lay it down sooner: doubt of that height came out as none by rounding alone, while sums were
    ##     split undamped.
  STILL_MOST = 0.002  ## Let phone that never moves seem to move by so many metres.

const  #  Set how slope of cost is read.
  WAYS = 12  ## Read it along so many ways, each of which moves all unknowns at once.
  WAYS_ROOM = 40
    ## Let step of room ask for so many ways: 33 when set. It asked for 69 where solver was not told
    ##     how film moves along axes, and for 57 where it was not told how film turns.
  OFF = 1e-3  ## Move room off its best place by so much first, so that each claim pulls.
  NUDGE = 1e-6  ## Read cost so far to each side.
  SLOPES_MOST = 0.01  ## Let slope be off by such share of most.

privateAccess(Equations)
privateAccess(equations.Mark)
privateAccess(Sway)


proc stepped(rng: var Rand; room: Room; size: float): Step =
  ## Draw step of every unknown, each by about such size.
  for _ in room.moments:
    var own: Own
    for value in own.mitems: value = rng.gauss(0.0, size)
    result.moments.add own
  for value in result.shared.mitems: value = rng.gauss(0.0, size)
  for _ in room.marks:
    result.marks.add (rng.gauss(0.0, size), rng.gauss(0.0, size), rng.gauss(0.0, size))


func bent(room: Room; looks: openArray[Look]): Room =
  ## Bend path more and more along its time, and move each mark with moments that saw it.
  let
    begun = room.moments[0].at
    bends = room.moments.mapIt(it.at - begun).mapIt(it / (room.moments[^1].at - begun)).mapIt(
      (BENT * it^2, 0.5 * BENT * sin(3.0 * it), 0.0))
  var counts = newSeq[int](room.marks.len)
  for look in looks: inc counts[look.mark]
  result = room
  for look in looks:
    result.marks[look.mark] = result.marks[look.mark] +
      bends[look.moment] * (1.0 / float(counts[look.mark]))
  for i, moment in result.moments.mpairs: moment.place = moment.place + bends[i]


proc filmedDance(rests: seq[Slice[float]]): Outcome =
  ## Draw film of two who dance, with phone that rests so, and solve it.
  var
    rng = initRand(SEEDS[0])
    sway = rng.swayed
  (sway.rests, sway.is_danced) = (rests, true)
  let chamber = rng.filmed(sway, films = DANCED, pace = PACE_DANCED)
  surveyed(chamber, chamber.recording)



suite "Internal: Rooms":
  #  Draw each room, and solve it once; first one tells everything, and other one lacks some.
  var outcomes: seq[Outcome]
  for i, seed in SEEDS:
    var rng = initRand(seed)
    let chamber = rng.filmed(rng.swayed, is_telling = i == 0)
    var
      recording = chamber.recording
      gone: seq[int]
    if i == 1:
      recording.shots.delete chamber.count(0) + UNTOLD
      gone = toSeq(chamber.count(0) - LACKING ..< chamber.count(0))
      for place in LOST: gone.add chamber.count(0) + place
    outcomes.add surveyed(chamber, recording, gone)


  test "path of phone is one that was drawn, through both films, each lens and each zoom":
    for outcome in outcomes:
      let laid = outcome.room.laid(outcome.chamber.sway)
      checkpoint $laid & " " & $outcome.verdict
      check outcome.verdict.isHeld
      check laid.off < APART_MOST
      check abs(laid.size - 1.0) < SIZE_MOST
      check abs(laid.height) < HEIGHT_MOST


  test "picture that film lacks, or that camera told nothing of, costs itself alone":
    let (chamber, takes) = (outcomes[1].chamber, outcomes[1].survey.takes)
    # Count pictures through wide lens whose noted zoom is one that main lens would give.
    let wished = chamber.recording.shots.countIt(it.focal < 2'f32 and it.zoom >= 1'f32)
    check wished > 0
    check takes.len == chamber.pictures.len - LACKING - LOST.len - 1 - wished
    check takes.countIt(it.film == 0) == chamber.count(0) - LACKING
    check takes.allIt(it.picture - chamber.count(0) notin [UNTOLD, LOST[0], LOST[1]])
    check takes.allIt(it.is_main or chamber.recording.shots[it.picture].zoom < 1'f32)


  test "film that is black costs itself alone, and recording of such films gives no path":
    let
      chamber = outcomes[0].chamber
      half = surveyed(chamber, chamber.recording, blacks = {0'u8})
      none = surveyed(chamber, chamber.recording, blacks = {0'u8, 1'u8})
    checkpoint $half.verdict & " " & $half.room.laid(chamber.sway)
    check half.survey.takes.allIt(it.film == 1)
    check half.verdict.isHeld and half.room.laid(chamber.sway).off < APART_MOST
    check none.survey.takes.len == 0 and not none.verdict.isHeld


  test "films minutes apart are laid beside each other, though chip wandered, and phone lay still":
    for rests in [@[], @[LAID..Inf]]:
      var
        rng = initRand(SEEDS[0])
        sway = rng.swayed
      sway.rests = rests
      let chamber = rng.filmed(sway, films = FAR, wander = WANDER)
      var recording = chamber.recording
      for motions in recording.motions.mitems: motions.hush(HUSHED, 1.0)  # Nobody needs it there.
      let
        outcome = surveyed(chamber, recording)
        laid = outcome.room.laid(sway)
        path = outcome.survey.pathed(outcome.room)
      checkpoint $rests & ": " & $laid & " " & $outcome.verdict
      check outcome.verdict.isHeld
      check outcome.room.loose.allIt(not it)
      check laid.off < APART_MOST

      # Chip carries phone some seconds from each film, and nobody knows it in between.
      for i in 0..<path.len:
        let at = toSeconds(path.clock.toSession(path[i].at) - Instant(0))
        if at in FAR[0][0]..FAR[0][1] + NEAR or at in FAR[1][0] - NEAR..FAR[1][1]:
          check path[i].row[Stand.At].isSome
        if at in FAR[0][1] + BEYOND..FAR[1][0] - BEYOND: check path[i].row[Stand.At].isNone


  test "phone stands no further off than path says, also where chip alone carries it between films":
    for (films, rooms, seed) in [
      (FAR, [0, 0], SEEDS[0]), (WIDE, [0, 0], SEEDS[0]), (WIDE, [0, 1], SEED_LOOSE)
    ]:
      var rng = initRand(seed)
      let
        sway = rng.swayed
        chamber = rng.filmed(sway, films = films, rooms = rooms)
        outcome = surveyed(chamber, chamber.recording)
      var
        told = outcome.room  # Keep moments alone that film tells, since others stand anywhere.
        ats: seq[float]
        last = none(Vector)
        count = 0
      told.moments.setLen 0
      for i, moment in outcome.room.moments:
        if not outcome.room.loose[i]: told.moments.add moment
      let lay = told.lay(sway)
      for i in 0..int(EACH_SECOND * films[1][1]): ats.add float(i) / EACH_SECOND
      for i, walk in outcome.room.walked(outcome.survey.felt, ats):
        if walk.isNone or walk.get.unsure == Inf: continue
        inc count
        let
          (since, until) = (ats[i] - films[0][1], films[1][0] - ats[i])
          off = distance(walk.get.phone.place.on(lay), sway.at(ats[i]).at)
        checkpoint $films & " at " & $ats[i] & ": " & $off & " of " & $walk.get.unsure
        check off < UNSURES_MOST * walk.get.unsure
        if min(since, until) <= 0.0: continue
        check walk.get.unsure > 0.9 * drift(min(since, until))

        # Film of other room carries phone nowhere, so path goes on from first film alone.
        if rooms[1] == 0: continue
        if last.isSome: check distance(walk.get.phone.place, last.get) < STEP_MOST
        last = some(walk.get.phone.place)
      check count > WALKED_LEAST


  test "film of other room is joined to none, so nothing is said of its place":
    for films in [FAR, WIDE]:
      var rng = initRand(SEEDS[0])
      let
        chamber = rng.filmed(rng.swayed, films = films, rooms = [0, 1])
        outcome = surveyed(chamber, chamber.recording)
        path = outcome.survey.pathed(outcome.room)
      checkpoint $films & " " & $outcome.verdict
      check outcome.verdict.isHeld
      for moment, loose in outcome.room.loose:
        check loose == (outcome.room.moments[moment].at > films[1][0] - 0.1)
      for i in 0..<path.len:
        let at = toSeconds(path.clock.toSession(path[i].at) - Instant(0))
        # Nor does chip carry phone back from it into gap.
        if at > films[0][1] + REACH: check path[i].row[Stand.At].isNone
        if at in films[0][0]..films[0][1]: check path[i].row[Stand.At].isSome


  test "long film is begun near its path, though chip turns phone by some of its own":
    # Cast spots instead of drawing pictures, since those take minutes.
    for seed in SEEDS_LONG:
      var rng = initRand(seed)
      let
        chamber = rng.filmed(rng.swayed, films = LONG, is_drawn = false)
        survey = chamber.recording.initSurvey(SIZE)
      var looks: seq[Look]
      let
        room = survey.rough(rng.glimpsed(chamber, survey.takes, survey.chosen), looks)
        laid = room.laid(chamber.sway)
      checkpoint $seed & ": " & $laid
      check laid.off < APART_MOST
      check abs(laid.size - 1.0) < SIZE_MOST


  test "path that is bent comes straight, since marks are found again where it moved far":
    # Rough path of film of 20 min comes out bent so, and that film takes quarter of hour to solve.
    let bent = outcomes[0].room.bent(outcomes[0].looks)
    var looks = outcomes[0].looks
    let
      straight = outcomes[0].survey.returned(bent, looks).laid(outcomes[0].chamber.sway)
      begun = bent.laid(outcomes[0].chamber.sway)
    checkpoint &"`{begun}` bent, and `{straight}` after that"
    check begun.off > BENT_OFF.begun
    check straight.off < BENT_OFF.after


  test "path counts as moved far where third of it moved, and rest stood":
    # Film of 20 min was refused where middle value of all moments said that nothing moved.
    var room = outcomes[0].room
    for i in 2 * room.moments.len div 3 .. room.moments.high: room.moments[i].place.x += BENT
    check room.strayed(outcomes[0].room) > MOVED_MOST


  test "long film is solved at pictures further apart, and never past bound":
    # Expect some fewer than bound allows, since gap ends at first picture past it.
    for (seconds, moments) in [(30, 150), (90, 300), (240, 600)]:
      var recording = outcomes[0].chamber.recording
      let (shot, picture) = (recording.shots[0], recording.pictures[0])
      (recording.shots.setLen 0; recording.pictures.setLen 0)
      for i in 0 .. seconds * 20:
        let later = uint64(i) * 50_000
        recording.shots.add shot
        recording.shots[^1].at += later
        recording.pictures.add picture
        recording.pictures[^1].at += later
      let chosen = recording.initSurvey(SIZE).chosen
      checkpoint $seconds & " s: " & $chosen.len
      check chosen.len <= moments + 2  # Both ends of film are always among them.
      check chosen.len >= 8 * moments div 10


  test "claims pull each unknown just as cost of room falls":
    # Else solver takes steps that its own cost refuses, and creeps.
    var rng = initRand(SEEDS[0])
    let
      (felt, looks) = (outcomes[0].survey.felt, outcomes[0].looks)
      # Let phone rest from each third moment on, and let no chip carry it across middle.
      rests = toSeq(0..outcomes[0].room.moments.high).mapIt(it mod 3 == 0)
    var
      room = outcomes[0].room.moved(rng.stepped(outcomes[0].room, OFF))
      slopes: seq[Slopes]
    for i in room.moments.len div 2 .. room.moments.high: room.moments[i].at += 1.1 * CARRIED_MOST
    let carries = room.carries(felt, rests)
    for i, carry in carries:
      slopes.add felt.slopes(room.moments[i].at, room.moments[i+1].at, room.bias, carry)
    let equations = room.claims(looks, carries, slopes, STRAY)
    var asked, found: seq[float]
    for _ in 1..WAYS:
      let step = rng.stepped(room, NUDGE)
      var back = step
      for own in back.moments.mitems:
        for value in own.mitems: value = -value
      for value in back.shared.mitems: value = -value
      for mark in back.marks.mitems: mark = -mark
      let (ahead, behind) = (room.moved(step), room.moved(back))
      found.add ahead.cost(looks, ahead.carries(felt, rests), STRAY) -
        behind.cost(looks, behind.carries(felt, rests), STRAY)

      # Cost is sum of squares, so each claim pulls by half of how it falls.
      var pull = 0.0
      for i, own in step.moments:
        for k, value in own: pull += equations.push[EACH*i+k] * value
      for k, value in step.shared: pull += equations.push[EACH*step.moments.len+k] * value
      for i, mark in step.marks: pull += dot(equations.marks[i].push, mark)
      asked.add -4.0 * pull
    let most = max(asked.mapIt(abs(it)))
    for i in 0..asked.high:
      checkpoint $found[i] & " asked " & $asked[i]
      check abs(found[i] - asked[i]) < SLOPES_MOST * most


  test "step of room asks for few ways, since its claims say how film moves as one body":
    let
      (room, felt) = (outcomes[0].room, outcomes[0].survey.felt)
      carries = room.carries(felt)
      equations = room.claims(outcomes[0].looks, carries, room.slopes(felt, carries), STRAY)
    var guide: Guide
    check equations.solved(1e-6, guide).isSome
    checkpoint &"`{guide.ways}` ways"
    check guide.ways <= WAYS_ROOM


  test "film of phone that lies still holds, though few marks are in view":
    var
      rng = initRand(STILL.seed)
      sway = rng.swayed
    sway.rests = STILL.rests
    var chamber = rng.filmed(sway, films = STILL.films, pace = STILL.pace)
    for picture in chamber.pictures.mitems:
      for i, cell in picture.cells.mpairs:
        if float(i mod picture.width) > STILL.shown * float(picture.width): cell = BARE
    let
      outcome = surveyed(chamber, chamber.recording)
      laid = outcome.room.laid(sway)
    var counts = newSeq[int](outcome.room.moments.len)
    for look in outcome.looks: inc counts[look.moment]
    checkpoint $laid & " " & $outcome.verdict & " " & $counts
    check outcome.verdict.isHeld
    check laid.off < APART_MOST
    check counts.sorted[counts.len div 2] >= HELD_BY


  test "phone that lies still for hour is solved at few pictures, and what its chip adds is gone":
    for seed in [SEEDS[0], SEED_ADDING]:
      var
        rng = initRand(seed)
        sway = rng.swayed
      sway.rests = @[LAID..Inf]
      let
        chamber = rng.filmed(sway, films = HOUR, pace = 2, is_drawn = false, wander = WANDER)
        survey = chamber.recording.initSurvey(SIZE)
      checkpoint &"`{survey.chosen.len}` chosen, and `{survey.passed}` passed over"
      check survey.passed == 0
      check survey.felt.stirred(LAID + 2.0 .. HOUR[0][1] - 1.0) == 0.0  # It takes 1.5 s to lie.
      for at in [60.0, 0.5 * HOUR[0][1], HOUR[0][1] - 120.0]:
        var turn: Vector
        for k in 0..<10_000:  # One second alone reads noise of chip.
          turn = turn + survey.felt.read(Instrument.Turn, at + 0.001 * float(k)) * 1e-4
        checkpoint &"at `{at}` chip adds `{turn}`"
        check norm(turn) < ADDED_LEFT


  test "hand that moves is never still, and its film is cut where too many pictures are chosen":
    var rng = initRand(SEEDS[0])
    let
      chamber = rng.filmed(rng.swayed, films = HAND, pace = 2, is_drawn = false, wander = WANDER)
      survey = chamber.recording.initSurvey(SIZE)
      span = HAND[0][0] .. HAND[0][1]
    checkpoint &"`{survey.felt.stirred(span)}` s, `{survey.chosen.len}`, `{survey.passed}`"
    check abs(survey.felt.stirred(span) - (span.b - span.a)) < 1e-6
    check survey.chosen.len == MOMENTS_MOST
    check survey.chosen[^1] == survey.takes.high
    check survey.passed > 0 and
      survey.takes.len + survey.passed == chamber.recording.takes(SIZE).len


  test "long film keeps looks at marks that stay long, and short one keeps all":
    var rng = initRand(SEEDS[0])
    let survey = rng.filmed(rng.swayed, films = HAND, pace = 2, is_drawn = false).recording
      .initSurvey(SIZE)
    for moments in [LOOKS_FILM div MARKS_SHOWN, survey.chosen.len]:
      # Let each picture show some new marks, and each mark stay in some pictures.
      let chosen = survey.chosen[0..<moments]
      var glimpses: seq[Glimpse]
      for k, take in chosen:
        for i in 0..<MARKS_SHOWN:
          let lasts = MARK_LASTS[i mod 2]
          glimpses.add Glimpse(
            take: take, mark: (k + i mod lasts) div lasts * MARKS_SHOWN + i,
            spot: Spot(x: 100'f32, y: 100'f32))
      var
        counts = newSeq[int](moments)
        lasting = 0
      for look in glimpses.looks(survey.takes, chosen, survey.felt, float(SIZE[1])):
        inc counts[look.moment]
        lasting += look.mark mod 2
      let (mean, share) = (sum(counts) div moments, float(lasting) / float(sum(counts)))
      checkpoint &"`{moments}` moments keep `{min(counts)}` looks each, `{mean}` on mean, and " &
        &"`{share}` of them at marks that stay long"
      if moments * MARKS_SHOWN <= LOOKS_FILM: check min(counts) == MARKS_SHOWN
      else:
        check min(counts) >= LOOKS_EACH
        check mean < 3 * LOOKS_EACH
        check share > LASTING_LEAST


  test "hand that holds phone as still as it can is not still, though it turns by nought on mean":
    var
      rng = initRand(SEEDS[0])
      sway = rng.swayed
    for k in 0..5: (sway.sizes[k], sway.rates[k]) = (TREMOR.size, TREMOR.rate)
    let
      chamber = rng.filmed(sway, films = LONG, pace = 2, is_drawn = false)
      stirred = chamber.recording.initSurvey(SIZE).felt.stirred(LONG[0][0] .. LONG[0][1])
    checkpoint &"phone stirred for `{stirred}` s"
    check abs(stirred - (LONG[0][1] - LONG[0][0])) < 1e-6


  test "chip that falls silent does not say that phone lies still":
    var
      rng = initRand(SEEDS[0])
      sway = rng.swayed
    sway.rests = @[-Inf..Inf]
    var recording = rng.filmed(sway, is_drawn = false).recording
    for motions in recording.motions.mitems: motions.hush(1.0, 1.0)
    let felt = recording.initSurvey(SIZE).felt
    check felt.stirred(0.0..3.0) >= 1.0 and felt.stirred(0.0..3.0) <= 2.0


  test "light that goes out over phone that lies still does no harm":
    var
      rng = initRand(STILL.seed)
      sway = rng.swayed
    sway.rests = STILL.rests
    var chamber = rng.filmed(sway, films = STILL.films, pace = STILL.pace)
    for picture in chamber.pictures.toOpenArray(DARK.a * STILL.pace, DARK.b * STILL.pace).mitems:
      for cell in picture.cells.mitems: cell = BARE
    let
      outcome = surveyed(chamber, chamber.recording)
      lay = outcome.room.lay(sway)
      dark = STILL.films[0][0] + float(DARK.a) .. STILL.films[0][0] + float(DARK.b)
    check outcome.verdict.isHeld
    var count = 0
    for moment in outcome.room.moments:
      if moment.at notin dark: continue
      inc count
      let off = distance(moment.place.on(lay), sway.at(moment.at).at)
      checkpoint &"at `{moment.at}` phone is `{off}` off"
      check off < DARK_OFF_MOST
    check count > 2


  test "phone that slides evenly is followed, though its chip reads as if it lay still":
    for is_dark in [false, true]:
      var
        rng = initRand(SEEDS[0])
        sway = rng.swayed
      (sway.rests, sway.slide) = (SLIDING.rests, SLIDING.slide)
      var chamber = rng.filmed(sway, films = SLIDING.films, pace = SLIDING.pace)
      if is_dark:
        let (first, last) = (SLIDING.dark.a * SLIDING.pace, SLIDING.dark.b * SLIDING.pace)
        for picture in chamber.pictures.toOpenArray(first, last).mitems:
          for cell in picture.cells.mitems: cell = BARE
      let
        outcome = surveyed(chamber, chamber.recording)
        lay = outcome.room.lay(sway)
      check outcome.survey.felt.stirred(SLIDING.slide.at + 2.0 .. SLIDING.films[0][1]) == 0.0
      check outcome.verdict.isHeld
      for moment in outcome.room.moments:
        let off = distance(moment.place.on(lay), sway.at(moment.at).at)
        checkpoint &"at `{moment.at}` phone is `{off}` off, where dark is `{is_dark}`"
        check off < SLID_OFF_MOST[is_dark]


  test "film of two who dance holds, and height of phone is off by no more than room says":
    for rests in [@[], @[RESTS_ROUNDED..Inf], @[RESTS_DANCED..Inf]]:
      let
        outcome = filmedDance(rests)
        laid = outcome.room.laid(outcome.chamber.sway)
      checkpoint $rests & ": " & $laid & " " & $outcome.height & " " & $outcome.verdict
      check outcome.verdict.isHeld
      check laid.off < APART_MOST
      check outcome.height.isSome
      const count = 1000
      var truth = 0.0
      for k in 0..<count:
        let at = DANCED[0][0] + (float(k) + 0.5) / float(count) * (DANCED[0][1] - DANCED[0][0])
        truth += outcome.chamber.sway.at(at).at.z / float(count)
      let (far, unsure) = outcome.height.get
      check abs(far - truth) < UNSURES_MOST * unsure


  test "height counts time, though pictures stand closer while hand holds phone":
    let outcome = filmedDance(@[RESTS_DANCED..Inf])
    template moments: untyped = outcome.room.moments
      ## Alias moments of room.
    var
      raised = outcome.room
      last = 0  # Hold last moment in hand.
    while moments[last+1].at < RESTS_DANCED: inc last
    for i in 0..last: raised.moments[i].place.z += 1.0
    let
      share = (0.5 * (moments[last].at + moments[last+1].at) - moments[0].at) /
        (moments[^1].at - moments[0].at)
      far = outcome.room.height(outcome.looks, outcome.survey.takes, outcome.survey.felt).get.far
      far_raised = raised.height(outcome.looks, outcome.survey.takes, outcome.survey.felt).get.far
    checkpoint &"`{last + 1}` of `{moments.len}` are in hand, for `{share}` of time"
    check far_raised - far =~ share
    check float(last + 1) / float(moments.len) - share > 0.005  # Else count of them would do too.


  test "height counts time of films alone, since nothing shows phone between them":
    # Raise phone through second film, and read how much of mean that film is.
    let outcome = outcomes[0]
    var
      raised = outcome.room
      spans: array[2, Slice[float]] = [Inf .. -Inf, Inf .. -Inf]  # Hold first and last moment.
    for moment in raised.moments.mitems:
      let film = outcome.survey.takes[moment.take].film
      spans[film] = min(spans[film].a, moment.at) .. max(spans[film].b, moment.at)
      if film == 1: moment.place.z += 1.0
    let
      lasted = spans.mapIt(it.b - it.a)
      far = outcome.room.height(outcome.looks, outcome.survey.takes, outcome.survey.felt).get.far
      far_raised = raised.height(outcome.looks, outcome.survey.takes, outcome.survey.felt).get.far
    checkpoint &"height goes from `{far}` to `{far_raised}`, and films last `{lasted}`"
    check far_raised - far =~ lasted[1] / (lasted[0] + lasted[1])


  test "floor is taken away where nothing tells well how high phone stood":
    let outcome = filmedDance(@[RESTS_DANCED..Inf])
    var room = outcome.room
    check room.grounded(outcome.looks, outcome.survey.takes, outcome.survey.felt).isSome
    check room.floor.isSome and room.on_floor.len > 0

    # Show nothing of time in hand, since that alone tells how large room is.
    let
      looks = outcome.looks.filterIt(room.moments[it.moment].at > RESTS_DANCED + LAYING)
      height = room.height(looks, outcome.survey.takes, outcome.survey.felt)
    checkpoint $height
    check height.isSome
    check room.grounded(looks, outcome.survey.takes, outcome.survey.felt).isNone
    check room.floor.isNone and room.on_floor.len == 0


  test "phone that never moves keeps its place, and its room says no height":
    let outcome = filmedDance(@[-Inf..Inf])
    checkpoint $outcome.height & " " & $outcome.verdict
    check outcome.verdict.isHeld
    check outcome.room.laid(outcome.chamber.sway).off < STILL_MOST
    check outcome.height.isNone and outcome.room.floor.isNone


  test "no film stands loose, and bend of main lens comes out as it was drawn":
    for outcome in outcomes:
      check outcome.room.loose.count(true) == 0
      for k in 0..1:
        checkpoint $outcome.room.glasses[0].bends
        check abs(outcome.room.glasses[0].bends[k] - BENDS[0][k]) < 0.012


  test "path goes on between films, and is told to be less sure there":
    let
      outcome = outcomes[0]
      path = outcome.survey.pathed(outcome.room)
      middle = 0.5 * (FILMS[0][1] + FILMS[1][0])
    var trusts: array[2, float]  #  Hold trust in midst of first film, and midway between both.
    for i in 0..<path.len:
      let
        row = path[i].row
        at = toSeconds(path.clock.toSession(path[i].at) - Instant(0))
      check row[Stand.At].isSome and row[Stand.Ahead].isSome
      for k, moment in [1.7, middle]:
        if abs(at - moment) < 0.02: trusts[k] = float(row[Stand.At].get.trust)
    checkpoint $trusts
    check trusts[1] > 0.0 and trusts[1] < 0.5 * trusts[0]


  test "session holds path beside what it was made from":
    let
      outcome = outcomes[0]
      path = outcome.survey.pathed(outcome.room)
      opened = outcome.chamber.recording.toSession(some(path)).toOpenArrayByte(
        0, outcome.chamber.recording.toSession(some(path)).high).readSession
    check opened.fault == Fault.None
    check opened.session[opened.session.len-1].name == "path of camera"
    check opened.session.hiddenWith({0'u8}).len == opened.session.len


  test "lens whose length lies between two others is laid on film once":
    var recording = outcomes[0].chamber.recording
    for i, shot in recording.shots.mpairs: shot.focal = [4.50'f32, 4.58'f32, 4.54'f32][i mod 3]
    for take in recording.takes(SIZE):
      let shot = recording.shots[take.picture]
      if take.is_main and shot.zoom == 1'f32 and shot.lens[0] > 2000'f32:
        # Chip of main lens is 4,000 points wide.
        check abs(take.focal - float(shot.lens[0]) * float(SIZE[0]) / 4000.0) < 0.1


  test "picture whose lens is told in no number is left out":
    var recording = outcomes[0].chamber.recording
    recording.shots[7].lens[0] = NaN
    recording.shots[9].zoom = Inf
    let takes = recording.takes(SIZE)
    check takes.len > 0 and takes.allIt(it.picture notin [7, 9])
