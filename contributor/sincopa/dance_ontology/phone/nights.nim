## Record one night: what bands, microphone, motion, camera and place of phone told, as it came.
##
##   |--------|--------------------------------------------------------------------------|
##   | Code   | Meaning                                                                  |
##   |--------|--------------------------------------------------------------------------|
##   | File   | file that recording writes, and bytes that wait for disk                  |
##   | Night  | recording that runs                                                      |
##   | arrive | keep packet of band; other verbs beside it keep what else came            |
##   | hear   | keep sound of microphone, in new file each ten minutes                    |
##   | close  | end each file, once nothing more comes                                   |
##   |--------|--------------------------------------------------------------------------|
##
##   Moments come in nanoseconds on clock of phone, which counts while it sleeps and never jumps.
##     Its sensors, its camera and its microphone tell time on that clock too.
##     Recording counts from 1970 instead, by one reading of both clocks as it starts.
##   Nothing here touches disk: `File` gathers bytes, and whoever holds disk takes them.
##     Slow disk then never holds up radio.
##   Everything goes to disk as it comes, so app that dies loses last second alone.
##   Sound starts new file with no sample lost between two, so broken file costs ten minutes.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ../capture/[flacs, recordings]


type
  File* = object  ## Define file that recording writes.
    name*, kind*: string  ## Hold name, and kind as MIME writes it.
    bytes*: seq[byte]  ## Hold what waits for disk.
    is_closed*: bool  ## Say that nothing more comes.

  Night* = object  ## Define recording that runs.
    name*: string
    files*: seq[File]  ## Hold recording itself first, and then each file of sound.
    level*: int  ## Hold loudness of last piece of sound, in decibels under full scale.
    films*: int  ## Count films, however many files each took.
    samples*, silent*: uint64  ## Count samples of sound, and those that were nought alone.
    origin: uint64  ## Hold microseconds from 1970 to moment nought of phone.
    bands, clips, parts, tracks: int
    flac: Option[Flac]
    left: int  ## Count samples that file of sound still takes.
    base: uint64  ## Count samples that came before microphone was opened last.
    motions: array[Gauge, Motions]  ## Hold readings that wait for their piece to be full.
    moments: array[Gauge, uint64]  ## Hold moment of last reading of each.


const
  RATE_SOUND* = 48_000  ## Take so many samples of sound each second.
  SAMPLES_FILE = 10 * 60 * RATE_SOUND  ## Give file of sound so many samples.
  READINGS_PIECE = 200  ## Gather so many readings of motion: second at most.
  MICROS_PIECE = 1_000_000'u64  ## Start new piece after pause of so many microseconds.
  KIND_RECORDING = "application/octet-stream"
  KIND_SOUND = "audio/flac"
  KIND_FILM* = "video/mp4"
  LEVEL_LEAST = -150  ## Give silence so many decibels, since it has none.


func initNight*(name: string; at, millis: uint64): Night =
  ## Start recording at this moment of phone, which is so many milliseconds after start of 1970.
  Night(
    name: name, origin: millis * 1000 - at div 1000, level: LEVEL_LEAST,
    files: @[File(
      name: name & ".bands", kind: KIND_RECORDING,
      bytes: @(LINE_FORMAT.toOpenArrayByte(0, LINE_FORMAT.high)))])


func micros(night: Night, at: uint64): uint64 = night.origin + at div 1000
  ## Turn moment of phone into moment of recording.


func put[T: object](night: var Night, thing: T) =
  ## Put thing on end of recording itself.
  let piece = thing.toPiece
  night.files[0].bytes.add piece.toOpenArrayByte(0, piece.high)


func say*(night: var Night; at: uint64; name, value: string) =
  ## Keep fact in words.
  night.put Fact(at: night.micros(at), name: name, value: value)


func add*(night: var Night; name: string; limb: Limb): int =
  ## Tell of band whose packets follow, and give place that it has among bands.
  ##   Band that moves to other limb is told of once more.
  night.put Band(name: name, limb: limb)
  result = night.bands
  inc night.bands


func arrive*(night: var Night; band: int; at: uint64; packet: openArray[byte]) =
  ## Keep packet of band as it came.
  night.put Arrival(band: band, at: night.micros(at), packet: @packet)


func feel*(night: var Night; gauge: Gauge; at: uint64; values: openArray[float32]) =
  ## Keep reading of instrument of phone, some of them to piece.
  ##   Hot path: some 425 times each second; writes piece after each 200.
  let (width, micros) = (gauge.width, night.micros(at))
  if width == 0 or values.len < width: return
  template held: untyped = night.motions[gauge]
    ## Alias readings that wait.
  let is_next = held.values.len > 0 and micros > night.moments[gauge] and
    micros - night.moments[gauge] < MICROS_PIECE and held.steps.len + 1 < READINGS_PIECE
  if is_next: held.steps.add uint32(micros - night.moments[gauge])
  else:
    if held.values.len > 0: night.put held
    held = Motions(gauge: gauge, at: micros)
  held.values.add values.toOpenArray(0, width - 1)
  night.moments[gauge] = micros



#[ Sound ]#

func listen*(night: var Night) = night.base = night.samples
  ## Take that microphone was opened, whose own count of samples starts at nought.


func hush*(night: var Night) =
  ## End file of sound; next sound goes to new one.
  if night.flac.isNone: return
  night.files[^1].bytes.add night.flac.get.close
  night.files[^1].is_closed = true
  night.flac = none(Flac)


func hear*(night: var Night, samples: openArray[int16]) =
  ## Keep sound, and measure how loud it is.
  ##   Hot path: ten times each second; linear in samples.
  if samples.len == 0: return
  if night.flac.isNone:
    inc night.tracks
    let name = &"{night.name} sound {night.tracks:02}.flac"
    night.flac = some(initFlac(RATE_SOUND))
    night.left = SAMPLES_FILE
    night.put Track(file: name, first: night.samples, rate: RATE_SOUND)
    night.files.add File(name: name, kind: KIND_SOUND, bytes: night.flac.get.opening)
  night.files[^1].bytes.add night.flac.get.add(samples)
  var sum = 0.0
  for sample in samples: sum += float(sample) * float(sample)
  night.samples += uint64(samples.len)
  night.left -= samples.len
  if sum == 0.0:
    night.silent += uint64(samples.len)  # Android that mutes microphone gives noughts alone.
    night.level = LEVEL_LEAST
  else: night.level = int(round(10.0 * log10(sum / float(samples.len)) - 20.0 * log10(32_768.0)))
  if night.left <= 0: night.hush


func stamp*(night: var Night; at, count: uint64) =
  ## Keep moment by which microphone had taken so many samples since it was opened.
  night.put Sampling(at: night.micros(at), samples: night.base + count)



#[ Film And Place ]#

func film*(night: var Night; is_new: bool; turn, held: int): string =
  ## Tell of file of film whose pictures follow, and name it.
  if is_new: (night.films, night.parts) = (night.films + 1, 0)
  inc night.parts
  inc night.clips
  let part = if night.parts == 1: "" else: &" part {night.parts}"
  result = &"{night.name} film {night.films:02}{part}.mp4"
  night.put Film(file: result, turn: uint32(turn), held: uint32(held))


func picture*(night: var Night; at, along: uint64) =
  ## Keep when picture of last film was taken, and where it stands in its file.
  if night.clips > 0:
    night.put Picture(film: night.clips - 1, at: night.micros(at), along: along)


func shoot*(night: var Night, shot: Shot) =
  ## Keep what camera did for one picture; its moment comes in nanoseconds of phone.
  var kept = shot
  kept.at = night.micros(shot.at)
  night.put kept


func locate*(night: var Night, location: Location) =
  ## Keep where phone was; its moment comes in nanoseconds of phone.
  var kept = location
  kept.at = night.micros(location.at)
  night.put kept


func close*(night: var Night) =
  ## End each file, once nothing more comes.
  for gauge in Gauge:
    if night.motions[gauge].values.len > 0: night.put night.motions[gauge]
    night.motions[gauge] = Motions()
  night.hush
  night.files[0].is_closed = true
