## Keep settings and keys of page in one text, which person reads, changes, saves and opens again.
##   Text is source: page opens from it, and writes each change of person back into it.
##     Change rewrites one value where it stands, so comments that person wrote stay.
##     Line that nobody can read loses itself alone, and list under text names it.
##   Text stands on card, as report and command do, and takes effect at each letter.
##   Keys stand there too, so person gives any key to any act, or takes it away (WCAG 2.2, 2.1.4).
##   Text is work of person: each one that other text took place of stays behind one button.
##     That holds for file, for first text, for text that other page wrote unheard, and for change
##         of one value, as line that speech heard wrong.
##     Cost: page forgets those texts at its end.
##   Pages of one browser share text, as they share index.
##   Browser that keeps nothing still lets settings hold for this visit, and page says so.
##   Page gives routine that shows settings (`APPLY`), and asks this module for each act of key.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, jsffi, options, sequtils]

from tailor/words as spoken import nil
from tailor/texts import Problem

import ./[asides, browser, chords, files_page, settings, tagging, words]


type Keeping* {.pure.} = enum  ## Define what came of change of setting.
  Refused  ## Tell that setting takes no such value, so nothing changed.
  Lost  ## Tell that it holds for this visit alone, since browser keeps nothing.
  Kept

const
  KEY_SETTINGS* = "rictadni settings"  ## Hold key storage keeps text of settings under.
  MARK_PRESSED* = "data-pressed"
    ## Mark button that browser serves only once person pressed key or mouse, so voice cannot.
  NAME_FILE = "settings.nif.txt"  ## Name file that person saves; host refuses `.nif`.

var  #  Hold text of person, what it says, and elements of card while it is open.
  TEXT = TEXT_FIRST
  TEXTS_BEFORE: Asides  ## Hold each text that other one took place of.
  CHOSEN*: Chosen  ## Hold settings as text gives them.
  KEYS: seq[Key[Action]]
  PROBLEMS: seq[string]  ## Say what is wrong with each line and key that page passes over.
  PROBLEMS_SHOWN: seq[string]  ## Hold those that list of card names now.
  APPLY: proc(before: Chosen; is_rekeyed: bool)
    ## Hold routine of page that shows settings as they stand now, and keys where they changed.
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
  ##   List that names same problems is left alone too, since screen reader says each new one.
  if not isOpen(): return
  if $FIELD.value.to(cstring) != TEXT: FIELD.value = cstring(TEXT)
  BEFORE.hidden = TEXTS_BEFORE.len == 0
  let problems =
    PROBLEMS & (if IS_KEPT: @[] else: @[Message.SettingsLost.words(LANGUAGE_PAGE)])
  if problems == PROBLEMS_SHOWN: return
  PROBLEMS_SHOWN = problems
  discard LIST.replaceChildren()
  for problem in problems:
    let item = make("li")
    item.innerHTML = cstring(problem.toMarkup)
    discard LIST.append(item)


func problem(key: Key[Action]): string =
  ## Say why key of text does nothing on page; empty where it does something.
  ##   Key whose value setting refuses has words of `tailor`, as line of that setting has.
  if not key.chord.isOnBoard:
    return LANGUAGE_PAGE.settingsKey(key.line, key.chord, key.chord.toKnown)
  if key.chord.isMoving: return LANGUAGE_PAGE.settingsMoving(key.line, key.chord)
  if key.signal.isSome and key.signal.get notin SIGNALS_STEP + SIGNALS_WALK:
    return LANGUAGE_PAGE.settingsSignal(key.line, $key.signal.get)
  if key.signal.isSome and key.signal.get in SIGNALS_WALK and key.chord.isTyping:
    return LANGUAGE_PAGE.settingsWalking(key.line, key.chord)
  if key.action.isNone: return
  let refused = initSettings[Action]().ran(key.action.get, key.parameters).problem
  if refused.isSome:
    return LANGUAGE_PAGE.settingsProblem(key.line, refused.get[spoken.Language.English])


func isWalking(key: Key[Action]): bool =
  ## Tell whether key takes step of walk, as no key does that field keeps for itself.
  key.signal.isSome and key.signal.get in SIGNALS_WALK and not key.chord.isTyping


proc take(text: string) =
  ## Read text as settings, keys and problems, which stand in order of its lines.
  ##   Key of walk stays where new text gives its step none, and gives that key to nothing else.
  ##     Else person with few keys takes text that has none, as first one, and has no way back.
  ##     Cost: person who wants to end walk has to load page again, and card says so.
  let read = text.readSettings(ROOT, CHOSEN)
  var held: seq[Key[Action]]
  for key in KEYS:
    if key.isWalking and not read.keys.anyIt(
        it.chord == key.chord or (it.isWalking and it.signal == key.signal)): held.add key
  (TEXT, CHOSEN, KEYS) = (text, read.settings, read.keys & held)
  var found: seq[tuple[line: int, words: string]]
  for it in read.problems:
    found.add (it.line, LANGUAGE_PAGE.settingsProblem(it.line, it.words[spoken.Language.English]))
  for key in read.keys:
    if key.problem.len > 0: found.add (key.line, key.problem)
  PROBLEMS = found.sortedByIt(it.line).mapIt(it.words)
  if held.len > 0:
    PROBLEMS.add LANGUAGE_PAGE.settingsHeld(held.mapIt($it.signal.get).deduplicate)


proc show(text: string) =
  ## Take text, and have card and page show what it says.
  let (chosen, keys) = (CHOSEN, KEYS.mapIt((it.chord, it.action, it.signal)))
  take(text)
  draw()
  APPLY(chosen, is_rekeyed = keys != KEYS.mapIt((it.chord, it.action, it.signal)))


proc textUnheard(): string =
  ## Read text that other page kept with no event heard here; empty where none did.
  ##   Browser that refused last write holds older text of this page, which is no such one.
  let kept = stored(KEY_SETTINGS)
  if IS_KEPT and kept != TEXT: result = kept


proc keep(text: string) =
  ## Keep text in storage, and have page show what it says.
  IS_KEPT = store(KEY_SETTINGS, cstring(text))
  show(text)


proc follow(text: string) =
  ## Keep text that person wrote or chose; text that other page kept unheard goes aside for it.
  let unheard = textUnheard()
  if unheard.len > 0: TEXTS_BEFORE.setAside(unheard, next = text)
  keep(text)


proc joinSettings*() =
  ## Take text that other page of browser wrote, and show what it says.
  let kept = stored(KEY_SETTINGS)
  show(if kept.len > 0: kept else: TEXT_FIRST)


proc change*(action: Action, value: Parameter): Keeping =
  ## Give setting value, as person asked by menu, key or panel, and write it where text holds it.
  ##   Value follows from what person sees, as flip does.
  ##   Text that other page kept with no event heard here comes first, so it stays.
  let outcome = CHOSEN.ran(action, [value])
  if outcome.problem.isSome: return Keeping.Refused
  let wanted = action.described.toParameter(outcome.state.values[action])
  if textUnheard().len > 0: joinSettings()
  let text = TEXT.withSettings(ROOT, CHOSEN, CHOSEN.ran(action, [wanted]).state)
  TEXTS_BEFORE.setAside(TEXT, next = text)
  keep(text)
  if IS_KEPT: Keeping.Kept else: Keeping.Lost


proc replaceText(text: string) =
  ## Put whole other text in place of that of person, and say so, since field is not where they are.
  if text == TEXT: return
  TEXTS_BEFORE.setAside(TEXT, next = text)
  follow(text)
  say(Message.SettingsReplaced.words(LANGUAGE_PAGE))


proc bringBack() =
  ## Put last text of before in place of that of now, which goes behind each other one.
  follow(TEXTS_BEFORE.takeBack(TEXT))
  say(Message.SettingsReplaced.words(LANGUAGE_PAGE))


proc openFile(text: string) =
  ## Take file that person chose, unless it holds no list of settings, as picture or other text.
  let is_foreign = text.readSettings(ROOT, CHOSEN).problems.anyIt(
    it.words == spoken.rootMissing(ROOT))
  if is_foreign: say(Message.SettingsForeign.words(LANGUAGE_PAGE)) else: replaceText(text)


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
  PROBLEMS_SHOWN = @[]
  BEFORE = makeAct(Message.SettingsBefore, bringBack)
  input.`type` = cstring("file")
  input.accept = cstring(".nif,.txt")
  input.hidden = true
  input.listen("change", proc(event: JsObject) =
    input.readFile(proc(text: cstring) = openFile($text)))
  let open = makeAct(Message.SettingsOpen, proc() = discard input.click())
  discard open.setAttribute(cstring(MARK_PRESSED), cstring(""))
  discard acts.append(open, makeAct(Message.SettingsReset, proc() = replaceText(TEXT_FIRST)),
      BEFORE, input)
  whenGiving(proc() = discard acts.prepend(makeAct(Message.SettingsSave, giveFile)))
  FIELD.listen("input", proc(event: JsObject) = follow($FIELD.value.to(cstring)))
  discard byId("card").append(hint, FIELD, LIST, acts, SAYING)
  draw()
  discard title.focus()


proc keyPressed*(event: JsObject): Option[Key[Action]] =
  ## Find key of text that person pressed; `none` where text gives it to nothing.
  ##   Key that types something acts only where person types into no field.
  ##     So it takes no step of walk, which would end in first field (`problem` says so).
  let chord = toChord($event.key.to(cstring), $event.code.to(cstring),
      is_control = event.isControlled, is_alt = event.altKey.to(bool),
      is_shift = event.shiftKey.to(bool))
  for key in KEYS:
    if key.chord != chord: continue
    if key.action.isSome or key.signal.get(Signal.Finish) in SIGNALS_STEP or
        (key.signal.get(Signal.Finish) in SIGNALS_WALK and not key.chord.isTyping):
      return some(key)


proc chords*(action: Action): seq[string] =
  ## List each key of keyboard that calls act, for list of keys in menu.
  for key in KEYS:
    if key.action == some(action) and key.chord.isOnBoard: result.add key.chord


proc chords*(signal: Signal): seq[string] =
  ## List each key of keyboard that says word of `tailor`, for list of keys in menu.
  for key in KEYS:
    if key.signal == some(signal) and key.chord.isOnBoard: result.add key.chord


proc loadSettings*(apply: proc(before: Chosen; is_rekeyed: bool)) =
  ## Read text that storage keeps, or that of new person, and have page show what it says.
  (APPLY, CHOSEN) = (apply, initSettings[Action]())
  joinSettings()
