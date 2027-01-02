## Name key that person presses as file holds it, so file means same key in each program.
##   Name is that of modifiers and then of key, i.e. `Ctrl+Alt+K`, and it always has that order.
##   Key goes by what it types, else by its own name, else by its place on keyboard.
##   One press can have several names, and file can hold any of them (`names`).
##
##   |-----------------|----------------------------|-------------|---------------------------|
##   | Key             | On keyboard                | Name        | Further names             |
##   |-----------------|----------------------------|-------------|---------------------------|
##   | `k`             | each one that types it     | `K`         |                           |
##   | `/`             | German, as `Shift` and `7` | `Slash`     | `Shift+Slash`, `Shift+7`  |
##   | `-`             | French, on key of `6`      | `Minus`     | `6`                       |
##   | `5`             | number pad                 | `5`         | `Numpad5`                 |
##   | `ArrowUp`       | each one                   | `Up`        |                           |
##   | `к`             | Russian, by its place      | `R`         |                           |
##   | `®`, with `Alt` | Mac, by its place          | `Alt+R`     |                           |
##   |-----------------|----------------------------|-------------|---------------------------|
##
##   Names are those of W3C (UI Events KeyboardEvent code Values), less `Key`, `Digit` and `Arrow`.
##   Place is that of keyboard of United States, since no page or window tells its keyboard.
##     Cost: where key types nothing of list, name can surprise: `Alt` and `Z` on German Mac is
##         `Alt+Y`, and `?` on German keyboard is `Shift+Minus`.
##     Cost: two keys can share name, as `-` and `ß` on German keyboard, and both then act.
##     Cost: where system sends AltGr as Ctrl and Alt, letter as `ą` is `Ctrl+Alt+A`, and file that
##         binds that takes letter from person.
##   Module reads no event, since page, window and test each have another one.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ./words


type  #  Define key as person presses it.
  Modifier* {.pure.} = enum  ## Define keys that person holds with another one, in order of name.
    Control = "Ctrl+"  ## Mark Control, and Command where keyboard of Apple has it in that place.
    Alt = "Alt+"
    Shift = "Shift+"

  Press* = object  ## Define key that person pressed; fields are those that W3C gives to event.
    key*: string
      ## Hold what it types with modifiers that person holds, or its own name; empty where unknown.
    code*: string  ## Hold its place on keyboard; empty where unknown, as on phone.
    modifiers*: set[Modifier]


const  #  Name keys.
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
  LUT_NAME_BY_WORD = [
    ("⏎", "Enter"), ("del", "Delete"), ("ins", "Insert"), ("pgdn", "PageDown"), ("pgup", "PageUp"),
    ("return", "Enter"), ("spacebar", "Space"),
  ]
    ## Name key by word or mark that keyboards and other programs give it, and no page here.
  NAMES_OTHER = [
    # Functional keys, and those of writing that stand on few keyboards (3.1).
    "Backspace", "CapsLock", "ContextMenu", "Convert", "Enter", "IntlBackslash", "IntlRo",
    "IntlYen", "KanaMode", "Lang1", "Lang2", "Lang3", "Lang4", "Lang5", "NonConvert", "Space",
    "Tab",
    # Control pad and arrow pad (3.2, 3.3).
    "Delete", "Down", "End", "Help", "Home", "Insert", "Left", "PageDown", "PageUp", "Right", "Up",
    # Number pad (3.4).
    "NumLock", "Numpad0", "Numpad1", "Numpad2", "Numpad3", "Numpad4", "Numpad5", "Numpad6",
    "Numpad7", "Numpad8", "Numpad9", "NumpadAdd", "NumpadBackspace", "NumpadClear",
    "NumpadClearEntry", "NumpadComma", "NumpadDecimal", "NumpadDivide", "NumpadEnter",
    "NumpadEqual", "NumpadHash", "NumpadMemoryAdd", "NumpadMemoryClear", "NumpadMemoryRecall",
    "NumpadMemoryStore", "NumpadMemorySubtract", "NumpadMultiply", "NumpadParenLeft",
    "NumpadParenRight", "NumpadStar", "NumpadSubtract",
    # Function section, and keys of media (3.5, 3.6).
    "Escape", "Pause", "PrintScreen", "ScrollLock",
    "AudioVolumeDown", "AudioVolumeMute", "AudioVolumeUp", "BrowserBack", "BrowserFavorites",
    "BrowserForward", "BrowserHome", "BrowserRefresh", "BrowserSearch", "BrowserStop", "Eject",
    "LaunchApp1", "LaunchApp2", "LaunchMail", "MediaPlayPause", "MediaSelect", "MediaStop",
    "MediaTrackNext", "MediaTrackPrevious", "Power", "Sleep", "WakeUp",
  ]
    ## Hold each other key of W3C but those that person holds with another one, as `ShiftLeft`.
  FUNCTIONS_MOST = 24  ## Count function keys, which W3C leaves open; 24 is most that systems name.
  NAMES_KNOWN = NAMES_OTHER.toSeq & LUT_NAME_BY_SIGN.mapIt(it[1]) &
    (1..FUNCTIONS_MOST).mapIt("F" & $it)
    ## Hold each name of key that is no letter and no digit.
  NAMES_ARROW = ["Down", "Left", "Right", "Up"]  ## Hold keys that W3C names with `PREFIX_ARROW`.
  NAMES_IDLE = ["ContextMenu", "Escape", "Pause"]  ## Hold keys that field of words leaves alone.
  NAMES_PLACE = [
    "IntlBackslash", "IntlRo", "IntlYen", "Lang1", "Lang2", "Lang3", "Lang4", "Lang5",
    "LaunchApp1", "LaunchApp2", "MediaSelect", "Sleep",
  ]
    ## Hold names of places that UI Events KeyboardEvent key Values lacks, so ARIA takes none.
  PREFIX_ARROW = "Arrow"
  PREFIX_PAD = "Numpad"
  PREFIXES_PLACE = ["Key", "Digit"]
  LUT_MODIFIER_BY_NAME = [
    ("alt", Modifier.Alt), ("cmd", Modifier.Control), ("command", Modifier.Control),
    ("control", Modifier.Control), ("ctrl", Modifier.Control), ("meta", Modifier.Control),
    ("opt", Modifier.Alt), ("option", Modifier.Alt), ("shift", Modifier.Shift),
  ]
    ## Read modifier by each name that keyboards and other programs give it.



#[ Names of Press ]#

func toText(modifiers: set[Modifier]): string =
  ## Write modifiers as name holds them.
  for modifier in modifiers: result.add $modifier


func nameSigned(key: string): string =
  ## Name key by sign that it types; empty where sign has no name.
  for (sign, name) in LUT_NAME_BY_SIGN:
    if sign == key: return name


func nameTyped(key: string): string =
  ## Name key by what it types, or by its own name; empty where it has neither here.
  if key.len == 1 and key[0] in Letters + Digits: return key.toUpperAscii
  if key == " ": return "Space"
  result = key.nameSigned
  if result.len > 0: return
  result = key
  result.removePrefix(PREFIX_ARROW)
  if result notin NAMES_KNOWN: result = ""


func namePlaced(code: string): string =
  ## Name key by its place, as keyboard of United States has it there.
  for (place, name) in LUT_NAME_BY_PLACE:
    if place == code: return name
  result = code
  for prefix in PREFIXES_PLACE: result.removePrefix(prefix)
  result.removePrefix(PREFIX_ARROW)
  if result.len == PREFIX_PAD.len + 1 and result[^1] in Digits: result.removePrefix(PREFIX_PAD)


func toChord*(press: Press): string =
  ## Name key that person pressed by what it types, else by its own name, else by its place.
  ##   Sign takes no Shift, since one keyboard needs it there and other does not.
  let
    signed = press.key.nameSigned
    typed = press.key.nameTyped
    placed = press.code.namePlaced
  if signed.len > 0: return toText(press.modifiers - {Modifier.Shift}) & signed
  press.modifiers.toText & (
    if typed.len > 0: typed elif placed.len > 0: placed else: press.key
  )


func names*(press: Press): seq[string] =
  ## List each name by which file can hold key that person pressed, in order in which page asks.
  ##   Key of number pad has name of its own first, so file can hold it apart from its twin.
  ##   Sign that stands on letter or digit has name of that one too, as `-` on French key of `6`.
  ##     So file that says `Alt+6` or `Ctrl+Q` works where that key types sign.
  ##     Cost: where file holds `6` and `Minus`, French key does what `Minus` says.
  let
    (held, code, signed) = (press.modifiers, press.code, press.key.nameSigned)
    chord = press.toChord
  if code.startsWith(PREFIX_PAD) and held.toText & code != chord: result.add held.toText & code
  result.add chord
  if signed.len == 0: return
  if {Modifier.Control, Modifier.Alt} <= held: result.add signed  # AltGr, as some systems send it.
  if Modifier.Shift in held: result.add held.toText & signed
  if PREFIXES_PLACE.anyIt(code.startsWith(it)): result.add held.toText & code.namePlaced



#[ Name out of File ]#

func parted(chord: string): tuple[modifiers: set[Modifier], name: string] =
  ## Split name into its modifiers, where they stand in order, and name of key.
  result.name = chord
  for modifier in Modifier:
    if not result.name.startsWith($modifier): continue
    result.modifiers.incl modifier
    result.name.removePrefix($modifier)


func isOnKeyboard*(chord: string): bool =
  ## Tell whether W3C names such key, so that some keyboard can give it.
  let name = chord.parted.name
  if name.len == 1: name[0] in {'A'..'Z'} + Digits else: name in NAMES_KNOWN


func toKnown*(chord: string): string =
  ## Give name that person meant who wrote it in other form, as `ctrl-k`; empty where none is near.
  ##   It reads what page shows too, so person can copy key from menu into file.
  if chord.isOnKeyboard: return chord
  var
    word = chord.strip
    modifiers: set[Modifier]

  # Take each modifier off front, in any order, with mark that joins it to rest.
  var is_found = true
  while is_found:
    is_found = false
    for (name, modifier) in LUT_MODIFIER_BY_NAME:
      if word.len <= name.len or cmpIgnoreCase(word[0 ..< name.len], name) != 0: continue
      let rest = word[name.len .. ^1].strip
      if rest.len < 2 or rest[0] notin {'+', '-'}: continue
      (word, is_found) = (rest[1 .. ^1].strip, true)
      modifiers.incl modifier
      break

  # Try word as what key types, as name in letters of any size, and as mark, also past its prefix.
  var tries = @[word]
  for prefix in ["key", "digit", "arrow"]:
    if word.toLowerAscii.startsWith(prefix): tries.add word[prefix.len .. ^1]
  for tried in tries:
    let typed = tried.nameTyped
    if typed.len > 0: return modifiers.toText & typed
    for name in NAMES_KNOWN:
      if cmpIgnoreCase(name, tried) == 0: return modifiers.toText & name
    for luts in [LUT_NAME_BY_MARK.toSeq, LUT_NAME_BY_WORD.toSeq]:
      for (mark, name) in luts:
        if cmpIgnoreCase(mark, tried) == 0: return modifiers.toText & name


func problem*(chord: string): Option[Words] =
  ## Say that no key goes by that name, and which name is near; none where keyboard can have it.
  ##   Reader of file takes each name, since pedal or board of keys can give its own.
  if not chord.isOnKeyboard: return some(chord.keyUnknown(chord.toKnown))


func isTyping*(chord: string): bool =
  ## Tell whether field of words takes key itself, so page leaves it there while person types.
  ##   Key with Control or Alt counts as none, since program binds such key on purpose.
  ##   Escape counts as none, so page that closes something by it decides which goes first.
  let (modifiers, name) = chord.parted
  modifiers <= {Modifier.Shift} and name notin NAMES_IDLE and
      not (name.len in 2..3 and name[0] == 'F' and name in NAMES_KNOWN)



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


func toShortcut*(chord: string, is_apple = false): string =
  ## Write key as attribute `aria-keyshortcuts` holds it (WAI-ARIA 1.2, §6.7).
  ##   It is empty where attribute has no name for key, so page leaves that one out.
  ##   Page joins several of them with space.
  ##   Cost: attribute asks for keys that person presses, and `/` on German keyboard is `Shift+7`.
  ##     No page knows that before first press.
  if not chord.isOnKeyboard: return
  let (modifiers, name) = chord.parted
  result = modifiers.toText.replace($Modifier.Control, if is_apple: "Meta+" else: "Control+")
  if name == "NumpadAdd": return result & "Plus"
  if name in ["NumpadMultiply", "NumpadStar"]: return result & "*"
  let twin = name.namePlaced
  for (sign, known) in LUT_NAME_BY_SIGN:
    if known == twin: return result & sign
  if twin in NAMES_PLACE or twin.startsWith(PREFIX_PAD): return ""
  result.add((if twin in NAMES_ARROW: PREFIX_ARROW else: "") & twin)
