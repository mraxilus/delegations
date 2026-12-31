## Hold band to what it read: each reading reaches packet once, at its own time.

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, unittest]

import ../../boards/gathering
import ../../capture/bands


const
  SEED = 2062
  COUNT = 40_000  ## Read limb so many times: 200 seconds.
  JITTER = 60  ## Let interrupt wait so many microseconds.


func bytes(packed: Bytes): seq[byte] = @(packed.data.toOpenArray(0, packed.len - 1))
  ## Read packed bytes alone, without storage past them.


type
  Taken = object  #  Define reading as it was taken.
    tick: uint64
    reading: Reading
  Heard = object  #  Define level as it was heard.
    tick: uint64
    level: byte


proc taken(rng: var Rand; count: int; start: uint64): seq[Taken] =
  ## Move limb about, with whips and stands, and read it by clock of chip that runs little fast.
  ##   Some readings are missed, as when radio held board up.
  var reading: Reading
  for i in 0..<count:
    let most = (if (i div 400) mod 5 == 4: 30_000 elif (i div 400) mod 5 == 0: 20 else: 2_500)
    for counts in [addr reading.turn, addr reading.pull]:
      for k in 0..2:
        let count = int(counts[k]) + rng.rand(-most..most)
        counts[k] = int16(clamp(count, int(int16.low), int(int16.high)))
    if rng.rand(1.0) < 0.002: continue
    result.add Taken(
      tick: start + uint64(float(i) * 4987.3) + uint64(rng.rand(0..JITTER)), reading: reading)


proc drive(takes: seq[Taken]; heards: seq[Heard]): seq[Packet] =
  ## Give readings and levels over in order of time, and unpack what comes out.
  var
    gathering: Gathering
    j = 0
  for take in takes:
    while j < heards.len and heards[j].tick <= take.tick:
      gathering.add(heards[j].level, uint32(heards[j].tick and 0xFFFF_FFFF'u64))
      inc j
    let packed = gathering.add(take.reading, uint32(take.tick and 0xFFFF_FFFF'u64))
    if packed.len > 0:
      let packet = packed.bytes.unpack
      check packet.isSome
      result.add packet.get


suite "Internal: Gathering":
  test "each reading comes out once, whole, in order, and within tenth of its millisecond":
    var
      rng = initRand(SEED)
      worst = 0.0
      full = 0
    for start in [1_000_000'u64, (1'u64 shl 32) - 60_000_000]:  # Clock of 32 bits turns in second.
      let
        takes = rng.taken(COUNT, start)
        packets = drive(takes, @[])
      var i = 0
      for n, packet in packets:
        check packet.sequence == uint32(n)
        check packet.count > 0
        if packet.count == READINGS_MOST: inc full
        for k in 0..<packet.count:
          check packet.readings[k] == takes[i].reading
          let
            share = if packet.count > 1: float(k) / float(packet.count - 1) else: 0.0
            tick = float(packet.tick - takes[i].tick + 1_000_000) - 1e6 + share * float(packet.span)
          worst = max(worst, abs(tick))
          inc i
      check takes.len - i in 1..READINGS_MOST  # Last packet still waits.
    checkpoint "worst " & $worst & " microseconds, " & $full & " packets full"
    check worst < 100.0
    check full > 3_000


  test "level comes out once, in order, with tick of first one in its packet":
    var rng = initRand(SEED + 1)
    let takes = rng.taken(COUNT div 4, 5_000_000)
    var heards: seq[Heard]
    for i in 0 ..< COUNT div 8 - 50:  # Stop before last reading does.
      heards.add Heard(tick: 5_000_400 + uint64(i) * 10_000, level: byte(rng.rand(0..181)))
    var j = 0
    for packet in drive(takes, heards):
      if packet.count_levels > 0: check packet.tick_levels == heards[j].tick
      for k in 0..<packet.count_levels:
        check packet.levels[k] == heards[j].level
        inc j
    check j > heards.len - 10


  test "level can come with tick just before that of reading, and packet holds all that fit":
    # Two interrupts note ticks, so one that was noted first can be told last.
    var gathering: Gathering
    check gathering.add(Reading(), 100_000).len == 0
    for i in 0'u32..<uint32(LEVELS_MOST + 3): gathering.add(byte(i), 99_990 + 10_000 * i)
    let packet = gathering.add(Reading(), 200_000).bytes.unpack.get
    check packet.tick == 100_000 and packet.tick_levels == 99_990
    check packet.count_levels == LEVELS_MOST
    for i in 0..<LEVELS_MOST: check packet.levels[i] == byte(i)


  test "reading that comes late opens packet anew":
    var gathering: Gathering
    for i in 0'u32..4: check gathering.add(Reading(), i * 5_000).len == 0
    let packet = gathering.add(Reading(), 30_000).bytes.unpack.get
    check packet.count == 5 and packet.tick == 0 and packet.span == 20_000


  test "store sends its last packets again, as many as nothing overwrote, and then goes on":
    # Radio that broke off lost what it had taken, so reader asks for that again.
    var rng = initRand(SEED + 3)
    for _ in 0..<300:
      var
        store: Store[12]
        next = 1'u32  # Number packets from one, so none has no bytes.
        first = 1'u32  # Hold oldest number that no newer packet overwrote.
        waits = 1'u32  # Hold number of packet that goes out next.
      for _ in 0..<60:
        case rng.rand(0..4)
        of 0, 1:
          store.keep Packet(sequence: next).pack
          inc next
          if next - first > 12: first = next - 12
          waits = max(waits, first)
        of 2, 3:
          let packed = store.take
          if waits == next: check packed.len == 0
          else:
            check packed.bytes.unpack.get.sequence == waits
            inc waits
        else:
          let count = rng.rand(0..6)
          store.rewind count
          waits = max(first, waits - min(uint32(count), waits))
        check store.len == int(next - waits)
        for number in 0'u32..next + 2:  # Find each one that it holds, sent or not, and no other.
          let found = store.find(number)
          check (found.len > 0) == (number >= first and number < next)
          if found.len > 0: check found.sequence == number
        var gaps = Gaps(first: uint32(rng.rand(int(next))), mask: rng.next)
        let named = gaps
        for i in 0'u32..63:
          let number = named.first + i
          if (named.mask shr i and 1) == 0 or number < first or number >= next: continue
          check store.close(gaps).sequence == number
        check store.close(gaps).len == 0 and gaps.mask == 0


  test "store gives packets in order, and leaves out oldest ones alone where it is full":
    var
      store: Store[5]
      rng = initRand(SEED + 2)
      waiting: seq[uint32]
      next = 1'u32
      left_out = 0
    for _ in 0..<10_000:
      if rng.rand(1.0) < 0.55:
        store.keep Packet(sequence: next).pack
        waiting.add next
        inc next
        if waiting.len > 5:
          waiting.delete 0
          inc left_out
      else:
        let packed = store.take
        if waiting.len == 0: check packed.len == 0
        else:
          check packed.bytes.unpack.get.sequence == waiting[0]
          waiting.delete 0
      check store.len == waiting.len
    check left_out > 100


  test "reading that was missed opens packet anew, at rate of each chip, though ticks come late":
    var rng = initRand(SEED)
    for (rate, late_most) in [(200, 60), (208, 60), (238, 1_200)]:  # Older Nano has to be asked.
      var
        gathering: Gathering
        packets: seq[Packet]
        starts: seq[uint64]  # Hold tick of each reading that came after one that was missed.
        is_missed = false
      for i in 0..<4_000:
        if i > 0 and not is_missed and rng.rand(1.0) < 0.02:
          is_missed = true
          continue
        let
          tick = 1_000_000 + uint64(i * 1_000_000 div rate) + uint64(rng.rand(late_most))
          packed = gathering.add(Reading(), uint32(tick), rate)
        if is_missed: starts.add tick
        is_missed = false
        if packed.len > 0: packets.add packed.bytes.unpack.get
      check starts.len > 50
      for packet in packets: check packet.span < uint32(15_000_000 div rate)
      for start in starts:
        if start <= packets[^1].tick: check packets.anyIt(it.tick == start)
      # Nothing else closes packet early.
      check packets.countIt(it.count < READINGS_MOST) <= starts.len


  test "each packet says which board and which program made it":
    var gathering = Gathering(model: Model.XiaoPlus, program: 7)
    for i in 0..<100:
      let packed = gathering.add(Reading(), uint32(i * 5_000))
      if packed.len == 0: continue
      let packet = packed.bytes.unpack.get
      check packet.model == Model.XiaoPlus and packet.program == 7
