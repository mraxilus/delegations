## Read text of lojban as sounds speaker makes, so suites know what writer should give back.
##   Reader is written apart from writer, by rule of 3.5 on pairs of vowels.
##   It lives in suites, since library hears sounds and never speaks them (Article IX.11).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, strutils]

import ../../src/tsicrepu


func toSound(letters: string): Option[Sound] =
  ## Read letters as one sound, where one is spelled so.
  for sound in Sound:
    if $sound == letters: return some(sound)


func toHeards*(text: string): seq[Heard] =
  ## Read text as its sounds, where vowels pair from left into diphthongs (3.5).
  ##   Comma and space end syllable, and make no sound.
  ##   Capital on any letter of nucleus stresses it.
  var at = 0
  while at < text.len:
    if text[at] in {',', ' '}:
      inc at
      continue

    # Take pair where it spells diphthong, else one letter.
    let pair = text[at ..< min(at + 2, text.len)]
    var letters = $text[at]
    if pair.len == 2 and pair.toLowerAscii.toSound.isSome: letters = pair
    let sound = letters.toLowerAscii.toSound
    doAssert sound.isSome, "Text should hold letters of lojban alone; got `" & letters & "`."
    result.add Heard(sound: sound.get, is_stressed: letters != letters.toLowerAscii)
    at += letters.len
