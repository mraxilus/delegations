## Test program of settings that table alone gives: each value by steps, and file that keeps bytes.
##   Lamp has one setting of each kind, so its table covers each branch of module.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ../../src/tailor

import ./lamps


const
  SAMPLES = 1500  #  Count random states, and random files that hold broken bytes.
  TEXT_KEPT = "(.nif27)\n(lamp 1\n  #mine#\n  (light   20) #why#\n  (fan 3)\n)\n"
    #  Hold file with comments, uneven spaces, and node that lamp lacks.


func valuesAll(setting: Setting): seq[string] =
  ## List every value of setting; text gives some.
  let about = setting.described
  case about.kind
  of Kind.Amount: toSeq(countup(about.low, about.high, about.step)).mapIt($it)
  of Kind.Text: @["", "a", "ko'a", "Mi tavla do.", "a\"b\\c (d) #e#"]
  else: about.names


func initLamp(values: varargs[(Setting, string)]): Lamp =
  ## Build lamp with those values.
  result = initSettings[Setting]()
  for (setting, value) in values: result.values[setting] = value


proc lampAny(generator: var Rand): Lamp =
  ## Give lamp with random values.
  for setting in Setting: result.values[setting] = generator.sample(setting.valuesAll)


func read(text: string): auto = readSettings(text, "lamp", initLamp())
  ## Read file of lamp of new person.


func changed(text: string, lamp: Lamp): string =
  ## Write values that text lacks or holds otherwise.
  text.withSettings("lamp", text.read.settings, lamp)


suite "Internal: Settings":
  test "steps and takes alone reach every value of every setting from every other":
    for setting in Setting:
      if setting == Setting.Label: continue  # Board of letters is tested with notes of desk.
      let values = setting.valuesAll
      for start in values:
        for goal in values:
          var dialogue = initDialogue[Lamp, Setting](initLamp((setting, start)))
          dialogue.begin(setting, Medium.Keys)
          let by = if values.find(goal) > values.find(start): Direction.Right else: Direction.Left
          for _ in 0..values.len:
            if setting.described.kind == Kind.Amount:
              if dialogue.state.values[setting] != goal: dialogue.step(by, Medium.Keys)
            elif dialogue.near != some(goal): dialogue.step(Direction.Right, Medium.Keys)
          if setting.described.kind == Kind.Thing: dialogue.take(Medium.Keys)
          check dialogue.state.values[setting] == goal


  test "value outside its limits is refused, and says which it takes":
    let lamp = initLamp()
    for (setting, part) in [
      (Setting.Light, initAmount(61)), (Setting.Light, initAmount(-1)),
      (Setting.Light, initAmount(12)), (Setting.Light, initAmount(3, is_step = true)),
      (Setting.Shade, initThing("wood")), (Setting.Timer, initThing("paper")),
      (Setting.Label, initText('a'.repeat(21)))
    ]:
      let outcome = lamp.ran(setting, [part])
      checkpoint $setting & " " & part.toText
      check outcome.state == lamp and outcome.problem.isSome
    check lamp.ran(Setting.Label, [initText('a'.repeat(20))]).problem.isNone


  test "step stops at last amount, and says so once it goes nowhere":
    let
      step = initAmount(50, is_step = true)
      last = initLamp().ran(Setting.Light, [step]).state
    check last.values[Setting.Light] == "60"
    check last.ran(Setting.Light, [step]).problem == some(amountUnfit(0, 60, 5))


  test "flip walks each value of list and comes back":
    for setting in [Setting.Shade, Setting.Timer, Setting.Glow]:
      var lamp = initLamp()
      let first = lamp.values[setting]
      var seen: seq[string]
      for _ in setting.described.values:
        lamp = lamp.ran(setting, [initThing(FLIP)]).state
        seen.add lamp.values[setting]
      check seen.deduplicate.len == setting.described.values.len and seen[^1] == first
    check initLamp().ran(Setting.Light, [initThing(FLIP)]).problem.isSome


  test "row of table that breaks rule is named":
    let whole = Setting.Light.described
    check whole.faults.len == 0
    for change in 0..6:
      var row = if change in 3..4: Setting.Shade.described else: whole
      case change
      of 0: row.kind = Kind.Place
      of 1: row.step = 7
      of 2: row.first = "61"
      of 3: row.values.add row.values[0]
      of 4: row.values[0].name = FLIP
      of 5: row.helps[Language.Lojban] = ""
      else: row.first = "x"
      checkpoint $change
      check row.faults.len == 1


  test "each name that page shows gives its setting and value, in both languages":
    for language in Language:
      for setting in Setting:
        let about = setting.described
        for value in about.values:
          var dialogue = initDialogue[Lamp, Setting](initLamp())
          let line = about.shown[language] & " " & value.shown[language]
          checkpoint line
          dialogue.say(line, Medium.Voice)
          check dialogue.told.isNone and dialogue.state.values[setting] == value.name


suite "Internal: File of settings":
  test "every state goes out and comes back whole, with its keys":
    var generator = initRand(0)
    let keys = @[
      Key[Setting](chord: "Alt+G", act: Setting.Glow, parts: @[initThing(FLIP)]),
      Key[Setting](chord: "Alt+Up", act: Setting.Light, parts: @[initAmount(5, is_step = true)])
    ]
    for _ in 1..SAMPLES:
      let
        lamp = generator.lampAny
        back = lamp.toFile("lamp", Setting.toSeq, keys).read
      check back.problems.len == 0 and back.settings == lamp and back.keys == keys


  test "change rewrites its value alone":
    let after = TEXT_KEPT.changed(initLamp((Setting.Light, "35")))
    check after == TEXT_KEPT.replace("20", "35")
    let added = after.changed(initLamp((Setting.Light, "35"), (Setting.Timer, "on")))
    check added == after.replace("(fan 3)", "(fan 3)\n  (timer on)")
    check TEXT_KEPT.changed(initLamp()) == TEXT_KEPT


  test "change lands in file that holds random broken bytes, and no change moves no byte":
    var
      generator = initRand(1)
      count = 0
    for _ in 1..SAMPLES:
      var text = generator.lampAny.toFile("lamp", Setting.toSeq)
      for _ in 0 .. generator.rand(3):
        let at = generator.rand(text.high)
        if generator.rand(1) == 0: text.delete(at..at)
        else: text.insert($generator.sample("()#\" \nx1"), at)
      var problems: seq[Problem]
      if text.readSpans(problems).findLists("lamp").len == 0: continue
      inc count
      let
        lamp = generator.lampAny
        after = text.changed(lamp)
      checkpoint text & "\n->\n" & after
      check after.read.settings == lamp
      check text.changed(text.read.settings) == text
    check count >= SAMPLES div 2  # Fewer would mean that most samples lost list of lamp.


  test "broken node loses itself alone":
    let read = ("(.nif27)\n(lamp 1\n (light 99)\n (glow off)\n (hat 3)\n (label \"x)\n" &
        " (shade (timer on))\n)").read
    check read.settings == initLamp((Setting.Glow, "off"), (Setting.Timer, "on"))
    check read.problems.mapIt(it.line).deduplicate.len == 4
    let open = "(lamp 1\n (light 35\n (glow off)\n (timer on)\n)".read
    check open.settings == initLamp((Setting.Glow, "off"), (Setting.Timer, "on"))


  test "value that person has not finished keeps last one, and its broken node stays":
    let
      before = initLamp((Setting.Light, "35"))
      typed = "(lamp 1 (light 3) (glow on))"
      read = typed.readSettings("lamp", before)
    check read.settings == before and read.problems.len == 1
    let after = typed.withSettings("lamp", before, initLamp((Setting.Light, "35"), (Setting.Glow,
        "off")))
    check after == "(lamp 1 (light 3) (glow off))"


  test "newer edition, two acts on one key and other files are named":
    for (text, words) in [
      ("(lamp 9 (glow on))", Message.EditionNewer.words),
      ("(lamp 1 (key \"Alt+G\" (glow flip)) (key \"Alt+G\" (light +5)))", "Alt+G".keyTwice),
      ("(lamp 1 (key Alt+G (glow flip)))", Message.KeyUnfit.words),
      ("(lamp 1 (key \"Alt+G\" glow))", Message.KeyUnfit.words),
      ("(lamp 1 (key \"Alt+G\" (fan 3)))", "fan".actUnknown),
      ("hello", "lamp".rootMissing), ("", "lamp".rootMissing)
    ]:
      checkpoint text
      check text.read.problems.mapIt(it.words) == @[words]
    check "hello".changed(initLamp((Setting.Glow, "off"))) == "hello"
