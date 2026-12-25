## Give each reading of `Shares` number, so that chances and sounds of speech stand in one run.
##   Reading 0 is silence, since loss of alignment takes that one as silence (`tensors.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../../src/tsicrepu


const  #  Fix places of readings.
  COUNT_SOUNDS = Sound.high.ord + 1  ## Count sounds, each of which is plain or glide.
  PLACE_FOREIGN = 1  ## Fix place of foreign consonant, after which foreign vowel stands.
  PLACE_PLAIN = 3  ## Fix place of first plain sound.
  PLACE_GLIDE = PLACE_PLAIN + COUNT_SOUNDS  ## Fix place of first glide.
  READINGS* = PLACE_GLIDE + COUNT_SOUNDS  ## Count readings.


func reading*(phone: Phone): int =
  ## Give number of what symbol says.
  case phone.role
  of Role.Silent: 0
  of Role.Foreign: PLACE_FOREIGN + phone.is_vowel.ord
  of Role.Plain: PLACE_PLAIN + phone.sound.ord
  of Role.Glide: PLACE_GLIDE + phone.sound.ord


func flat*(shares: Shares): array[READINGS, float32] =
  ## Give chance of each reading at its number.
  result[0] = shares.silent
  for is_vowel in [false, true]: result[PLACE_FOREIGN+is_vowel.ord] = shares.foreign[is_vowel]
  for sound in Sound:
    result[PLACE_PLAIN+sound.ord] = shares.plain[sound]
    result[PLACE_GLIDE+sound.ord] = shares.glide[sound]


func letter*(reading: int): string =
  ## Give letter of sound that reading names; empty for reading that lojban has no letter for.
  if reading >= PLACE_GLIDE: $Sound(reading - PLACE_GLIDE)
  elif reading >= PLACE_PLAIN: $Sound(reading - PLACE_PLAIN)
  else: ""
