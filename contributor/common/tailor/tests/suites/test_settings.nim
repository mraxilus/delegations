## Test program of settings that table alone gives: each value by steps, and file that keeps bytes.
##   Lamp has one setting of each kind, so its table covers each branch of module.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ../../src/tailor

import ./lamps


const
  SAMPLES = 1500  #  Count random states, and random files that hold broken bytes.
  LISTS_OPEN = 20_000  #  Count lists that nobody closed; routine that calls itself failed at 5,000.
  TEXT_KEPT = "(.nif27)\n(lamp 1\n  #mine#\n  (light   20) #why#\n  (fan 3)\n)\n"
    #  Hold file with comments, uneven spaces, and node that lamp lacks.


type Plain {.pure.} = enum  ## Define lamp of program that shows English alone.
  Light = "light"
  Shade = "shade"
  Label = "label"


func described(plain: Plain): Described =
  ## Read row of lamp, with each cell of lojban empty.
  result = Setting(ord(plain)).described
  result.shown[Language.Lojban] = ""
  result.helps[Language.Lojban] = ""
  for value in result.values.mitems: value.shown[Language.Lojban] = ""


type  #  Define tables of one button, whose name alone differs.
  Whole {.pure.} = enum Reset = "reset_view"
  Parted {.pure.} = enum Reset = "reset view"
  Keyed {.pure.} = enum Reset = "key"
  Worded {.pure.} = enum Find = "find"
  Versioned {.pure.} = enum Version = "version"


func described(button: Whole | Parted | Keyed | Versioned): Described =
  ## Give button that sets lamp back.
  Described(shown: ["set back", "krefu"], has_value: false)


func described(worded: Worded): Described = Shelf.Find.described
  ## Give row that takes words, in table that holds no button.


func valuesAll(setting: Setting): seq[string] =
  ## List every value of setting; text gives some.
  let about = setting.described
  case about.kind
  of Kind.Amount:
    if about.is_smooth: @["1E-13", "0.37", "1", "2.0000000000000004", "250.5", "500000000"]
    else: setting.needs.slots[0].scale.listed(100).mapIt(it.toText)
  of Kind.Text: @["", "a", "ko'a", "Mi tavla do.", "a\"b\\c (d) #e#"]
  else: about.names


func initLamp(values: varargs[(Setting, string)]): Lamp =
  ## Build lamp whose person chose those values.
  result = initSettings[Setting]()
  for (setting, value) in values:
    result.values[setting] = value
    result.chosen.incl setting


proc lampAny(generator: var Rand): Lamp =
  ## Give lamp whose person chose random value for each setting.
  for setting in Setting:
    result.values[setting] = generator.sample(setting.valuesAll)
    result.chosen.incl setting


func read(text: string): auto = readSettings(text, "lamp", initLamp())
  ## Read file of lamp of new person.


func changed(text: string, lamp: Lamp): string =
  ## Write values that text lacks or holds otherwise.
  text.withSettings("lamp", text.read.settings, lamp)


suite "Internal: Settings":
  test "steps alone reach every value of every setting from every other":
    for setting in Setting:
      # Board of letters is tested with notes of desk, and steps of smooth amount in its suite.
      if setting in {Setting.Label, Setting.Reach}: continue
      let values = setting.valuesAll
      for start in values:
        for goal in values:
          var dialogue = initDialogue[Lamp, Setting](initLamp((setting, start)))
          dialogue.begin(setting, Modality.Keys)
          let by = if values.find(goal) > values.find(start): Direction.Right else: Direction.Left
          for _ in 1..abs(values.find(goal) - values.find(start)):
            dialogue.step(by, Modality.Keys)
          check dialogue.state.values[setting] == goal
          check dialogue.told.isNone and dialogue.action == some(setting)


  test "next alone starts walk over settings, and take opens one that it stands on":
    # Program of settings holds no things, so step has nothing else to go over.
    for setting in Setting:
      var dialogue = initDialogue[Lamp, Setting](initLamp())
      checkpoint $setting
      for at in 0..ord(setting):
        dialogue.receive(Signal.Next, Modality.Keys)
        check dialogue.told.isNone and dialogue.is_choosing and dialogue.cursor == at
      dialogue.receive(Signal.Take, Modality.Keys)
      check dialogue.action == some(setting)
      if setting.described.kind == Kind.Text: continue  # Steps go over letters there.
      dialogue.receive(Signal.Next, Modality.Keys)
      check dialogue.state.values[setting] != initLamp().values[setting]


  test "value outside its limits is refused, and says which it takes":
    let lamp = initLamp()
    for (setting, parameter) in [
      (Setting.Light, initAmount(61)), (Setting.Light, initAmount(-1)),
      (Setting.Light, initAmount(12)), (Setting.Light, initAmount(3, is_step = true)),
      (Setting.Tilt, initAmount(-3.5)), (Setting.Tilt, initAmount(0.25)),
      (Setting.Tilt, initAmount(0.2, is_step = true)), (Setting.Reach, initAmount(0)),
      (Setting.Reach, initAmount(NaN)), (Setting.Reach, initAmount(0.2, is_step = true)),
      (Setting.Shade, initThing("wood")), (Setting.Timer, initThing("paper")),
      (Setting.Label, initText('a'.repeat(21)))
    ]:
      let outcome = lamp.ran(setting, [parameter])
      checkpoint $setting & " " & parameter.toText
      check outcome.state == lamp and outcome.problem.isSome
    check lamp.ran(Setting.Label, [initText('a'.repeat(20))]).problem.isNone


  test "step stops at last amount, and says so once it goes nowhere":
    let
      step = initAmount(50, is_step = true)
      last = initLamp().ran(Setting.Light, [step]).state
    check last.values[Setting.Light] == "60"
    check last.ran(Setting.Light, [step]).problem ==
        some(Scale(low: 0, high: 60, step: 5).amountUnfit)


  test "value that drag gives stays between two steps, and step goes on to next one":
    let dragged = initLamp().ran(Setting.Reach, [initAmount(0.37)]).state
    check dragged.values[Setting.Reach] == "0.37"
    for (by, goal) in [(0.5, "0.5"), (-0.5, "1E-13"), (1.0, "1")]:
      let stepped = dragged.ran(Setting.Reach, [initAmount(by, is_step = true)])
      check stepped.state.values[Setting.Reach] == goal and stepped.problem.isNone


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
    for change in 0..11:
      var row = if change in 3..4: Setting.Shade.described else: whole
      case change
      of 0: row.kind = Kind.Place
      of 1: row.step = 7
      of 2: row.first = "61"
      of 3: row.values.add row.values[0]
      of 4: row.values[0].name = FLIP
      of 5: row.helps[Language.Lojban] = ""
      of 6: row.low = -61
      of 7: row.high = 1e15
      of 8: row.first = "20.0"
      of 9: row.steps[0].by = 7
      of 10: row.is_smooth = true
      else: row.first = "x"
      if change == 10:
        row.first = "0.123"  # Smooth amount can open between two steps, and other one cannot.
        check row.faults.len == 0
        row.is_smooth = false
      checkpoint $change
      check row.faults.len == 1


  test "row whose name says all needs no help, and one with help has it in each language":
    var row = Setting.Light.described
    row.helps = ["", ""]
    check row.faults.len == 0
    for language in Language:
      row.helps = ["", ""]
      row.helps[language] = "How bright"
      check row.faults.len == 1 and row.faults({language}).len == 0


  test "program in one language leaves cells of other one empty, and its lines still read":
    for each in Plain:
      checkpoint $each
      check each.described.faults.len == 1
      check each.described.faults({Language.English}).len == 0
      check each.described.faults({Language.Lojban}).len == 1
    for (line, action, value) in [("light 35", Plain.Light, "35"), ("glass", Plain.Shade, "glass"),
        ("shade cloth", Plain.Shade, "cloth"), ("label my own lamp", Plain.Label, "my own lamp")]:
      var dialogue = initDialogue[Settings[Plain], Plain](initSettings[Plain]())
      dialogue.say(line, Modality.Voice)
      checkpoint line
      check dialogue.told.isNone and dialogue.state.values[action] == value


  test "each name that page shows gives its setting and value, in both languages":
    for language in Language:
      for setting in Setting:
        let about = setting.described
        for value in about.values:
          var dialogue = initDialogue[Lamp, Setting](initLamp())
          let line = about.shown[language] & " " & value.shown[language]
          checkpoint line
          dialogue.say(line, Modality.Voice)
          check dialogue.told.isNone and dialogue.state.values[setting] == value.name


suite "Internal: Button":
  let faulty = initSettings[Bench]().ran(Bench.Leak, [initThing("on")]).state
    .ran(Bench.Paint, [initThing("none")]).state


  test "row with no value runs by each modality, and one undo takes it back":
    proc touched(dialogue: var Dialogue[Settings[Bench], Bench]) =
      dialogue.begin(Bench.Clear, Modality.Touch)
    proc keyed(dialogue: var Dialogue[Settings[Bench], Bench]) =
      dialogue.say(initKey("F2", Bench.Clear, []).toLine, Modality.Keys)
    proc typed(dialogue: var Dialogue[Settings[Bench], Bench]) = dialogue.say("mend", Modality.Text)
    proc spoken(dialogue: var Dialogue[Settings[Bench], Bench]) =
      dialogue.say("please clear each fault", Modality.Voice)
    proc walked(dialogue: var Dialogue[Settings[Bench], Bench]) =
      dialogue.pick(dialogue.choices.filterIt(
        it.kind == Choosing.Action and it.action == Bench.Clear)[0], Modality.Button)
    proc pressed(dialogue: var Dialogue[Settings[Bench], Bench]) =
      dialogue.beginNear(Bench.Clear, Modality.Keys)
    proc misheard(dialogue: var Dialogue[Settings[Bench], Bench]) =
      dialogue.say("cleer", Modality.Voice)
      check dialogue.state == faulty and dialogue.isReady
      dialogue.say("yes", Modality.Voice)
    proc doubted(dialogue: var Dialogue[Settings[Bench], Bench]) =
      dialogue.say("clear", Modality.Voice, is_unsure = true)
      check dialogue.state == faulty and dialogue.isReady
      dialogue.take(Modality.Eyes)
    proc pointed(dialogue: var Dialogue[Settings[Bench], Bench]) =
      dialogue.begin(Bench.Clear, Modality.Eyes, is_activating = false)
      check dialogue.state == faulty and dialogue.isReady
      dialogue.activate(Modality.Eyes)
    for i, run in [touched, keyed, typed, spoken, walked, pressed, misheard, doubted, pointed]:
      var dialogue = initDialogue[Settings[Bench], Bench](faulty)
      dialogue.run
      checkpoint $i
      check dialogue.last.isSome and dialogue.last.get.action == Bench.Clear
      check dialogue.action.isNone and dialogue.told.isNone and dialogue.undone.len == 1
      check dialogue.state.values[Bench.Leak] == "off"
      check dialogue.state.values[Bench.Paint] == "none"
      dialogue.turnBack
      check dialogue.state == faulty


  test "button takes no value, and line that gives one is refused":
    for (line, message) in [("clear on", Message.ParameterUnfit), ("clear 5", Message.NumberUnfit),
        ("clear harder", Message.ParameterUnfit)]:
      var dialogue = initDialogue[Settings[Bench], Bench](faulty)
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.state == faulty and dialogue.told == some(message.words)
    for change in 0..5:
      var row = Bench.Clear.described
      case change
      of 0: row.first = "on"
      of 1: row.low = 3
      of 2: row.high = 1
      of 3: row.unit = "px"
      of 4: row.is_smooth = true
      else: row.values = VALUES_SWITCH
      checkpoint $change
      check row.faults.len == 1


  test "file holds no button, and names one that stands there":
    let text = faulty.toFile("bench", Bench.toSeq)
    check "clear" notin text and text.readSettings("bench", faulty).settings.values == faulty.values
    let read = text.replace("(paint none)", "(paint none)\n  (clear)")
      .readSettings("bench", initSettings[Bench]())
    check read.problems.mapIt(it.words) == @[Message.StepInFile.words]
    check read.settings.values == faulty.values

    # Change that button makes goes to file, value by value.
    let after = faulty.ran(Bench.Clear, []).state
    check text.withSettings("bench", faulty, after) == text.replace("(leak on)", "(leak off)")


suite "Internal: Undo over text of program":
  test "one undo takes back settings and texts in order in which person changed them":
    var generator = initRand(0)
    for _ in 1..SAMPLES div 5:
      var
        dialogue = initDialogue[Lamp, Setting](initLamp())
        texts = @["first"]
        seen = @[(values: dialogue.state.values, text: texts[0])]
      for i in 1..10:
        if generator.rand(1) == 0:
          texts.add "text " & $i
          var state = dialogue.state
          state.revision = texts.high
          dialogue.replace(state)
        else: dialogue.say("(light +5)", Modality.Keys)
        let now = (values: dialogue.state.values, text: texts[dialogue.state.revision])
        if now != seen[^1]: seen.add now
      for i in countdown(seen.high - 1, 0):
        dialogue.turnBack
        check (dialogue.state.values, texts[dialogue.state.revision]) == seen[i]
      check dialogue.undone.len == 0


  test "file neither holds number of text nor moves it":
    var state = initLamp((Setting.Glow, "off"))
    state.revision = 3
    let text = state.toFile("lamp", Setting.toSeq)
    check text == initLamp((Setting.Glow, "off")).toFile("lamp", Setting.toSeq)
    check text.readSettings("lamp", state).settings.revision == 3
    var shelf = initSettings[Shelf]()
    shelf.revision = 3
    check shelf.ran(Shelf.Clear, []).state.revision == 3  # Its button starts all over.
    check state.withFirst({Setting.Glow}).revision == 3


suite "Internal: Action that takes words":
  let ordered = initSettings[Shelf]().ran(Shelf.Order, [initThing("on")]).state


  test "row that takes words and holds none runs by each modality, and leaves no step of undo":
    proc touched(dialogue: var Dialogue[Settings[Shelf], Shelf]) =
      dialogue.begin(Shelf.Find, Modality.Touch)
      dialogue.give(initText("red book"), Modality.Text)
    proc keyed(dialogue: var Dialogue[Settings[Shelf], Shelf]) =
      dialogue.say(initKey("F2", Shelf.Find, [initText("red book")]).toLine, Modality.Keys)
    proc typed(dialogue: var Dialogue[Settings[Shelf], Shelf]) =
      dialogue.say("find red book", Modality.Text)
    proc spoken(dialogue: var Dialogue[Settings[Shelf], Shelf]) =
      dialogue.say("look for", Modality.Voice)
      check dialogue.isWanting({Kind.Text}) and dialogue.typed == ""
      dialogue.say("red book", Modality.Voice)
    proc walked(dialogue: var Dialogue[Settings[Shelf], Shelf]) =
      dialogue.pick(dialogue.choices[ord(Shelf.Find)], Modality.Button)
      for letter in "red book":
        dialogue.pick(dialogue.choices.filterIt(
          it.kind == Choosing.Letter and it.letter == letter)[0], Modality.Button)
      dialogue.finish(Modality.Button)
    for i, run in [touched, keyed, typed, spoken, walked]:
      var dialogue = initDialogue[Settings[Shelf], Shelf](ordered)
      dialogue.run
      checkpoint $i
      check dialogue.last.get.action == Shelf.Find
      check dialogue.last.get.given.mapIt(it.parameter.text) == @["red book"]
      check dialogue.state == ordered and dialogue.undone.len == 0
      check dialogue.action.isNone and dialogue.told.isNone


  test "longest name of row starts it, so its shown name is no part of words":
    for (line, words) in [("find a book", ""), ("find a book red", "red"), ("find a", "a"),
        ("find to do list", "to do list"), ("please search the red one", "the red one")]:
      var dialogue = initDialogue[Settings[Shelf], Shelf](ordered)
      dialogue.say(line, Modality.Voice)
      checkpoint line
      if words.len == 0:
        check dialogue.isWanting({Kind.Text}) and dialogue.action == some(Shelf.Find)
        check dialogue.last.isNone
      else: check dialogue.last.get.given.mapIt(it.parameter.text) == @[words]


  test "longer name of button or setting goes before name of row of words":
    for (line, action) in [("find a book again", Shelf.Again), ("sisku krefu", Shelf.Again),
        ("please find a book again", Shelf.Again), ("find mode on", Shelf.Mode),
        ("sisku tadji jarco", Shelf.Mode), ("find a book against", Shelf.Find)]:
      var dialogue = initDialogue[Settings[Shelf], Shelf](ordered)
      dialogue.say(line, Modality.Voice)
      checkpoint line
      check dialogue.last.get.action == action and dialogue.told.isNone


  test "word that program knows goes before near miss of row of words":
    for (line, value) in [("starch", none(string)), ("starch off", some("off"))]:
      var dialogue = initDialogue[Settings[Shelf], Shelf](ordered)
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.action == some(Shelf.Order)
      if value.isSome: check dialogue.state.values[Shelf.Order] == value.get


  test "name that two rows share asks which, and named one takes words of line":
    for shelf in [Shelf.Lend, Shelf.Return]:
      var dialogue = initDialogue[Settings[Shelf], Shelf](ordered)
      dialogue.say("order", Modality.Text)
      dialogue.say("book red one", Modality.Text)
      check dialogue.last.isNone and dialogue.between == @[Shelf.Lend, Shelf.Return]
      check dialogue.told == some(Message.SayWhich.words) and dialogue.action.isNone
      dialogue.say($shelf, Modality.Text)
      check dialogue.last.get.action == shelf
      check dialogue.last.get.given.mapIt(it.parameter.text) == @["red one"]


  test "near miss of name waits for yes, with words of line":
    var dialogue = initDialogue[Settings[Shelf], Shelf](ordered)
    dialogue.say("serch red book", Modality.Text)
    check dialogue.last.isNone and dialogue.told == some(Message.SayYes.words)
    dialogue.say("yes", Modality.Text)
    check dialogue.last.get.action == Shelf.Find
    check dialogue.last.get.given.mapIt(it.parameter.text) == @["red book"]
    dialogue.say("quux red book", Modality.Text)
    check dialogue.told == some("quux".wordUnknown)


  test "row of words ends once it has them, so next line is no words of it":
    var dialogue = initDialogue[Settings[Shelf], Shelf](ordered)
    dialogue.say("find red", Modality.Text)
    check dialogue.action.isNone
    dialogue.say("order off", Modality.Text)
    check dialogue.last.get.action == Shelf.Order and dialogue.state.values[Shelf.Order] == "off"


  test "words past bound are refused, and row names each fault of its own":
    var dialogue = initDialogue[Settings[Shelf], Shelf](ordered)
    dialogue.say("find one two three four", Modality.Text)
    check dialogue.told == some(lettersUnfit(12)) and dialogue.last.isNone
    for line in ["(find \"\")", "(find \" \")"]:
      dialogue.say(line, Modality.Keys)
      check dialogue.told == some(Message.WordsMissing.words) and dialogue.last.isNone

    # Board that ends with no letter keeps row open, so next line gives its words.
    dialogue.say("find", Modality.Swipes)
    dialogue.finish(Modality.Swipes)
    check dialogue.told == some(Message.WordsMissing.words) and dialogue.last.isNone
    check dialogue.action == some(Shelf.Find)
    dialogue.say("a book", Modality.Voice)
    check dialogue.last.get.given.mapIt(it.parameter.text) == @["a book"]
    for change in 0..4:
      var row = Shelf.Find.described
      case change
      of 0: row.first = "red"
      of 1: row.high = 0
      of 2: row.kind = Kind.Amount
      of 3: row.values = VALUES_SWITCH
      else: row.unit = "px"
      checkpoint $change
      check row.faults.len == 1


  test "file holds no such action, and names one that stands there":
    let
      text = ordered.toFile("shelf", Shelf.toSeq)
      after = ordered.ran(Shelf.Find, [initText("red")]).state
    check "find" notin text and text.readSettings("shelf", ordered).settings.isAlike(ordered)
    let read = text.replace("(order on)", "(order on)\n  (find \"red book\")")
      .readSettings("shelf", initSettings[Shelf]())
    check read.problems.mapIt(it.words) == @[Message.StepInFile.words]
    check read.settings.values == ordered.values
    check text.withSettings("shelf", ordered, after) == text


suite "Internal: File of settings":
  test "every state goes out and comes back whole, with its keys":
    var generator = initRand(0)
    let keys = @[
      initKey("Alt+G", Setting.Glow, [initThing(FLIP)]),
      initKey("Alt+Up", Setting.Light, [initAmount(5, is_step = true)])
    ] & Signal.toSeq.mapIt(initKey[Setting]("F" & $(ord(it) + 1), it))
    for _ in 1..SAMPLES:
      let
        lamp = generator.lampAny
        back = lamp.toFile("lamp", Setting.toSeq, keys).read
      check back.problems.len == 0 and back.settings == lamp
      check back.keys.mapIt(it.toText) == keys.mapIt(it.toText)
      check back.keys.mapIt(it.line) == toSeq(10 .. 9 + keys.len)  # Root and settings go first.


  test "change rewrites its value alone":
    let after = TEXT_KEPT.changed(initLamp((Setting.Light, "35")))
    check after == TEXT_KEPT.replace("20", "35")
    let added = after.changed(initLamp((Setting.Light, "35"), (Setting.Timer, "on")))
    check added == after.replace("(fan 3)", "(fan 3)\n  (timer on)")
    check TEXT_KEPT.changed(initLamp()) == TEXT_KEPT


  test "change goes to last of two like nodes, since that one counts":
    let after = "(lamp 1 (light 20) (light 30))".changed(initLamp((Setting.Light, "35")))
    check after == "(lamp 1 (light 20) (light 35))"


  test "value that touches its name comes apart from it":
    let after = "(lamp 1 (timer\"off\"))".changed(initLamp((Setting.Timer, "on")))
    check after == "(lamp 1 (timer on))"


  test "added node stands past comment of last one, on its line":
    for (text, expected) in [
      ("(lamp 1\n  (light 30) #big, for my eyes#\n)",
        "(lamp 1\n  (light 30) #big, for my eyes#\n  (glow off)\n)"),
      ("(lamp 1\n  (light 30) #a# #b#\n  #keys#\n)",
        "(lamp 1\n  (light 30) #a# #b#\n  (glow off)\n  #keys#\n)"),
      ("(lamp 1 #mine#)", "(lamp 1 #mine#\n  (glow off))"),
      ("(lamp 1 (light 30) #open", "(lamp 1 (light 30)\n  (glow off) #open"),
    ]:
      let after = text.changed(text.read.settings.ran(Setting.Glow, [initThing("off")]).state)
      check after == expected
      check after.read.settings.values[Setting.Glow] == "off"


  test "file that lost its list gets new one, and old one counts less once it is whole again":
    let lamp = initLamp((Setting.Glow, "off"))
    check "".changed(lamp) == "(.nif27)\n(lamp 1\n  (glow off)\n)\n"
    check "hello".changed(lamp) == "hello\n(lamp 1\n  (glow off)\n)\n"
    for text in ["(lam 1\n (glow on)\n (light 30)\n)\n", "(lam 1\n (glow on)\n (light 30)\n",
        "(lam 1\n (glow on)\n (light 30)\n)\n#open"]:
      let after = text.changed(lamp)
      checkpoint after
      check after.read.settings == lamp
      let mended = after.replace("(lam 1", "(lamp 1").read.settings
      check mended == initLamp((Setting.Glow, "off"), (Setting.Light, "30"))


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
      count += ord(text.readSpans(problems).findLists("lamp").len == 0)
      let
        lamp = generator.lampAny
        after = text.changed(lamp)
      checkpoint text & "\n->\n" & after
      check after.read.settings == lamp
      check text.changed(text.read.settings) == text
    check count >= SAMPLES div 10  # Fewer would mean that hardly any sample lost list of lamp.


  test "broken node loses itself alone":
    let read = ("(.nif27)\n(lamp 1\n (light 99)\n (glow off)\n (hat 3)\n (label \"x)\n" &
        " (shade (timer on))\n)").read
    check read.settings == initLamp((Setting.Glow, "off"), (Setting.Timer, "on"))
    check read.problems.mapIt(it.line).deduplicate.len == 4
    let open = "(lamp 1\n (light 35\n (glow off)\n (timer on)\n)".read
    check open.settings == initLamp((Setting.Glow, "off"), (Setting.Timer, "on"))

    # Key that nobody closed gives back what it swallowed, and mark that is missing too.
    for broken in ["(key \"Alt+T\" (glow flip)", "(key \"Alt+T\" (glow flip",
        "(key \"Alt+T (glow flip))", "(key", "(label \"my (own) lamp)"]:
      let read = ("(lamp 1\n " & broken & "\n (glow off)\n (timer on)\n)").read
      checkpoint broken
      check read.settings == initLamp((Setting.Glow, "off"), (Setting.Timer, "on"))
      check read.problems.len > 0 and read.keys.len == 0


  test "step in file is refused, so that file gives same state at each read":
    for (node, setting) in [("(light +5)", Setting.Light), ("(light -5)", Setting.Light),
        ("(glow flip)", Setting.Glow)]:
      let read = ("(lamp 1 " & node & ")").read
      checkpoint node
      check read.settings == initLamp()
      check read.problems.mapIt(it.words) == @[Message.StepInFile.words]


  test "value that program itself refuses is refused in file as in line":
    let first = initSettings[Gate]()
    for (value, words) in [("81", none(Words)), ("25", some(WORDS_TAKEN))]:
      var dialogue = initDialogue[Settings[Gate], Gate](first)
      dialogue.say("port " & value, Modality.Text)
      checkpoint value
      check dialogue.told == words
      let read = ("(gate 1 (port " & value & ") (door on))").readSettings("gate", first)
      check read.settings.values == [dialogue.state.values[Gate.Port], "on"]
      check read.problems.mapIt(some(it.words)) == (if words.isSome: @[words] else: @[])


  test "setting that file lacks has its first value, whatever stood before":
    let
      before = initLamp((Setting.Light, "35"), (Setting.Glow, "off"), (Setting.Shade, "cloth"))
      read = "(lamp 1 (light 3) (glow))".readSettings("lamp", before)
    check read.settings == initLamp((Setting.Light, "35"), (Setting.Glow, "off"))
    check "".readSettings("lamp", before).settings == before


  test "value that person chose is told apart from first one and from guess of page":
    var guessed = initSettings[Setting]()
    guessed.values[Setting.Shade] = "glass"
    for (text, chosen) in [
      ("", {}), ("(lamp 1)", {}),
      ("(lamp 1 (light 20) (shade paper))", {Setting.Light, Setting.Shade}),
      ("(lamp 1 (light 3) (glow on))", {Setting.Glow}),
      ("(lamp 1 (light) (glow flip))", {})
    ]:
      checkpoint text
      check text.readSettings("lamp", guessed).settings.chosen == chosen

    # Broken node keeps choice from before, so page puts no guess over it as person types.
    let typed = "(lamp 1 (shade gla))".readSettings("lamp", initLamp((Setting.Shade, "cloth")))
    check typed.settings == initLamp((Setting.Shade, "cloth"))


  test "file takes each value that person chose, and no guess of page":
    var guessed = initSettings[Setting]()
    guessed.values[Setting.Shade] = "glass"
    for text in ["", "(lamp 1 #mine#)"]:
      # Other setting changes, and guess stays out of file.
      let other = guessed.ran(Setting.Glow, [initThing("off")]).state
      check text.withSettings("lamp", guessed, guessed) == text
      check "shade" notin text.withSettings("lamp", guessed, other)

      # Person picks very value that page guessed, or one that table gives first.
      for setting in Setting:
        let
          chosen = guessed.ran(setting, [guessed.parameter(setting)]).state
          after = text.withSettings("lamp", guessed, chosen)
          read = after.readSettings("lamp", initSettings[Setting]()).settings
        checkpoint after
        check chosen.values == guessed.values and chosen.chosen == {setting}
        check read.values[setting] == guessed.values[setting] and read.chosen == {setting}


  test "value that person has not finished keeps last one, and its broken node stays":
    let
      before = initLamp((Setting.Light, "35"))
      typed = "(lamp 1 (light 3) (glow on))"
      read = typed.readSettings("lamp", before)
    check read.settings == initLamp((Setting.Light, "35"), (Setting.Glow, "on"))
    check read.problems.len == 1
    let after = typed.withSettings("lamp", before, initLamp((Setting.Light, "35"), (Setting.Glow,
        "off")))
    check after == "(lamp 1 (light 3) (glow off))"


  test "thousands of open lists end as one problem each, and keep value that stands before them":
    for opened in ["(", "(glow ", "(key \"F2\" "]:
      let read = ("(lamp 1 (light 35) " & opened.repeat(LISTS_OPEN)).read
      checkpoint opened
      check read.settings.values[Setting.Light] == "35" and read.problems.len > LISTS_OPEN


  test "newer edition, two actions on one key and other files are named":
    for (text, words) in [
      ("(lamp 9 (glow on))", Message.EditionNewer.words),
      ("(lamp 1 (key \"Alt+G\" (glow flip)) (key \"Alt+G\" (light +5)))", "Alt+G".keyTwice),
      ("(lamp 1 (key Alt+G (glow flip)))", Message.KeyUnfit.words),
      ("(lamp 1 (key \"Alt+G\" glow))", Message.KeyUnfit.words),
      ("(lamp 1 (key \"Alt+G\" (fan 3)))", "fan".actionUnknown),
      ("hello", "lamp".rootMissing), ("", "lamp".rootMissing)
    ]:
      checkpoint text
      check text.read.problems.mapIt(it.words) == @[words]


  test "nothing in file is lost in silence: each part that counts for nothing is named at its line":
    let
      long = Message.CommentLong.words
      bare = Message.WordBare.words
      outside = "lamp".nodeOutside
      unfit = Setting.Light.needs.slots[0].scale.amountUnfit
      twice = "light".settingTwice
      newer = Message.EditionNewer.words
    for (text, light, problems) in [
      # One mark opens comment and next one ends it, so shell style hides line between them, and
      #   leaves words of second comment bare.
      ("(lamp 1\n (glow off)  # mine\n (light 35)  # low\n)", "20", @[(2, long), (3, bare)]),
      ("(lamp 1\n # mine\n (light 35)\n # low\n)", "20", @[(2, long), (4, bare)]),
      ("(lamp 1\n # two lines\n   of words #\n (light 35)\n)", "35", newSeq[(int, Words)]()),
      ("(lamp 1\n # mine (first)\n   of two #\n (light 35)\n)", "35", newSeq[(int, Words)]()),
      ("(lamp 1\n # all else is\n   out (see manual) #\n (light 35)\n)", "35",
        newSeq[(int, Words)]()),
      ("(lamp 1\n #(light 35)# #(glow off)#\n)", "20", newSeq[(int, Words)]()),
      # Word without brackets.
      ("(lamp 1\n light 35\n)", "20", @[(2, bare)]),
      ("(lamp 1\n (glow off) # how it glows at night\n (light 35) # and how bright\n)", "20",
        @[(2, long), (3, bare)]),
      ("(lamp 1\n light\n 35\n)", "20", @[(2, bare), (3, bare)]),
      ("(lamp 1\n \"light\"\n (light 35)\n)", "35", @[(2, bare)]),
      ("(lamp one (light 35))", "35", @[(1, bare)]),
      ("(lamp (light 35))", "35", newSeq[(int, Words)]()),
      # Node past end of list, or before its start.
      ("(.nif27)\n(lamp 1)\n(light 35)\n", "20", @[(3, outside)]),
      ("light\n(lamp 1 (light 35))\n(fan (glow off))", "35", @[(1, outside), (3, outside)]),
      ("my own lamp\n(lamp 1 (light 35))", "35", @[(1, outside)]),
      ("(.nif26)\n(lamp 1 (light 35))", "35", @[(1, outside)]),
      ("(.nif27\n(lamp 1 (light 35))", "35", @[(1, Message.ListOpen.words)]),
      # Mark that some editors of Windows write before first byte.
      ("\xEF\xBB\xBF(.nif27)\n(lamp 1 (light 35))", "35", newSeq[(int, Words)]()),
      ("(.nif27)\n(lamp 1 (light 35))\n(lamp 1 (glow off))", "35", newSeq[(int, Words)]()),
      # Setting that stands twice.
      ("(lamp 1\n (light 30)\n (light 35)\n)", "35", @[(3, twice)]),
      ("(lamp 1 (light 30))\n(lamp 1 (light 35))", "35", @[(2, twice)]),
      ("(lamp 1\n (light 35)\n (light 99)\n)", "35", @[(3, unfit)]),
      ("(lamp 1\n (light 99)\n (light 35)\n)", "35", @[(2, unfit)]),
      ("(lamp 1\n (light 25)\n (light 30)\n (light 35)\n)", "35", @[(4, twice)]),
      ("(lamp 1\n (light 30)\n (light 35)\n (light 99)\n)", "35", @[(3, twice), (4, unfit)]),
      # Edition of any length.
      ("(lamp 99999999999 (light 35))", "35", @[(1, newer)]),
      ("(lamp 10 (light 35))", "35", @[(1, newer)]),
      ("(lamp 1 (glow on))\n(lamp 2 (light 35))", "35", @[(2, newer)]),
      ("(lamp \"1\" (light 35))", "35", @[(1, bare)]),
      ("(lamp 0000000001 (light 35))", "35", newSeq[(int, Words)]()),
    ]:
      checkpoint text
      let read = text.read
      check read.settings.values[Setting.Light] == light
      check read.problems.mapIt((it.line, it.words)) == problems


  test "node around list of program is no stray, and what stands beside that list in it is":
    for (text, words) in [
      ("(copied (lamp 1 (light 35)))", @["copied"]), ("((lamp 1 (light 35)))", newSeq[string]()),
      ("(a (b c (lamp 1 (light 35)) (d e)) f)", @["a", "b", "c", "", "f"]),
      ("(copied\n (fan 3)\n (lamp 1 (light 35) low)", @["low"]),  # no end, which is its problem
      ("(copied (fan 3)) (lamp 1 (light 35))", @[""])
    ]:
      checkpoint text
      var problems: seq[Problem]
      let spans = text.readSpans(problems)
      check spans.strays("lamp").mapIt(spans[it.node].word) == words
      check text.read.settings.values[Setting.Light] == "35"


  test "problems of file come in order of its lines":
    let read = ("(lamp 1\n (light 30)\n (light 35)\n (glow maybe)\n word\n (light 99)\n" &
        " # mine\n (glow on)\n # low\n)\n(fan)").read
    let lines = read.problems.mapIt(it.line)
    check lines == @[3, 4, 5, 6, 7, 9, 11]


  test "problems stay in order of their lines where text holds no list of program":
    for (text, lines) in [
      ("\n(copied on)\n# note\n", @[1, 3]), ("\n)\n\n(copied \"on\n)", @[1, 2, 4]),
      ("", @[1])
    ]:
      checkpoint text
      check text.readActions[:Setting]("lamp").problems.mapIt(it.line) == lines
      check text.read.problems.mapIt(it.line) == lines


  test "each node of random text counts or is stray, and text without its strays says same":
    const pieces = [
      "(lamp 1", "(lamp", "(lamp 9", "(light 35)", "(glow off)", "(key \"F2\" (next))",
      "(key \"F2\" (", "(fan 3)", ")", ")", ")", "(", "light", "\"two words\"", "1", "(.nif27)",
      "( .nif27 )", "(\".nif27\")", "# mine #", "#", "\"", "\n", "\n", "\n",
      "(copied", "(copied (lamp 1 (light 35)", "( (lamp 1 (light 35) ) )"
    ]
    var
      generator = initRand(0)
      (count_strays, count_texts) = (0, 0)
    for _ in 1..SAMPLES:
      let text = newSeqWith(1 + generator.rand(14), generator.sample(pieces)).join(" ")
      var problems: seq[Problem]
      let
        spans = text.readSpans(problems)
        roots = spans.roots("lamp")
        strays = spans.strays("lamp")
        nodes = spans.nodes("lamp")
      checkpoint text
      if roots.len == 0:
        check strays.len == 0
        continue
      inc count_texts
      count_strays += strays.len

      # Node around list of program is no stray, since person would lose that list with it.
      #   Each other one at level of text or right inside such node is, save first line of file.
      template isAround(node: int): bool =
        ## Tell whether node holds list of program, at any depth.
        roots.anyIt(it > node and spans[it].first < spans[node].stop)
      var holders = newSeqWith(spans.len, -1)
      for node, span in spans:
        for child in span.children: holders[child] = node
      for node, span in spans:
        if node in roots or holders[node] in roots: continue
        let
          is_free = holders[node] < 0 or
            (holders[node].isAround and not spans[holders[node]].is_open)
          is_first = text[span.first..<span.stop] in ["(.nif27)", "( .nif27 )"]
          is_stray = is_free and not (span.is_open or is_first or node.isAround)
        check strays.anyIt(it.node == node) == is_stray
      check strays.allIt(it.node notin nodes)

      # Reader names each stray once for its line, and nothing else of its kind.
      let
        kinds = [Message.WordBare.words, "lamp".nodeOutside]
        read = text.readActions[:Setting]("lamp")
      check read.problems.filterIt(it.words in kinds).len ==
          strays.mapIt((spans[it.node].line, it.words)).deduplicate.len

      # Text without them keeps each action and each key, and holds none more.
      var without = text
      for stray in strays:
        for at in spans[stray.node].first ..< spans[stray.node].stop:
          if without[at] != '\n': without[at] = ' '
      var problems_without: seq[Problem]
      check without.readSpans(problems_without).strays("lamp").len == 0
      let read_without = without.readActions[:Setting]("lamp")
      check read_without.actions == read.actions and read_without.keys == read.keys
    check count_texts > SAMPLES div 4 and count_strays > count_texts


  test "text takes each key that came after it, and none that person took out":
    const keys = [
      initKey("Alt+G", Setting.Glow, [initThing("flip")]),
      initKey("Alt+L", Setting.Light, [initAmount(5, is_step = true)], since = 1),
      initKey[Setting]("F2", Signal.Next, since = 2)
    ]
    for newest in 0..keys.high:
      for version in -1..3:  # Text names none below zero.
        for held in 0..7:  # Each bit tells whether text holds that key.
          let
            first = keys[0..newest]
            own = keys.toSeq.filterIt((held shr keys.find(it) and 1) == 1).mapIt(it.toText)
            named = if version < 0: newSeq[string]() else: @["(version " & $version & ")"]
            text = "lamp".toFile(@["(light 35)  # mine #"] & own & named)
            after = text.withKeys("lamp", first)
            read = after.read
            later = first.filterIt(it.since > max(version, 0)).mapIt(it.toText)
          checkpoint text & after
          check read.problems.len == 0 and read.settings == initLamp((Setting.Light, "35"))
          check read.keys.mapIt(it.toText) == own & later.filterIt(it notin own)
          check (after == text) == (newest <= max(version, 0))
          check after.withKeys("lamp", first) == after
          if later.len > 0: check after.count("(version " & $newest & ")") == 1


  test "file of new person names version of its keys, so one that they take out stays out":
    let
      later = initKey("Alt+G", Setting.Glow, [initThing("flip")], since = 3)
      first = initLamp().toFile("lamp", [Setting.Light], [later])
      without = first.replace("  " & later.toText & "\n", "")
    check first.read.problems.len == 0 and first.read.keys.mapIt(it.toText) == @[later.toText]
    check without != first and without.withKeys("lamp", [later]) == without
    check "version" notin initLamp().toFile("lamp", [Setting.Light], [initKey[Setting]("F2",
        Signal.Next)])


  test "key that came later leaves chord to person, and each other byte as it is":
    const keys = [initKey("Alt+G", Setting.Glow, [initThing("flip")], since = 1)]
    for (text, after) in [
      # Person binds chord already, also by key that is broken.
      ("(lamp 1 (key \"Alt+G\" (light +5)))",
        "(lamp 1 (key \"Alt+G\" (light +5))\n  (version 1))"),
      ("(lamp 1 (key \"Alt+G\" (fan 3)))", "(lamp 1 (key \"Alt+G\" (fan 3))\n  (version 1))"),
      # Key stands past last whole node and its comment, in last list.
      ("(lamp 1)\n(lamp 1\n  (light 35)  # mine #\n)\n",
        "(lamp 1)\n(lamp 1\n  (light 35)  # mine #\n  (key \"Alt+G\" (glow flip))\n" &
        "  (version 1)\n)\n")
    ]:
      checkpoint text
      check text.withKeys("lamp", keys) == after

    # Text that is no file of program stays, and so does one whose version nobody can read.
    #   Highest version counts, so no older line of it brings key back.
    for text in ["", "(fan 1)", "(lamp 1 (version))", "(lamp 1 (version two))",
        "(lamp 1 (version 1 2))", "(lamp 1 (version 99999999999999999999))",
        "(lamp 1 (\"version\" \"mine\"))", "(lamp 1 (version 0) (\"version\" \"mine\"))",
        "(lamp 1 (version 1) (version 0))"]:
      checkpoint text
      check text.withKeys("lamp", keys) == text


  test "version that nobody can read is named, and program hides it by action of that name":
    for (text, count) in [("(lamp 1 (version 2))", 0), ("(lamp 1 (version 0))", 0),
        ("(lamp 1 (version two))", 1), ("(lamp 1 (version))", 1), ("(lamp 1 (version \"2\"))", 1),
        ("(lamp 1 (version 999999999))", 0), ("(lamp 1 (version 1000000000))", 1)]:
      checkpoint text
      check text.read.problems.len == count

    # Each version that program can give reads back; build refuses one past it, which `compiles`
    #     does not see.
    for version in [1, 1_000_000, 20270102, 999_999_999]:
      let
        key = initKey[Setting]("F2", Signal.Next, since = version)
        after = "(lamp 1)".withKeys("lamp", [key])
      checkpoint after
      check after.read.problems.len == 0 and "(version " & $version & ")" in after

    check readActions[Versioned]("(lamp 1 (version))", "lamp").actions.len == 1
    check not compiles("".withKeys("lamp", [initKey("F2", Versioned.Version, [])]))
    check compiles(initSettings[Versioned]().toFile("lamp", [Versioned.Version], [initKey("F2",
        Versioned.Version, [])]))
    check compiles("".withKeys("lamp", [initKey("F2", Whole.Reset, [])]))


  test "text of random bytes takes its keys once":
    const keys = [initKey("Alt+G", Setting.Glow, [initThing("flip")], since = 1)]
    var
      generator = initRand(0)
      count_changed = 0
    for _ in 1..SAMPLES:
      var text = TEXT_KEPT
      for _ in 1..3: text[generator.rand(text.high)] = generator.sample("() \"#\n19az")
      let after = text.withKeys("lamp", keys)
      checkpoint text & after
      check after.withKeys("lamp", keys) == after
      check after.read.settings == text.read.settings
      count_changed += int(after != text)
    check count_changed > SAMPLES div 2


  test "table with row of words and no button builds with no `pressed`":
    check compiles(initSettings[Worded]().ran(Worded.Find, [initText("x")]))
    check not compiles(initSettings[Whole]().ran(Whole.Reset, []))


  test "action whose name file cannot hold stops build":
    # Writer puts name bare, so name of two words would come back as action and its parameter.
    check compiles(readActions[Whole]("", "lamp"))
    check not compiles(readActions[Parted]("", "lamp"))
    check not compiles(readActions[Keyed]("", "lamp"))
