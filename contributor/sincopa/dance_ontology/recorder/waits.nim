## Say how far band is behind, off how long radio held each of its packets.
##
##   Band and page count time by crystals of their own, and nobody knows how those stand.
##     So wait of packet is told past least that any packet of that band took.
##   Band that sends heap does so faster than time goes, so each packet waited less than last one.
##     So least has to stand still for second before anything is called live.
##   Hot path: each packet, 14 times each second for each band; constant, and allocates nothing.

{.experimental: "strictFuncs".}


type Wait* = object  ## Define how long radio held packets of one band, in milliseconds.
  least: float  ## Hold least that arrival is ahead of clock of band.
  over: float  ## Hold how much more than that last packet took.
  last: float  ## Hold moment at which it came.
  fell: float  ## Hold moment at which least last fell, as it does while band sends heap.


const
  FALL = 20.0  ## Take least as fallen by so much: live band finds new least by less.
  STILL = 1000.0  ## Ask least to stand still for so long.
  BEHIND_MOST* = 500.0  ## Take band as behind past this: radio waits less while it holds.


func initWait*(now, tick: float): Wait = Wait(least: now - tick, last: now, fell: now)
  ## Start from packet that came now, whose newest reading band took at this tick.


func add*(wait: var Wait; now, tick: float) =
  ## Take packet that came now, whose newest reading band took at this tick.
  let ahead = now - tick
  if wait.least - ahead > FALL: wait.fell = now
  wait.least = min(wait.least, ahead)
  wait.over = ahead - wait.least
  wait.last = now


func behind*(wait: Wait, now: float): float = wait.over + now - wait.last
  ## Measure age of newest reading of band, past least that radio takes.


func isLive*(wait: Wait, now: float): bool =
  ## Say whether band tells what happens now, and no more what it kept.
  wait.behind(now) <= BEHIND_MOST and now - wait.fell > STILL
