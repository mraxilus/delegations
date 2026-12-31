## Stand in for bands, for air and for phone round core of app, on clock that somebody moves.
##
##   |-------------|--------------------------------------------------------------------|
##   | Code        | Meaning                                                            |
##   |-------------|--------------------------------------------------------------------|
##   | World       | one band, and air between it and phone                             |
##   | House       | phone with app on it, its disk, and bands round it                 |
##   | `night.run` | let so many seconds go by, on page that stands in for app          |
##   |-------------|--------------------------------------------------------------------|
##
##   Band is code of band itself where it needs no board: what it reads, keeps, sends and takes.
##   Phone answers as Android does: one question at time, each after while.
##   Suites drive this in C, and drive of page has it in browser, round same core.
##     So page is held to app that really decides, and only Android is made up.

{.experimental: "strictFuncs".}

import std/[options, random, tables]

import ./cores
import ../boards/gathering
import ../capture/[bands, bundles, packets, pieces, slots]
from ../capture/updates as updates import MS_LAST, Progress, begin, isWhole, take, toHead, toNumber
from ../recorder/stand_ins as recorder import level, reading
when defined(js):
  import std/strutils
  import ../capture/forms


export links, tables


const
  STRIDE* = 1000 div RATE  ## Move clock by so many milliseconds: one reading of band.
  PACKETS_KEPT = 400  ## Let band keep so many packets: 28 seconds.
  MS_AIR = 20  ## Let radio take so long for packet.
  MS_STARVED = 330
    ## Let it take so long beside full search: real one brought three packets each second at worst.
  MS_GOING = 2500
    ## Let phone take so long to end link that it cut, though it says at once that it did.
    ##   Real one took 0.4 to 2.5 seconds, seven times of eight.
  OFFERS_ALL* = {Thing.Packets, Thing.Limb, Thing.Rest, Thing.Health, Thing.Missing, Thing.Update,
                 Thing.Updated}
    ## List what newest program of band offers.


type
  Told* = object  ## Define one thing that phone says happened.
    event*: Event
    thing*: Thing
    number*: int
    bytes*: seq[byte]

  World* = object  ## Define band, and air between it and phone.
    place*: int  ## Hold which stand-in of recorder says what band reads.
    rng*: Rand
    program*: int  ## Hold number of program that band runs.
    slot*: Slot  ## Hold where it runs from.
    is_flawed*: bool  ## Let each new program break, so that old one comes back.
    kept*: seq[byte]  ## Hold what came of new program.
    limb*: Limb
    minutes*: int
    offers*: set[Thing]
    is_near*, is_mute*: bool
    cuts*: int  ## Count links, from next one on, over which each packet comes cut.
    loss*: float  ## Hold which share of packets radio loses.
    ms_answer*: int  ## Answer after so long.
    is_starved*: bool  ## Let phone look for bands with its whole radio meanwhile.
    starved*: int  ## Count strides in which it did so beside link, or beside try for one.
    loud*: int  ## Hold how strongly phone hears band, in decibels to milliwatt.
    asked*: seq[Errand]  ## Hold each thing that phone was asked.
    clashes*: int  ## Count questions that came while other was open.
    next*: uint32  ## Hold number of next packet.
    store: Store[PACKETS_KEPT]
    ms_woke, ms_free: int
    ms_cut: int  ## Hold when phone last cut link itself.
    ms_dying*: int  ## Let link that is made too soon after that stand so long, with nobody on it.
    ms_dead: int  ## Hold when link ends that nobody is on, or nought.
    dead*: int  ## Count such links.
    number: int  ## Count readings since band woke.
    micros_first: int  ## Hold tick of first reading; no board takes same time twice to start.
    gathering: Gathering
    gaps: Gaps
    progress: Progress
    ms_whole: int  ## Hold when new program was all there and right.
    answer: updates.Standing  ## Hold what band tells of head that came last.
    is_linked, is_listened, is_whole: bool
    waits: seq[tuple[ms: int, errand: Errand]]  ## Hold what phone has not answered.


proc initWorld*(seed: int): World =
  ## Lay band beside phone, with nothing said yet.
  World(
    rng: initRand(seed), program: PROGRAM_BAND, offers: OFFERS_ALL, is_near: true, ms_answer: 40,
    ms_dying: 1500, loud: -60, micros_first: 1_000_000)


proc wake*(world: var World, ms: int): Told =
  ## Start band anew, as its button does, which breaks its link.
  world.store = Store[PACKETS_KEPT]()
  world.gathering = Gathering()
  (world.next, world.number, world.ms_woke) = (0'u32, 0, ms)
  world.micros_first = 1_000_000 + world.rng.rand(10_000)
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
        world.ms_whole = ms
    of updates.Act.None: discard
  of Thing.None, Thing.Packets, Thing.Health, Thing.Updated, Thing.Loudness: discard


proc answered(world: var World; ms: int; errand: Errand): seq[Told] =
  ## Let phone answer what it was asked, with what band says to it.
  case errand.order
  of Order.None, Order.Cut, Order.Close: discard
  of Order.Open, Order.Await:
    if world.is_near and world.ms_cut > 0 and ms - world.ms_cut < MS_GOING:
      world.ms_dead = ms + world.ms_dying
      inc world.dead
      result.add Told(event: Event.Stood)
    elif world.is_near and not world.is_linked:
      world.is_linked = true
      if world.cuts > 0: dec world.cuts
      world.is_whole = world.cuts == 0
      result.add Told(event: Event.Stood)
    elif errand.order == Order.Open: result.add Told(event: Event.Broke)
    else: world.waits.add (ms + 100, errand)
  of Order.Hurry: result.add Told(event: Event.Sized)
  of Order.Find:
    var bytes: seq[byte]
    for thing in world.offers: bytes.add byte(ord(thing))
    result.add Told(event: Event.Found, bytes: bytes)
  of Order.Weigh: result.add Told(event: Event.Weighed, number: world.loud)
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
    bytes.add uint8(ord(world.slot.other))
    result.add Told(event: Event.Answered, thing: errand.thing, bytes: bytes)


proc step*(world: var World, ms: int): seq[Told] =
  ## Let stride of time go by, and get what phone hears of it.
  let micros = uint32(world.micros_first + 1000 * STRIDE * world.number)
  (world.gathering.model, world.gathering.program) = (Model.NanoFirst, uint32(world.program))
  if world.number mod 2 == 0: world.gathering.add world.place.level(world.number div 2), micros
  let filled = world.gathering.add(world.place.reading(world.number), micros)
  inc world.number
  if filled.len > 0:
    world.store.keep filled
    inc world.next

  # Break link that went out of reach, and forget what was asked over it.
  if world.is_linked and not world.is_near:
    (world.is_linked, world.is_listened) = (false, false)
    world.waits.setLen 0
    result.add Told(event: Event.Broke)

  # End link that nobody is on.
  if world.ms_dead > 0 and ms >= world.ms_dead:
    world.ms_dead = 0
    world.waits.setLen 0
    result.add Told(event: Event.Broke)

  # Start band anew from other slot, whether anybody read that its program is right or not.
  if world.progress.standing == updates.Standing.Whole and ms - world.ms_whole > int(MS_LAST):
    if not world.is_flawed:
      world.program = int(world.progress.head.program)
      world.slot = world.slot.other
    let was_linked = world.is_linked
    if was_linked: world.waits.setLen 0
    let told = world.wake(ms)
    if was_linked: result.add told

  # Let band send one packet at time.
  if world.is_listened and not world.is_mute and ms >= world.ms_free:
    var packed = world.store.close(world.gaps)
    if packed.len == 0: packed = world.store.take
    if packed.len > 0:
      world.ms_free = ms + (if world.is_starved: MS_STARVED else: MS_AIR)
      if world.rng.rand(1.0) >= world.loss:
        let len = if world.is_whole: packed.len else: 20
        result.add Told(event: Event.Came, bytes: @(packed.data.toOpenArray(0, len - 1)))

  # Let phone answer, unless band has gone silent.
  #   Android itself answers what it can over dead link: size of messages, and what band offers.
  if world.waits.len > 0 and ms >= world.waits[0].ms and
      (world.ms_dead == 0 or world.waits[0].errand.order in {Order.Hurry, Order.Find}) and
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
    let was_dead = world.ms_dead > 0
    if was_linked or was_dead: world.ms_cut = ms
    world.ms_dead = 0
    if errand.order == Order.Cut and (was_dead or was_linked and not world.is_mute):
      result.add Told(event: Event.Broke)
  else:
    if world.waits.len > 0: inc world.clashes
    world.waits.add (ms + world.ms_answer, errand)


proc drop*(world: var World) = world.waits.setLen 0
  ## Forget what phone was asked, and say nothing, as Android does as its Bluetooth goes off.


func isTried*(world: World): bool =
  ## Say whether link stands, or phone tries for one.
  if world.is_linked: return true
  for wait in world.waits:
    if wait.errand.order in {Order.Open, Order.Await}: return true


proc count*(world: World; order: Order; thing = Thing.None): int =
  ## Count how often phone was asked this.
  for errand in world.asked:
    if errand.order == order and (thing == Thing.None or errand.thing == thing): inc result



#[ Phone ]#

const
  BYTES_FULL = 7  ## Let disk that is full take so many bytes at time.
  MILLIS* = 1_798_754_400_000'u64  ## Start at so many milliseconds since 1970.
  NAME_NIGHT* = "dance 2026-12-31 22.00.00"
  ADDRESSES* = [
    "D0:00:00:00:00:01", "D0:00:00:00:00:02", "D0:00:00:00:00:03", "D0:00:00:00:00:04"]
    ## Name bands as their radio does.


func constructSound(): seq[int16] {.compileTime.} =
  ## Build tenth of second of quiet hum, which microphone of stand-in hears all night.
  for i in 0 ..< RATE_SOUND div 10: result.add int16((i mod 100 - 50) * 20)

const
  SOUND = constructSound()
  SILENCE = newSeq[int16](RATE_SOUND div 10)


type House* = object  #  Define phone with its app, its disk, and bands round it.
  core*: Core
  worlds*: seq[World]
  ms*: int
  duties*: seq[Duty]  ## Hold each thing that app asked of phone itself.
  disk*: Table[string, seq[byte]]
  is_serving*: bool  ## Say that phone runs recording on.
  is_full*: bool  ## Let disk refuse all but few bytes at time.
  is_apart*: bool  ## Leave what waits for disk to suite, which has real one.
  is_muted*: bool  ## Let microphone give nought alone, as Android does while other app has it.
  is_camera: bool
  is_searching: bool  ## Say that phone looks for bands with its whole radio.


func at*(house: House): uint64 = uint64(house.ms) * 1_000_000
  ## Get moment of phone.


func initBundle*(count: int, number: uint32): Bundle =
  ## Make up program of so many bytes, whose image for each slot differs.
  var images: array[Slot, seq[byte]]
  for slot in Slot:
    for i in 0..<count: images[slot].add byte((i + ord(slot)) mod 251)
  images.initBundle(number)


proc initHouse*(count: int; settings = Settings(); bundle = Bundle()): House =
  ## Lay so many bands beside phone, and start app.
  result = House(core: initCore(bundle, settings), ms: 1000)
  for i in 0..<count:
    result.worlds.add initWorld(i + 1)
    result.worlds[i].place = i
  result.core.tell result.at, Event.Radio, "", Thing.None, 1, []


proc want*(house: var House; want: Want; address = ""; number = 0): Sight {.discardable.} =
  ## Ask something of app, as person does by page.
  house.core.ask(house.at, Ask(want: want, address: address, number: number))


proc tell*(house: var House; event: Event; number = 0; text = "") =
  ## Tell app what happened to phone itself.
  house.core.tell house.at, event, "", Thing.None, number, text.toOpenArrayByte(0, text.high)


proc serve(house: var House, duty: Duty) =
  ## Do what app asks of phone itself, as Kotlin does.
  house.duties.add duty
  case duty
  of Duty.Serve:
    house.is_serving = true
    house.core.begin house.at, MILLIS + uint64(house.ms), NAME_NIGHT
  of Duty.Release: house.is_serving = false
  of Duty.Film:
    house.is_camera = true
    house.tell Event.Filming, 1
    discard house.core.night.get.film(is_new = true, turn = 90, held = 0)
  of Duty.Cut, Duty.Hush:
    if house.is_camera: house.tell Event.Filming, 0
    house.is_camera = false
  of Duty.Measure:
    house.tell Event.Battery, 80
    house.tell Event.Room, 20_000
  of Duty.Search: house.is_searching = true
  of Duty.Cease: house.is_searching = false
  of Duty.None, Duty.Widen, Duty.Narrow, Duty.SearchBeside, Duty.Copy: discard


proc store(house: var House) =
  ## Let disk take what waits for it, and say once it has all, as `disks` does.
  if house.core.night.isNone: return
  var is_whole = true
  for i in 0..house.core.night.get.files.high:
    template file: untyped = house.core.night.get.files[i]
      ## Alias file of recording.
    var bytes: seq[byte]
    swap(bytes, file.bytes)
    let taken = if house.is_full: min(BYTES_FULL, bytes.len) else: bytes.len
    house.disk.mgetOrPut(file.name, @[]).add bytes.toOpenArray(0, taken - 1)
    house.core.count taken
    is_whole = is_whole and file.is_closed and taken == bytes.len
    if taken < bytes.len: house.core.giveBack file.name, bytes.toOpenArray(taken, bytes.high)
  house.core.stored house.at, (if house.is_full: "No space left on device" else: ""), true
  if is_whole or house.core.isRefused(house.at): house.core.saved house.at


proc run*(house: var House, seconds: float) =
  ## Let so much time go by for bands and for phone.
  for _ in 0 ..< int(seconds * 1000.0) div STRIDE:
    house.ms += STRIDE
    for i in 0..house.worlds.high:
      # Band calls out while nobody is linked to it, and search hears that.
      if house.ms mod 500 < STRIDE and house.worlds[i].is_near:
        let name = "Dance band 000" & $i
        house.core.tell house.at, Event.Seen, ADDRESSES[i], Thing.Packets, -60,
          name.toOpenArrayByte(0, name.high)
      house.worlds[i].is_starved = house.is_searching
      if house.is_searching and house.worlds[i].isTried: inc house.worlds[i].starved
      for told in house.worlds[i].step(house.ms):
        house.core.tell house.at, told.event, ADDRESSES[i], told.thing, told.number, told.bytes
    if house.is_serving and house.core.phase == Phase.Recording and house.ms mod 100 < STRIDE:
      house.core.night.get.hear(if house.is_muted: SILENCE else: SOUND)
    while true:
      let bytes = house.core.next(house.at)
      if bytes.len == 0: break
      if bytes[0] == 1:
        house.serve Duty(bytes[1])
        continue
      let
        address = bytes[3..19].toText
        errand = Errand(order: Order(bytes[1]), thing: Thing(bytes[2]), bytes: bytes[20..^1])
        i = ADDRESSES.find(address)
      for told in house.worlds[i].take(house.ms, errand):
        house.core.tell house.at, told.event, address, told.thing, told.number, told.bytes
    if house.ms mod 1000 < STRIDE and not house.is_apart: house.store



#[ Page ]#

when defined(js):
  const BYTES_PROGRAM = 30_000  ## Bring program of so many bytes for bands: update takes seconds.

  var HOUSE_PAGE: House  ## Hold phone, which page and test both reach.


  proc expose(
    ask: proc(line: cstring): cstring; run: proc(seconds: float);
    near: proc(band: int; is_near: bool); press: proc(band: int); lose: proc(share: float);
    trouble: proc(notice, detail: cstring); radio, mute: proc(is_on: bool); unplace: proc();
    sizes: proc(): seq[cstring]
  ) {.importjs: """
((ask, run, near, press, lose, trouble, radio, mute, unplace, sizes) => {
  window.phone = { ask };
  window.night = { run, near, press, lose, trouble, radio, mute, unplace, sizes };
})(#, #, #, #, #, #, #, #, #, #)""".}
    ## Put stand-in where page looks for phone, and give test its handles.


  proc main() =
    ## Lay four bands beside phone, and let page and test reach them.
    HOUSE_PAGE = initHouse(4, bundle = initBundle(BYTES_PROGRAM, PROGRAM_BAND + 1))
    expose(
      proc(line: cstring): cstring =
        let ask = line.toBytes.toThing(Ask).get(Ask())
        HOUSE_PAGE.core.ask(HOUSE_PAGE.at, ask).toForm.toLine,
      proc(seconds: float) = HOUSE_PAGE.run(seconds),
      proc(band: int; is_near: bool) = HOUSE_PAGE.worlds[band].is_near = is_near,
      proc(band: int) =
        let told = HOUSE_PAGE.worlds[band].wake(HOUSE_PAGE.ms)
        HOUSE_PAGE.core.tell(HOUSE_PAGE.at, told.event, ADDRESSES[band], told.thing, 0, []),
      proc(share: float) =
        for world in HOUSE_PAGE.worlds.mitems: world.loss = share,
      proc(notice, detail: cstring) =
        HOUSE_PAGE.tell(Event.Trouble, ord(parseEnum[Notice]($notice)), $detail),
      proc(is_on: bool) = HOUSE_PAGE.tell(Event.Radio, ord(is_on)),
      proc(is_on: bool) = HOUSE_PAGE.is_muted = is_on,
      proc() = HOUSE_PAGE.tell(Event.Unplaced),
      proc(): seq[cstring] =
        for name, bytes in HOUSE_PAGE.disk: result.add(cstring(name & " " & $bytes.len)))


  when isMainModule: main()
