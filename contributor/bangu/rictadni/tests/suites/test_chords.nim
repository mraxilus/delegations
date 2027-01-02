## Hold name of key to what keyboards of several languages type, and to place of key elsewhere.
##   `tests/browser/suite_page.nim` holds that key does what text of settings says.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/unittest

import ../../app/[chords, settings]


type Held {.pure.} = enum  ## Define keys that person holds with other one.
  Control, Alt, Shift


func chord(key, code: string; held: set[Held] = {}): string =
  ## Name key that types `key` at place `code`.
  toChord(key, code, is_control = Held.Control in held, is_alt = Held.Alt in held,
      is_shift = Held.Shift in held)



suite "Internal: Chords":
  test "key goes by letter, digit or sign that it types, whichever keyboard it stands on":
    check chord("k", "KeyK", {Held.Control}) == "Ctrl+K"
    check chord("k", "KeyT", {Held.Control}) == "Ctrl+K"  # Dvorak
    check chord("K", "KeyK", {Held.Control, Held.Shift}) == "Ctrl+Shift+K"
    check chord("/", "Slash") == "Slash"
    check chord("/", "Digit7", {Held.Shift}) == "Slash"  # German, whose `/` needs Shift
    check chord("-", "Slash") == "Minus"  # German key at place of `/`
    check chord("7", "Numpad7") == "7"
    check chord(" ", "Space") == "Space"
    check chord("\\", "Backslash") == "Backslash"
    check chord("\\", "Minus", {Held.Control, Held.Alt}) == "Ctrl+Alt+Backslash"  # German


  test "key that types no letter of list goes by its place":
    check chord("л", "KeyK", {Held.Control}) == "Ctrl+K"  # Russian
    check chord("π", "KeyP", {Held.Alt}) == "Alt+P"  # Mac, where Alt writes other letter
    check chord("Enter", "Enter", {Held.Control}) == "Ctrl+Enter"
    check chord("ArrowUp", "ArrowUp", {Held.Alt}) == "Alt+Up"
    check chord("F2", "F2", {Held.Shift}) == "Shift+F2"
    check chord("Escape", "Escape") == "Escape"
    check chord("Enter", "", {Held.Control}) == "Ctrl+Enter"  # keyboard on screen gives no place


  test "key of numeric pad that types nothing counts as its twin":
    check chord("Enter", "NumpadEnter", {Held.Control}) == "Ctrl+Enter"
    check chord("ArrowUp", "Numpad8", {Held.Alt}) == "Alt+Up"
    check chord("Delete", "NumpadDecimal") == "Delete"


  test "keyboard has each key that first text names, and no key of other form":
    for key in TEXT_FIRST.readSettings(ROOT, initSettings[Action]()).keys:
      checkpoint key.chord
      check key.chord.isOnBoard
    for name in ["A", "0", "F1", "F12", "Ctrl+Alt+Shift+Left", "Comma", "Space", "PageUp"]:
      check name.isOnBoard
    for name in [
      "", "a", "F0", "F13", "Foo", "Alt+Ctrl+K", "Ctrl+", "ctrl+K", "/", "Meta+K", "Shift+Slash",
      "Ctrl+Shift+Space",
    ]:
      checkpoint name
      check not name.isOnBoard


  test "key that text names in other form has name that page knows":
    for (chord, known) in [
      ("/", "Slash"), ("ctrl+k", ""), ("Ctrl+k", "Ctrl+K"), ("Shift+Slash", "Slash"),
      ("Ctrl+Shift+/", "Ctrl+Slash"), ("Foo", ""), ("Shift+Enter", "Shift+Enter"),
    ]:
      checkpoint chord
      check chord.toKnown == known


  test "page shows key by sign that keyboard prints, and names it to screen reader by its form":
    for (chord, shown, shortcut) in [
      ("Slash", "/", "/"), ("Ctrl+K", "Ctrl+K", "Control+K"),
      ("Ctrl+Enter", "Ctrl+⏎", "Control+Enter"), ("Alt+Left", "Alt+←", "Alt+ArrowLeft"),
      ("Escape", "Esc", "Escape"), ("Space", "Space", "Space"), ("Backslash", "\\", "\\"),
    ]:
      check chord.toShown == shown
      check chord.toShortcut == shortcut


  test "key types something unless person holds Control or Alt":
    for name in ["Slash", "A", "Shift+A", "Enter"]: check name.isTyping
    for name in ["Ctrl+K", "Alt+P", "Ctrl+Shift+K", "F2", "Shift+F12"]: check not name.isTyping
    check "F".isTyping and "Shift+F".isTyping
