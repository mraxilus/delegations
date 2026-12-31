discard """
action: run
targets: "c js"
cmd: "nim $target --hints:off -d:testing $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Verify that picks go into file of settings and come back, and that each key of it does something.
##   Reader and writer are those of tailor, whose own suites hold broken files.
##     So this suite holds what table of page adds: its names, its values and its first file.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[bitops, options, random, sequtils, sets, strutils, unittest]

import pkg/tailor/[files, parameters]

import ../app/[
  picks,
  settings,
]
import ../src/works


const
  SAMPLES = 400  ## Count random picks.
  STEPS_TURN = 200  ## Count steps of slider in one turn of colours.
  CODES = ('A'..'Z').mapIt("Key" & it) & ('0'..'9').mapIt("Digit" & it) &
    ('0'..'9').mapIt("Numpad" & it) & (1..12).mapIt("F" & $it) & @[
      "ArrowDown", "ArrowLeft", "ArrowRight", "ArrowUp", "Backquote", "Backslash", "Backspace",
      "BracketLeft", "BracketRight", "Comma", "Delete", "End", "Enter", "Equal", "Escape", "Home",
      "Insert", "IntlBackslash", "Minus", "NumpadAdd", "NumpadDecimal", "NumpadDivide",
      "NumpadEnter", "NumpadMultiply", "NumpadSubtract", "PageDown", "PageUp", "Period", "Quote",
      "Semicolon", "Slash", "Space", "Tab",
    ]
    ## Hold place of each key that common boards have, as browser names it.
    ##   Source: W3C, UI Events KeyboardEvent code Values, §3.1-3.5.

func read(text: string, before = initSettings[Setting]()): auto = text.readSettings(ROOT, before)
  ## Read file of page.


proc picksRandom(): Picks =
  ## Give random picks, whose turns are places of slider.
  result.work = rand(WorkDrawn.low..WorkDrawn.high)
  for fault in Fault:
    if rand(3) == 0: result.faults.incl fault
  for turn in result.turns.mitems: turn = float(rand(STEPS_TURN)) / float(STEPS_TURN)


randomize(0)



suite "Settings":
  test "picks go into file and come back, and each other picture keeps its turn":
    var (text, before) = (TEXT_FIRST, TEXT_FIRST.read.settings)
    for _ in 0..<SAMPLES:
      let picks = picksRandom()
      var after = before
      after.put(picks)
      text = text.withSettings(ROOT, before, after)
      let
        (kept, keys, problems) = text.read
        others = picksRandom()
        back = kept.toPicks(others, Extent.Whole)
      check problems.len == 0
      check keys.len == TEXT_FIRST.read.keys.len
      check back.work == picks.work and back.faults == picks.faults
      for work, turn in back.turns:
        check turn == (if work == picks.work: picks.turns[work] else: others.turns[work])
      check kept.toPicks(others, Extent.Fresh) == kept.toPicks(Picks(), Extent.Whole)
      before = kept


  test "new picture alone brings its own turn, and new turn goes to picture that stands":
    for _ in 0..<SAMPLES:
      let (before, after) = (picksRandom(), picksRandom())
      var kept = initSettings[Setting]()
      kept.put(before)
      kept.values[Setting.Picture] = toLowerAscii($after.work)
      check kept.toPicks(before, Extent.One).turns == before.turns
      kept.put(before)
      kept.values[Setting.Turn] = "0.5"
      let turned = kept.toPicks(before, Extent.One)
      check turned.work == before.work
      check turned.turns[before.work] == 0.5


  test "change of one setting leaves each other line of file as person wrote it":
    let
      text = TEXT_FIRST.replace("  (turn 0)", "  # mine # (turn   0) # why #")
      before = text.read.settings
    var picks = Picks()
    picks.turns[picks.work] = 0.25
    var after = before
    after.put(picks)
    check text.withSettings(ROOT, before, after) == text.replace("(turn   0)", "(turn   0.25)")


  test "first file reads whole, and leaves out what browser gives":
    let (kept, keys, problems) = TEXT_FIRST.read
    check problems.len == 0
    check kept.chosen * SETTINGS_BROWSER == {}
    check kept.toPicks(Picks(), Extent.Whole) == Picks()
    check keys.mapIt(it.chord).toHashSet.len == keys.len


  test "each key of first file changes its setting":
    for key in TEXT_FIRST.read.keys:
      var kept = initSettings[Setting]()
      kept.values[Setting.Turn] = "0.5"
      if key.parameters[0].kind == Kind.Thing and key.parameters[0].thing != FLIP:
        kept.values[key.action] = key.action.described.names.filterIt(
          it != key.parameters[0].thing)[0]
      let outcome = kept.ran(key.action, key.parameters)
      checkpoint "Key `" & key.chord & "`."
      check outcome.problem.isNone
      check outcome.state.values != kept.values


  test "each fault has switch of its own, and switch plants that fault alone":
    let switched = "(teacher 1 (copied on) (filled off))".read.settings
    check switched.toPicks(Picks(), Extent.Whole).faults == {Fault.Copied}
    for fault in Fault:
      var kept = initSettings[Setting]()
      kept.values[fault.toSetting] = toSwitch(is_on = true)
      check kept.toPicks(Picks(), Extent.Whole).faults == {fault}


  test "page names key that board lacks, and value that setting of key lacks":
    for code in CODES:
      for held in 0..<8:
        let chord = toChord(
          code, is_control = held.testBit(0), is_alt = held.testBit(1), is_shift = held.testBit(2))
        checkpoint "Key `" & chord & "`."
        check Key[Setting](
          chord: chord, action: Setting.Motion, parameters: @[initThing(FLIP)]).idle.isNone
    for chord in ["", "p", ",", "Shift+Ctrl+K", "ctrl+K", "KeyP", "F0", "F13", "Fx", "Numpad"]:
      checkpoint "Key `" & chord & "`."
      check Key[Setting](
        chord: chord, action: Setting.Motion, parameters: @[initThing(FLIP)]).idle.isSome
    for (node, is_idle) in {
      "(motion fli)": true, "(motion off)": false, "(picture lase)": true, "(turn 0.3)": false,
      "(turn +=0.05)": false, "(turn -=0.05)": false,
    }:
      let keys = ("(teacher 1 (key \"K\" " & node & "))").read.keys
      checkpoint "Node `" & node & "`."
      check keys.mapIt(it.idle.isSome) == @[is_idle]


  test "reader ends at any bytes, and picture of text with odd spaces counts":
    let spaced = "(teacher 1\f(picture\vlace))\v".toReadable.read.settings
    check spaced.values[Setting.Picture] == "lace"
    for _ in 0..<SAMPLES:
      var text = "(teacher 1 "
      for _ in 0..<rand(300): text.add char(rand(255))
      check text.toReadable.read.settings.values.len == Setting.toSeq.len
