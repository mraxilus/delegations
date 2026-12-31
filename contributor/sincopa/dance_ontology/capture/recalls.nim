## Say which packets that never came to ask band for again.
##
##   |--------|-------------------------------------------------------------------|
##   | Code   | Meaning                                                           |
##   |--------|-------------------------------------------------------------------|
##   | Recall | when last look was, and how far it went                           |
##   | recall | gaps to write to band now, or none                                |
##   |--------|-------------------------------------------------------------------|
##
##   Band holds half minute of packets, sent or not, and closes gaps that it is told (`gathering`).
##     Band never learns what its radio lost, so only recorder can find gaps.
##   Each look goes on where last one stopped, over 64 numbers, and begins anew past newest packet.
##     So packets that band has forgotten hold up no later ones, and nothing counts tries.
##     Cost: those are asked for until tally drops them, some 36 seconds after they were sent.
##     Rejected: oldest gaps first, until they come or were asked few times. Recorder then ran after
##       what band forgot, and lost 55 packets more in minute after long walk.
##   Caller looks here as packet comes, so nothing is written while link is silent.
##   Hot path: each packet, and constant but twice each second, where it walks what tally keeps.

{.experimental: "strictFuncs".}

import std/options

import ./[bands, tallies]


type Recall* = object  ## Define when last look was, and how far it went.
  start: uint32  ## Hold number from which next look goes on.
  at: float  ## Hold moment of last look, in milliseconds on clock of caller.


const MS_AGAIN = 500.0  ## Look so often: band sends some 15 to 25 packets meanwhile.


func recall*(recall: var Recall; tally: Tally; now: float): Option[Gaps] =
  ## Get gaps that band can close, as packet came now, or none.
  if now - recall.at < MS_AGAIN: return
  recall.at = now
  for start in [recall.start, 0]:
    let gaps = tally.gaps(start)
    if gaps.mask == 0: continue
    recall.start = gaps.first + 64
    return some(gaps)
