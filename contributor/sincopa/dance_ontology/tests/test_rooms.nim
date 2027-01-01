discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
"""
## Hold path of phone that program finds to path along which film was drawn.
##
##   Program is told what real phone writes, and nothing of path, of room, or of how lens bends.
##     Its films part, its lens changes, its zoom grows and light doubles (`chambers.nim`).
##   Recording that lies is refused, with nobody to look at picture (`test_lies.nim`).
##   One room is drawn for each seed, and followed once, so each law reads what stands already.
##     First one is told of its lenses. Other one lacks end of first film and two pictures of
##         second, and camera told nothing of one more.
##   Built for speed, but with check of each index, which program itself drops
##       (`test_rooms.nim.cfg`).
##   Not covered: real phone. Record gives figures of first real recording.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, unittest]

import ./solves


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
  LAID = 5.0  ## Lay phone down at this second, so that second film shows all from one place.
  NEAR = 3.0  ## Ask for path so many seconds from film.
  BEYOND = 9.0  ## Ask for none from so many seconds on.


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
    for rests in [0.0, LAID]:
      var
        rng = initRand(SEEDS[0])
        sway = rng.swayed
      sway.rests = rests
      let
        chamber = rng.filmed(sway, films = FAR, wander = WANDER)
        outcome = surveyed(chamber, chamber.recording)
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


  test "film of other room is joined to none, so nothing is said of its place":
    var rng = initRand(SEEDS[0])
    let
      chamber = rng.filmed(rng.swayed, films = FAR, rooms = [0, 1])
      outcome = surveyed(chamber, chamber.recording)
      path = outcome.survey.pathed(outcome.room)
    checkpoint $outcome.verdict
    check outcome.verdict.isHeld
    for moment, loose in outcome.room.loose:
      check loose == (outcome.room.moments[moment].at > FAR[1][0] - 0.1)
    for i in 0..<path.len:
      let at = toSeconds(path.clock.toSession(path[i].at) - Instant(0))
      if at > FAR[1][0]: check path[i].row[Stand.At].isNone
      if at in FAR[0][0]..FAR[0][1]: check path[i].row[Stand.At].isSome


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
