## Take settings and keys of window from file that page saves, in place of text that page keeps.
##   Person names file as window opens, or chooses one in dialog of system by Ctrl+O.
##     Window without file takes keys of new person, as page does.
##   Window reads file and never writes it, since page is where person changes text.
##     Line that nobody can read stops program that is starting, as `terminal.nim` does.
##     File chosen later changes nothing then, and title names its first such line until next key.
##       Title says so too where nobody can read file at all, or where system opens no dialog.
##       Finding of each line goes to error stream at both times.
##   Key does here what it does on page (`settings_page.nim`), by same table and same rules:
##       key that stays down steps on, but flips once, and all its steps are one act.
##     Setting that stands in panel of page alone changes nothing that window shows.
##   Window gives routine that reads its settings, and one that shows them, as page does there.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils]

import glazier/[dialogs, windows]
import glazier/sdl3 except Event
import pkg/tailor/[files, texts]

import ./[
  options as asked,
  refusals,
  settings,
  settings_terminal,
  shown,
  shown_tailor,
]

export files.Signal

const ENDINGS = "txt"  ## Name ending of file that page saves, which dialog offers.

var  #  Hold keys of file, and routines of window; event comes alone, so they are global.
  KEYS: seq[Key[Setting]]
  READ: proc (): Kept  ## Hold routine of window that gives settings as they stand.
  SHOW: proc (kept: Kept, is_act: bool, extent: settings.Extent)
    ## Hold routine of window that shows settings, as whole act or as part of one that goes on.
  SIGNALLED: proc (signal: Signal)  ## Hold routine that does what key asks beside settings.
  IS_STEPPING = false  ## Tell whether key that stepped amount is still down.
  LINE_WRONG: Option[Problem]
    ## Hold what is wrong with file that person chose last, until next key.
    ##   Line is 0 where no line of it is wrong, as where no dialog opened.



#[ File ]#

proc takeText(text: string, is_act: bool) =
  ## Show settings of text, and take its keys; name each key that can never act.
  let read = text.readSettings(ROOT, KEPT_FIRST)
  KEYS = read.keys
  for key in KEYS:
    let idle = key.idle
    if idle.isNone: continue
    stderr.writeLine LANGUAGE_FIRST.keyShown(key.chord, idle.get[LANGUAGE_FIRST.toSpoken])
  SHOW(read.settings, is_act, settings.Extent.Fresh)


proc openFile(path: string, is_act: bool): bool =
  ## Take file that person named, and tell whether each line of it could be read.
  let unread = path.readFileSettings.unread
  if unread.len == 0:
    takeText(readFile(path), is_act)
    return true
  refusals.write(stderr, unread.mapIt(it.toNotice(path)), none(Layout))
  stderr.writeLine lineUnread(path, unread)
  LINE_WRONG =
    if unread[0].line == 0: some(Problem(words: Message.LineFileUnread.toWords))
    else: some(readFile(path).readSettings(ROOT, KEPT_FIRST).problems.sortedByIt(it.line)[0])


proc problemSettings*(language: Language): Option[string] =
  ## Say what is wrong with file that person chose last, in words of page; none where nothing is.
  if LINE_WRONG.isNone: return
  let (line, words) = (LINE_WRONG.get.line, LINE_WRONG.get.words[language.toSpoken])
  some(if line == 0: words else: language.problemShown(line, words))


proc prepareSettings*(
  path: string,
  read: proc (): Kept,
  show: proc (kept: Kept, is_act: bool, extent: settings.Extent),
): bool =
  ## Open window as file says, or as new person finds it where path is empty.
  ##   Tell whether file could be read. What window opens on is no step that undo takes back.
  (READ, SHOW) = (read, show)
  if path.len > 0: return openFile(path, is_act = false)
  takeText(TEXT_FIRST, is_act = false)
  true


proc askSettings(window: Window, language: Language) =
  ## Ask person for file, in dialog of their system and in words of page.
  ##   Dialog that stands already takes key too, and no second one opens.
  discard window.ask(Asked.Open, Message.HeadSettings.words(language), ENDINGS)


proc answerSettings*(): bool =
  ## Take file that person chose in dialog, and tell whether dialog ended; call it in each frame.
  let answer = dialogs.answer()
  if answer.isNone: return
  result = true
  case answer.get.ending
  of Ending.Chosen: discard openFile(answer.get.path, is_act = true)
  of Ending.Dismissed: discard
  of Ending.Absent: LINE_WRONG = some(Problem(words: Message.LineDialogAbsent.toWords))



#[ Keys ]#

proc hearSignals*(handler: proc (signal: Signal)) =
  ## Give each signal that key of file makes to handler.
  SIGNALLED = handler


func chord(event: KeyboardEvent): string =
  ## Write key as file names it.
  let letter = (if event.keycode in uint32('a')..uint32('z'): $chr(event.keycode) else: "")
  toChord(
    event.scancode.toScancode.toCode,
    letter,
    is_control = (event.modifiers and (MODIFIER_COMMAND or MODIFIER_CONTROL)) != 0,
    is_alt = (event.modifiers and MODIFIER_ALT) != 0,
    is_shift = (event.modifiers and MODIFIER_SHIFT) != 0,
  )


proc takeKeySettings*(window: Window, event: KeyboardEvent, language: Language): bool =
  ## Do what file gives to key, and tell whether it gives anything; Ctrl+O asks for file.
  let chord = event.chord
  LINE_WRONG = none(Problem)
  for key in KEYS:
    if key.chord != chord: continue
    if event.is_repeated and not key.isStep: return true
    if key.signal.isSome: SIGNALLED(key.signal.get)
    if key.action.isNone: return true
    let outcome = READ().ran(key.action.get, key.parameters)
    if outcome.problem.isSome: return true
    IS_STEPPING = key.isStep
    SHOW(outcome.state, is_act = not IS_STEPPING, settings.Extent.One)
    return true
  if chord != "Ctrl+O": return false
  askSettings(window, language)
  true


proc endKeySettings*() =
  ## Take steps of key as one act, once person lets it go.
  if not IS_STEPPING: return
  IS_STEPPING = false
  SHOW(READ(), is_act = true, settings.Extent.One)
