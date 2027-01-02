## Turn events of page into signals of one dialogue, and draw editor that dialogue holds.
##   No rule of any setting stands here: values, steps and refusals come from table (`editors.nim`).
##   One routine takes each node that person chooses, by press, by rest of eyes or by one button.
##     So three modalities reach all that page shows, and none has code of its own for any setting.
##   Text of person is written after each signal, one value for each setting that changed.
##     So menu, voice and file never disagree, and undo keeps comments of person.
##   Menu is outline (`outlines.nim`): one branch open, and values of setting under its row.
##     Pointing at setting opens nothing, since rows below would move under eyes and arrows.
##   Search says line to dialogue of its own, and row shows what would come of it, before any
##       activation.
##   Eyes are stand-in: pointer that rests, and that no press counts from (no tracker tried it).
##   Cost: whole menu is laid out anew after each signal, which holds under 20 rows.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, jsffi, options, sequtils, strutils]

import ../src/tailor, ../src/tailor/pages

import ./[browser, curations, editors, editors_shown, findings, frames, frames_shown, wordings]


type  #  Define views of page, and rows that search finds.
  View {.pure.} = enum  ## Define what page shows, each under its tab.
    Editor = "editor"
    Text = "text"
    Project = "project"
    Ways = "ways"

  Found = object  ## Define what search offers at one row.
    setting: Option[Setting]
    parameter: Option[Parameter]  ## Hold value that row would put.
    command: Option[Command]
    place: Topic  ## Hold topic that setting is shown in.
    is_line: bool  ## Tell whether whole line of person runs it.


const  #  Fix kept names.
  KEY_FILE = cstring("tailor-proof-file")  ## Name text of person, as first build of page kept it.
  KEY_PLACES = cstring("tailor-editor-places")
  KEY_VIEW = cstring("tailor-editor-view")
  FILE_SAVED = "editor-settings.nif.txt"
    ## Name file that page saves; host refuses `.nif`.
  STEPS = [("-1", Direction.Left), ("+1", Direction.Right)]
    ## Name each button that steps amount, by its data.
  CHOSEN = "[data-language], [data-view], [data-letter], [data-change], .told, #abc, #yes, #no, " &
      "#undo, #redo, #save, #open, #copy, #reset"
    ## Select each node that person can choose by any modality.
  SIGNALS_STEPPING = {Signal.Next, Signal.Previous, Signal.Undo, Signal.Redo}
    ## List signals that key gives again while it stays down; others would take what nobody saw.

static:
  for setting in Setting: doAssert setting.described.has_value, "Page of editor draws no button."


var  #  Hold state of page; it has one person and one file, so state is global.
  TALK: Dialogue[Editor, Setting]
  CATALOGUE: Catalogue[Setting]  ## Hold settings of menu, ready for search.
  TEXT_FILE: string  ## Hold text of person.
  PLACES_KEPT: string  ## Hold text of project that browser has, or that of new person.
  FILE_SETTINGS: Settings[Setting]  ## Hold values that text stood for as page read it.
  FILE_KEYS: seq[Key[Setting]]
  FILE_PROBLEMS: seq[Problem]
  MARKS: Grid[Setting]
  RUNS_LAST = 0  ## Count actions that marks counted.
  VIEW_SHOWN = View.Editor
  OPEN: Topic  ## Hold branch that stands open; empty where outline is closed.
  FOCUS = none(Setting)  ## Hold setting that person pointed at last.
  HELD = none(Setting)  ## Hold setting whose values stand open under its row.
  GAZED: Topic  ## Hold topic that eyes look at; empty where they look elsewhere.
  QUERY = ""  ## Hold line as search reads it; empty shows whole outline.
  ROWS: seq[Found]
  NAMED: seq[Topic]  ## Hold topics that query names.
  AT = -1  ## Hold row of search that Enter runs; -1 for line as written.
  BY_LAST = Modality.Touch  ## Hold modality that gave last signal.
  IS_KEYED = false  ## Tell whether key, and not pointer, touched page last.
  IS_EYES, IS_SWIPES, IS_SINGLE, IS_LETTERS: bool
  IS_STEPPED: bool  ## Tell whether last line or key of file stepped over names or letters.
  WALK_HIDDEN = none(int)  ## Hold name that walk stood on as search hid it, for line that goes on.
  SWEEP: Sweep
  IS_SWEEPING = false
  SWEEP_TIMER, SCAN_TIMER: int
  SCAN_GROUP = none(int)  ## Hold group that one button is in; none while it steps through groups.
  SCAN_AT, SCAN_IDLE: int
  IS_ASKED = false  ## Tell whether frame walks answers that page waits for.



#[ Reading ]#

func isSwitch(setting: Setting): bool = setting.described.values == VALUES_SWITCH
  ## Tell whether setting is on or off.


proc value(setting: Setting): string = TALK.state.settings.values[setting]
  ## Read value that setting has now.


func words(value: Value): Words = value.shown
  ## Read name of value.


proc shownValue(setting: Setting, value: string): string =
  ## Write value as row shows it: number with its unit, name of value, or words of person.
  let about = setting.described
  case about.kind
  of Kind.Thing: $shown(about.values[about.names.find(value)].words)
  of Kind.Amount: (if about.unit.len > 0: value & " " & about.unit else: value)
  else: value


proc name(topic: Topic): Words =
  ## Name topic by its last gismu, since outline shows what holds it.
  let english = CATALOGUE.english(topic[^1], is_first = topic.len == 1)
  [english.capitalizeAscii, topic[^1]]


proc names(settings: seq[Setting]): seq[Words] = settings.mapIt(it.described.shown)
  ## Name each setting.


proc pending(setting: Setting): Option[Parameter] =
  ## Give value that search would put in setting; none where nothing would change.
  for row in ROWS:
    if row.setting != some(setting) or row.parameter.isNone: continue
    let outcome = TALK.state.ran(setting, [row.parameter.get])
    if outcome.problem.isNone and outcome.state.settings.values != TALK.state.settings.values:
      return row.parameter


proc nodeTold(topic: Topic): JsObject = byId(cstring("topic-" & topic.join("-")))
  ## Find row of topic; null where outline does not show it.

proc nodeTold(setting: Setting): JsObject = byId(cstring("told-" & $setting))
  ## Find button that stands for setting.


proc settingAt(node: JsObject): Option[Setting] =
  ## Read setting that node belongs to.
  let row = node.closest("[data-setting]")
  if row.isNil: return
  for setting in Setting:
    if $setting == $row.data("setting"): return some(setting)



#[ Drawing ]#

proc drawSample() =
  ## Show every setting on text itself.
  let
    sample = byId("sample")
    weight = value(Setting.Weight).toAmount.get / 100
  DOCUMENT.documentElement.attribute("data-look", cstring(value(Setting.Theme)))
  sample.attribute("data-typeface", cstring(value(Setting.Typeface)))
  sample.attribute("data-labels", cstring(value(Setting.Labels)))
  for (class_name, setting) in [("glossed", Setting.Glosses), ("barred", Setting.Bars),
      ("coloured", Setting.Colours), ("edged", Setting.Edge)]:
    sample.marked(cstring(class_name), value(setting) == "on")
  for (name, text) in [("--size", value(Setting.Size) & "px"),
      ("--gap", "calc(var(--size) * " & value(Setting.Spacing) & ")"),
      ("--weight", weight.toText & "em"), ("--slant", value(Setting.Slant) & "deg"),
      ("--width", value(Setting.Width) & "%")]:
    sample.style.setProperty(cstring(name), cstring(text))
  byId("sample-heading").textContent = cstring(value(Setting.Heading))


proc drawLetters(setting: Setting) =
  ## Show words so far, and board of letters where person has no keys at hand.
  let
    control = byId(cstring("control-" & $setting))
    field = byId(cstring("field-" & $setting))
    board = byId("letters")
    is_open = TALK.action == some(setting) and TALK.isWanting({Kind.Text}) and
        (IS_LETTERS or IS_EYES or IS_SINGLE or IS_SWIPES)
    text = if TALK.action == some(setting): TALK.typed else: value(setting)
  if not field.isSame(DOCUMENT.activeElement) or $field.value.to(cstring) != text:
    field.value = cstring(text)
  if not board.isNil: discard board.remove()
  if not is_open: return
  let letters = make("div")
  letters.id = cstring("letters")
  for i, choice in TALK.choices:
    let (class_name, text) =
      case choice.kind
      of Choosing.Letter:
        if choice.letter == ' ': ("wide", $shown(Framed.Space.words)) else: ("", $choice.letter)
      of Choosing.Back: ("wide", $shown(Message.Back.words))
      of Choosing.Finish: ("wide", $shown(Message.Finish.words))
      of Choosing.Turn: ("wide", TALK.board.next.sample)
      else: ("wide", $shown(Message.Leave.words))
    let button = makeButton(class_name, text)
    button.attribute("data-letter", cstring($i))
    button.attribute("data-group", cstring($choice.group))
    if choice.kind == Choosing.Turn: button.attribute("title", shown(TALK.board.next.shown))
    button.marked("stepped",
      (IS_STEPPED or BY_LAST == Modality.Swipes) and TALK.cursor == i)
    letters.add button
  control.add letters


proc drawRow(setting: Setting) =
  ## Show name and value of setting, and its values where they stand open.
  let
    about = setting.described
    (row, told) = (byId(cstring("row-" & $setting)), setting.nodeTold)
    (is_held, next) = (HELD == some(setting), setting.pending)
    is_chosen = AT in 0..ROWS.high and ROWS[AT].setting == some(setting)
    is_told = setting.isSwitch or (is_held and about.kind != Kind.Amount)
  row.marked("focused", FOCUS == some(setting) and (QUERY.len == 0 or IS_EYES))
  row.marked("chosen", is_chosen)
  row.marked("held", is_held)
  byId(cstring("name-" & $setting)).textContent = shown(about.shown)

  # Leave value out of row where values under it name one in force.
  byId(cstring("value-" & $setting)).textContent =
    cstring(if is_told: "" else: setting.shownValue(value(setting)))
  byId(cstring("next-" & $setting)).textContent = cstring(
    if next.isNone: ""
    elif next.get.kind == Kind.Text: "→ " & next.get.text
    else: "→ " & setting.shownValue(next.get.toText))
  if setting.isSwitch:
    told.attribute("aria-checked", cstring($(value(setting) == "on")))
    return
  told.attribute("aria-expanded", cstring($is_held))
  byId(cstring("control-" & $setting)).hidden = not is_held

  # Show value in force on each control.
  case about.kind
  of Kind.Thing:
    for button in all(cstring("#control-" & $setting & " [data-change]")):
      let change = $button.data("change")
      button.attribute("aria-pressed", cstring($(change == value(setting))))
      button.textContent = cstring(setting.shownValue(change))
  of Kind.Amount: byId(cstring("field-" & $setting)).value = cstring(value(setting))
  else: setting.drawLetters


proc drawMenu() =
  ## Show each row as it stands now.
  for setting in Setting: setting.drawRow


proc makeTopic(topic: Topic): JsObject =
  ## Make row of topic: one button, which opens and closes it.
  result = makeButton("told branch", "")
  result.id = cstring("topic-" & topic.join("-"))
  result.attribute("data-topic", cstring(topic.join(" ")))
  result.attribute("title", cstring(topic.toLujvo))  # One word that opens it by line or voice.
  let mark = make("span", "chevron")
  mark.attribute("aria-hidden", "true")
  result.add(mark, make("span", "name"))


proc drawOutline() =
  ## Lay rows out as tree: whole one with its open branch, or what search found.
  let
    is_finding = QUERY.len > 0
    found = ROWS.filterIt(it.setting.isSome)
    tree = CATALOGUE.curation.tree
    rows =
      if not is_finding: tree.outline(CATALOGUE.placed, OPEN)
      else: tree.outlineFound(CATALOGUE.placed,
        found.mapIt(Placed[Setting](action: it.setting.get, topic: it.place)), NAMED)
  var nodes: seq[JsObject]
  for row in rows:
    var node: JsObject
    if row.action.isSome: node = byId(cstring("row-" & $row.action.get))
    else:
      node = row.topic.nodeTold
      if node.isNil: node = row.topic.makeTopic
      node.attribute("aria-expanded", cstring($row.is_open))
      node.querySelector(".name").textContent = shown(row.topic.name)
    node.hidden = false
    node.style.setProperty(cstring("--depth"), cstring($row.depth))
    nodes.add node

  # Add commands that search found; row that outline leaves out stays in page, hidden.
  for i, row in ROWS:
    if row.command.isNone: continue
    let node = makeButton("told command", "")
    node.attribute("data-command", cstring($ord(row.command.get)))
    node.add make("span", "name", $shown(row.command.get.words))
    node.marked("chosen", i == AT)
    nodes.add node
  byId("none").hidden = not is_finding or nodes.len > 0
  for setting in Setting:
    if rows.anyIt(it.action == some(setting)): continue
    let row = byId(cstring("row-" & $setting))
    row.hidden = true
    nodes.add row
  byId("menu").laid nodes
  drawMenu()


proc drawText(id, text: string, problems: seq[Problem]) =
  ## Show text as it stands, and each problem at its line.
  let
    field = byId(cstring(id))
    list = byId(cstring(id & "-problems"))
  field.rewritten(cstring(text))
  list.replaceChildren()
  for problem in problems:
    list.add make("li", "", $shown(problemShown(problem.line, problem.words)))
  byId(cstring(id & "-state")).textContent = shown(
    linesCounted(problems.mapIt(it.line).deduplicate.len))


proc drawKeys() =
  ## Name on each row keys that file binds to it, where pointer rests and for screen reader.
  ##   Row shows none of them, since they made menu busy; text lists them all.
  let is_apple = isApple()
  for setting in Setting:
    let chords = FILE_KEYS.filterIt(it.action == some(setting)).mapIt(it.chord).deduplicate
    setting.nodeTold.attribute("aria-keyshortcuts",
      cstring(chords.mapIt(it.toShortcut(is_apple)).filterIt(it.len > 0).join(" ")))
    let titles = @[$shown(setting.described.helps)] & chords.mapIt(it.toShown(is_apple))
    setting.nodeTold.attribute("title", cstring(titles.join(" · ")))


proc drawGrid() =
  ## Show which modalities did which setting.
  MARKS.drawMarks(CATALOGUE.listed, proc (setting: Setting): Words = setting.described.shown)


proc drawTold(answer = none(Words)) =
  ## Say what page answers, else what last action was and who gave each parameter.
  let is_waiting = TALK.isReady
  if answer.isSome or TALK.told.isSome: tell(if answer.isSome: answer.get else: TALK.told.get)
  elif TALK.last.isNone: byId("told").replaceChildren()
  else:
    let ran = TALK.last.get
    tellRan(ran, toText($ran.action, [TALK.state.settings.parameter(ran.action)]))
  byId("ask").hidden = not is_waiting
  byId("answer").textContent =
    if VIEW_SHOWN == View.Project: byId("told").textContent.to(cstring) else: cstring("")


proc drawScan()
proc drawProject()


proc draw(answer = none(Words)) =
  ## Draw all that dialogue holds.
  if HELD.isNone and not TALK.is_choosing: (IS_LETTERS, IS_STEPPED) = (false, false)
  drawSample()
  drawOutline()
  drawText("file", TEXT_FILE, FILE_PROBLEMS)
  drawKeys()
  drawTold(answer)
  byId("undo").disabled = TALK.undone.len == 0
  byId("redo").disabled = TALK.redone.len == 0
  drawScan()



#[ Texts ]#

proc readFile(text: string, start = TALK.state.settings): Settings[Setting] =
  ## Read text of person, and name each setting there that stands in no menu, and each key that no
  ##   keyboard has.
  let read = text.readSettings(ROOT, start)
  (TEXT_FILE, FILE_KEYS, FILE_PROBLEMS) = (text, read.keys, read.problems)
  for key in read.keys:
    let problem = key.chord.problem
    if problem.isSome: FILE_PROBLEMS.add Problem(line: key.line, words: problem.get)
  for told in readActions[Setting](text, ROOT).actions:
    if told.action in CATALOGUE.listed: continue
    FILE_PROBLEMS.add Problem(line: told.line, words: ($told.action).settingHidden)
  FILE_PROBLEMS.sortByLine
  read.settings


proc search(query: string)


proc takePlaces() =
  ## Keep text of project, and lay menu out by it, where that text changed.
  ##   Comment alone moves nothing in menu, and is kept too.
  if TALK.state.places != PLACES_KEPT:
    PLACES_KEPT = TALK.state.places
    KEY_PLACES.keepText(PLACES_KEPT)
  if CATALOGUE.curation == TALK.state.curation and CATALOGUE.listed.len > 0: return
  CATALOGUE = TALK.state.curation.initCatalogue
  if HELD.isSome and HELD.get notin CATALOGUE.listed: HELD = none(Setting)
  if FOCUS.isSome and FOCUS.get notin CATALOGUE.listed: FOCUS = none(Setting)
  while OPEN.len > 0 and not CATALOGUE.placed.anyIt(it.topic.isUnder(OPEN)):
    OPEN.setLen OPEN.len - 1
  if QUERY.len > 0: search(QUERY)
  drawText("places", TALK.state.places, CATALOGUE.curation.problems)
  drawProject()
  drawGrid()


proc settle(answer = none(Words)) =
  ## Write what signal changed into both texts, count modalities, and draw.
  takePlaces()
  if TALK.state.settings != FILE_SETTINGS:
    TEXT_FILE = TEXT_FILE.withSettings(ROOT, FILE_SETTINGS, TALK.state.settings)
    FILE_SETTINGS = TALK.state.settings
  discard readFile(TEXT_FILE)
  KEY_FILE.keepText(TEXT_FILE)
  if TALK.last.isSome and TALK.runs != RUNS_LAST:
    MARKS.count(TALK.last.get)
    drawGrid()
  RUNS_LAST = TALK.runs
  draw(answer)



#[ Signals ]#

proc clearLine() =
  ## Clear line, so outline stands whole again.
  byId("line").value = cstring("")
  (QUERY, AT, ROWS, NAMED) = ("", -1, newSeq[Found](), newSeq[Topic]())
  WALK_HIDDEN = none(int)


proc reveal(setting: Setting, line = "") =
  ## Open branch that shows setting, at place that words of line fit best; one that does stays.
  let places = CATALOGUE.places(setting)
  if places.len > 0 and not places.anyIt(OPEN.isUnder(it)):
    OPEN = CATALOGUE.place(setting, line.toLowerAscii.splitWhitespace)


proc point(setting: Setting, modality: Modality) =
  ## Take setting as one that next value goes to; value that waits for its setting goes on waiting.
  FOCUS = some(setting)
  BY_LAST = modality
  if TALK.action != some(setting) and TALK.between.len == 0:
    TALK.begin(setting, modality, is_activating = false)


proc put(setting: Setting, parameter: Parameter, modality: Modality, key = "") =
  ## Give value to setting, in place of value that still waits for one.
  if TALK.between.len > 0: TALK.leave
  point(setting, modality)
  TALK.grouped(key): TALK.give(parameter, modality)
  settle()


proc step(setting: Setting, direction: Direction, modality: Modality) =
  ## Step value of setting.
  if TALK.between.len > 0: TALK.leave
  point(setting, modality)
  TALK.step(direction, modality)
  settle()


proc press(setting: Setting, modality: Modality, by_activation = none(Modality)) =
  ## Take row itself: value that waits or that search offers, else flip of switch, else its values.
  let next = setting.pending
  if setting in TALK.between:
    (FOCUS, BY_LAST) = (some(setting), modality)
    TALK.begin(setting, modality)
    settle()
  elif next.isSome: put(setting, next.get, modality)
  elif setting.isSwitch:
    point(setting, modality)
    put(setting, initThing(FLIP), by_activation.get(modality))
  else:
    if QUERY.len > 0:  # Branch stays where search showed it, once line is empty again.
      for row in ROWS:
        if row.setting == some(setting): OPEN = row.place
    HELD = if HELD == some(setting): none(Setting) else: some(setting)
    point(setting, modality)
    settle(some(takesShown(setting.described)))


proc endWalk() =
  ## End walk over names where other signal hides its row, since take would run what nobody sees.
  if TALK.is_choosing: TALK.leave


proc turnBranch(topic: Topic) =
  ## Open topic, which closes any other branch, or close it where it stands open.
  ##   Row that person took stays under finger where page can scroll that far.
  let before = topic.nodeTold.rect.top.to(float)
  OPEN = if QUERY.len == 0 and OPEN.isUnder(topic): topic[0..^2] else: topic
  HELD = none(Setting)
  endWalk()
  clearLine()
  draw()
  WINDOW.scrollBy(0, topic.nodeTold.rect.top.to(float) - before)


proc openTopic(topic: Topic) =
  ## Open topic that line named, and say how much it holds.
  OPEN = topic
  HELD = none(Setting)
  endWalk()
  let count = CATALOGUE.placed.filterIt(it.topic.isUnder(topic)).mapIt(it.action).deduplicate.len
  draw(some(topicOpened(topic.name, count)))


proc turnEyes(is_on: bool)
proc turnSwipes(is_on: bool)
proc turnSingle(is_on: bool)
proc openView(view: View)


proc turnLanguage(language: Language) =
  ## Take language that person chose, and write page in it.
  keepLanguage(language)
  drawWords(proc (name: string): Option[Words] =
    for each in Shown:
      if $each == name: return some(each.words))
  byId("menu").attribute("aria-label", shown(Shown.Menu.words))
  for (change, shown_step) in [("-1", Shown.Less), ("+1", Shown.More)]:
    for button in all(cstring(".control button[data-change=\"" & change & "\"]")):
      button.attribute("aria-label", shown(shown_step.words))
  for button in all("#abc"): button.attribute("aria-label", shown(Framed.LettersLabel.words))
  drawProject()
  drawGrid()


proc run(command: Command) =
  ## Do what line asks of page itself.
  case command
  of Command.Undo, Command.Redo:
    TALK.turnBack(is_redo = command == Command.Redo)
    settle()
  of Command.StartOver:
    var state = TALK.state
    state.settings = initSettings[Setting]()
    TALK.replace(state)
    settle(some(Shown.FirstAgain.words))
  of Command.Listen: turnVoice(true)
  of Command.Quiet: turnVoice(false)
  of Command.Eyes: turnEyes(not IS_EYES)
  of Command.Swipes: turnSwipes(not IS_SWIPES)
  of Command.OneButton: turnSingle(not IS_SINGLE)
  of Command.Save: discard byId("save").click()
  of Command.Open:
    openView(View.Text)  # Button stands there, and voice is led to it.
    discard byId("open").click()
  of Command.Editor: openView(View.Editor)
  of Command.Text: openView(View.Text)
  of Command.Project: openView(View.Project)
  of Command.Ways: openView(View.Ways)
  of Command.Lojban, Command.English:
    turnLanguage(if command == Command.Lojban: Language.Lojban else: Language.English)
    draw()


proc showChoice() =
  ## Show choice that take would run now, since walk over names has no other sign on page.
  ##   Branch that holds setting opens, and page says what setting changes.
  let choice = TALK.choices[TALK.cursor]
  clearLine()
  HELD = none(Setting)
  if choice.kind == Choosing.Undo:
    settle(some(Message.Undo.words))
    return
  FOCUS = some(choice.action)
  reveal(choice.action)
  settle(some(takesShown(choice.action.described)))


proc said(line: string, modality: Modality) =
  ## Run line that person typed or spoke: command, topic, or whatever dialogue makes of it.
  BY_LAST = modality
  let
    command = line.toCommand
    topic = CATALOGUE.toTopic(line)
  if command.isSome:
    run(command.get)
    return
  if topic.isSome:
    openTopic(topic.get)
    return
  let before = (is_choosing: TALK.is_choosing, action: TALK.action, cursor: TALK.cursor,
    typed: TALK.typed)
  TALK.say(line, modality)

  # Show where step stands, in view that holds rows, whichever modality made it.
  IS_STEPPED = TALK.is_choosing or before.is_choosing or (TALK.action == before.action and
      (TALK.cursor != before.cursor or TALK.typed != before.typed))
  if IS_STEPPED:
    if VIEW_SHOWN != View.Editor: openView(View.Editor)
    IS_LETTERS = TALK.isWanting({Kind.Text})  # Board stays once finger takes letter of it.
  if TALK.is_choosing and TALK.told.isNone:  # Answer to line goes before name that walk is on.
    showChoice()
    return

  # Show setting that line named, with its values where line gave none.
  let setting =
    if TALK.action.isSome: TALK.action
    elif TALK.told.isNone and TALK.last.isSome: some(TALK.last.get.action)
    else: none(Setting)
  if TALK.between.len > 0:
    settle(some(fittingShown(TALK.between.names)))
    return
  let is_left = TALK.action.isNone and TALK.told.isNone and TALK.runs == RUNS_LAST
  if setting.isNone or is_left:
    if is_left: HELD = none(Setting)  # Line left setting and ran none, so its values close.
    settle()
    return
  FOCUS = setting
  reveal(setting.get, line)
  let is_open = TALK.action.isSome and TALK.runs == RUNS_LAST and TALK.told.isNone
  if is_open: HELD = if setting.get.isSwitch: none(Setting) else: setting
  settle(
    if is_open: some(takesShown(setting.get.described))
    else: none(Words))


proc heard(line: string) =
  ## Run phrase that person spoke, and repeat it where nothing came of it.
  said(line, Modality.Voice)
  if TALK.told.isSome and not TALK.isReady and TALK.between.len == 0:
    byId("told").replaceChildren(
      make("span", "", $shown(line.heardWords)), make("span", "", $shown(TALK.told.get)))


proc isTaken(node: JsObject, modality: Modality): bool =
  ## Take what node stands for, whichever modality chose it; false where it stands for nothing.
  let node = node.closest(cstring(CHOSEN))
  if node.isNil: return false
  BY_LAST = modality
  let (id, change, setting) = ($node.id.to(cstring), $node.data("change"), node.settingAt)
  if id in ["save", "open", "copy", "reset"]:
    # Press of finger or key reaches these by itself, so eyes alone need one made.
    if modality == Modality.Eyes: discard node.click()
    return true
  if node.hasAttribute("data-language").to(bool):
    turnLanguage(parseEnum[Language]($node.data("language")))
    draw()
  elif node.hasAttribute("data-view").to(bool): openView(parseEnum[View]($node.data("view")))
  elif node.hasAttribute("data-topic").to(bool):
    turnBranch(($node.data("topic")).splitWhitespace)
  elif node.hasAttribute("data-command").to(bool):
    let command = Command(($node.data("command")).parseInt)
    clearLine()
    run(command)
  elif node.hasAttribute("data-letter").to(bool):
    TALK.pick(TALK.choices[($node.data("letter")).parseInt], modality)
    settle()
  elif id == "undo" or id == "redo": run(if id == "undo": Command.Undo else: Command.Redo)
  elif id == "yes":
    TALK.take(modality)
    settle()
  elif id == "no":
    TALK.leave
    settle()
  elif id == "abc":
    IS_LETTERS = not IS_LETTERS
    point(setting.get, modality)
    settle()
  elif change.len > 0:
    for (name, direction) in STEPS:
      if change == name: step(setting.get, direction, modality)
    if setting.get.described.kind == Kind.Thing: put(setting.get, initThing(change), modality)
  else: press(setting.get, modality)
  true



#[ Search ]#

proc trial(query: string): tuple[found: Option[Found], is_refused: bool] =
  ## Say line to dialogue of its own, and give what would come of it, or that action refuses it.
  var talk = initDialogue[Editor, Setting](TALK.state)
  if TALK.action.isSome: talk.begin(TALK.action.get, Modality.Text)
  talk.say(query, Modality.Text)
  if talk.isReady: talk.activate(Modality.Text)  # Near miss shows what it was taken for.
  result.is_refused = talk.is_refused
  if talk.last.isNone: return
  let setting = talk.last.get.action
  result.found = some(
    Found(
      setting: some(setting), parameter: some(talk.state.settings.parameter(setting)),
      is_line: true
    ))


proc search(query: string) =
  ## Find what query leads to: action that it spells alone, else settings by tags and first letters.
  let words = query.toLowerAscii.splitWhitespace
  (QUERY, AT, ROWS) = (query.strip, -1, newSeq[Found]())
  NAMED = if words.len == 0: @[] else: CATALOGUE.named(words.join(" "))
  if words.len == 0: return
  let
    command = query.toCommand
    (whole, is_refused) =
      if NAMED.len == 0 and command.isNone: trial(query) else: (none(Found), false)
  proc place(setting: Setting): Topic = CATALOGUE.placeFound(setting, words, NAMED)
    ## Give place that search shows setting at.
  if command.isSome or whole.isSome:
    ROWS = @[whole.get(Found(command: command))]
    if whole.isSome: ROWS[0].place = place(whole.get.setting.get)
    AT = 0
    return

  # Find settings by tags; setting that fits every word leaves out those that fit some.
  let tagged = words.filterIt(CATALOGUE.found([it]).len > 0)
  var settings = if tagged.len > 0: CATALOGUE.findAll(tagged) else: @[]
  if settings.len == 0 and tagged.len > 0: settings = CATALOGUE.found(tagged)
  for setting in settings: ROWS.add Found(setting: some(setting))

  # Add each one whose names, help, tags or values open with every word.
  for setting in CATALOGUE.listed:
    if setting in settings: continue
    let
      about = setting.described
      gismu = CATALOGUE.curation.tags[setting].toGismu
      names = (@[$setting] & about.shown.toSeq & about.helps.toSeq & about.said & gismu &
          gismu.mapIt(CATALOGUE.english(it))).join(" ")
    if words.allIt(names.isOpening(it)):
      ROWS.add Found(setting: some(setting))
      continue
    for value in about.values:
      let own = (@[value.name] & value.shown.toSeq & value.said).join(" ")
      if words.allIt((names & " " & own).isOpening(it)):
        ROWS.add Found(setting: some(setting), parameter: some(initThing(value.name)))
        break
  for row in ROWS.mitems: row.place = place(row.setting.get)
  ROWS.keepItIf((let place = it.place; not NAMED.anyIt(place.isUnder(it) and place != it)))
  if ROWS.len == 0 and NAMED.len == 0:
    for command in Command:
      if words.allIt(command.words.join(" ").isOpening(it)): ROWS.add Found(command: some(command))
  if ROWS.len == 0 or CATALOGUE.toTopic(QUERY).isSome: return

  # Put rows in order of outline, so arrows walk them as they stand, and choose best one.
  let
    best = ROWS[0]
    order = CATALOGUE.curation.tree.outlineFound(CATALOGUE.placed,
      ROWS.filterIt(it.setting.isSome).mapIt(
        Placed[Setting](action: it.setting.get, topic: it.place)), NAMED).mapIt(it.action)
  if best.setting.isSome: ROWS = ROWS.sortedByIt(order.find(it.setting))
  if not is_refused: AT = ROWS.find(best)  # Enter then says why, and runs no row that line meets.


proc warmSearch() =
  ## Search once before person does, since browser compiles code of search at its first run.
  ##   First letter took 16 to 17 ms without it, which passes one frame (`PROVENANCE.md`, Cost).
  let kept = (QUERY, AT, ROWS, NAMED)
  for query in ["ska", "hide fanva"]: search(query)
  (QUERY, AT, ROWS, NAMED) = kept


proc lineChanged() =
  ## Narrow outline to what line finds, as person types.
  HELD = none(Setting)
  if TALK.is_choosing: WALK_HIDDEN = some(TALK.cursor)
  endWalk()
  search($byId("line").value.to(cstring))
  draw()
  let found =
    if QUERY.len == 0: ""
    elif ROWS.len == 0 and NAMED.len == 0: $shown(Shown.NothingFound.words)
    elif AT in 0..ROWS.high and ROWS[AT].setting.isSome:
      $shown(ROWS[AT].setting.get.described.shown) & ", 1 / " & $ROWS.len
    else: $(ROWS.len + NAMED.len)
  byId("found").textContent = cstring(found)


proc lineRun() =
  ## Run chosen row, else topic that line names, else line as written.
  let
    text = $byId("line").value.to(cstring)
    row = if AT in 0..ROWS.high: ROWS[AT] else: Found(is_line: true)
    named = if ROWS.len == 0: NAMED else: @[]
    hidden = WALK_HIDDEN
  BY_LAST = Modality.Text
  if text.strip.len == 0:
    if TALK.isReady:
      TALK.take(Modality.Keys)
      settle()
    return
  clearLine()
  if row.setting.isSome: OPEN = row.place
  if named.len > 0: openTopic(named[0])
  elif row.is_line:
    if hidden.isSome and TALK.action.isNone and hidden.get < TALK.choices.len:
      (TALK.is_choosing, TALK.cursor) = (true, hidden.get)  # So "next" typed twice goes on.
    said(text, Modality.Text)
    let is_lost = TALK.told.isSome and not TALK.isReady
    if is_lost: byId("line").value = cstring(text)
  elif row.command.isSome: run(row.command.get)
  elif row.parameter.isSome: put(row.setting.get, row.parameter.get, Modality.Text)
  else: press(row.setting.get, Modality.Text)



#[ Eyes ]#

proc dwelt() =
  ## Take what eyes stayed on; button that steps value takes one more step for each further rest.
  let node = REST
  if node.isNil: return
  node.marked("resting", false)
  let is_step = node.hasAttribute("data-change").to(bool)
  if not node.isTaken(Modality.Eyes) or not is_step: return
  REST = nil
  node.restsOn(dwelt)


proc looked(x, y: float) =
  ## Follow eyes: row under them comes into focus, and choice under them acts in time.
  let
    ring = byId("gaze")
    node = DOCUMENT.elementFromPoint(x, y)
    (branch, choice) = (node.closest(".branch"), node.closest(cstring(CHOSEN)))
    row = node.closest(".row")
  ring.hidden = false
  ring.style.transform = cstring("translate(" & $x & "px, " & $y & "px)")
  GAZED = if branch.isNil: @[] else: ($branch.data("topic")).splitWhitespace
  let setting = if row.isNil: none(Setting) else: row.settingAt
  if setting.isSome and FOCUS != setting:
    # Words begin once row is taken, and look ends neither question nor words of other modality.
    let is_waiting = TALK.isReady or TALK.isWanting({Kind.Text})
    if is_waiting or setting.get.described.kind == Kind.Text: FOCUS = setting
    else: point(setting.get, Modality.Eyes)
    draw()
  if choice.isNil: rested() else: choice.restsOn(dwelt)


proc turnEyes(is_on: bool) =
  ## Let pointer stand in for eyes, or give it back.
  IS_EYES = is_on
  byId("eyes").attribute("aria-pressed", cstring($is_on))
  byId("eyes-help").hidden = not is_on
  DOCUMENT.body.marked("eyed", is_on)
  if not is_on:
    rested()
    GAZED = @[]
    byId("gaze").hidden = true
  draw()


proc isGazeTaken(key: string): bool =
  ## Give key to what eyes look at, and tell whether key means anything there.
  let is_activating = key in [" ", "Enter"]
  if GAZED.len > 0 and (is_activating or key in ["ArrowRight", "ArrowLeft"]):
    rested()
    if is_activating or OPEN.isUnder(GAZED) == (key == "ArrowLeft"): turnBranch(GAZED)
    return true
  if FOCUS.isNone or not (is_activating or key in ["ArrowRight", "ArrowLeft", "+", "=", "-"]):
    return is_activating
  rested()
  let setting = FOCUS.get
  if not is_activating:
    if TALK.action != FOCUS: point(setting, Modality.Eyes)
    TALK.step(if key in ["ArrowLeft", "-"]: Direction.Left else: Direction.Right, Modality.Keys)
    settle()
  elif setting.described.kind == Kind.Thing:
    if TALK.action != FOCUS: point(setting, Modality.Eyes)
    TALK.give(initThing(FLIP), Modality.Keys)
    settle()
  else: press(setting, Modality.Keys)
  true



#[ One button ]#

proc groups(): seq[seq[JsObject]] =
  ## Group what one button steps through: answers that page waits for, then rows, languages and
  ##     undo, or values of open setting.
  for node in all("#ask:not([hidden]) button"): result.add @[node]
  if HELD.isNone:
    for selector in ["#menu > .told, #menu > .row:not([hidden]) > .told",
        "[data-language][aria-pressed=false]", "#undo:not([disabled])"]:
      for node in all(cstring(selector)): result.add @[node]
    return
  for node in all(cstring("#control-" & $HELD.get & " [data-change]")): result.add @[node]
  for node in all("#letters button"):
    let group = $node.data("group")
    if result.len > 0 and $result[^1][0].data("group") == group: result[^1].add node
    else: result.add @[node]
  result.add @[HELD.get.nodeTold]  # Row of setting closes it again.


proc rescan() =
  ## Start frame anew where question came or went, or where other modality closed group under it.
  let
    is_asked = not byId("ask").hidden.to(bool)
    is_gone = SCAN_GROUP.isSome and SCAN_GROUP.get > groups().high
  if is_asked != IS_ASKED or is_gone: (SCAN_GROUP, SCAN_AT, SCAN_IDLE) = (none(int), 0, 0)
  IS_ASKED = is_asked


proc drawScan() =
  ## Mark group or choice that one button would take now, or name that take would run.
  ##   Letter under steps comes into view too; one under swipes stays, since page would move.
  for node in all(".scanned"): node.marked("scanned", false)
  if not IS_SINGLE:
    if TALK.is_choosing:
      let
        choice = TALK.choices[TALK.cursor]
        node = if choice.kind == Choosing.Action: choice.action.nodeTold else: byId("undo")
      node.marked("scanned", true)
      node.brought
    elif IS_STEPPED:
      for node in all("#letters .stepped"): node.brought
    return
  rescan()
  let
    groups = groups()
    at = SCAN_GROUP.get(SCAN_AT mod groups.len)
    nodes =
      if SCAN_GROUP.isNone: groups[at]
      else: @[groups[at mod groups.len][SCAN_AT mod groups[at mod groups.len].len]]
  for node in nodes: node.marked("scanned", true)
  nodes[0].brought


proc scan() =
  ## Step to next group or choice in time; two empty rounds lead out of group or setting.
  proc goes() =
    ## Go on by one.
    rescan()
    let
      groups = groups()
      count = if SCAN_GROUP.isNone: groups.len else: groups[SCAN_GROUP.get].len
    inc SCAN_AT
    if SCAN_AT >= count:
      SCAN_AT = 0
      inc SCAN_IDLE
    if SCAN_IDLE >= 2 and SCAN_GROUP.isSome: (SCAN_GROUP, SCAN_IDLE) = (none(int), 0)
    elif SCAN_IDLE >= 2 and HELD.isSome:
      SCAN_IDLE = 0
      HELD = none(Setting)
      draw()
    drawScan()
    scan()
  unlater(SCAN_TIMER)
  SCAN_TIMER = later(goes, PAUSE_SCAN)


proc scanTo(node: JsObject) =
  ## Put frame on node, where rows around it moved.
  SCAN_AT = 0
  for i, group in groups():
    if group[0].isSame(node): SCAN_AT = i


proc singlePressed() =
  ## Take what is marked: group of several opens, and choice goes to page.
  let
    groups = groups()
    group = groups[SCAN_GROUP.get(SCAN_AT) mod groups.len]
  SCAN_IDLE = 0
  if SCAN_GROUP.isNone and group.len > 1: (SCAN_GROUP, SCAN_AT) = (some(SCAN_AT), 0)
  else:
    let
      node = group[if SCAN_GROUP.isNone: 0 else: SCAN_AT mod group.len]
      (topic, held) = ($node.data("topic"), HELD)
    SCAN_GROUP = none(int)
    discard node.isTaken(Modality.Button)

    # Keep frame where next choice stands: on topic that opened, on row that closed, or on value.
    if topic.len > 0: scanTo(topic.splitWhitespace.nodeTold)
    elif HELD != held: scanTo(if HELD.isSome: groups()[0][0] else: held.get.nodeTold)
    elif node.hasAttribute("data-letter").to(bool): SCAN_AT = 0
  drawScan()
  scan()


proc turnSingle(is_on: bool) =
  ## Start or stop steps of one button.
  IS_SINGLE = is_on
  byId("single").attribute("aria-pressed", cstring($is_on))
  byId("single-help").hidden = not is_on
  unlater(SCAN_TIMER)
  (SCAN_GROUP, SCAN_AT, SCAN_IDLE) = (none(int), 0, 0)
  if is_on:
    openView(View.Editor)
    clearLine()
    TALK.leave
    HELD = none(Setting)
    scan()
  draw()



#[ Swipes ]#

proc swiped(direction: Direction) =
  ## Go one step of swipe: over letters, to next setting, or to next value.
  BY_LAST = Modality.Swipes
  if TALK.isWanting({Kind.Text}):
    TALK.step(direction, Modality.Swipes)
    draw()
    return
  let
    order = TALK.state.actionsOffered(Setting)
    at = if FOCUS.isSome: order.find(FOCUS.get) else: -1
  if order.len == 0: return
  if direction in {Direction.Left, Direction.Right} and at >= 0:
    if FOCUS.get.described.kind != Kind.Text: step(FOCUS.get, direction, Modality.Swipes)
    return

  # Take next setting; words begin once finger taps, so that swipes can go on past them.
  let
    by = if direction == Direction.Up: -1 else: 1
    setting = order[max(0, (at + by + order.len) mod order.len)]
  HELD = none(Setting)
  reveal(setting)
  if setting.described.kind == Kind.Text:
    TALK.leave
    FOCUS = some(setting)
  else: point(setting, Modality.Swipes)
  draw(some(takesShown(setting.described)))


proc tapped() =
  ## Take tap over text: letter, next value of short list, or board of letters.
  BY_LAST = Modality.Swipes
  if TALK.isWanting({Kind.Text}):
    TALK.take(Modality.Swipes)
    settle()
  elif FOCUS.isNone: swiped(Direction.Down)
  elif FOCUS.get.described.kind == Kind.Thing: put(FOCUS.get, initThing(FLIP), Modality.Swipes)
  elif FOCUS.get.described.kind == Kind.Text:
    HELD = FOCUS
    point(FOCUS.get, Modality.Swipes)
    settle()


proc wireSwipes() =
  ## Read swipes over text that settings change.
  let sample = byId("sample")
  proc holds() =
    ## Leave setting, where finger stays.
    if not IS_SWEEPING or SWEEP.is_stepped: return
    SWEEP.is_done = true
    TALK.leave
    HELD = none(Setting)
    draw()
  proc swept(event: JsObject, is_end: bool) =
    ## Turn travel into steps, so that person sees each one.
    while true:
      let direction = SWEEP.nextStep(event.at, is_end)
      if direction.isNone: return
      swiped(direction.get)
  sample.listen("pointerdown", proc (event: JsObject) =
    if not IS_SWIPES: return
    IS_SWEEPING = true
    SWEEP = initSweep(event.at)
    sample.captured(event)
    SWEEP_TIMER = later(holds, PAUSE_LONG))
  sample.listen("pointermove", proc (event: JsObject) =
    if IS_SWEEPING: swept(event, is_end = false))
  sample.listen("pointercancel", proc (event: JsObject) = IS_SWEEPING = false)
  sample.listen("pointerup", proc (event: JsObject) =
    if not IS_SWEEPING: return
    IS_SWEEPING = false
    unlater(SWEEP_TIMER)
    if SWEEP.isTap(event.at): tapped() else: swept(event, is_end = true))


proc turnSwipes(is_on: bool) =
  ## Let swipes over text change settings, or let them scroll page.
  IS_SWIPES = is_on
  byId("swipes").attribute("aria-pressed", cstring($is_on))
  byId("swipes-help").hidden = not is_on
  byId("sample").marked("swiped", is_on)
  draw()



#[ Keys ]#

proc focusControl(setting: Setting) =
  ## Move focus of keyboard to values of setting, on one in force.
  let
    id = "#control-" & $setting
    node = DOCUMENT.querySelector(cstring(id & " [aria-pressed=true], " & id & " input"))
  if not node.isNil: discard node.focus()


proc isWalked(told: JsObject, key: string, is_inside: bool): bool =
  ## Walk outline as list of files is walked; false where key means nothing there.
  ##   Up and down take next row, right goes in, and left goes out.
  let
    rows = all("#menu > .told, #menu > .row:not([hidden]) > .told")
    at = rows.findIt((let row = it; row.isSame(told)))
    setting = told.settingAt
    is_open = told.matches("[aria-expanded=true]").to(bool)
  if at < 0: return false
  proc go(node: JsObject) = discard node.focus()
    ## Move focus of keyboard to row.
  proc depth(node: JsObject): int =
    ## Read how deep row stands.
    parseInt($node.closest("[style]").style.getPropertyValue(cstring("--depth")).to(cstring))
  case key
  of "ArrowDown": go(rows[min(rows.high, at + 1)])
  of "ArrowUp": go(if is_inside: told elif at == 0: byId("line") else: rows[at-1])
  of "ArrowRight":
    if setting.isNone and is_open: go(rows[min(rows.high, at + 1)])
    elif setting.isNone: turnBranch(($told.data("topic")).splitWhitespace)
    elif not setting.get.isSwitch:
      if not is_open: press(setting.get, Modality.Keys)
      focusControl(setting.get)
  of "ArrowLeft":
    if is_open: discard told.isTaken(Modality.Keys)
    else:
      for i in countdown(at - 1, 0):
        if rows[i].depth < told.depth:
          go(rows[i])
          break
  else: return false
  true


proc lineKeyed(key: string): bool =
  ## Walk what line found, run it, or empty it; false where key goes to line itself.
  case key
  of "ArrowDown", "ArrowUp":
    if QUERY.len > 0 and ROWS.len > 0:
      let by = if key == "ArrowDown": 1 else: ROWS.high
      AT = (max(AT, if by == 1: -1 else: 0) + by) mod ROWS.len
      draw()
    elif key == "ArrowDown": discard DOCUMENT.querySelector("#menu .told").focus()
  of "Enter": lineRun()
  of "Escape":
    clearLine()
    if TALK.isReady or TALK.is_choosing: TALK.leave
    draw()
  else: return false
  true


proc escaped(target: JsObject) =
  ## Leave way of input, values, or action that waits.
  let control = target.closest(".control")
  if IS_EYES: turnEyes(false)
  elif IS_SINGLE: turnSingle(false)
  elif TALK.isReady or TALK.is_choosing or TALK.between.len > 0:
    TALK.leave
    settle()
  elif not control.isNil: discard control.settingAt.get.nodeTold.focus()


proc isMenuKeyed(target: JsObject, key: string): bool =
  ## Give key to tabs or to outline; false where neither takes it.
  let (told, control) = (target.closest(".told"), target.closest(".control"))
  if not target.closest("[data-view]").isNil and key in ["ArrowRight", "ArrowLeft"]:
    let
      count = ord(View.high) + 1
      by = if key == "ArrowRight": 1 else: count - 1
    openView(View((ord(VIEW_SHOWN) + by) mod count))
    discard byId(cstring("tab-" & $VIEW_SHOWN)).focus()
    return true
  if not told.isNil: return isWalked(told, key, is_inside = false)
  if control.isNil or not target.closest("#letters").isNil: return false
  let setting = control.settingAt.get
  if key in ["ArrowDown", "ArrowUp"]: return isWalked(setting.nodeTold, key, is_inside = true)
  if key notin ["ArrowRight", "ArrowLeft"] or setting.described.kind == Kind.Text: return false
  step(setting, if key == "ArrowRight": Direction.Right else: Direction.Left, Modality.Keys)
  focusControl(setting)
  true


proc isKeyTaken(event: JsObject): bool =
  ## Answer key: one of file anywhere, then those of line, ways and outline.
  let
    key = $event.key.to(cstring)
    is_control = event.ctrlKey.to(bool) or event.metaKey.to(bool)
    is_alt = event.altKey.to(bool)
    pressed = FILE_KEYS.keyPressed(event.toPress)
    target = event.target
    is_typing = not target.closest("textarea, input[type=text]").isNil

  # Give key that file names what it calls there, in each view.
  #   One that field takes itself waits outside fields.
  #     So does signal, since field has undo of its own.
  #   Key that stays down steps on, but flips or takes once, since nobody means each one after.
  if pressed.isSome:
    let
      binding = pressed.get
      is_going = binding.signal.get(Signal.Take) in SIGNALS_STEPPING or
          binding.parameters.anyIt(it.kind == Kind.Amount and it.is_step)
    if not is_typing or not (binding.signal.isSome or binding.chord.isTyping):
      if is_going or not event.repeat.to(bool): said(binding.toLine, Modality.Keys)
      return true
  if is_control and key.toLowerAscii in ["z", "y"] and not is_typing:
    let is_redo = key.toLowerAscii == "y" or event.shiftKey.to(bool)
    run(if is_redo: Command.Redo else: Command.Undo)
    return true
  if (is_control and key.toLowerAscii == "k") or (key == "/" and not is_typing):
    openView(View.Editor)
    discard byId("line").focus()
    return true
  if is_control or is_alt: return false

  # Give key to field or way of input that person is in.
  if $target.id.to(cstring) == "line": return lineKeyed(key)
  if key == "Escape":
    escaped(target)
    return true
  if is_typing and (target.closest(".control").isNil or key notin ["ArrowDown", "ArrowUp"]):
    return false
  if IS_SINGLE and key in [" ", "Enter"]:
    if not event.repeat.to(bool): singlePressed()
    return true
  if IS_EYES: return isGazeTaken(key)
  isMenuKeyed(target, key)


proc keyPressed(event: JsObject) =
  ## Answer key, and keep browser from what it would do with it.
  IS_KEYED = true
  if not event.isComposing.to(bool) and event.isKeyTaken: event.prevented



#[ Views and file ]#

proc openView(view: View) =
  ## Show one view alone; text that settings change stands beside menu and beside file.
  VIEW_SHOWN = view
  discard keep(KEY_VIEW, cstring($view))
  for each in View:
    let tab = byId(cstring("tab-" & $each))
    tab.attribute("aria-selected", cstring($(each == view)))
    tab.attribute("tabindex", cstring(if each == view: "0" else: "-1"))
    byId(cstring("view-" & $each)).hidden = each != view
  byId("work").hidden = view notin {View.Editor, View.Text}
  if IS_SINGLE and view != View.Editor: turnSingle(false)  # Its frame walks rows of menu alone.
  WINDOW.scrollTo(0, 0)


proc fileEdited(text: string, start = TALK.state.settings, key = "file") =
  ## Take text as person writes it, and count each setting that it changed.
  ##   Setting whose node is broken keeps value of start.
  let
    before = TALK.state.settings
  var state = TALK.state
  state.settings = readFile(text, start)
  FILE_SETTINGS = state.settings
  TALK.grouped(key): TALK.replace(state)
  for setting in Setting:
    if before.values[setting] != state.settings.values[setting]:
      MARKS[setting][Modality.Text] = Mark.Alone
      FOCUS = some(setting)
  drawGrid()
  settle(some(Shown.FollowsFile.words))


proc fileOpened(text, name: string) =
  ## Take file that person opened or dropped; file of no settings changes nothing.
  ##   Broken node gives first value there, so file gives same state whatever stood before.
  let problems = readActions[Setting](text, ROOT).problems
  if problems.anyIt(it.words == ROOT.rootMissing):
    draw(some(ROOT.rootMissing))
    return
  fileEdited(text.withKeys(ROOT, KEYS_FIRST), start = initSettings[Setting](), key = "")
  draw(some(name.openedFile))


proc fileJoined(text: string) =
  ## Take text that other tab of this page kept; tab that emptied storage leaves first text to both.
  ##   Undo takes back its values, and not its comments and keys, as with file that person opens.
  ##   Text that lost its list, as inside comment that person still writes, stays and takes none.
  ##     Cost: their next letter then puts whole text in place of what other tab did.
  ##   Cost: text of older version, as of tab that stood open for days, gets later keys at next
  ##       visit.
  for each in [TEXT_FILE, text]:
    if each.len > 0 and
        readActions[Setting](each, ROOT).problems.anyIt(it.words == ROOT.rootMissing): return
  var state = TALK.state
  state.settings = readFile(
    if text.len > 0: text else: initEditor(state.places).toFile, initSettings[Setting]())
  FILE_SETTINGS = state.settings
  TALK.grouped("joined"): TALK.join(state)
  settle()


proc placesJoined(text: string) =
  ## Take text of project that other tab kept; empty one is that of new person.
  let places = if text.len > 0: text else: TEXT_PLACES
  TALK.grouped("joined"): TALK.join(TALK.state.withPlaces(places))
  settle()
  drawText("places", places, CATALOGUE.curation.problems)



#[ Side of project ]#

proc addGismu(parent: JsObject, gismu: string, is_first = false) =
  ## Add gismu, and its English quieter beside it.
  let
    word = make("span", "", gismu)
    english = make("small", "", CATALOGUE.english(gismu, is_first))
  word.attribute("lang", "jbo")
  english.attribute("lang", "en")
  parent.add(word, english)


proc addTopic(parent: JsObject, topic: Topic, first = 0) =
  ## Add each gismu of topic, from wide to narrow.
  for at in first ..< topic.len:
    if at > first: parent.add make("span", "arrow", "›")
    parent.addGismu(topic[at], is_first = at == 0)


proc drawTopic(list: JsObject, topic: Topic, judged: Judged, reason: Option[Words], is_kept: bool) =
  ## Add one topic with what it holds, what speaks against it, and button that turns it.
  let
    listed = CATALOGUE.listed
    item = make("li", if topic.len > 1 and is_kept: "deeper" else: "")
    (about, name) = (make("div"), make("div", "topic"))
    words = (if is_kept: Shown.LeaveOut else: Shown.KeepTopic).words
    button = makeButton("", $shown(words))
  name.addTopic(topic, first = if is_kept: topic.len - 1 else: 0)
  if topic.len > 1:
    let word = make("span", "lujvo", topic.toLujvo)
    word.attribute("lang", "jbo")
    name.add word
  about.add name
  if judged.actions.len > 0 and not (is_kept and topic.len == 1):
    let held = judged.actions.mapIt(listed[it]).names
    about.add make("div", "holds", $shown(editors_shown.listed(held)))
  if reason.isSome: about.add make("div", "remark", $shown(reason.get))
  button.attribute(cstring(if is_kept: "data-without" else: "data-with"), cstring(topic.join(" ")))
  button.attribute("aria-label", cstring($shown(words) & " " & topic.join(" ")))
  item.add(about, button)
  list.add item


proc reason(topic: Topic, judged: Judged, is_kept: bool): Option[Words] =
  ## Say what speaks against topic, or what widest one holds alone.
  let
    (tree, tags) = (CATALOGUE.curation.tree, CATALOGUE.curation.tagsListed)
    listed = CATALOGUE.listed
  if is_kept and topic.len == 1 and judged.actions.len > 0:
    let only = judged.actions.filterIt(tags[it].places(tree).len == 1).mapIt(listed[it])
    return some(countedShown(judged.actions.len, only.names))
  case judged.reason
  of Reason.Sorts: (if is_kept: none(Words) else: some(Shown.ReasonSorts.words))
  of Reason.Whole: some(Shown.ReasonWhole.words)
  of Reason.Alone: some(Shown.ReasonAlone.words)
  of Reason.Empty: some(Shown.ReasonEmpty.words)
  of Reason.Held: some(Shown.ReasonHeld.words)
  of Reason.Same:
    some(sameShown([CATALOGUE.english(judged.other), judged.other]))


proc describedNow(): Way =
  ## Read description that person writes now.
  ($byId("describe").value.to(cstring)).readWay(CATALOGUE.curation.words)


proc drawAdding() =
  ## Show tags of description, and places that kept topics give them, as person writes.
  let
    way = describedNow()
    name = $byId("which").value.to(cstring)
    tags = @[way].toTags(CATALOGUE.curation.words)
    places = tags.toGismu.places(CATALOGUE.curation.tree)
    (list, spots) = (byId("tags"), byId("spots"))
  for node in [list, spots, byId("added")]: node.replaceChildren()
  for tag in tags:
    let chip = make("li", if tag.is_broader: "broader" else: "")
    chip.addGismu(tag.gismu, is_first = tag.is_broader)
    list.add chip

  # Name settings that new one stands beside, at each of its places.
  for place in places:
    let
      (item, path) = (make("li"), make("div", "topic"))
      beside = CATALOGUE.listed.filterIt(
        (let setting = it; $setting != name and place in CATALOGUE.places(setting)))
      words = if beside.len > 0: beside.names.besideShown else: Shown.AloneThere.words
    path.addTopic(place)
    item.add(path, make("div", "holds", $shown(words)))
    spots.add item
  var remarks: seq[string]
  if tags.len > 0 and places.len == 0: remarks.add $shown(Shown.NoTopicHolds.words)
  for word in way.unread: remarks.add $shown(word.wordLost)
  for tag in way.tags:
    if tag.is_listed: remarks.add $shown(tag.word.wordListed(tag.explain))
  byId("describe-note").textContent = cstring(remarks.join(" "))
  byId("adding").disabled = tags.len == 0


proc drawProject() =
  ## Show each kept topic with what it holds, and each one left out with its reason.
  if CATALOGUE.listed.len == 0 and CATALOGUE.curation.tree.len == 0: return
  let
    (tree, tags) = (CATALOGUE.curation.tree, CATALOGUE.curation.tagsListed)
    (kept, left, propose) = (byId("tree"), byId("left"), byId("propose"))
    left_out = tree.candidates(tags)
    proposed = tags.propose(CATALOGUE.curation.words)
    is_proposed = proposed.allIt(it in tree) and tree.allIt(it in proposed)
    count = tags.mapIt(it.places(tree).len).foldl(a + b, 0)
  byId("possible").textContent = shown(pathsCounted(tags.countPaths, tags.len))
  byId("kept-count").textContent = shown(topicsCounted(tree.len, count))
  byId("left-count").textContent = shown(leftCounted(left_out.len))
  for node in [kept, left]: node.replaceChildren()
  for topic in tree:
    let judged = topic.judge(tree, tags)
    kept.drawTopic(topic, judged, reason(topic, judged, is_kept = true), is_kept = true)

  # Give reason against each topic that tree leaves out, most settings first.
  for topic in left_out.sortedByIt(-it.holding(tags).len):
    let judged = topic.judge(tree, tags)
    left.drawTopic(topic, judged, reason(topic, judged, is_kept = false), is_kept = false)
  propose.disabled = is_proposed
  propose.textContent =
    shown((if is_proposed: Shown.IsProposed else: Shown.UseProposed).words)

  # Name each setting that person can describe: new ones first.
  let
    which = byId("which")
    chosen = $which.value.to(cstring)
    (fresh, old) = (make("optgroup"), make("optgroup"))
  fresh.attribute("label", shown(Shown.NewSettings.words))
  old.attribute("label", shown(Shown.OldSettings.words))
  for setting in Setting:
    let node = make("option", "", $shown(setting.described.shown))
    node.attribute("value", cstring($setting))
    if setting in Setting.Weight..Setting.Edge: fresh.add node else: old.add node
  which.replaceChildren(fresh, old)
  if chosen.len > 0: which.value = cstring(chosen)
  drawAdding()


proc turnPlaces(text: string, answer: Words, key = "") =
  ## Take new text of project, and say what it changed.
  TALK.grouped(key): TALK.replace(TALK.state.withPlaces(text))
  settle(some(answer))


proc addPressed() =
  ## Add setting to menu by its description, and lead to it.
  let
    way = describedNow()
    modality = if IS_KEYED: Modality.Keys else: Modality.Touch
  for setting in Setting:
    if $setting != $byId("which").value.to(cstring): continue
    let is_new = setting notin CATALOGUE.listed
    TALK.replace(TALK.state.withPlaces(TALK.state.places.withDescription($setting, way.text)))
    takePlaces()
    if is_new and ("(" & $setting & " ") notin TEXT_FILE:
      TEXT_FILE = TEXT_FILE.withAction(ROOT, $setting, [TALK.state.settings.parameter(setting)])
    point(setting, modality)
    let words = settingPlaced(setting.described.shown,
      CATALOGUE.places(setting).mapIt(it.join(" › ")).join(", "))
    settle(some(words))
    byId("describe").value = cstring("")
    drawAdding()
    let show = makeButton("", $shown(Shown.ShowInMenu.words))
    show.attribute("data-show", cstring($setting))
    byId("added").add(make("span", "", $shown(words)), show)
    return


proc projectClicked(event: JsObject) =
  ## Answer press on side of project: topic left out, topic kept, or way to new setting.
  let
    without = event.target.closest("[data-without]")
    with = event.target.closest("[data-with]")
    show = event.target.closest("[data-show]")
  if not show.isNil:
    openView(View.Editor)
    clearLine()
    for setting in Setting:
      if $setting != $show.data("show"): continue
      reveal(setting)
      draw()
      setting.nodeTold.centred
  elif not without.isNil:
    let topic = ($without.data("without")).splitWhitespace
    turnPlaces(TALK.state.places.without(topic), topicLeft(topic.join(" › ")))
  elif not with.isNil:
    let topic = ($with.data("with")).splitWhitespace
    turnPlaces(TALK.state.places.withTopic(topic), topicKept(topic.join(" › ")))


proc wireProject() =
  ## Lead text of project, its tree and its form to page.
  byId("view-project").listen("click", projectClicked)
  byId("adding").listen("click", proc (event: JsObject) = addPressed())
  byId("describe").listen("keydown", proc (event: JsObject) =
    if $event.key.to(cstring) == "Enter" and not byId("adding").disabled.to(bool): addPressed())
  byId("which").listen("change", proc (event: JsObject) =
    for setting in Setting.Weight..Setting.Edge:
      if $setting == $byId("which").value.to(cstring) and setting notin CATALOGUE.listed:
        byId("describe").value = cstring(EXAMPLES[setting])
    drawAdding())
  byId("propose").listen("click", proc (event: JsObject) =
    let proposed = CATALOGUE.curation.tagsListed.propose(CATALOGUE.curation.words)
    turnPlaces(TALK.state.places.withTree(proposed), Shown.ProposedTaken.words))
  byId("places-reset").listen("click", proc (event: JsObject) =
    turnPlaces(TEXT_PLACES, Shown.FirstTopics.words))



#[ Start ]#

proc buildRow(setting: Setting): JsObject =
  ## Build row of setting: its name and value, and under them its controls, which switch lacks.
  let
    about = setting.described
    (row, told, control) = (make("div", "row"), makeButton("told", ""), make("div", "control"))
  row.id = cstring("row-" & $setting)
  row.attribute("data-setting", cstring($setting))
  row.hidden = true
  told.id = cstring("told-" & $setting)
  for part in ["name", "value", "next"]:
    let node = make("span", part)
    node.id = cstring(part & "-" & $setting)
    told.add node
  row.add told
  if setting.isSwitch:
    told.attribute("role", "switch")
    told.add make("span", "switch")
    return row

  # Build one control for each kind of value.
  control.id = cstring("control-" & $setting)
  told.attribute("aria-controls", control.id.to(cstring))
  proc button(change, text: string): JsObject =
    ## Make button that gives value or step.
    result = makeButton(if about.kind == Kind.Thing: "" else: "plain", text)
    result.attribute("data-change", cstring(change))
  let field = make("input")
  field.id = cstring("field-" & $setting)
  field.attribute("aria-labelledby", cstring("name-" & $setting))
  case about.kind
  of Kind.Thing:
    let tabs = make("div", "tabs")
    for value in about.values: tabs.add button(value.name, "")
    control.add tabs
  of Kind.Amount:
    for (name, value) in [("type", "range"), ("min", about.low.toText),
        ("max", about.high.toText), ("step", about.step.toText)]:
      field.attribute(cstring(name), cstring(value))
    control.add(button("-1", "−"), field, button("+1", "+"))
  else:
    let abc = makeButton("plain", "abc")
    abc.id = cstring("abc")
    field.attribute("type", "text")
    field.attribute("maxlength", cstring($int(about.high)))
    control.add(field, abc)
  row.add control
  row


proc clicked(event: JsObject) =
  ## Answer press on node, by pointer or by key.
  let
    modality = if event.detail.to(int) == 0: Modality.Keys else: Modality.Touch
    is_pressed = event.isTrusted.to(bool) and modality == Modality.Touch
    target = event.target
  if is_pressed and IS_SINGLE and target.closest("#single, [data-view]").isNil: singlePressed()
  elif is_pressed and IS_EYES and target.closest("#eyes").isNil: discard  # Eyes press nothing.
  else: discard target.isTaken(modality)


proc fieldChanged(event: JsObject) =
  ## Take what person writes or slides in field.
  let
    text = $event.target.value.to(cstring)
    modality = if IS_KEYED: Modality.Keys else: Modality.Touch
  case $event.target.id.to(cstring)
  of "line": lineChanged()
  of "file": fileEdited(text)
  of "places": turnPlaces(text, Shown.FollowsFile.words, key = "places")
  of "describe": drawAdding()
  else:
    let setting = event.target.settingAt
    if setting.isNone: return
    let parameter = if setting.get.described.kind == Kind.Amount: initAmount(text.toAmount.get(0))
      else: initText(text)
    put(setting.get, parameter, modality, key = "field " & $setting.get)


proc wireFields() =
  ## Lead keys, fields and file to page.
  DOCUMENT.listen("click", clicked)
  DOCUMENT.listen("keydown", keyPressed)
  DOCUMENT.listen("input", fieldChanged)
  WINDOW.listen("pointerdown", proc (event: JsObject) = IS_KEYED = false)
  WINDOW.listen("pointermove", proc (event: JsObject) =
    if IS_EYES: looked(event.clientX.to(float), event.clientY.to(float)))
  wireFile(FILE_SAVED, proc (): string = TEXT_FILE, fileOpened)
  KEY_FILE.follow(fileJoined)
  KEY_PLACES.follow(placesJoined)
  byId("reset").listen("click", proc (event: JsObject) = run(Command.StartOver))


proc wireWays() =
  ## Lead each way that needs turning on to its button.
  byId("eyes").listen("click", proc (event: JsObject) = turnEyes(not IS_EYES))
  byId("swipes").listen("click", proc (event: JsObject) = turnSwipes(not IS_SWIPES))
  byId("single").listen("click", proc (event: JsObject) =
    if not IS_SINGLE or event.detail.to(int) > 0: turnSingle(not IS_SINGLE))
  wireSwipes()
  wireVoice(Voiced(
    tell: proc (words: Words) = drawTold(some(words)),
    note: proc (text: string) = discard,
    say: heard,
    invite: Shown.Listening.words
  ))


proc main() =
  ## Read kept texts and language, build page, and wire every modality.
  let
    (places, view) = ($kept(KEY_PLACES), $kept(KEY_VIEW))
    curation = readCuration[Setting](places)
    is_own = curation.listed.len > 0 and not curation.isSame(initEditor().curation)
  PLACES_KEPT = if is_own: places else: TEXT_PLACES  # Comment alone gives way to text of page.
  TALK = initDialogue[Editor, Setting](initEditor(PLACES_KEPT))
  CATALOGUE = TALK.state.curation.initCatalogue
  TALK.state.settings = readFile(KEY_FILE.openText(ROOT, TALK.state.toFile, KEYS_FIRST))
  FILE_SETTINGS = TALK.state.settings
  for setting in Setting: byId("menu").add setting.buildRow
  buildMarks[Setting]()
  buildLanguages()
  byId("describe").value = cstring(EXAMPLES[Setting.Weight])
  drawText("places", TALK.state.places, CATALOGUE.curation.problems)
  findLanguage()
  turnLanguage(LANGUAGE_PAGE)
  wireFields()
  wireWays()
  wireProject()
  settle()
  openView(View.Editor)
  for each in View:
    if $each == view: openView(each)
  discard later(warmSearch, 0)


when isMainModule:
  main()
