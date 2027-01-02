## Turn events of page into signals of one dialogue, and draw what dialogue holds.
##   No rule of any action stands here, so page could be terminal or window system in its place.
##   Pointer gives whole action in one motion: drag moves, flick pushes, corner sizes, and bare desk
##       draws.
##     Every other action of pointer goes through names in strip, as eyes and one button go.
##   Focus here is input focus of dialogue; that of browser is called focus of keyboard.
##   Eyes aim focus always, and rest one second only where page offers choice.
##     Bare place is no choice, so rest there puts mark, and button beside mark takes it.
##     Cost: place takes two rests by eyes alone, and one look with key.
##   Words that point take focus as it stands when each is heard or typed.
##   Eyes are stand-in: pointer that rests, and that no press counts from (no tracker tried it).
##   Cost: whole strip is built anew after each signal, which holds under 40 nodes.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, math, options, sequtils, strutils]

import ../src/tailor, ../src/tailor/pages

import ./[browser, desks, desks_shown, frames, frames_shown]


type  #  Define views of page, and motions of pointer.
  View {.pure.} = enum  ## Define what page shows, each under its tab.
    Desk = "desk"
    Text = "text"
    Ways = "ways"

  Motion {.pure.} = enum  ## Define what pointer that is down does.
    None, Tap, Move, Size, Draw, Swipe


const  #  Fix keys, pauses and drawings.
  #   Each pause and travel below was chosen by hand on this page, and no person was measured.
  KEY_FILE = cstring("tailor-desk-file")
  FILE_SAVED = "desk.nif.txt"
    ## Name file that page saves; host refuses `.nif`.
  KEYS_ACTION: array[Action, char] = ['m', 'p', 's', 'j', 'd', 'w', 'r']
    ## Hold key of each action.
  PAUSE_CLOCK = 30_000  ## Bound time between two looks at clock, in milliseconds.
  PIXELS_DRAG = 6.0  ## Bound travel past which press is no tap.
  PIXELS_REST = 26.0  ## Bound travel within which eyes still rest.
  PIXELS_DOUBLE = 30.0  ## Bound travel between two taps of one double tap.
  TIME_FLICK = 220.0  ## Bound time under which drag is flick, in milliseconds.
  TIME_DOUBLE = 380.0  ## Bound time between two taps of one double tap, in milliseconds.
  MODALITIES_STEPPING = {Modality.Keys, Modality.Text, Modality.Voice, Modality.Swipes}
    ## Name modalities that step, so page marks where step stands; other ones point.
  LETTERS_ANSWER = 64  ## Bound action that answer writes whole.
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
  TALK: Dialogue[Desk, Action]
  VIEW_SHOWN = View.Desk
  MARKS: Grid[Action]
  RUNS_LAST = 0  ## Count actions that marks counted.
  BY_LAST = Modality.Touch  ## Hold modality that gave last signal.
  MOTION_NOW = Motion.None
  MOTION_THING = none(string)
  MOTION_FROM, TAP_LAST: Moment
  SWEEP: Sweep
  MOTION_GRAB: Point  ## Hold units from pointer to middle of thing that it holds.
  MOTION_STROKE: seq[Point]
  IS_GRABBED = false  ## Tell whether drag itself took hold of its thing.
  MOTION_TIMER, SCAN_TIMER: int
  IS_EYES, IS_SWIPES, IS_SINGLE, IS_LETTERS: bool
  REST_FROM, GAZE: tuple[x, y: float]
  IS_SETTLING = false  ## Tell whether eyes rest on bare place now.
  MARK_EYES = none(Point)  ## Hold place that eyes rested at, which waits for its button.
  SCAN_GROUP = none(int)  ## Hold group that one button is in; none while it steps through groups.
  SCAN_AT, SCAN_IDLE: int
  SCAN_OFFERED: seq[string]  ## Hold choices that frame walks, since other modality can change them.
  NOTED: array[Modality, seq[Pointed]]
    ## Hold focus at each word that points, apart for typed line and for voice, since both can stand
    ##     unfinished at one time.
  IS_FILE_EDITED = false  ## Tell whether person writes in file, so page leaves its text alone.



#[ Drawing ]#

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
  ## Write stroke as path; line of focus is rounded, and line of cells keeps its corners.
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


func held(talk: Dialogue[Desk, Action]): Option[string] =
  ## Name thing that action in making, or next one, goes to.
  for given in talk.given:
    if given.parameter.kind == Kind.Thing: return some(given.parameter.thing)


func isNear(talk: Dialogue[Desk, Action], name: string): bool =
  ## Tell whether focus is on thing, where that means something.
  let is_told = talk.action.isNone or talk.isReady or talk.isWanting({Kind.Thing})
  is_told and talk.near == some(name)


func isOnLine(talk: Dialogue[Desk, Action]): bool =
  ## Tell whether action wants thing and focus is on line, which has no card for eyes to rest on.
  if not talk.isWanting({Kind.Thing}) or talk.near.get("") notin talk.offered: return false
  talk.state.thing(talk.near.get).get.look == Look.Line


func isPlacing(talk: Dialogue[Desk, Action]): bool = talk.isWanting({Kind.Place, Kind.Stroke})
  ## Tell whether action wants place next.


proc nodeThing(name: string): JsObject =
  ## Find card of thing; null for line, and for thing that is gone.
  for node in all(".thing"):
    if $node.data("thing") == name: return node


proc countLines(words: JsObject) =
  ## Tell style how many lines of note fit, where some do not, so that last one ends in ellipsis.
  ##   Style bounds height to whole lines, and ellipsis of browser wants their count.
  ##   Cost: one layout for each note, as its card or its words change, and none at other draws.
  discard words.style.removeProperty("--lines")
  let (shown, whole) = (words.clientHeight.to(int), words.scrollHeight.to(int))
  if whole <= shown + 1: return
  discard words.style.setProperty("--lines", cstring($int(round(float(shown) / words.heightLine))))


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
  of Look.Note, Look.Line:
    let words = make("p")
    face.add words
    result.sized(proc () = words.countLines)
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
    let words = node.querySelector("p")
    if thing.look == Look.Note and words.textContent.to(cstring) != cstring(thing.text):
      words.textContent = cstring(thing.text)
      node.marked("long", thing.text.len > LETTERS_LARGE)
      words.countLines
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


proc drawFocus() =
  ## Show numbers of places, focus, and where thing would stand, while action wants place.
  let
    held = if TALK.held.isSome: TALK.state.thing(TALK.held.get) else: none(Thing)
    focus = MARK_EYES.get(TALK.focus)
    is_moved = held.isNone or held.get.at != focus or MARK_EYES.isSome
    is_aimed = if IS_EYES: MARK_EYES.isSome else: TALK.by_focus.isSome
    is_shown = TALK.isPlacing and is_moved and is_aimed and
        MOTION_NOW notin {Motion.Move, Motion.Draw, Motion.Size}
    size =
      if TALK.action == some(Action.Write): some(SIZE_NEW)
      elif TALK.action == some(Action.Move) and held.isSome: some(held.get.size)
      else: none(int)
    (node, ghost, here) = (byId("focus"), byId("ghost"), byId("here"))
  byId("desk").marked("places", TALK.isPlacing)
  node.hidden = not is_shown
  node.put(focus)
  ghost.hidden = not is_shown or size.isNone
  if size.isSome: ghost.put(focus.kept(size.get), size)

  # Offer button beside mark of eyes, on side with more room.
  here.hidden = not (IS_EYES and TALK.isPlacing and MARK_EYES.isSome)
  here.textContent = shown(Message.Here.words)
  if MARK_EYES.isSome:
    here.put(MARK_EYES.get)
    let across = if MARK_EYES.get.x > UNITS div 2: "calc(-100% - 34px)" else: "34px"
    here.style.transform = cstring("translate(" & across & ", -50%)")
  drawLines(
    if MOTION_NOW == Motion.Draw: MOTION_STROKE
    elif TALK.traced.len > 0 and is_shown: TALK.traced & TALK.focus
    else: TALK.traced
  )


func asked(talk: Dialogue[Desk, Action]): Message =
  ## Say what action wants next.
  if talk.wanted.isNone: return Message.Ready
  case talk.wanted.get.kind
  of Kind.Thing: Message.WhichThing
  of Kind.Place: Message.Where
  of Kind.Direction: Message.WhichWay
  of Kind.Amount: Message.HowMuch
  of Kind.Text: Message.WhatWords
  of Kind.Stroke: (if talk.traced.len == 0: Message.FromWhere else: Message.ThenWhere)


proc addParameter(strip: JsObject, text: string, by: Modality) =
  ## Show parameter that action has, with modality that gave it where modalities differ.
  let parameter = make("span", "parameter", text)
  if TALK.given.anyIt(it.by != TALK.by_action):
    parameter.add make("small", "", $shown(LUT_NAME_BY_MODALITY[by]))
  strip.add parameter


proc shownParameter(parameter: Parameter): string =
  ## Write parameter for person.
  case parameter.kind
  of Kind.Thing:
    let thing = TALK.state.thing(parameter.thing)
    if thing.isSome: thing.get.shown(LANGUAGE_PAGE) else: parameter.thing
  of Kind.Direction: $shown(LUT_NAME_BY_DIRECTION[parameter.direction])
  of Kind.Stroke: $shown(parameter.stroke.len.placesCounted)
  else: parameter.toText


proc drawStrip() =
  ## Offer names of actions, or say what action in making has, what it wants, and what can fill it.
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
    let is_stepped = TALK.isWalking and BY_LAST in MODALITIES_STEPPING and
        (if TALK.isWanting({Kind.Amount}): choices[i].kind == Choosing.Parameter and
            choices[i].parameter.amount == TALK.amount
        else: TALK.cursor == i)
    result.marked("stepped", is_stepped)
    parent.add result

  # While nothing is asked, strip is list of actions.
  if TALK.action.isNone:
    for i, choice in choices:
      if choice.kind != Choosing.Action: continue
      let button = strip.addChoice(i, "", $shown(LUT_NAME_BY_ACTION[choice.action]))
      button.attribute("title", cstring($KEYS_ACTION[choice.action].toUpperAscii))
    return

  # Show action, its parameters so far, and question.
  strip.addParameter($shown(LUT_NAME_BY_ACTION[TALK.action.get]), TALK.by_action)
  for kind in TALK.action.get.needs.slots.mapIt(it.kind).deduplicate:
    let given = TALK.parameter(kind)
    if given.isSome: strip.addParameter(given.get.parameter.shownParameter, given.get.by)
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

  # Offer choices that nothing on desk stands for, as thing that another one covers whole.
  for i, choice in choices:
    case choice.kind
    of Choosing.Parameter:
      let is_named = choice.parameter.kind in {Kind.Direction, Kind.Amount} or
          (choice.parameter.kind == Kind.Thing and not TALK.state.isShowing(choice.parameter.thing))
      if is_named: strip.addChoice(i, "choice", choice.parameter.shownParameter)
    of Choosing.Letter:
      if not is_open: continue
      if choice.letter == ' ': letters.addChoice(i, "wide", $shown(Framed.Space.words))
      else: letters.addChoice(i, "", $choice.letter)
    of Choosing.Back:
      # Words need more room than letter has on phone, so these stand past board, beside way out.
      if not is_open: continue
      strip.addChoice(i, "", $shown(Message.Back.words))
    of Choosing.Finish:
      let
        words = if TALK.isReady: Framed.Yes.words else: Message.Finish.words
      strip.addChoice(i, "choice", $shown(words))
    of Choosing.Turn:
      if not is_open: continue
      let turn = strip.addChoice(i, "", TALK.board.next.sample)
      turn.attribute("title", shown(TALK.board.next.shown))
      turn.attribute("data-is", "data")
    of Choosing.Leave:
      if is_text and not is_open:
        let more = makeButton("", "abc")
        more.id = cstring("abc")
        more.attribute("aria-label", shown(Framed.LettersLabel.words))
        strip.add more
      let words = if TALK.isReady: Framed.No.words else: Message.Leave.words
      strip.addChoice(i, "leave", $shown(words))
    of Choosing.Action, Choosing.Undo: discard
  if is_text and is_open: strip.add letters
  let is_typing = has_words or (BY_LAST in {Modality.Keys, Modality.Touch} and not is_open)
  if is_text and is_typing: byId("words").focus()


proc drawTold(answer = none(Words)) =
  ## Say what page answers, else what last action was and who gave each parameter.
  if answer.isSome or TALK.told.isSome: tell(if answer.isSome: answer.get else: TALK.told.get)
  elif TALK.last.isNone or TALK.action.isSome: byId("told").replaceChildren()
  else:
    let text = toText($TALK.last.get.action, TALK.last.get.given.mapIt(it.parameter))
    tellRan(TALK.last.get,
      if text.len > LETTERS_ANSWER: text[0 ..< LETTERS_ANSWER - 4] & " …)" else: text)


proc drawFile() =
  ## Write desk as text, where person does not write there now.
  let text = TALK.state.toFile
  KEY_FILE.keepText(text)
  if IS_FILE_EDITED: return
  byId("file").value = cstring(text)
  byId("file-problems").replaceChildren()


proc drawGrid() =
  ## Show which modalities did which action.
  MARKS.drawMarks(Action.toSeq, proc (action: Action): Words = LUT_NAME_BY_ACTION[action])


proc countMarks() =
  ## Note which modalities did last action, alone or together.
  if TALK.last.isNone or TALK.runs == RUNS_LAST: return
  RUNS_LAST = TALK.runs
  MARKS.count(TALK.last.get)
  drawGrid()


proc drawScan()


proc draw(answer = none(Words)) =
  ## Draw all that dialogue holds.
  if not TALK.isPlacing: MARK_EYES = none(Point)
  if not TALK.isWanting({Kind.Text}): IS_LETTERS = false
  drawThings()
  drawFocus()
  drawStrip()
  drawTold(answer)
  drawFile()
  countMarks()
  byId("undo").disabled = TALK.undone.len == 0
  byId("undo").marked("stepped", TALK.is_choosing and BY_LAST in MODALITIES_STEPPING and
      TALK.choices[TALK.cursor].kind == Choosing.Undo)
  byId("redo").disabled = TALK.redone.len == 0
  drawScan()


proc drawLanguage() =
  ## Write each word of page in its language.
  drawWords(proc (name: string): Option[Words] =
    for each in Shown:
      if $each == name: return some(each.words))
  drawGrid()



#[ Pointer ]#

proc toPlace(x, y: float): Point =
  ## Read place of desk under pointer.
  let
    frame = byId("desk").rect
    share_x = (x - frame.left.to(float)) / frame.width.to(float)
    share_y = (y - frame.top.to(float)) / frame.height.to(float)
  initPoint(int(share_x * float(UNITS)), int(share_y * float(UNITS)))


proc looksAgain()


proc noted(modality: Modality) =
  ## Note who gives signal, and let eyes aim again, since they never stop.
  BY_LAST = modality
  if IS_EYES and modality != Modality.Eyes: looksAgain()


proc focusDesk() =
  ## Move focus of keyboard to desk, save where person has begun line, whose words may point here.
  let line = byId("line")
  if line.isSame(DOCUMENT.activeElement) and $line.value.to(cstring) != "": return
  byId("desk").focus()


proc chosen(i: int, modality: Modality) =
  ## Take choice of strip.
  let choices = TALK.choices
  if i < 0 or i >= choices.len: return
  noted(modality)
  TALK.pick(choices[i], modality)
  if choices[i].kind notin {Choosing.Letter, Choosing.Back, Choosing.Turn}: focusDesk()
  draw()


proc tapped(point: Point, moment: Moment) =
  ## Take tap on desk: parameter that action wants, else held thing; double tap on bare desk writes.
  let
    is_double = moment.time - TAP_LAST.time < TIME_DOUBLE and
        travel(moment, TAP_LAST) < PIXELS_DOUBLE
    name = TALK.state.find(point)
  TAP_LAST = moment
  noted(Modality.Touch)
  TALK.aim(point, Modality.Touch)
  if TALK.isWanting({Kind.Thing, Kind.Place, Kind.Stroke}): TALK.take(Modality.Touch)
  elif TALK.action.isSome: discard
  elif name.isSome: TALK.give(initThing(name.get), Modality.Touch)
  elif is_double:
    TALK.begin(Action.Write, Modality.Touch)
    TALK.give(initPlace(point), Modality.Touch)
  else:
    TALK.leave
    TALK.aim(point, Modality.Touch)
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
  MOTION_STROKE = @[point]
  IS_GRABBED = false
  SWEEP = initSweep(moment)
  if not IS_SWIPES:
    MOTION_NOW = if corner.isNil: Motion.Tap else: Motion.Size
    MOTION_THING = if corner.isNil: TALK.state.find(point) else: TALK.held
    if MOTION_THING.isSome:
      let middle = TALK.state.place(MOTION_THING.get).get
      MOTION_GRAB = Point(x: middle.x - point.x, y: middle.y - point.y)
    return

  # Long press leaves action, where finger stays.
  proc holds() =
    ## Leave action.
    if MOTION_NOW != Motion.Swipe or SWEEP.is_stepped: return
    SWEEP.is_done = true
    noted(Modality.Swipes)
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
    let direction = SWEEP.nextStep(moment, is_end)
    if direction.isNone: return

    # Direction that action wants ends swipe, since rest of travel means nothing more.
    if TALK.isWanting({Kind.Direction}): SWEEP.is_done = true
    noted(Modality.Swipes)
    TALK.step(direction.get, Modality.Swipes)
    draw()


proc startDrag() =
  ## Decide what drag means: it moves thing that it starts on, else it draws.
  let is_moving = MOTION_THING.isSome and (TALK.action.isNone or
      (TALK.action == some(Action.Move) and
      (TALK.isWanting({Kind.Thing}) or TALK.held == MOTION_THING)))
  MOTION_NOW = if is_moving: Motion.Move else: Motion.Draw
  if is_moving and TALK.action.isNone:
    TALK.give(initThing(MOTION_THING.get), Modality.Touch)
    IS_GRABBED = true
    draw()


proc cancelled() =
  ## End motion that browser took away, and let go of thing that it alone held.
  if MOTION_NOW == Motion.Move and IS_GRABBED: TALK.leave
  MOTION_NOW = Motion.None
  unlater(MOTION_TIMER)
  for node in all(".dragged"): node.marked("dragged", false)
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
  ## Give action that whole drag of thing stands for: push where it was flick, else move.
  let
    point = toPlace(moment.x, moment.y)
    is_flick = moment.time - MOTION_FROM.time < TIME_FLICK and TALK.action.isNone
  if is_flick:
    TALK.begin(Action.Push, Modality.Touch)
    let direction = toDirection(moment.x - MOTION_FROM.x, moment.y - MOTION_FROM.y)
    TALK.give(initDirection(direction), Modality.Touch)
    return
  if TALK.action.isNone: TALK.begin(Action.Move, Modality.Touch)
  elif TALK.isWanting({Kind.Thing}): TALK.give(initThing(MOTION_THING.get), Modality.Touch)
  let goal = initPoint(point.x + MOTION_GRAB.x, point.y + MOTION_GRAB.y)
  TALK.give(initPlace(goal), Modality.Touch)


proc released(event: JsObject) =
  ## End motion of pointer, and give action that whole motion stands for.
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
    if not SWEEP.isTap(moment):
      swept(moment, is_end = true)
      return
    noted(Modality.Swipes)
    TALK.take(Modality.Swipes)
  of Motion.Move:
    noted(Modality.Touch)
    moved(moment)
  of Motion.Size:
    # Thing stays held, so corner does too.
    let thing = TALK.state.thing(MOTION_THING.get).get
    noted(Modality.Touch)
    TALK.begin(Action.Size, Modality.Touch)
    TALK.give(initAmount(thing.sizeAt(point)), Modality.Touch)
    TALK.give(initThing(thing.name), Modality.Touch)
  of Motion.Draw:
    noted(Modality.Touch)
    if not TALK.isWanting({Kind.Stroke}): TALK.begin(Action.Draw, Modality.Touch)
    TALK.give(initStroke((MOTION_STROKE & point).simplified), Modality.Touch)
  draw()



#[ Lines and voice ]#

proc notePointing(text: string, modality: Modality) =
  ## Keep where focus stands at each word that points, as that word comes in line of that modality.
  if IS_EYES: looksAgain()
  let count = text.countPointing
  while NOTED[modality].len < count:
    NOTED[modality].add Pointed(at: TALK.focus, near: TALK.near, by: TALK.by_focus.get(BY_LAST))
  NOTED[modality].setLen count


proc turnLanguage(language: Language) =
  ## Take language that person chose, and write page in it.
  keepLanguage(language)
  drawLanguage()
  draw()


proc said(text: string, modality: Modality) =
  ## Run line that person typed or spoke; name of language turns page.
  let language = text.toLanguage
  if language.isSome:
    turnLanguage(language.get)
    return
  notePointing(text, modality)
  BY_LAST = modality
  TALK.pointed = NOTED[modality]
  TALK.say(text, modality)
  (TALK.pointed, NOTED[modality]) = (newSeq[Pointed](), newSeq[Pointed]())
  draw()


proc heard(line: string) =
  ## Run phrase that person spoke, and repeat it where nothing came of it.
  said(line, Modality.Voice)
  if TALK.told.isSome and not TALK.isReady:
    byId("told").replaceChildren(
      make("span", "", $shown(line.heardWords)), make("span", "", $shown(TALK.told.get)))



#[ Eyes ]#

proc unsettled() =
  ## Forget what eyes rest on, bare place too.
  IS_SETTLING = false
  rested()


proc looksAgain() =
  ## Aim focus where eyes look now, if they look at desk.
  let node = DOCUMENT.elementFromPoint(GAZE.x, GAZE.y)
  if not node.closest("#desk").isNil and node.closest("#here").isNil:
    TALK.aim(toPlace(GAZE.x, GAZE.y), Modality.Eyes)


proc dwelt() =
  ## Take choice that eyes stayed on.
  let node = REST
  if node.isNil: return
  let name = $node.data("thing")
  node.marked("resting", false)
  BY_LAST = Modality.Eyes
  if $node.id.to(cstring) == "here":
    if MARK_EYES.isNone: return
    TALK.aim(MARK_EYES.get, Modality.Eyes)
    MARK_EYES = none(Point)
    TALK.take(Modality.Eyes)
    draw()
  elif node.hasAttribute("data-choice").to(bool):
    chosen(($node.data("choice")).parseInt, Modality.Eyes)
    REST = nil  # Strip is new, so eyes start again on what stands there now.
  elif name.len > 0:
    if name in TALK.offered: TALK.give(initThing(name), Modality.Eyes)
    draw()
  else: discard node.click()


proc settled() =
  ## Put mark where eyes stayed on bare place, or take line that they stayed on.
  IS_SETTLING = false
  if IS_EYES and TALK.isOnLine:
    BY_LAST = Modality.Eyes
    TALK.take(Modality.Eyes)
    draw()
  if not IS_EYES or not TALK.isPlacing: return
  MARK_EYES = some(toPlace(REST_FROM.x, REST_FROM.y))
  drawFocus()


proc looked(x, y: float) =
  ## Follow eyes: choice under them acts in time, and bare place takes mark.
  ##   Line lies over cards and has none, so eyes rest on it as on place.
  let
    ring = byId("gaze")
    before = TALK.near
  GAZE = (x, y)
  ring.hidden = false
  ring.style.transform = cstring("translate(" & $x & "px, " & $y & "px)")
  looksAgain()
  let
    node = DOCUMENT.elementFromPoint(x, y)
    choices = "button[data-choice], [data-view], [data-language], #here, #undo, #redo, #eyes, " &
        "#save, #open, #copy, #reset"
    choice =
      if TALK.isWanting({Kind.Thing}) and not TALK.isOnLine:
        node.closest(cstring(choices & ", .thing"))
      else: node.closest(cstring(choices))
  if TALK.near != before and not TALK.isPlacing:
    drawThings()
    drawLines()

  # Wait on choice under eyes.
  if not choice.isNil:
    IS_SETTLING = false
    choice.restsOn(dwelt)
    return

  # Wait on bare place or line, while eyes stay near where they came to rest.
  if not (TALK.isPlacing or TALK.isOnLine) or node.closest("#desk").isNil:
    unsettled()
    return
  if IS_SETTLING and abs(x - REST_FROM.x) + abs(y - REST_FROM.y) < PIXELS_REST: return
  unsettled()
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
    unsettled()
    MARK_EYES = none(Point)
    byId("gaze").hidden = true
  draw()



#[ One button ]#

func groups(talk: Dialogue[Desk, Action]): seq[seq[int]] =
  ## Group choices that one button steps through, each by its index.
  let choices = talk.choices
  for i, choice in choices:
    if i == 0 or choice.group != choices[i - 1].group: result.add @[i]
    else: result[^1].add i


proc nodesChosen(i: int): seq[JsObject] =
  ## Find what stands for choice on page.
  let choice = TALK.choices[i]
  if choice.kind == Choosing.Undo: return @[byId("undo")]
  if choice.kind == Choosing.Parameter and choice.parameter.kind == Kind.Place:
    return @[byId(cstring("cell-" & choice.parameter.toText))]
  result = all(cstring("[data-choice=\"" & $i & "\"]"))
  if choice.kind == Choosing.Parameter and choice.parameter.kind == Kind.Thing:
    let node = nodeThing(choice.parameter.thing)
    if not node.isNil: result.add node
    else:
      # Line has no card, so it takes colour of focus.
      TALK.near = some(choice.parameter.thing)
      drawLines()


proc rescan() =
  ## Start frame anew where other modality changed choices, since its group is gone then.
  let offered = TALK.choices.mapIt($it)
  if offered == SCAN_OFFERED: return
  SCAN_OFFERED = offered
  (SCAN_GROUP, SCAN_AT, SCAN_IDLE) = (none(int), 0, 0)


proc drawScan() =
  ## Mark group or choice that one button would take now.
  for node in all(".scanned"): node.marked("scanned", false)
  if not IS_SINGLE: return
  rescan()
  let
    groups = TALK.groups
    marked =
      if SCAN_GROUP.isNone: groups[SCAN_AT mod groups.len]
      else: @[groups[SCAN_GROUP.get][SCAN_AT mod groups[SCAN_GROUP.get].len]]
  for i in marked:
    for node in nodesChosen(i): node.marked("scanned", true)


proc scan() =
  ## Step to next group or choice in time; two empty rounds inside group lead out of it.
  proc goes() =
    ## Go on by one.
    rescan()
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
  ## Take what is marked: group of several opens, and choice goes to action.
  rescan()
  let
    groups = TALK.groups
    at = SCAN_AT mod groups[SCAN_GROUP.get(0)].len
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
    BY_LAST = Modality.Button
    TALK.pick(TALK.choices[i], Modality.Button)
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
  noted(Modality.Keys)
  case key
  of "ArrowLeft", "ArrowRight", "ArrowUp", "ArrowDown":
    let direction = parseEnum[Direction](key[5..^1])
    TALK.step(direction, Modality.Keys, if is_fine: FINE else: CELL)
  of "Enter", " ": TALK.take(Modality.Keys)
  of "Delete", "Backspace": TALK.beginNear(Action.Remove, Modality.Keys)
  else:
    if key.len != 1: return false
    if key[0] in Digits: return TALK.isTaken(key[0], Modality.Keys)
    if TALK.action.isSome: return false
    let action = KEYS_ACTION.find(key[0].toLowerAscii)
    if action < 0: return false
    TALK.beginNear(Action(action), Modality.Keys)
  true


proc escaped(id: string) =
  ## Leave way of input, begun line, or action, whichever person entered last.
  if IS_EYES: turnEyes(false)
  elif IS_SINGLE: turnSingle(false)
  elif id == "line" and $byId("line").value.to(cstring) != "":
    byId("line").value = cstring("")
    notePointing("", Modality.Text)
  else:
    noted(Modality.Keys)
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
  if is_control and key.toLowerAscii in ["z", "y"] and id notin ["line", "words"]:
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
      said(text, Modality.Text)
      return
    noted(Modality.Keys)
    TALK.give(initText(text), Modality.Keys)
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
  ## Take each whole node of desk that person writes; typing without rest is one action.
  ##   Cost: thing whose node is broken leaves desk until node is whole again.
  let
    read = text.toDesk
    list = byId("file-problems")
  IS_FILE_EDITED = true
  list.replaceChildren()
  for problem in read.problems:
    list.add make("li", "", $shown(problemShown(problem.line, problem.words)))
  if read.problems.anyIt(it.words == ROOT.rootMissing) or read.desk == TALK.state: return
  TALK.grouped("file"): TALK.replace(read.desk)
  draw(some(Shown.FollowsFile.words))


proc fileOpened(text, name: string) =
  ## Take whole file, and say what of it page could not read; file of no desk changes nothing.
  let read = text.toDesk
  IS_FILE_EDITED = false
  if read.problems.anyIt(it.words == ROOT.rootMissing):
    draw(some(ROOT.rootMissing))
    return
  TALK.replace(read.desk)
  draw(some(name.openedFile))
  if read.problems.len == 0: return
  let problem = read.problems[0]
  byId("told").add make("span", "", $shown(problemShown(problem.line, problem.words)))


proc fileJoined(text: string) =
  ## Take desk that other tab of this page kept; tab that emptied storage leaves first desk to both.
  ##   Text that person left unfinished in field stays there, and counts once they write on.
  let
    read = (if text.len > 0: text else: TEXT_FIRST).toDesk
    is_edited = IS_FILE_EDITED
  if read.problems.anyIt(it.words == ROOT.rootMissing): return
  IS_FILE_EDITED = $byId("file").value.to(cstring) != TALK.state.toFile
  TALK.grouped("joined"): TALK.join(read.desk)
  draw()
  IS_FILE_EDITED = is_edited



#[ Start ]#

proc buildPage() =
  ## Build cells with their numbers, grid of actions and modalities, and button for each language.
  for row in 1..SPLIT:
    for column in 1..SPLIT:
      let cell = make("span", "", $row & $column)
      cell.id = cstring("cell-" & $row & $column)
      byId("cells").add cell
  buildMarks[Action]()
  buildLanguages()


proc clicked(event: JsObject) =
  ## Answer press on button, by pointer or by key.
  let
    modality = if event.detail.to(int) == 0: Modality.Keys else: Modality.Touch
    is_pressed = event.isTrusted.to(bool) and modality == Modality.Touch
    target = event.target
  if is_pressed and IS_SINGLE and target.closest("#single, [data-view]").isNil:
    singlePressed()
    return
  if is_pressed and IS_EYES and target.closest("#eyes").isNil: return  # Eyes press nothing.
  let
    choice = target.closest("[data-choice]")
    view = target.closest("[data-view]")
    language = target.closest("[data-language]")
  if not choice.isNil: chosen(($choice.data("choice")).parseInt, modality)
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
  desk.listen("pointercancel", proc (event: JsObject) = cancelled())
  WINDOW.listen("pointermove", proc (event: JsObject) =
    if IS_EYES: looked(event.clientX.to(float), event.clientY.to(float)))
  DOCUMENT.listen("click", clicked)


proc wireFields() =
  ## Lead keys, fields and file to dialogue.
  DOCUMENT.listen("keydown", keyPressed)
  DOCUMENT.listen("input", proc (event: JsObject) =
    let text = $event.target.value.to(cstring)
    case $event.target.id.to(cstring)
    of "line": notePointing(text, Modality.Text)
    of "words": TALK.typed = text
    of "file": fileEdited(text)
    else: discard)
  byId("file").listen("blur", proc (event: JsObject) =
    IS_FILE_EDITED = false
    if ($byId("file").value.to(cstring)).toDesk.problems.len == 0: drawFile())
  wireFile(FILE_SAVED, proc (): string = TALK.state.toFile, fileOpened)
  KEY_FILE.follow(fileJoined)
  byId("reset").listen("click", proc (event: JsObject) =
    TALK.replace(TEXT_FIRST.toDesk.desk)
    draw(some(Shown.FirstAgain.words)))


proc wireWays() =
  ## Lead each way that needs turning on to its button.
  byId("eyes").listen("click", proc (event: JsObject) = turnEyes(not IS_EYES))
  byId("swipes").listen("click", proc (event: JsObject) =
    IS_SWIPES = not IS_SWIPES
    byId("swipes").attribute("aria-pressed", cstring($IS_SWIPES))
    byId("swipes-help").hidden = not IS_SWIPES
    byId("desk").marked("swiped", IS_SWIPES)
    draw())
  byId("single").listen("click", proc (event: JsObject) =
    if not IS_SINGLE or event.detail.to(int) > 0: turnSingle(not IS_SINGLE))
  wireVoice(Voiced(
    tell: proc (words: Words) = drawTold(some(words)),
    note: proc (text: string) = notePointing(text, Modality.Voice),
    say: heard,
    invite: Shown.Listening.words
  ))


proc tick() =
  ## Turn hands of clock, while desk holds one.
  if TALK.state.thing("clock").isSome and MOTION_NOW == Motion.None: drawThings()
  discard later(tick, PAUSE_CLOCK)


proc main() =
  ## Read kept desk and language, build page, and wire every modality.
  let
    kept = ($kept(KEY_FILE)).toDesk  # Desk that person emptied is kept too.
    is_kept = kept.problems.len == 0
  TALK = initDialogue[Desk, Action](if is_kept: kept.desk else: TEXT_FIRST.toDesk.desk)
  findLanguage()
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
