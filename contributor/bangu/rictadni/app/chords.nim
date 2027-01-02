## Name key that person presses as file of settings names it, so person gives any key to any act.
##   Name is that of `contributor/common/tailor` and of teacher: `Ctrl+`, `Alt+` and `Shift+`, then
##       letter, digit or name of key, as `Ctrl+Enter`.
##   Key goes by what it types, and where that is no letter, digit or sign of list, by its place.
##     So `/` is `Slash` on each keyboard, also where it needs Shift, and letters follow keyboard.
##     Keyboard of Cyrillic types no letter of list, and Alt on Mac writes other one: place counts.
##     Cost: tailor and teacher go by place alone, so on French keyboard their `Ctrl+K` can be other
##         key than here.
##     Key that types nothing goes by its own name, so `Enter` of numeric pad is `Enter` too.
##   Shift counts where key types no sign, since sign can need it on one keyboard and not on other.

{.experimental: "strictFuncs".}

import std/strutils


const
  LUT_NAME_BY_SIGN = [
    (",", "Comma"), ("-", "Minus"), (".", "Period"), ("/", "Slash"), (";", "Semicolon"),
    ("=", "Equal"), ("[", "BracketLeft"), ("\\", "Backslash"), ("]", "BracketRight"),
    ("'", "Quote"), ("`", "Backquote"), (" ", "Space"),
  ]
    ## Name key that types sign, as W3C names its place on keyboard of United States
    ##   (UI Events KeyboardEvent code Values, 3.1.1).
  LUT_NAME_BY_MARK = [
    ("⏎", "Enter"), ("←", "Left"), ("↑", "Up"), ("→", "Right"), ("↓", "Down"), ("Esc", "Escape"),
  ]
    ## Name key that types nothing by mark that page shows for it.
  NAMES_ARROW = ["Down", "Left", "Right", "Up"]
    ## Hold arrows; browser and screen reader name each with `PREFIX_ARROW` before it.
  PREFIX_ARROW = "Arrow"
  PREFIXES_CODE = ["Key", "Digit"]
    ## Hold what name of place opens with, before letter or digit.
  NAMES_OTHER = [
    "Backspace", "ContextMenu", "Delete", "Down", "End", "Enter", "Escape", "Home", "Insert",
    "Left", "PageDown", "PageUp", "Pause", "Right", "Tab", "Up",
  ]
    ## Hold keys that type nothing, or whose letter page never sees, as browser names them.
  KEYS_HELD = ["Ctrl+", "Alt+", "Shift+"]  ## Hold keys that person holds with one, in their order.
  CHORDS_MOVING = ["Tab", "Shift+Tab"]  ## Hold keys that move focus, so no act can have them.
  CHORDS_WORKING = ["Enter", "Shift+Enter", "Space"]
    ## Hold keys that work button or link that has focus, before any act has them.


func nameTyped(key: string): string =
  ## Name key by letter, digit or sign that it types; empty where it types none of them.
  if key.len == 1 and key[0] in Letters + Digits: return key.toUpperAscii
  for (sign, name) in LUT_NAME_BY_SIGN:
    if sign == key: return name


func toChord*(key, code: string; is_control, is_alt, is_shift: bool): string =
  ## Write key that browser gives, by what it types, by its own name or by its place, as file
  ##   names it.
  var (name, named) = (key.nameTyped, key)
  let is_sign = name.len > 1
  named.removePrefix(PREFIX_ARROW)
  if name.len == 0 and named in NAMES_OTHER: name = named
  if name.len == 0:
    name = if code.len > 0: code else: key  # Keyboard on screen of phone gives no place.
    for prefix in PREFIXES_CODE: name.removePrefix(prefix)
  for at, is_held in [is_control, is_alt, is_shift and not is_sign]:
    if is_held: result.add KEYS_HELD[at]
  result.add name


func isFunction(name: string): bool =
  ## Tell whether name is that of function key, which types nothing in any field.
  name.len in 2..3 and name[0] == 'F' and name[1..^1].allCharsInSet(Digits) and
      parseInt(name[1..^1]) in 1..12


func isOnBoard*(chord: string): bool =
  ## Tell whether keyboard has key of that name, with those held in their order.
  ##   Sign takes no Shift, since key that types it goes by sign alone.
  ##   Cost: rarer key, as `+` of numeric pad, counts as unknown, and still acts.
  var (name, is_shifted) = (chord, false)
  for held in KEYS_HELD:
    is_shifted = name.startsWith(held)  # Shift stands last, so its answer stays.
    name.removePrefix(held)
  if name.len == 1: return name[0] in {'A'..'Z', '0'..'9'}
  if name.isFunction: return true
  for (sign, known) in LUT_NAME_BY_SIGN:
    if name == known: return not is_shifted
  name in NAMES_OTHER


func toKnown*(chord: string): string =
  ## Give name that page knows for key that text names by its sign, by small letter or with Shift
  ##   that its sign takes no part of; empty where it knows none.
  var (name, held_all) = (chord, "")
  for held in KEYS_HELD:
    if name.startsWith(held):
      held_all.add held
      name.removePrefix(held)
  let named = name.nameTyped
  if named.len > 0: name = named
  for known in [held_all & name, held_all.replace("Shift+", "") & name]:
    if known.isOnBoard: return known


func toShown*(chord: string): string =
  ## Write key as page shows it: sign that it types, and arrow or mark that keyboards print.
  var name = chord
  for held in KEYS_HELD:
    if name.startsWith(held):
      result.add held
      name.removePrefix(held)
  for (sign, known) in LUT_NAME_BY_SIGN:
    if name == known and sign != " ": return result & sign
  for (sign, known) in LUT_NAME_BY_MARK:
    if name == known: return result & sign
  result.add name


func toShortcut*(chord: string): string =
  ## Write key as attribute `aria-keyshortcuts` names it (WAI-ARIA 1.2, 6.6).
  result = chord.replace("Ctrl+", "Control+")
  for name in NAMES_ARROW:
    if result == name or result.endsWith("+" & name):
      return result[0 ..< result.len-name.len] & PREFIX_ARROW & name
  for (sign, name) in LUT_NAME_BY_SIGN:
    if sign != " " and result.endsWith(name): return result[0 ..< result.len-name.len] & sign


func isMoving*(chord: string): bool = chord in CHORDS_MOVING
  ## Tell whether key moves focus, so person by keyboard would be stuck without it.


func isWorking*(chord: string): bool = chord in CHORDS_WORKING
  ## Tell whether key works button or link that has focus, so page leaves it to that one.


func isTyping*(chord: string): bool =
  ## Tell whether key types something in field, so page leaves it to field that has focus.
  var name = chord
  name.removePrefix(KEYS_HELD[^1])
  not chord.startsWith("Ctrl+") and not chord.startsWith("Alt+") and not name.isFunction
