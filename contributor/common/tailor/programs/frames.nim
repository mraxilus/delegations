## Hold what both pages do alike: language, answers, voice, grid of modalities, file, rest of eyes.
##   Page gives what differs, as routine: how it draws, and what it does with line that it heard.
##   State of voice, eyes and language stands here, since browser gives each page one of them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options, sequtils, strutils]

import ../src/tailor, ../src/tailor/pages

import ./[browser, frames_shown]


type  #  Define grid, and what page does with voice.
  Mark* {.pure.} = enum  ## Define how modality did action in this visit.
    NotYet, Together, Alone

  Grid*[A] = array[A, array[Modality, Mark]]  ## Define grid of actions and modalities.

  Moment* = tuple[x, y, time: float]  ## Define place of pointer in window, and when.

  Sweep* = object  ## Define swipe that goes on.
    first*, last: Moment
    is_stepped*: bool  ## Tell whether swipe went step already.
    is_done*: bool  ## Tell whether swipe ended its action, so rest of it counts for nothing.

  Voiced* = object  ## Define what page does as voice goes on.
    tell*: proc (words: Words)  ## Show answer.
    note*: proc (text: string)  ## Take words that are not whole yet.
    say*: proc (line: string)  ## Run line.
    invite*: Words  ## Say what person can say, as page starts to listen.


const  #  Fix kept names, pauses and travel.
  #   Each pause and travel below was chosen by hand on this page, and no person was measured.
  #   `PIXELS_STEP` is 44, smallest target that finger hits well by guide of Apple (recalled).
  KEY_LANGUAGE = cstring("tailor-language")
  PAUSE_REST* = 1000  ## Bound time that eyes rest on choice before it acts, in milliseconds.
  PAUSE_SCAN* = 1100  ## Bound time that one button waits on each choice, in milliseconds.
  PAUSE_LONG* = 650  ## Bound time that finger stays down to leave action, in milliseconds.
  PAUSE_JOIN = 900.0  ## Bound milliseconds in which changes of one field are one step of undo.
  PIXELS_TAP = 12.0  ## Bound travel within which swipe is tap.
  PIXELS_SHORT = 16.0  ## Bound travel that makes one step of short swipe.
  PIXELS_STEP = 44.0  ## Bound travel of each step of long swipe.


var  #  Hold state that browser gives page once.
  LANGUAGE_PAGE* = Language.English
  IS_HEARING* = false
  REST*: JsObject  ## Hold choice that eyes rest on.
  REST_TIMER*: int
  VOICE_PAGE: Voiced
  GROUP_KEY = ""  ## Name field that changed last, so that its quick changes are one step of undo.
  GROUP_TIME = -1e9
  GROUP_COUNT = 0  ## Count groups, so that field after pause starts new one.
  IS_KEPT = true  ## Tell whether browser kept last text of page.
  IS_JOINING = false  ## Tell whether page takes text of other tab now, so that it sends none back.



#[ Undo ]#

proc nameGroup*(key: string): string =
  ## Name group of change that field makes now; empty key names none, so change is step of its own.
  if key.len > 0:
    if key != GROUP_KEY or now() - GROUP_TIME >= PAUSE_JOIN: inc GROUP_COUNT
    result = key & " " & $GROUP_COUNT
  (GROUP_KEY, GROUP_TIME) = (key, now())


template grouped*(dialogue: var Dialogue, key: string, change: untyped) =
  ## Make change as part of group of its field: quick ones in row are one step of undo.
  dialogue.group_undo = key.nameGroup
  change
  dialogue.group_undo = ""



#[ Language ]#

proc shown*(words: Words): cstring =
  ## Read words in language of page.
  let text = words[LANGUAGE_PAGE]
  cstring(when IS_FALSE_LANGUAGE: text.dressed else: text)


proc drawWords*(own: proc (name: string): Option[Words]) =
  ## Write each word of shell in language of page, and name language on root.
  ##   Page reads name of its own message; each other name is one that both pages show.
  ##   Title is path of page, whose last name alone has words of this page, so that name turns.
  let path = ($DOCUMENT.title.to(cstring)).split(SEPARATOR_PATH)
  DOCUMENT.documentElement.lang = cstring($LANGUAGE_PAGE)
  DOCUMENT.title = cstring((path[0 .. ^2] & $shown(own("Title").get)).join(SEPARATOR_PATH))
  byId("page").lang = cstring($LANGUAGE_PAGE)
  for node in all("[data-shown]"):
    let
      name = $node.data("shown")
      words = own(name)
    node.textContent = shown(if words.isSome: words.get else: parseEnum[Framed](name).words)
  for (id, message) in [("undo", Message.Undo), ("redo", Message.Redo)]:
    byId(cstring(id)).querySelector("span").textContent = shown(message.words)
  for button in all("[data-language]"):
    let is_on = $button.data("language") == $LANGUAGE_PAGE
    button.attribute("aria-pressed", cstring($is_on))
  byId("languages").attribute("aria-label", shown(Framed.LanguagesLabel.words))
  byId("voice").attribute("aria-label",
    shown((if IS_HEARING: Message.StopSpeaking else: Message.Speak).words))


proc buildLanguages*() =
  ## Build one button for each language, named in itself, with no flag (XIII.7).
  for language in Language:
    let button = makeButton("", LUT_NAME_BY_LANGUAGE[language])
    button.attribute("data-language", cstring($language))
    button.attribute("lang", cstring($language))
    byId("languages").add button


proc keepLanguage*(language: Language) =
  ## Take language that person chose, and keep it.
  LANGUAGE_PAGE = language
  discard keep(KEY_LANGUAGE, cstring($language))


proc findLanguage*() =
  ## Take language that person chose before, else first one that browser asks for.
  let kept = $kept(KEY_LANGUAGE)
  if kept == $Language.Lojban or (kept.len == 0 and isAsking(cstring($Language.Lojban))):
    LANGUAGE_PAGE = Language.Lojban



#[ Answers ]#

proc tellRan*[A](ran: Ran[A], text: string) =
  ## Say what last action was, as line takes it back, and which modality gave each parameter.
  let told = byId("told")
  told.replaceChildren(make("code", "", text))
  proc addBy(words: Words, by: Modality) =
    ## Name modality that gave parameter.
    told.add make("span", "", $shown(words) & ": " & $shown(LUT_NAME_BY_MODALITY[by]))
  if ran.given.allIt(it.by == ran.by_action) and ran.by_activation == ran.by_action:
    told.add make("span", "", $shown(LUT_NAME_BY_MODALITY[ran.by_action]))
    return
  addBy(Framed.GaveAction.words, ran.by_action)
  for given in ran.given: addBy(LUT_NAME_BY_KIND[given.parameter.kind], given.by)
  addBy(Framed.GaveActivation.words, ran.by_activation)


proc tell*(words: Words) =
  ## Show answer in place of last action.
  byId("told").textContent = shown(words)



#[ Grid ]#

proc count*[A](marks: var Grid[A], ran: Ran[A]) =
  ## Note which modalities did action, alone or together.
  let
    modalities = (ran.given.mapIt(it.by) & @[ran.by_action, ran.by_activation]).deduplicate
    mark = if modalities.len == 1: Mark.Alone else: Mark.Together
  for modality in modalities: marks[ran.action][modality] = max(marks[ran.action][modality], mark)


proc buildMarks*[A]() =
  ## Build grid of actions and modalities.
  let head = make("tr")
  head.add make("th")
  for modality in Modality:
    let
      cell = make("th")
      name = make("span")
    name.id = cstring("column-" & $modality)
    cell.add name
    head.add cell
  byId("marks").add head
  for action in A:
    let
      row = make("tr")
      name = make("th")
    row.id = cstring("marks-" & $action)
    name.id = cstring("action-" & $action)
    row.add name
    for modality in Modality:
      let
        cell = make("td")
        dot = make("i")
      dot.id = cstring("mark-" & $action & "-" & $modality)
      dot.attribute("role", "img")
      cell.add dot
      row.add cell
    byId("marks").add row


proc drawMarks*[A](marks: Grid[A], listed: seq[A], name: proc (action: A): Words) =
  ## Show which modalities did which action of list, alone or together.
  const words: array[Mark, Framed] = [Framed.NotYet, Framed.Together, Framed.Alone]
  var count = 0
  for action in A:
    byId(cstring("marks-" & $action)).hidden = action notin listed
    byId(cstring("action-" & $action)).textContent = shown(action.name)
    for modality in Modality:
      let
        mark = marks[action][modality]
        dot = byId(cstring("mark-" & $action & "-" & $modality))
      dot.className = cstring(if mark == Mark.NotYet: "" else: toLowerAscii($mark))
      dot.attribute("aria-label", shown(words[mark].words))
      count += ord(mark == Mark.Alone and action in listed)
  for modality in Modality:
    byId(cstring("column-" & $modality)).textContent = shown(LUT_NAME_BY_MODALITY[modality])
  let total = listed.len * (ord(Modality.high) + 1)
  byId("marks-count").textContent = shown(marksCounted(count, total))



#[ Voice ]#

proc drawVoice(words: Words) =
  ## Show whether page listens, and why it cannot.
  byId("voice").attribute("aria-pressed", cstring($IS_HEARING))
  byId("voice").attribute("aria-label",
    shown((if IS_HEARING: Message.StopSpeaking else: Message.Speak).words))
  VOICE_PAGE.tell(words)


proc voiceEnded(reason: cstring) =
  ## Say why listening ended, and forget words that never became whole.
  IS_HEARING = false
  VOICE_PAGE.note("")
  let framed =
    case $reason
    of "", "stopped", "viewer_stopped", "aborted": Framed.NotListening
    of "not_granted", "not-allowed", "service-not-allowed": Framed.MicrophoneRefused
    of "no-speech": Framed.HeardNothing
    of "hidden": Framed.StoppedHidden
    else: Framed.HearsNothing
  drawVoice(framed.words)


proc turnVoice*(is_on: bool) =
  ## Start or stop to listen.
  if is_on == IS_HEARING: return
  if is_on:
    VOICE_PAGE.note("")
    IS_HEARING = isListening()
    drawVoice(if IS_HEARING: VOICE_PAGE.invite else: Framed.HearsNothing.words)
  else:
    stopListening()
    IS_HEARING = false
    drawVoice(Framed.NotListening.words)


proc wireVoice*(voiced: Voiced) =
  ## Lead what person says to page.
  VOICE_PAGE = voiced
  byId("voice").listen("click", proc (event: JsObject) = turnVoice(not IS_HEARING))
  wireSpeech(Hearing(
    ended: voiceEnded,
    partial: proc (text: cstring) =
      VOICE_PAGE.note($text)
      VOICE_PAGE.tell([Language.English: "… " & $text, Language.Lojban: "… " & $text]),
    final: proc (text: cstring) =
      if ($text).strip.len > 0: VOICE_PAGE.say(($text).strip)
  ))



#[ Swipes ]#

proc at*(event: JsObject): Moment = (event.clientX.to(float), event.clientY.to(float), now())
  ## Read where pointer is, and when.


func travel*(a, b: Moment): float = abs(a.x - b.x) + abs(a.y - b.y)
  ## Measure travel of pointer between two moments.


func toDirection*(dx, dy: float): Direction =
  ## Read which way pointer went most.
  if abs(dx) >= abs(dy): (if dx < 0: Direction.Left else: Direction.Right)
  else: (if dy < 0: Direction.Up else: Direction.Down)


func initSweep*(moment: Moment): Sweep = Sweep(first: moment, last: moment)
  ## Begin swipe where finger comes down.


func isTap*(sweep: Sweep, moment: Moment): bool =
  ## Tell whether finger went nowhere before it left.
  not sweep.is_done and not sweep.is_stepped and travel(moment, sweep.first) < PIXELS_TAP


func nextStep*(sweep: var Sweep, moment: Moment, is_end: bool): Option[Direction] =
  ## Turn travel of swipe into its next step, so that person sees each one; none where it ends.
  let
    (dx, dy) = (moment.x - sweep.last.x, moment.y - sweep.last.y)
    bound = if is_end and not sweep.is_stepped: PIXELS_SHORT else: PIXELS_STEP
  if sweep.is_done or max(abs(dx), abs(dy)) < bound: return
  let direction = toDirection(dx, dy)
  sweep.is_stepped = true
  sweep.is_done = is_end
  sweep.last =
    case direction
    of Direction.Left: (sweep.last.x - PIXELS_STEP, moment.y, moment.time)
    of Direction.Right: (sweep.last.x + PIXELS_STEP, moment.y, moment.time)
    of Direction.Up: (moment.x, sweep.last.y - PIXELS_STEP, moment.time)
    of Direction.Down: (moment.x, sweep.last.y + PIXELS_STEP, moment.time)
  some(direction)



#[ Rest of eyes ]#

proc rested*() =
  ## Forget what eyes rest on.
  if not REST.isNil: REST.marked("resting", false)
  REST = nil
  unlater(REST_TIMER)


proc restsOn*(node: JsObject, dwelt: proc ()) =
  ## Wait on node that eyes came to; eyes that stay on it start no second wait.
  if not REST.isNil and REST.isSame(node): return
  rested()
  REST = node
  node.marked("resting", true)
  REST_TIMER = later(dwelt, PAUSE_REST)



#[ File ]#

proc keepText*(key: cstring, text: string) =
  ## Keep text of page in browser, and say over page where browser refuses.
  ##   Text that came from other tab is kept there already.
  if IS_JOINING: return
  IS_KEPT = keep(key, cstring(text))
  byId("unkept").hidden = IS_KEPT


proc follow*(key: cstring, joined: proc (text: string)) =
  ## Take text that other tab of this page kept, so both show one thing.
  ##   Tab whose own text browser refused takes none, since that text stands nowhere else.
  key.whenOther(proc (text: string) =
    if not IS_KEPT: return
    IS_JOINING = true
    joined(text)
    IS_JOINING = false)


proc unreadable(name: cstring) =
  ## Say that file gives no text, as folder does.
  tell(($name).refusedFile)


proc wireFile*(
  name: string, text: proc (): string, opened: proc (text, name: string)
) =
  ## Lead buttons under text of page to file: save, copy and open.
  ##   Voice and eyes list no files (`chooseFile`), so page leads person to button there.
  let take = proc (text, name: cstring) = opened($text, $name)
  byId("save").listen("click", proc (event: JsObject) =
    cstring(text()).toBlob.give(name, proc (giving: Giving) =
      let framed =
        case giving
        of Giving.Asked: return  # Host shows its question itself.
        of Giving.Taken: Framed.Saved
        of Giving.Declined: Framed.NotSaved
        of Giving.Crowded: Framed.SaveLater
        of Giving.Failed: Framed.CannotSave
      tell(framed.words)))
  byId("copy").listen("click", proc (event: JsObject) =
    copy(cstring(text()), proc (is_done: bool) =
      tell((if is_done: Framed.Copied else: Framed.CannotCopy).words)))
  byId("open").listen("click", proc (event: JsObject) =
    if not byId("pick").chooseFile(byId("open")): tell(Framed.PressOpen.words))
  byId("pick").whenChosen(take, unreadable)
  let pane = byId("view-text")
  pane.listen("dragover", proc (event: JsObject) = event.prevented)
  pane.listen("drop", proc (event: JsObject) =
    let file = event.dataTransfer.files[0]
    if file.isUndefined: return  # Words that person drags go where browser puts them.
    event.prevented
    file.readFile(take, unreadable))
  byId("save").hidden = true
  whenGiving(proc () = byId("save").hidden = false)
