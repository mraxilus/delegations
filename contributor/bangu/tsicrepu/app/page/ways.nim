## Let button, key, typed line and file of settings each reach every action of page (#1935).
##   One dialogue of `tailor` takes them all, so each action runs in one place: routine of page.
##   Text of file is source of each setting. Change of setting rewrites one value where it stands.
##     So comments that person wrote stay, and line that nobody can read loses itself alone.
##   Text that whole other one took place of stays behind one button, so no act of page loses it.
##     Cost: page keeps each such text, and forgets them all at its end.
##   Module holds card of settings too, which lists each action with its line and its keys.
##   Cost: page hears no change that other page of browser makes to text, until next visit.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi, options, sequtils, strutils]

import tailor/[dialogues, lines, texts]
from tailor/words as spoken import nil

import ./[actions, browser, keeping, words]


type Handlers* = object  ## Define what page does for this module.
  run*: proc (action: Action; words: string; by: Modality)  ## Do action, which takes words or none.
  show*: proc (chosen: Chosen)  ## Show each setting as it stands.
  say*: proc (words: string)  ## Say why line did nothing, or nothing where words are empty.

const
  KEY_TEXT = "tsicrepu settings"  ## Hold key that storage keeps text of settings under.
  NAME_FILE = "tsicrepu.nif.txt"  ## Name file that person saves; host refuses `.nif`.

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  PAGE: Handlers
  DIALOGUE = initDialogue[Chosen, Action](initSettings[Action]())
  TEXT: string  ## Hold text of settings.
  TEXTS_BEFORE: seq[string]  ## Hold each text that other one took place of, next one last.
  CHOSEN = initSettings[Action]()  ## Hold settings as text gives them.
  KEYS: seq[Key[Action]]
  PROBLEMS: seq[Problem]
  IS_KEPT = true  ## Tell whether storage holds text.



#[ Settings ]#

proc drawSettings*() =
  ## Show text, each action, and what page passes over in text, while card shows them.
  ##   Field that holds text already is left alone, so caret of person stays.
  if byId("settings").hidden.to(bool): return
  let problems = PROBLEMS.mapIt(
      LANGUAGE_PAGE.problem(it.line, it.words[spoken.Language.English])) &
    (if IS_KEPT: @[] else: @[Message.SettingsLost.words(LANGUAGE_PAGE)])
  if byId("settings-text").value.to(cstring) != cstring(TEXT):
    byId("settings-text").value = cstring(TEXT)
  byId("settings-actions").innerHTML = cstring(KEYS.toMarkup(LANGUAGE_PAGE))
  if byId("settings-sayings").childElementCount.to(int) == 0:
    byId("settings-sayings").innerHTML = cstring(MARKUP_SAYINGS)
  byId("settings-problems").textContent = cstring(problems.join("\n"))
  byId("settings-before").hidden = TEXTS_BEFORE.len == 0


proc drawKey() =
  ## Show key of times on its button, as text gives it, or none.
  let chords = KEYS.chords(Action.Times)
  byId("times-key").hidden = chords.len == 0
  byId("times-key").textContent = cstring(if chords.len > 0: chords[0] else: "")


proc take(text: string) =
  ## Read text as settings, keys and problems, and have page show what it says.
  let read = text.readSettings(ROOT, CHOSEN)
  (TEXT, CHOSEN, KEYS, PROBLEMS) = (text, read.settings, read.keys, read.problems)
  DIALOGUE.replace(CHOSEN)
  PAGE.show(CHOSEN)
  drawKey()
  drawSettings()


proc keep(text: string) =
  ## Take text of person, and keep it for next visit.
  IS_KEPT = store(KEY_TEXT, cstring(text))
  take(text)


proc replaceText(text: string) =
  ## Put whole other text in place of that of person, which one button then brings back.
  if text == TEXT: return
  TEXTS_BEFORE.add TEXT
  keep(text)


proc bringBack() =
  ## Put text back that went last, and send one that stands there to far end.
  ##   So presses go round over all, and lose none.
  ##   Original: `bringBack` of `curator/teacher/app/settings_page.nim` (II.9).
  TEXTS_BEFORE.keepItIf(it != TEXT)  # Person can write same one by hand.
  if TEXTS_BEFORE.len == 0:
    PAGE.say(Message.SettingsFirst.words(LANGUAGE_PAGE))
    return
  let text = TEXTS_BEFORE.pop
  TEXTS_BEFORE.insert(TEXT, 0)
  keep(text)


proc openText(text: string) =
  ## Take file that person chose, unless it holds no list of page, as picture or other text.
  if text.readSettings(ROOT, CHOSEN).problems.anyIt(it.words == spoken.rootMissing(ROOT)):
    PAGE.say(Message.SettingsForeign.words(LANGUAGE_PAGE))
  else: replaceText(text)


proc saveText() {.async.} =
  ## Give text to person as file, and say what came of it.
  let came = $await giveFile(NAME_FILE, cstring(TEXT))
  if came == "declined": return
  PAGE.say(words(
    if came == "given": Message.SettingsGiven else: Message.SettingsFailed, LANGUAGE_PAGE))



#[ Ways ]#

proc chooseFile*(id_input, id_button: cstring) =
  ## Open list of files for input of page.
  ##   Browser lists them only after press, and voice or timer is none (#1935).
  ##     Page then takes key to button that lists them, and says what to press there.
  if isActive():
    discard byId(id_input).click()
    return
  discard byId(id_button).focus()
  PAGE.say(Message.LinePress.words(LANGUAGE_PAGE))


proc isAsked*(): bool = DIALOGUE.isReady
  ## Tell whether page waits for yes or no.


proc leaveQuestion*() =
  ## Forget what page asked, since person went on without answer.
  DIALOGUE.leave
  PAGE.say("")


proc lineAsked(): string =
  ## Give line that page asks about, with its value, so person reads what yes would do.
  result = $DIALOGUE.action.get
  for given in DIALOGUE.given:
    result.add " " & (
      if given.parameter.kind == Kind.Thing: given.parameter.thing else: given.parameter.text)


proc follow(runs: int) =
  ## Do what dialogue ran since it had run so often, keep what changed, and say what it answers.
  PAGE.say("")
  if DIALOGUE.runs != runs:
    let ran = DIALOGUE.last.get
    case ran.action
    of Action.Save: discard saveText()
    of Action.Load:
      if byId("settings").hidden.to(bool): PAGE.run(Action.Change, "", ran.by_action)
      chooseFile("settings-file", "settings-open-file")
    of Action.Reset: replaceText(TEXT_FIRST)
    of Action.Before: bringBack()
    of Action.Times: discard  # Its value is what changed, below.
    else:
      let words = if ran.given.len > 0: ran.given[0].parameter.text else: ""
      PAGE.run(ran.action, words, ran.by_action)
  if DIALOGUE.state.values != CHOSEN.values:
    # Write value alone, since keys and lines that page passes over stay as they were.
    (TEXT, CHOSEN) = (TEXT.withSettings(ROOT, CHOSEN, DIALOGUE.state), DIALOGUE.state)
    IS_KEPT = store(KEY_TEXT, cstring(TEXT))
    PAGE.show(CHOSEN)
    drawSettings()
  if DIALOGUE.told.isSome:
    PAGE.say(
      if isAsked(): LANGUAGE_PAGE.asked(lineAsked())
      else: LANGUAGE_PAGE.told(DIALOGUE.told.get[spoken.Language.English])
    )


proc ask*(action: Action) =
  ## Run action for person who pressed its button; setting takes its next value.
  let runs = DIALOGUE.runs
  DIALOGUE.begin(action, Modality.Touch)
  if action.described.has_value: DIALOGUE.give(initThing(FLIP), Modality.Touch)
  follow(runs)


proc obey*(line: string, modality: Modality, is_unsure = false) =
  ## Do what line says, or say why not; line that page heard with doubt waits for yes.
  ##   Steps over names of actions show nothing here, so page ends them at once.
  ##   So does action that lacks its words, which would else take next line as its own.
  ##   Empty line asks nothing, and takes last answer of page away.
  if line.strip.len == 0:
    PAGE.say("")
    return
  let runs = DIALOGUE.runs
  DIALOGUE.say(line.toLine, modality, is_unsure)
  if DIALOGUE.is_choosing: DIALOGUE.leave
  follow(runs)
  if DIALOGUE.runs == runs and DIALOGUE.action.isSome and not isAsked():
    if DIALOGUE.told.isNone:
      PAGE.say(LUT_MESSAGE_BY_ACTION[DIALOGUE.action.get].words(LANGUAGE_PAGE))
    DIALOGUE.leave


proc pressKey*(event: JsObject): bool =
  ## Run what file gives to key that person pressed, and tell whether it gives any.
  ##   Key that types something acts only where person types into no field.
  let chord = toChord($event.key.to(cstring), $event.code.to(cstring),
      is_control = event.isControlled, is_alt = event.altKey.to(bool),
      is_shift = event.shiftKey.to(bool))
  if chord.isTyping and event.isInField: return
  for key in KEYS:
    if key.chord != chord: continue
    discard event.preventDefault()
    if not event.repeat.to(bool): obey(key.toLine, Modality.Keys)
    return true


proc openWays*(page: Handlers) =
  ## Wire field and card, and open page as text of last visit says.
  PAGE = page
  let kept = $stored(KEY_TEXT)
  take(if kept.len > 0: kept else: TEXT_FIRST)
  byId("line-form").listen("submit", proc (event: JsObject) =
    discard event.preventDefault()
    let line = $byId("line").value.to(cstring)
    byId("line").value = cstring("")
    obey(line, Modality.Text))
  for (id, action) in {
    "settings-save": Action.Save, "settings-open-file": Action.Load,
    "settings-reset": Action.Reset, "settings-before": Action.Before,
  }:
    closureScope:
      let asked = action
      byId(cstring(id)).listen("click", proc (event: JsObject) = ask(asked))
  byId("settings-text").listen("input", proc (event: JsObject) =
    keep($byId("settings-text").value.to(cstring)))
  byId("settings-file").listen("change", proc (event: JsObject) =
    let file = byId("settings-file").files[0]
    byId("settings-file").value = cstring("")
    if not file.isAbsent: discard file.readText.then(proc (text: cstring) = openText($text)))
