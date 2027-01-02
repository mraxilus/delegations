## Hold name of each key to what keyboards of several languages type, and to names of W3C.
##   Places come from W3C, UI Events KeyboardEvent code Values (22 April 2025), §3.1-3.5.
##   What each keyboard types there comes from memory.
##   Drive of editor holds that real key of browser does what file gives to its name.

{.experimental: "strictFuncs".}

import std/[options, strutils, unittest]

import ../../src/tailor/[chords, words]


const  #  Hold each place that common keyboard has, and those that no name here reaches.
  PLACES = [
    # Writing system keys (3.1.1).
    "Backquote", "Backslash", "BracketLeft", "BracketRight", "Comma", "Digit0", "Digit1", "Digit2",
    "Digit3", "Digit4", "Digit5", "Digit6", "Digit7", "Digit8", "Digit9", "Equal", "IntlBackslash",
    "IntlRo", "IntlYen", "KeyA", "KeyB", "KeyC", "KeyD", "KeyE", "KeyF", "KeyG", "KeyH", "KeyI",
    "KeyJ", "KeyK", "KeyL", "KeyM", "KeyN", "KeyO", "KeyP", "KeyQ", "KeyR", "KeyS", "KeyT", "KeyU",
    "KeyV", "KeyW", "KeyX", "KeyY", "KeyZ", "Minus", "Period", "Quote", "Semicolon", "Slash",
    # Functional keys, control pad and arrow pad (3.1.2, 3.2, 3.3).
    "Backspace", "ContextMenu", "Enter", "Space", "Tab", "Delete", "End", "Home", "Insert",
    "PageDown", "PageUp", "ArrowDown", "ArrowLeft", "ArrowRight", "ArrowUp",
    # Number pad (3.4).
    "Numpad0", "Numpad1", "Numpad2", "Numpad3", "Numpad4", "Numpad5", "Numpad6", "Numpad7",
    "Numpad8", "Numpad9", "NumpadAdd", "NumpadComma", "NumpadDecimal", "NumpadDivide",
    "NumpadEnter", "NumpadEqual", "NumpadMultiply", "NumpadSubtract",
    # Function keys (3.5).
    "Escape", "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12", "Pause",
  ]
  PLACES_RARE = [
    "AltLeft", "CapsLock", "ControlRight", "MetaLeft", "ShiftLeft", "Lang1", "Help", "NumLock",
    "NumpadHash", "Fn", "PrintScreen", "ScrollLock", "MediaPlayPause",
  ]
  CONTROL = {Modifier.Control}
  ALT = {Modifier.Alt}
  SHIFT = {Modifier.Shift}
  SIGNS = ",-./;=[\\]'`"  #  List each sign that has name.


iterator modifiersAll(): set[Modifier] =
  ## List each set of modifiers that person can hold.
  for bits in 0..7:
    var held: set[Modifier]
    for modifier in Modifier:
      if (bits shr ord(modifier) and 1) == 1: held.incl modifier
    yield held


iterator chordsKnown(): string =
  ## List each name that common keyboard can give, with each set of modifiers.
  for place in PLACES:
    for held in modifiersAll(): yield Press(code: place, modifiers: held).toChord


suite "Internal: Chords":
  test "key goes by letter, digit or sign that it types, whichever keyboard it stands on":
    for (key, code, held, chord) in [
      ("k", "KeyK", CONTROL, "Ctrl+K"),
      ("k", "KeyT", CONTROL, "Ctrl+K"),  # Dvorak
      ("z", "KeyY", ALT, "Alt+Z"),  # German
      ("a", "KeyQ", {}, "A"),  # French
      ("K", "KeyK", CONTROL + SHIFT, "Ctrl+Shift+K"),
      ("1", "Digit1", SHIFT, "Shift+1"),  # French, whose digits need Shift
      ("/", "Slash", {}, "Slash"),
      ("/", "Digit7", SHIFT, "Slash"),  # German, whose `/` needs Shift
      ("/", "Period", CONTROL + SHIFT, "Ctrl+Slash"),  # French
      ("-", "Slash", {}, "Minus"),  # German key at place of `/`
      (",", "KeyM", {}, "Comma"),  # French
      ("\\", "Minus", CONTROL + ALT, "Ctrl+Alt+Backslash"),  # German, by AltGr
    ]:
      checkpoint key & " at " & code
      check Press(key: key, code: code, modifiers: held).toChord == chord


  test "key that types nothing of list goes by its own name, else by its place":
    for (key, code, held, chord) in [
      ("ArrowUp", "ArrowUp", ALT, "Alt+Up"),
      ("Escape", "CapsLock", {}, "Escape"),  # Person who swapped both keys
      ("F2", "F2", SHIFT, "Shift+F2"),
      (" ", "Space", SHIFT, "Shift+Space"),
      ("к", "KeyR", CONTROL, "Ctrl+R"),  # Russian
      ("®", "KeyR", ALT, "Alt+R"),  # Mac, where Alt writes other sign
      ("Dead", "KeyE", ALT, "Alt+E"),  # Mac, where sign waits for its letter
      ("&", "Digit1", {}, "1"),  # French
      ("?", "Slash", SHIFT, "Shift+Slash"),
      ("<", "IntlBackslash", {}, "IntlBackslash"),  # German
    ]:
      checkpoint key & " at " & code
      check Press(key: key, code: code, modifiers: held).toChord == chord


  test "key that gives no place, as on phone, goes by what it types":
    for (key, chord) in [
      ("a", "A"), (",", "Comma"), (" ", "Space"), ("Enter", "Enter"), ("ß", "ß")
    ]:
      check Press(key: key).toChord == chord


  test "key of number pad is its twin, by what it types and by its place":
    for (key, code, chord) in [
      ("7", "Numpad7", "7"), ("ArrowUp", "Numpad8", "Up"), ("Delete", "NumpadDecimal", "Delete"),
      ("Enter", "NumpadEnter", "Enter"), ("/", "NumpadDivide", "Slash"), ("-", "NumpadSubtract",
          "Minus"), ("+", "NumpadAdd", "NumpadAdd"), ("Clear", "Numpad5", "5"),
    ]:
      check Press(key: key, code: code).toChord == chord
    for digit in '0'..'9':
      check Press(code: "Numpad" & digit).toChord == Press(code: "Digit" & digit).toChord


  test "window that gives place alone names key of United States as page does":
    for (key, code) in [
      ("k", "KeyK"), ("7", "Digit7"), ("/", "Slash"), (",", "Comma"), (" ", "Space"),
      ("ArrowLeft", "ArrowLeft"), ("/", "NumpadDivide"), (".", "NumpadDecimal"), ("F5", "F5"),
    ]:
      for held in modifiersAll():
        if Modifier.Shift in held: continue  # Key then types other sign.
        check Press(key: key, code: code, modifiers: held).toChord ==
            Press(code: code, modifiers: held).toChord


  test "keyboard has each name that press of it gives, and none of other form":
    var count = 0
    for chord in chordsKnown():
      checkpoint chord
      check chord.isOnKeyboard and chord.problem.isNone
      inc count
    check count == PLACES.len * 8
    for sign in SIGNS:
      for held in modifiersAll():
        check Press(key: $sign, code: "KeyA", modifiers: held).toChord.isOnKeyboard
    for name in [
      "", "a", "/", "F0", "F13", "F01", "Foo", "Alt+Ctrl+K", "Ctrl+", "ctrl+K", "Meta+K", "KeyP",
      "Ctrl+Ctrl+K", "ArrowUp", "Numpad7", "Ctrl++",
    ]:
      checkpoint name
      check not name.isOnKeyboard and name.problem.isSome
    for place in PLACES_RARE: check not Press(code: place).toChord.isOnKeyboard


  test "name in other form finds name that keyboard has":
    for (chord, known) in [
      ("ctrl+k", "Ctrl+K"), ("Control+k", "Ctrl+K"), ("Cmd+K", "Ctrl+K"), ("option+up", "Alt+Up"),
      ("Shift+Ctrl+k", "Ctrl+Shift+K"), ("/", "Slash"), ("Ctrl+/", "Ctrl+Slash"), ("esc", "Escape"),
      ("KeyP", "P"), ("ArrowUp", "Up"), ("Numpad7", "7"), ("pagedown", "PageDown"),
      ("semicolon", "Semicolon"), ("Foo", ""), ("", ""), ("Ctrl+", ""), ("Ctrl++", ""),
      ("Hyper+K", ""), ("F13", ""),
    ]:
      checkpoint chord
      check chord.toKnown == known
    for chord in chordsKnown(): check chord.toKnown == chord


  test "person copies what page shows back into file":
    for chord in chordsKnown():
      for is_apple in [false, true]:
        let shown = chord.toShown(is_apple)
        checkpoint chord & " shown as " & shown
        check shown.toKnown == chord
    for (chord, shown) in [
      ("Slash", "/"), ("Alt+Up", "Alt+↑"), ("Escape", "Esc"), ("Shift+Comma", "Shift+,"),
      ("Ctrl+K", "Ctrl+K"), ("F1", "F1"),
    ]:
      check chord.toShown == shown
    check "Ctrl+S".toShown(is_apple = true) == "Cmd+S"


  test "screen reader gets each name as `aria-keyshortcuts` takes it":
    for (chord, shortcut) in [  # WAI-ARIA 1.2, §6.7
      ("A", "A"), ("Shift+Space", "Shift+Space"), ("Ctrl+Alt+Period", "Control+Alt+."),
      ("Ctrl+Shift+Quote", "Control+Shift+'"), ("Alt+Shift+P", "Alt+Shift+P"),
      ("Ctrl+F", "Control+F"), ("Right", "ArrowRight"), ("PageDown", "PageDown"),
      ("Escape", "Escape"), ("F1", "F1"),
    ]:
      check chord.toShortcut == shortcut
    for chord in chordsKnown(): check ' ' notin chord.toShortcut


  test "field of words keeps key that types, moves or ends there":
    for name in ["Slash", "A", "Shift+A", "Enter", "Space", "Left", "Shift+Left", "Tab"]:
      check name.isTyping
    for name in ["Ctrl+K", "Alt+P", "Ctrl+Shift+K", "F2", "Shift+F12", "Escape", "Pause"]:
      check not name.isTyping


  test "notice names key and near one, in each language":
    for language in Language:
      let
        near = "ctrl+k".problem.get[language]
        far = "Foo".problem.get[language]
      check near.contains("ctrl+k") and near.contains("Ctrl+K")
      check far.contains("Foo") and far.len < near.len
