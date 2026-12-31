## Keep each setting of page in one text, which person reads, changes, saves and opens again.
##   Text is source: page opens from it, and writes each change of person back into it.
##     Change rewrites one value where it stands, so comments that person wrote stay.
##     Line that nobody can read loses itself alone, and list under text names it.
##   Keys stand there too, so person gives any key to any setting, or takes it away.
##     So page meets criterion 2.1.4 of WCAG 2.2 for keys of one letter.
##     Key that stays down steps on, but flips once, and all its steps are one act.
##   Text is work of person, so no act of page loses it.
##     File or first text that takes its place leaves it behind one button.
##     File that holds none of it takes no place at all.
##     Two tabs share one text: each value goes as last act says, and comments and keys stay.
##   Module makes its own elements, so project that leaves it out changes no other file but lines
##       that name it.
##   Page gives routine that reads its settings, and one that shows them.
##   Storage can refuse, as in private window or in frame of host; page then forgets at its end.
##   Cost: page keeps one text for that button, and forgets it at its end.
##   Cost: first text stands in storage once person changes one setting, so key that later edition
##       adds reaches that person only by act Start over.

{.experimental: "strictFuncs".}

import std/[algorithm, jsffi, options, sequtils]

import pkg/tailor/[files, texts]
from pkg/tailor/words as spoken import nil

import ./[browser, files_page, settings, shown, wording]


const
  KEY = "teacher.settings"  ## Name text in storage, which every page of site shares.
  NAME_FILE = "teacher.nif.txt"  ## Name file that person saves; host refuses `.nif`.

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  TEXT: string  ## Hold text of person, or first one.
  TEXT_BEFORE: string  ## Hold text that whole other one took place of.
  KEPT_NOW: Kept  ## Hold settings that text gives, and those of browser where text is silent.
  KEYS: seq[Key[Setting]]
  PROBLEMS: seq[Saying]  ## Hold what is wrong with each line and key that page passes over.
  PROBLEMS_SHOWN: seq[string]
  OPENING: Kept  ## Hold settings that page opened with, before it read any text.
  READ: proc (): Kept  ## Hold routine of page that gives settings as they stand.
  SHOW: proc (kept: Kept, is_act: bool, extent: Extent)
    ## Hold routine of page that shows settings, as act of its own or as part of one that goes on.
  IS_SHOWING = false  ## Tell whether page shows settings now, so that none is written meanwhile.
  IS_STEPPING = false  ## Tell whether key that stepped amount is still down.
  FIELD, LIST, LINE, DETAILS, BUTTON_BEFORE: JsObject
  LINE_SAID: Saying  ## Hold what line says of file, for change of language.

proc readKept(key: cstring): cstring {.importjs:
    "((key) => { try { return localStorage.getItem(key) || ''; } catch { return ''; } })(#)".}
  ## Read value that browser keeps; empty where it keeps none, or refuses.

proc keep(key, value: cstring) {.importjs:
    "((key, value) => { try { localStorage.setItem(key, value); } catch {} })(#, #)".}
  ## Keep value in browser, where it allows that.

proc readFile(input: JsObject, take: proc (text: cstring)) {.importjs:
    "((input, take) => { const file = input.files[0]; input.value = ''; " &
        "if (file) file.text().then(take); })(#, #)".}
  ## Read file that person chose, and forget choice, so that same file can come again.



#[ Text ]#

func toSaying(problem: Problem): Saying =
  ## Give what is wrong with line, for language that page shows then.
  (proc (language: Language): string =
    language.problemShown(problem.line, problem.words[language.toSpoken]))


func toSaying(key: Key[Setting], words: spoken.Words): Saying =
  ## Give why key can never act, for language that page shows then.
  (proc (language: Language): string = language.keyShown(key.chord, words[language.toSpoken]))


proc drawText() =
  ## Show text and all that page passes over in it, where person looks at them.
  if not DETAILS.open.to(bool): return
  if FIELD.value.to(cstring) != cstring(TEXT): FIELD.value = cstring(TEXT)
  let problems = PROBLEMS.mapIt(it(language()))
  if problems == PROBLEMS_SHOWN: return  # Person who hears page hears each write.
  PROBLEMS_SHOWN = problems
  LIST.replaceChildren()
  for problem in problems: LIST.append(make("li", text = problem))


proc sayFile() =
  ## Write line of file anew, in language that page shows now.
  LINE.textContent = cstring(if LINE_SAID.isNil: "" else: LINE_SAID(language()))


proc saySettings*() =
  ## Write each sentence of module anew, in language that page shows now.
  if DETAILS.isNil: return
  drawText()
  sayFile()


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
  take(text.toReadable)
  showText(is_act, extent)
  keep(KEY, cstring(TEXT))
  drawText()


proc replaceText(text: string) =
  ## Put whole other text in place of that of person, whose own one button then brings back.
  if text == TEXT: return  # Second press would lose what first one left there.
  TEXT_BEFORE = TEXT
  BUTTON_BEFORE.hidden = false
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


proc joinText(event: JsObject) =
  ## Take text that other tab wrote, with what this page shows as its values.
  ##   So picture of one tab stays when person picks other one in second tab.
  if event.key.to(cstring) != KEY or event.newValue.isNull: return
  take(($event.newValue.to(cstring)).toReadable)
  discard writeNow()
  drawText()


proc put*(kept: Kept, is_act = true) =
  ## Show settings that key or line gave on page, and write them into text.
  SHOW(kept, is_act, Extent.One)
  keepSettings()



#[ Keys ]#

proc takeKey(event: JsObject) =
  ## Change setting that text gives to key, where person types into no field.
  if event.isTyping or event.isComposing.to(bool): return
  let chord = toChord(
    $event.code.to(cstring),
    is_control = event.ctrlKey.to(bool) or event.metaKey.to(bool),
    is_alt = event.altKey.to(bool),
    is_shift = event.shiftKey.to(bool),
  )
  for key in KEYS:
    if key.chord != chord: continue
    event.preventDefault()
    if event.repeat.to(bool) and not key.isStep: return
    keepSettings()  # Slider that person still drags stands where page shows it.
    let outcome = KEPT_NOW.ran(key.action, key.parameters)
    if outcome.problem.isSome: return
    IS_STEPPING = key.isStep
    put(outcome.state, is_act = not IS_STEPPING)
    return


proc endKey() =
  ## Take steps of key as one act, once person lets it go.
  if not IS_STEPPING: return
  IS_STEPPING = false
  put(KEPT_NOW)



#[ Entry ]#

proc saveFile() =
  ## Give text to person as file, and say what came of it.
  cstring(TEXT).toFile("text/plain").give(NAME_FILE, proc (giving: Giving) =
    LINE_SAID =
      case giving
      of Giving.Asked: Message.LineFileAsked.toSaying
      of Giving.Taken: (proc (language: Language): string = language.givenShown(NAME_FILE))
      of Giving.Declined: nil
      of Giving.Crowded: Message.LineFileCrowded.toSaying
      of Giving.Failed: Message.LineSettingsFailed.toSaying
    sayFile())


proc openFile(text: string) =
  ## Take file that person chose, unless it holds no list of page, as picture or other text.
  let
    readable = text.toReadable
    is_foreign = readable.readSettings(ROOT, KEPT_NOW).problems.anyIt(
      it.words == spoken.rootMissing(ROOT))
  LINE_SAID = (if is_foreign: Message.LineSettingsForeign.toSaying else: nil)
  if not is_foreign: replaceText(readable)
  sayFile()


proc makeAct(name: Message, act: proc ()): JsObject =
  ## Make button under text, and wire its act.
  result = make("button", name)
  result["type"] = cstring("button")
  result.listen("click", proc (event: JsObject) = act())


proc prepareSettings*(
  read: proc (): Kept, show: proc (kept: Kept, is_act: bool, extent: Extent)
) =
  ## Add text of settings under what page has, and open page as text of person says.
  (READ, SHOW, OPENING, KEPT_NOW) = (read, show, read(), read())
  DETAILS = make("details", "settings")
  FIELD = make("textarea", "field")
  LIST = make("ul")
  LINE = make("p")
  let
    help = make("p", Message.LineSettings, "about")
    problems = make("div")
    acts = make("div", "acts")
    file = make("input")
  help.id = cstring("settings-help")
  FIELD.setAttribute("aria-describedby", help.id)
  FIELD.label(Message.HeadSettings)
  FIELD.spellcheck = false
  FIELD.dataset.notation = cstring("")  # Text of file is no word of table.
  problems.setAttribute("role", "status")  # Around list, which keeps role of its own.
  problems.append(LIST)
  LINE.setAttribute("role", "status")
  file["type"] = cstring("file")
  file.accept = cstring(".nif,.txt")
  file.hidden = true
  BUTTON_BEFORE = makeAct(Message.NameSettingsBefore, proc () =
    let text = TEXT_BEFORE
    replaceText(text))
  BUTTON_BEFORE.hidden = true
  acts.append(
    makeAct(Message.NameSettingsOpen, proc () = discard file.click()),
    makeAct(Message.NameSettingsReset, proc () = replaceText(TEXT_FIRST)),
    BUTTON_BEFORE,
    file,
  )
  whenGiving(proc () = acts.prepend(makeAct(Message.NameSettingsSave, saveFile)))
  DETAILS.append(make("summary", Message.HeadSettings), help, FIELD, problems, acts, LINE)
  discard all(".side")[0].append(DETAILS)

  # Read text of last visit, or first one, and follow each change of person from now on.
  let kept = $readKept(KEY)
  DOCUMENT.listen("keydown", takeKey)
  DOCUMENT.listen("keyup", proc (event: JsObject) = endKey())
  WINDOW.listen("storage", joinText)
  DETAILS.listen("toggle", proc (event: JsObject) = drawText())
  FIELD.listen("input", proc (event: JsObject) =
    follow($FIELD.value.to(cstring), is_act = false))
  FIELD.listen("change", proc (event: JsObject) =
    follow($FIELD.value.to(cstring), is_act = true))
  file.listen("change", proc (event: JsObject) =
    file.readFile(proc (text: cstring) = openFile($text)))
  take(if kept.len > 0: kept.toReadable else: TEXT_FIRST)
  showText(is_act = false)
  if PROBLEMS.len > 0: DETAILS.open = true  # So person sees line that page passes over.
