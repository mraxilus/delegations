## Keep settings and keys of page in one text, which person reads, changes, saves and opens again.
##   Text is source: page opens from it, and writes each change of person back into it.
##     Change rewrites one value where it stands, so comments that person wrote stay.
##     Line that nobody can read loses itself alone, and list under text names it.
##   Text stands on card, as report and command do, and takes effect at each letter.
##   Keys stand there too, so person gives any key to any act, or takes it away (WCAG 2.2, 2.1.4).
##   Text is work of person: file, or first text, that takes its place leaves it behind one button.
##     Cost: page forgets that text at its end.
##   Pages of one browser share text, as they share index.
##   Browser that keeps nothing still lets settings hold for this visit.
##   Page gives routine that shows settings (`APPLY`), and asks this module for each act of key.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, jsffi, options, sequtils]

from tailor/words as spoken import nil
from tailor/texts import Problem

import ./[browser, chords, files_page, settings, tagging, words]


const
  KEY_SETTINGS* = "rictadni settings"  ## Hold key storage keeps text of settings under.
  NAME_FILE = "settings.nif.txt"  ## Name file that person saves; host refuses `.nif`.

var  #  Hold text of person, what it says, and elements of card while it is open.
  TEXT = TEXT_FIRST
  TEXT_BEFORE = ""  ## Hold text that other one took place of; empty where none did.
  CHOSEN*: Chosen  ## Hold settings as text gives them.
  KEYS: seq[Key[Action]]
  PROBLEMS: seq[string]  ## Say what is wrong with each line and key that page passes over.
  APPLY: proc(before: Chosen)  ## Hold routine of page that shows settings as they stand now.
  IS_KEPT = true  ## Tell whether storage holds text, and did not refuse last write of it.
  FIELD, LIST, SAYING, BEFORE: JsObject  ## Hold parts of card; nil until person opens it.


proc isOpen(): bool = not FIELD.isNil and FIELD.isConnected.to(bool)
  ## Test card shows text of settings now.


proc say(text: string) =
  ## Write what came of file, in its line on card.
  if isOpen(): SAYING.write(text)


proc draw() =
  ## Show text and what page passes over in it, while its card is open.
  ##   Field that holds text already is left alone, so caret of person stays.
  if not isOpen(): return
  if $FIELD.value.to(cstring) != TEXT: FIELD.value = cstring(TEXT)
  BEFORE.hidden = TEXT_BEFORE.len == 0
  discard LIST.replaceChildren()
  for problem in PROBLEMS:
    let item = make("li")
    item.innerHTML = cstring(problem.toMarkup)
    discard LIST.append(item)


proc take(text: string) =
  ## Read text as settings, keys and problems.
  let read = text.readSettings(ROOT, CHOSEN)
  (TEXT, CHOSEN, KEYS) = (text, read.settings, read.keys)
  PROBLEMS = read.problems.sortedByIt(it.line).mapIt(
    LANGUAGE_PAGE.settingsProblem(it.line, it.words[spoken.Language.English]))
  for key in KEYS:
    if not key.chord.isOnBoard: PROBLEMS.add LANGUAGE_PAGE.settingsKey(key.line, key.chord)


proc follow(text: string) =
  ## Take text of person, keep it, and have page show what it says.
  let before = CHOSEN
  take(text)
  IS_KEPT = store(KEY_SETTINGS, cstring(TEXT))
  draw()
  APPLY(before)


proc joinSettings*() =
  ## Take text that other page of browser wrote, and show what it says.
  let (kept, before) = (stored(KEY_SETTINGS), CHOSEN)
  take(if kept.len > 0: kept else: TEXT_FIRST)
  draw()
  APPLY(before)


proc change*(action: Action, value: Parameter) =
  ## Give setting value, as person asked by menu, key or panel, and write it where text holds it.
  ##   Value follows from what person sees, as flip does.
  ##   Text that other page kept with no event heard here comes first, so it stays.
  let outcome = CHOSEN.ran(action, [value])
  if outcome.problem.isSome: return
  let
    wanted = action.described.toParameter(outcome.state.values[action])
    kept = stored(KEY_SETTINGS)
  if IS_KEPT and kept.len > 0 and kept != TEXT: joinSettings()
  follow(TEXT.withSettings(ROOT, CHOSEN, CHOSEN.ran(action, [wanted]).state))


proc replaceText(text: string) =
  ## Put whole other text in place of that of person, whose own one button then brings back.
  if text == TEXT: return
  TEXT_BEFORE = TEXT
  follow(text)


proc openFile(text: string) =
  ## Take file that person chose, unless it holds no list of settings, as picture or other text.
  let is_foreign = text.readSettings(ROOT, CHOSEN).problems.anyIt(
    it.words == spoken.rootMissing(ROOT))
  say(if is_foreign: Message.SettingsForeign.words(LANGUAGE_PAGE) else: "")
  if not is_foreign: replaceText(text)


proc giveFile() =
  ## Give text to person as file, and say what comes of it.
  TEXT.give(NAME_FILE, proc(giving: Giving) =
    say(
      case giving
      of Giving.Asked: Message.SettingsAsked.words(LANGUAGE_PAGE)
      of Giving.Taken: Message.SettingsGiven.words(LANGUAGE_PAGE)
      of Giving.Declined: ""
      of Giving.Failed: Message.SettingsFailed.words(LANGUAGE_PAGE)
    ))


proc makeAct(message: Message, act: proc()): JsObject =
  ## Make button under text, and wire its act.
  result = make("button")
  result.`type` = cstring("button")
  result.write(message.words(LANGUAGE_PAGE))
  result.listen("click", proc(event: JsObject) = act())


proc openSettings*() =
  ## Open card on text of settings, whose title takes focus, since menu that opened it is far away.
  let
    title = make("h2", "title", Message.MenuSettings.words(LANGUAGE_PAGE))
    acts = make("div", "actions")
    input = make("input")
    hint = make("p", "meaning")
  openCard(title, Message.SettingsEntry.words(LANGUAGE_PAGE))
  hint.innerHTML = cstring(Message.SettingsHint.words(LANGUAGE_PAGE).toMarkup)
  FIELD = make("textarea", "raw settings").asData
  FIELD.spellcheck = false
  discard FIELD.setAttribute(cstring("aria-label"),
      cstring(Message.SettingsEntry.words(LANGUAGE_PAGE)))
  LIST = make("ul", "problems")
  SAYING = make("p", "part")
  for element in [LIST, SAYING]: discard element.setAttribute(cstring("role"), cstring("status"))
  BEFORE = makeAct(Message.SettingsBefore, proc() = replaceText(TEXT_BEFORE))
  input.`type` = cstring("file")
  input.accept = cstring(".nif,.txt")
  input.hidden = true
  input.listen("change", proc(event: JsObject) =
    input.readFile(proc(text: cstring) = openFile($text)))
  discard acts.append(makeAct(Message.SettingsOpen, proc() = discard input.click()),
      makeAct(Message.SettingsReset, proc() = replaceText(TEXT_FIRST)), BEFORE, input)
  whenGiving(proc() = discard acts.prepend(makeAct(Message.SettingsSave, giveFile)))
  FIELD.listen("input", proc(event: JsObject) = follow($FIELD.value.to(cstring)))
  discard byId("card").append(hint, FIELD, LIST, acts, SAYING)
  draw()
  discard title.focus()


proc keyPressed*(event: JsObject): Option[Key[Action]] =
  ## Find key of text that person pressed; `none` where text gives it to nothing.
  ##   Key that types something acts only where person types into no field.
  let chord = toChord($event.key.to(cstring), $event.code.to(cstring),
      is_control = event.isControlled, is_alt = event.altKey.to(bool),
      is_shift = event.shiftKey.to(bool))
  for key in KEYS:
    if key.chord != chord: continue
    if key.action.isSome or key.signal.get(Signal.Leave) in SIGNALS_STEP: return some(key)


proc chords*(action: Action): seq[string] =
  ## List each key of keyboard that calls act, for list of keys in menu.
  for key in KEYS:
    if key.action == some(action) and key.chord.isOnBoard: result.add key.chord


proc chords*(signal: Signal): seq[string] =
  ## List each key of keyboard that says word of `tailor`, for list of keys in menu.
  for key in KEYS:
    if key.signal == some(signal) and key.chord.isOnBoard: result.add key.chord


proc loadSettings*(apply: proc(before: Chosen)) =
  ## Read text that storage keeps, or that of new person, and have page show what it says.
  APPLY = apply
  CHOSEN = initSettings[Action]()
  let (kept, before) = (stored(KEY_SETTINGS), CHOSEN)
  take(if kept.len > 0: kept else: TEXT_FIRST)
  APPLY(before)
