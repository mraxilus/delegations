## Hold recorder and band to every packet, over radio that loses many and over link that breaks.

{.experimental: "strictFuncs".}

import std/[options, random, unittest]

import ../../boards/gathering
import ../../capture/[bands, recalls, tallies]


const
  SEED = 2130
  KEPT = 400  ## Let band keep so many packets: 28 seconds.
  MS_PACKET = 71  ## Fill packet each so many milliseconds.
  MS_AIR = 20  ## Let radio take so long for packet, one after other.
  SECONDS_CLEAR = 8  ## Let radio lose nothing at end for so long.


type Heard = object  #  Define what recorder had at end.
  tally: Tally
  count, copies, asks: int


proc drive(rng: var Rand; seconds: int; loss: float; breaks: openArray[Slice[int]]): Heard =
  ## Let band send through radio that loses such share, and is out of reach in these seconds.
  ##   Radio loses none in last few seconds, so whatever stays open there was given up.
  var
    store: Store[KEPT]
    gaps: Gaps
    recall: Recall
    next = 0'u32
    air: Bytes
    free = 0
    is_linked = false
  for ms in 0 ..< seconds * 1000:
    if ms mod MS_PACKET == 0:
      store.keep Packet(sequence: next, tick: 1_000_000 + 1000 * uint64(ms), count: 1).pack
      inc next
    var is_near = true
    for gone in breaks: is_near = is_near and ms div 1000 notin gone
    if not is_near:
      (is_linked, gaps.mask, air.len) = (false, 0'u64, 0)
      continue
    if not is_linked:
      is_linked = true
      store.rewind REWIND
    if ms < free: continue
    let share = if ms > (seconds - SECONDS_CLEAR) * 1000: 0.0 else: loss
    if air.len > 0 and rng.rand(1.0) >= share:
      let packet = air.data.toOpenArray(0, air.len - 1).unpack.get
      case result.tally.tell(packet.sequence, packet.tick)
      of Coming.Copy: inc result.copies
      else: inc result.count
      let asked = recall.recall(result.tally, float(ms))
      if asked.isSome:
        inc result.asks
        if rng.rand(1.0) >= share: gaps = asked.get.toBytes.toGaps
    air = store.close(gaps)
    if air.len == 0: air = store.take
    free = ms + MS_AIR


suite "Internal: Recalls":
  test "each packet comes, though radio loses fifth of them and link breaks for 20 seconds":
    var rng = initRand(SEED)
    for loss in [0.0, 0.02, 0.1, 0.2]:
      for breaks in [@[], @[20..29], @[15..34, 50..52, 55..57]]:
        let heard = rng.drive(120, loss, breaks)
        checkpoint $loss & " lost, breaks " & $breaks & ", lost " & $heard.tally.lost &
          ", copies " & $heard.copies & ", asks " & $heard.asks
        check heard.tally.lost == 0
        check heard.count >= 120_000 div MS_PACKET - 2
        check loss > 0 or heard.asks == 0
        check heard.copies <= 8 * breaks.len + int(float(heard.count) * loss)


  test "packets that band forgot are asked few times, and later gaps are still closed":
    var rng = initRand(SEED + 1)
    let heard = rng.drive(120, 0.05, [20..59])  # Band keeps 28 of these 40 seconds.
    checkpoint "lost " & $heard.tally.lost & ", asks " & $heard.asks
    check heard.tally.lost in 10_000 div MS_PACKET .. 14_000 div MS_PACKET
    check heard.asks < rng.drive(120, 0.05, []).asks + 30


  test "gaps are written to band and read back whole":
    for gaps in [
      Gaps(), Gaps(first: uint32.high, mask: uint64.high), Gaps(first: 77, mask: 1'u64 shl 63 or 1),
    ]:
      check gaps.toBytes.toGaps == gaps
    check Gaps(first: 0x0102_0304, mask: 5).toBytes == [4'u8, 3, 2, 1, 5, 0, 0, 0, 0, 0, 0, 0]
