## Hold tally of packets to band that wakes anew and to radio that loses, whatever came before.

{.experimental: "strictFuncs".}

import std/[random, unittest]

import ../../capture/[bands, tallies]


const
  SEED = 2128
  WAKES = 300  ## Let band wake so many times.
  PACKETS = 700  ## Let it send up to so many packets each time: more than tally keeps.
  MICROS_PACKET = 71_000  ## Take so many microseconds to packet, about.


suite "Internal: Tallies":
  test "each packet is known for what it is, though radio loses some and band sends some again":
    var
      rng = initRand(SEED)
      tally: Tally
      counts: array[Coming, int]
      lost_before = 0
    for wake in 0..<WAKES:
      # Let band stamp its packets, never at same tick as it did before.
      var ticks = @[uint64(rng.rand(900_000..1_100_000))]
      for _ in 1..rng.rand(20..PACKETS):
        ticks.add ticks[^1] + uint64(rng.rand(MICROS_PACKET - 5_000 .. MICROS_PACKET))
      var
        came = newSeq[bool](ticks.len)
        (first, last) = (-1, -1)
        i = 0
      while i < ticks.len:
        # Lose some, but not first three: band that begins with gap can pass for one before it.
        if i > 2 and rng.rand(1.0) < 0.2: inc i
        else:
          let
            coming = tally.tell(uint32(i), ticks[i])
            truth = if last < 0: Coming.Anew elif came[i]: Coming.Copy
              elif i < last: Coming.Late else: Coming.Next
          checkpoint "wake " & $wake & ", packet " & $i
          check coming == truth
          inc counts[coming]
          came[i] = true
          if first < 0: first = i
          last = max(last, i)
          inc i
        if rng.rand(1.0) < 0.02: i = max(0, i - REWIND)  # Link broke, so band goes back.
      var missing = 0
      for k in first..last:
        if not came[k]: inc missing
      check tally.lost - lost_before == missing
      lost_before = tally.lost
    for coming in {Coming.Next, Coming.Late, Coming.Copy, Coming.Anew}:
      check counts[coming] >= WAKES
    check counts[Coming.Early] == 0  # Nobody started count anew.


  test "count that starts anew knows nothing of packets before it, and asks for none of them":
    var tally: Tally
    tally.restart
    check tally.isBlank
    for i in [10'u32, 11, 13, 14, 17]: discard tally.tell(i, 1_000_000 + 70_000 * uint64(i))
    check tally.lost == 3 and tally.gaps(0) == Gaps(first: 12, mask: 0b11001)
    check tally.gaps(0).first > 10  # Nor is packet asked for that came before first one.
    tally.restart
    check tally.lost == 0 and tally.gaps(0).mask == 0
    for i in [12'u32, 14, 16, 17]:  # Two come late, and two again.
      check tally.tell(i, 1_000_000 + 70_000 * uint64(i)) == Coming.Early
    check tally.lost == 0
    check tally.tell(20, 2_400_000) == Coming.Next and tally.lost == 2
    check tally.gaps(0) == Gaps(first: 18, mask: 0b11)
    check tally.tell(18, 2_260_000) == Coming.Late and tally.lost == 1
    # Band that woke anew counts from nought again, and each of its packets counts.
    check tally.tell(0, 1_000_005) == Coming.Anew and tally.tell(1, 1_070_000) == Coming.Next


  test "band that was heard only from some packet on can send ones before that":
    for back in 1..REWIND:
      var tally: Tally
      check tally.isBlank
      check tally.tell(100, 8_000_000) == Coming.Anew and not tally.isBlank
      check tally.tell(uint32(100 - back), 7_900_000) == Coming.Late
      check tally.lost == back - 1
      for number in 100 - back + 1 ..< 100:
        check tally.tell(uint32(number), 7_900_000 + uint64(number)) == Coming.Late
      check tally.lost == 0
      check tally.tell(101, 8_071_000) == Coming.Next


  test "band that woke anew is known by its number or by its tick":
    for (sequence, tick) in [
      (0'u32, 1_000_001'u64), (99'u32, 1_000_000'u64), (99'u32, 9_000_000'u64),
      (100'u32, 7_999_999'u64), (101'u32, 8_000_000'u64), (4_000'u32, 7_000_000'u64),
    ]:
      var tally: Tally
      for i in 0'u32..100'u32:
        if i != 99: discard tally.tell(i, 1_000_000 + 70_000 * uint64(i))
      check tally.lost == 1
      check tally.tell(sequence, tick) == Coming.Anew
      check tally.lost == 1
      check tally.tell(sequence + 1, tick + 70_000) == Coming.Next
