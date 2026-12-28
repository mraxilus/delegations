## Hold file of recording to what came from bands, whole, cut short or changed, and to its schema.

{.experimental: "strictFuncs".}

import std/[random, unittest]

import protobuf_serialization except Recording

import ../../capture/[pieces, recordings]
from ../../capture/recordings_schema as schema import nil


const
  SEED = 2063
  ARRIVALS = 300  ## Take so many packets.
  NOW = 1_798_437_600_000_000'u64  ## Hold microseconds at some moment of 2026.
  FRAME = 8  ## Count bytes that piece takes before its message.


func bytes(text: string): seq[byte] = @(text.toOpenArrayByte(0, text.high))
  ## Get text as bytes that reader takes.


func drawn(rng: var Rand): Recording =
  ## Draw four bands and what came from them, each band told before its first packet.
  for limb in [Limb.FollowWristRight, Limb.LeadWristLeft, Limb.None, Limb.FollowWristLeft]:
    result.bands.add Band(name: "Dance band Ä" & $ord(limb), limb: limb)
  var at = NOW
  for _ in 0..<ARRIVALS:
    at += uint64(rng.rand(0..40_000))
    var arrival = Arrival(band: rng.rand(0..3), at: at)
    for _ in 0..<rng.rand(0..239): arrival.packet.add byte(rng.rand(0..255))
    result.arrivals.add arrival


func written(recording: Recording): tuple[file: string, ends: seq[int]] =
  ## Write recording as page does, and say where each piece ends.
  result.file = LINE_FORMAT
  for band in recording.bands:
    result.file.add band.toPiece
    result.ends.add result.file.len
  for arrival in recording.arrivals:
    result.file.add arrival.toPiece
    result.ends.add result.file.len


suite "Internal: Recordings":
  test "recording reads back as it came":
    var rng = initRand(SEED)
    let recording = rng.drawn
    check recording.written.file.bytes.readRecording == (recording, Fault.None)
    check LINE_FORMAT.bytes.readRecording == (Recording(), Fault.None)
    check Recording(bands: @[Band()]).written.file.bytes.readRecording.recording.bands.len == 1


  test "schema reads each piece that page writes, and reader takes what schema writes":
    var rng = initRand(SEED + 1)
    let
      recording = rng.drawn
      (file, ends) = recording.written
    for i, band in recording.bands:
      let
        start = (if i == 0: LINE_FORMAT.len else: ends[i-1]) + FRAME
        told = Protobuf.decode(file.bytes[start..<ends[i]], schema.Recording)
      check told.bands.len == 1 and told.arrivals.len == 0
      check told.bands[0].name == band.name and int(told.bands[0].limb) == ord(band.limb)
    for i, arrival in recording.arrivals:
      let
        j = recording.bands.len + i
        told = Protobuf.decode(file.bytes[ends[j-1]+FRAME..<ends[j]], schema.Recording)
      check told.arrivals.len == 1 and told.bands.len == 0
      check int(told.arrivals[0].band) == arrival.band and told.arrivals[0].at == arrival.at
      check told.arrivals[0].packet == arrival.packet


  test "file that is cut gives every piece that stands whole":
    var rng = initRand(SEED + 2)
    let
      recording = rng.drawn
      (file, ends) = recording.written
    var whole = 0
    for long in countup(LINE_FORMAT.len, file.len, 7):
      while whole < ends.len and ends[whole] <= long: inc whole
      let
        (got, fault) = file.bytes[0..<long].readRecording
        is_whole = long == LINE_FORMAT.len or (whole > 0 and ends[whole-1] == long)
      check fault == (if is_whole: Fault.None else: Fault.Cut)
      check got.bands.len + got.arrivals.len == whole
    check "dance_ontology session 1\n".bytes.readRecording.fault == Fault.Foreign


  test "no bit that changed passes as what came":
    var rng = initRand(SEED + 3)
    let
      recording = rng.drawn
      file = recording.written.file.bytes
    for _ in 0..<400:
      var changed = file
      let at = rng.rand(0..file.high)
      changed[at] = changed[at] xor (1'u8 shl rng.rand(0..7))
      let (got, fault) = changed.readRecording
      check fault != Fault.None
      check got.arrivals.len < recording.arrivals.len
      for i, arrival in got.arrivals: check arrival == recording.arrivals[i]


  test "what no page writes is refused":
    for piece in [
      Arrival(band: 1, at: NOW).toPiece,  # Band that nobody told of.
      Band(name: "\xFF\xFE").toPiece,  # Name that is no text.
      @[0x0A'u8, 3, 0x10, 0xFA, 0x01].toPiece,  # Limb 250.
      @[0x0A'u8, 9, 0x10].toPiece,  # Band that ends early.
    ]:
      let (got, fault) = (LINE_FORMAT & Band().toPiece & piece).bytes.readRecording
      check fault == Fault.Wrong and got.bands.len == 1
