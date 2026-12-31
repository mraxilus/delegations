## Hold app to whole night with its bands: what is recorded, what person sees, and how it ends.
##   Phone and bands are stand-ins, and disk takes each file as it comes.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, sets, strformat, strutils, tables, unittest]

import ../../capture/[bands, bundles, forms, packets, recordings, slots, transcripts]
import ../../phone/[cores, stand_ins]


const
  SEED = 2112
  LIMBS = [Limb.LeadWristLeft, Limb.LeadWristRight, Limb.FollowWristLeft, Limb.FollowWristRight]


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
    house.run float(STRIDE) / 1000.0  # Phone lets it begin.
    let oldest = house.worlds.mapIt(it.next)  # Packet that fills now is first one to come.
    house.run 10
    check house.want(Want.Look).phase == Phase.Recording and house.is_serving
    var longest: array[4, float]
    for _ in 0..<12:
      let (gone, seconds) = (rng.rand(3), rng.rand(1.0..25.0))
      longest[gone] = max(longest[gone], seconds)
      house.worlds[gone].is_near = false
      house.run seconds
      house.worlds[gone].is_near = true
      house.run rng.rand(15.0..30.0)
    house.worlds[2].is_near = false
    house.run 5
    let newest = house.worlds.mapIt(it.next)
    house.want Want.Stop
    house.run 5
    check house.want(Want.Look).phase == Phase.Waiting  # Band 2 still holds some seconds.
    house.worlds[2].is_near = true
    house.run 20
    let sight = house.want(Want.Look)
    check sight.phase == Phase.Idle and not house.is_serving and sight.worn.len == 4
    for i, ended in sight.ended:
      check float(ended.longest) in 1000.0 * longest[i] - 200.0 .. 1000.0 * longest[i] + 3000.0
    check house.duties.count(Duty.Hush) == 1 and house.duties.count(Duty.Release) == 1

    # Each packet that band filled while recording ran is in file, and each band woke once.
    let
      (recording, fault, refused) = house.disk[NAME_NIGHT & ".bands"].readRecording
      wearings = recording.wearings
    check fault == Fault.None and refused == 0 and recording.bands.len == 4 and wearings.len == 4
    for i, band in recording.bands:
      let place = parseInt($band.name[^1])  # Order is that in which bands were first heard.
      check band.limb == LIMBS[place] and wearings[i].band == i
      var came: HashSet[uint32]
      for arrival in recording.arrivals:
        if arrival.band == i: came.incl arrival.packet.unpack.get.sequence
      # Packets after stop come too, while other band is waited for, and may lack some.
      for number in oldest[place]..<newest[place]:
        checkpoint band.name & ", packet " & $number & " of " & $newest[place]
        check number in came
      check newest[place] - oldest[place] > 200
    check recording.facts[^1].name == "log" and "recording starts" in recording.facts[^1].value
    check recording.tracks.len == 1 and house.disk[NAME_NIGHT & " sound 01.flac"].len > 1000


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


  test "search with whole radio is over before any link opens, and each band is up to date soon":
    # Search with whole radio leaves little of it for link, so stand-in starves link beside it.
    #   Bands wait alone for minute first, so each holds all that it can keep.
    var house = initHouse(2)
    house.join
    let settings = house.core.settings.toForm.toThing(Settings).get
    for count_near in 1..2:
      house = initHouse(2, settings)
      for world in house.worlds.mitems:
        for ms in countup(-60_000, 995, STRIDE): discard world.step(ms)
      house.worlds[1].is_near = count_near == 2
      house.run 30
      let sight = house.want(Want.Look)
      check sight.worn.len == count_near and sight.worn.allIt(it.is_live)
      check house.worlds.allIt(it.starved == 0) and house.worlds[0].count(Order.Open) == 1
      check house.duties == @[Duty.Search, Duty.Cease]

    # Second band comes later, and person looks for it beside link that stands.
    house.want Want.Remove, ADDRESSES[1]
    house.want Want.Search, number = 1
    house.run 1
    house.want Want.Join, ADDRESSES[1]
    house.run 20
    check house.want(Want.Look).worn.countIt(it.is_live) == 2
    check house.worlds.allIt(it.starved == 0)
    check house.duties[2..^1] == @[Duty.SearchBeside, Duty.Cease]


  test "bands come back by themselves once Bluetooth is on again, and no search runs beside them":
    var house = initHouse(2)
    house.join
    house.duties.setLen 0
    for world in house.worlds.mitems: world.is_near = false
    house.tell Event.Radio, 0
    house.run 5
    for world in house.worlds.mitems: world.is_near = true
    house.tell Event.Radio, 1
    house.run 15
    check house.want(Want.Look).worn.allIt(it.standing == Standing.Linked) and house.duties.len == 0


  test "log says when search ran, how often band and phone talk, and how slowly late band sends":
    var house = initHouse(1)
    house.join
    const words = ", may miss 0"
    house.core.tell(
      house.at, Event.Paced, ADDRESSES[0], Thing.None, 12, words.toOpenArrayByte(0, words.high))
    house.worlds[0].is_near = false
    house.run 40
    house.worlds[0].is_near = true
    house.run 8
    let log = house.core.diary.text
    for line in ["looks for bands\n", "looks no more\n", "talks each 15 ms, may miss 0\n",
                 "runs late, "]:
      checkpoint line & log
      check line in log


  test "bands swap limbs while recording runs, and file says who was where":
    var house = initHouse(2)
    house.join
    house.want Want.Start
    house.run 5
    house.want Want.Wear, ADDRESSES[0], ord(Limb.LeadWristRight)
    house.run 5
    house.want Want.Stop
    house.run 5
    let recording = house.disk[NAME_NIGHT & ".bands"].readRecording.recording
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
    house.want Want.Film, number = 1
    house.run 1
    check house.duties.count(Duty.Film) == 1  # One film runs at time.
    house.tell Event.Room, 499
    house.run 10
    let sight = house.want(Want.Look)
    check sight.phase == Phase.Idle and sight.notice == Notice.Full and sight.megabytes >= 6
    check sight.films == 1 and not sight.is_filming
    let recording = house.disk[NAME_NIGHT & ".bands"].readRecording.recording
    check recording.pictures.len == 2 and recording.films[0].file == NAME_NIGHT & " film 01.mp4"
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
      check house.want(Want.Look).ended[1].longest > 12_000  # Its silence runs on to end.
      check house.disk[NAME_NIGHT & ".bands"].readRecording.fault == Fault.None


  test "leave that person refuses is told: nothing is recorded, or recording goes on without it":
    var house = initHouse(1)
    house.want Want.Start
    house.tell Event.Denied, text = "RECORD_AUDIO"
    house.run 0
    var sight = house.want(Want.Look)
    check sight.phase == Phase.Idle and sight.notice == Notice.Refused
    check sight.detail == "RECORD_AUDIO" and house.core.night.isNone

    # Refuse camera, and place, while recording runs.
    house = initHouse(1)
    house.join
    house.want Want.Start
    house.run 3
    check house.want(Want.Film, number = 1).is_placed
    house.tell Event.Denied, text = "CAMERA"
    house.tell Event.Unplaced
    house.run 3
    sight = house.want(Want.Look)
    check sight.phase == Phase.Recording and sight.seconds == 5 and house.is_serving
    check sight.notice == Notice.Refused and sight.detail == "CAMERA"
    check not sight.is_placed
    house = initHouse(1, house.core.settings.toForm.toThing(Settings).get)
    check not house.want(Want.Look).is_placed


  test "recording that phone never let begin can be stopped, and begins no more":
    var house = initHouse(1)
    house.join
    check house.want(Want.Start).phase == Phase.Starting
    check house.want(Want.Stop).phase == Phase.Idle
    house.run 3  # Phone lets it begin now, though nobody wants it any more.
    check house.want(Want.Look).phase == Phase.Idle and house.core.night.isNone
    check not house.is_serving and house.disk.len == 0
    house.want Want.Start
    house.run 3
    check house.want(Want.Look).phase == Phase.Recording and house.is_serving


  test "page is shown whatever number phone gives":
    var house = initHouse(1)
    house.join
    for number in [int(int32.low), -1, 0, 1, 20, 127, int(int32.high)]:
      house.tell Event.Battery, number
      house.worlds[0].loud = number
      house.run 6  # App asks for it each five seconds.
      house.core.tell house.at, Event.Seen, "D0:00:00:00:00:09", Thing.Packets, number, []
      let sight = house.want(Want.Look)
      checkpoint $number
      check sight.toForm.toThing(Sight) == some(sight)


  test "sound that broke is told until microphone is open again, and so is time it was muted":
    var house = initHouse(1)
    house.join
    house.want Want.Start
    house.run 3
    house.core.night.get.hush
    house.tell Event.Trouble, ord(Notice.SoundBroke), "microphone gave -6"
    house.run 1
    check house.want(Want.Look).notice == Notice.SoundBroke
    house.core.listen
    house.is_muted = true
    house.run 3
    house.is_muted = false
    house.run 2
    let sight = house.want(Want.Look)
    check sight.notice == Notice.None and sight.muted in 2..3
    house.want Want.Stop
    house.run 5
    check house.want(Want.Look).muted == sight.muted


  test "recording holds log of its own night alone, also where person starts log anew":
    var house = initHouse(1)
    house.join
    house.core.diary.note house.at, "line of night before"
    house.want Want.Start
    house.run 3
    house.core.diary.note house.at, "line of this night"
    house.want Want.Forget
    check house.core.diary.text == "" and house.core.diary.is_anew
    house.want Want.Stop
    house.run 5
    let log = house.disk[NAME_NIGHT & ".bands"].readRecording.recording.facts[^1].value
    check "line of this night" in log and "line of night before" notin log


  test "page sees each packet once, and what app and page say comes back whole":
    var house = initHouse(1)
    house.join
    house.want Want.Look
    house.run 1
    let sight = house.want(Want.Look)
    check sight.worn[0].sent.len in 12..16
    check sight.toForm.toThing(Sight) == some(sight)
    check house.want(Want.Look).worn[0].sent.len == 0
    let ask = Ask(want: Want.Wear, address: ADDRESSES[0], number: 3)
    check ask.toForm.toThing(Ask) == some(ask)


  test "app that brings no program calls no band older":
    var house = initHouse(1)
    house.join
    house.run 5
    check house.want(Want.Look).worn[0].renewing == Renewing.None
    check house.want(Want.Renew, ADDRESSES[0]).worn[0].renewing == Renewing.None


  test "older band is given its new program, once person has pressed its button":
    let bundle = initBundle(30_001, PROGRAM_BAND + 1)
    var house = initHouse(1, bundle = bundle)
    house.join
    house.run 130  # Band takes no program two minutes after it was started.
    check house.want(Want.Look).worn[0].renewing == Renewing.Older
    house.want Want.Renew, ADDRESSES[0]
    house.run 3
    check house.want(Want.Look).worn[0].renewing == Renewing.Refused
    let told = house.worlds[0].wake(house.ms)
    house.core.tell house.at, told.event, ADDRESSES[0], told.thing, 0, []
    for _ in 1..400:
      house.run 0.1
      check house.want(Want.Look).worn[0].renewing != Renewing.Failed
    let worn = house.want(Want.Look).worn[0]
    check worn.renewing == Renewing.None and worn.standing == Standing.Linked
    # Last word is filled as blank memory is.
    let kept = house.worlds[0].kept
    check house.worlds[0].program == PROGRAM_BAND + 1 and house.worlds[0].slot == Slot.Second
    check kept == bundle.piece(Slot.Second, 0, 30_004)
    check kept[^4..^1] == @[byte(30_001 mod 251), 255, 255, 255]


  test "update that went well is told so in end, wherever link broke round its last byte":
    # App said for ever that button should be pressed, where link broke before it read of end.
    #   Found by review of 2026-12-31, on band that starts anew whether anybody asks it or not.
    for (gone, step) in [(0.3, 50), (5.0, 250)]:
      for wait in countup(0, 3_000, step):
        checkpoint &"link breaks {wait} ms after last piece, for {gone} s"
        var house = initHouse(1, bundle = initBundle(2_000, PROGRAM_BAND + 1))
        house.join
        house.want Want.Renew, ADDRESSES[0]
        while house.worlds[0].kept.len < 2_000: house.run 0.01
        house.run wait / 1_000
        house.worlds[0].is_near = false
        house.run gone
        house.worlds[0].is_near = true
        house.run 30
        let worn = house.want(Want.Look).worn[0]
        check house.worlds[0].program == PROGRAM_BAND + 1
        check worn.renewing == Renewing.None and worn.standing == Standing.Linked


  test "update waits while something is recorded, and goes on after it":
    # Button that somebody pressed amid recording started update, and band then started anew.
    #   Found by review of 2026-12-31: that start lost what band still held.
    for is_under_way in [false, true]:
      checkpoint (if is_under_way: "update runs as recording starts" else: "button comes later")
      var house = initHouse(1, bundle = initBundle(60_000, PROGRAM_BAND + 1))
      house.join
      if not is_under_way: house.run 130  # Band takes no program two minutes after its start.
      house.want Want.Renew, ADDRESSES[0]
      house.run 3
      house.want Want.Start
      house.run 1
      if not is_under_way:
        let told = house.worlds[0].wake(house.ms)
        house.core.tell house.at, told.event, ADDRESSES[0], told.thing, 0, []
      let came = house.worlds[0].kept.len
      check (came > 0) == is_under_way
      house.run 60
      check house.worlds[0].program == PROGRAM_BAND and house.worlds[0].kept.len == came
      let sight = house.want(Want.Look)
      check sight.phase == Phase.Recording and sight.worn[0].renewing == Renewing.Waiting
      house.want Want.Stop
      house.run 40
      check house.want(Want.Look).phase == Phase.Idle
      check house.worlds[0].program == PROGRAM_BAND + 1
      check house.want(Want.Look).worn[0].renewing == Renewing.None


  test "band that goes back to its old program is told of, and can be given new one again":
    var house = initHouse(1, bundle = initBundle(30_000, PROGRAM_BAND + 1))
    house.join
    house.worlds[0].is_flawed = true
    house.want Want.Renew, ADDRESSES[0]
    house.run 40
    var worn = house.want(Want.Look).worn[0]
    check worn.renewing == Renewing.Failed and worn.standing == Standing.Linked
    check house.worlds[0].program == PROGRAM_BAND
    house.worlds[0].is_flawed = false
    house.want Want.Renew, ADDRESSES[0]
    house.run 40
    worn = house.want(Want.Look).worn[0]
    check worn.renewing == Renewing.None and house.worlds[0].program == PROGRAM_BAND + 1


  test "disk that refuses for while loses nothing, and one that refuses for good ends recording":
    for is_mended in [true, false]:
      var house = initHouse(1)
      house.join
      house.want Want.Start
      house.run 5
      house.is_full = true
      house.run 10
      check house.want(Want.Look).notice == Notice.FileBroke
      house.want Want.Stop
      house.run 10
      check house.want(Want.Look).phase == Phase.Saving
      if is_mended: house.is_full = false
      house.run(if is_mended: 2 else: 60)
      let
        sight = house.want(Want.Look)
        read = house.disk[NAME_NIGHT & ".bands"].readRecording
      check sight.phase == Phase.Idle
      check sight.notice == (if is_mended: Notice.None else: Notice.FileCut)
      check (read.fault == Fault.None) == is_mended
      if is_mended: check read.recording.arrivals.len == sight.ended[0].came
