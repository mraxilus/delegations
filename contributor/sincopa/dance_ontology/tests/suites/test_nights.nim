## Hold recording of night to all that came to it, by reader that reads its files back.

{.experimental: "strictFuncs".}

import std/[random, sequtils, strutils, unittest]

import ../../capture/recordings
import ../../phone/nights


const
  SEED = 2061
  AT = 5_000_000_000_000'u64  ## Start at so many nanoseconds of phone: it woke 83 minutes ago.
  MILLIS = 1_798_754_400_000'u64  ## Hold same moment in milliseconds since 1970.
  NAME = "dance 2026-12-31 22.00.00"


proc read(night: Night): Recording =
  ## Read recording itself back, which has to be whole.
  let (recording, fault, refused) = night.files[0].bytes.readRecording
  check fault == Fault.None and refused == 0
  recording


func moment(at: uint64): uint64 = MILLIS * 1000 + (at - AT) div 1000
  ## Get moment of recording at this one of phone.


suite "Internal: Nights":
  test "each packet, fact and place is kept as it came, on one clock":
    var night = initNight(NAME, AT, MILLIS)
    check night.files[0].name == NAME & ".bands"
    let (left, right) = (night.add("Dance band 0001", Limb.LeadWristLeft),
                         night.add("Dance band 0002", Limb.LeadWristRight))
    check left == 0 and right == 1
    for i in 0'u64..<100: night.arrive int(i mod 2), AT + i * 35_000_000, [byte(i), 7]
    night.say AT + 1, "battery", "97"
    night.locate Location(
      at: AT + 9_000_000_000'u64, latitude: 1.5, longitude: -2.25, within: 20, teller: "gps")
    night.close
    let recording = night.read
    check recording.bands.mapIt(it.name) == @["Dance band 0001", "Dance band 0002"]
    check recording.arrivals.len == 100
    for i, arrival in recording.arrivals:
      check arrival == Arrival(
        band: i mod 2, at: moment(AT + uint64(i) * 35_000_000), packet: @[byte(i), 7])
    check recording.facts == @[Fact(at: MILLIS * 1000, name: "battery", value: "97")]
    check recording.locations[0].at == moment(AT + 9_000_000_000'u64)
    check night.files.allIt(it.is_closed)


  test "each reading of motion comes back at its moment, over pauses and clocks that step back":
    var
      rng = initRand(SEED)
      night = initNight(NAME, AT, MILLIS)
      truth: array[Gauge, seq[tuple[at: uint64, values: seq[float32]]]]
      at = [AT, AT, AT, AT]
    for i in 0..<5000:
      for gauge in Gauge:
        at[ord(gauge)] += (case i
          of 1000: 3_000_000_000'u64  # Phone slept.
          else: uint64(rng.rand(4_000_000..6_000_000)))
        if i == 2000: at[ord(gauge)] -= 20_000_000  # Two readings came in other order.
        var values = newSeq[float32](gauge.width)
        for value in values.mitems: value = float32(rng.rand(-20.0..20.0))
        night.feel gauge, at[ord(gauge)], values & @[9'f32]  # Android gives more than are needed.
        if gauge != Gauge.None: truth[gauge].add (moment(at[ord(gauge)]), values)
    night.close
    var came: typeof(truth)
    for motions in night.read.motions:
      var at = motions.at
      for i in 0..motions.steps.len:
        if i > 0: at += uint64(motions.steps[i-1])
        let width = motions.gauge.width
        came[motions.gauge].add (at, motions.values[i*width..<(i+1)*width])
    check came == truth
    check night.read.motions.len < 3 * (5000 div 200 + 4)


  test "sound goes on in new file each ten minutes, and no sample is lost between two":
    var
      night = initNight(NAME, AT, MILLIS)
      tenth = newSeq[int16](RATE_SOUND div 10)
    for i, sample in tenth.mpairs: sample = int16((i mod 200 - 100) * 100)
    night.listen
    for i in 0 ..< 10 * 60 * 10 + 5: night.hear tenth
    check night.files.len == 3 and night.files[1].is_closed and not night.files[2].is_closed
    check night.level == -15  # Root of mean square of that saw is 5,774 of 32,768.
    night.hear newSeq[int16](RATE_SOUND)
    check night.silent == RATE_SOUND and night.level == -150
    # Microphone that broke and was opened anew counts from nought again.
    night.hush
    night.listen
    night.stamp AT + 700_000_000_000'u64, 4800
    night.hear tenth
    night.close
    let recording = night.read
    check recording.tracks.mapIt(it.file) == @[
      NAME & " sound 01.flac", NAME & " sound 02.flac", NAME & " sound 03.flac"]
    let minutes = uint64(10 * 60 * RATE_SOUND)
    check recording.tracks.mapIt(it.first) == @[
      0'u64, minutes, minutes + 5 * uint64(tenth.len) + RATE_SOUND]
    check recording.samplings == @[Sampling(
      at: moment(AT + 700_000_000_000'u64), samples: recording.tracks[2].first + 4800)]
    for file in night.files[1..^1]:
      check file.bytes[0..3] == @[byte('f'), byte('L'), byte('a'), byte('C')] and file.is_closed


  test "film names each of its files, and each picture finds its own":
    var night = initNight(NAME, AT, MILLIS)
    night.picture AT, 0  # No film runs yet, so picture belongs to none.
    check night.film(is_new = true, turn = 90, held = 0) == NAME & " film 01.mp4"
    night.picture AT + 1_000, 0
    check night.film(is_new = false, turn = 90, held = 0) == NAME & " film 01 part 2.mp4"
    night.picture AT + 34_000_000, 0
    night.picture AT + 67_000_000, 33_000
    check night.film(is_new = true, turn = 0, held = 270) == NAME & " film 02.mp4"
    night.shoot Shot(at: AT + 67_000_000, exposure: 8_000_000, zoom: 1)
    night.close
    let recording = night.read
    check recording.pictures.mapIt(it.film) == @[0, 1, 1]
    check recording.pictures[2] == Picture(film: 1, at: moment(AT + 67_000_000), along: 33_000)
    check recording.shots[0].at == moment(AT + 67_000_000)
    check recording.films[2].held == 270 and night.films == 2
