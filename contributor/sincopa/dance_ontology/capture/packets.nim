## Pack readings of band on limb into bytes that radio carries, and read them back.
##
##   |-----------|---------------------------------------------------------------------|
##   | Code      | Meaning                                                             |
##   |-----------|---------------------------------------------------------------------|
##   | Reading   | turn and pull of limb at one moment, as counts of chip               |
##   | Packet    | some readings on end, and loudness of room meanwhile                 |
##   | loudness  | how loud hundredth of second was, in one byte                        |
##   | pack      | bytes of packet, as `packets.proto` has them                         |
##   | unpack    | packet of bytes, or none where they are cut or wrong                 |
##   | toTurn    | what counts of gyroscope mean, in radians per second                 |
##   | toPull    | what counts of accelerometer mean, in metres per second squared      |
##   |-----------|---------------------------------------------------------------------|
##
##   Board and recorder both compile this module, so they never disagree on form of packet.
##   Module writes Protocol Buffers by itself, in place of `protobuf_serialization`.
##     That one allocates and raises, and board has 256 KB for radio and all else.
##     Cost: form stands twice, here and in schema; suite holds each to other, both ways.
##   Packet has fixed storage, and nothing here allocates.
##   Readings of chip change little from one to next, so change takes byte or two where whole
##     count takes up to three.
##     Cost: reading in middle of packet is known only with all before it in same packet.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector


const
  READINGS_MOST* = 15
    ## Pack so many readings at most: 75 ms of them, 200 each second.
    ##   They fit wherever no count changes by over 8,191 from one reading to next.
  LEVELS_MOST* = 10  ## Pack so many levels at most: 75 ms hold eight.
  BYTES_MOST* = 239
    ## Bound packet: notification of this board holds no more.
    ##   Controller takes 251 bytes at once; `ArduinoBLE` keeps nine of them, and head three.
  RANGE_TURN* = 2000.0  ## Read gyroscope up to so many degrees per second, either way.
  RANGE_PULL* = 16.0  ## Read accelerometer up to so many times weight, either way.
  COUNTS_HALF = 32768.0  ## Count so far either way over whole range.
  WEIGHT_CHIP = 9.80665  ## Take one weight of chip as so many metres per second squared.
  STEPS_BEL = 20.0  ## Step loudness by half decibel.
  BYTES_READINGS* = BYTES_MOST - 50
    ## Leave readings so many bytes: heads and all other fields take up to 50.
    ##   Sequence takes 6 of them, each tick 10, span 4, two lengths 6, and levels 12.
    ##     Tick of 63 bits takes nine, and board reaches it after 292,000 years.


type  #  Define what band reads, and packet that carries it.
  Counts* = array[3, int16]  ## Define what instrument of chip counts along its three axes.

  Reading* = object  ## Define what motion chip reads at one moment.
    turn*, pull*: Counts

  Packet* = object  ## Define some readings on end, and loudness heard meanwhile.
    sequence*: uint32  ## Hold how many packets went before it since board woke.
    tick*: uint64  ## Hold microseconds on clock of board at first reading.
    span*: uint32  ## Hold microseconds from first reading to last one.
    count*: int  ## Count readings held; storage past them is empty.
    readings*: array[READINGS_MOST, Reading]
    tick_levels*: uint64  ## Hold microseconds on clock of board at end of first level.
    count_levels*: int
    levels*: array[LEVELS_MOST, byte]  ## Hold loudness of each hundredth of second.

  Bytes* = object  ## Define packet as radio carries it.
    len*: int
    data*: array[BYTES_MOST, byte]
    is_over: bool  ## Say whether more was put than fits.

  Field {.pure.} = enum  ## Define numbers of fields, as schema has them.
    None, Sequence, Tick, Span, Turns, Pulls, TickLevels, Levels

  Wire {.pure.} = enum  ## Define forms in which field stands on wire.
    Varint, Fixed64, Length, Start, Stop, Fixed32



#[ Meaning ]#

func toTurn*(counts: Counts): Vector =
  ## Read how fast limb turns about each axis of chip, in radians per second.
  const unit = RANGE_TURN / COUNTS_HALF * PI / 180.0
  (float(counts[0]) * unit, float(counts[1]) * unit, float(counts[2]) * unit)


func toPull*(counts: Counts): Vector =
  ## Read what pulls at limb along each axis of chip, in metres per second squared.
  const unit = RANGE_PULL / COUNTS_HALF * WEIGHT_CHIP
  (float(counts[0]) * unit, float(counts[1]) * unit, float(counts[2]) * unit)


func loudness*(samples: openArray[int16]): byte =
  ## Measure how loud samples of sound are, in half decibels over nought.
  ##   Loudest that 16 bits hold gives 181, so byte holds every one.
  ##   Silence gives nought, and so does no sample at all.
  if samples.len == 0: return 0
  var sum = 0'u64  # Board has no hardware for 64-bit floats, so squares add up whole.
  for sample in samples: sum += uint64(int32(sample) * int32(sample))
  let mean = float(sum) / float(samples.len)
  if mean < 1.0: 0'u8 else: byte(round(STEPS_BEL * log10(mean)))



#[ Bytes ]#

func put(bytes: var Bytes, value: byte) =
  ## Put one byte on end, or say that it does not fit.
  if bytes.len == bytes.data.len: bytes.is_over = true
  else:
    bytes.data[bytes.len] = value
    inc bytes.len


func put(bytes: var Bytes, value: uint64) =
  ## Put number on end, seven bits to byte, lowest first.
  var rest = value
  while rest > 0x7F'u64:
    bytes.put byte(rest and 0x7F'u64) or 0x80'u8
    rest = rest shr 7
  bytes.put byte(rest)


func size(value: uint64): int =
  ## Count bytes that number takes on wire.
  result = 1
  var rest = value shr 7
  while rest > 0:
    inc result
    rest = rest shr 7


func toZigzag(value: int32): uint64 =
  ## Fold number of either sign onto counts from nought, so that small ones stay short.
  if value < 0: uint64(-2'i64 * int64(value) - 1) else: uint64(2'i64 * int64(value))


func fromZigzag(value: uint64): int64 =
  ## Unfold number that `toZigzag` folded.
  if (value and 1) == 1: -int64(value shr 1) - 1 else: int64(value shr 1)


func put(bytes: var Bytes; field: Field; wire: Wire) =
  ## Put head of field on end.
  bytes.put uint64(ord(field) shl 3 or ord(wire))


func put(bytes: var Bytes; field: Field; value: uint64) =
  ## Put field of one number, which nought leaves out.
  if value == 0: return
  bytes.put field, Wire.Varint
  bytes.put value


func size*(reading, before: Reading): int =
  ## Count bytes that reading takes in packet, after one just before it.
  for k in 0..2:
    result += size(toZigzag(int32(reading.turn[k]) - int32(before.turn[k])))
    result += size(toZigzag(int32(reading.pull[k]) - int32(before.pull[k])))


iterator changes(packet: Packet, field: Field): uint64 =
  ## Walk counts of one instrument as wire has them: each less one just before, and folded.
  var before: Counts
  for i in 0..<packet.count:
    let counts = if field == Field.Turns: packet.readings[i].turn else: packet.readings[i].pull
    for k in 0..2: yield toZigzag(int32(counts[k]) - int32(before[k]))
    before = counts


func pack*(packet: Packet): Bytes =
  ## Write packet as schema has it, or none of it where it is longer than radio carries.
  ##   Length nought says so: caller then sends fewer readings at once.
  result.put Field.Sequence, uint64(packet.sequence)
  result.put Field.Tick, packet.tick
  result.put Field.Span, uint64(packet.span)
  for field in [Field.Turns, Field.Pulls]:
    if packet.count == 0: continue
    var long = 0
    for change in packet.changes(field): long += change.size
    result.put field, Wire.Length
    result.put uint64(long)
    for change in packet.changes(field): result.put change
  result.put Field.TickLevels, packet.tick_levels
  if packet.count_levels > 0:
    result.put Field.Levels, Wire.Length
    result.put uint64(packet.count_levels)
    for i in 0..<packet.count_levels: result.put packet.levels[i]
  if result.is_over: result = Bytes()


type Cursor = object  #  Define how far bytes of packet are read.
  at, stop: int
  is_wrong: bool  ## Say whether bytes ended early, or number ran past 64 bits.


func take(cursor: var Cursor, bytes: openArray[byte]): byte =
  ## Take next byte, or say that there is none.
  if cursor.at >= cursor.stop: cursor.is_wrong = true
  else:
    result = bytes[cursor.at]
    inc cursor.at


func takeNumber(cursor: var Cursor, bytes: openArray[byte]): uint64 =
  ## Take number that `put` wrote.
  for shift in countup(0, 63, 7):
    let value = cursor.take(bytes)
    result = result or (uint64(value and 0x7F) shl shift)
    if value < 0x80: return
  cursor.is_wrong = true


func takeLength(cursor: var Cursor, bytes: openArray[byte]): Cursor =
  ## Take field that says its own length, and step over it.
  let long = cursor.takeNumber(bytes)
  if cursor.is_wrong or long > uint64(cursor.stop - cursor.at):
    cursor.is_wrong = true
    return
  result = Cursor(at: cursor.at, stop: cursor.at + int(long))
  cursor.at = result.stop


func takeCounts(cursor: var Cursor; bytes: openArray[byte]; packet: var Packet; field: Field) =
  ## Take counts of one instrument, and count readings that they make.
  var
    before: Counts
    count = 0
  while cursor.at < cursor.stop:
    if count == READINGS_MOST:
      cursor.is_wrong = true
      return
    var counts: Counts
    for k in 0..2:
      let whole = int64(before[k]) + fromZigzag(cursor.takeNumber(bytes))
      if cursor.is_wrong or whole notin int64(int16.low)..int64(int16.high):
        cursor.is_wrong = true
        return
      counts[k] = int16(whole)
    if field == Field.Turns: packet.readings[count].turn = counts
    else: packet.readings[count].pull = counts
    before = counts
    inc count
  # Both instruments are read at once, so both tell of as many readings.
  if packet.count notin [0, count]: cursor.is_wrong = true
  packet.count = count


func unpack*(bytes: openArray[byte]): Option[Packet] =
  ## Read packet that `pack` wrote, or none where bytes are cut or wrong.
  ##   Field that this reader does not know is stepped over, since later board may send more.
  var
    packet: Packet
    cursor = Cursor(at: 0, stop: bytes.len)
    seen: set[Field]
  while cursor.at < cursor.stop and not cursor.is_wrong:
    let
      head = cursor.takeNumber(bytes)
      (number, wire) = (head shr 3, int(head and 7))
      field = if number <= uint64(ord(Field.high)): Field(int(number)) else: Field.None
    case wire
    of ord(Wire.Varint):
      let value = cursor.takeNumber(bytes)
      case field
      of Field.Sequence: packet.sequence = uint32(value and 0xFFFF_FFFF'u64)
      of Field.Tick: packet.tick = value
      of Field.Span: packet.span = uint32(value and 0xFFFF_FFFF'u64)
      of Field.TickLevels: packet.tick_levels = value
      of Field.None: discard
      of Field.Turns, Field.Pulls, Field.Levels: cursor.is_wrong = true
    of ord(Wire.Length):
      var inner = cursor.takeLength(bytes)
      if cursor.is_wrong: break
      case field
      of Field.Turns, Field.Pulls: inner.takeCounts(bytes, packet, field)
      of Field.Levels:
        if inner.stop - inner.at > LEVELS_MOST: cursor.is_wrong = true
        else:
          packet.count_levels = inner.stop - inner.at
          for i in 0..<packet.count_levels: packet.levels[i] = inner.take(bytes)
      of Field.None: discard
      else: cursor.is_wrong = true
      if inner.is_wrong: cursor.is_wrong = true
    of ord(Wire.Fixed64): cursor.at += 8
    of ord(Wire.Fixed32): cursor.at += 4
    else: cursor.is_wrong = true
    if field != Field.None: seen.incl field
  # Gyroscope alone, or accelerometer alone, is half reading.
  let is_half = (Field.Turns in seen) != (Field.Pulls in seen)
  if cursor.is_wrong or cursor.at != cursor.stop or is_half: return none(Packet)
  some(packet)
