## List social dances that were read off video, one table of readings for each.
##
##   Each is thirty seconds of real dance, by its own two dancers, seen by camera that is held.
##     Second one keeps engine from being fitted to first.
##   Each is named for one figure that it holds and other does not.

{.experimental: "strictFuncs".}

import ./[reading, score]
import ./socials/[duck, stroll]


type Social* {.pure.} = enum  ## Define which dance is played.
  Duck, Stroll

const READINGS*: array[Social, Reading] = [READING_DUCK, READING_STROLL]
  ## Hold what was read of each dance.


func initScore*(social: Social, rate = 60.0): Score = READINGS[social].toScore(rate)
  ## Write one dance as score, from nought.
