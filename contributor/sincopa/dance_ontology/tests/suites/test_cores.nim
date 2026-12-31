## Hold app to whole night with its bands: what is recorded, what person sees, and how it ends.
##   Phone and bands are stand-ins of `worlds`, and disk takes each file as it comes.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, tables, unittest]

import ../worlds
import ../../capture/[bands, forms, packets, recordings, transcripts]
import ../../phone/cores


const
  SEED = 2112
  MILLIS = 1_798_754_400_000'u64  ## Start at so many milliseconds since 1970.
  NAME = "dance 2026-12-31 22.00.00"
  ADDRESSES = ["D0:00:00:00:00:01", "D0:00:00:00:00:02", "D0:00:00:00:00:03", "D0:00:00:00:00:04"]
  LIMBS = [Limb.LeadWristLeft, Limb.LeadWristRight, Limb.FollowWristLeft, Limb.FollowWristRight]


type House = object  #  Define phone with its app, its disk, and bands round it.
  core: Core
  worlds: seq[World]
  ms: int
  duties: seq[Duty]  ## Hold each thing that app asked of phone itself.
  disk: Table[string, seq[byte]]
  is_serving: bool  ## Say that phone runs recording on.
  is_camera: bool


func at(house: House): uint64 = uint64(house.ms) * 1_000_000
  ## Get moment of phone.


proc initHouse(count: int; settings = Settings(); program: seq[byte] = @[]): House =
  ## Lay so many bands beside phone, and start app.
  result = House(core: initCore(program, 7, settings), ms: 1000)
  for i in 0..<count: result.worlds.add initWorld(SEED + i)
  result.core.tell result.at, Event.Radio, "", Thing.None, 1, []


proc want(house: var House; want: Want; address = ""; number = 0): Sight {.discardable.} =
  ## Ask something of app, as person does by page.
  house.core.ask(house.at, Ask(want: want, address: address, number: number))


proc tell(house: var House; event: Event; number = 0; text = "") =
  ## Tell app what happened to phone itself.
  house.core.tell house.at, event, "", Thing.None, number, text.toOpenArrayByte(0, text.high)


proc serve(house: var House, duty: Duty) =
  ## Do what app asks of phone itself, as Kotlin does.
  house.duties.add duty
  case duty
  of Duty.Serve:
    house.is_serving = true
    house.core.begin house.at, MILLIS + uint64(house.ms), NAME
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
  of Duty.None, Duty.Widen, Duty.Narrow, Duty.Search, Duty.Cease, Duty.Copy: discard


proc store(house: var House) =
  ## Let disk take what waits for it, and say once it has all.
  if house.core.night.isNone: return
  var is_whole = true
  for file in house.core.night.get.files.mitems:
    house.disk.mgetOrPut(file.name, @[]).add file.bytes
    house.core.count file.bytes.len
    file.bytes.setLen 0
    is_whole = is_whole and file.is_closed
  if is_whole: house.core.saved house.at


proc run(house: var House, seconds: float) =
  ## Let so much time go by for bands and for phone.
  for _ in 0 ..< int(seconds * 1000.0) div STRIDE:
    house.ms += STRIDE
    for i in 0..house.worlds.high:
      # Band calls out while nobody is linked to it, and search hears that.
      if house.ms mod 500 < STRIDE and house.worlds[i].is_near:
        let name = "Dance band 000" & $i
        house.core.tell house.at, Event.Seen, ADDRESSES[i], Thing.Packets, -60,
          name.toOpenArrayByte(0, name.high)
      for told in house.worlds[i].step(house.ms):
        house.core.tell house.at, told.event, ADDRESSES[i], told.thing, told.number, told.bytes
    if house.is_serving and house.core.phase == Phase.Recording and house.ms mod 100 < STRIDE:
      house.core.night.get.hear newSeqWith(4800, 100'i16)
    while true:
      let bytes = house.core.next(house.at)
      if bytes.len == 0: break
      if bytes[0] == 1:
        house.serve Duty(bytes[1])
        continue
      let
        address = bytes[3..19].mapIt(char(it)).join
        errand = Errand(order: Order(bytes[1]), thing: Thing(bytes[2]), bytes: bytes[20..^1])
        i = ADDRESSES.find(address)
      for told in house.worlds[i].take(house.ms, errand):
        house.core.tell house.at, told.event, address, told.thing, told.number, told.bytes
    if house.ms mod 1000 < STRIDE: house.store


proc join(house: var House) =
  ## Choose each band that search hears, and put it on its limb.
  house.run 1
  let sight = house.want(Want.Look)
  check sight.is_searching and sight.heard.len == house.worlds.len
  for i in 0..house.worlds.high: house.want Want.Join, ADDRESSES[i]
  house.run 3
  for i, worn in house.want(Want.Look).worn:
    check worn.standing == Standing.Linked and worn.limb == LIMBS[i] and worn.is_live
    check house.worlds[i].limb == LIMBS[i] and house.worlds[i].minutes == 120


suite "Internal: Cores":
  test "night with four bands is recorded whole, over breaks in which bands leave":
    var
      house = initHouse(4)
      rng = initRand(SEED)
    house.join
    for world in house.worlds.mitems: world.loss = 0.05
    house.run 5
    house.want Want.Start
    house.run 10
    check house.want(Want.Look).phase == Phase.Recording and house.is_serving
    for _ in 0..<12:
      let gone = rng.rand(3)
      house.worlds[gone].is_near = false
      house.run rng.rand(1.0..25.0)
      house.worlds[gone].is_near = true
      house.run rng.rand(15.0..30.0)
    house.worlds[2].is_near = false
    house.run 5
    let first = house.worlds.mapIt(it.next)
    house.want Want.Stop
    house.run 5
    check house.want(Want.Look).phase == Phase.Waiting  # Band 2 still holds some seconds.
    house.worlds[2].is_near = true
    house.run 20
    let sight = house.want(Want.Look)
    check sight.phase == Phase.Idle and not house.is_serving and sight.worn.len == 4
    check house.duties.count(Duty.Hush) == 1 and house.duties.count(Duty.Release) == 1

    # Each packet that band read while recording ran is in file, and none twice in transcript.
    let
      (recording, fault, refused) = house.disk[NAME & ".bands"].readRecording
      wearings = recording.wearings
    check fault == Fault.None and refused == 0 and recording.bands.len == 4 and wearings.len == 4
    for wearing in wearings:
      check wearing.lost == 0
      var newest = 0'u32
      let band = parseInt($recording.bands[wearing.band].name[^1])  # Order is that of arrival.
      for arrival in recording.arrivals:
        if arrival.band == wearing.band: newest = max(newest, arrival.packet.unpack.get.sequence)
      check newest >= first[band] - 1 and recording.bands[wearing.band].limb == LIMBS[band]
    check recording.facts[^1].name == "log" and "recording starts" in recording.facts[^1].value
    check recording.tracks.len == 1 and house.disk[NAME & " sound 01.flac"].len > 1000


  test "band that was worn before joins by itself on its limb, and one that was taken off does not":
    var house = initHouse(3)
    house.join
    house.want Want.Wear, ADDRESSES[0], ord(Limb.FollowWristRight)
    house.want Want.Wear, ADDRESSES[1], ord(Limb.LeadWristLeft)
    house.want Want.Remove, ADDRESSES[2]
    house.run 3
    check house.worlds[0].limb == Limb.FollowWristRight and house.worlds[2].count(Order.Close) == 1
    let settings = house.core.settings.toForm.toThing(Settings).get
    house = initHouse(3, settings)
    house.run 4
    let sight = house.want(Want.Look)
    check sight.worn.len == 2 and sight.worn.allIt(it.standing == Standing.Linked)
    check sight.heard.mapIt(it.address) == @[ADDRESSES[2]]
    check house.worlds[0].limb == Limb.FollowWristRight
    check house.worlds[1].limb == Limb.LeadWristLeft
    house.run 60
    check not house.want(Want.Look).is_searching and house.duties == @[Duty.Search, Duty.Cease]


  test "bands swap limbs while recording runs, and file says who was where":
    var house = initHouse(2)
    house.join
    house.want Want.Start
    house.run 5
    house.want Want.Wear, ADDRESSES[0], ord(Limb.LeadWristRight)
    house.run 5
    house.want Want.Stop
    house.run 5
    let recording = house.disk[NAME & ".bands"].readRecording.recording
    for i in 0..1:
      let limbs = recording.bands.filterIt(it.name == "Dance band 000" & $i).mapIt(it.limb)
      check limbs == @[LIMBS[i], LIMBS[1-i]]


  test "recording waits for camera to close its file, and phone that is full stops by itself":
    var house = initHouse(1)
    house.join
    house.want Want.Start
    house.run 3
    house.want Want.Film, number = 1
    house.run 3
    house.core.film house.at, 0, 5_000_000
    house.core.film house.at + 33_000_000, 33_000, 1_000_000
    check house.want(Want.Look).is_filming and house.want(Want.Look).pictures == 2
    house.tell Event.Room, 499
    house.run 10
    let sight = house.want(Want.Look)
    check sight.phase == Phase.Idle and sight.notice == Notice.Full and sight.megabytes >= 6
    check sight.films == 1 and not sight.is_filming
    let recording = house.disk[NAME & ".bands"].readRecording.recording
    check recording.pictures.len == 2 and recording.films[0].file == NAME & " film 01.mp4"
    check house.want(Want.Search, number = 1).notice == Notice.None  # Person has read it.


  test "recording ends though its band never comes back, and at once where person asks":
    for is_asked in [false, true]:
      var house = initHouse(2)
      house.join
      house.want Want.Start
      house.run 5
      house.worlds[1].is_near = false
      house.run 2
      house.want Want.Stop
      house.run 10
      check house.want(Want.Look).phase == Phase.Waiting
      if is_asked: house.want Want.Save
      house.run(if is_asked: 2 else: 40)
      check house.want(Want.Look).phase == Phase.Idle
      check house.disk[NAME & ".bands"].readRecording.fault == Fault.None


  test "leave that person refuses is told, and nothing is recorded":
    var house = initHouse(1)
    house.want Want.Start
    house.tell Event.Denied, text = "RECORD_AUDIO"
    house.run 0
    let sight = house.want(Want.Look)
    check sight.phase == Phase.Idle and sight.notice == Notice.Refused
    check sight.detail == "RECORD_AUDIO" and house.core.night.isNone


  test "page sees each packet once, and what app and page say crosses as text":
    var house = initHouse(1)
    house.join
    house.want Want.Look
    house.run 1
    let
      sight = house.want(Want.Look)
      line = sight.toForm.toLine
    check sight.worn[0].sent.len in 12..16
    check line.toBytes.toThing(Sight) == some(sight)
    check house.want(Want.Look).worn[0].sent.len == 0
    let ask = Ask(want: Want.Wear, address: ADDRESSES[0], number: 3)
    check ask.toForm.toLine.toBytes.toThing(Ask) == some(ask)


  test "older band is given its new program, once person has pressed its button":
    var program = newSeq[byte](30_001)
    for i, value in program.mpairs: value = byte(i mod 251)
    var house = initHouse(1, program = program)
    house.join
    house.run 130  # Band takes no program two minutes after it was started.
    check house.want(Want.Look).worn[0].renewing == Renewing.Older
    house.want Want.Renew, ADDRESSES[0]
    house.run 3
    check house.want(Want.Look).worn[0].renewing == Renewing.Refused
    let told = house.worlds[0].wake(house.ms)
    house.core.tell house.at, told.event, ADDRESSES[0], told.thing, 0, []
    house.run 40
    let worn = house.want(Want.Look).worn[0]
    check worn.renewing == Renewing.None and worn.standing == Standing.Linked
    check house.worlds[0].program == 7 and house.worlds[0].kept == program & @[255'u8, 255, 255]
