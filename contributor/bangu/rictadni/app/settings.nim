## Describe each setting and each act of person in one table, for tag page and for `suggester`.
##   `tailor` derives rest from it: reader and writer of file, and reader of line that person types.
##     So key, line of menu and file name each act alike, and page holds no second list of them.
##   File is text of NIF that person writes and changes by hand, comments among it.
##     Its list `rictadni` holds node for each setting, as `(effort high)`; `README.md` shows it.
##     Page keeps one in storage of browser, and `suggester` reads one from folder of user.
##       Both take same file, so person carries it from one to other.
##   Table names no credential, no endpoint, no workspace and no path, so file can name none.
##     Person can give file away, and take one of other person.
##     File that named endpoint could send credential of person to host of its writer.
##   Line that reader cannot take is problem, and not guess, since run can cost money.
##     Problem quotes node of setting from that line too, since most words of `tailor` name none.
##       It quotes nothing else, since person can put credential in file by mistake.
##   Setting that file lacks stays without value, and `suggester` then takes that of service.
##   Row that holds no value is act: button, or act that takes words. File refuses it, save in key.
##   Words of page stand in `words.nim`; name that person types is no word, and takes none there.
##   Cost: script of page holds rows that `suggester` alone uses, since file holds them all.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, sequtils, strutils]

import tailor/[files, parameters, settings]
from tailor/words as spoken import nil

import ../src/rictadni/suggestions as asked except Settings
import ./words

export files, parameters, settings


type
  Action* {.pure.} = enum  ## Define each setting and act, by name that file and line give it.
    # Settings that `suggester` reads.
    Service = "service"
    Model = "model"
    Effort = "effort"
    Port = "port"
    # Settings of page.
    Times = "times"
    Lines = "lines"
    # Acts that take words after their name.
    Find = "find"
    Open = "open"
    Read = "read"
    Sample = "sample"
    Tag = "tag"
    Untag = "untag"
    Write = "write"
    # Acts that take nothing.
    Ask = "ask"
    Clear = "clear"
    Copy = "copy"
    KeepAll = "keepall"
    Listen = "listen"
    Menu = "menu"
    Report = "report"
    Restore = "restore"
    Change = "settings"
    Sizes = "sizes"

  Flow* {.pure.} = enum  ## Define what text in front does while sidebar stands open.
    Wrap = "wrap"  ## Mark text that wraps beside sidebar.
    Behind = "behind"  ## Mark text that keeps its width, and runs on behind sidebar.

  Chosen* = settings.Settings[Action]  ## Define value of each setting, and which ones person chose.

  Kept* = object  ## Define what file of settings gives `suggester`.
    values*: array[Action, Option[string]]  ## Hold value of each setting that file names.
    problems*: seq[string]  ## Say what is wrong with each line that reader cannot take, in order.

const  #  Fix root of file, bounds of its values, and which rows are what.
  ROOT* = "rictadni"  ## Open list of file.
  PORT_SERVED_DEFAULT* = 8461  ## Hold port of `suggester --serve` where person names none.
  PORT_MAX* = 65_535  ## Bound port from above, as TCP does.
  PROBLEMS_SHOWN_MAX = 20
    ## Bound problems that report names, since broken file can hold two for each of its bytes.
  LETTERS_MODEL_MAX = 200
    ## Bound letters of model; project cap, past length of names that services list.
  LETTERS_WORDS_MAX = 500
    ## Bound letters after name of act, as fields of page do (`pages/tagger.html`).
  ACTIONS_COMMAND* = {Action.Service, Action.Model, Action.Effort, Action.Port}
    ## Hold settings that change nothing on page, since `suggester` alone reads them.
  SIGNALS_STEP* = {Signal.Redo, Signal.Undo}
    ## Hold words of `tailor` that page answers by itself, as steps through changes of tags.
    ##   Table names no act so, since module reads these words in line and in file already.
  SIGNALS_WALK* = {Signal.Leave, Signal.Next, Signal.Previous, Signal.Take}
    ## Hold words of `tailor` by which person with few keys reaches each control (`page.nim`).
    ##   First file gives them no key, since such person has to choose which ones.
  (OFF, ON) = ("off", "on")  ## Name values of switch, as `VALUES_SWITCH` does.
  LUT_MESSAGE_BY_ACTION*: array[Action, Message] = [
    Action.Service: Message.HelpService, Action.Model: Message.HelpModel,
    Action.Effort: Message.HelpEffort, Action.Port: Message.HelpPort,
    Action.Times: Message.HelpTimes, Action.Lines: Message.HelpLines,
    Action.Find: Message.HelpFind,
    Action.Open: Message.HelpOpen, Action.Read: Message.HelpRead,
    Action.Sample: Message.HelpSample, Action.Tag: Message.HelpTag,
    Action.Untag: Message.HelpUntag, Action.Write: Message.HelpWrite,
    Action.Ask: Message.TextSuggest, Action.Clear: Message.MenuClear,
    Action.Copy: Message.MenuCopy, Action.KeepAll: Message.SuggestedKeep,
    Action.Listen: Message.VoiceStart, Action.Menu: Message.BarMenu,
    Action.Report: Message.MenuReport, Action.Restore: Message.MenuRestore,
    Action.Change: Message.MenuSettings, Action.Sizes: Message.ProfileTry,
  ]
    ## Hold message that names act in menu, or that says what line of it does.
    ##   Row of act takes its words from here, so reader of lines and page say one thing.


func toWords(english: string): spoken.Words = [spoken.Language.English: english, ""]
  ## Give words in English alone, since page and terminal show no other language.


func toWords(message: Message): spoken.Words =
  ## Give words of message as table holds them, since build for drive stretches those of page.
  LUT_WORDS_BY_MESSAGE[message][Language.English].toWords


func toValues[E: enum](): seq[Value] =
  ## Give each member of enum as value of setting, by name that file and environment give it.
  for member in E: result.add Value(name: $member, shown: ($member).toWords)


func toSetting(action: Action, kind: Kind, first: string): Described =
  ## Begin row that holds value; name that person types is name that `tailor` shows too.
  Described(shown: ($action).toWords, helps: LUT_MESSAGE_BY_ACTION[action].toWords, kind: kind,
      first: first)


func toWritten(action: Action, said: seq[string] = @[]): Described =
  ## Describe act that takes words after its name.
  Described(shown: ($action).toWords, helps: LUT_MESSAGE_BY_ACTION[action].toWords, said: said,
      has_value: false, kind: Kind.Text, high: LETTERS_WORDS_MAX)


func toPressed(action: Action, said: seq[string] = @[]): Described =
  ## Describe act that takes nothing, by words that page shows for it.
  Described(shown: LUT_MESSAGE_BY_ACTION[action].toWords, said: said, has_value: false)


func constructDescribed(): array[Action, Described] {.compileTime.} =
  ## Construct row of each setting and act.
  result[Action.Service] = Action.Service.toSetting(Kind.Thing, $asked.Service.Claude)
  result[Action.Service].values = toValues[asked.Service]()
  result[Action.Model] = Action.Model.toSetting(Kind.Text, "")
  result[Action.Model].high = LETTERS_MODEL_MAX
  result[Action.Effort] = Action.Effort.toSetting(Kind.Thing, $EFFORT_DEFAULT)
  result[Action.Effort].values = toValues[asked.Effort]()
  result[Action.Port] = Action.Port.toSetting(Kind.Amount, $PORT_SERVED_DEFAULT)
  (result[Action.Port].low, result[Action.Port].high) = (1.0, float(PORT_MAX))
  result[Action.Times] = Action.Times.toSetting(Kind.Thing, OFF)
  result[Action.Times].values = VALUES_SWITCH
  result[Action.Lines] = Action.Lines.toSetting(Kind.Thing, $Flow.Wrap)
  result[Action.Lines].values = toValues[Flow]()
  result[Action.Find] = Action.Find.toWritten(@["search"])
  result[Action.Open] = Action.Open.toWritten
  result[Action.Read] = Action.Read.toWritten
  result[Action.Sample] = Action.Sample.toWritten(@["try", "samples"])
  result[Action.Tag] = Action.Tag.toWritten
  result[Action.Untag] = Action.Untag.toWritten(@["drop"])
  result[Action.Write] = Action.Write.toWritten
  result[Action.Ask] = Action.Ask.toPressed(@["suggest"])
  result[Action.Clear] = Action.Clear.toPressed
  result[Action.Copy] = Action.Copy.toPressed
  result[Action.KeepAll] = Action.KeepAll.toPressed
  result[Action.Listen] = Action.Listen.toPressed
  result[Action.Menu] = Action.Menu.toPressed
  result[Action.Report] = Action.Report.toPressed
  result[Action.Restore] = Action.Restore.toPressed
  result[Action.Change] = Action.Change.toPressed
  result[Action.Sizes] = Action.Sizes.toPressed


const LUT_DESCRIBED_BY_ACTION = constructDescribed()  ## Hold row of each setting and act.

static:
  for action in Action:
    let faults = LUT_DESCRIBED_BY_ACTION[action].faults({spoken.Language.English})
    doAssert faults.len == 0,
      "Row of `" & $action & "` should be whole; got `" & faults.join("; ") & "`."


template described*(action: Action): Described = LUT_DESCRIBED_BY_ACTION[action]
  ## Name row of setting or act; each routine of `tailor` asks for it by this name.


func pressed*(chosen: Chosen, action: Action): Chosen = chosen
  ## Change no setting where person asks for act, since page does it (`page.nim`).


func isOn*(chosen: Chosen, action: Action): bool = chosen.values[action] == ON
  ## Test switch is on.


func isBehind*(chosen: Chosen): bool = chosen.values[Action.Lines] == $Flow.Behind
  ## Test text in front runs on behind sidebar, and does not wrap beside it.


func toSwitch*(is_on: bool): Parameter = initThing(if is_on: ON else: OFF)
  ## Give value of switch.



#[ File ]#

func quoted(line: string): string =
  ## Give each node of line that opens with name of setting, and nothing that stands beside it.
  for setting in Action:
    if not setting.described.has_value: continue
    let opening = "(" & $setting
    var at = line.find(opening)
    while at >= 0:
      let
        after = at + opening.len
        closing = line.find(')', after)
        stop = if closing < 0: line.high else: closing
      if after > line.high or line[after] notin IdentChars:
        result.add (if result.len > 0: " " else: "") & line[at..stop]
      at = line.find(opening, after)


func readKept*(text, path: string): Kept =
  ## Read file of settings out of its text; path stands before line of each problem.
  let
    read = text.readSettings(ROOT, initSettings[Action]())
    lines = text.split('\n')
    problems = read.problems.sortedByIt(it.line)
  for problem in problems[0 ..< min(problems.len, PROBLEMS_SHOWN_MAX)]:
    let quote = lines[problem.line-1].quoted
    result.problems.add path & ":" & $problem.line & ": " &
        problem.words[spoken.Language.English].toPrintable(RUNES_SHOWN) &
        (if quote.len > 0: " Line holds `" & quote.toPrintable(RUNES_SHOWN) & "`." else: "")
  if problems.len > PROBLEMS_SHOWN_MAX:
    result.problems.add path & ": " & $(problems.len - PROBLEMS_SHOWN_MAX) & " more problems."
  if result.problems.len > 0: return
  for action in read.settings.chosen:
    if read.settings.values[action].len > 0:
      result.values[action] = some(read.settings.values[action])


const
  KEYS_FIRST = [
    initKey("Slash", Action.Menu, []),
    initKey("Ctrl+K", Action.Menu, []),
    initKey("Ctrl+Enter", Action.Ask, []),
    initKey("Alt+L", Action.Listen, []),
    initKey[Action]("Ctrl+Z", Signal.Undo),
    initKey[Action]("Ctrl+Shift+Z", Signal.Redo),
    initKey[Action]("Ctrl+Y", Signal.Redo),
    initKey("Alt+P", Action.Times, [initThing(FLIP)]),
    initKey("Alt+W", Action.Lines, [initThing(FLIP)]),
  ]
    ## Hold keys of new person, those of editor of `rictaigau` where both do one thing.
  TEXT_FIRST* = initSettings[Action]().toFile(ROOT, [Action.Times, Action.Lines], KEYS_FIRST)
    ## Hold file of new person: each setting of page, then each key.
    ##   It holds none of `suggester`, so first values of that one count until person chooses.
