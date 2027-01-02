## Name key that person presses as file holds it, so one line of file means one key everywhere.
##   Name is that of modifiers and then of key, i.e. `Ctrl+Alt+K`, and it always has that order.
##   Key goes by what it types, else by its own name, else by its place on keyboard.
##
##   |---------------|----------------------------|---------------|------------------------------|
##   | Key           | On keyboard                | Name          | Goes by                      |
##   |---------------|----------------------------|---------------|------------------------------|
##   | `k`           | each one that types it     | `K`           | what it types                |
##   | `/`           | German, as `Shift` and `7` | `Slash`       | what it types, without Shift |
##   | `ArrowUp`     | each one                   | `Up`          | its own name                 |
##   | `к`           | Russian                    | `R`           | its place, as `KeyR`         |
##   | `®`, with Alt | Mac                        | `Alt+R`       | its place, as `KeyR`         |
##   | `?`           | United States              | `Shift+Slash` | its place, as `Slash`        |
##   |---------------|----------------------------|---------------|------------------------------|
##
##   Names are those of W3C (UI Events KeyboardEvent code Values), less `Key`, `Digit` and `Arrow`.
##   Sign of list takes no Shift, since one keyboard needs it there and other one does not.
##   Two keys can share name, as `-` and `ß` on German keyboard do.
##     Cost: both do what file gives to that name.
##   Key of number pad goes by name of its twin, since most laptops lack that pad.
##     Cost: file cannot tell twins apart.
##   Module reads no event, since page, window and test each have another one.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, strutils]

import ./words


type  #  Define key as person presses it.
  Modifier* {.pure.} = enum  ## Define keys that person holds with another one, in order of name.
    Control = "Ctrl+"  ## Mark Control, and Command where keyboard of Apple has it in that place.
    Alt = "Alt+"
    Shift = "Shift+"

  Press* = object  ## Define key that person pressed; fields are those that W3C gives to event.
    key*: string  ## Hold what it types, or its own name; empty where nothing tells.
    code*: string  ## Hold its place on keyboard; empty where nothing tells, as on phone.
    modifiers*: set[Modifier]


const  #  Name keys of common keyboards.
  LUT_NAME_BY_SIGN = [
    (",", "Comma"), ("-", "Minus"), (".", "Period"), ("/", "Slash"), (";", "Semicolon"),
    ("=", "Equal"), ("[", "BracketLeft"), ("\\", "Backslash"), ("]", "BracketRight"),
    ("'", "Quote"), ("`", "Backquote"),
  ]
    ## Name key by sign, as W3C names its place on keyboard of United States (§3.1.1).
  LUT_NAME_BY_PLACE = [
    ("NumpadComma", "Comma"), ("NumpadDecimal", "Period"), ("NumpadDivide", "Slash"),
    ("NumpadEnter", "Enter"), ("NumpadEqual", "Equal"), ("NumpadSubtract", "Minus"),
  ]
    ## Name twin of each key of number pad that has one and is no digit (§3.4).
  LUT_NAME_BY_MARK = [
    ("↓", "Down"), ("Esc", "Escape"), ("←", "Left"), ("→", "Right"), ("↑", "Up"),
  ]
    ## Name key by mark that page shows for it, as keyboards print it.
  NAMES_OTHER = [
    "Backspace", "ContextMenu", "Delete", "Down", "End", "Enter", "Escape", "Home", "Insert",
    "IntlBackslash", "IntlRo", "IntlYen", "Left", "NumpadAdd", "NumpadMultiply", "PageDown",
    "PageUp", "Pause", "Right", "Space", "Tab", "Up",
  ]
    ## Hold each other key, apart from letters, digits and function keys (§3.1-3.4).
  NAMES_ARROW = ["Down", "Left", "Right", "Up"]  ## Hold keys that W3C names with `PREFIX_ARROW`.
  NAMES_IDLE = ["ContextMenu", "Escape", "Pause"]  ## Hold keys that field of words leaves alone.
  PREFIX_ARROW = "Arrow"
  PREFIX_PAD = "Numpad"
  LUT_MODIFIER_BY_NAME = [
    ("alt", Modifier.Alt), ("cmd", Modifier.Control), ("command", Modifier.Control),
    ("control", Modifier.Control), ("ctrl", Modifier.Control), ("option", Modifier.Alt),
    ("shift", Modifier.Shift),
  ]
    ## Read modifier by each name that keyboards and other programs give it.



#[ Name of Press ]#

func isFunction(name: string): bool =
  ## Tell whether name is that of function key, i.e. `F1` to `F12`.
  name.len in 2..3 and name[0] == 'F' and name[1..^1].allCharsInSet(Digits) and
      name[1] != '0' and parseInt(name[1..^1]) <= 12


func isSign(key: string): bool =
  ## Tell whether key types sign that has name.
  for (sign, _) in LUT_NAME_BY_SIGN:
    if sign == key: return true


func nameTyped(key: string): string =
  ## Name key by what it types, or by its own name; empty where it has neither here.
  if key.len == 1 and key[0] in Letters + Digits: return key.toUpperAscii
  if key == " ": return "Space"
  for (sign, name) in LUT_NAME_BY_SIGN:
    if sign == key: return name
  result = key
  result.removePrefix(PREFIX_ARROW)
  if result notin NAMES_OTHER and not result.isFunction: result = ""


func namePlaced(code: string): string =
  ## Name key by its place, as keyboard of United States has it there.
  for (place, name) in LUT_NAME_BY_PLACE:
    if place == code: return name
  result = code
  for prefix in ["Key", "Digit", PREFIX_ARROW]: result.removePrefix(prefix)
  if result.len == PREFIX_PAD.len + 1 and result[^1] in Digits: result.removePrefix(PREFIX_PAD)


func toText(modifiers: set[Modifier]): string =
  ## Write modifiers as name holds them.
  for modifier in modifiers: result.add $modifier


func toChord*(press: Press): string =
  ## Name key that person pressed, as file holds it.
  let typed = press.key.nameTyped
  result = toText(if press.key.isSign: press.modifiers - {Modifier.Shift} else: press.modifiers)
  result.add(
    if typed.len > 0: typed
    elif press.code.len > 0: press.code.namePlaced
    else: press.key
  )



#[ Name out of File ]#

func parted(chord: string): tuple[modifiers: set[Modifier], name: string] =
  ## Split name into its modifiers, where they stand in order, and name of key.
  result.name = chord
  for modifier in Modifier:
    if not result.name.startsWith($modifier): continue
    result.modifiers.incl modifier
    result.name.removePrefix($modifier)


func isOnKeyboard*(chord: string): bool =
  ## Tell whether common keyboard has key of that name.
  ##   Cost: rarer key, as one that plays music, counts as none, though file can bind it.
  let name = chord.parted.name
  if name.len == 1: return name[0] in {'A'..'Z'} + Digits
  if name in NAMES_OTHER or name.isFunction: return true
  for (_, known) in LUT_NAME_BY_SIGN:
    if known == name: return true


func toKnown*(chord: string): string =
  ## Give name that person meant who wrote it in other form, as `ctrl+k`; empty where none is near.
  ##   It reads what page shows too, so person can copy key from menu into file.
  var
    parts = chord.split('+')
    modifiers: set[Modifier]
  let word = parts.pop
  for part in parts:
    var is_found = false
    for (name, modifier) in LUT_MODIFIER_BY_NAME:
      if cmpIgnoreCase(name, part) != 0: continue
      modifiers.incl modifier
      is_found = true
    if not is_found: return

  # Try word as sign or letter, then as mark of page, then as name in other letters.
  var names = @[word.nameTyped, word.namePlaced]
  for (mark, name) in LUT_NAME_BY_MARK:
    if cmpIgnoreCase(mark, word) == 0: names.add name
  for name in NAMES_OTHER:
    if cmpIgnoreCase(name, word) == 0: names.add name
  for (_, name) in LUT_NAME_BY_SIGN:
    if cmpIgnoreCase(name, word) == 0: names.add name
  for name in names:
    if (modifiers.toText & name).isOnKeyboard: return modifiers.toText & name


func problem*(chord: string): Option[Words] =
  ## Say that no keyboard has key of that name, and which name is near; none where keyboard has it.
  ##   Reader of file takes each name, since pedal or board of keys can give its own.
  if not chord.isOnKeyboard: return some(chord.keyUnknown(chord.toKnown))


func isTyping*(chord: string): bool =
  ## Tell whether field of words takes key itself, so page leaves it there while person types.
  ##   Key with Control or Alt counts as none, since program binds such key on purpose.
  let (modifiers, name) = chord.parted
  modifiers <= {Modifier.Shift} and name notin NAMES_IDLE and not name.isFunction



#[ Name for Person ]#

func toShown*(chord: string, is_apple = false): string =
  ## Write key as keyboard prints it: its sign, arrow or short name, and `Cmd` on that of Apple.
  let (modifiers, name) = chord.parted
  result = modifiers.toText
  if is_apple: result = result.replace($Modifier.Control, "Cmd+")
  for (sign, known) in LUT_NAME_BY_SIGN:
    if known == name: return result & sign
  for (mark, known) in LUT_NAME_BY_MARK:
    if known == name: return result & mark
  result.add name


func toShortcut*(chord: string): string =
  ## Write key as attribute `aria-keyshortcuts` holds it (WAI-ARIA 1.2, §6.7).
  ##   Page joins several of them with space.
  let (modifiers, name) = chord.parted
  result = modifiers.toText.replace($Modifier.Control, "Control+")
  for (sign, known) in LUT_NAME_BY_SIGN:
    if known == name: return result & sign
  result.add((if name in NAMES_ARROW: PREFIX_ARROW else: "") & name)
