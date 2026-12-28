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
##     Film whose place is clearest says it first, and each band that it knows is moved by that.
##     Each other film is brought to bands that were moved, and moves those that it alone knows.
##       Film that ran while some band slept knows fewer of them, and its clock is that of others.
##     Cost: wait of band that waited least stays, for bands and films alike. So they agree.
##     Cost: films that no band links stand apart by as much as their least waits differ.
##     Band that no film could tell stands as recorder left it, and take says so (`is_tied`).
##   Film sees limb and gets its way wrong at times, and band knows how limb turned.
##     So film tells how band lies on limb and which way it faces (`attitudes.fitted`).
##     Fit runs over minute, and anew for each ten seconds of it, since heading of band drifts on.
##       Over whole dance it came out worse, and over 20 s as well (`PROVENANCE.md`).
##     Film that saw limb for moment alone, or whose ways are noise, tells nothing of band.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils]

import ./[attitudes, transcripts]
import ../simulation/vector

export transcripts


type
  Take* = object  ## Define dance as all its bands and films took it.
    wearings*: seq[Wearing]
    is_tied*: seq[bool]  ## Say of each wearing whether sound told how long it waited.
    films*: seq[Option[Clock]]  ## Hold clock of each film; none where it heard nothing alike.

  Telling* = object  ## Define what band tells of its limb at one moment.
    way*: Vector  ## Hold which way limb runs, one long.
    bend*: Option[Vector]  ## Hold it as `poses.feel` takes it; none beside end of what band read.


const
  FIT = 60.0  ## Fit band to film over so many seconds.
  FIT_ANEW = 10.0  ## Fit it anew for each so many seconds.
  BEAT = 0.1  ## Bend way over steps of so many seconds, as moments of window stand apart.
  NEAR_LEAST = cos(degToRad(30.0))  ## Count way of film as agreeing within so much of fit.
  SEEN_LEAST = 3.0
    ## Ask that ways which agree with fit cover at least so many seconds.
    ##   Off sight of one second, fit came out worse than film itself in three cases of ten.
  AGREE_LEAST = 0.25
    ## Ask that at least such share of ways agrees with fit.
    ##   Ways of noise alone reach 0.23, and real ones of arm that camera hides fall to 0.36.



#[ One Clock ]#

func movedBack(marks: openArray[Mark], by: Span): seq[Mark] =
  ## Move marks of clock that stands late by so much.
  marks.mapIt(Mark(device: it.device, session: it.session + Span(-int64(by))))


func next(found: openArray[Option[Matching]], moves: openArray[Option[Span]]): int =
  ## Choose film that is clearest of those that know band which was moved, or of all.
  ##   Place past last film says that none is left.
  result = found.len
  var is_best_linked = false
  for i, matching in found:
    if matching.isNone: continue
    var is_linked = false
    for band, late in matching.get.lates:
      if late.isSome and moves[band].isSome: is_linked = true
    if result == found.len or (is_linked and not is_best_linked) or
        (is_linked == is_best_linked and found[result].get.lead < matching.get.lead):
      (result, is_best_linked) = (i, is_linked)


func taken*(recording: Recording, films: openArray[Hearing]): Take =
  ## Read recording, and put it on one clock with films of same dance.
  result.wearings = recording.wearings
  result.films = newSeq[Option[Clock]](films.len)
  let sounds = result.wearings.mapIt(it.sound)
  var
    found = films.mapIt(it.matched(sounds))
    moves = newSeq[Option[Span]](sounds.len)  # Hold how much earlier each band goes.
  while true:
    let film = found.next(moves)
    if film == found.len: break
    let matching = found[film].get
    found[film] = none(Matching)

    # Bring film to bands that were moved, then bands that it alone knows to film.
    var
      sum = 0'i64
      shared = 0
    for band, late in matching.lates:
      if late.isNone or moves[band].isNone: continue
      sum += int64(moves[band].get) - int64(late.get)
      inc shared
    let by = Span(sum div max(shared, 1))
    result.films[film] = matching.marks.movedBack(by).initClock
    for band, late in matching.lates:
      if late.isSome and moves[band].isNone:
        moves[band] = some(Span(int64(late.get) + int64(by)))
  for band, move in moves:
    result.is_tied.add move.isSome
    if move.isSome:
      result.wearings[band].tie result.wearings[band].marks.movedBack(move.get)



#[ Band and Film ]#

func laid(
  attitudes: openArray[Attitude]; ways: openArray[Option[Vector]]; moments: openArray[Instant]
): Option[Mount] =
  ## Fit band to ways of its limb, or give none where they are too few or do not agree.
  result = attitudes.fitted(ways)
  if result.isNone: return
  var
    near, whole = 0
    seconds = 0.0
  for i, way in ways:
    if way.isNone: continue
    inc whole
    if dot(attitudes[i].limb(result.get), way.get) < NEAR_LEAST: continue
    inc near
    if i > 0: seconds += min((moments[i] - moments[i-1]).toSeconds, BEAT)
  if seconds < SEEN_LEAST or float(near) < AGREE_LEAST * float(whole):
    return none(Mount)


func told*(
  wearing: Wearing; moments: openArray[Instant]; ways: openArray[Option[Vector]]
): seq[Option[Telling]] =
  ## Say what band tells of its limb at each moment, off ways of that limb that film gave there.
  ##   Moments come in order, on clock of session. Way is none where film did not see limb.
  ##   None where band read nothing, and where film tells too little of how band lies on limb.
  ##   Linear in readings and in moments.
  doAssert moments.len == ways.len, "Each moment must have way, or none."
  for i in 1..<moments.len: doAssert moments[i-1] <= moments[i], "Moments must come in order."
  result = newSeq[Option[Telling]](moments.len)
  var next = 0
  for stretch in wearing.motion.stretches:
    # Find how band stood at each moment that stretch holds.
    let last = wearing.motion[stretch.first+stretch.attitudes.len-1].at
    var
      places: seq[int]
      ticks: seq[Tick]
      attitudes: seq[Attitude]
    while next < moments.len:
      let tick = wearing.motion.clock.toDevice(moments[next])
      if last < tick: break
      let attitude = stretch.stood(wearing.motion, tick)
      if attitude.isSome:
        places.add next
        ticks.add tick
        attitudes.add attitude.get
      inc next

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
      let
        times = places[low..<high].mapIt(moments[it])
        mount = attitudes[low..<high].laid(seen[low..<high], times)
      while first < places.len and after(first) < FIT_ANEW:
        if mount.isSome:
          let bend = stretch.bend(wearing.motion, ticks[first], BEAT.toSpan)
          result[places[first]] = some(Telling(
            bend: (if bend.isSome: some(bend.get.headed(mount.get.heading)) else: none(Vector)),
            way: attitudes[first].limb(mount.get)))
        inc first
