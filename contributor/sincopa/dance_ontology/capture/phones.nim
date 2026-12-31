## Say which way camera of phone looked at each picture of its film, off what phone felt.
##
##   |---------|----------------------------------------------------------------------------|
##   | Code    | Meaning                                                                    |
##   |---------|----------------------------------------------------------------------------|
##   | Look    | which way camera looks, and which way right and up of its picture run      |
##   | moments | moment of each picture of film, at middle of what its rows saw             |
##   | looks   | look at each of those moments, or none where phone felt nothing            |
##   |---------|----------------------------------------------------------------------------|
##
##   Phone that films holds chip that feels turn and pull, as band does.
##     So `attitudes` follows it as it follows band, and hand that holds it may move.
##     Up of room is then known at each picture, and nobody has to find it off dancers.
##   Heading of room stays open: all looks of one stretch share one that nobody told.
##     Cost: it drifts on, by some 9 degrees each minute at worst (`attitudes`).
##   Place of camera is not told either: pull that is added up twice drifts off within seconds.
##   Axes of chip are those of Android: right and up along screen, and out of it.
##     Camera at back looks into screen, and app turns its picture by quarters to stand upright.
##     Cost: chip and camera stand by some tenths of degree off those axes, which nothing here
##       takes off. Expected, and unmeasured.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[attitudes, transcripts]
import ../simulation/vector

export transcripts


type Look* = object  ## Define which way camera looks, in room whose heading nobody told.
  right*, up*, ahead*: Vector  ## Hold its axes, as `cameras.Camera` has them.


func moments*(recording: Recording; film: int): seq[Instant] =
  ## List moment of each picture of film: middle of what its middle row saw.
  ##   Picture that camera told nothing of has its first moment in place of that.
  ##   Shots and pictures come in order, and shot that film dropped is passed over.
  let start = recording.start
  var next = 0
  for picture in recording.pictures:
    if picture.film != film: continue
    while next < recording.shots.len and recording.shots[next].at < picture.at: inc next
    var span = 0'u64
    if next < recording.shots.len and recording.shots[next].at == picture.at:
      span = (recording.shots[next].exposure + recording.shots[next].skew) div 2
    result.add picture.at.toInstant(start) + Span(int64(span))


func looks*(recording: Recording; film: int): seq[Option[Look]] =
  ## Say which way camera looked at each picture of film.
  ##   None where phone felt nothing then, and looks of one stretch share one heading.
  let
    motion = recording.motion
    stretches = motion.stretches
    held = degToRad(float(recording.films[film].held))
    own = Look(
      right: (cos(held), sin(held), 0.0),
      up: (-sin(held), cos(held), 0.0),
      ahead: (0.0, 0.0, -1.0))
  for moment in recording.moments(film):
    let at = motion.clock.toDevice(moment)
    var look = none(Look)
    for stretch in stretches:
      let attitude = stretch.stood(motion, at)
      if attitude.isSome:
        look = some(Look(
          right: attitude.get.way(own.right),
          up: attitude.get.way(own.up),
          ahead: attitude.get.way(own.ahead)))
    result.add look
