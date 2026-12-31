## Hold recorder and band to every packet, over radio that loses many and over link that breaks.

{.experimental: "strictFuncs".}

import std/[algorithm, options, random, unittest]

import ../../boards/gathering
import ../../capture/[bands, recalls, stops, tallies, waits]


const
  SEED = 2130
  KEPT = 400  ## Let band keep so many packets: 28 seconds.
  MS_PACKET = 71  ## Fill packet each so many milliseconds.
  MS_AIR = 20  ## Let radio take so long for packet, one after other.
  SECONDS_CLEAR = 8  ## Let radio lose nothing at end for so long.


type World = object  #  Define band, its radio and recorder, on one clock.
  rng: Rand
  store: Store[KEPT]
  gaps: Gaps
  recall: Recall
  next: uint32  ## Hold number of next packet.
  air: Bytes  ## Hold packet that radio took and did not send yet.
  free: int  ## Hold when radio takes next one.
  is_linked: bool
  tally: Tally
  wait: Wait
  count, copies, asks: int


proc step(world: var World; ms: int; is_near: bool; loss: float) =
  ## Let one millisecond go by, on radio that loses such share of packets.
  if ms mod MS_PACKET == 0:
    world.store.keep Packet(
      sequence: world.next, tick: 1_000_000 + 1000 * uint64(ms), count: 1).pack
    inc world.next
  if not is_near:
    (world.is_linked, world.gaps.mask, world.air.len) = (false, 0'u64, 0)
    return
  if not world.is_linked:
    world.is_linked = true
    world.store.rewind REWIND
  if ms < world.free: return
  if world.air.len > 0 and world.rng.rand(1.0) >= loss:
    let
      packet = world.air.data.toOpenArray(0, world.air.len - 1).unpack.get
      tick = float(packet.tick) / 1000.0
    case world.tally.tell(packet.sequence, packet.tick)
    of Coming.Copy: inc world.copies
    of Coming.Anew:
      world.wait = initWait(float(ms), tick)
      inc world.count
    of Coming.Next:
      world.wait.add float(ms), tick
      inc world.count
    of Coming.Late, Coming.Early: inc world.count
    let asked = world.recall.recall(world.tally, float(ms))
    if asked.isSome:
      inc world.asks
      if world.rng.rand(1.0) >= loss: world.gaps = asked.get.toBytes.toGaps
  world.air = world.store.close(world.gaps)
  if world.air.len == 0: world.air = world.store.take
  world.free = ms + MS_AIR


proc drive(rng: var Rand; seconds: int; loss: float; breaks: openArray[Slice[int]]): World =
  ## Let band send through radio that loses such share, and is out of reach in these seconds.
  ##   Radio loses none in last few seconds, so whatever stays open there was given up.
  result.rng = initRand(rng.rand(1_000_000))
  for ms in 0 ..< seconds * 1000:
    var is_near = true
    for gone in breaks: is_near = is_near and ms div 1000 notin gone
    result.step ms, is_near, if ms > (seconds - SECONDS_CLEAR) * 1000: 0.0 else: loss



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


  test "recording that was stopped has all that its band held, however late that comes back":
    var
      rng = initRand(SEED + 2)
      waits: seq[int]  # Hold how long each band was there before its recording was saved.
    for (loss, most) in [(0.0, 0), (0.02, 0), (0.05, 0), (0.1, 0), (0.2, 2)]:
      var incomplete = 0
      for comes in [0, 1, 6, 15]:
        for _ in 0..<25:
          var
            world = World(rng: initRand(rng.rand(1_000_000)))
            stop: Stop
            ms = 0
          let
            stopped = 20_000
            back = stopped + 1000 * comes
            newest = proc(): uint32 = uint32(stopped div MS_PACKET)
          while true:
            world.step ms, ms < stopped - 8000 or ms >= back, loss
            let is_live = world.is_linked and world.wait.isLive(float(ms))
            if ms >= stopped and ms mod 100 == 0 and
                not stop.isHeld(world.tally, is_live, is_asked = true, float(ms)): break
            check ms < 120_000
            inc ms
          waits.add ms - back
          let gaps = world.tally.gaps(0)
          if gaps.mask != 0 and gaps.first <= newest(): inc incomplete
          check world.tally.latest >= newest()
      checkpoint "loss " & $loss & ", " & $incomplete & " of 100 lack packet"
      check incomplete <= most
    waits.sort
    checkpoint "band was there for " & $waits[250] & " ms, and " & $waits[^1] & " at most"
    check waits[250] < 6000 and waits[^1] < 30_000


  test "recorder waits for no band that is there, and gives up gaps that band forgot":
    var
      tally: Tally
      stop: Stop
    for i in [0'u32, 1, 2]: discard tally.tell(i, 1_000_000 + 70_000 * uint64(i))
    check not stop.isHeld(tally, is_live = true, is_asked = true, 0)
    discard tally.tell(5, 1_350_000)
    check not stop.isHeld(tally, is_live = false, is_asked = true, 5000)  # It is done for good.
    # Gap that opens once band had caught up is no part of recording.
    stop = Stop()
    check stop.isHeld(tally, is_live = true, is_asked = true, 0)
    for i in [3'u32, 4, 8]: discard tally.tell(i, 1_000_000 + 70_000 * uint64(i))
    check tally.gaps(0).first == 6 and not stop.isHeld(tally, is_live = true, is_asked = true, 9)
    for (is_asked, first) in [(true, MS_GAPS), (false, 0.0)]:
      # Band that closes no gaps is asked for none, and other one may have forgotten them.
      stop = Stop()
      check stop.isHeld(tally, is_live = false, is_asked, 0)
      check stop.isHeld(tally, is_live = false, is_asked, MS_AWAY - 1)
      if is_asked: check stop.isHeld(tally, is_live = true, is_asked, MS_AWAY - 1 + first - 1)
      check not stop.isHeld(tally, is_live = true, is_asked, MS_AWAY - 1 + 2 * first)
    # Band that never comes back holds nothing of recording any more.
    stop = Stop()
    check stop.isHeld(tally, is_live = false, is_asked = true, 100)
    check not stop.isHeld(tally, is_live = false, is_asked = true, 100 + MS_AWAY)


  test "gaps are written to band and read back whole":
    for gaps in [
      Gaps(), Gaps(first: uint32.high, mask: uint64.high), Gaps(first: 77, mask: 1'u64 shl 63 or 1),
    ]:
      check gaps.toBytes.toGaps == gaps
    check Gaps(first: 0x0102_0304, mask: 5).toBytes == [4'u8, 3, 2, 1, 5, 0, 0, 0, 0, 0, 0, 0]
