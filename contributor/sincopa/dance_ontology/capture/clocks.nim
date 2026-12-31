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
##     One clap gives start alone, and rate is then taken as that of session.
##       Cost: device drifts as its crystal has it, 24 ms in song of four minutes.
##     Claps close together pin no rate, since frame of film is large beside time between them.
##       So rate that no crystal has is taken as miss of marks, and start stands alone.
##       Marks that miss by more than `MISS_MOST` then contradict each other, and give no clock.
##   Radio gives such moments too, each of them late by its own wait (`quickest`).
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


const  #  Count time, and bound what marks can say of it.
  NANOS_SECOND = 1_000_000_000  ## Count nanoseconds in second.
  REACH_MOST* = 1'i64 shl 61
    ## Take moments within so many nanoseconds of nought, 73 years to either side.
    ##   Time between two of them, and moment that far on, then fit in 64 bits.
  EXCESS_MOST = 1e-3  ## Let crystal run no further off than this: phones stay within 1e-4.
  MISS_MOST = 0.05  ## Let mark miss start that they share by so many seconds: 1.5 frames of film.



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

func isWithin*[M: Instant | Tick](at: M): bool = int64(at) in -REACH_MOST..REACH_MOST
  ## Say whether moment is one that clocks can count with.

func `-`*[M: Instant | Tick](a, b: M): Span = Span(int64(a) - int64(b))
  ## Read time from second moment to first, both on one clock.

func `+`*[M: Instant | Tick](at: M, span: Span): M = M(int64(at) + int64(span))
  ## Go on from moment by span.

func toSpan*(seconds: float): Span = Span(int64(round(seconds * float(NANOS_SECOND))))
  ## Get span of so many seconds, to nearest nanosecond.

func toSeconds*(span: Span): float = float(int64(span)) / float(NANOS_SECOND)
  ## Get seconds of span.



#[ Clock ]#

func initClock*(marks: openArray[Mark]; excess_most = EXCESS_MOST): Option[Clock] =
  ## Lay line through marks that misses them least, in squares.
  ##   None where there is no mark, and where marks contradict each other.
  ##   With `excess_most`, caller lets rate stand further off, as song that is played faster has it.
  if marks.len == 0: return none(Clock)
  var clock = Clock(origin: marks[0])

  # Find middle of marks, off first one, so that sums stay small.
  var middle_device, middle_session = 0.0
  for mark in marks:
    middle_device += (mark.device - marks[0].device).toSeconds / float(marks.len)
    middle_session += (mark.session - marks[0].session).toSeconds / float(marks.len)
  clock.origin.device = marks[0].device + middle_device.toSpan
  clock.origin.session = marks[0].session + middle_session.toSpan

  # Fit what session gains on device, against device, and find what start alone would miss.
  var together, alone, worst = 0.0
  for mark in marks:
    let
      device = (mark.device - marks[0].device).toSeconds - middle_device
      session = (mark.session - marks[0].session).toSeconds - middle_session
    together += device * (session - device)
    alone += device * device
    worst = max(worst, abs(session - device))
  if abs(together) <= excess_most * alone and alone > 0.0:
    clock.excess = together / alone
    return some(clock)
  if worst <= MISS_MOST: some(clock) else: none(Clock)


func quickest*(arrivals: openArray[Mark]; excess_most = EXCESS_MOST): seq[Mark] =
  ## Find two arrivals that waited least on their way, which pin clock of device that sends.
  ##   Way by radio only ever adds time, so no arrival comes before line that clock follows.
  ##     Such lines are edges of hull below arrivals, and longest one pins rate best.
  ##   Edge that no crystal can follow is none of clock, but of packets that waited in heap.
  ##     Device that was away sends them all at once, so their waits fall as fast as time goes.
  ##     Where no edge is left, arrival that waited least stands alone, and pins start alone.
  ##   Arrivals come in order of ticks. One alone is its own answer.
  ##   Cost: least wait of all stays in clock, since nothing here tells it from late clock.
  ##     Sound that both heard tells it (`Mark`).
  ##   Rejected: edge that stands over middle of ticks, which lies in heap where that is long.
  if arrivals.len < 2: return @arrivals
  let first = arrivals[0]
  func along(mark: Mark): float = (mark.device - first.device).toSeconds
  func wait(mark: Mark): float = (mark.session - first.session).toSeconds - mark.along

  # Lay hull below arrivals, dropping each one that stands over line between its neighbours.
  var hull: seq[Mark]
  for mark in arrivals:
    while hull.len >= 2:
      let
        (a, b) = (hull[^2], hull[^1])
        turn = (b.along - a.along) * (mark.wait - a.wait) -
          (mark.along - a.along) * (b.wait - a.wait)
      if turn > 0.0: break
      discard hull.pop
    if hull.len == 1 and hull[0].along == mark.along:
      if mark.wait < hull[0].wait: hull[0] = mark
      continue
    hull.add mark

  # Take longest edge that crystal can follow, or arrival that waited least.
  var long = 0.0
  for i in 1..<hull.len:
    let (a, b) = (hull[i-1], hull[i])
    if abs(b.wait - a.wait) > excess_most * (b.along - a.along): continue
    if b.along - a.along > long: (long, result) = (b.along - a.along, @[a, b])
  if result.len > 0: return
  var quick = hull[0]
  for mark in hull:
    if mark.wait < quick.wait: quick = mark
  result = @[quick]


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
