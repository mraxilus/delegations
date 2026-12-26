## Set clock of each device to clock of session, by moments that both saw.
##
##   Each device counts time by crystal of its own, which runs little fast or slow.
##     Off by 100 millionths, it drifts 24 ms in song of four minutes, past frame of film.
##   Tick is moment on clock of device, and instant is moment on clock of session.
##     They are two types, so compiler refuses one where other is asked.
##     Cost: each reader turns instant into tick once, before it looks anything up.
##   Mark is moment that both saw: clap in film and in sensor, or song heard by two microphones.
##     Song is such device too, with its own time, so place in song is clock like any other.
##   Two marks give start and rate, and more of them share out what each mark missed.
##     Cost: one clap alone leaves rate unknown, so `initClock` gives none.
##   Rate is kept as its excess over one, since it is millionths.
##     Whole rate would lose digits of moment in 64-bit float after some hours.

{.experimental: "strictFuncs".}

import std/[math, options]


type  #  Define moments on two clocks, time between them, and line that takes one to other.
  Instant* = distinct int64  ## Define moment on clock of session, in nanoseconds.
  Tick* = distinct int64  ## Define moment on clock of one device, in what it takes for nanoseconds.
  Span* = distinct int64  ## Define time from one moment to other, in nanoseconds.

  Mark* = object  ## Define moment that device and session both saw.
    device*: Tick
    session*: Instant

  Clock* = object  ## Define clock of one device, as session sees it; default one is session's own.
    origin: Mark  ## Hold middle of marks, about which line turns.
    excess: float  ## Hold how much faster session runs than device, as share of time.


const NANOS_SECOND = 1_000_000_000  ## Count nanoseconds in second.



#[ Moments ]#

func `==`*(a, b: Instant): bool {.borrow.}
func `<`*(a, b: Instant): bool {.borrow.}
func `<=`*(a, b: Instant): bool {.borrow.}
func `$`*(at: Instant): string {.borrow.}
func `==`*(a, b: Tick): bool {.borrow.}
func `<`*(a, b: Tick): bool {.borrow.}
func `<=`*(a, b: Tick): bool {.borrow.}
func `$`*(at: Tick): string {.borrow.}
func `==`*(a, b: Span): bool {.borrow.}
func `<`*(a, b: Span): bool {.borrow.}
func `<=`*(a, b: Span): bool {.borrow.}

func `-`*[M: Instant | Tick](a, b: M): Span = Span(int64(a) - int64(b))
  ## Read time from second moment to first, both on one clock.

func `+`*[M: Instant | Tick](at: M, span: Span): M = M(int64(at) + int64(span))
  ## Go on from moment by span.

func toSpan*(seconds: float): Span = Span(int64(round(seconds * float(NANOS_SECOND))))
  ## Get span of so many seconds, to nearest nanosecond.

func toSeconds*(span: Span): float = float(int64(span)) / float(NANOS_SECOND)
  ## Get seconds of span.



#[ Clock ]#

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


func toSession*(clock: Clock, at: Tick): Instant =
  ## Read moment of device on clock of session.
  let span = at - clock.origin.device
  clock.origin.session + span + (span.toSeconds * clock.excess).toSpan


func toDevice*(clock: Clock, at: Instant): Tick =
  ## Read moment of session on clock of device, as reader does before it looks sample up.
  let
    span = at - clock.origin.session
    lost = span.toSeconds * clock.excess / (1.0 + clock.excess)
  clock.origin.device + span + (-lost).toSpan
