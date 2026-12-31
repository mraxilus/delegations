## Stand in for band, air and phone between them, on clock that suite moves.
##   Band is code of band itself where it needs no board: what it keeps, sends and takes.
##   Phone answers as Android does: one question at time, each after while.

{.experimental: "strictFuncs".}

import std/[options, random]

import ../boards/gathering
import ../capture/[bands, packets, pieces, updates]
import ../phone/links
from ../phone/cores import Event


const
  STRIDE* = 5  ## Move clock by so many milliseconds.
  PACKETS_KEPT = 400  ## Let band keep so many packets: 28 seconds.
  MS_PACKET = 71  ## Fill packet each so many milliseconds.
  MS_AIR = 20  ## Let radio take so long for packet.
  ROOM = 480 * 1024'u32  ## Give band room for so many bytes of program.
  OFFERS_ALL* = {Thing.Packets, Thing.Limb, Thing.Rest, Thing.Health, Thing.Missing, Thing.Update,
                 Thing.Updated}
    ## List what newest program of band offers.


type
  Told* = object  ## Define one thing that phone says happened.
    event*: Event
    thing*: Thing
    number*: int
    bytes*: seq[byte]

  World* = object  ## Define band, air and phone between them.
    rng*: Rand
    program*: int  ## Hold number of program that band runs.
    kept*: seq[byte]  ## Hold what came of new program.
    limb*: Limb
    minutes*: int
    offers*: set[Thing]
    is_near*, is_mute*: bool
    loss*: float  ## Hold which share of packets radio loses.
    ms_answer*: int  ## Answer after so long.
    asked*: seq[Errand]  ## Hold each thing that phone was asked.
    clashes*: int  ## Count questions that came while other was open.
    next*: uint32  ## Hold number of next packet.
    store: Store[PACKETS_KEPT]
    ms_woke, ms_free: int
    gaps: Gaps
    progress: Progress
    answer: Standing  ## Hold what band tells of head that came last.
    is_linked, is_listened: bool
    waits: seq[tuple[ms: int, errand: Errand]]  ## Hold what phone has not answered.


proc initWorld*(seed: int): World =
  ## Lay band beside phone, with nothing said yet.
  World(rng: initRand(seed), program: 6, offers: OFFERS_ALL, is_near: true, ms_answer: 40)


proc wake*(world: var World, ms: int): Told =
  ## Start band anew, as its button does, which breaks its link.
  world.store = Store[PACKETS_KEPT]()
  (world.next, world.ms_woke) = (0'u32, ms)
  (world.is_linked, world.is_listened) = (false, false)
  (world.limb, world.minutes) = (Limb.None, 0)
  (world.progress, world.gaps) = (Progress(), Gaps())
  Told(event: Event.Broke)


proc write(world: var World; ms: int; errand: Errand) =
  ## Let band take what phone writes to it.
  case errand.thing
  of Thing.Limb: world.limb = Limb(errand.bytes[0])
  of Thing.Rest: world.minutes = int(errand.bytes[0]) + 256 * int(errand.bytes[1])
  of Thing.Missing:
    var bytes: array[BYTES_GAPS, uint8]
    for i, value in errand.bytes: bytes[i] = value
    world.gaps = bytes.toGaps
  of Thing.Update:
    world.answer = updates.Standing.None
    case updates.Act(errand.bytes[0])
    of updates.Act.Begin:
      world.answer = world.progress.begin(
        errand.bytes[1..^1].toHead.get, Model.NanoFirst, uint32(world.program), ROOM,
        is_open = ms - world.ms_woke < 120_000)
      if world.progress.next == 0: world.kept.setLen 0
    of updates.Act.Piece:
      let count = uint32(errand.bytes.len - 5)
      if world.progress.take(errand.bytes.toNumber(1), count): world.kept.add errand.bytes[5..^1]
    of updates.Act.End:
      if world.progress.isWhole:
        let is_same = world.kept.checksum == world.progress.head.checksum
        world.progress.standing =
          if is_same: updates.Standing.Whole else: updates.Standing.Broken
    of updates.Act.None: discard
  of Thing.None, Thing.Packets, Thing.Health, Thing.Updated, Thing.Loudness: discard


proc answered(world: var World; ms: int; errand: Errand): seq[Told] =
  ## Let phone answer what it was asked, with what band says to it.
  case errand.order
  of Order.None, Order.Cut, Order.Close: discard
  of Order.Open, Order.Await:
    if world.is_near and not world.is_linked:
      world.is_linked = true
      result.add Told(event: Event.Stood)
    elif errand.order == Order.Open: result.add Told(event: Event.Broke)
    else: world.waits.add (ms + 100, errand)
  of Order.Hurry: result.add Told(event: Event.Sized)
  of Order.Find:
    var bytes: seq[byte]
    for thing in world.offers: bytes.add byte(ord(thing))
    result.add Told(event: Event.Found, bytes: bytes)
  of Order.Weigh: result.add Told(event: Event.Weighed, number: -60)
  of Order.Listen:
    world.store.rewind REWIND
    world.is_listened = true
    result.add Told(event: Event.Answered, thing: errand.thing)
  of Order.Write:
    world.write ms, errand
    result.add Told(event: Event.Answered, thing: errand.thing)
  of Order.Read:
    let standing =
      if world.answer == updates.Standing.Refused: world.answer else: world.progress.standing
    var bytes = @[uint8(ord(standing))]
    for shift in countup(0, 24, 8): bytes.add uint8((world.progress.next shr shift) and 0xFF)
    result.add Told(event: Event.Answered, thing: errand.thing, bytes: bytes)
    if world.progress.standing == updates.Standing.Whole:
      # Band puts program in place, and starts anew with it.
      world.program = int(world.progress.head.program)
      result.add world.wake(ms)


proc step*(world: var World, ms: int): seq[Told] =
  ## Let stride of time go by, and get what phone hears of it.
  if (ms - world.ms_woke) mod MS_PACKET < STRIDE:
    world.store.keep Packet(
      sequence: world.next, tick: 1_000_000 + 1000 * uint64(ms - world.ms_woke), count: 1,
      model: Model.NanoFirst, program: uint32(world.program)).pack
    inc world.next

  # Break link that went out of reach, and forget what was asked over it.
  if world.is_linked and not world.is_near:
    (world.is_linked, world.is_listened) = (false, false)
    world.waits.setLen 0
    result.add Told(event: Event.Broke)

  # Let band send one packet at time.
  if world.is_listened and not world.is_mute and ms >= world.ms_free:
    var packed = world.store.close(world.gaps)
    if packed.len == 0: packed = world.store.take
    if packed.len > 0:
      world.ms_free = ms + MS_AIR
      if world.rng.rand(1.0) >= world.loss:
        result.add Told(event: Event.Came, bytes: @(packed.data.toOpenArray(0, packed.len - 1)))

  # Let phone answer, unless band has gone silent.
  if world.waits.len > 0 and ms >= world.waits[0].ms and
      (not world.is_mute or world.waits[0].errand.order in {Order.Open, Order.Await}):
    let errand = world.waits[0].errand
    world.waits.delete 0
    result.add world.answered(ms, errand)


proc take*(world: var World; ms: int; errand: Errand): seq[Told] =
  ## Ask phone for one thing, and get what it says at once.
  if errand.order == Order.None: return
  world.asked.add errand
  if errand.order in {Order.Cut, Order.Close}:
    world.waits.setLen 0
    let was_linked = world.is_linked
    (world.is_linked, world.is_listened) = (false, false)
    if errand.order == Order.Cut and was_linked and not world.is_mute:
      result.add Told(event: Event.Broke)
  else:
    if world.waits.len > 0: inc world.clashes
    world.waits.add (ms + world.ms_answer, errand)


proc count*(world: World; order: Order; thing = Thing.None): int =
  ## Count how often phone was asked this.
  for errand in world.asked:
    if errand.order == order and (thing == Thing.None or errand.thing == thing): inc result
