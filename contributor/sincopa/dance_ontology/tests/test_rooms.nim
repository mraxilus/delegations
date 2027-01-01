discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on -d:danger $options $file"
"""
## Hold path of phone that program finds to path along which film was drawn.
##
##   Program is told what real phone writes, and nothing of path, of room, or of how lens bends.
##     Its films part, its lens changes, its zoom grows and light doubles (`chambers.nim`).
##   Path whose chip lies is refused, with nobody to look at picture.
##   One room is drawn for each seed, and followed once, so each law reads what stands already.
##     First one is told of its lenses. Other one lacks end of first film, and camera told nothing
##         of one picture in second.
##   Not covered: real phone. Record gives figures of first real recording.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, random, sequtils, unittest]

import ./chambers
import ../capture/surveys
from ../src/dance_ontology/measure import Radians


const  #  Set what is drawn, and how near path has to come.
  SEEDS = [11, 12]
  APART_MOST = 0.02  ## Let place be off by so many metres at median.
  SIZE_MOST = 0.03  ## Let size of path be off by such share.
  HEIGHT_MOST = 0.04  ## Let height over floor be off by so many metres at median.
  LATE = 80_000'u64  ## Let chip that lies tell its readings so many microseconds late.
  LACKING = 6  ## Let first film of second room end so many pictures early.
  UNTOLD = 20  ## Let camera tell nothing of this picture of its second film.


type Outcome = object  #  Define what survey made of one drawn recording.
  chamber: Chamber
  survey: Survey
  room: Room
  looks: seq[Look]
  verdict: Verdict


func count(chamber: Chamber, film: int): int =
  ## Count pictures of film that were drawn.
  chamber.recording.pictures.countIt(it.film == film)


proc surveyed(chamber: Chamber; recording: Recording; lacking = 0; is_black = false): Outcome =
  ## Give each picture to survey of recording, and solve it.
  ##   First film may lack so many pictures at its end, and each picture may be black.
  result.chamber = chamber
  result.survey = recording.initSurvey(SIZE)
  var black = chamber.pictures[0]
  for cell in black.cells.mitems: cell = 0
  for i, picture in chamber.pictures:
    let film = chamber.recording.pictures[i].film
    if film == 0 and i >= chamber.count(0) - lacking: continue
    result.survey.add(film, if is_black: black else: picture)
  result.survey.finish
  let solved = result.survey.solved
  (result.room, result.looks, result.verdict) = (solved.room, solved.looks, solved.verdict)


func laid(room: Room, sway: Sway): tuple[off, size, height: float] =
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



suite "Internal: Rooms":
  #  Draw each room, and solve it once; first one tells everything, and other one lacks some.
  var outcomes: seq[Outcome]
  for i, seed in SEEDS:
    var rng = initRand(seed)
    let chamber = rng.filmed(rng.swayed, is_telling = i == 0)
    var recording = chamber.recording
    if i == 1: recording.shots.delete chamber.count(0) + UNTOLD
    outcomes.add surveyed(chamber, recording, lacking = if i == 1: LACKING else: 0)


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
    check takes.len == chamber.pictures.len - LACKING - 1 - wished
    check takes.countIt(it.film == 0) == chamber.count(0) - LACKING
    check takes.allIt(it.picture != chamber.count(0) + UNTOLD)
    check takes.allIt(it.is_main or chamber.recording.shots[it.picture].zoom < 1'f32)


  test "black film gives no path, and says so":
    let outcome = surveyed(outcomes[1].chamber, outcomes[1].chamber.recording, is_black = true)
    check outcome.room.moments.len > 0
    check not outcome.verdict.isHeld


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


  test "chip whose readings come late is found out, with nobody to look":
    var lying = outcomes[0].chamber.recording
    for motions in lying.motions.mitems: motions.at += LATE
    let outcome = surveyed(outcomes[0].chamber, lying)
    checkpoint $outcome.verdict & " " & $outcome.room.laid(outcome.chamber.sway)
    check not outcome.verdict.isHeld


  test "chip that weighs too much is found out, since it would make room too large":
    var lying = outcomes[0].chamber.recording
    for motions in lying.motions.mitems:
      if motions.gauge != Gauge.Pull: continue
      for value in motions.values.mitems: value *= 1.08
    let outcome = surveyed(outcomes[0].chamber, lying)
    checkpoint $outcome.verdict
    check not outcome.verdict.isHeld(Measure.Weight)
