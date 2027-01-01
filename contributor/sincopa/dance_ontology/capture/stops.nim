## Say when recording that was stopped has all that its bands held, so it can be saved.
##
##   |--------|--------------------------------------------------------------------|
##   | Code   | Meaning                                                            |
##   |--------|--------------------------------------------------------------------|
##   | Stop   | how far one band is with what it held as recording was stopped     |
##   | isHeld | whether band still holds part of recording                         |
##   |--------|--------------------------------------------------------------------|
##
##   Band that is away holds what it read in last half minute, so recorder waits for it.
##     Half minute later it holds nothing of recording any more, and nobody waits for it.
##     Person can save without it at any time.
##   Band that is back sends all that, and radio loses some of it, so gaps are asked for again.
##     Only gaps up to packet that was newest as band had caught up count: later ones open anew
##         for as long as radio loses packets, and hold nothing of recording.
##     Band may have forgotten some of them, so recorder waits for those few seconds at most.
##       They count from when band is back, and never from when recording was stopped.
##   Page and app both ask here.

{.experimental: "strictFuncs".}

import ./tallies


type Stop* = object  ## Define how far band is with what it held as recording was stopped.
  is_begun, is_caught, is_done: bool
  began: float  ## Hold when recording was stopped.
  through: uint32  ## Hold number of newest packet as band had caught up.
  since: float  ## Hold since when band is there and only gaps are open.


const
  MS_GAPS* = 5_000.0  ## Wait so long for gaps of band that is there.
  MS_AWAY* = 45_000.0
    ## Wait so long for band that is away: it holds 30 seconds, and sends them within ten more.


func isHeld*(stop: var Stop; tally: Tally; is_live, is_asked: bool; now: float): bool =
  ## Say whether band still holds part of recording that was stopped.
  ##   It is live where it tells what happens now, and is asked where its program closes gaps.
  if stop.is_done: return false
  if not stop.is_begun: (stop.is_begun, stop.began) = (true, now)
  if is_live and not stop.is_caught:
    (stop.is_caught, stop.through, stop.since) = (true, tally.latest, now)
  if stop.is_caught:
    let gaps = tally.gaps(0)
    stop.is_done = not is_asked or gaps.mask == 0 or gaps.first > stop.through or
      (is_live and now - stop.since >= MS_GAPS)
  elif now - stop.began >= MS_AWAY: stop.is_done = true
  if not is_live: stop.since = now
  not stop.is_done
