## Write heard sounds as text, sound by sound, with pause, syllable break and stress.
##   Authority is `The Complete Lojban Language` (CLL), 3.3, 3.5 and 3.9.
##   Text follows sounds alone: no word, no space, and no correction of what was heard.
##     So wrong sound stays wrong in text, parser marks it there, and arborist mends its tree.
##     Cost: text reads poorly to person, since words run together between pauses.
##   Text only grows: each call gives letters that follow letters given before.
##     So live reader of parser takes each piece as it comes.
##     Cost: sound that may still change waits with whatever hears, until it settles.
##   Stress is capital on nucleus alone, never on whole syllable.
##     Stress is on vowel sound itself (3.9), and 3.1 asks for no more than vowel.
##     Which syllable takes consonant is convention (3.9), so capital there would claim edge that
##         nobody heard.
##   Each stress takes its capital, though 3.1 keeps capital for irregular stress of names.
##     Stress is regular only by its word, and this text knows no words.
##     Parser splits run between two pauses by its capitals: `miklAma` is two words, `miklama` one.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, strutils]

import ./sounds


type  #  Define what writer takes, and what it keeps between two sounds.
  Heard* = object  ## Define one sound as heard.
    sound*: Sound = Sound.Pause
      ## Name sound; left out it is silence, since sequence of type that asks for field cannot join.
    is_stressed*: bool = false  ## Tell whether speaker stressed it; only nucleus shows stress.

  Writer* = object  ## Define writer of one text, open until `finish` closes it.
    sound_prev: Option[Sound] = none(Sound)  ## Keep last sound written; none before first.


func write*(writer: var Writer, heard: Heard): string =
  ## Write one sound, as letters that follow text given before.
  ##   Pause right after pause gives nothing, since period has no length (3.3).
  ##   Two nuclei that touch take comma, or pair could read as one diphthong (3.5).
  let
    is_after_pause = writer.sound_prev == some(Sound.Pause)
    is_after_nucleus = writer.sound_prev.isSome and writer.sound_prev.get in NUCLEI
  writer.sound_prev = some(heard.sound)
  if heard.sound == Sound.Pause: return if is_after_pause: "" else: $Sound.Pause
  if heard.sound notin NUCLEI: return $heard.sound

  # Mark syllable break, then stress, which nucleus alone carries.
  if is_after_nucleus: result = ","
  result.add(if heard.is_stressed: ($heard.sound).toUpperAscii else: $heard.sound)


func finish*(writer: var Writer): string =
  ## Write end of speech, i.e. period, since silence after last sound is pause (3.3).
  ##   Text with no sound stays empty, and writer is then as new.
  if writer.sound_prev.isSome: result = writer.write(Heard(sound: Sound.Pause))
  writer = Writer()


func toText*(heards: openArray[Heard]): string =
  ## Convert whole speech to text, i.e. each `write`, then `finish`.
  var writer = Writer()
  for heard in heards: result.add writer.write(heard)
  result.add writer.finish
