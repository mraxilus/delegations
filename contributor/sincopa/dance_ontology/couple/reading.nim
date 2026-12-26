## Turn what was read off video of two dancers into score for couple to dance.
##
##   `Reading` is table of numbers for each thing read, so one engine plays any video.
##   Time is that of video, in seconds, so any line of reading can be held against its frame.
##   Facings and axis are in degrees about upright, anticlockwise from above.
##     Nought looks at camera, and 90 to right of picture; whole turns are kept.
##     Facing is that of hips, and `bends` say how far chest turns on them.
##     `necks` say how neck carries head, which nods into duck and looks where dancer goes.
##   Places of hands are from their own shoulder, out, ahead and up, for `HUMAN` size.
##     Place where two of them meet is in frame of couple: aside, from lead to follow, and up.
##     `hands` say which way hand points off its wrist, and bind only where it holds nothing.
##     `legs` say which way each thigh, shin and foot points, as hips see it.
##       They come whole off body that net fits to each frame, so no leg is joined from parts.
##   Bodies and arms are fitted to joints that pose reader found on each frame.
##     Fit holds lengths of limbs, joined hands, and room that two trunks take.
##     Facings and contacts were read by eye as well, by readers who never saw score.
##     `PROVENANCE.md`, `Reading a dance off video`, says how, and `tests/test_couple.nim` holds it.
##   What picture hides is inferred: hand that goes behind back and comes out of it was behind it.
##     Cost: depth of hand is known only as far as its limbs and its contacts give it.

{.experimental: "strictFuncs".}

import std/math

import ../simulation/vector
import ./[figure, score]


type
  Mark* = tuple[time, value: float]  ## Define one reading, at time of video.

  Bend* = tuple[time: float, by: tuple[ahead, aside, down, waist: int]]
    ## Define how far dancer bends at one time: degrees ahead and to right, cm down, degrees round.

  Bow* = tuple[time: float, by: tuple[ahead, aside, turn: int]]
    ## Define how neck carries head at one time: degrees ahead, to right, and turned left on chest.

  Reach* = tuple[aside, ahead, up: int]  ## Define place, in millimetres.

  Way* = tuple[time: float, elbow, wrist: Reach]  ## Define where arm is at one time.

  Pointing* = tuple[time: float, way: Reach]
    ## Define way hand or link of leg points from joint it starts at, in thousandths of its length.

  Reading* = object  ## Define all that was read off one stretch of video.
    time_from*, time_to*: float  ## Hold first and last time of stretch.
    statures*: array[Dancer, float]
    facings*: array[Dancer, seq[Mark]]
    axes*: seq[Mark]  ## List way from lead to follow.
    aparts*: seq[Mark]
    bends*: array[Dancer, seq[Bend]]
    necks*: array[Dancer, seq[Bow]]
    ways*: array[Arm, seq[Way]]
    hands*: array[Arm, seq[Pointing]]
    legs*: array[Dancer, array[Side, array[Bone, seq[Pointing]]]]
    helds*: seq[tuple[link, hand: Side, time_from, time_to: float]]
      ## List holds: hand of lead, hand of follow, from and to.
    mets*: seq[tuple[link: Side, stops: seq[Pointing]]]
      ## List where joined hands meet, in millimetres in frame of couple, by hand of lead.
    resteds*: seq[tuple[arm: Arm, stops: seq[Touch]]]
      ## List hands laid on partner, or on own body, sliding from place to place.
    leaneds*: seq[tuple[arm: Arm, part: Lower, time_from, time_to: float]]
      ## List forearms and heels of hands that lie on trunk of partner, from and to.


const FIRM_READ = 4.0  ## Hold each arm to where it was read this firmly, as `FIRM_CARRY` is.


func round*(bearing, height: float): Place = initPlace(degToRad(bearing), height)
  ## Name place round trunk: degrees from straight ahead, anticlockwise, and height.


func onShoulder*(side: Side; aside, ahead, up: int): Place =
  ## Name place on shoulder, by side of it that is touched, as `onArm` tells it.
  initPlace(side, (0.01 * float(aside), 0.01 * float(ahead), 0.01 * float(up)))


func onArm*(side: Side; along: float; aside, ahead, up: int): Place =
  ## Name place on arm: 0 at shoulder, 1 at elbow and 2 at wrist, and side of it that is touched.
  ##   Side is told in hundredths, as chest of that dancer sees it: out, ahead and up.
  initPlace((side, along), (0.01 * float(aside), 0.01 * float(ahead), 0.01 * float(up)))


func at(marks: seq[Mark], time: float): float =
  ## Read value at any time, on curve through its marks that never passes any of them.
  ##   Slope at mark is harmonic mean of slopes either side, and nought where value turns back.
  ##   Slope at end is that of its one side.
  var k = 0
  while k < marks.high - 1 and marks[k+1].time <= time: inc k
  let
    (before, after) = (marks[k], marks[k+1])
    span = after.time - before.time
    s = clamp((time - before.time) / span, 0.0, 1.0)
    (s2, s3) = (s * s, s * s * s)

  func rise(i: int): float =
    ## Read slope of straight line from one mark to next.
    (marks[i+1].value - marks[i].value) / (marks[i+1].time - marks[i].time)

  func slope(i: int): float =
    ## Read slope of curve at one mark.
    if i == 0: return rise(0)
    if i == marks.high: return rise(i - 1)
    let (last, next) = (rise(i - 1), rise(i))
    if last * next <= 0.0: 0.0 else: 2.0 * last * next / (last + next)

  (2.0 * s3 - 3.0 * s2 + 1.0) * before.value + (s3 - 2.0 * s2 + s) * slope(k) * span +
      (3.0 * s2 - 2.0 * s3) * after.value + (s3 - s2) * slope(k + 1) * span


func toVector(reach: Reach): Vector =
  ## Read place off shoulder in metres.
  (0.001 * float(reach.aside), 0.001 * float(reach.ahead), 0.001 * float(reach.up))


func bend(station: var Station; who: Dancer; bends: seq[Bend]; time: float) =
  ## Bend one dancer as read at any time, part way between two readings.
  var k = 0
  while k < bends.high - 1 and bends[k+1].time <= time: inc k
  let
    (a, z) = (bends[k], bends[k+1])
    share = clamp((time - a.time) / (z.time - a.time), 0.0, 1.0)
  template between(first, last: int): float =
    ## Go part way from one value to other.
    float(first) * (1.0 - share) + float(last) * share
  station.stoops[who] = Stoop(
    ahead: degToRad(between(a.by.ahead, z.by.ahead)),
    aside: degToRad(between(a.by.aside, z.by.aside)),
    down: 0.01 * between(a.by.down, z.by.down),
  )
  station.waists[who] = degToRad(between(a.by.waist, z.by.waist))


func bow(station: var Station; who: Dancer; bows: seq[Bow]; time: float) =
  ## Bend neck of one dancer as read at any time, part way between two readings.
  var k = 0
  while k < bows.high - 1 and bows[k+1].time <= time: inc k
  let
    (a, z) = (bows[k], bows[k+1])
    share = clamp((time - a.time) / (z.time - a.time), 0.0, 1.0)
  template between(first, last: int): float =
    ## Go part way from one value to other, in radians.
    degToRad(float(first) * (1.0 - share) + float(last) * share)
  station.stoops[who].nod = between(a.by.ahead, z.by.ahead)
  station.stoops[who].tilt = between(a.by.aside, z.by.aside)
  station.stoops[who].look = between(a.by.turn, z.by.turn)


func toScore*(reading: Reading, rate = 60.0): Score =
  ## Write whole stretch as score, from nought.
  result = Score(rate: rate, stature: reading.statures)
  for i in 0..int(round((reading.time_to - reading.time_from) * rate)):
    let
      time = reading.time_from + float(i) / rate
      axis = reading.axes.at(time)
    var station = Station(axis: degToRad(axis - 90.0), apart: reading.aparts.at(time))
    for who in Dancer:
      station.turned[who] =
        degToRad(reading.facings[who].at(time) - axis + 180.0 * float(ord(who)))
      station.bend(who, reading.bends[who], time)
      station.bow(who, reading.necks[who], time)
    result.stations.add station
  for held in reading.helds:
    result.helds.add Held(
      link: held.link,
      hand: held.hand,
      time_from: held.time_from - reading.time_from,
      time_to: held.time_to - reading.time_from,
    )
  for (link, stops) in reading.mets:
    var met = Met(link: link)
    for (time, place) in stops: met.stops.add (time - reading.time_from, place.toVector)
    result.mets.add met
  for (arm, stops) in reading.resteds:
    var rested = Rested(arm: arm)
    for (time, place) in stops: rested.stops.add (time - reading.time_from, place)
    result.resteds.add rested
  for leaned in reading.leaneds:
    result.leaneds.add Leaned(
      arm: leaned.arm,
      part: leaned.part,
      time_from: leaned.time_from - reading.time_from,
      time_to: leaned.time_to - reading.time_from,
    )
  for arm in Arm:
    var kept = Kept(arm: arm, firm: FIRM_READ)
    for way in reading.ways[arm]:
      kept.stops.add (way.time - reading.time_from, (way.elbow.toVector, way.wrist.toVector))
    result.kepts.add kept
    var pointed = Pointed(arm: arm)
    for (time, way) in reading.hands[arm]:
      pointed.stops.add (time - reading.time_from, way.toVector)
    result.pointeds.add pointed
  for who in Dancer:
    for side in Side:
      for bone in Bone:
        var striding = Striding(who: who, side: side, bone: bone)
        for (time, way) in reading.legs[who][side][bone]:
          striding.stops.add (time - reading.time_from, way.toVector)
        result.stridings.add striding
