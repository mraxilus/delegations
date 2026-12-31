## Hold app as whole: its bands, its recording, and what person sees and wants.
##
##   |----------|-----------------------------------------------------------------------|
##   | Code     | Meaning                                                               |
##   |----------|-----------------------------------------------------------------------|
##   | Core     | all that app knows                                                    |
##   | tell     | take what phone says happened                                         |
##   | ask      | take what person wants, and give all that page shows                  |
##   | next     | what phone should do now, as bytes that Kotlin takes apart            |
##   | Settings | what app keeps from one night to next                                 |
##   |----------|-----------------------------------------------------------------------|
##
##   Phone tells what happened and does what it is asked, and each decision stands here.
##     So suite runs whole night with neither phone nor band, on clock that suite moves.
##   Nothing here touches disk, radio or screen, and `bridge` alone knows of Kotlin.
##   Band that was worn before joins by itself once search hears it.
##     Phone forgets addresses of bands as it starts anew, so app looks for them, and dials none.
##   Search takes whole radio of phone, so it ends before first link opens.
##     Two links that opened beside it starved within seconds, on first real phone.
##       Band brought three packets each second then, of sixteen, and link broke after ten seconds.
##       Search is likely cause, and not proven: band had waited alone for minutes too, each time.
##     Search beside link listens for tenth of time alone, and only where person asks for it.
##     Cost: band that is heard first waits up to four seconds for others.
##   Recording ends once nothing more comes: camera has closed its file, and bands hold nothing.

{.experimental: "strictFuncs".}

import std/[options, sets, strformat, strutils]

import ./[diaries, links, nights, talks]
import ../capture/[bands, bundles, packets, stops, tallies, waits]


export diaries, links, nights, talks


type
  Event* {.pure.} = enum  ## Define what phone says happened.
    None,
    # Of one band, which address names.
    Stood, Sized, Found, Broke, Busy, Answered, Weighed, Came,
    Paced,  ## Say how often band and phone talk, in steps of 1.25 ms.
    # Of search, and of radio as whole: on is one, and off nought.
    Seen, Radio,
    # Of recording: leave that person refused, for all of it or for place alone.
    Denied, Unplaced,
    # Of what recording takes from phone, and what phone says of itself.
    Battery, Room, Fact,
    # Of camera: whether it films, and whether it sees wider.
    Filming, Widenable,
    # Of anything that broke, by number of `Notice`.
    Trouble

  Duty* {.pure.} = enum  ## Define what phone is asked for beside its bands.
    None,
    Serve,  ## Run recording on, also with screen off.
    Release,  ## Let that end.
    Hush,  ## Stop microphone, motion, place and camera.
    Film, Cut, Widen, Narrow,
    Search,  ## Look for bands with whole radio.
    SearchBeside,  ## Look for them for tenth of time, beside links.
    Cease,
    Measure,  ## Say how much battery and room is left.
    Copy  ## Put log where person can paste it from.

  Known = object  #  Define band that was worn before.
    address, name: string
    limb: Limb

  Settings* = object  ## Define what app keeps from one night to next.
    known: seq[Known]
    minutes: int
    is_unplaced: bool  ## Say that person keeps place out of recordings.

  Member = object  #  Define band that person chose, or that joined by itself.
    address, name: string
    limb: Limb
    link: Link
    place: Option[int]  ## Hold place among bands of recording; none until it is told of.
    stop: Stop
    sent: seq[Sent]  ## Hold packets that page has not seen.
    counted: int  ## Hold how many packets had come as log last told of them.
    counted_at: float

  Core* = object  ## Define all that app knows.
    diary*: Diary
    settings*: Settings
    is_dirty*: bool  ## Say that settings changed since disk had them.
    night*: Option[Night]
    phase*: Phase
    written*: int64  ## Count bytes of recording that disk has, films included.
    members: seq[Member]
    heard: seq[Heard]
    others: HashSet[string]  ## Hold what search heard beside bands.
    duties: seq[Duty]
    ended: seq[Ended]
    closings: seq[string]  ## Hold bands whose link should end.
    bundle: Bundle  ## Hold program that app brings for bands.
    is_on, is_filming, is_wide, is_widenable, is_searching: bool
    is_beside: bool  ## Say that search runs beside links, for tenth of time.
    notice: Notice
    detail, name: string
    battery, pictures, seconds, films, muted: int
    search_ends, began, stopped, closed, measured: float


const
  MINUTES_USUAL = MINUTES_AWAKE  ## Let bands sleep after so many, where person chose none.
  MS_SEARCH = 60_000.0  ## Look for bands so long, since it takes much of battery.
  MS_GATHER = 4000.0  ## Look on for so long once band was found, for others that are near.
  MS_COUNT = 5000.0  ## Tell log so often how many packets come of band that runs late.
  MS_MEASURE = 60_000.0  ## Ask so often what recording takes from phone.
  MS_CAMERA = 32_000.0
    ## Wait so long for camera to close its file, just past what `Film.kt` gives its encoder.
  MS_DISK = 60_000.0  ## Give up disk that refuses end of recording for so long.
  ROOM_LEAST = 500  ## Stop recording where phone has fewer megabytes left.
  NEAR = -55  ## Take band as near that is heard so strongly, in decibels to milliwatt.
  LOUD_MOST = 127  ## Bound how weak band is heard, since phone that knows nothing says anything.
  SENT_MOST = 140  ## Keep so many packets for page: ten seconds of them, as its strip shows.
  PROGRAM_LEAST = 7'u32  ## Give newer program only to bands that take one over radio.
  ADDRESS = 17  ## Count letters of address, as phone writes it.


func initCore*(bundle: Bundle, settings: Settings): Core =
  ## Start app, which brings this program for bands.
  result = Core(settings: settings, bundle: bundle)
  if result.settings.minutes == 0: result.settings.minutes = MINUTES_USUAL


func millis(at: uint64): float = float(at) / 1e6
  ## Turn moment of phone into milliseconds.


func find(core: Core, address: string): int =
  ## Find band by its address, or -1 where nobody chose it.
  result = -1
  for i, member in core.members:
    if member.address == address: return i


func limbLast(core: Core, address: string): Limb =
  ## Get limb that band was worn on last.
  for known in core.settings.known:
    if known.address == address: return known.limb


func remember(core: var Core, member: Member) =
  ## Keep band and its limb for next night.
  core.is_dirty = true
  for known in core.settings.known.mitems:
    if known.address != member.address: continue
    (known.name, known.limb) = (member.name, member.limb)
    return
  core.settings.known.add Known(address: member.address, name: member.name, limb: member.limb)


func warn(core: var Core; at: uint64; notice: Notice; detail = "") =
  ## Tell person of what went wrong, and keep it in log once.
  if core.notice == notice and core.detail == detail: return
  (core.notice, core.detail) = (notice, detail)
  core.diary.note at, &"{notice}: {detail}"



#[ Bands ]#

func search(core: var Core, at: uint64) =
  ## Look for bands from now on: with whole radio, or for tenth of time where some band is worn.
  core.search_ends = at.millis + MS_SEARCH
  if core.is_searching or not core.is_on: return
  (core.is_searching, core.is_beside) = (true, core.members.len > 0)
  core.heard.setLen 0
  core.others.clear
  core.duties.add(if core.is_beside: Duty.SearchBeside else: Duty.Search)
  core.diary.note at, "looks for bands" & (if core.is_beside: ", beside links" else: "")


func cease(core: var Core, at: uint64) =
  ## Look for bands no more.
  if not core.is_searching: return
  core.duties.add Duty.Cease
  core.is_searching = false
  core.diary.note at, "looks no more"


func isGathered(core: Core): bool =
  ## Say whether each band that was worn before is worn again, and search found no other.
  if core.heard.len > 0: return false
  for known in core.settings.known:
    if core.find(known.address) < 0: return false
  true


func join(core: var Core; at: uint64; address, name: string; limb: Limb) =
  ## Take band that person chose, or that was worn before, and link it.
  if address.len != ADDRESS or core.find(address) >= 0: return
  var taken: set[Limb]
  for member in core.members: taken.incl member.limb
  # Give limb of last time where it is free, and first free one else.
  var worn = limb
  if worn == Limb.None or worn in taken:
    for free in succ(Limb.None)..Limb.high:
      if free in taken: continue
      worn = free
      break
  core.members.add Member(address: address, name: name, limb: worn, link: initLink(at.millis))
  core.remember core.members[^1]
  core.diary.note at, &"{name}: look for it, worn as {worn}"
  for i in countdown(core.heard.high, 0):
    if core.heard[i].address == address: core.heard.delete i
  # Links wait for end of search, so let it end soon.
  let ends = if core.isGathered: at.millis else: at.millis + MS_GATHER
  core.search_ends = min(core.search_ends, ends)


func remove(core: var Core; at: uint64; i: int) =
  ## Let band go, and forget it for next night.
  core.diary.note at, &"{core.members[i].name}: taken off"
  core.closings.add core.members[i].address
  for k in countdown(core.settings.known.high, 0):
    if core.settings.known[k].address == core.members[i].address: core.settings.known.delete k
  core.members.delete i
  core.is_dirty = true


func wear(core: var Core; at: uint64; i: int; limb: Limb) =
  ## Say where band is worn; band that was there goes where this one came from.
  let before = core.members[i].limb
  for k, member in core.members.mpairs:
    if k != i and member.limb != limb: continue
    member.limb = if k == i: limb else: before
    member.place = none(int)  # Recording hears of limb with next packet.
    core.remember member
    core.diary.note at, &"{member.name}: worn as {member.limb}"


func arrive(core: var Core; at: uint64; i: int; bytes: openArray[byte]) =
  ## Take packet of band: record it as it came, and keep it for page.
  ##   Hot path: 14 times each second for each band.
  template member: untyped = core.members[i]
    ## Alias band.
  let
    lost = member.link.tally.lost
    (coming, _) = member.link.heard(at.millis, bytes)
  if coming == Coming.Early: return
  if member.link.tally.lost > lost + 1:  # One alone is asked for again, and is no news.
    core.diary.note at, &"{member.name}: {member.link.tally.lost - lost} packets missing, " &
        &"{int(member.link.wait.behind(at.millis))} ms behind"
  member.link.renewal.ran member.link.program
  if core.night.isSome and core.phase in {Phase.Recording, Phase.Waiting}:
    if member.place.isNone: member.place = some(core.night.get.add(member.name, member.limb))
    core.night.get.arrive member.place.get, at, bytes
  if coming == Coming.Copy: return
  if member.sent.len >= SENT_MOST: member.sent.delete 0
  member.sent.add Sent(packet: @bytes)



#[ Recording ]#

func begin*(core: var Core; at, millis: uint64; name: string) =
  ## Start recording, once phone lets it run on with screen off.
  ##   Person can have thought better of it meanwhile, and phone then lets that end again.
  if core.phase == Phase.Idle: core.duties.add Duty.Release
  if core.phase != Phase.Starting: return
  core.night = some(initNight(name, at, millis))
  (core.phase, core.name, core.began) = (Phase.Recording, name, at.millis)
  (core.written, core.pictures, core.seconds, core.films, core.muted) = (0'i64, 0, 0, 0, 0)
  core.measured = -MS_MEASURE  # Ask at once, also of phone that started just now.
  for member in core.members.mitems:
    (member.place, member.stop) = (none(int), Stop())
    (member.link.came, member.link.breaks, member.link.longest) = (0, 0, 0.0)
    member.link.tally.restart
  core.diary.night = ""
  core.diary.note at, &"recording starts: {name}"


func stop(core: var Core, at: uint64) =
  ## Stop recording, which ends once bands have told what they held.
  ##   One that phone never let begin ends at once, so that person can always start again.
  if core.phase == Phase.Starting: core.phase = Phase.Idle
  if core.phase != Phase.Recording: return
  (core.phase, core.stopped) = (Phase.Waiting, at.millis)
  core.duties.add Duty.Hush
  core.diary.note at, "recording stops"


func finish(core: var Core, at: uint64) =
  ## Close recording, with log of app on its end.
  template night: untyped = core.night.get
    ## Alias recording.
  core.ended.setLen 0
  for member in core.members:
    let silence = member.link.silence(at.millis)  # Band can still be away.
    night.say at, member.name, &"{member.link.came} packets, {member.link.tally.lost} missing, " &
        &"{member.link.breaks} breaks, longest silence {int(silence)} ms, " &
        &"program {member.link.program}"
    core.ended.add Ended(
      limb: member.limb, came: member.link.came, breaks: member.link.breaks, longest: int(silence))
  core.diary.note at, "recording ends"
  night.say at, "log", core.diary.night
  night.close
  core.films = night.films
  core.muted = int(night.silent div RATE_SOUND)
  (core.phase, core.closed) = (Phase.Saving, at.millis)


func listen*(core: var Core) =
  ## Take that microphone was opened, also anew after something took it.
  core.night.get.listen
  if core.notice == Notice.SoundBroke: (core.notice, core.detail) = (Notice.None, "")


func isHeld(core: var Core, at: uint64): bool =
  ## Say whether some band still holds part of recording that was stopped, or camera does.
  if core.is_filming and at.millis - core.stopped < MS_CAMERA: return true
  for member in core.members.mitems:
    if member.place.isNone: continue
    let is_held = member.stop.isHeld(
      member.link.tally, member.link.isCaughtUp(at.millis), member.link.isAsked, at.millis)
    if is_held: result = true


func isRefused*(core: Core, at: uint64): bool =
  ## Say whether disk refused end of recording for so long that nothing waits for it.
  core.phase == Phase.Saving and at.millis - core.closed > MS_DISK


func giveBack*(core: var Core; name: string; bytes: openArray[byte]) =
  ## Put back what disk did not take, so that next try writes it first.
  ##   Memory holds it meanwhile: up to some 300 MB each hour, nearly all of it sound (expected).
  if core.night.isNone: return
  for file in core.night.get.files.mitems:
    if file.name == name: file.bytes = @bytes & file.bytes


func stored*(core: var Core; at: uint64; trouble: string; is_whole: bool) =
  ## Take how disk did: what it says of last try, and whether it has all that waited.
  ##   Warning goes by itself, once disk takes everything again.
  if trouble.len > 0: core.warn at, Notice.FileBroke, trouble
  elif is_whole and core.notice == Notice.FileBroke: (core.notice, core.detail) = (Notice.None, "")


func saved*(core: var Core, at: uint64) =
  ## Take that disk has all of recording, or all that it ever takes.
  if core.phase != Phase.Saving: return
  if core.isRefused(at): core.warn at, Notice.FileCut, core.detail
  core.night = none(Night)
  core.phase = Phase.Idle
  core.duties.add Duty.Release
  core.diary.note at, &"saved: {core.name}, {core.written div 1_000_000} MB"



#[ Told by Phone ]#

func tellBand(core: var Core; at: uint64; event: Event; address: string; thing: Thing;
              number: int; bytes: openArray[byte]) =
  ## Take what happened to band.
  let i = core.find(address)
  if i < 0: return
  template link: untyped = core.members[i].link
    ## Alias link of band.
  let (name, now) = (core.members[i].name, at.millis)
  case event
  of Event.Stood:
    core.diary.note at, &"{name}: link stands"
    link.stood now
  of Event.Sized: link.sized
  of Event.Paced:
    core.diary.note at, &"{name}: talks each {number * 5 div 4} ms{bytes.toText}"
  of Event.Found:
    var offers: set[Thing]
    for value in bytes:
      if int(value) <= ord(Thing.high): offers.incl Thing(value)
    core.diary.note at, &"{name}: offers {offers.card} things"
    link.found offers, now
  of Event.Broke:
    core.diary.note at, &"{name}: link is gone, status {number}"
    link.broke now
  of Event.Busy: link.refused now
  of Event.Answered:
    if thing == Thing.Health:
      var words = ""
      for value in bytes:
        if value in 32'u8..126'u8: words.add char(value)
      core.diary.note at, &"{name}: heard at {link.loud} dBm, says {words}"
    elif number != 0: core.diary.note at, &"{name}: {thing} failed, status {number}"
    link.answered thing, number == 0, bytes, now
  of Event.Weighed: link.weighed number
  of Event.Came: core.arrive at, i, bytes
  else: discard


func seen(core: var Core; at: uint64; address, name: string; is_band: bool; loud: int) =
  ## Take device that search heard; band that was worn before joins by itself.
  if core.find(address) >= 0 or not core.is_searching: return
  if not is_band:
    core.others.incl address
    return
  let limb = core.limbLast(address)
  if limb != Limb.None:
    core.join at, address, name, limb
    return
  for heard in core.heard.mitems:
    if heard.address == address: return  # Lines stand still under finger.
  core.heard.add Heard(address: address, name: name, limb: limb, is_near: loud > NEAR)


func tell*(core: var Core; at: uint64; event: Event; address: string; thing: Thing;
           number: int; bytes: openArray[byte]) =
  ## Take what phone says happened.
  ##   Number is status of answer, where nought is good, or what event itself says.
  let text = bytes.toText
  case event
  of Event.None: discard
  of Event.Seen:
    let is_band = thing == Thing.Packets or text.len >= 10 and text[0..9] == "Dance band"
    core.seen at, address, (if text.len > 0: text else: "Dance band"), is_band, number
  of Event.Radio:
    let is_on = number != 0
    if is_on == core.is_on: return
    core.is_on = is_on
    core.diary.note at, "Bluetooth is " & (if is_on: "on" else: "off")
    # Bands that are worn come back by themselves, and search would starve them.
    if not is_on: core.is_searching = false  # Phone ended search by itself.
    elif core.members.len == 0: core.search at
  of Event.Denied:
    # Leave for camera is asked for while recording runs, and its refusal ends nothing.
    if core.phase == Phase.Starting: core.phase = Phase.Idle
    core.warn at, Notice.Refused, text
  of Event.Unplaced:
    core.settings.is_unplaced = true  # Page then shows what person answered phone.
    core.is_dirty = true
  of Event.Battery: core.battery = clamp(number, 0, 100)  # Phone that knows none says less.
  of Event.Room:
    if number < ROOM_LEAST and core.phase == Phase.Recording:
      core.warn at, Notice.Full, $number
      core.stop at
  of Event.Fact:
    let cut = text.find('\n')
    if core.night.isSome and core.phase == Phase.Recording and cut > 0:
      core.night.get.say at, text[0..<cut], text[cut+1..^1]
  of Event.Filming:
    core.is_filming = number != 0
    if not core.is_filming: core.is_wide = false
  of Event.Widenable: core.is_widenable = number != 0
  of Event.Trouble:
    if number in 1..ord(Notice.high): core.warn at, Notice(number), text
  else: core.tellBand at, event, address, thing, number, bytes



#[ Asked of Phone ]#

func next*(core: var Core, at: uint64): seq[byte] =
  ## Get next thing that phone should do, or nothing.
  ##   First byte is nought for band: then order, thing, address, and bytes to write.
  ##   It is one for phone itself: then duty, and its text.
  let now = at.millis
  if core.phase == Phase.Recording:
    core.seconds = int((now - core.began) / 1000.0)
    if now - core.measured >= MS_MEASURE:
      core.measured = now
      core.duties.add Duty.Measure
  if core.phase == Phase.Waiting and not core.isHeld(at): core.finish at
  if core.is_searching and now >= core.search_ends:
    core.cease at
    if core.members.len == 0: core.heard.setLen 0  # Bands of minute ago may be gone.
  if core.duties.len > 0:
    let duty = core.duties[0]
    core.duties.delete 0
    result = @[1'u8, uint8(ord(duty))]
    if duty == Duty.Copy:
      for letter in core.diary.text: result.add byte(letter)
    return

  func toErrand(errand: Errand, address: string): seq[byte] =
    ## Lay errand out for Kotlin.
    result = @[0'u8, uint8(ord(errand.order)), uint8(ord(errand.thing))]
    for letter in address: result.add byte(letter)
    result.add errand.bytes
  if core.closings.len > 0:
    result = Errand(order: Order.Close).toErrand(core.closings[0])
    core.closings.delete 0
    return
  if core.is_searching and not core.is_beside: return  # No link opens beside whole search.
  for i in countdown(core.members.high, 0):
    template member: untyped = core.members[i]
      ## Alias band.
    let
      wish = Wish(
        limb: member.limb, minutes: core.settings.minutes, is_on: core.is_on,
        is_recording: core.phase != Phase.Idle)
      errand = member.link.next(wish, core.bundle, now)
    if member.link.isLinked and now - member.counted_at >= MS_COUNT:
      let (came, ms) = (member.link.came - member.counted, now - member.counted_at)
      (member.counted, member.counted_at) = (member.link.came, now)
      if not member.link.isCaughtUp(now) and ms < 2.0 * MS_COUNT:
        let rate = 1000.0 * float(came) / ms
        core.diary.note at, &"{member.name}: runs late, {rate:.1f} packets a second"
    if errand.order != Order.None: return errand.toErrand(member.address)
    if member.link.step == Step.Lost:
      core.warn at, Notice.NoAnswer, member.name
      let address = member.address
      core.members.delete i
      return Errand(order: Order.Close).toErrand(address)


func isBusy*(core: Core): bool =
  ## Say whether time alone can bring something to do, so that phone has to ask again.
  core.members.len > 0 or core.is_searching or core.phase != Phase.Idle



#[ Asked by Person ]#

func toWorn(core: Core; member: Member; now: float): Worn =
  ## Get what page shows of band.
  let link = member.link
  result = Worn(
    address: member.address, name: member.name, limb: member.limb, lost: link.tally.lost,
    is_live: link.isCaughtUp(now), loud: clamp(-link.loud, 0, LOUD_MOST), came: link.came,
    sent: member.sent)
  result.standing =
    if link.isLinked: Standing.Linked
    elif link.isProven: Standing.Broken
    else: Standing.Joining
  if link.isLinked: result.behind = int(max(link.wait.behind(now), 0.0))
  if link.renewal.length > 0:
    result.share = int(100 * uint64(link.renewal.place) div link.renewal.length)
  let is_held = core.phase != Phase.Idle
  result.renewing = case link.renewal.stage
    of Stage.None:
      let is_older = link.program >= PROGRAM_LEAST and link.program < core.bundle.number and
          link.model in {Model.NanoFirst, Model.NanoSecond}
      if is_older: Renewing.Older else: Renewing.None
    of Stage.Wanted, Stage.Chosen, Stage.Begun, Stage.Sending, Stage.Ended:
      if is_held: Renewing.Waiting else: Renewing.Sending
    of Stage.Refused: (if is_held: Renewing.Waiting else: Renewing.Refused)
    of Stage.Whole: Renewing.Whole
    of Stage.Failed: Renewing.Failed


func sight(core: var Core, at: uint64): Sight =
  ## Get all that page shows; packets go to it once.
  result = Sight(
    phase: core.phase, is_on: core.is_on, seconds: core.seconds, battery: core.battery,
    megabytes: int(core.written div 1_000_000), is_filming: core.is_filming,
    is_wide: core.is_wide, is_widenable: core.is_widenable, is_searching: core.is_searching,
    is_placed: not core.settings.is_unplaced, films: core.films, pictures: core.pictures,
    minutes: core.settings.minutes, others: core.others.len, muted: core.muted, name: core.name,
    notice: core.notice, detail: core.detail, ended: core.ended, heard: core.heard)
  if core.night.isSome:
    result.quiet = -core.night.get.level
    result.films = core.night.get.films
    result.muted = int(core.night.get.silent div RATE_SOUND)
  for member in core.members.mitems:
    result.worn.add core.toWorn(member, at.millis)
    member.sent.setLen 0


func ask*(core: var Core; at: uint64; ask: Ask): Sight =
  ## Take what person wants, and give all that page shows.
  let i = core.find(ask.address)
  if ask.want != Want.Look: (core.notice, core.detail) = (Notice.None, "")
  case ask.want
  of Want.Look: discard
  of Want.Start:
    if core.phase == Phase.Idle:
      core.phase = Phase.Starting
      core.duties.add Duty.Serve
  of Want.Stop: core.stop at
  of Want.Save:
    if core.phase == Phase.Waiting and not core.is_filming: core.finish at
  of Want.Film:
    # Film that broke still writes its last pictures for while, and next one waits for that.
    if ask.number == 0: core.duties.add Duty.Cut
    elif not core.is_filming: core.duties.add Duty.Film
  of Want.Widen:
    core.is_wide = ask.number != 0
    core.duties.add(if core.is_wide: Duty.Widen else: Duty.Narrow)
  of Want.Search:
    if ask.number != 0: core.search at
    else:
      core.cease at
      core.heard.setLen 0
  of Want.Join:
    for heard in core.heard:
      if heard.address != ask.address: continue
      core.join at, heard.address, heard.name, heard.limb
      break
  of Want.Remove:
    if i >= 0 and core.phase == Phase.Idle: core.remove at, i
  of Want.Wear:
    if i >= 0 and ask.number in 1..ord(Limb.high): core.wear at, i, Limb(ask.number)
  of Want.Rest:
    if ask.number in 1..int(uint16.high):
      core.settings.minutes = ask.number
      core.is_dirty = true
  of Want.Place:
    core.settings.is_unplaced = ask.number == 0
    core.is_dirty = true
  of Want.Copy: core.duties.add Duty.Copy
  of Want.Forget: core.diary.forget
  of Want.Renew:
    if i >= 0 and core.phase == Phase.Idle and not core.bundle.isEmpty:
      core.members[i].link.renewal.want core.bundle
  core.sight(at)


func isPlaced*(core: Core): bool = not core.settings.is_unplaced
  ## Say whether person lets recording keep where phone is.


func count*(core: var Core, bytes: int) = core.written += bytes
  ## Take that disk got so many bytes more.


func film*(core: var Core; at, along: uint64; bytes: int) =
  ## Take picture that camera's file got.
  inc core.pictures
  core.count bytes
  if core.night.isSome: core.night.get.picture at, along
