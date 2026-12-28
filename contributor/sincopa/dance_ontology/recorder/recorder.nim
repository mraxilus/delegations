## Record up to four bands at once, and save all that came as one file.
##
##   Person connects each band on card of its limb, starts, dances, and stops.
##   Page keeps each packet as it came, with moment it came at (`capture/recordings`).
##     It opens packets for picture and figures alone, and none of that reaches file.
##   Recording stays in memory until it is saved, and after that until next one starts.
##     Cost: page that is closed or that dies loses dance. Browser asks before it closes.
##     Cost: four bands and four minutes take some 3 MB. Expected, and unmeasured with bands.
##   Band that goes out of reach is linked again by itself, and then sends what it kept.
##   Hot path: each packet, 14 times each second for each band.
##     Constant: one unpacking, one piece on end of file, and columns that it touches.
##     Each strip is drawn at most once each frame, and only after packet of its band.
##   Nothing runs while no band is linked: neither frame nor timer.
##   Errors of browser are none of Nim's, so each `except` here names no type.
##     One that names its type lets them through. Drive of page holds that.

{.experimental: "strictFuncs".}

import std/[asyncjs, dom, math, options, strutils, times]

import ./[bluetooth, places, strips, words]
import ../capture/[bands, packets, recordings]


type  #  Define cards, and recording that they fill.
  Standing {.pure.} = enum  ## Define how band of card stands to page.
    Empty, Joining, Linked, Broken

  Card = object  ## Define card of one limb, and band that is on it.
    standing: Standing
    device: Device  ## Hold band; nil where card is empty.
    limb: Characteristic  ## Hold what band is told its limb by; nil until it is linked.
    trouble: Option[Message]  ## Say why last band did not come on card.
    strip: Strip
    last: Option[uint32]  ## Hold sequence of last packet.
    lost: int  ## Count packets that never came.
    count: int  ## Count readings since figures were last written.
    readings: int  ## Hold how many came each second between last two writings.
    ms_least: float  ## Hold least that arrival is ahead of clock of board, in milliseconds.
    ms_behind: float  ## Hold how much later than that last packet came.
    ms_last: float  ## Hold moment at which it came.
    place: Option[int]  ## Hold place among bands of recording; none until it is told of.

  Tape = object  ## Define recording as it stands in memory, piece after piece.
    parts: seq[Data]
    bytes: int
    bands: int  ## Count bands told of.
    started: DateTime
    ms_started: float
    seconds: int  ## Hold how long it took; counts on while it runs.


const
  LANGUAGE_PAGE = Language.English  ## Name language of page, which has one so far.
  MS_SECOND = 1000  ## Write figures once each second.
  SECONDS_BEHIND = 0.5  ## Say that band is behind past this: radio waits less while it holds.
  TURN_MOST = 15.0  ## Draw turn up to so many radians per second: arm in fast spin.
  LEVEL_LEAST = 40.0  ## Draw loudness from level of quiet room.
  LEVEL_MOST = 165.0  ## Draw loudness up to clap by band.
  SHARE_TURN = 0.62  ## Give turn so much of height of strip, and loudness rest.

#  Hold page's mutable state, which handlers of browser read and change.
#    Browser calls handlers with nothing of their own, so state lives here.
var
  CARDS: array[Place, Card]
  WEARING_CHOSEN = Wearing.WristsOfBoth  ## Hold where person wears bands.
  TAPE_PAGE: Option[Tape]  ## Hold recording that runs, or last one that ran.
  IS_RECORDING = false
  IS_FRAME_ASKED = false  ## Say that next frame draws strips already.
  DIRTY: set[Place]  ## Hold cards whose strip changed since last frame.
  TIMER: Interval  ## Hold timer of figures; nil while no band is linked.
  MS_WRITTEN = 0.0  ## Hold moment at which figures were last written.
  SAVED = ""  ## Hold what page says of last file.


proc msNow(): float {.importjs: "performance.now(@)".}
  ## Read clock of page, in milliseconds since page opened; it never steps back.

proc msOrigin(): float {.importjs: "performance.timeOrigin@".}
  ## Read moment at which page opened, in milliseconds since start of 1970.

proc keepAwake() {.importjs: "navigator.wakeLock?.request('screen').catch(() => {})@".}
  ## Ask screen to stay on, so computer does not sleep while it records.

proc download(parts: seq[Data], name: cstring) {.importjs: """
((parts, name) => {
  const link = document.createElement('a');
  link.href = URL.createObjectURL(new Blob(parts, { type: 'application/octet-stream' }));
  link.download = name;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 60000);
})(#, #)""".}
  ## Give file to browser, which saves it where it saves each download.

proc colour(element: Element): cstring {.importjs: "getComputedStyle(#).color".}
  ## Read colour that style sheet gives element, in theme that page shows now.

type Brush {.importjs: "CanvasRenderingContext2D".} = ref object  ## Define what draws on canvas.

proc brush(canvas: Element): Brush {.importjs: "#.getContext('2d')".}
  ## Get what draws on canvas.

proc dip(brush: Brush, colour: cstring) {.importjs: "#.fillStyle = #".}
  ## Set colour that brush fills with.

proc size(canvas: Element; width, height: int) {.
  importjs: "{ const canvas = #; canvas.width = #; canvas.height = #; }"
.}
  ## Set how many points canvas has, which clears it too.

proc fill(brush: Brush; x, y, width, height: float) {.importjs: "#.fillRect(#, #, #, #)".}
  ## Fill rectangle.

proc ratioScreen(): float {.importjs: "(window.devicePixelRatio || 1)@".}
  ## Read how many points of screen one length of page has.



#[ Words ]#

func say(message: Message): string = LUT_WORDS_BY_MESSAGE[message][LANGUAGE_PAGE]
  ## Get words of message, in language of page.


proc limb(place: Place): Limb = LUT_LIMBS_BY_WEARING[WEARING_CHOSEN][place]
  ## Get limb that card stands for now.


proc element(place: Place, part: string): Element = document.getElementById(cstring(place.id(part)))
  ## Find part of card.


proc write(element: Element, text: string) =
  ## Write text where it changed, since browser lays page out anew for each write.
  if element.textContent != cstring(text): element.textContent = cstring(text)


proc show(element: Element, is_shown: bool) {.importjs: "#.hidden = !#".}
  ## Show element, or take it out of page.



#[ Cards ]#

proc drawStrip(place: Place) =
  ## Draw last ten seconds of band, newest at right: turn upward, loudness below it.
  ##   Turn takes root of its share, so slow limb still shows beside fast one.
  let
    canvas = place.element("strip")
    (width, height) = (
      int(float(canvas.clientWidth) * ratioScreen()),
      int(float(canvas.clientHeight) * ratioScreen()))
  canvas.size(width, height)
  let
    brush = canvas.brush
    middle = float(height) * SHARE_TURN
  func root(share: float): float = sqrt(clamp(share, 0.0, 1.0))
  for (part, is_turn) in [("strip", true), ("sound", false)]:
    brush.dip place.element(part).colour
    for back in 0..<COLUMNS:
      let
        column = CARDS[place].strip[back]
        x = floor(float(width * (COLUMNS - 1 - back)) / COLUMNS)  # Whole points leave no seam.
        wide = floor(float(width * (COLUMNS - back)) / COLUMNS) - x
      if is_turn:
        let tall = root(float(column.turn) / TURN_MOST) * (middle - 1.0)
        brush.fill(x, middle - tall, wide, tall)
      else:
        let
          share = (float(column.level) - LEVEL_LEAST) / (LEVEL_MOST - LEVEL_LEAST)
          tall = clamp(share, 0.0, 1.0) * (float(height) - middle - 2.0)
        brush.fill(x, middle + 2.0, wide, tall)


proc drawDirty(time: float) =
  ## Draw each strip that changed since last frame.
  IS_FRAME_ASKED = false
  for place in Place:
    if place in DIRTY: place.drawStrip
  DIRTY = {}


proc askFrame(place: Place) =
  ## Ask for strip in next frame, however many packets come before it.
  DIRTY.incl place
  if IS_FRAME_ASKED: return
  IS_FRAME_ASKED = true
  discard window.requestAnimationFrame(drawDirty)


proc writeCard(place: Place) =
  ## Write how band of card stands.
  template card: untyped = CARDS[place]
    ## Alias card, since `let` of object copies it.
  let is_linked = card.standing == Standing.Linked and card.last.isSome
  place.element("card").setAttribute("data-standing", cstring($card.standing))
  place.element("name").write(if card.device.isNil: "" else: $card.device.name)
  place.element("state").write(case card.standing
    of Standing.Empty: (if card.trouble.isSome: card.trouble.get else: Message.NoBand).say
    of Standing.Joining: Message.Joining.say
    of Standing.Broken: Message.Broken.say
    of Standing.Linked: (if card.last.isSome: "" else: Message.WaitsForPackets.say))
  place.element("facts").show(is_linked)
  if is_linked:
    place.element("readings").write LANGUAGE_PAGE.readingsShown(card.readings)
    place.element("lost").write LANGUAGE_PAGE.lostShown(card.lost)
    place.element("lost").setAttribute("data-is-wrong", cstring($(card.lost > 0)))
    let behind = (card.ms_behind + msNow() - card.ms_last) / MS_SECOND  # Age of newest reading.
    place.element("behind").write(
      if behind > SECONDS_BEHIND: LANGUAGE_PAGE.behindShown(behind) else: Message.UpToDate.say)
  place.element("connect").show(card.standing == Standing.Empty)
  place.element("remove").show(card.standing in {Standing.Linked, Standing.Broken})
  place.element("where").show(card.standing in {Standing.Linked, Standing.Broken})
  place.element("remove").disabled = IS_RECORDING
  place.element("move").disabled = IS_RECORDING


proc writeBar() =
  ## Write how recording stands.
  var is_any = false
  for card in CARDS: is_any = is_any or card.standing == Standing.Linked
  document.getElementById("wearing").disabled = IS_RECORDING
  let start = document.getElementById("start")
  start.write(if IS_RECORDING: Message.Stop.say else: Message.Start.say)
  start.disabled = not (is_any or IS_RECORDING)
  document.documentElement.setAttribute("data-is-recording", cstring($IS_RECORDING))
  document.getElementById("elapsed").write(
    if IS_RECORDING: LANGUAGE_PAGE.elapsedShown(TAPE_PAGE.get.seconds) else: "")
  document.getElementById("saved").write(
    if IS_RECORDING: Message.KeepOpen.say
    elif not is_any and SAVED.len == 0: Message.NeedsBand.say
    else: SAVED)
  document.getElementById("again").show(not IS_RECORDING and TAPE_PAGE.isSome)


proc writeFigures() =
  ## Write figures of last second, or of however long timer took.
  let
    ms = msNow()
    seconds = max(ms - MS_WRITTEN, 1.0) / MS_SECOND
  MS_WRITTEN = ms
  for place in Place:
    CARDS[place].readings = int(round(float(CARDS[place].count) / seconds))
    CARDS[place].count = 0
    place.writeCard
  if IS_RECORDING: TAPE_PAGE.get.seconds = int((msNow() - TAPE_PAGE.get.ms_started) / MS_SECOND)
  writeBar()


proc writeAll() =
  ## Write page, and let figures run only while some band is linked.
  var is_any = IS_RECORDING
  for place in Place:
    is_any = is_any or CARDS[place].standing == Standing.Linked
    place.writeCard
  writeBar()
  if is_any and TIMER.isNil:
    MS_WRITTEN = msNow()
    TIMER = setInterval(writeFigures, MS_SECOND)
  elif not is_any and not TIMER.isNil:
    clearInterval(TIMER)
    TIMER = nil



#[ Packets ]#

proc keep(piece: string) =
  ## Put piece on end of recording.
  let part = piece.toData
  TAPE_PAGE.get.parts.add part
  TAPE_PAGE.get.bytes += piece.len


proc arrive(place: Place, data: Data) =
  ## Take packet of band on card: keep it as it came, then read it for picture and figures.
  let
    ms = msNow()
    bytes = data.toBytes
  template card: untyped = CARDS[place]
    ## Alias card, since `let` of object copies it.
  if IS_RECORDING:
    if card.place.isNone:
      # Tell of band before its first packet, so reader knows whose it is.
      card.place = some(TAPE_PAGE.get.bands)
      inc TAPE_PAGE.get.bands
      keep Band(name: $card.device.name, limb: place.limb).toPiece
    let at = uint64((msOrigin() + ms) * 1000.0)
    keep Arrival(band: card.place.get, at: at, packet: bytes).toPiece

  # Read what packet tells, and how long radio held it.
  let packet = bytes.unpack
  if packet.isNone: return
  let
    sequence = packet.get.sequence
    is_anew = card.last.isNone or sequence <= card.last.get
    ms_ahead = ms - float(packet.get.tick + uint64(packet.get.span)) / 1000.0
  if is_anew or ms_ahead < card.ms_least: card.ms_least = ms_ahead
  if not is_anew: card.lost += int(sequence - card.last.get) - 1
  card.last = some(sequence)
  card.ms_behind = ms_ahead - card.ms_least
  card.ms_last = ms
  card.count += packet.get.count
  card.strip.add packet.get
  place.askFrame



#[ Bands ]#

proc card(device: Device): Option[Place] =
  ## Find card that band is on now, since person can move it.
  for place in Place:
    if not CARDS[place].device.isNil and CARDS[place].device.id == device.id: return some(place)


proc link(device: Device) {.async.} =
  ## Link to band, tell it its limb, and ask it for packets.
  let
    server = await device.connect
    service = await server.service(NAME_SERVICE)
    limb_told = await service.characteristic(NAME_LIMB)
    packets = await service.characteristic(NAME_PACKETS)
  packets.onValue(proc(data: Data) =
    let place = device.card
    if place.isSome: place.get.arrive(data))
  discard await packets.startTelling
  let place = device.card
  if place.isNone: return  # Person took it off again meanwhile.
  CARDS[place.get].limb = limb_told
  CARDS[place.get].standing = Standing.Linked
  await limb_told.write(uint8(ord(place.get.limb)))
  writeAll()


proc linkAgain(device: Device) {.async.} =
  ## Try each second to link band that went out of reach, until it is back or taken off.
  while device.card.isSome and CARDS[device.card.get].standing == Standing.Broken:
    try:
      await device.link
      return
    except: discard  # Band is still out of reach.
    await newPromise(proc(resolve: proc()) = discard setTimeout(resolve, MS_SECOND))


proc lose(device: Device) =
  ## Say that band went out of reach, and look for it.
  let place = device.card
  if place.isNone or CARDS[place.get].standing != Standing.Linked: return
  CARDS[place.get].standing = Standing.Broken
  writeAll()
  discard device.linkAgain


proc join(place: Place) {.async.} =
  ## Let person choose band for this card, and link it.
  var device: Device
  CARDS[place] = Card()
  try: device = await ask(NAME_SERVICE)
  except:
    CARDS[place].trouble = some(Message.ChoseNone)
    writeAll()
    return
  if device.card.isSome:
    CARDS[place].trouble = some(Message.AlreadyWorn)
    writeAll()
    return
  CARDS[place] = Card(standing: Standing.Joining, device: device)
  writeAll()
  try:
    await device.link
    device.onLost(proc() = device.lose)
  except:
    CARDS[place] = Card(trouble: some(Message.JoinFailed))
    writeAll()


proc remove(place: Place) =
  ## Take band off its card, and let it go.
  let device = CARDS[place].device
  CARDS[place] = Card()
  place.askFrame
  writeAll()
  if not device.isNil: device.release


proc tellLimbs() =
  ## Tell each linked band its limb, so that its light changes with its card.
  for place in Place:
    if CARDS[place].standing == Standing.Linked:
      discard CARDS[place].limb.write(uint8(ord(place.limb)))


proc nameCards() =
  ## Write limb of each card: its name, its light, and names among which band can move.
  for place in Place:
    let card = place.element("card")
    card.setAttribute("data-limb", cstring($ord(place.limb)))
    card.style.setProperty("--light", cstring(place.limb.light))
    let name = LUT_MESSAGE_BY_LIMB[place.limb].say
    place.element("limb").write name
    place.element("strip").setAttribute("aria-label", cstring(LANGUAGE_PAGE.stripShown(name)))
    for other in Place: other.element("to-" & $ord(place)).write name


proc move(place: Place, to: Place) =
  ## Swap bands of two cards, and tell each band where it is now.
  place.element("move").value = cstring($ord(place))  # Card stays, and band alone moves.
  if place == to: return
  swap(CARDS[place], CARDS[to])
  for changed in [place, to]: changed.askFrame
  tellLimbs()
  writeAll()


proc wear(wearing: Wearing) =
  ## Let cards stand for other limbs, and tell each band.
  WEARING_CHOSEN = wearing
  nameCards()
  tellLimbs()
  for place in Place: place.askFrame



#[ Recording ]#

proc save() =
  ## Save recording as file, named by moment at which it started.
  let
    started = TAPE_PAGE.get.started
    name = LANGUAGE_PAGE.fileShown(
      started.year, ord(started.month), started.monthday, started.hour, started.minute,
      started.second)
  download(TAPE_PAGE.get.parts, cstring(name))
  SAVED = LANGUAGE_PAGE.savedShown(name, TAPE_PAGE.get.seconds, float(TAPE_PAGE.get.bytes) / 1e6)


proc toggle() =
  ## Start recording, or stop it and save it.
  if IS_RECORDING:
    TAPE_PAGE.get.seconds = int((msNow() - TAPE_PAGE.get.ms_started) / MS_SECOND)
    IS_RECORDING = false
    save()
  else:
    TAPE_PAGE = some(Tape(started: now(), ms_started: msNow()))
    keep LINE_FORMAT
    for card in CARDS.mitems:
      card.place = none(int)
      card.lost = 0
    IS_RECORDING = true
    keepAwake()
  writeAll()


proc guard(event: Event) =
  ## Make browser ask before it closes page that still records.
  if IS_RECORDING: event.preventDefault()


proc wire(place: Place) =
  ## Let controls of card do what they say.
  place.element("connect").addEventListener("click", proc(event: Event) = discard place.join)
  place.element("remove").addEventListener("click", proc(event: Event) = place.remove)
  place.element("move").addEventListener("change", proc(event: Event) =
    place.move(Place(parseInt($event.target.value))))


proc main() {.async.} =
  ## Wire page, and say at once where browser or radio cannot serve it.
  document.documentElement.setAttribute("lang", cstring($LANGUAGE_PAGE))
  for place in Place: place.wire
  document.getElementById("wearing").addEventListener("change", proc(event: Event) =
    wear(Wearing(parseInt($event.target.value))))
  nameCards()
  document.getElementById("start").addEventListener("click", proc(event: Event) = toggle())
  document.getElementById("again").addEventListener("click", proc(event: Event) = save())
  window.addEventListener("beforeunload", guard)
  writeAll()
  let trouble = document.getElementById("trouble")
  if not isOffered(): trouble.write Message.NoInterface.say
  elif not await availability(): trouble.write Message.NoRadio.say
  else: return
  trouble.show(true)
  for place in Place: place.element("connect").disabled = true


when isMainModule:
  discard main()
