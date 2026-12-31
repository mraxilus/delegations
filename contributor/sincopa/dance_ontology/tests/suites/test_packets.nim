## Hold packet of band to its schema, both ways, and to what radio carries.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]

import protobuf_serialization except Packet

import ../../capture/packets
import ../../simulation/vector
from ../../capture/packets_schema as schema import nil


const
  TRIALS = 4_000  ## Try so many packets, drawn anew.
  SEED = 2061
  STILL = 40  ## Let limb at rest change by so few counts from one reading to next.
  FAST = 6_000  ## Let limb that whips change by so many.


func drawnCounts(rng: var Rand; before: Counts; most: int): Counts =
  ## Draw counts near those just before, inside what 16 bits hold.
  for k in 0..2:
    let count = int(before[k]) + rng.rand(-most..most)
    result[k] = int16(clamp(count, int(int16.low), int(int16.high)))


func drawn(rng: var Rand; count, levels, most: int): Packet =
  ## Draw packet of so many readings and levels.
  result.sequence = uint32(rng.rand(0..100_000))
  result.tick = uint64(rng.rand(0..int.high))
  result.span = uint32(rng.rand(0..200_000))
  result.count = count
  result.count_levels = levels
  if levels > 0: result.tick_levels = uint64(rng.rand(1..int.high))
  var before: Reading
  for i in 0..<count:
    before = Reading(
      turn: rng.drawnCounts(before.turn, most), pull: rng.drawnCounts(before.pull, most))
    result.readings[i] = before
  for i in 0..<levels: result.levels[i] = byte(rng.rand(0..181))
  result.model = rng.rand(Model)
  result.program = uint32(rng.rand(0..300))


func bytes(packed: Bytes): seq[byte] = @(packed.data.toOpenArray(0, packed.len - 1))
  ## Read packed bytes alone, without storage past them.


suite "Internal: Packets":
  test "packet comes back as it was packed, whatever limb does":
    var
      rng = initRand(SEED)
      packed_count = 0
    for i in 0..<TRIALS:
      let
        most = [0, STILL, 600, FAST][i mod 4]
        packet = rng.drawn(rng.rand(0..READINGS_MOST), rng.rand(0..LEVELS_MOST), most)
        packed = packet.pack
      if packed.len == 0: continue
      inc packed_count
      check packed.len <= BYTES_MOST
      check packed.bytes.unpack == some(packet)
      check packed.sequence == packet.sequence
    check packed_count > TRIALS * 3 div 4


  test "schema reads what board packs, and board's reader reads what schema writes":
    var rng = initRand(SEED + 1)
    for i in 0..<TRIALS div 10:
      let
        packet = rng.drawn(rng.rand(1..12), rng.rand(1..LEVELS_MOST), 600)
        told = Protobuf.decode(packet.pack.bytes, schema.Packet)
      check told.sequence == packet.sequence and told.tick == packet.tick
      check told.span == packet.span and told.tick_levels == packet.tick_levels
      check told.turns.len == 3 * packet.count and told.pulls.len == 3 * packet.count
      check told.levels == packet.levels[0..<packet.count_levels]
      check int(told.model) == ord(packet.model) and told.program == packet.program
      var (turn, pull) = ([0, 0, 0], [0, 0, 0])
      for j in 0..<packet.count:
        for k in 0..2:
          turn[k] += int(told.turns[3*j+k])
          pull[k] += int(told.pulls[3*j+k])
          check turn[k] == int(packet.readings[j].turn[k])
          check pull[k] == int(packet.readings[j].pull[k])
      check Protobuf.encode(told).unpack == some(packet)


  test "packet that is cut anywhere, or that no board sends, gives none":
    var rng = initRand(SEED + 2)
    let whole = rng.drawn(10, 8, 600).pack.bytes
    check whole.unpack.isSome
    var read = 0
    for long in 1..<whole.len:
      # Cut between two fields leaves whole packet of fewer fields, and pulls alone are no reading.
      let left = whole[0..<long].unpack
      if left.isSome:
        inc read
        check left.get.count in [0, 10]
    check read <= 7  # Nine fields part at eight places, and turns with no pulls are no reading.
    check newSeq[byte](11).unpack.isNone  # Field nought is none.
    check @[0x22'u8, 0x03, 0x02, 0x02, 0x02].unpack.isNone  # Gyroscope alone.
    check @[0x0D'u8, 1, 2].unpack.isNone  # Number of four bytes that ends early.
    check @[0x38'u8, 1].unpack.isNone  # Levels as number.
    check @[0x22'u8, 6, 2, 2, 2, 2, 2, 2, 0x2A, 3, 2, 2, 2].unpack.isNone  # Two turns to one pull.
    check (@[0x3A'u8, 99] & newSeq[byte](99)).unpack.isNone  # More levels than packet holds.
    for wire in [1'u8, 5]: check @[0x78'u8 or wire, 1, 2, 3].unpack.isNone  # Later field, cut.


  test "field that later board adds is stepped over":
    var rng = initRand(SEED + 3)
    let
      packet = rng.drawn(8, 4, 600)
      later = packet.pack.bytes & @[0x78'u8, 0x96, 0x01, 0x82, 0x01, 0x02, 0xAA, 0xBB]
    check later.unpack == some(packet)


  test "board that reader does not know stays unnamed, and rest of packet reads":
    var
      rng = initRand(SEED + 5)
      packet = rng.drawn(8, 4, 600)
    packet.model = Model.None
    check (packet.pack.bytes & @[0x40'u8, 99]).unpack == some(packet)


  test "limb that whips fits fewer readings, and packet says so by its length":
    var
      rng = initRand(SEED + 4)
      packet = rng.drawn(READINGS_MOST, LEVELS_MOST, 0)
    for i in 0..<READINGS_MOST:
      let far = if i mod 2 == 0: int16.high else: int16.low
      packet.readings[i] = Reading(turn: [far, far, far], pull: [far, far, far])
    check packet.pack.len == 0
    for i in 9..<READINGS_MOST: packet.readings[i] = Reading()
    packet.count = 9
    check packet.pack.bytes.unpack == some(packet)


  test "packet holds as many bytes of readings as band gathers, though all else is at its longest":
    var
      packet = Packet(
        sequence: uint32.high, tick: uint64(int64.high), span: (1'u32 shl 21) - 1,
        tick_levels: uint64(int64.high), count: READINGS_MOST, count_levels: LEVELS_MOST,
        model: Model.high, program: (1'u32 shl 21) - 1)
      (long, last) = (0, Reading())
    for i in 0..<READINGS_MOST:
      var reading: Reading
      for k in 0..2:
        # Let first change of five counts take three bytes, and all others two.
        reading.turn[k] = int16(9_000 + 100 * (i mod 2))
        reading.pull[k] = int16((if k < 2: 9_000 else: 100) + 100 * (i mod 2))
      long += reading.size(last)
      last = reading
      packet.readings[i] = reading
    check long == BYTES_READINGS
    check packet.pack.bytes.unpack == some(packet)


  test "counts mean what chip says of its ranges":
    check abs(toTurn([int16.low, 0, 0]).x + 2000.0.degToRad) < 1e-9
    check abs(toPull([0'i16, 0, 2048]).z - 9.80665) < 1e-9  # One weight of sixteen.


  test "loudness goes by half decibels, and holds from silence to loudest":
    var sound: array[160, int16]
    check sound.loudness == 0
    for sample in sound.mitems: sample = int16.low
    check sound.loudness == 181
    for (level, half) in [(1000'i16, 120), (2000'i16, 132), (10_000'i16, 160)]:
      for i, sample in sound.mpairs: sample = if i mod 2 == 0: level else: -level
      check int(sound.loudness) == half
