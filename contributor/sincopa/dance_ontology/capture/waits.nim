## Say how far band is behind, off how long radio held each of its packets.
##
##   Band and page count time by crystals of their own, and nobody knows how those stand.
##     So wait of packet is told past least that any packet of that band took.
##   Crystals part, by 100 millionths at worst, which is 1.4 s in night of four hours.
##     So least that was once seen grows by itself (`GROWTH`), until next packet takes it down.
##     Cost: band that was away for ten minutes shows 120 ms less than it is behind.
##     Rejected: least of whole recording. Band then stood behind for good, once crystals had
##       parted by half second, and recording that was stopped waited for it for ever.
##   Band that sends heap does so faster than time goes, so each packet waited less than last one.
##     So least has to stand still for second before anything is called live.
##   Hot path: each packet, 14 times each second for each band; constant, and allocates nothing.

{.experimental: "strictFuncs".}


type Wait* = object  ## Define how long radio held packets of one band, in milliseconds.
  least: float  ## Hold least that arrival is ahead of clock of band.
  over: float  ## Hold how much more than that last packet took.
  last: float  ## Hold moment at which it came.
  fell: float  ## Hold moment at which least last fell, as it does while band sends heap.
  mark: tuple[at, least: float]  ## Hold least as it stood at most second ago.


const
  GROWTH = 2e-4  ## Let least grow by such share of time: twice what crystals part.
  FALL = 20.0  ## Take least as fallen by so much within second: live band finds new one by less.
  STILL = 1000.0  ## Ask least to stand still for so long.
  BEHIND_MOST* = 500.0  ## Take band as behind past this: radio waits less while it holds.


func initWait*(now, tick: float): Wait =
  ## Start from packet that came now, whose newest reading band took at this tick.
  let ahead = now - tick
  Wait(least: ahead, last: now, fell: now, mark: (at: now, least: ahead))


func add*(wait: var Wait; now, tick: float) =
  ## Take packet that came now, whose newest reading band took at this tick.
  let ahead = now - tick
  wait.least = min(wait.least + (now - wait.last) * GROWTH, ahead)
  wait.over = ahead - wait.least
  wait.last = now

  # Hold least against what it was, so that heap shows however small its steps are.
  let is_fallen = wait.mark.least - wait.least > FALL
  if is_fallen: wait.fell = now
  if is_fallen or now - wait.mark.at > STILL: wait.mark = (at: now, least: wait.least)


func behind*(wait: Wait, now: float): float = wait.over + now - wait.last
  ## Measure age of newest reading of band, past least that radio takes.


func isLive*(wait: Wait, now: float): bool =
  ## Say whether band tells what happens now, and no more what it kept.
  wait.behind(now) <= BEHIND_MOST and now - wait.fell > STILL
