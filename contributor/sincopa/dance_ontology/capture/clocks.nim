## Set clock of each device against clock of session.
##
##   Each device counts time by crystal of its own, which runs little fast or slow, and evenly so.
##     So two numbers tie it to session: where it stood, and how fast it runs.
##   Marks give both: moment that device and session both saw, as clap at start and clap at end.
##     Two marks fix line, and more of them share out what each mark missed.
##     Cost: one clap alone leaves rate unknown, so `initClock` gives none.
##   Rate is kept as its excess over one, since it is millionths.
##     Whole rate would lose digits of moment in 64-bit float after some hours.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./streams


type  #  Define what device and session both saw, and line through it.
  Mark* = object  ## Define moment that device and session both saw.
    device*, session*: Instant

  Clock* = object  ## Define clock of one device, as session sees it.
    origin: Mark  ## Hold middle of marks, about which line turns.
    excess: float  ## Hold how much faster session runs than device, as share of time.


func initClock*(marks: openArray[Mark]): Option[Clock] =
  ## Lay line through marks that misses them least, in squares.
  ##   None where marks leave rate open: fewer than two, or all at one moment of device.
  if marks.len < 2: return none(Clock)
  var clock = Clock(origin: marks[0])

  # Find middle of marks, off first one, so that sums stay small.
  var middle_device, middle_session = 0.0
  for mark in marks:
    middle_device += (mark.device - marks[0].device).toSeconds / float(marks.len)
    middle_session += (mark.session - marks[0].session).toSeconds / float(marks.len)
  clock.origin.device = marks[0].device + middle_device.toSpan
  clock.origin.session = marks[0].session + middle_session.toSpan

  # Fit what session gains on device, against device.
  var together, alone = 0.0
  for mark in marks:
    let
      device = (mark.device - marks[0].device).toSeconds - middle_device
      session = (mark.session - marks[0].session).toSeconds - middle_session
    together += device * (session - device)
    alone += device * device
  if alone == 0.0: return none(Clock)
  clock.excess = together / alone
  some(clock)


func drift*(clock: Clock): float = clock.excess
  ## Get how much faster session runs than device, as share of time: 5e-5 is 50 millionths.


func toSession*(clock: Clock, at: Instant): Instant =
  ## Read moment of device on clock of session.
  let span = at - clock.origin.device
  clock.origin.session + span + (span.toSeconds * clock.excess).toSpan
