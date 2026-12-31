## Show how app stands, and tell core what person wants: script of page that phone shows.
##
##   Core holds everything, and page asks it few times each second how all stands (`talks`).
##     So page that phone throws away and opens anew shows same thing at once.
##   Page writes only what changed, and draws strip only after packet of its band.
##   Phone stops timers of page that nobody sees (`Screen.kt`), and core records on without it.
##   Hot path: each ask, four times each second while something runs.
##     Linear in bands, with packets that came since: some 14 each second for each band.

{.experimental: "strictFuncs".}

import std/[dom, options, strutils, tables]

import ./talks
import ../capture/[bands, forms, packets, tallies]
import ../recorder/[brushes, places, strips, words]


type Card = object  #  Define card of band as page has it.
  element: Element
  strip: Strip
  tally: Tally  ## Hold which packets came, since band sends some twice, and starts anew at times.


const
  LANGUAGE_PAGE = Language.English  ## Name language of page, which has one so far.
  MS_BUSY = 250  ## Ask so often while bands or recording run.
  MS_IDLE = 1000  ## Ask so often else.

#  Hold what page has drawn, which handlers of browser reach.
var
  CARDS: OrderedTable[string, Card]  ## Hold cards by address of their band.
  HEARD: seq[Heard]  ## Hold bands that list shows now, so finger finds it still.
  ENDED: seq[Ended]  ## Hold how bands did in recording that page tells of now.
  PHASE_NOW = Phase.Idle
  TIMER: TimeOut


proc cross(line: cstring): cstring {.importjs: "phone.ask(#)".}
  ## Pass line to core by way of phone, and get its answer.

proc element(id: string): Element = document.getElementById(cstring(id))
  ## Find part of page.

func say(message: Message): string = LUT_WORDS_BY_MESSAGE[message][LANGUAGE_PAGE]
  ## Get words of message.

proc write(element: Element, text: string) =
  ## Write text where it changed, since browser lays page out anew for each write.
  if element.textContent != cstring(text): element.textContent = cstring(text)

proc show(element: Element, is_shown: bool) {.importjs: "#.hidden = !#".}
  ## Show element, or take it out of page.

proc isChecked(element: Element): bool {.importjs: "#.checked".}
proc check(element: Element, is_checked: bool) {.importjs: "#.checked = #".}
  ## Read and set whether box is ticked.

proc isHeld(element: Element): bool {.importjs: "(document.activeElement === #)".}
  ## Say whether person uses this control now, so that nothing writes over choice.


proc add(parent: Element; tag, class: string): Element {.discardable.} =
  ## Put new element on end of other.
  result = document.createElement(cstring(tag))
  result.className = cstring(class)
  parent.appendChild result


proc look(ask = Ask())
  ## Ask core how all stands, with wish of person where there is one, and show it.


proc want(want: Want; address = ""; number = 0) =
  ## Tell core what person wants.
  look Ask(want: want, address: address, number: number)



#[ Bands ]#

proc makeCard(address: string): Card =
  ## Write card of band, whose words `writeCard` puts in.
  let card = element("cards").add("section", "card")
  result.element = card
  let row = card.add("div", "row")
  row.add("span", "light")
  let limbs = row.add("select", "limb")
  for limb in Limb.LeadWristLeft..Limb.FollowAnkleRight:
    let option = limbs.add("option", "")
    option.value = cstring($ord(limb))
    option.textContent = cstring(LUT_MESSAGE_BY_LIMB[limb].say)
  limbs.setAttribute("aria-label", cstring(Message.WornOn.say))
  limbs.addEventListener("change", proc(event: Event) =
    want(Want.Wear, address, parseInt($event.target.value)))
  let remove = row.add("button", "remove")
  remove.textContent = cstring(Message.Remove.say)
  remove.addEventListener("click", proc(event: Event) = want(Want.Remove, address))
  card.add("canvas", "strip").setAttribute("role", "img")
  card.add("span", "sound").show(false)

  # Write line of how band stands, and one that offers it newer program.
  let line = card.add("div", "ends")
  line.add("span", "state")
  line.add("span", "name")
  let
    older = card.add("div", "ends older")
    renew = older.add("span", "hint")
    act = older.add("button", "renew")
  renew.textContent = cstring(Message.OlderProgram.say)
  act.textContent = cstring(Message.UpdateBand.say)
  act.addEventListener("click", proc(event: Event) = want(Want.Renew, address))


proc part(card: Card, class: string): Element = card.element.querySelector(cstring("." & class))
  ## Find part of card by its class.


func standShown(worn: Worn): string =
  ## Say how band stands: what its program needs first, and then how its link is.
  case worn.renewing
  of Renewing.Sending: return LANGUAGE_PAGE.updateShown(worn.share)
  of Renewing.Refused: return Message.PressButton.say
  of Renewing.Waiting: return Message.UpdateWaits.say
  of Renewing.Whole: return Message.StartsProgram.say
  of Renewing.Failed: return Message.UpdateFailed.say
  of Renewing.None, Renewing.Older: discard
  case worn.standing
  of Standing.None, Standing.Joining: Message.Joining.say
  of Standing.Broken: Message.BrokenNight.say
  of Standing.Linked:
    if worn.came == 0: Message.WaitsForPackets.say
    else: LANGUAGE_PAGE.linkShown(worn.lost, float(worn.behind) / 1000.0, worn.is_live)


proc writeCard(card: var Card, worn: Worn) =
  ## Write how band stands, and draw its strip where packets came.
  card.element.setAttribute("data-standing", cstring($worn.standing))
  card.element.style.setProperty("--light", cstring(worn.limb.light))
  let limb = card.part("limb")
  if not limb.isHeld: limb.value = cstring($ord(worn.limb))
  card.part("name").write worn.name
  card.part("state").write worn.standShown
  card.part("older").show(
    worn.renewing in {Renewing.Older, Renewing.Failed} and PHASE_NOW == Phase.Idle)
  card.part("remove").show(PHASE_NOW == Phase.Idle)
  let strip = card.part("strip")
  strip.setAttribute(
    "aria-label", cstring(LANGUAGE_PAGE.stripShown(LUT_MESSAGE_BY_LIMB[worn.limb].say)))
  if worn.sent.len == 0: return
  for sent in worn.sent:
    let packet = sent.packet.unpack
    if packet.isNone: continue
    if card.tally.tell(packet.get.sequence, packet.get.tick) == Coming.Anew: card.strip = Strip()
    card.strip.add packet.get
  strip.draw(card.part("sound"), card.strip)


proc writeRow(list: Element, heard: Heard) =
  ## Write line of band that search hears, with button that adds it.
  ##   Routine of its own gives each button its own address: in loop, all would share last one.
  let
    row = list.add("div", "ends")
    line = row.add("span", "")
    add = row.add("button", "")
  var words = heard.name
  if heard.is_near: words.add ", " & Message.VeryNear.say
  if heard.limb != Limb.None:
    words.add ", " & LANGUAGE_PAGE.lastShown(LUT_MESSAGE_BY_LIMB[heard.limb].say)
  line.textContent = cstring(words)
  add.textContent = cstring(Message.Add.say)
  add.addEventListener("click", proc(event: Event) = want(Want.Join, heard.address))


proc writeHeard(sight: Sight) =
  ## List bands that search hears and nobody chose, which stand still while list is same.
  if sight.heard == HEARD: return
  HEARD = sight.heard
  let list = element("heard")
  list.textContent = ""
  for heard in sight.heard: list.writeRow heard



#[ Recording ]#

func noticeShown(sight: Sight): string =
  ## Say what went wrong, or nothing.
  case sight.notice
  of Notice.None: (if sight.is_on: "" else: Message.RadioIsOff.say)
  of Notice.NoRadio: Message.NoSearch.say
  of Notice.NoLocation: Message.LocationIsOff.say
  of Notice.NoAnswer: LANGUAGE_PAGE.answerShown(sight.detail)
  of Notice.Refused: LANGUAGE_PAGE.refusedShown(sight.detail)
  of Notice.Full: Message.PhoneFull.say
  of Notice.NoCamera: Message.NoCamera.say
  of Notice.Broke: LANGUAGE_PAGE.brokeShown(Message.AppBroke.say, sight.detail)
  of Notice.FilmBroke: LANGUAGE_PAGE.brokeShown(Message.FilmBroke.say, sight.detail)
  of Notice.SoundBroke: LANGUAGE_PAGE.brokeShown(Message.SoundBroke.say, sight.detail)
  of Notice.FileBroke: LANGUAGE_PAGE.brokeShown(Message.FileBroke.say, sight.detail)
  of Notice.FileCut: LANGUAGE_PAGE.brokeShown(Message.FileCut.say, sight.detail)


proc writeKept(sight: Sight) =
  ## Say what last night left, once its files are closed.
  let is_kept = sight.phase == Phase.Idle and sight.name.len > 0
  element("kept").show(is_kept)
  if not is_kept: return
  element("kept-line").write(
    LANGUAGE_PAGE.keptShown(sight.name, sight.seconds, sight.megabytes))
  element("kept-muted").show(sight.muted > 0)
  element("kept-muted").write LANGUAGE_PAGE.mutedShown(sight.muted)
  if sight.ended == ENDED: return
  ENDED = sight.ended
  let list = element("kept-bands")
  list.textContent = ""
  for ended in sight.ended:
    list.add("li", "").textContent = cstring(
      LUT_MESSAGE_BY_LIMB[ended.limb].say & ": " &
      LANGUAGE_PAGE.wornShown(ended.came, ended.breaks, ended.longest))


proc show(sight: Sight) =
  ## Write whole page as things stand.
  PHASE_NOW = sight.phase
  document.documentElement.setAttribute("data-phase", cstring($sight.phase))
  document.documentElement.setAttribute("data-finds", cstring($(sight.heard.len > 0)))
  let is_idle = sight.phase == Phase.Idle
  element("title").show(is_idle)  # Time stands in its place while recording runs.
  # Sentence stays while list holds bands, so no button moves as first one joins.
  element("lede").show(is_idle and (sight.worn.len == 0 or sight.heard.len > 0))
  let trouble = sight.noticeShown
  element("notice").write trouble
  element("notice").show(trouble.len > 0)

  # Write recording: what one press does now, how long it runs, and what it takes.
  let go = element("go")
  go.write(case sight.phase
    of Phase.Idle: Message.Start.say
    of Phase.Starting, Phase.Recording: Message.Stop.say
    of Phase.Waiting: Message.SaveNow.say
    of Phase.Saving: Message.ClosesFiles.say)
  go.disabled = sight.phase == Phase.Saving
  element("elapsed").write(if is_idle: "" else: LANGUAGE_PAGE.nightShown(sight.seconds))
  element("stand").show(not is_idle)
  element("stand").write(case sight.phase
    of Phase.Waiting: Message.WaitsNearby.say
    of Phase.Recording:
      LANGUAGE_PAGE.standShown(sight.quiet, sight.battery, sight.megabytes) &
        (if sight.is_filming: ", " & LANGUAGE_PAGE.filmShown(sight.films, sight.pictures) else: "")
    of Phase.Idle, Phase.Starting, Phase.Saving: "")
  element("muted").show(not is_idle and sight.muted > 0)
  element("muted").write LANGUAGE_PAGE.mutedShown(sight.muted)
  element("films").show(sight.phase == Phase.Recording)
  element("film").write((if sight.is_filming: Message.EndFilm else: Message.Film).say)
  element("wide").show(sight.is_filming and sight.is_widenable)
  element("wide").write((if sight.is_wide: Message.UsualLens else: Message.WideLens).say)
  writeKept sight

  # Write bands: those that person chose, and those that search hears.
  var gone: seq[string]
  for address in CARDS.keys:
    var is_worn = false
    for worn in sight.worn: is_worn = is_worn or worn.address == address
    if not is_worn: gone.add address
  for address in gone:
    CARDS[address].element.remove
    CARDS.del address
  for worn in sight.worn:
    if worn.address notin CARDS: CARDS[worn.address] = makeCard(worn.address)
    CARDS[worn.address].writeCard worn
  element("search").show(sight.is_on)
  element("search-line").write(
    if not sight.is_searching: ""
    elif sight.others == 0: Message.LooksForBands.say
    else: Message.LooksForBands.say & " " & LANGUAGE_PAGE.othersShown(sight.others) & ".")
  element("look").write((if sight.is_searching: Message.StopLooking else: Message.LookForBands).say)
  element("look").setAttribute("data-is-on", cstring($sight.is_searching))
  writeHeard sight

  # Write what person set.
  if not element("rest").isHeld: element("rest").value = cstring($sight.minutes)
  element("place").check sight.is_placed
  element("placing").show(is_idle)  # It counts from next start on.


proc look(ask = Ask()) =
  if not TIMER.isNil: clearTimeout(TIMER)
  let sight = cross(ask.toForm.toLine).toBytes.toThing(Sight)
  if sight.isSome: show sight.get
  let is_busy = sight.isSome and (sight.get.worn.len > 0 or sight.get.phase != Phase.Idle)
  TIMER = setTimeout(proc() = look(), if is_busy: MS_BUSY else: MS_IDLE)


proc main() =
  ## Let each control say what person wants.
  proc wire(id, event: string; does: proc(target: Element)) =
    let control = element(id)
    control.addEventListener(cstring(event), proc(event: Event) = does(control))
  wire("go", "click", proc(target: Element) =
    want(case PHASE_NOW
      of Phase.Idle: Want.Start
      of Phase.Waiting: Want.Save
      of Phase.Starting, Phase.Recording, Phase.Saving: Want.Stop))
  wire("film", "click", proc(target: Element) =
    want(Want.Film, number = ord($target.textContent == Message.Film.say)))
  wire("wide", "click", proc(target: Element) =
    want(Want.Widen, number = ord($target.textContent == Message.WideLens.say)))
  wire("look", "click", proc(target: Element) =
    want(Want.Search, number = ord($target.getAttribute("data-is-on") != "true")))
  wire("rest", "change", proc(target: Element) =
    want(Want.Rest, number = parseInt($target.value)))
  wire("place", "change", proc(target: Element) = want(Want.Place, number = ord(target.isChecked)))
  wire("copy", "click", proc(target: Element) = want(Want.Copy))
  wire("forget", "click", proc(target: Element) = want(Want.Forget))
  look()


when isMainModule: main()
