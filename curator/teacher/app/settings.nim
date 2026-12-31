## Describe each setting of page in one table, from which its file, its keys and its lines follow.
##   Setting is what page shows until person changes it: picture, each fault, motion, language.
##     Table says what setting takes, and `tailor` derives rest: reader and writer of file.
##     Line that person types or speaks takes its words from there too (`lines_page.nim`).
##     Words of table are those of page (`shown.nim`), so each name that page shows is input too.
##   Settings stand in three forms, each for its job (Article II.3).
##     | Form                | Job                                                    |
##     |---------------------|--------------------------------------------------------|
##     | text in NIF         | person reads it, changes it, keeps it and gives it on  |
##     | `Settings[Setting]` | each value as word of that text, for reader and writer |
##     | `Picks`             | frame reads it, so it holds no text (`picks.nim`)      |
##   Browser gives first value of `SETTINGS_BROWSER`, so file leaves them out until person chooses.
##   Tailor is package (Article II.8), in clone that holds tallier too (`nim.cfg`).
##     It takes standard library alone, so page and terminal program both read file by it.
##   Page imports its modules one by one, since umbrella of tailor exports `Message` and `Language`,
##       and page has own ones.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import pkg/tailor/[amounts, files, lines, parameters, settings]
from pkg/tailor/words as spoken import nil

import ../src/works
import ./[picks, shown]

export settings

type
  Setting* {.pure.} = enum  ## Define each setting, by name that file and line give it.
    Picture = "picture"
    Turn = "turn"
    Motion = "motion"
    Scale = "log"
    Census = "brightness"
    Speech = "language"  # Choice among languages.
    # Faults, each by name that option of terminal gives it too, and in order of `faults.nim`.
    Copied = "copied"
    Built = "built"
    Grown = "grown"
    Filled = "filled"
    Called = "called"
    Overrun = "overrun"
    Repeated = "repeated"
    Unchanged = "unchanged"
    Searched = "searched"
    Unread = "unread"
    Clocked = "clocked"
    Bursting = "bursting"
    Hoarded = "hoarded"
    LaidOut = "laidout"
    Rebuilt = "rebuilt"
    Blurred = "blurred"
    ReadBack = "readback"

  Kept* = Settings[Setting]  ## Define value of each setting, and which ones person chose.

  Extent* {.pure.} = enum  ## Define how much of settings is new, for turn of each picture.
    One  ## Tell that one setting is new, as by key or by line.
    Whole  ## Tell that person changed text, which gives turn of picture that it names.
    Fresh  ## Tell that other text stands in place of it, so nothing of page before stays.

const  #  Name list of file, settings that browser gives first, and values that several share.
  ROOT* = "teacher"  ## Open list of file.
  SETTINGS_BROWSER* = {
    Setting.Motion,
    Setting.Speech,  # Choice among languages.
  }
    ## Hold settings whose first value browser gives, by what person asked it for.
  (OFF, ON) = ("off", "on")  ## Name values of switch, as `VALUES_SWITCH` does.


func toSwitch*(is_on: bool): string = (if is_on: ON else: OFF)
  ## Give value of switch.

func isOn*(kept: Kept, setting: Setting): bool = kept.values[setting] == ON
  ## Tell whether switch is on.

func toSetting*(fault: Fault): Setting = Setting(ord(Setting.Copied) + ord(fault))
  ## Give switch of fault.


static:
  doAssert Setting.high == Fault.high.toSetting, "Each fault should have setting, and stand last."
  for fault in Fault:
    doAssert $fault.toSetting == toLowerAscii($fault),
      "Setting should take name of its fault; got `" & $fault.toSetting & "` for `" & $fault & "`."



#[ Table ]#

func toSpoken*(language: Language): spoken.Language = parseEnum[spoken.Language]($language)
  ## Give language as tailor names it; both take tag that browser knows.


func toWords(message: Message): spoken.Words =
  ## Give words of message in each language, so that line can use each of them.
  ##   Language that page lacks gives empty cell, which tailor passes over.
  for language in Language:
    result[language.toSpoken] = message.words(language, is_false = false)


func toSwitched(
  name, help: Message; said: seq[string] = @[]; on: seq[string] = @[]; off: seq[string] = @[]
): Described =
  ## Describe setting that is on or off, with further words for both.
  result = Described(
    shown: name.toWords, helps: help.toWords, said: said,
    kind: Kind.Thing, values: VALUES_SWITCH, first: OFF,
  )
  result.values[0].said.add off
  result.values[1].said.add on


func constructDescribed(): array[Setting, Described] {.compileTime.} =
  ## Construct row of each setting; words of page come from its table, and others stand here.
  result[Setting.Picture] = Described(
    shown: Message.HeadPicture.toWords, helps: Message.HeadPicture.toWords,
    kind: Kind.Thing, first: toLowerAscii($WorkDrawn.low),
  )
  for work in WorkDrawn.low..WorkDrawn.high:
    let shown = LUT_NAME_BY_WORK[work].toWords
    result[Setting.Picture].values.add Value(name: toLowerAscii($work), shown: shown)
  result[Setting.Turn] = Described(
    shown: Message.NameTurn.toWords, helps: Message.NameTurn.toWords,
    said: @["color", "colors", "colour"],
    kind: Kind.Amount, low: 0, high: 1, step: 0.005, first: "0",
  )
  result[Setting.Motion] = toSwitched(
    Message.NameMotion, Message.NameMotion,
    on = @["muvgau", "play", "run"], off = @["pause", "paused", "sisti", "still"],
  )
  result[Setting.Motion].first = ON
  result[Setting.Scale] = toSwitched(
    Message.NameScale, Message.NameScale, said = @["logarithmic"])
  result[Setting.Census] = toSwitched(
    Message.HeadCensus, Message.LineCensus, said = @["chart"],
    on = @["open"], off = @["close"],
  )
  result[Setting.Speech] = Described(  # Choice among languages.
    shown: Message.HeadLanguages.toWords, helps: Message.HeadLanguages.toWords,
    kind: Kind.Thing, first: $LANGUAGE_FIRST,
    values: Language.toSeq.mapIt(Value(
      name: $it, shown: [it.nameShown, it.nameShown], said: @[it.nameShown.toWords[^1]],
    )),  # Last word names language, after article that name can open with.
  )
  for fault in Fault:
    result[fault.toSetting] = toSwitched(
      LUT_NAME_BY_FAULT[fault], LUT_LINE_BY_FAULT[fault],
      on = @["plant", "punji"], off = @["clear", "vimcu"],
    )


const
  LUT_DESCRIBED_BY_SETTING = constructDescribed()  ## Hold row of each setting.
  KEYS_FIRST = [
    ("1", Setting.Picture, initThing("attractor")),
    ("2", Setting.Picture, initThing("julia")),
    ("3", Setting.Picture, initThing("lace")),
    ("P", Setting.Motion, initThing(FLIP)),
    ("L", Setting.Scale, initThing(FLIP)),
    ("B", Setting.Census, initThing(FLIP)),
    ("J", Setting.Speech, initThing(FLIP)),  # Choice among languages.
    ("Comma", Setting.Turn, initAmount(-0.05, is_step = true)),
    ("Period", Setting.Turn, initAmount(0.05, is_step = true)),
  ]
    ## Hold keys of new person, each by its place on board, whatever letter it types there.
  KEYS_HELD = ["Ctrl+", "Alt+", "Shift+"]  ## Hold keys that person holds with one, in their order.
  NAMES_KEYS = [
    "Backquote", "Backslash", "Backspace", "BracketLeft", "BracketRight", "Comma", "ContextMenu",
    "Delete", "Down", "End", "Enter", "Equal", "Escape", "Home", "Insert", "IntlBackslash",
    "IntlRo", "IntlYen", "Left", "Minus", "NumpadAdd", "NumpadComma", "NumpadDecimal",
    "NumpadDivide", "NumpadEnter", "NumpadEqual", "NumpadMultiply", "NumpadSubtract", "PageDown",
    "PageUp", "Pause", "Period", "Quote", "Right", "Semicolon", "Slash", "Space", "Tab", "Up",
  ]
    ## Hold places of board that are no letter, digit or key `F1` to `F12`, as browser names them.
    ##   Names are those of W3C, UI Events KeyboardEvent code Values, §3; `toChord` cuts `Arrow`.
    ##   Cost: rarer key, as one that plays music, can be bound and still counts as unknown.

static:
  var shown: set[spoken.Language]
  for language in Language: shown.incl language.toSpoken
  for setting, about in LUT_DESCRIBED_BY_SETTING:
    let faults = about.faults(shown)
    doAssert faults.len == 0,
      "Row of `" & $setting & "` should be whole; got `" & faults.join("; ") & "`."


func described*(setting: Setting): Described = LUT_DESCRIBED_BY_SETTING[setting]
  ## Read row of setting; each routine of tailor asks for it by this name.



#[ Picks ]#

func put*(kept: var Kept, picks: Picks) =
  ## Write picks as their settings; turn is that of picked picture alone.
  kept.values[Setting.Picture] = toLowerAscii($picks.work)
  kept.values[Setting.Turn] = picks.turns[picks.work].toText
  for fault in Fault: kept.values[fault.toSetting] = toSwitch(fault in picks.faults)


func toPicks*(kept: Kept, before: Picks, extent: Extent): Picks =
  ## Read settings as picks; each picture whose turn they do not give keeps its own from before.
  ##   New picture alone brings its own turn too, as at its control.
  if extent != Extent.Fresh: result = before
  for work in WorkDrawn.low..WorkDrawn.high:
    if toLowerAscii($work) == kept.values[Setting.Picture]: result.work = work
  if extent != Extent.One or result.work == before.work:
    result.turns[result.work] = kept.values[Setting.Turn].toAmount.get
  result.faults = {}
  for fault in Fault:
    if kept.isOn(fault.toSetting): result.faults.incl fault



#[ Keys ]#

func toChord*(code: string; is_control, is_alt, is_shift: bool): string =
  ## Write key as file names it: its place on board, after keys that person holds with it.
  ##   Original: `toChord` of `contributor/common/tailor/programs/editors_page.nim` (Article II.9),
  ##       which no package gives; both name each key alike, so one person writes both files.
  var name = code
  for prefix in ["Key", "Digit", "Arrow"]: name.removePrefix(prefix)
  for at, is_held in [is_control, is_alt, is_shift]:
    if is_held: result.add KEYS_HELD[at]
  result.add name


func isOnBoard(chord: string): bool =
  ## Tell whether board has key of that name, with those held in their order.
  var name = chord
  for held in KEYS_HELD: name.removePrefix(held)
  if name.len == 1: return name[0] in {'A'..'Z', '0'..'9'}
  if name.len in 2..3 and name[0] == 'F' and name[1..^1].allCharsInSet(Digits):
    return parseInt(name[1..^1]) in 1..12
  if name.startsWith("Numpad") and name[^1] in Digits: return name.len == len("Numpad0")
  name in NAMES_KEYS


const KEPT_FIRST* = initSettings[Setting]()
  ## Hold settings of new person, worked out by build, since each one reads its row of table.

func isStep*(key: Key[Setting]): bool =
  ## Tell whether key steps amount, so that person who holds it steps on.
  key.parameters.anyIt(it.kind == Kind.Amount and it.is_step)


func idle*(key: Key[Setting]): Option[spoken.Words] =
  ## Say why key can never act: board lacks its name, or its setting takes no such value.
  ##   Reader of tailor takes both, since it knows no board and reads each value later.
  if not key.chord.isOnBoard: return some(Message.LineKeyUnknown.toWords)
  if not key.isStep: return KEPT_FIRST.ran(key.action, key.parameters).problem



#[ Text ]#

func toReadable*(text: string): string = text.multiReplace(("\f", " "), ("\v", " "))
  ## Replace two marks at which reader of tailor never ends.
  ##   TODO: Drop this once lock holds `texts.nim` that passes over them; test of both stays.


const TEXT_FIRST* = KEPT_FIRST.toFile(
  ROOT,
  Setting.toSeq.filterIt(it notin SETTINGS_BROWSER and it < Fault.low.toSetting),
  KEYS_FIRST.mapIt(Key[Setting](chord: it[0], action: it[1], parameters: @[it[2]])),
)
  ## Hold file of new person: each setting of page itself, and each key; build works it out.
  ##   Fault that nobody planted stands not there, so no long list comes before keys.
