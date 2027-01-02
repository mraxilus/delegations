## le liste be ro se cuxna be le prenu .e ro se zukte be le papri to `#1935` toi
##   .i pa linji be le liste cu skicu pa se cuxna .a pa se zukte
##   .i le liste cu krasi le vreji .e le batke be le skami .e le liste be lo se zukte
##   .i `tailor` cu tcidu le vreji gi'e ciska ri fi le liste to `Article II.1` toi
##   .i ro valsi be le liste cu klama `CAPTIONS`
##   .i se ki'u bo no cmene cu se rapli
##
##   |--------------------------|----------------------------------------------------------|
##   | lo tarmi                 | lo se pilno                                              |
##   |--------------------------|----------------------------------------------------------|
##   | le selci'a be fi `NIF`   | le prenu cu tcidu gi'e galfi gi'e fukpi ri               |
##   | `Choices`                | le valsi be ro se cuxna ne'i le selci'a                  |
##   | `IS_MEANING` .e lo drata | le papri cu tcidu ri ca lo nu pixra to `text_layers` toi |
##   |--------------------------|----------------------------------------------------------|
##
## ni'o le vreji cu vasru ro batke be le skami ji'a
##   .i mu'u `(key "Alt+R" (bars flip))` cu jarco ja mipri ro linji
##   .i se ki'u bo le prenu cu ka'e basti ro batke
##   .i pa batke poi na ka'e zukte da cu se cmene fi le prenu to `idle` toi
##
## ni'o `tailor` cu bakfu gi'e zvati le sorcu poi vasru `ricysoho` to `Article II.8` toi
##   .i ri pilno le stodi pe `Nim` po'o
##   .i le se jdima cu du lo nu le samtci pe le papri cu barda zmadu

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import tailor/[files, parameters, texts]
import tailor/settings as tailored
from tailor/words as spoken import nil

import ./[editor, fonts]

export tailored.FLIP


type  # lo tarmi be lo se cuxna
  Choices* = tailored.Settings[Action]  ## le valsi be ro se cuxna .e lo du'u le prenu cu cuxna ri

  Bound* = files.Key[Action]  ## pa batke be le skami .e le se zukte be ri ne'i le vreji

  Fault* = tuple[line: int, words: array[Language, string]]
    ## pa linji be le vreji poi le papri na ka'e pilno ke'a ku'o .e le krinu be ri

  Taken* = tuple[choices: Choices, keys: seq[Bound], faults: seq[Fault]]
    ## ro da poi le papri cu cpacu ke'a pa vreji

  Row = object  ## pa linji be le liste be lo se cuxna
    caption: Caption  ## le tordu cmene ne'i le batke
    help: Caption  ## le clani cmene ne'i le liste be lo se zukte
    values: seq[tuple[name: string, caption: Caption]]  ## ro valsi poi ka'e se cuxna
    first: string  ## le se cuxna be lo cnino prenu


const  # lo stodi be le vreji
  ROOT* = "rictaigau"  ## le cmene be le liste ne'i le vreji
  LATIN* = "latin"  ## le valsi be lo latmo lerfu ne'i le vreji
  (OFF*, ON*) = ("off", "on")  ## le re valsi be pa batke poi mipri ja jarco to `VALUES_SWITCH` toi
  ACTIONS_HELD* = {Action.Names .. Action.Scale}  ## ro se cuxna poi le vreji cu ralte ke'a
  ACTIONS_SWITCH* = {Action.Bars .. Action.Structure, Action.Fresh .. Action.Scale}
    ## ro se cuxna poi le prenu cu mipri ja jarco ke'a
  ACTIONS_MENU* = {Action.Names .. Action.Speech}
    ## ro se cuxna poi ponse lo batke ne'i le liste be lo se zukte to `menu` pe `tools/page.nim` toi
  ACTIONS_RESTED* = {Action.Fresh, Action.Times, Action.New .. Action.CopyNif}
    ## ro linji poi le liste cu jarco ke'a pu lo nu le prenu cu sisku
    ##   .i ro drata cu ponse pa batke bu'u le papri
  ACTIONS_UNLISTED* = {Action.Menu, Action.Close}
    ## ro se zukte poi na zvati le liste
    ##   .i le liste cu ganlo ca ro nu cuxna pa linji be ri
  ACTIONS_MOVING* = {Action.Next, Action.Wider .. Action.Later}
    ## ro se zukte poi muvdu le se cuxna
  ACTIONS_FILE* = {Action.Settings .. Action.OwnSettings}
    ## ro se zukte poi se cuxna le vreji
    ##   .i ro ri cu kalri le stuzi be le vreji to `settingsActed` pe `text_layers.nim` toi
  NAMES_LANGUAGE*: array[Language, string] = ["English", "la .lojban."]
    ## le cmene be ro bangu ta'i ri



#[ ni'o ni'o ni'o le liste ]#

func constructRows(): array[Action, Row] {.compileTime.} =
  ## zbasu ro linji be le liste
  func flat(caption, help: Caption, first = ""): Row =
    ## pa linji poi vasru no liste be lo se cuxna
    Row(caption: caption, help: help, first: first)
  result = [
    Action.Names: Row(caption: Caption.LabelsBar, help: Caption.ShowMeaning, first: "meaning",
        values: @[("meaning", Caption.Meaning), ("role", Caption.Role)]),
    Action.Bars: flat(Caption.Bars, Caption.ShowBars, ON),
    Action.Quotes: flat(Caption.Quotes, Caption.ShowQuotes, ON),
    Action.Glosses: flat(Caption.Glosses, Caption.ShowGlosses, OFF),
    Action.Classes: flat(Caption.Classes, Caption.ShowClasses, OFF),
    Action.Colours: flat(Caption.Colours, Caption.ShowColours, ON),
    Action.Spelling: flat(Caption.Spelling, Caption.ShowSpelling, OFF),
    Action.Structure: flat(Caption.Structure, Caption.ShowSentence, OFF),
    Action.Lines: Row(caption: Caption.Lines, help: Caption.Lines, first: "wrap",
        values: @[("wrap", Caption.Wraps), ("behind", Caption.Behind)]),
    Action.Letters: Row(caption: Caption.Letters, help: Caption.ShowLetters, first: LATIN,
        values: @[(LATIN, Caption.Latin), ("zbalermorna", Caption.Zbalermorna)]),
    Action.Font: Row(caption: Caption.Font, help: Caption.ShowFont, first: $FONT_FIRST,
        values: Font.mapIt(($it, parseEnum[Caption](($it).capitalizeAscii)))),
    Action.Speech: flat(Caption.Labels, Caption.Labels, $Language.low),
    Action.View: Row(caption: Caption.View, help: Caption.View, first: "boxes",
        values: @[("boxes", Caption.Boxes), ("tree", Caption.Tree), ("nif", Caption.Nif)]),
    Action.Fresh: flat(Caption.OnlyNew, Caption.OnlyNew, OFF),
    Action.Times: flat(Caption.ShowFrames, Caption.ShowFrames, OFF),
    Action.Scale: flat(Caption.FramesLogarithm, Caption.FramesLogarithm, OFF),
    Action.New: flat(Caption.NewText, Caption.NewText),
    Action.Explain: flat(Caption.Explain, Caption.Explain),
    Action.Next: flat(Caption.NextProblem, Caption.GoNext),
    Action.CopyGloss: flat(Caption.CopyGloss, Caption.CopyGloss),
    Action.CopyNif: flat(Caption.CopyNif, Caption.CopyNif),
    Action.Keep: flat(Caption.Keeps, Caption.Keeps),
    Action.Wider: flat(Caption.Wider, Caption.HintParts),
    Action.Narrower: flat(Caption.Narrower, Caption.Narrower),
    Action.Earlier: flat(Caption.Earlier, Caption.Earlier),
    Action.Later: flat(Caption.Later, Caption.Later),
    Action.Settings: flat(Caption.SettingsText, Caption.SettingsText),
    Action.CopySettings: flat(Caption.SettingsCopy, Caption.CopySettings),
    Action.SaveSettings: flat(Caption.SettingsSave, Caption.SaveSettings),
    Action.OpenSettings: flat(Caption.SettingsOpen, Caption.OpenSettings),
    Action.FirstSettings: flat(Caption.SettingsFirst, Caption.SettingsFirst),
    Action.OwnSettings: flat(Caption.SettingsBefore, Caption.SettingsBefore),
    Action.Menu: flat(Caption.Opens, Caption.Opens),
    Action.Close: flat(Caption.Close, Caption.Close),
  ]
  for action in ACTIONS_SWITCH: result[action].values = @[(OFF, Caption.Off), (ON, Caption.On)]


func toSpoken(words: array[Language, string]): spoken.Words =
  ## ro bangu be pa cmene ta'i `tailor`
  for language in Language: result[parseEnum[spoken.Language]($language)] = words[language]


func constructDescribed(): array[Action, Described] {.compileTime.} =
  ## zbasu le liste ta'i `tailor`
  for action, row in constructRows():
    result[action] = Described(shown: CAPTIONS[row.caption].toSpoken, kind: Kind.Thing,
        first: row.first, has_value: action in ACTIONS_HELD)
    if row.help != row.caption: result[action].helps = CAPTIONS[row.help].toSpoken
    for (name, caption) in row.values:
      result[action].values.add Value(name: name, shown: CAPTIONS[caption].toSpoken)
    if action in ACTIONS_SWITCH: result[action].values = VALUES_SWITCH
  for language in Language:
    let name = NAMES_LANGUAGE[language]
    result[Action.Speech].values.add Value(name: $language, shown: [name, name])


const
  LUT_ROW_BY_ACTION = constructRows()  ## le liste be ro se cuxna .e ro se zukte
  LUT_DESCRIBED_BY_ACTION = constructDescribed()  ## le mintu liste ta'i `tailor`

static:
  for action in Action:
    let found = LUT_DESCRIBED_BY_ACTION[action].faults
    doAssert found.len == 0,
        "Row of `" & $action & "` should be whole; got `" & found.join("; ") & "`."


template described*(action: Action): Described = LUT_DESCRIBED_BY_ACTION[action]
  ## le linji be `action` ne'i le liste
  ##   .i `tailor` cu cpedu ri ta'i le vi cmene
  ##   .i ki'u bo ti `template` no linji cu se fukpi ca lo nu le papri cu tcidu ri


func pressed*(choices: Choices, action: Action): Choices = choices
  ## le se cuxna ba lo nu pa batke cu se zukte
  ##   .i no batke be le liste cu galfi pa se cuxna
  ##   .i le papri cu zukte ro batke to `acted` pe `text_layers.nim` toi


func caption*(action: Action): Caption = LUT_ROW_BY_ACTION[action].caption
  ## le tordu cmene be `action`
func help*(action: Action): Caption = LUT_ROW_BY_ACTION[action].help
  ## le clani cmene be `action`


func group*(action: Action): Caption =
  ## le girzu be `action` ne'i le liste be lo se zukte
  if action in ACTIONS_HELD: Caption.Show else: Caption.Text
func values*(action: Action): seq[tuple[name: string, caption: Caption]] =
  ## ro valsi poi ka'e se cuxna fi `action` ku'o .e le cmene be ri
  ##   .i le bangu cu kunti ki'u lo nu le cmene be ri cu ba'e na se fanva to `NAMES_LANGUAGE` toi
  LUT_ROW_BY_ACTION[action].values


func names*(action: Action): seq[string] = action.described.values.mapIt(it.name)
  ## ro valsi poi ka'e se cuxna fi `action`


func shownValue*(action: Action, value: string, language: Language): string =
  ## le cmene be pa se cuxna
  for known in action.described.values:
    if known.name == value: return known.shown[parseEnum[spoken.Language]($language)]


func toLine*(action: Action, value: string, language: Language): string =
  ## le clani cmene be `action` .e le cmene be `value` mu'u `Language: la .lojban.`
  ##   .i pa kunti valsi .e `FLIP` cu cusku le clani cmene po'o
  result = CAPTIONS[action.help][language]
  if value notin ["", FLIP]: result.add ": " & action.shownValue(value, language)


func wordings*(action: Action, value: string, language: Language): seq[string] =
  ## ro drata selci'a poi le prenu cu ka'e ciska ke'a gi'e cmene le mintu
  ##   .i le pamoi cu vasru le tordu cmene mu'u `Glosses on`
  ##   .i le remoi cu du le valsi ne'i le vreji mu'u `glosses on` gi'e mintu ne'i ro bangu
  let is_plain = value in ["", FLIP]
  for (name, shown) in [(CAPTIONS[action.caption][language], action.shownValue(value, language)),
      ($action, value)]:
    result.add(if is_plain: name else: name & " " & shown)


func constructLines(): array[Action, int] {.compileTime.} =
  ## zbasu le stuzi be le linji be ro se zukte ne'i pa liste poi vasru ro valsi be ri ji'a
  var at = 0
  for action in Action:
    result[action] = at
    at += 1 + action.names.len


const LUT_LINE_BY_ACTION* = constructLines()
  ## le stuzi be ro se zukte ne'i `LINES_KEPT` pe `text_layers.nim`
  ##   .i le valsi poi `k` namcu ke'a cu zvati le stuzi po'u `k + 1` ba ri



#[ ni'o ni'o ni'o lo batke be le skami ]#

const
  HELD = ["Ctrl+", "Alt+", "Shift+"]  ## ro batke poi le prenu cu jgari ke'a ta'i le porsi be ri
  KEYS_FIRST* = [
    initKey("Alt+R", Action.Bars, [initThing(FLIP)]),
    initKey("Alt+Q", Action.Quotes, [initThing(FLIP)]),
    initKey("Alt+G", Action.Glosses, [initThing(FLIP)]),
    initKey("Alt+C", Action.Classes, [initThing(FLIP)]),
    initKey("Alt+K", Action.Colours, [initThing(FLIP)]),
    initKey("Alt+A", Action.Spelling, [initThing(FLIP)]),
    initKey("Alt+U", Action.Structure, [initThing(FLIP)]),
    initKey("Alt+M", Action.Names, [initThing(FLIP)]),
    initKey("Alt+W", Action.Lines, [initThing(FLIP)]),
    initKey("Alt+Z", Action.Letters, [initThing(FLIP)]),
    initKey("Alt+L", Action.Speech, [initThing(FLIP)]),
    initKey("Alt+P", Action.Times, [initThing(FLIP)]),
    initKey("Alt+Up", Action.Wider, []),
    initKey("Alt+Down", Action.Narrower, []),
    initKey("Alt+Left", Action.Earlier, []),
    initKey("Alt+Right", Action.Later, []),
    initKey("Alt+N", Action.Next, []),
    initKey("Slash", Action.Menu, []),
    initKey("Ctrl+K", Action.Menu, []),
    initKey("Escape", Action.Close, []),
    initKey("Ctrl+S", Action.Keep, []),
  ]
    ## ro batke be lo cnino prenu
    ##   .i `Alt` cu zvati ro samtci pe lo skami
    ##   .i ki'u bo no batke cu pilno `⌘` .a `⌥`
    ##   .i lo samtci poi jarco lo papri cu pilno `Alt+B` .e `Alt+D` .e `Alt+F`
    ##   .i se ki'u bo le batke pe lo linji cu du `Alt+R`
    ##   .i `Ctrl+S` cu kalri pa tanxe pe le samtci va'o lo nu le papri na jitro ri
    ##   .i `Ctrl+N` .e `Ctrl+T` .e `Ctrl+W` cu batke le samtci po'o
    ##   .i se ki'u bo pa cnino selci'a cu ponse no batke pe vo'a gi'e zvati le liste
  NAMES_KEYS = ["Backquote", "Backslash", "Backspace", "BracketLeft", "BracketRight", "Comma",
    "ContextMenu", "Delete", "Down", "End", "Enter", "Equal", "Escape", "Home", "Insert",
    "IntlBackslash", "IntlRo", "IntlYen", "Left", "Minus", "NumpadAdd", "NumpadComma",
    "NumpadDecimal", "NumpadDivide", "NumpadEnter", "NumpadEqual", "NumpadMultiply",
    "NumpadSubtract", "PageDown", "PageUp", "Pause", "Period", "Quote", "Right", "Semicolon",
    "Slash", "Space", "Tab", "Up"]
    ## ro batke poi na lerfu gi'e na namcu gi'e na du `F1` bi'o `F12` ta'i le samtci
    ##   .i le krasi cu du `W3C, UI Events KeyboardEvent code Values, §3`
    ##   .i ti fukpi `NAMES_KEYS` pe `curator/teacher/app/settings.nim` to `Article II.9` toi
  NAMES_MOVING = ["Down", "End", "Escape", "Home", "Left", "PageDown", "PageUp", "Right", "Up"]
    ## ro batke be ri poi na ciska pa lerfu


func toChord*(code, key: string; is_control, is_alt, is_shift: bool): string =
  ## le cmene be pa batke ne'i le vreji mu'u `Alt+R`
  ##   .i le lerfu poi le batke cu cupra ke'a cu pamoi krasi
  ##   .i ki'u bo pa batke cu cupra lo drata lerfu va'o lo drata ganzu be lo batke
  ##   .i ku'i `Alt` cu cupra pa sinxa ne'i lo skami pe `macOS`
  ##   .i ca la'e di'u le stuzi be le batke cu krasi
  ##   .i `/` cu du pa cmene ne'i ro ganzu ji'a va'o lo nu le prenu cu jgari `Shift`
  ##   .i ro batke be `NAMES_MOVING` cu se cmene ta'i le sinxa be vo'a
  ##   .i ki'u bo pa prenu cu ka'e galfi `CapsLock` `Escape` gi'e na cenba le stuzi be ri
  ##   .i ji'a pa jbobatke ne'i le se viska cu cusku no stuzi
  ##   .i ti fukpi `toChord` pe `curator/teacher/app/settings.nim` to `Article II.9` toi
  ##   .i se ki'u bo pa prenu cu ciska re vreji ta'i le mintu cmene
  ##   .i ku'i ti po'o cu tcidu le sinxa be ro batke be `NAMES_MOVING`
  if key == "/" and not (is_control or is_alt): return "Slash"
  var (name, moving) = (code, key)
  for prefix in ["Key", "Digit", "Arrow"]: name.removePrefix(prefix)
  moving.removePrefix("Arrow")
  if moving in NAMES_MOVING: name = moving
  elif key.len == 1 and key[0] in Letters: name = key.toUpperAscii
  for k, is_held in [is_control, is_alt, is_shift]:
    if is_held: result.add HELD[k]
  result.add name


func parted(chord: string): tuple[held, name: string] =
  ## fendi ro batke poi le prenu cu jgari ke'a ku'o le romoi batke
  result.name = chord
  for held in HELD:
    if result.name.startsWith(held): result.held.add held
    result.name.removePrefix(held)


func shownChord*(chord: string, is_apple: bool): string =
  ## le cmene be pa batke poi le papri cu jarco ke'a mu'u `Alt+↑`
  let (held, name) = chord.parted
  (if is_apple: held.replace("Ctrl+", "Cmd+") else: held) & name.multiReplace(("Up", "↑"),
      ("Down", "↓"), ("Left", "←"), ("Right", "→"), ("Slash", "/"), ("Escape", "Esc"))


func ariaChord*(chord: string): string =
  ## pa batke ta'i le javni pe `aria-keyshortcuts` mu'u `Alt+ArrowUp`
  ##   .i le javni cu cpedu le cmene pe `KeyboardEvent.key` gi'e na cpedu lo sinxa po'u `↑`
  let (held, name) = chord.parted
  held.replace("Ctrl+", "Control+") & (if name in ["Up", "Down", "Left", "Right"]: "Arrow" & name
      elif name == "Slash": "/" else: name)


func chords*(keys: openArray[Bound], action: Action): seq[string] =
  ## ro batke poi zukte `action` gi'a cuxna le bavla'i fi ri
  ##   .i pa batke poi cuxna pa cuxna be `action` po'o cu na zvati ti
  for key in keys:
    if key.action == some(action) and (key.parameters.len == 0 or
        key.parameters[0] == initThing(FLIP)): result.add key.chord


func isNumbered(name: string): bool =
  ## jdice lo du'u pa batke cu du pa batke pe `F1` bi'o `F12`
  name.len in 2..3 and name[0] == 'F' and name[1 .. ^1].allCharsInSet(Digits) and
      parseInt(name[1 .. ^1]) in 1..12


func isWriting*(chord: string): bool =
  ## jdice lo du'u pa stuzi be lo nu ciska cu pilno pa batke
  ##   .i ri ciska pa lerfu gi'a muvdu le korbi
  let (held, name) = chord.parted
  held in ["", "Shift+"] and not name.isNumbered and name != "Escape"


func idle*(key: Bound): Option[array[Language, string]] =
  ## le krinu be lo nu pa batke na ka'e zukte da
  ##   .i `tailor` cu curmi ro cmene be lo batke ki'u lo nu ri slabu no ganzu
  ##   .i pa batke poi ciska pa lerfu cu se ciska po'o ca lo nu le selci'a cu ponse le korbi
  ##   .i ku'i `/` cu lerfu no lojbo valsi gi'e kalri le liste be lo se zukte
  let (_, name) = key.chord.parted
  if not (name in NAMES_KEYS or name.isNumbered or
      (name.len == 1 and name[0] in {'A'..'Z', '0'..'9'}) or
      (name.startsWith("Numpad") and name.len == 7 and name[^1] in Digits)):
    return some([Language.English: "No keyboard has the key `" & key.chord & "`.",
        Language.Lojban: "no da batke gi'e se cmene zoi gy. " & key.chord & " .gy."])
  if key.chord.isWriting and name notin NAMES_MOVING and name != "Slash":
    return some([Language.English: "The text takes `" & key.chord & "`. Hold `Alt` or `Ctrl` too.",
        Language.Lojban: "le batke po'u zoi gy. " & key.chord & " .gy. cu ciska pa lerfu"])
  if key.signal.isSome:
    return some([Language.English: "No key of this page does `" & $key.signal.get & "`.",
        Language.Lojban: "no batke be le papri cu zukte zoi gy. " & $key.signal.get & " .gy."])



#[ ni'o ni'o ni'o le vreji ]#

const
  CHOICES_FIRST* = initSettings[Action]()  ## ro se cuxna be lo cnino prenu
  TEXT_FIRST* = CHOICES_FIRST.toFile(ROOT, ACTIONS_HELD.toSeq.filterIt(it != Action.Speech),
      KEYS_FIRST)
    ## le vreji be lo cnino prenu
    ##   .i le samtci cu jdice le pamoi bangu
    ##   .i se ki'u bo le vreji na vasru ri pu lo nu le prenu cu cuxna


func read(text: string, before: Choices): Taken =
  ## tcidu pa vreji to `taken` toi
  let read = text.readSettings(ROOT, before)
  result.choices = read.settings
  for problem in read.problems:
    var fault: Fault = (problem.line, default(array[Language, string]))
    for language in Language:
      fault.words[language] = problem.words[parseEnum[spoken.Language]($language)]
    result.faults.add fault
  for key in read.keys:
    let reason = key.idle
    if reason.isSome: result.faults.add (key.line, reason.get) else: result.keys.add key


const TAKEN_FIRST = TEXT_FIRST.read(CHOICES_FIRST)  ## le se cpacu be le pamoi vreji


func taken*(text: string, before: Choices): Taken =
  ## ro se cuxna .e ro batke ne'i pa vreji
  ##   .i pa linji poi srera na galfi ro drata linji
  ##   .i ca la'e di'u le se cuxna be ri cu du le se cuxna ne'i `before`
  ##   .i pa se cuxna poi le vreji na vasru ke'a cu du le pamoi
  ##   .i le samtci cu tcidu le pamoi vreji ca lo nu se fanva
  ##   .i ki'u bo pa papri poi cfari cu jarco ri pu ro drata
  if text == TEXT_FIRST: TAKEN_FIRST else: text.read(before)


func isForeign*(text: string): bool =
  ## jdice lo du'u pa selci'a cu vasru no liste be le papri
  text.readSettings(ROOT, CHOICES_FIRST).problems.anyIt(it.words == spoken.rootMissing(ROOT))


func picked*(before: Choices, action: Action, value = FLIP): Choices =
  ## ro se cuxna ba lo nu le prenu cu cuxna `value` fi `action`
  ##   .i `FLIP` cu cuxna le bavla'i
  let outcome = before.ran(action, [initThing(value)])
  doAssert outcome.problem.isNone, "Value should be one that setting takes; got `" & value &
      "` for `" & $action & "`."
  outcome.state


func goal*(before: Choices, key: Bound): Option[string] =
  ## le valsi poi pa batke cu cuxna ke'a .a `none`
  ##   .i `FLIP` cu stali ki'u lo nu le papri cu jdice le bavla'i to `turned` pe `text_layers` toi
  if key.parameters == @[initThing(FLIP)]: return some(FLIP)
  let outcome = before.ran(key.action.get, key.parameters)
  if outcome.problem.isNone: result = some(outcome.state.values[key.action.get])


func isOn*(choices: Choices, action: Action): bool = choices.values[action] == ON
  ## jdice lo du'u `action` cu se jarco


func written*(text: string, before, after: Choices): string =
  ## le vreji ba lo nu le prenu cu galfi su'o se cuxna
  ##   .i ro drata lerfu cu stali
  ##   .i se ki'u bo ro pinka be le prenu cu stali ji'a
  text.withSettings(ROOT, before, after)
