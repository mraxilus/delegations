## Hold phone to its bands through all that link does to them, on clock that suite moves.
##   Band here is code of band itself, where it needs no board: what it keeps, sends and takes.
##   Phone is stand-in that answers as Android does: one question at time, each after while.

{.experimental: "strictFuncs".}

import std/[options, random, unittest]

import ../../boards/gathering
import ../../capture/[bands, packets, pieces, tallies, updates]
import ../../phone/links


const
  SEED = 2141
  STRIDE = 5  ## Move clock by so many milliseconds.
  PACKETS_KEPT = 400  ## Let band keep so many packets: 28 seconds.
  MS_PACKET = 71  ## Fill packet each so many milliseconds.
  ALL = {Thing.Packets, Thing.Limb, Thing.Rest, Thing.Health, Thing.Missing, Thing.Update,
         Thing.Updated}
  ROOM = 480 * 1024'u32  ## Give band room for so many bytes of program.
  WISH_USUAL = Wish(limb: Limb.LeadWristLeft, minutes: 120, is_on: true)


type
  World = object  ## Define band, air and phone between them.
    rng: Rand
    store: Store[PACKETS_KEPT]
    next: uint32  ## Hold number of next packet.
    ms_woke, ms_free: int
    gaps: Gaps
    program: int  ## Hold number of program that band runs.
    progress: Progress
    answer: Standing  ## Hold what band tells of head that came last.
    kept: seq[byte]  ## Hold what came of new program.
    limb: Limb
    minutes: int
    offers: set[Thing]
    is_near, is_mute, is_linked, is_listened: bool
    loss: float  ## Hold which share of packets radio loses.
    ms_answer: int  ## Answer after so long.
    waits: seq[tuple[ms: int, errand: Errand]]  ## Hold what phone was asked and has not answered.
    asked: seq[Errand]  ## Hold each thing that phone was asked.
    clashes: int  ## Count questions that came while other was open.
    came: seq[uint32]  ## Hold number of each new packet that phone took.
    ms_linked: int  ## Count how long band was heard.


proc initWorld(seed: int): World =
  ## Lay band beside phone, with nothing said yet.
  World(rng: initRand(seed), program: 6, offers: ALL, is_near: true, ms_answer: 40)


proc wake(world: var World, ms: int) =
  ## Start band anew, as its button does.
  world.store = Store[PACKETS_KEPT]()
  (world.next, world.ms_woke) = (0'u32, ms)
  (world.is_linked, world.is_listened) = (false, false)
  (world.limb, world.minutes) = (Limb.None, 0)
  world.progress = Progress()
  world.gaps = Gaps()


proc answer(world: var World; link: var Link; errand: Errand; ms: int) =
  ## Let phone answer what it was asked, with what band says to it.
  let now = float(ms)
  case errand.order
  of Order.None, Order.Cut, Order.Close: discard
  of Order.Open, Order.Await:
    if world.is_near and not world.is_linked:
      world.is_linked = true
      link.stood now
    elif errand.order == Order.Open: link.broke now
    else: world.waits.add (ms + 100, errand)
  of Order.Hurry: link.sized
  of Order.Find: link.found world.offers, now
  of Order.Weigh: link.weighed -60
  of Order.Listen:
    world.store.rewind REWIND
    world.is_listened = true
    link.answered errand.thing, true, [], now
  of Order.Write:
    case errand.thing
    of Thing.Limb: world.limb = Limb(errand.bytes[0])
    of Thing.Rest: world.minutes = int(errand.bytes[0]) + 256 * int(errand.bytes[1])
    of Thing.Missing:
      var bytes: array[BYTES_GAPS, uint8]
      for i, value in errand.bytes: bytes[i] = value
      world.gaps = bytes.toGaps
    of Thing.Update:
      world.answer = Standing.None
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
          world.progress.standing = if is_same: Standing.Whole else: Standing.Broken
      of updates.Act.None: discard
    of Thing.None, Thing.Packets, Thing.Health, Thing.Updated, Thing.Loudness: discard
    link.answered errand.thing, true, [], now
  of Order.Read:
    let standing =
      if world.answer == Standing.Refused: Standing.Refused else: world.progress.standing
    var bytes = @[uint8(ord(standing))]
    for shift in countup(0, 24, 8): bytes.add uint8((world.progress.next shr shift) and 0xFF)
    link.answered errand.thing, true, bytes, now
    if world.progress.standing == Standing.Whole:
      # Band puts program in place, and starts anew with it.
      world.program = int(world.progress.head.program)
      world.wake ms
      link.broke now


proc drive(
  world: var World;
  link: var Link;
  span: Slice[int];
  program: openArray[byte] = [];
  wish = WISH_USUAL
) =
  ## Let time go from one millisecond to other.
  for ms in countup(span.a, span.b, STRIDE):
    let now = float(ms)
    if (ms - world.ms_woke) mod MS_PACKET < STRIDE:
      world.store.keep Packet(
        sequence: world.next, tick: 1_000_000 + 1000 * uint64(ms - world.ms_woke), count: 1,
        model: Model.NanoFirst, program: uint32(world.program)).pack
      inc world.next

    # Break link that went out of reach, and forget what was asked over it.
    if world.is_linked and not world.is_near:
      (world.is_linked, world.is_listened) = (false, false)
      world.waits.setLen 0
      link.broke now

    # Let band send one packet at time.
    if world.is_listened and not world.is_mute:
      world.ms_linked += STRIDE
      if ms >= world.ms_free:
        var packed = world.store.close(world.gaps)
        if packed.len == 0: packed = world.store.take
        if packed.len > 0:
          world.ms_free = ms + 20
          if world.rng.rand(1.0) >= world.loss:
            let packet = link.heard(now, packed.data.toOpenArray(0, packed.len - 1))
            if packet.coming notin {Coming.Copy, Coming.Early}:
              world.came.add packet.packet.get.sequence

    # Let phone answer, and ask it for next thing.
    if world.waits.len > 0 and ms >= world.waits[0].ms and
        (not world.is_mute or world.waits[0].errand.order in {Order.Open, Order.Await}):
      let errand = world.waits[0].errand
      world.waits.delete 0
      world.answer link, errand, ms
    let errand = link.next(wish, program, now)
    if errand.order == Order.None: continue
    world.asked.add errand
    if errand.order in {Order.Cut, Order.Close}:
      world.waits.setLen 0
      let was_linked = world.is_linked
      (world.is_linked, world.is_listened) = (false, false)
      if errand.order == Order.Cut and was_linked and not world.is_mute: link.broke now
    else:
      if world.waits.len > 0: inc world.clashes
      world.waits.add (ms + world.ms_answer, errand)


proc count(world: World; order: Order; thing = Thing.None): int =
  ## Count how often phone was asked this.
  for errand in world.asked:
    if errand.order == order and (thing == Thing.None or errand.thing == thing): inc result


suite "Internal: Links":
  test "each packet comes, however often band leaves, and phone is asked one thing at time":
    var rng = initRand(SEED)
    for _ in 0..<6:
      var
        world = initWorld(rng.rand(1_000_000))
        link = initLink(0)
        ms = 0
      world.loss = 0.1
      for _ in 0..<8:
        world.is_near = true
        let near = rng.rand(20_000..60_000)
        world.drive link, ms..ms + near
        ms += near + STRIDE
        world.is_near = false
        let far = rng.rand(500..20_000)
        world.drive link, ms..ms + far
        ms += far + STRIDE
      (world.is_near, world.loss) = (true, 0.0)
      world.drive link, ms..ms + 30_000
      check link.isLinked and link.isCaughtUp(float(ms + 30_000)) and link.breaks == 8
      check link.tally.lost == 0 and not link.isGapped and world.came.len >= int(world.next) - 2
      check world.clashes == 0


  test "band hears its limb and its hours before it sends, and once more where they change":
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.drive link, 0..1000
    check link.isLinked and world.limb == WISH_USUAL.limb and world.minutes == WISH_USUAL.minutes
    var listens = -1
    for i, errand in world.asked:
      if errand.order == Order.Listen: listens = i
    check world.asked[listens-2].thing == Thing.Limb and world.asked[listens-1].thing == Thing.Rest
    world.drive link, 1005..60_000
    check world.count(Order.Write, Thing.Limb) == 1 and world.count(Order.Write, Thing.Rest) == 1
    let other = Wish(limb: Limb.FollowWristRight, minutes: 480, is_on: true)
    world.drive link, 60_005..62_000, wish = other
    check world.limb == other.limb and world.minutes == other.minutes
    # Band that woke anew knows neither.
    world.is_near = false
    world.drive link, 62_005..63_000, wish = other
    world.wake 63_000
    world.is_near = true
    world.drive link, 63_005..70_000, wish = other
    check world.limb == other.limb and world.minutes == other.minutes and link.isLinked


  test "question with no answer costs link only where band is silent too":
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.drive link, 0..10_000
    world.ms_answer = 25_000  # Band sends on, and phone gets no answer meanwhile.
    world.drive link, 10_005..30_000
    check link.isLinked and link.breaks == 0
    world.ms_answer = 40
    world.drive link, 30_005..60_000
    check link.isLinked and link.breaks == 0
    world.is_mute = true
    world.drive link, 60_005..70_000
    check link.breaks == 1 and world.count(Order.Cut) == 1
    world.is_mute = false
    world.drive link, 70_005..90_000
    check link.isLinked and link.tally.lost == 0


  test "band that never came is given up, and one that came once is looked for all night":
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.is_near = false
    world.drive link, 0..60_000
    check link.step == Step.Lost and world.count(Order.Open) == 1
    world = initWorld(SEED)
    link = initLink(0)
    world.drive link, 0..10_000
    world.is_near = false
    world.drive link, 10_005..3_600_000
    # Quick try once, and then one that waits, so that nothing runs for hours.
    check link.step == Step.Opening and world.count(Order.Open) == 2
    check world.count(Order.Await) == 1 and world.asked.len < 40
    world.is_near = true
    world.drive link, 3_600_005..3_640_000
    check link.isLinked and link.isCaughtUp(3_640_000)


  test "thing that is no band is given up, and phone with no Bluetooth is asked for nothing":
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.offers = {}
    world.drive link, 0..60_000
    check link.step == Step.Lost
    world = initWorld(SEED)
    link = initLink(0)
    world.drive link, 0..60_000, wish = Wish()
    check world.asked.len == 0
    world.drive link, 60_005..70_000
    check link.isLinked


  test "older program of band is linked with what it offers":
    for offers in [{Thing.Packets}, {Thing.Packets, Thing.Limb},
                   ALL - {Thing.Missing, Thing.Update, Thing.Updated}]:
      var
        world = initWorld(SEED)
        link = initLink(0)
      world.offers = offers
      world.loss = 0.1
      world.drive link, 0..60_000
      check link.isLinked and link.breaks == 0 and not link.isGapped and link.tally.lost > 0
      for errand in world.asked: check errand.thing in offers + {Thing.None, Thing.Loudness}


  test "new program goes on over links that break, and band then runs it":
    var
      world = initWorld(SEED)
      link = initLink(0)
      program = newSeq[byte](60_000)
    for value in program.mitems: value = byte(world.rng.rand(255))
    let head = Head(
      model: Model.NanoFirst, program: 7, length: uint32(program.len), checksum: program.checksum)
    # Band was started too long ago, so person has to press its button.
    world.drive link, 0..150_000
    link.renewal.want head
    world.drive link, 150_005..160_000, program
    check link.renewal.stage == Stage.Refused and link.isLinked and world.program == 6
    world.wake 160_000
    link.broke 160_000
    world.drive link, 160_005..163_000, program
    check link.renewal.stage == Stage.Sending and link.renewal.place > 0
    let before = link.renewal.place
    world.is_near = false
    world.drive link, 163_005..165_000, program
    world.is_near = true
    world.drive link, 165_005..165_500, program
    check link.renewal.place >= before - BYTES_PIECE  # It goes on, and never starts over.
    world.drive link, 165_505..200_000, program
    check world.program == 7 and world.kept == program and link.program == 7
    check link.renewal.stage == Stage.Whole and link.isLinked and world.clashes == 0
