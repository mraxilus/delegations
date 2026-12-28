## Turn events of page into signals of one dialogue, and draw what dialogue holds.
##   No rule of any act stands here, so page could be terminal or window system in its place.
##   Pointer gives whole act in one motion: drag moves, flick pushes, corner sizes, bare desk draws.
##     Every other act of pointer goes through names in strip, as eyes and one button go.
##   Eyes aim hand always, and rest one second only where page offers choice.
##     Bare place is no choice, so rest there puts mark, and button beside mark takes it.
##     Cost: place takes two rests by eyes alone, and one look with key.
##   Words that point take hand as it stands when each is heard or typed.
##   Eyes are stand-in: pointer that rests, and that no press counts from (no tracker tried it).
##   Cost: whole strip is built anew after each signal, which holds under 40 nodes.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options, sequtils, strutils]

import ../src/tailor

import ./[browser, desks, desks_shown]


type  #  Define views of page, and motions of pointer.
  Mark {.pure.} = enum  ## Define how medium did act in this visit.
    NotYet, Together, Alone

  View {.pure.} = enum  ## Define what page shows, each under its tab.
    Desk = "desk"
    Text = "text"
    Ways = "ways"

  Motion {.pure.} = enum  ## Define what pointer that is down does.
    None, Tap, Move, Size, Draw, Swipe

  Moment = tuple[x, y, time: float]  ## Define place of pointer in window, and when.


const  #  Fix keys, pauses and drawings.
  KEY_FILE = cstring("tailor-desk-file")
  KEY_LANGUAGE = cstring("tailor-language")
  FILE_SAVED = cstring("desk.nif.txt")
    ## Name file that page saves; host refuses `.nif`.
  KEYS_ACT: array[Act, char] = ['m', 'p', 's', 'j', 'd', 'w', 'r']  ## Hold key of each act.
  PAUSE_REST = 1000  ## Bound time that eyes rest on choice before it acts, in milliseconds.
  PAUSE_SCAN = 1100  ## Bound time that one button waits on each choice, in milliseconds.
  PAUSE_LONG = 650  ## Bound time that finger stays down to leave act, in milliseconds.
  PAUSE_JOIN = 900.0  ## Bound time in which typing in file counts as one act, in milliseconds.
  PAUSE_CLOCK = 30_000  ## Bound time between two looks at clock, in milliseconds.
  PIXELS_DRAG = 6.0  ## Bound travel past which press is no tap.
  PIXELS_TAP = 12.0  ## Bound travel within which swipe is tap.
  PIXELS_SHORT = 16.0  ## Bound travel that makes one step of short swipe.
  PIXELS_STEP = 44.0  ## Bound travel of each step of long swipe.
  PIXELS_REST = 26.0  ## Bound travel within which eyes still rest.
  PIXELS_DOUBLE = 30.0  ## Bound travel between two taps of one double tap.
  TIME_FLICK = 220.0  ## Bound time under which drag is flick, in milliseconds.
  TIME_DOUBLE = 380.0  ## Bound time between two taps of one double tap, in milliseconds.
  LETTERS_ANSWER = 64  ## Bound act that answer writes whole.
  LETTERS_LARGE = 24  ## Bound note whose words stand large.
  DRAWN_CLOCK = """<svg class="whole" viewBox="0 0 100 100" fill="none" stroke="currentColor"
    stroke-linecap="round"><circle cx="50" cy="50" r="46" stroke="var(--rule)"
    stroke-width="2.5"/><path stroke="var(--muted)" stroke-width="2.5"
    d="M50 9v5M50 86v5M9 50h5M86 50h5"/><path class="hours" stroke-width="5" d="M50 50V29"/><path
    class="minutes" stroke-width="3" d="M50 50V18"/><circle cx="50" cy="50" r="3"
    fill="currentColor" stroke="none"/></svg>"""
  DRAWN_PICTURE = """<svg viewBox="0 0 120 80" preserveAspectRatio="xMidYMid slice"><path
    fill="light-dark(#dfe5ee, #232b39)" d="M0 0h120v80H0z"/><circle cx="88" cy="24" r="9"
    fill="light-dark(#fbfbfa, #98a2b3)"/><path fill="light-dark(#b9c3d2, #344054)"
    d="M0 58 30 30l18 17 20-24 52 40v17H0z"/><path fill="light-dark(#8c99ad, #475670)"
    d="M0 68q30-16 62-5t58-7v24H0z"/></svg>"""
  DRAWN_CUP = """<svg class="whole" viewBox="0 0 100 80" fill="none" stroke="currentColor"
    stroke-width="4" stroke-linejoin="round" stroke-linecap="round"><path fill="var(--wash)"
    d="M22 24h48v22a18 18 0 0 1-18 18H40a18 18 0 0 1-18-18z"/><path
    d="M70 30h6a9 9 0 0 1 0 18h-6"/><path stroke="var(--rule)" d="M14 74h64"/><path
    stroke="var(--muted)" stroke-width="3" d="M37 6q-5 5 0 10M53 6q-5 5 0 10"/></svg>"""


var  #  Hold state of page; it has one person and one desk, so state is global.
  TALK: Dialogue[Desk, Act]
  LANGUAGE_PAGE = Language.English
  VIEW_SHOWN = View.Desk
  MARKS: array[Act, array[Medium, Mark]]
  RAN_LAST = none(Ran[Act])  ## Hold act that marks counted last.
  BY_LAST = Medium.Touch  ## Hold medium that gave last signal.
  MOTION_NOW = Motion.None
  MOTION_THING = none(string)
  MOTION_FROM, MOTION_LAST, TAP_LAST: Moment
  MOTION_GRAB: Point  ## Hold units from pointer to middle of thing that it holds.
  MOTION_STROKE: seq[Point]
  IS_MOTION_DONE: bool  ## Tell whether swipe ended its act, so rest of it counts for nothing.
  IS_MOTION_STEPPED: bool  ## Tell whether swipe went step already.
  MOTION_TIMER, REST_TIMER, SCAN_TIMER: int
  IS_EYES, IS_SWIPES, IS_SINGLE, IS_HEARING, IS_LETTERS: bool
  REST: JsObject  ## Hold choice that eyes rest on.
  REST_FROM, GAZE: tuple[x, y: float]
  IS_SETTLING = false  ## Tell whether eyes rest on bare place now.
  MARK_EYES = none(Point)  ## Hold place that eyes rested at, which waits for its button.
  SCAN_GROUP = none(int)  ## Hold group that one button is in; none while it steps through groups.
  SCAN_AT, SCAN_IDLE: int
  FILE_TIME = -1e9
  IS_FILE_EDITED = false  ## Tell whether person writes in file, so page leaves its text alone.
  DOWNLOADS: JsObject



#[ Drawing ]#

proc shown(words: Words): cstring =
  ## Read words in language of page.
  let text = words[LANGUAGE_PAGE]
  cstring(when IS_FALSE_LANGUAGE: text.dressed else: text)


proc percent(share: float): cstring = cstring(formatFloat(share * 100, ffDecimal, 3) & "%")
  ## Write share of desk.


proc put(node: JsObject, at: Point, size = none(int)) =
  ## Put node at place, as wide and high as its size.
  node.style.left = percent((float(at.x) + 0.5) / float(UNITS))
  node.style.top = percent((float(at.y) + 0.5) / float(UNITS))
  if size.isNone: return
  node.style.width = percent(size.get / SPLIT)
  node.style.height = node.style.width


func toPath(stroke: seq[Point]): string =
  ## Write stroke as path; line of hand is rounded, and line of cells keeps its corners.
  func pair(x, y: float): string =
    ## Write place at middle of its unit.
    formatFloat(x + 0.5, ffDecimal, 1) & " " & formatFloat(y + 0.5, ffDecimal, 1)
  func pair(point: Point): string = pair(float(point.x), float(point.y))
    ## Write place.
  result = "M" & stroke[0].pair
  if stroke.len < 3 or stroke.allIt(it.toDigits.len == 2):
    for point in stroke[1..^1]: result.add "L" & point.pair
    return

  # Bend at each place, and pass middle between two of them.
  for i in 1 ..< stroke.high:
    let
      (a, b) = (stroke[i], stroke[i + 1])
      goal = if i == stroke.high - 1: b.pair else: pair((a.x + b.x) / 2, (a.y + b.y) / 2)
    result.add "Q" & a.pair & " " & goal


func held(talk: Dialogue[Desk, Act]): Option[string] =
  ## Name thing that act in making, or next one, goes to.
  for given in talk.given:
    if given.part.kind == Kind.Thing: return some(given.part.thing)


func isNear(talk: Dialogue[Desk, Act], name: string): bool =
  ## Tell whether hand is on thing, where that means something.
  let is_told = talk.act.isNone or talk.isReady or talk.isWanting({Kind.Thing})
  is_told and talk.near == some(name)


func isPlacing(talk: Dialogue[Desk, Act]): bool = talk.isWanting({Kind.Place, Kind.Stroke})
  ## Tell whether act wants place next.


proc nodeThing(name: string): JsObject =
  ## Find card of thing; null for line, and for thing that is gone.
  for node in all(".thing"):
    if $node.data("thing") == name: return node


proc makeCard(thing: Thing): JsObject =
  ## Build card of thing, with drawing or words on its face.
  result = make("div", "thing " & $thing.look)
  result.attribute("data-thing", cstring(thing.name))
  result.attribute("data-look", cstring($thing.look))
  let face = make("div", "face")
  case thing.look
  of Look.Clock: face.innerHTML = cstring(DRAWN_CLOCK)
  of Look.Picture: face.innerHTML = cstring(DRAWN_PICTURE)
  of Look.Cup: face.innerHTML = cstring(DRAWN_CUP)
  of Look.Note, Look.Line: face.add make("p")
  face.add make("span", "name")
  result.add(face, make("span", "corner"))


proc drawThings() =
  ## Give each thing its card; card that stays keeps its node, so its move shows.
  for node in all(".thing"):
    let thing = TALK.state.thing($node.data("thing"))
    if thing.isNone or $thing.get.look != $node.data("look"): discard node.remove()

  # Put each card where its thing stands, highest last.
  let held = TALK.held
  for order, thing in TALK.state.things:
    if thing.look == Look.Line: continue
    var node = nodeThing(thing.name)
    if node.isNil:
      node = thing.makeCard
      byId("things").add node
    node.put(thing.at, some(thing.size))
    node.style.zIndex = cstring($(order + 1))
    node.marked("held", held == some(thing.name))
    node.marked("near", held != some(thing.name) and TALK.isNear(thing.name))
    node.querySelector(".name").textContent = cstring(thing.shown(LANGUAGE_PAGE))
    if thing.look == Look.Note:
      node.querySelector("p").textContent = cstring(thing.text)
      node.marked("long", thing.text.len > LETTERS_LARGE)
    if thing.look == Look.Clock:
      let angles = ($anglesClock()).splitWhitespace
      for i, hand in ["hours", "minutes"]:
        let turned = "rotate(" & angles[i] & " 50 50)"
        node.querySelector(cstring("." & hand)).attribute("transform", cstring(turned))


proc drawLines(coming: seq[Point] = @[]) =
  ## Draw each line, each thread, and stroke in making.
  var lines, threads: string
  for thing in TALK.state.things:
    if thing.look != Look.Line: continue
    let is_held = TALK.held == some(thing.name) or TALK.isNear(thing.name)
    lines.add "<path d=\"" & thing.stroke.toPath & "\"" &
        (if is_held: " class=\"held\"" else: "") & "/>"
  if coming.len > 1: lines.add "<path class=\"coming\" d=\"" & coming.toPath & "\"/>"
  for (a, b) in TALK.state.joins:
    let (first, last) = (TALK.state.place(a).get, TALK.state.place(b).get)
    threads.add "<line x1=\"" & $first.x & "\" y1=\"" & $first.y & "\" x2=\"" & $last.x &
        "\" y2=\"" & $last.y & "\"/>"
  byId("lines").innerHTML = cstring(lines)
  byId("threads").innerHTML = cstring(threads)


proc drawHand() =
  ## Show numbers of places, hand, and where thing would stand, while act wants place.
  let
    held = if TALK.held.isSome: TALK.state.thing(TALK.held.get) else: none(Thing)
    hand = MARK_EYES.get(TALK.hand)
    is_moved = held.isNone or held.get.at != hand or MARK_EYES.isSome
    is_aimed = if IS_EYES: MARK_EYES.isSome else: TALK.by_hand.isSome
    is_shown = TALK.isPlacing and is_moved and is_aimed and
        MOTION_NOW notin {Motion.Move, Motion.Draw, Motion.Size}
    size =
      if TALK.act == some(Act.Write): some(SIZE_NEW)
      elif TALK.act == some(Act.Move) and held.isSome: some(held.get.size)
      else: none(int)
    (node, ghost, here) = (byId("hand"), byId("ghost"), byId("here"))
  byId("desk").marked("places", TALK.isPlacing)
  node.hidden = not is_shown
  node.put(hand)
  ghost.hidden = not is_shown or size.isNone
  if size.isSome: ghost.put(hand.kept(size.get), size)

  # Offer button beside mark of eyes, on side with more room.
  here.hidden = not (IS_EYES and TALK.isPlacing and MARK_EYES.isSome)
  here.textContent = shown(Message.Here.words)
  if MARK_EYES.isSome:
    here.put(MARK_EYES.get)
    let across = if MARK_EYES.get.x > UNITS div 2: "calc(-100% - 34px)" else: "34px"
    here.style.transform = cstring("translate(" & across & ", -50%)")
  drawLines(
    if MOTION_NOW == Motion.Draw: MOTION_STROKE
    elif TALK.traced.len > 0 and is_shown: TALK.traced & TALK.hand
    else: TALK.traced
  )


func asked(talk: Dialogue[Desk, Act]): Message =
  ## Say what act wants next.
  if talk.wanted.isNone: return Message.Ready
  case talk.wanted.get.kind
  of Kind.Thing: Message.WhichThing
  of Kind.Place: Message.Where
  of Kind.Direction: Message.WhichWay
  of Kind.Amount: Message.HowMuch
  of Kind.Text: Message.WhatWords
  of Kind.Stroke: (if talk.traced.len == 0: Message.FromWhere else: Message.ThenWhere)


proc addPart(strip: JsObject, text: string, by: Medium) =
  ## Show part that act has, with medium that gave it where media differ.
  let part = make("span", "part", text)
  if TALK.given.anyIt(it.by != TALK.by_act):
    part.add make("small", "", $shown(LUT_NAME_BY_MEDIUM[by]))
  strip.add part


proc shownPart(part: Part): string =
  ## Write part for person.
  case part.kind
  of Kind.Thing:
    let thing = TALK.state.thing(part.thing)
    if thing.isSome: thing.get.shown(LANGUAGE_PAGE) else: part.thing
  of Kind.Direction: $shown(LUT_NAME_BY_DIRECTION[part.direction])
  of Kind.Stroke: $shown(part.stroke.len.placesCounted)
  else: part.toText


proc drawStrip() =
  ## Offer names of acts, or say what act in making has, what it wants, and what can fill it.
  let
    strip = byId("strip")
    choices = TALK.choices
    words_old = byId("words")
    has_words = not words_old.isNil and words_old.isSame(DOCUMENT.activeElement)
    is_text = TALK.isWanting({Kind.Text})
    is_open = IS_LETTERS or IS_EYES or IS_SINGLE or IS_SWIPES
  strip.replaceChildren()
  proc addChoice(parent: JsObject, i: int, class_name, text: string): JsObject {.discardable.} =
    ## Add button of choice.
    result = makeButton(class_name, text)
    result.attribute("data-choice", cstring($i))
    let is_stepped = TALK.isWalking and BY_LAST in {Medium.Keys, Medium.Swipes} and
        (if TALK.isWanting({Kind.Amount}): choices[i].kind == Choosing.Part and
            choices[i].part.amount == TALK.amount
        else: TALK.cursor == i)
    result.marked("stepped", is_stepped)
    parent.add result

  # While nothing is asked, strip is list of acts.
  if TALK.act.isNone:
    for i, choice in choices:
      if choice.kind != Choosing.Act: continue
      let button = strip.addChoice(i, "", $shown(LUT_NAME_BY_ACT[choice.act]))
      button.attribute("title", cstring($KEYS_ACT[choice.act].toUpperAscii))
    return

  # Show act, its parts so far, and question.
  strip.addPart($shown(LUT_NAME_BY_ACT[TALK.act.get]), TALK.by_act)
  for kind in TALK.act.get.needs.slots.mapIt(it.kind).deduplicate:
    let given = TALK.part(kind)
    if given.isSome: strip.addPart(given.get.part.shownPart, given.get.by)
  strip.add make("span", "wanted", $shown(TALK.asked.words))

  # Take words in field, or by board of letters.
  var letters: JsObject
  if is_text:
    let words = make("input")
    words.id = cstring("words")
    for (name, value) in [("type", "text"), ("maxlength", $LETTERS_MOST), ("autocomplete", "off")]:
      words.attribute(cstring(name), cstring(value))
    words.attribute("aria-label", shown(Message.WhatWords.words))
    words.value = cstring(TALK.typed)
    strip.add words
    letters = make("div")
    letters.id = cstring("letters")

  # Offer choices that no place on desk stands for.
  for i, choice in choices:
    case choice.kind
    of Choosing.Part:
      if choice.part.kind in {Kind.Direction, Kind.Amount}:
        strip.addChoice(i, "choice", choice.part.shownPart)
    of Choosing.Letter:
      if not is_open: continue
      if choice.letter == ' ': letters.addChoice(i, "wide", $shown(Shown.Space.words))
      else: letters.addChoice(i, "", $choice.letter)
    of Choosing.Back:
      if not is_open: continue
      letters.addChoice(i, "wide", $shown(Message.Back.words))
    of Choosing.Finish:
      let parent = if is_text and is_open: letters else: strip
      parent.addChoice(i, "choice", $shown(Message.Finish.words))
    of Choosing.Leave:
      if is_text and not is_open:
        let more = makeButton("", "abc")
        more.id = cstring("abc")
        more.attribute("aria-label", shown(Shown.LettersLabel.words))
        strip.add more
      strip.addChoice(i, "leave", $shown(Message.Leave.words))
    of Choosing.Act, Choosing.Undo: discard
  if is_text and is_open: strip.add letters
  let is_typing = has_words or (BY_LAST in {Medium.Keys, Medium.Touch} and not is_open)
  if is_text and is_typing: byId("words").focus()


proc drawTold(answer = none(Words)) =
  ## Say what page answers, else what last act was and who gave each part.
  let told = byId("told")
  told.replaceChildren()
  if answer.isSome or TALK.told.isSome:
    told.textContent = shown(if answer.isSome: answer.get else: TALK.told.get)
    return
  if TALK.last.isNone or TALK.act.isSome: return

  # Write act as line takes it back, then each medium beside what it gave.
  let ran = TALK.last.get
  var text = toText($ran.act, ran.given.mapIt(it.part))
  if text.len > LETTERS_ANSWER: text = text[0 ..< LETTERS_ANSWER - 4] & " …)"
  told.add make("code", "", text)
  proc addBy(words: Words, by: Medium) =
    ## Name medium that gave part.
    told.add make("span", "", $shown(words) & ": " & $shown(LUT_NAME_BY_MEDIUM[by]))
  if ran.given.allIt(it.by == ran.by_act) and ran.by_go == ran.by_act:
    told.add make("span", "", $shown(LUT_NAME_BY_MEDIUM[ran.by_act]))
    return
  addBy(Shown.GaveAct.words, ran.by_act)
  for given in ran.given: addBy(LUT_NAME_BY_KIND[given.part.kind], given.by)
  addBy(Shown.GaveGo.words, ran.by_go)


proc drawFile() =
  ## Write desk as text, where person does not write there now.
  let text = cstring(TALK.state.toFile)
  store(KEY_FILE, text)
  if IS_FILE_EDITED: return
  byId("file").value = text
  byId("file-problems").replaceChildren()


proc drawMarks() =
  ## Show which media did which act, alone or together.
  const words: array[Mark, Shown] = [Shown.NotYet, Shown.Together, Shown.Alone]
  var count = 0
  for act in Act:
    byId(cstring("row-" & $act)).textContent = shown(LUT_NAME_BY_ACT[act])
    for medium in Medium:
      let
        mark = MARKS[act][medium]
        dot = byId(cstring("mark-" & $act & "-" & $medium))
      dot.className = cstring(if mark == Mark.NotYet: "" else: toLowerAscii($mark))
      dot.attribute("aria-label", shown(words[mark].words))
      count += ord(mark == Mark.Alone)
  for medium in Medium:
    byId(cstring("column-" & $medium)).textContent = shown(LUT_NAME_BY_MEDIUM[medium])
  let total = (ord(Act.high) + 1) * (ord(Medium.high) + 1)
  byId("marks-count").textContent = shown(marksCounted(count, total))


proc countMarks() =
  ## Note which media did last act, alone or together.
  if TALK.last.isNone or TALK.last == RAN_LAST: return
  RAN_LAST = TALK.last
  let
    ran = TALK.last.get
    media = (ran.given.mapIt(it.by) & @[ran.by_act, ran.by_go]).deduplicate
    mark = if media.len == 1: Mark.Alone else: Mark.Together
  for medium in media: MARKS[ran.act][medium] = max(MARKS[ran.act][medium], mark)
  drawMarks()


proc drawScan()


proc draw(answer = none(Words)) =
  ## Draw all that dialogue holds.
  if not TALK.isPlacing: MARK_EYES = none(Point)
  if not TALK.isWanting({Kind.Text}): IS_LETTERS = false
  drawThings()
  drawHand()
  drawStrip()
  drawTold(answer)
  drawFile()
  countMarks()
  byId("undo").disabled = TALK.undone.len == 0
  byId("redo").disabled = TALK.redone.len == 0
  drawScan()


proc drawLanguage() =
  ## Write each word of page in its language, and name language on root.
  DOCUMENT.documentElement.lang = cstring($LANGUAGE_PAGE)
  byId("page").lang = cstring($LANGUAGE_PAGE)
  for node in all("[data-shown]"):
    node.textContent = shown(parseEnum[Shown]($node.data("shown")).words)
  for (id, message) in [("undo", Message.Undo), ("redo", Message.Redo)]:
    byId(cstring(id)).querySelector("span").textContent = shown(message.words)
  for button in all("[data-language]"):
    let is_on = $button.data("language") == $LANGUAGE_PAGE
    button.attribute("aria-pressed", cstring($is_on))
  byId("line").attribute("placeholder", shown(Shown.Example.words))
  byId("voice").attribute("aria-label",
    shown((if IS_HEARING: Message.StopSpeaking else: Message.Speak).words))
  drawMarks()



#[ Pointer ]#

proc toPlace(x, y: float): Point =
  ## Read place of desk under pointer.
  let
    frame = byId("desk").rect
    share_x = (x - frame.left.to(float)) / frame.width.to(float)
    share_y = (y - frame.top.to(float)) / frame.height.to(float)
  initPoint(int(share_x * float(UNITS)), int(share_y * float(UNITS)))


proc at(event: JsObject): Moment = (event.clientX.to(float), event.clientY.to(float), now())
  ## Read where pointer is, and when.


func travel(a, b: Moment): float = abs(a.x - b.x) + abs(a.y - b.y)
  ## Measure travel of pointer between two moments.


func toDirection(dx, dy: float): Direction =
  ## Read which way pointer went most.
  if abs(dx) >= abs(dy): (if dx < 0: Direction.Left else: Direction.Right)
  else: (if dy < 0: Direction.Up else: Direction.Down)


proc looksAgain()


proc noted(medium: Medium) =
  ## Note who gives signal, and let eyes aim again, since they never stop.
  BY_LAST = medium
  if IS_EYES and medium != Medium.Eyes: looksAgain()


proc focusDesk() =
  ## Give keys to desk, save where person has begun line, whose words may point here.
  let line = byId("line")
  if line.isSame(DOCUMENT.activeElement) and $line.value.to(cstring) != "": return
  byId("desk").focus()


proc chosen(i: int, medium: Medium) =
  ## Take choice of strip.
  let choices = TALK.choices
  if i < 0 or i >= choices.len: return
  noted(medium)
  TALK.pick(choices[i], medium)
  if choices[i].kind notin {Choosing.Letter, Choosing.Back}: focusDesk()
  draw()


proc tapped(point: Point, moment: Moment) =
  ## Take tap on desk: part that act wants, else thing in hand; double tap on bare desk writes.
  let
    is_double = moment.time - TAP_LAST.time < TIME_DOUBLE and
        travel(moment, TAP_LAST) < PIXELS_DOUBLE
    name = TALK.state.find(point)
  TAP_LAST = moment
  noted(Medium.Touch)
  TALK.aim(point, Medium.Touch)
  if TALK.isWanting({Kind.Thing, Kind.Place, Kind.Stroke}): TALK.take(Medium.Touch)
  elif TALK.act.isSome: discard
  elif name.isSome: TALK.give(initThing(name.get), Medium.Touch)
  elif is_double:
    TALK.begin(Act.Write, Medium.Touch)
    TALK.give(initPlace(point), Medium.Touch)
  else:
    TALK.leave
    TALK.aim(point, Medium.Touch)
  draw()


proc pressed(event: JsObject) =
  ## Begin motion of pointer on desk.
  if IS_EYES or IS_SINGLE or event.button.to(int) != 0: return
  let
    moment = event.at
    point = toPlace(moment.x, moment.y)
    corner = event.target.closest(".corner")
  focusDesk()
  event.prevented  # Line that person writes in keeps its keys.
  byId("desk").captured(event)
  MOTION_FROM = moment
  MOTION_LAST = moment
  MOTION_STROKE = @[point]
  IS_MOTION_DONE = false
  IS_MOTION_STEPPED = false
  if not IS_SWIPES:
    MOTION_NOW = if corner.isNil: Motion.Tap else: Motion.Size
    MOTION_THING = if corner.isNil: TALK.state.find(point) else: TALK.held
    if MOTION_THING.isSome:
      let middle = TALK.state.place(MOTION_THING.get).get
      MOTION_GRAB = Point(x: middle.x - point.x, y: middle.y - point.y)
    return

  # Long press leaves act, where finger stays.
  proc holds() =
    ## Leave act.
    if MOTION_NOW != Motion.Swipe or IS_MOTION_STEPPED: return
    IS_MOTION_DONE = true
    noted(Medium.Swipes)
    TALK.leave
    draw()
  MOTION_NOW = Motion.Swipe
  MOTION_TIMER = later(holds, PAUSE_LONG)


func sizeAt(thing: Thing, point: Point): int =
  ## Read size that corner under pointer gives thing.
  let reach = max(point.x - thing.at.x, point.y - thing.at.y)
  max(1, min(SIZE_MOST, (2 * reach + CELL div 2) div CELL))


proc swept(moment: Moment, is_end: bool) =
  ## Turn travel of swipe into steps, so that person sees each one.
  while true:
    let
      (dx, dy) = (moment.x - MOTION_LAST.x, moment.y - MOTION_LAST.y)
      bound = if is_end and not IS_MOTION_STEPPED: PIXELS_SHORT else: PIXELS_STEP
    if IS_MOTION_DONE or max(abs(dx), abs(dy)) < bound: return

    # Direction that act wants ends swipe, since rest of travel means nothing more.
    let direction = toDirection(dx, dy)
    IS_MOTION_DONE = TALK.isWanting({Kind.Direction})
    IS_MOTION_STEPPED = true
    noted(Medium.Swipes)
    TALK.step(direction, Medium.Swipes)
    case direction
    of Direction.Left: MOTION_LAST = (MOTION_LAST.x - PIXELS_STEP, moment.y, moment.time)
    of Direction.Right: MOTION_LAST = (MOTION_LAST.x + PIXELS_STEP, moment.y, moment.time)
    of Direction.Up: MOTION_LAST = (moment.x, MOTION_LAST.y - PIXELS_STEP, moment.time)
    of Direction.Down: MOTION_LAST = (moment.x, MOTION_LAST.y + PIXELS_STEP, moment.time)
    draw()
    if is_end: return


proc startDrag() =
  ## Decide what drag means: it moves thing that it starts on, else it draws.
  let is_moving = MOTION_THING.isSome and (TALK.act.isNone or
      (TALK.act == some(Act.Move) and
      (TALK.isWanting({Kind.Thing}) or TALK.held == MOTION_THING)))
  MOTION_NOW = if is_moving: Motion.Move else: Motion.Draw
  if is_moving and TALK.act.isNone:
    TALK.give(initThing(MOTION_THING.get), Medium.Touch)
    draw()


proc dragged(event: JsObject) =
  ## Follow pointer that is down.
  if MOTION_NOW == Motion.None: return
  let
    moment = event.at
    point = toPlace(moment.x, moment.y)
  if MOTION_NOW == Motion.Swipe:
    swept(moment, is_end = false)
    return
  if MOTION_NOW == Motion.Tap:
    if travel(moment, MOTION_FROM) < PIXELS_DRAG: return
    startDrag()
  if MOTION_NOW == Motion.Draw:
    MOTION_STROKE.add point
    drawLines(MOTION_STROKE)
    return

  # Show thing where it would stand; line has no card, so its stroke goes along.
  let
    thing = TALK.state.thing(MOTION_THING.get).get
    node = nodeThing(thing.name)
    goal = initPoint(point.x + MOTION_GRAB.x, point.y + MOTION_GRAB.y)
  if node.isNil:
    let (x, y) = (goal.x - thing.at.x, goal.y - thing.at.y)
    drawLines(thing.stroke.mapIt(initPoint(it.x + x, it.y + y)))
  elif MOTION_NOW == Motion.Size: node.put(thing.at, some(thing.sizeAt(point)))
  else:
    node.marked("dragged", true)
    node.style.zIndex = cstring($(TALK.state.things.len + 1))
    node.put(goal.kept(thing.size))


proc moved(moment: Moment) =
  ## Give act that whole drag of thing stands for: push where it was flick, else move.
  let
    point = toPlace(moment.x, moment.y)
    is_flick = moment.time - MOTION_FROM.time < TIME_FLICK and TALK.act.isNone
  if is_flick:
    TALK.begin(Act.Push, Medium.Touch)
    let direction = toDirection(moment.x - MOTION_FROM.x, moment.y - MOTION_FROM.y)
    TALK.give(initDirection(direction), Medium.Touch)
    return
  if TALK.act.isNone: TALK.begin(Act.Move, Medium.Touch)
  elif TALK.isWanting({Kind.Thing}): TALK.give(initThing(MOTION_THING.get), Medium.Touch)
  let goal = initPoint(point.x + MOTION_GRAB.x, point.y + MOTION_GRAB.y)
  TALK.give(initPlace(goal), Medium.Touch)


proc released(event: JsObject) =
  ## End motion of pointer, and give act that whole motion stands for.
  let
    motion = MOTION_NOW
    moment = event.at
    point = toPlace(moment.x, moment.y)
  MOTION_NOW = Motion.None
  unlater(MOTION_TIMER)
  for node in all(".dragged"): node.marked("dragged", false)
  case motion
  of Motion.None: return
  of Motion.Tap:
    tapped(point, moment)
    return
  of Motion.Swipe:
    let is_tap = not IS_MOTION_DONE and not IS_MOTION_STEPPED and
        travel(moment, MOTION_FROM) < PIXELS_TAP
    if not is_tap:
      swept(moment, is_end = true)
      return
    noted(Medium.Swipes)
    TALK.take(Medium.Swipes)
  of Motion.Move:
    noted(Medium.Touch)
    moved(moment)
  of Motion.Size:
    # Thing stays in hand, so corner does too.
    let thing = TALK.state.thing(MOTION_THING.get).get
    noted(Medium.Touch)
    TALK.begin(Act.Size, Medium.Touch)
    TALK.give(initAmount(thing.sizeAt(point)), Medium.Touch)
    TALK.give(initThing(thing.name), Medium.Touch)
  of Motion.Draw:
    noted(Medium.Touch)
    if not TALK.isWanting({Kind.Stroke}): TALK.begin(Act.Draw, Medium.Touch)
    TALK.give(initStroke((MOTION_STROKE & point).simplified), Medium.Touch)
  draw()



#[ Lines and voice ]#

proc notePointing(text: string) =
  ## Keep where hand stands at each word that points, as that word comes.
  if IS_EYES: looksAgain()
  let count = text.countPointing
  while TALK.pointed.len < count:
    TALK.pointed.add Pointed(at: TALK.hand, near: TALK.near, by: TALK.by_hand.get(BY_LAST))
  TALK.pointed.setLen count


proc turnLanguage(language: Language) =
  ## Take language that person chose, and keep it.
  LANGUAGE_PAGE = language
  store(KEY_LANGUAGE, cstring($language))
  drawLanguage()
  draw()


proc said(text: string, medium: Medium) =
  ## Run line that person typed or spoke; name of language turns page.
  let bare = text.toLowerAscii.strip(chars = Whitespace + {'.'})
  for (names, language) in [(["lojban", "in lojban"], Language.Lojban),
      (["english", "in english"], Language.English)]:
    if bare in names or bare == toLowerAscii(LUT_NAME_BY_LANGUAGE[language]):
      turnLanguage(language)
      return
  notePointing(text)
  BY_LAST = medium
  TALK.say(text, medium)
  TALK.pointed = @[]
  draw()


proc heard(text: cstring) =
  ## Run phrase that person spoke, and repeat it where nothing came of it.
  let line = ($text).strip
  if line.len == 0: return
  said(line, Medium.Voice)
  if TALK.told.isSome and not TALK.isReady:
    byId("told").replaceChildren(
      make("span", "", $shown(line.heardWords)), make("span", "", $shown(TALK.told.get)))


proc drawVoice(shown_now: Shown) =
  ## Show whether page listens, and why it cannot.
  byId("voice").attribute("aria-pressed", cstring($IS_HEARING))
  byId("voice").attribute("aria-label",
    shown((if IS_HEARING: Message.StopSpeaking else: Message.Speak).words))
  drawTold(some(shown_now.words))


proc voiceEnded(reason: cstring) =
  ## Say why listening ended.
  IS_HEARING = false
  drawVoice(
    case $reason
    of "", "stopped", "viewer_stopped", "aborted": Shown.NotListening
    of "not_granted", "not-allowed", "service-not-allowed": Shown.MicrophoneRefused
    of "no-speech": Shown.HeardNothing
    of "hidden": Shown.StoppedHidden
    else: Shown.HearsNothing
  )


proc turnVoice() =
  ## Start or stop to listen.
  if IS_HEARING:
    stopListening()
    IS_HEARING = false
    drawVoice(Shown.NotListening)
  else:
    IS_HEARING = isListening()
    drawVoice(if IS_HEARING: Shown.Listening else: Shown.HearsNothing)



#[ Eyes ]#

proc rested() =
  ## Forget what eyes rest on.
  if not REST.isNil: REST.marked("resting", false)
  REST = nil
  IS_SETTLING = false
  unlater(REST_TIMER)


proc looksAgain() =
  ## Aim hand where eyes look now, if they look at desk.
  let node = DOCUMENT.elementFromPoint(GAZE.x, GAZE.y)
  if not node.closest("#desk").isNil and node.closest("#here").isNil:
    TALK.aim(toPlace(GAZE.x, GAZE.y), Medium.Eyes)


proc dwelt() =
  ## Take choice that eyes stayed on.
  let node = REST
  if node.isNil: return
  let name = $node.data("thing")
  node.marked("resting", false)
  BY_LAST = Medium.Eyes
  if $node.id.to(cstring) == "here":
    if MARK_EYES.isNone: return
    TALK.aim(MARK_EYES.get, Medium.Eyes)
    MARK_EYES = none(Point)
    TALK.take(Medium.Eyes)
    draw()
  elif node.hasAttribute("data-choice").to(bool):
    chosen(($node.data("choice")).parseInt, Medium.Eyes)
    REST = nil  # Strip is new, so eyes start again on what stands there now.
  elif name.len > 0:
    if name in TALK.offered: TALK.give(initThing(name), Medium.Eyes)
    draw()
  else: discard node.click()


proc settled() =
  ## Put mark where eyes stayed on bare place.
  IS_SETTLING = false
  if not IS_EYES or not TALK.isPlacing: return
  MARK_EYES = some(toPlace(REST_FROM.x, REST_FROM.y))
  drawHand()


proc looked(x, y: float) =
  ## Follow eyes: choice under them acts in time, and bare place takes mark.
  let ring = byId("gaze")
  GAZE = (x, y)
  ring.hidden = false
  ring.style.transform = cstring("translate(" & $x & "px, " & $y & "px)")
  let
    node = DOCUMENT.elementFromPoint(x, y)
    before = TALK.near
    choices = "button[data-choice], [data-view], [data-language], #here, #undo, #redo, #eyes"
    choice =
      if TALK.isWanting({Kind.Thing}): node.closest(cstring(choices & ", .thing"))
      else: node.closest(cstring(choices))
  looksAgain()
  if TALK.near != before and not TALK.isPlacing: drawThings()

  # Wait on choice; eyes that stay on it start no second wait.
  if not choice.isNil:
    if not REST.isNil and REST.isSame(choice): return
    rested()
    REST = choice
    choice.marked("resting", true)
    REST_TIMER = later(dwelt, PAUSE_REST)
    return

  # Wait on bare place, while eyes stay near where they came to rest.
  if not TALK.isPlacing or node.closest("#desk").isNil:
    rested()
    return
  if IS_SETTLING and abs(x - REST_FROM.x) + abs(y - REST_FROM.y) < PIXELS_REST: return
  rested()
  REST_FROM = (x, y)
  IS_SETTLING = true
  REST_TIMER = later(settled, PAUSE_REST)


proc turnEyes(is_on: bool) =
  ## Let pointer stand in for eyes, or give it back.
  IS_EYES = is_on
  byId("eyes").attribute("aria-pressed", cstring($is_on))
  DOCUMENT.body.marked("eyed", is_on)
  byId("eyes-help").hidden = not is_on
  if not is_on:
    rested()
    MARK_EYES = none(Point)
    byId("gaze").hidden = true
  draw()



#[ One button ]#

func groups(talk: Dialogue[Desk, Act]): seq[seq[int]] =
  ## Group choices that one button steps through, each by its index.
  let choices = talk.choices
  for i, choice in choices:
    if i == 0 or choice.group != choices[i - 1].group: result.add @[i]
    else: result[^1].add i


proc nodesChosen(i: int): seq[JsObject] =
  ## Find what stands for choice on page.
  let choice = TALK.choices[i]
  if choice.kind == Choosing.Undo: return @[byId("undo")]
  if choice.kind == Choosing.Part and choice.part.kind == Kind.Place:
    return @[byId(cstring("cell-" & choice.part.toText))]
  if choice.kind == Choosing.Part and choice.part.kind == Kind.Thing:
    let node = nodeThing(choice.part.thing)
    if not node.isNil: return @[node]

    # Line has no card, so it takes colour of hand.
    TALK.near = some(choice.part.thing)
    drawLines()
    return
  all(cstring("[data-choice=\"" & $i & "\"]"))


proc drawScan() =
  ## Mark group or choice that one button would take now.
  for node in all(".scanned"): node.marked("scanned", false)
  let groups = TALK.groups
  if not IS_SINGLE or groups.len == 0: return
  let marked =
    if SCAN_GROUP.isNone: groups[SCAN_AT mod groups.len]
    else: @[groups[SCAN_GROUP.get][SCAN_AT mod groups[SCAN_GROUP.get].len]]
  for i in marked:
    for node in nodesChosen(i): node.marked("scanned", true)


proc scan() =
  ## Step to next group or choice in time; two empty rounds inside group lead out of it.
  proc goes() =
    ## Go on by one.
    let
      groups = TALK.groups
      count = if SCAN_GROUP.isNone: groups.len else: groups[SCAN_GROUP.get].len
    inc SCAN_AT
    if SCAN_AT >= count:
      SCAN_AT = 0
      inc SCAN_IDLE
      if SCAN_GROUP.isSome and SCAN_IDLE >= 2:
        SCAN_AT = SCAN_GROUP.get
        SCAN_GROUP = none(int)
        SCAN_IDLE = 0
    drawScan()
    scan()
  unlater(SCAN_TIMER)
  SCAN_TIMER = later(goes, PAUSE_SCAN)


proc singlePressed() =
  ## Take what is marked: group of several opens, and choice goes to act.
  let groups = TALK.groups
  if groups.len == 0: return
  let at = SCAN_AT mod groups[SCAN_GROUP.get(0)].len
  SCAN_IDLE = 0
  if SCAN_GROUP.isNone and groups[SCAN_AT mod groups.len].len > 1:
    SCAN_GROUP = some(SCAN_AT mod groups.len)
    SCAN_AT = 0
    drawScan()
  else:
    let i =
      if SCAN_GROUP.isNone: groups[SCAN_AT mod groups.len][0]
      else: groups[SCAN_GROUP.get][at]
    SCAN_GROUP = none(int)
    SCAN_AT = 0
    BY_LAST = Medium.Button
    TALK.pick(TALK.choices[i], Medium.Button)
    draw()
  scan()


proc turnSingle(is_on: bool) =
  ## Start or stop steps of one button.
  IS_SINGLE = is_on
  byId("single").attribute("aria-pressed", cstring($is_on))
  byId("single-help").hidden = not is_on
  unlater(SCAN_TIMER)
  SCAN_GROUP = none(int)
  SCAN_AT = 0
  SCAN_IDLE = 0
  if is_on:
    TALK.leave
    byId("desk").focus()
    scan()
  draw()



#[ Keys ]#

proc isKeyTaken(key: string, is_fine: bool): bool =
  ## Turn key on desk into signal, and tell whether it was one.
  noted(Medium.Keys)
  case key
  of "ArrowLeft", "ArrowRight", "ArrowUp", "ArrowDown":
    let direction = parseEnum[Direction](key[5..^1])
    TALK.step(direction, Medium.Keys, if is_fine: FINE else: CELL)
  of "Enter", " ": TALK.take(Medium.Keys)
  of "Delete", "Backspace": TALK.beginNear(Act.Remove, Medium.Keys)
  else:
    if key.len != 1: return false
    if key[0] in Digits: return TALK.isTaken(key[0], Medium.Keys)
    if TALK.act.isSome: return false
    let act = KEYS_ACT.find(key[0].toLowerAscii)
    if act < 0: return false
    TALK.beginNear(Act(act), Medium.Keys)
  true


proc escaped(id: string) =
  ## Leave way of input, begun line, or act, whichever person entered last.
  if IS_EYES: turnEyes(false)
  elif IS_SINGLE: turnSingle(false)
  elif id == "line" and $byId("line").value.to(cstring) != "": byId("line").value = cstring("")
  else:
    noted(Medium.Keys)
    TALK.leave
    byId("desk").focus()
    draw()


proc keyPressed(event: JsObject) =
  ## Turn key into signal of dialogue, where person writes in no field.
  let
    key = $event.key.to(cstring)
    id = $event.target.id.to(cstring)
    is_control = event.ctrlKey.to(bool) or event.metaKey.to(bool)
  if key == "Escape":
    event.prevented
    escaped(id)
    return
  if id == "file": return
  if is_control and key.toLowerAscii in ["z", "y"]:
    event.prevented
    TALK.turnBack(is_redo = key.toLowerAscii == "y" or event.shiftKey.to(bool))
    draw()
    return

  # Give whole line or whole words, where person ends them.
  if id in ["line", "words"]:
    if key != "Enter": return
    event.prevented
    let
      field = byId(cstring(id))
      text = $field.value.to(cstring)
    if id == "line":
      field.value = cstring("")
      said(text, Medium.Text)
      return
    noted(Medium.Keys)
    TALK.give(initText(text), Medium.Keys)
    byId("desk").focus()
    draw()
    return
  if is_control or event.altKey.to(bool) or VIEW_SHOWN == View.Ways: return

  # Press one button by space, and leave each other button to browser.
  if IS_SINGLE:
    if key notin [" ", "Enter"]: return
    event.prevented
    if not event.repeat.to(bool): singlePressed()
    return
  if not event.target.closest("button").isNil and key in [" ", "Enter"]: return
  if key == "/":
    event.prevented
    byId("line").focus()
    return
  if not isKeyTaken(key, is_fine = event.shiftKey.to(bool)): return
  event.prevented
  draw()
  if not TALK.isWanting({Kind.Text}): byId("desk").focus()



#[ Views and file ]#

proc openView(view: View) =
  ## Show view, and mark its tab.
  VIEW_SHOWN = view
  for each in View:
    byId(cstring("tab-" & $each)).attribute("aria-selected", cstring($(each == view)))
  byId("view-text").hidden = view != View.Text
  byId("view-ways").hidden = view != View.Ways
  byId("work").hidden = view == View.Ways
  byId("foot").hidden = view == View.Ways


proc fileEdited(text: string) =
  ## Take desk that person writes, once it has no problem; typing without rest is one act.
  let
    read = text.toDesk
    list = byId("file-problems")
    count = TALK.undone.len
  IS_FILE_EDITED = true
  list.replaceChildren()
  for problem in read.problems:
    list.add make("li", "", $shown(problemShown(problem.line, problem.words)))
  if read.problems.len > 0 or read.desk == TALK.state: return
  TALK.replace(read.desk)
  if now() - FILE_TIME < PAUSE_JOIN and count > 0: TALK.undone.setLen count
  FILE_TIME = now()
  draw(some(Shown.FollowsFile.words))


proc fileOpened(text, name: cstring) =
  ## Take whole file, and say what of it page could not read.
  let read = ($text).toDesk
  IS_FILE_EDITED = false
  if read.desk.things.len > 0: TALK.replace(read.desk)
  byId("pick").value = cstring("")
  draw(some(($name).openedFile))
  if read.problems.len == 0: return
  let problem = read.problems[0]
  byId("told").add make("span", "", $shown(problemShown(problem.line, problem.words)))


proc saveFile() =
  ## Offer desk as file.
  DOWNLOADS.save(FILE_SAVED, cstring(TALK.state.toFile), proc (state: cstring) =
    drawTold(some(
      case $state
      of "saved": Shown.Saved.words
      of "declined": Shown.NotSaved.words
      else: Shown.CannotSave.words
    )))



#[ Start ]#

proc buildPage() =
  ## Build cells with their numbers, grid of acts and media, and one button for each language.
  for row in 1..SPLIT:
    for column in 1..SPLIT:
      let cell = make("span", "", $row & $column)
      cell.id = cstring("cell-" & $row & $column)
      byId("cells").add cell
  let head = make("tr")
  head.add make("th")
  for medium in Medium:
    let
      cell = make("th")
      name = make("span")
    name.id = cstring("column-" & $medium)
    cell.add name
    head.add cell
  byId("marks").add head
  for act in Act:
    let
      row = make("tr")
      name = make("th")
    name.id = cstring("row-" & $act)
    row.add name
    for medium in Medium:
      let
        cell = make("td")
        dot = make("i")
      dot.id = cstring("mark-" & $act & "-" & $medium)
      dot.attribute("role", "img")
      cell.add dot
      row.add cell
    byId("marks").add row

  # Name each language in itself, with no flag (XIII.7).
  for language in Language:
    let button = makeButton("", LUT_NAME_BY_LANGUAGE[language])
    button.attribute("data-language", cstring($language))
    button.attribute("lang", cstring($language))
    byId("languages").add button


proc clicked(event: JsObject) =
  ## Answer press on button, by pointer or by key.
  let
    medium = if event.detail.to(int) == 0: Medium.Keys else: Medium.Touch
    is_pressed = event.isTrusted.to(bool) and medium == Medium.Touch
    target = event.target
  if is_pressed and IS_SINGLE and target.closest("#single, [data-view]").isNil:
    singlePressed()
    return
  if is_pressed and IS_EYES and target.closest("#eyes").isNil: return  # Eyes press nothing.
  let
    choice = target.closest("[data-choice]")
    view = target.closest("[data-view]")
    language = target.closest("[data-language]")
  if not choice.isNil: chosen(($choice.data("choice")).parseInt, medium)
  elif not view.isNil: openView(parseEnum[View]($view.data("view")))
  elif not language.isNil: turnLanguage(parseEnum[Language]($language.data("language")))
  elif not target.closest("#abc").isNil:
    IS_LETTERS = true
    draw()
  elif not target.closest("#undo, #redo").isNil:
    TALK.turnBack(is_redo = not target.closest("#redo").isNil)
    draw()


proc wirePointer() =
  ## Lead pointer to desk, or to eyes where it stands in for them.
  let desk = byId("desk")
  desk.listen("pointerdown", pressed)
  desk.listen("pointermove", dragged)
  desk.listen("pointerup", released)
  desk.listen("pointercancel", proc (event: JsObject) =
    MOTION_NOW = Motion.None
    for node in all(".dragged"): node.marked("dragged", false)
    draw())
  WINDOW.listen("pointermove", proc (event: JsObject) =
    if IS_EYES: looked(event.clientX.to(float), event.clientY.to(float)))
  DOCUMENT.listen("click", clicked)


proc wireFields() =
  ## Lead keys, fields and file to dialogue.
  DOCUMENT.listen("keydown", keyPressed)
  DOCUMENT.listen("input", proc (event: JsObject) =
    let text = $event.target.value.to(cstring)
    case $event.target.id.to(cstring)
    of "line": notePointing(text)
    of "words": TALK.typed = text
    of "file": fileEdited(text)
    else: discard)
  byId("file").listen("blur", proc (event: JsObject) =
    IS_FILE_EDITED = false
    if ($byId("file").value.to(cstring)).toDesk.problems.len == 0: drawFile())
  byId("save").listen("click", proc (event: JsObject) = saveFile())
  byId("copy").listen("click", proc (event: JsObject) =
    copy(cstring(TALK.state.toFile), proc (is_done: bool) =
      drawTold(some((if is_done: Shown.Copied else: Shown.CannotCopy).words))))
  byId("reset").listen("click", proc (event: JsObject) =
    TALK.replace(TEXT_FIRST.toDesk.desk)
    draw(some(Shown.FirstAgain.words)))
  byId("open").listen("click", proc (event: JsObject) = discard byId("pick").click())
  byId("pick").listen("change", proc (event: JsObject) =
    let file = byId("pick").files[0]
    if not file.isNil: file.readText(fileOpened))


proc wireWays() =
  ## Lead each way that needs turning on to its button.
  byId("voice").listen("click", proc (event: JsObject) = turnVoice())
  byId("eyes").listen("click", proc (event: JsObject) = turnEyes(not IS_EYES))
  byId("swipes").listen("click", proc (event: JsObject) =
    IS_SWIPES = not IS_SWIPES
    byId("swipes").attribute("aria-pressed", cstring($IS_SWIPES))
    byId("swipes-help").hidden = not IS_SWIPES
    byId("desk").marked("swiped", IS_SWIPES)
    draw())
  byId("single").listen("click", proc (event: JsObject) =
    if not IS_SINGLE or event.detail.to(int) > 0: turnSingle(not IS_SINGLE))
  wireSpeech(Hearing(
    ended: voiceEnded,
    partial: proc (text: cstring) =
      notePointing($text)
      drawTold(some([Language.English: "… " & $text, Language.Lojban: "… " & $text])),
    final: heard,
  ))
  usable("downloads", proc (found: JsObject) =
    DOWNLOADS = found
    if found.isNil and isFramed(): byId("save").hidden = true)


proc tick() =
  ## Turn hands of clock, while desk holds one.
  if TALK.state.thing("clock").isSome and MOTION_NOW == Motion.None: drawThings()
  discard later(tick, PAUSE_CLOCK)


proc main() =
  ## Read kept desk and language, build page, and wire every medium.
  let
    kept = ($stored(KEY_FILE)).toDesk
    language = $stored(KEY_LANGUAGE)
    is_kept = kept.problems.len == 0 and kept.desk.things.len > 0
  TALK = initDialogue[Desk, Act](if is_kept: kept.desk else: TEXT_FIRST.toDesk.desk)
  if language == $Language.Lojban or (language.len == 0 and isAsking(cstring($Language.Lojban))):
    LANGUAGE_PAGE = Language.Lojban
  buildPage()
  wirePointer()
  wireFields()
  wireWays()
  openView(View.Desk)
  drawLanguage()
  draw(some(Shown.Start.words))
  tick()


when isMainModule:
  main()
