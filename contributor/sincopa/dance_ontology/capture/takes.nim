## Put bands and films of one dance on one clock, and say what each band tells of its limb.
##
##   |---------|----------------------------------------------------------------------------|
##   | Code    | Meaning                                                                    |
##   |---------|----------------------------------------------------------------------------|
##   | Take    | all bands of recording and all films of same dance, on one clock           |
##   | taken   | take, off recording and off what each film heard                           |
##   | Telling | which way limb ran at moment, and how far way of its band bent             |
##   | told    | tellings of one band, off ways of its limb that film gave                  |
##   |---------|----------------------------------------------------------------------------|
##
##   Recorder sets clock of each band by packets that radio held least (`transcripts`).
##     Each still stands late by that least wait, and by another one for each band.
##   Sound that films heard too tells how much longer one band waited than others (`sounds`).
##     Film whose place is clearest says it for all bands, and each is moved by that.
##     Cost: wait of band that waited least stays, for bands and films alike. So they agree.
##   Film sees limb and gets its way wrong at times, and band knows how limb turned.
##     So film tells how band lies on limb and which way it faces (`attitudes.fitted`).
##     Fit runs over minute, and anew for each ten seconds of it, since heading of band drifts on.
##       Over whole dance it came out worse, and over 20 s as well (`PROVENANCE.md`).

{.experimental: "strictFuncs".}

import std/[math, options, sequtils]

import ./[attitudes, transcripts]
import ./motions except Limb
import ../simulation/vector

export transcripts


type
  Take* = object  ## Define dance as all its bands and films took it.
    wearings*: seq[Wearing]
    films*: seq[Option[Clock]]  ## Hold clock of each film; none where it heard nothing alike.

  Telling* = object  ## Define what band tells of its limb at one moment.
    way*: Vector  ## Hold which way limb runs, one long.
    bend*: Option[Vector]  ## Hold it as `poses.feel` takes it; none beside end of what band read.


const
  FIT = 60.0  ## Fit band to film over so many seconds.
  FIT_ANEW = 10.0  ## Fit it anew for each so many seconds.
  BEAT = 0.1  ## Bend way over steps of so many seconds, as moments of window stand apart.



#[ One Clock ]#

func taken*(recording: Recording, films: openArray[Hearing]): Take =
  ## Read recording, and put it on one clock with films of same dance.
  result.wearings = recording.wearings
  let sounds = result.wearings.mapIt(it.sound)
  var clearest = none(Matching)
  for film in films:
    let found = film.matched(sounds)
    result.films.add if found.isSome: found.get.marks.initClock else: none(Clock)
    if found.isNone: continue
    if clearest.isNone or clearest.get.lead < found.get.lead: clearest = found
  if clearest.isNone: return

  # Move each band to one that waited least.
  for i, late in clearest.get.lates:
    if late.isNone: continue
    let marks = result.wearings[i].marks.mapIt(
      Mark(device: it.device, session: it.session + Span(-int64(late.get))))
    result.wearings[i].tie marks



#[ Band and Film ]#

func told*(
  wearing: Wearing; moments: openArray[Instant]; ways: openArray[Option[Vector]]
): seq[Option[Telling]] =
  ## Say what band tells of its limb at each moment, off ways of that limb that film gave there.
  ##   Moments come in order, on clock of session. Way is none where film did not see limb.
  ##   None where band read nothing, and where film leaves heading of band open.
  doAssert moments.len == ways.len, "Each moment must have way, or none."
  result = newSeq[Option[Telling]](moments.len)
  for stretch in wearing.motion.stretches:
    # Find how band stood at each moment that stretch holds.
    var
      places: seq[int]
      ticks: seq[Tick]
      attitudes: seq[Attitude]
    for i, moment in moments:
      let
        tick = wearing.motion.clock.toDevice(moment)
        attitude = stretch.stood(wearing.motion, tick)
      if attitude.isNone: continue
      places.add i
      ticks.add tick
      attitudes.add attitude.get

    # Fit it to ways about each ten seconds, and read limb off that fit.
    let seen = places.mapIt(ways[it])
    var (first, low, high) = (0, 0, 0)
    while first < places.len:
      let
        start = moments[places[first]]
        about = 0.5 * (FIT - FIT_ANEW)
      template after(i: int): float = (moments[places[i]] - start).toSeconds
        ## Read seconds from start of these ten to moment that stretch holds.
      while after(low) < -about: inc low
      while high < places.len and after(high) < FIT_ANEW + about: inc high
      let mount = attitudes[low..<high].fitted(seen[low..<high])
      while first < places.len and after(first) < FIT_ANEW:
        if mount.isSome:
          let bend = stretch.bend(wearing.motion, ticks[first], BEAT.toSpan)
          result[places[first]] = some(Telling(
            bend: (if bend.isSome: some(bend.get.headed(mount.get.heading)) else: none(Vector)),
            way: attitudes[first].limb(mount.get)))
        inc first
