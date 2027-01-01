discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:danger --boundChecks:on"
"""
## Hold program to refuse recording whose chip lies, with nobody to look at picture.
##
##   Each recording here is one that holds (`test_rooms.nim`), but for one lie.
##   Law of long film solves it both ways, since its first guess takes way of its own.
##   Built for speed, but with check of each index, which program itself drops.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, unittest]

import ./solves
from ../capture/motions import WEIGHT


const  #  Set what is drawn, and how each chip lies.
  SEED = 11
  LATE = 80_000'u64  ## Let chip that lies tell its readings so many microseconds late.
  HEAVY = 1.08  ## Let chip that lies weigh so much more.
  LONG = [(0.6, 19.6)]  ## Draw film so long that more than 75 moments are solved.
  PACE_LONG = 15  ## Take so many pictures each second then, so that law takes less long.


func heavier(recording: Recording): Recording =
  ## Let each pull that chip read be larger, as if it weighed too much.
  result = recording
  for motions in result.motions.mitems:
    if motions.gauge != Gauge.Pull: continue
    for value in motions.values.mitems: value *= HEAVY


suite "Internal: Lies":
  var rng = initRand(SEED)
  let chamber = rng.filmed(rng.swayed, is_telling = true)


  test "chip whose readings come late is found out, with nobody to look":
    var lying = chamber.recording
    for motions in lying.motions.mitems: motions.at += LATE
    let outcome = surveyed(chamber, lying)
    checkpoint $outcome.verdict & " " & $outcome.room.laid(outcome.chamber.sway)
    check not outcome.verdict.isHeld


  test "chip that weighs too much is found out, since it would make room too large":
    let outcome = surveyed(chamber, chamber.recording.heavier)
    checkpoint $outcome.verdict
    check not outcome.verdict.isHeld(Measure.Weight)


  test "long film holds, and chip that weighs too much is found out there too":
    var rng = initRand(SEED)
    let
      chamber = rng.filmed(rng.swayed, is_telling = true, films = LONG, pace = PACE_LONG)
      outcome = surveyed(chamber, chamber.recording)
    checkpoint $outcome.verdict & " " & $outcome.room.laid(chamber.sway)
    check outcome.room.moments.len > 75
    check outcome.verdict.isHeld and outcome.room.laid(chamber.sway).off < APART_MOST

    # Solve lying one up to its first guess alone, since that is where weight comes out.
    var
      survey = chamber.recording.heavier.initSurvey(SIZE)
      looks: seq[Look]
    for i, picture in chamber.pictures:
      survey.add(0, float(chamber.recording.pictures[i].along) / 1e6, picture)
    survey.finish
    let room = survey.rough(survey.glimpses, looks)
    checkpoint $room.weight
    check abs(room.weight / WEIGHT - 1.0) > BOUNDS[Measure.Weight]


  test "chip that falls silent for half second is found out":
    #  Drop readings of pull in midst of first film, and let next one come so much later.
    var recording = chamber.recording
    for motions in recording.motions.mitems:
      if motions.gauge != Gauge.Pull: continue
      let (first, count) = (400, 200)
      for _ in 1..count: motions.values.delete 3 * first .. 3 * first + 2
      for _ in 1..count: motions.steps.delete first
      motions.steps[first] += uint32(count * 2_500)
    let outcome = surveyed(chamber, recording)
    checkpoint $outcome.verdict
    check not outcome.verdict.isHeld(Measure.Silent)
