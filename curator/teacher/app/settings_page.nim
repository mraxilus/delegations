## Keep each setting of page in one text, which person reads, changes, saves and opens again.
##   Text is source: page opens from it, and writes each change of person back into it.
##     Change rewrites one value where it stands, so comments that person wrote stay.
##     Line that nobody can read loses itself alone, and list under text names it.
##   Keys stand there too, so person gives any key to any setting, or takes it away.
##     Key can call button of table too, as `(key "C" (clear))`.
##     Key can make signal too, as `(key "U" (undo))`, which goes to same dialogue as typed line.
##     So page meets criterion 2.1.4 of WCAG 2.2 for keys of one letter.
##     Key that stays down steps on, but flips once, and all its steps are one act.
##   Text is work of person, so no act of page loses it.
##     File or first text that takes its place leaves it behind one button, and each older one too.
##     File that holds none of it takes no place at all.
##     Two tabs share one text: each value goes as last act says, and comments and keys stay.
##   Module makes its own elements, so project that leaves it out changes no other file but lines
##       that name it.
##   Page gives routine that reads its settings, and one that shows them.
##   Cost: page keeps each such text for that button, and forgets all at its end.
##   Cost: first text stands in storage once person changes one setting, so key that later edition
##       adds reaches that person only by act Start over.

{.experimental: "strictFuncs".}

import std/[algorithm, jsffi, options, sequtils]

import pkg/tailor/[files, texts]
from pkg/tailor/words as spoken import nil

import ./[
  browser,
  files_page,
  settings,
  shown,
  shown_tailor,
  storage_page,
  texts_page,
  wording,
]


const
  KEY = "teacher.settings"  ## Name text in storage, which every page of site shares.
  NAME_FILE = "teacher.nif.txt"  ## Name file that person saves; host refuses `.nif`.

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  TEXT: string  ## Hold text of person, or first one.
  TEXTS_BEFORE: seq[string]  ## Hold each text that whole other one took place of, next at end.
  KEPT_NOW: Kept  ## Hold settings that text gives, and those of browser where text is silent.
  KEYS: seq[Key[Setting]]
  PROBLEMS: seq[Saying]  ## Hold what is wrong with each line and key that page passes over.
  OPENING: Kept  ## Hold settings that page opened with, before it read any text.
  READ: proc (): Kept  ## Hold routine of page that gives settings as they stand.
  SHOW: proc (kept: Kept, is_act: bool, extent: Extent)
    ## Hold routine of page that shows settings, as act of its own or as part of one that goes on.
  SIGNALLED: proc (signal: Signal)  ## Hold routine that does what key asks beside settings.
  IS_SHOWING = false  ## Tell whether page shows settings now, so that none is written meanwhile.
  IS_STEPPING = false  ## Tell whether key that stepped amount is still down.
  FIELD, LIST, LINE, DETAILS, BUTTON_BEFORE: JsObject
  LINE_SAID: Saying  ## Hold what line says of file, for change of language.



#[ Text ]#

func toSaying(key: Key[Setting], words: spoken.Words): Saying =
  ## Give why key can never act, for language that page shows then.
  (proc (language: Language): string = language.keyShown(key.chord, words[language.toSpoken]))


proc drawText() =
  ## Show text and all that page passes over in it, where person looks at them.
  if not DETAILS.open.to(bool): return
  if FIELD.value.to(cstring) != cstring(TEXT): FIELD.value = cstring(TEXT)
  LIST.draw(PROBLEMS)


proc sayFile(saying: Saying) =
  ## Write line of file, in language that page shows now.
  LINE_SAID = saying
  LINE.textContent = cstring(if saying.isNil: "" else: saying(language()))


proc saySettings*() =
  ## Write each sentence of module anew, in language that page shows now.
  if DETAILS.isNil: return
  drawText()
  sayFile(LINE_SAID)


proc take(text: string) =
  ## Read text as settings, keys and problems; browser gives each value where person chose none.
  let read = text.readSettings(ROOT, KEPT_NOW)
  (TEXT, KEPT_NOW, KEYS) = (text, read.settings, read.keys)
  PROBLEMS = read.problems.sortedByIt(it.line).map(toSaying)
  for key in KEYS:
    let idle = key.idle
    if idle.isSome: PROBLEMS.add key.toSaying(idle.get)
  for setting in SETTINGS_BROWSER:
    if setting notin KEPT_NOW.chosen: KEPT_NOW.values[setting] = OPENING.values[setting]


proc showText(is_act: bool, extent = Extent.Whole) =
  ## Show on page what text says.
  IS_SHOWING = true
  SHOW(KEPT_NOW, is_act, extent)
  IS_SHOWING = false


proc follow(text: string, is_act: bool, extent = Extent.Whole) =
  ## Take text of person, and have page show what it says.
  take(text)
  showText(is_act, extent)
  keep(KEY, cstring(TEXT))
  drawText()


proc replaceText(text: string) =
  ## Put whole other text in place of that of person, whose own one button then brings back.
  if text == TEXT: return
  TEXTS_BEFORE.add TEXT
  BUTTON_BEFORE.hidden = false
  follow(text, is_act = true, Extent.Fresh)


proc bringBack() =
  ## Put text back that went last, and send one that stands there to far end.
  ##   So presses go round over all, and lose none.
  TEXTS_BEFORE.keepItIf(it != TEXT)  # Person can write same one by hand.
  if TEXTS_BEFORE.len == 0: return
  let text = TEXTS_BEFORE.pop
  TEXTS_BEFORE.insert(TEXT, 0)
  follow(text, is_act = true, Extent.Fresh)


proc writeNow(): bool =
  ## Write each setting that page shows otherwise than text says, and tell whether any did.
  let now = READ()
  result = now.values != KEPT_NOW.values
  if result: take(TEXT.withSettings(ROOT, KEPT_NOW, now))


proc keepSettings*() =
  ## Write each setting that person changed on page into text.
  if IS_SHOWING or READ.isNil or not writeNow(): return
  keep(KEY, cstring(TEXT))
  drawText()


proc joinText(text: string) =
  ## Take text that other tab wrote, with what this page shows as its values.
  ##   So picture of one tab stays when person picks other one in second tab.
  take(text)
  discard writeNow()
  drawText()


proc put*(kept: Kept, is_act = true) =
  ## Show settings that key or line gave on page, and write them into text.
  SHOW(kept, is_act, Extent.One)
  keepSettings()



#[ Keys ]#

proc hearSignals*(handler: proc (signal: Signal)) =
  ## Give each signal that key of file makes to handler.
  SIGNALLED = handler


proc takeKey(event: JsObject) =
  ## Change setting that text gives to key, where person types into no field.
  if event.isTyping or event.isComposing.to(bool): return
  let chord = toChord(
    $event.code.to(cstring),
    $event.key.to(cstring),
    is_control = event.ctrlKey.to(bool) or event.metaKey.to(bool),
    is_alt = event.altKey.to(bool),
    is_shift = event.shiftKey.to(bool),
  )
  for key in KEYS:
    if key.chord != chord: continue
    event.preventDefault()
    if event.repeat.to(bool) and not key.isStep: return
    keepSettings()  # Slider that person still drags stands where page shows it.
    if key.signal.isSome: SIGNALLED(key.signal.get)
    if key.action.isNone: return
    let outcome = KEPT_NOW.ran(key.action.get, key.parameters)
    if outcome.problem.isSome: return
    IS_STEPPING = key.isStep
    put(outcome.state, is_act = not IS_STEPPING)
    return


proc endKey() =
  ## Take steps of key as one act, once person lets it go.
  if not IS_STEPPING: return
  IS_STEPPING = false
  keepSettings()  # Slider that person drags meanwhile stands where page shows it.
  put(KEPT_NOW)



#[ Entry ]#

proc openFile(text: string) =
  ## Take file that person chose, unless it holds no list of page, as picture or other text.
  let is_foreign = text.readSettings(ROOT, KEPT_NOW).problems.anyIt(
    it.words == spoken.rootMissing(ROOT))
  sayFile(if is_foreign: Message.LineSettingsForeign.toSaying else: nil)
  if not is_foreign: replaceText(text)


proc prepareSettings*(
  read: proc (): Kept, show: proc (kept: Kept, is_act: bool, extent: Extent)
) =
  ## Add text of settings under what page has, and open page as text of person says.
  (READ, SHOW, OPENING, KEPT_NOW) = (read, show, read(), read())
  DETAILS = make("details", "settings")
  FIELD = make("textarea", "field")
  LIST = makeProblems()
  LINE = make("p")
  let
    help = make("p", Message.LineSettings, "about")
    acts = make("div", "acts")
    (opening, file) = makeOpening(Message.NameSettingsOpen, openFile)
  help.id = cstring("settings-help")
  FIELD.setAttribute("aria-describedby", help.id)
  FIELD.label(Message.HeadSettings)
  FIELD.spellcheck = false
  FIELD.dataset.notation = cstring("")  # Text of file is no word of table.
  LINE.setAttribute("role", "status")
  BUTTON_BEFORE = makeAct(Message.NameSettingsBefore, bringBack)
  BUTTON_BEFORE.hidden = true
  acts.append(
    opening,
    makeAct(Message.NameSettingsReset, proc () = replaceText(TEXT_FIRST)),
    BUTTON_BEFORE,
    file,
  )
  whenGiving(proc () = acts.prepend(makeAct(
    Message.NameSettingsSave, proc () = giveText(TEXT, NAME_FILE, sayFile))))
  DETAILS.append(make("summary", Message.HeadSettings), help, FIELD, LIST, acts, LINE)
  discard all(".side")[0].append(DETAILS)

  # Read text of last visit, or first one, and follow each change of person from now on.
  let kept = $readKept(KEY)
  DOCUMENT.listen("keydown", takeKey)
  DOCUMENT.listen("keyup", proc (event: JsObject) = endKey())
  whenOther(KEY, joinText)
  DETAILS.listen("toggle", proc (event: JsObject) = drawText())
  FIELD.listen("input", proc (event: JsObject) =
    follow($FIELD.value.to(cstring), is_act = false))
  FIELD.listen("change", proc (event: JsObject) =
    follow($FIELD.value.to(cstring), is_act = true))
  take(if kept.len > 0: kept else: TEXT_FIRST)
  showText(is_act = false)
  if PROBLEMS.len > 0: DETAILS.open = true  # So person sees line that page passes over.
