## cipra le liste be ro se cuxna .e le vreji be ri to `settings.nim` .e `#1935` toi
##   .i le vreji cu selci'a
##   .i se ki'u bo ro cipra cu gunka secau pa samtci poi jarco pa papri

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]

import tailor/[files, parameters]

import ../../src/browser/[editor, fonts, opening, settings]


const  # lo stodi pe le cipra pe lo se cuxna
  RESERVED = ["Alt+B", "Alt+D", "Alt+E", "Alt+F", "Alt+H", "Alt+S", "Alt+T", "Alt+V", "Ctrl+C",
      "Ctrl+F", "Ctrl+N", "Ctrl+P", "Ctrl+R", "Ctrl+T", "Ctrl+V", "Ctrl+W", "Ctrl+X", "Ctrl+Y",
      "Ctrl+Z"]
    ## lo batke poi lo samtci .a lo nu ciska cu pilno ke'a
  CHORDS_BARE = ["Slash", "Escape"]  ## ro batke poi zukte da secau lo nu jgari pa drata batke
  TEXT_OWN = "(.nif27)\n# mi ciska ti #\n(rictaigau 1\n  (bars off)  # no linji #\n" &
      "  (key \"Alt+1\" (bars on))\n)\n"
    ## pa vreji poi le prenu cu ciska ri .e re pinka
  FAULTS = [("(rictaigau 1 (bars maybe))", 1), ("(rictaigau 1\n(bars off)\n(lines))", 3),
      ("(rictaigau 1\n\n(key \"Alt+↑\" (wider)))", 3), ("(rictaigau 1 (key \"B\" (bars flip)))", 1),
      ("(rictaigau 1 (key \"Alt+Z\" (undo)))", 1), ("(rictaigau 1 (strange on))", 1), ("", 1)]
    ## pa vreji poi vasru pa srera ku'o .e le linji be ri



suite "Internal: Settings":
  test "Each setting and each act has names in both languages, and its word is plain":
    for action in Action:
      checkpoint $action
      check ($action).allCharsInSet({'a'..'z'})
      for language in Language:
        check CAPTIONS[action.caption][language].len > 0
        check CAPTIONS[action.help][language].len > 0
      check (action in ACTIONS_HELD) == (action.names.len > 1)
      for name in action.names:
        for language in Language: check action.shownValue(name, language).len > 0
      check action.shownValue("", Language.English) == ""
    check Action.toSeq.mapIt($it).deduplicate.len == Action.toSeq.len


  test "Each setting leads to each of its values, and flip leads through all of them and back":
    for action in ACTIONS_HELD:
      checkpoint $action
      var choices = CHOICES_FIRST
      for name in action.names:
        choices = choices.picked(action, name)
        check choices.values[action] == name
        check action in choices.chosen
        check ACTIONS_HELD.toSeq.allIt(it == action or
            choices.values[it] == CHOICES_FIRST.values[it])
      for _ in action.names: choices = choices.picked(action)
      check choices.values[action] == action.names[^1]


  test "First text gives first choices, holds each setting but language, and has no fault":
    let read = TEXT_FIRST.taken(CHOICES_FIRST)
    check read.choices.values == CHOICES_FIRST.values
    check read.choices.chosen == ACTIONS_HELD - {Action.Speech}
    check read.faults.len == 0
    check read.keys.mapIt(it.toText) == KEYS_FIRST.mapIt(it.toText)
    check read.keys.len >= 10


  test "Choice of person goes into text and comes back, and leaves each other byte":
    for action in ACTIONS_HELD:
      let
        before = TEXT_OWN.taken(CHOICES_FIRST).choices
        after = before.picked(action)
        text = TEXT_OWN.written(before, after)
        again = text.taken(CHOICES_FIRST)
      checkpoint $action & ": " & text
      check again.choices.values == after.values
      check again.faults.len == 0
      check text.count("mi ciska ti") == 1 and text.count("no linji") == 1
      check text.count("Alt+1") == 1
      check text.written(after, after) == text
    check "".written(CHOICES_FIRST, CHOICES_FIRST.picked(Action.Bars)).taken(CHOICES_FIRST)
        .choices.values[Action.Bars] == OFF


  test "Broken line names itself in both languages, and every other line still counts":
    for (text, line) in FAULTS:
      checkpoint text
      let read = text.taken(CHOICES_FIRST)
      check read.faults.len == 1
      if read.faults.len == 0: continue
      check read.faults[0].line == line
      for language in Language: check read.faults[0].words[language].len > 0
      if "(bars off)" in text: check read.choices.values[Action.Bars] == OFF
    check "mi klama".isForeign and "".isForeign
    check not TEXT_OWN.isForeign and not TEXT_FIRST.isForeign


  test "Each first key is its own, no browser takes it, and its name holds no sign of one system":
    for key in KEYS_FIRST:
      checkpoint key.chord
      check KEYS_FIRST.countIt(it.chord == key.chord) == 1
      check key.chord notin RESERVED
      check key.chord in CHORDS_BARE or key.chord.startsWith("Alt+") or
          key.chord.startsWith("Ctrl+")
      check key.idle.isNone
      for is_apple in [false, true]:
        let shown = key.chord.shownChord(is_apple)
        check "⌘" notin shown and "⌥" notin shown
        check ("Cmd+" in shown) == (is_apple and key.chord.startsWith("Ctrl+"))
    for action in Action:
      for chord in KEYS_FIRST.chords(action):
        check KEYS_FIRST.anyIt(it.chord == chord and it.action == some(action))
    check KEYS_FIRST.chords(Action.Menu) == @["Slash", "Ctrl+K"]
    check KEYS_FIRST.chords(Action.CopyNif).len == 0


  test "Key takes its name from its letter, and from its place where it writes another sign":
    check toChord("KeyR", "r", false, true, false) == "Alt+R"
    check toChord("KeyY", "z", false, true, false) == "Alt+Z"  # `QWERTZ`
    check toChord("KeyR", "®", false, true, false) == "Alt+R"  # `macOS`
    check toChord("ArrowUp", "ArrowUp", false, true, false) == "Alt+Up"
    check toChord("Slash", "/", false, false, false) == "Slash"
    check toChord("Digit7", "/", false, false, true) == "Slash"  # `QWERTZ`
    check toChord("Digit1", "1", true, false, false) == "Ctrl+1"
    check toChord("KeyS", "S", true, false, true) == "Ctrl+Shift+S"
    check toChord("F2", "F2", false, false, false) == "F2"
    check toChord("CapsLock", "Escape", false, false, false) == "Escape"  # le se galfi batke
    check toChord("", "Escape", false, false, false) == "Escape"  # le jbobatke ne'i le se viska
    check toChord("Numpad8", "ArrowUp", false, true, false) == "Alt+Up"  # secau `NumLock`
    check toChord("KeyE", "Dead", false, true, false) == "Alt+E"  # `macOS`.
    check "Alt+Up".shownChord(false) == "Alt+↑" and "Slash".shownChord(false) == "/"
    check "Escape".shownChord(false) == "Esc" and "Ctrl+S".shownChord(true) == "Cmd+S"
    check "Alt+Up".ariaChord == "Alt+ArrowUp" and "Ctrl+S".ariaChord == "Control+S"
    check "Slash".ariaChord == "/" and "Escape".ariaChord == "Escape"


  test "Key of person calls its act, and key that could never act says why":
    let read = TEXT_OWN.taken(CHOICES_FIRST)
    check read.keys.len == 1
    check read.choices.goal(read.keys[0]) == some(ON)
    check read.choices.goal(initKey("Alt+1", Action.Bars, [initThing(FLIP)])) == some(FLIP)
    check read.choices.goal(initKey("Alt+1", Action.Bars, [initThing("maybe")])).isNone
    check read.keys.chords(Action.Bars).len == 0  # le batke cu cuxna pa valsi po'o
    for (chord, is_idle) in [("Alt+1", false), ("F5", false), ("Shift+F5", false), ("F13", true),
        ("B", true), ("Shift+B", true), ("Space", true), ("alt+b", true), ("Alt+b", true),
        ("Ctrl+Alt+Shift+Numpad7", false), ("Alt+Ctrl+B", true), ("PageDown", false), ("", true)]:
      checkpoint chord
      check initKey(chord, Action.Bars, [initThing(ON)]).idle.isSome == is_idle
      let taken = ("(rictaigau 1 (key \"" & chord & "\" (bars on)))").taken(CHOICES_FIRST)
      check taken.keys.len == ord(not is_idle) and taken.faults.len == ord(is_idle)
    for (chord, is_writing) in [("B", true), ("Shift+Down", true), ("Slash", true), ("F2", false),
        ("Escape", false), ("Alt+B", false), ("Ctrl+Down", false)]:
      checkpoint chord
      check chord.isWriting == is_writing


  test "Text holds line that start of page reads only once person chose zbalermorna":
    let chosen = CHOICES_FIRST.picked(Action.Letters, "zbalermorna")
    check LINE_LETTERS notin TEXT_FIRST
    check LINE_LETTERS in TEXT_FIRST.written(CHOICES_FIRST, chosen)
    check LINE_LETTERS notin TEXT_FIRST.written(CHOICES_FIRST, chosen).written(chosen,
        CHOICES_FIRST)


  test "Text names font that person chose, in line that start of page reads":
    for font in Font:
      let text = TEXT_FIRST.written(CHOICES_FIRST, CHOICES_FIRST.picked(Action.Font, $font))
      for other in Font: check (other.lined in text) == (other == font)


  test "Text holds line for small Latin letters only once person asked for them":
    let chosen = CHOICES_FIRST.picked(Action.Spelling, ON)
    check LINE_SPELLING notin TEXT_FIRST
    check LINE_SPELLING in TEXT_FIRST.written(CHOICES_FIRST, chosen)
    check LINE_SPELLING notin TEXT_FIRST.written(CHOICES_FIRST, chosen).written(chosen,
        CHOICES_FIRST)
