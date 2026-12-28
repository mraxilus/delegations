## Hold naming of song to made-up songs with tune, heard through cloth of made-up pocket.
##   Not covered: real music and real cloth.
##     Probe outside tree tried two real songs under rubs of real pocket, as record says.

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, sugar, unittest]

import ../songs
import ../../capture/notes


const
  SECONDS = 40.0  ## Let song last so long.
  OFF_MOST = 0.012  ## Let place in song stand so many seconds off truth, under rubs.
  OFF_CLEAR = 0.004  ## Let it stand so many off truth where nothing rubs.


func seconds(at: Tick): float = (at - Tick(0)).toSeconds
  ## Read moment as seconds since its clock began.


func note(song: Song): seq[Note] = song.mapIt(int16(it)).noted(RATE)
  ## Find notes of song as its file holds it.


func off(playing: Playing; starts, drift: float; heard = 0.0): float =
  ## Measure how far place in song stands off truth, at worse end.
  ##   Song stood at `starts` as sound was `heard` seconds old.
  for pin in playing.pins:
    let truth = starts + (pin.heard.seconds - heard) * (1.0 + drift)
    result = max(result, abs(pin.song.seconds - truth))


suite "Internal: Notes":
  test "tone is noted at its moment and its pitch, whatever rate of sound":
    const bursts = [(at: 0.500, hertz: 440.0), (0.730, 203.0), (1.210, 1500.0)]
    for rate in [8_000, 44_100, 48_000]:
      var sound = newSeq[int16](3 * rate div 2)
      for i in 0..sound.high:
        for (at, hertz) in bursts:
          let since = float(i) / float(rate) - at
          sound[i] += int16(8000.0 * exp(-pow(since / 0.03, 2.0)) * sin(2.0 * PI * hertz * since))
      let notes = sound.noted(rate)
      for (at, hertz) in bursts:
        check notes.anyIt(abs(float(it.pitch) * 7.8125 - hertz) <= 7.8125 and
          abs(float(it.step) * 0.01 + 0.064 - at) <= 0.011)

    # Tone that lasts hides no burst beside it, though that is 300 times as quiet.
    let steady = collect:
      for i in 0..<2*RATE:
        let since = float(i) / RATE - 1.0
        int16(round(15_000.0 * sin(2.0 * PI * 443.9 * since) +
          50.0 * exp(-pow(since / 0.05, 2.0)) * sin(2.0 * PI * 750.0 * since)))
    check steady.noted(RATE).anyIt(it.pitch == 96 and abs(it.step - 94) <= 1)
    check newSeq[int16](0).noted(8_000).len == 0
    check newSeq[int16](900).noted(8_000).len == 0  # Less than one look.


  test "song is named at its place at both ends, though rubs are louder than it":
    var rng = initRand(2201)
    let
      songs = newSeqWith(2, rng.sung(SECONDS))
      known = songs.map(note).initSongs
    for (rubs, drift) in [(0.0, 0.0), (1.0, 2e-4), (3.0, -2e-4)]:
      for k, song in songs:
        let
          starts = float(rng.rand(1_000)) * 0.01 + 0.005  # Stands midway between two steps.
          found = known.named(song.pocket(rng, starts, 28.0, drift, rubs).noted(RATE))
        require found.len == 1
        check found[0].song == k
        check found[0].off(starts, drift) < (if rubs == 0.0: OFF_CLEAR else: OFF_MOST)
        check found[0].pins[0].heard.seconds < 4.0 and found[0].pins[1].heard.seconds > 22.0


  test "sound that holds no known song names none":
    var rng = initRand(2202)
    let
      known = newSeqWith(2, rng.sung(SECONDS)).map(note).initSongs
      other = rng.sung(SECONDS)
    check known.named(other.note).len == 0
    check known.named(other.pocket(rng, 5.0, 30.0, 0.0, 1.0).noted(RATE)).len == 0
    check known.named(newSeq[int16](20 * RATE).noted(RATE)).len == 0
    check known.named([]).len == 0
    check initSongs([]).named(other.note).len == 0
    check known.named(newSeqWith(20 * RATE, int16(rng.gauss(0.0, 900.0))).noted(RATE)).len == 0


  test "songs that follow each other are named in order, each at own place":
    var rng = initRand(2203)
    let
      songs = newSeqWith(2, rng.sung(SECONDS))
      known = songs.map(note).initSongs
      parts = [(song: 1, starts: 11.0, lasts: 25.0), (0, 0.0, 20.0), (1, 3.0, 25.0)]
    var
      sound: seq[int16]
      began: seq[float]
    for part in parts:
      began.add float(sound.len) / RATE
      sound.add songs[part.song].pocket(rng, part.starts, part.lasts, 0.0, 0.5)
      sound.add newSeq[int16](4 * RATE)
    let found = known.named(sound.noted(RATE))
    check found.mapIt(it.song) == parts.mapIt(it.song)
    if found.len == parts.len:
      for i, part in parts: check found[i].off(part.starts, 0.0, heard = began[i]) < OFF_MOST


  test "song that starts again, and other one that goes on at its place, are named apart":
    var rng = initRand(2207)
    let
      songs = newSeqWith(2, rng.sung(SECONDS))
      known = songs.map(note).initSongs
      silence = newSeq[int16](4 * RATE)
      first = songs[0].pocket(rng, 0.0, 16.0, 0.0, 0.0)
      again = concat(first, silence, songs[0].pocket(rng, 5.0, 16.0, 0.0, 0.0))
      other = concat(first, silence, songs[1].pocket(rng, 20.0, 16.0, 0.0, 0.0))
    check known.named(again.noted(RATE)).mapIt(it.song) == @[0, 0]
    check known.named(other.noted(RATE)).mapIt(it.song) == @[0, 1]


  test "song that is played little faster or slower tells its rate":
    var rng = initRand(2208)
    let
      song = rng.sung(SECONDS)
      known = [song.note].initSongs
    for faster in [-0.004, 0.004]:
      let found = known.named(song.pocket(rng, 3.0, 35.0, faster, 0.0).noted(RATE))
      require found.len == 1
      check found[0].off(3.0, faster) < OFF_MOST
      check found[0].pins[1].heard.seconds - found[0].pins[0].heard.seconds > 31.0


  test "song that nobody hears for while goes on as one":
    var rng = initRand(2204)
    let song = rng.sung(SECONDS)
    var sound = song.pocket(rng, 2.0, 37.0, 0.0, 0.5)
    for i in 12 * RATE ..< 24 * RATE: sound[i] = 0
    let found = [song.note].initSongs.named(sound.noted(RATE))
    require found.len == 1
    check found[0].off(2.0, 0.0) < OFF_MOST
    check found[0].pins[1].heard.seconds > 31.0


  test "song that repeats itself, or that stands on shelf twice, names nothing":
    var rng = initRand(2205)
    let
      bars = rng.sung(8.0)
      loop = concat(newSeqWith(5, bars))
      song = rng.sung(SECONDS)
    check [loop.note].initSongs.named(loop[0 ..< 30 * RATE].note).len == 0
    check [song.note, song.note].initSongs.named(song[0 ..< 30 * RATE].note).len == 0


  test "marks set clock of song by clock of phone that heard it":
    var rng = initRand(2206)
    let
      song = rng.sung(SECONDS)
      found = [song.note].initSongs.named(song.pocket(rng, 7.0, 30.0, 0.0, 0.5).noted(RATE))
      phone = initClock([
        Mark(device: Tick(0), session: Instant(0) + toSpan(1_000.0)),
        Mark(device: Tick(0) + toSpan(100.0), session: Instant(0) + toSpan(1_100.01)),
      ]).get
    require found.len == 1
    let clock = initClock(found[0].marks(phone)).get
    for at in [0.0, 15.0, 30.0]:  # Phone runs slow by ten thousandth.
      let session = clock.toSession(Tick(0) + toSpan(7.0 + at))
      check abs((session - Instant(0)).toSeconds - (1_000.0 + at * 1.0001)) < OFF_MOST
