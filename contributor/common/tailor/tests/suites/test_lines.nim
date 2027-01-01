## Test reader of lines: one action in many words, one parameter at time, and with what focus is on.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]

import ../../programs/desks, ../../src/tailor

import ./[lamps, samples]


let DESK_FIRST = TEXT_FIRST.toDesk.desk  #  Hold desk that each line starts from.


func said(desk: Desk, lines: varargs[string]): Dialogue[Desk, Action] =
  ## Say each line to desk.
  result = initDialogue[Desk, Action](desk)
  for line in lines: result.say(line, Modality.Voice)


func at(dialogue: Dialogue[Desk, Action], name: string): string =
  ## Name place of thing.
  dialogue.state.place(name).get.toDigits


suite "Internal: Lines":
  test "action in brackets does as its parameters do, over each parameter of each action":
    for action in Action:
      for parameters in DESK_FIRST.parametersAll(action):
        let
          line = toText($action, parameters)
          expected = DESK_FIRST.ran(action, parameters)
          dialogue = DESK_FIRST.said(line)
        checkpoint line
        check dialogue.state == expected.state and dialogue.told == expected.problem


  test "each thing goes to each cell by words, by number words and by digits":
    const ones = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
    for thing in DESK_FIRST.things:
      for cell in toCells():
        let
          digits = cell.toDigits
          spoken = digits.mapIt(ones[ord(it) - ord('1')]).join(" ")
          expected = DESK_FIRST.ran(Action.Move, [initThing(thing.name), initPlace(cell)]).state
        for line in ["Move the " & thing.name & " to " & digits & ".",
            "put " & thing.name & " at " & spoken, digits & " " & thing.name & " move",
            "muvdu le " & thing.shown(Language.Lojban) & " bu'u " & digits]:
          checkpoint line
          check DESK_FIRST.said(line).state == expected


  test "number word of two parts is one number":
    check DESK_FIRST.said("move the clock to forty five").at("clock") == "45"
    check DESK_FIRST.said("move the clock to four five two seven").at("clock") == "4527"
    check DESK_FIRST.said("move clock 45 27").at("clock") == "4527"
    check DESK_FIRST.said("draw 45 27").state.things[^1].stroke.len == 2


  test "each action comes in one spoken line":
    check DESK_FIRST.said("push the cup left").at("cup") != "67"
    check DESK_FIRST.said("size the cup three").state.thing("cup").get.size == 3
    check DESK_FIRST.said("make the cup bigger").state.thing("cup").get.size == 3
    check DESK_FIRST.said("join the clock and the note").state.joins == @[("clock", "note")]
    let
      drawn = DESK_FIRST.said("draw from twenty two to twenty eight to eighty eight")
      line = drawn.state.things[^1]
    check line.stroke.mapIt(it.toDigits) == @["22", "28", "88"]
    check DESK_FIRST.said("draw a line from the clock to the note").state.things[^1].stroke.len == 2
    check DESK_FIRST.said("write call Anna at thirty three").at("call") == "33"
    check DESK_FIRST.said("remove the picture").state.thing("picture").isNone


  test "place comes by name, by thing and by side of thing":
    check DESK_FIRST.said("move the cup to the middle").at("cup") == "55"
    check DESK_FIRST.said("move the cup to the top left corner").at("cup") == "22"
    check DESK_FIRST.said("move the cup onto the note").at("cup") == "73"
    check DESK_FIRST.said("move the cup left").at("cup") == "66"
    let
      beside = DESK_FIRST.said("move the cup to the right of the note").state
      (cup, note) = (beside.thing("cup").get, beside.thing("note").get)
    check box(cup.at, cup.size).left > box(note.at, note.size).right and cup.at.y == note.at.y
    let crowded = DESK_FIRST.said("move the cup to the left of the note")
    check crowded.state == DESK_FIRST and crowded.told == some("note".roomMissing)


  test "words of note hold anything, and place can follow them":
    for (line, text, cell) in [
      ("write \"left at 9\" at 33", "left at 9", "33"),
      ("write tea at home at 33", "tea at home", "33"),
      ("write tea − milk – 2 at 33", "tea − milk – 2", "33"),
      ("Write Milk, bread at 82.", "Milk, bread", "82"),
      ("write look here below the clock", "look here", "47"),
    ]:
      let note = DESK_FIRST.said(line).state.things[^1]
      checkpoint line
      check note.text == text and note.at.toDigits[0..1] == cell
    check DESK_FIRST.said("write tea at home").isWanting({Kind.Place})


  test "action waits for each parameter that line lacks, and next line gives it":
    var dialogue = DESK_FIRST.said("move")
    check dialogue.isWanting({Kind.Thing})
    dialogue.say("the clock", Modality.Voice)
    check dialogue.isWanting({Kind.Place})
    dialogue.say("purple", Modality.Voice)
    check dialogue.told == some("purple".wordUnknown) and dialogue.isWanting({Kind.Place})
    dialogue.say("forty five", Modality.Voice)
    check dialogue.at("clock") == "45" and dialogue.action.isNone
    check DESK_FIRST.said("write", "33", "at home by ten").state.things[^1].text == "at home by ten"
    check DESK_FIRST.said("draw", "22", "28", "done").state.things[^1].look == Look.Line
    check DESK_FIRST.said("write milk", "here").at("milk") == "55"
    check DESK_FIRST.said("push", "next", "take", "left").state != DESK_FIRST


  test "word that nobody knows changes nothing, and is named":
    for (line, word) in [("move the lamp to 45", "lamp"), ("fnord", "fnord")]:
      let dialogue = DESK_FIRST.said(line)
      check dialogue.state == DESK_FIRST and dialogue.told == some(word.wordUnknown)
    for line in ["move the clock to 40", "size the cup 9", "remove 45", "move this to 45"]:
      let dialogue = DESK_FIRST.said(line)
      check dialogue.state == DESK_FIRST and dialogue.told.isSome


  test "line that says more than one action runs none, and says so":
    for line in ["move clock to 45 then push cup left", "move the cup to 45 and the note to 22",
        "remove clock, cup and note", "move clock and cup to 45", "push the cup left right",
        "put the clock at the top left 45", "push the cup to the note", "no, remove the clock",
        "cancel remove clock", "undo remove clock", "remove the clock and stop"]:
      let dialogue = DESK_FIRST.said(line)
      checkpoint line
      check dialogue.state == DESK_FIRST and dialogue.told == some(Message.OneAction.words)
      check dialogue.action.isNone
    for line in ["remove clock left", "push the cup to the middle"]:
      let dialogue = DESK_FIRST.said(line)
      checkpoint line
      check dialogue.state == DESK_FIRST and dialogue.told == some(Message.ParameterUnfit.words)


  test "word that agrees with line, and place that thing comes from, change nothing of it":
    for line in ["okay, move the clock to 45", "move the clock to 45, done",
        "move the clock from 27 to 45", "move clock from the note to 45"]:
      checkpoint line
      check DESK_FIRST.said(line).at("clock") == "45"
    check DESK_FIRST.said("move the clock", "the clock to 45").at("clock") == "45"


  test "line that fails leaves older action as it waited":
    var dialogue = DESK_FIRST.said("size cup")
    check dialogue.isWanting({Kind.Amount}) and dialogue.amount == 2
    for line in ["size picture 9", "picture 4", "size picture 3 and note 1"]:
      dialogue.say(line, Modality.Voice)
      checkpoint line
      check dialogue.told.isSome and dialogue.state == DESK_FIRST and dialogue.amount == 2
      check dialogue.parameter(Kind.Thing).get.parameter.thing == "cup"
    dialogue.take(Modality.Keys)
    check dialogue.state == DESK_FIRST and dialogue.last.get.given[0].parameter.thing == "cup"
    dialogue = DESK_FIRST.said("move cup", "size the note 9", "45")
    check dialogue.at("cup") == "45"


  test "short word is never near miss, since many words lie one letter off it":
    for word in ["cuq", "clok"]:
      let dialogue = DESK_FIRST.said("remove the " & word)
      check dialogue.told == some(word.wordUnknown) and dialogue.action.isNone


  test "word one letter off waits for yes, and no drops it":
    var dialogue = DESK_FIRST.said("remove the pictura")
    check dialogue.state == DESK_FIRST and dialogue.isReady
    check dialogue.given.mapIt(it.by) == @[Modality.Voice]
    dialogue.say("yes", Modality.Voice)
    check dialogue.state.thing("picture").isNone
    dialogue = DESK_FIRST.said("remove the pictura", "no")
    check dialogue.state == DESK_FIRST and dialogue.action.isNone


  test "word one letter off waits for yes also where thing is held":
    var dialogue = DESK_FIRST.said("cup", "remova")
    check dialogue.state == DESK_FIRST and dialogue.isReady
    check dialogue.told == some(Message.SayYes.words)
    dialogue.say("yes", Modality.Voice)
    check dialogue.state.thing("cup").isNone


  test "line heard with doubt waits for yes, over each parameter of each action":
    for action in Action:
      for parameters in DESK_FIRST.parametersAll(action):
        let (line, expected) = (toText($action, parameters), DESK_FIRST.ran(action, parameters))
        var dialogue = initDialogue[Desk, Action](DESK_FIRST)
        dialogue.say(line, Modality.Voice, is_unsure = true)
        checkpoint line
        check dialogue.state == DESK_FIRST and dialogue.isReady
        check dialogue.told == some(Message.SayYes.words)
        dialogue.say("yes", Modality.Voice)
        check dialogue.state == expected.state and dialogue.told == expected.problem
    for line in ["remove the cup", "write milk at 82", "draw from 22 to 28", "make the cup bigger"]:
      var dialogue = initDialogue[Desk, Action](DESK_FIRST)
      dialogue.say(line, Modality.Voice, is_unsure = true)
      checkpoint line
      check dialogue.state == DESK_FIRST and dialogue.isReady
      dialogue.say("yes", Modality.Voice)
      check dialogue.state == DESK_FIRST.said(line).state


  test "lojban answer counts as yes or no where question waits, and nowhere else":
    for line in ["go'i", ".i go'i", "na go'i", "nago'i", ".i na go'i"]:
      let dialogue = DESK_FIRST.said("remove the pictura", line)
      checkpoint line
      check dialogue.action.isNone and dialogue.told.isNone
      check dialogue.state.thing("picture").isNone == ("na" notin line)
      for before in ["cup", "take", "move the cup", "draw 22", "size cup", "push cup"]:
        let waiting = DESK_FIRST.said(before)
        var other = waiting
        other.say(line, Modality.Voice)
        check other.state == waiting.state and other.action == waiting.action
        check other.told.isSome
      check DESK_FIRST.said("write", "33", line).state.things[^1].text == line


  test "words that action takes keep each mark of person, and lose one pair of quotes around all":
    for (typed, kept) in [("(draft) notes", "(draft) notes"), ("\"a\" b", "\"a\" b"),
        ("a \"b\"", "a \"b\""), ("\"a\" and \"b\"", "\"a\" and \"b\""), ("\"a b\"", "a b"),
        ("“a b”", "a b"), ("“a” b", "“a” b"), ("\"(a) b\"", "(a) b"), ("(a", "(a"),
        ("?why, me!", "?why, me!"), ("\"half", "\"half"), ("(5 and 6)", "(5 and 6)"),
        ("“a” b”", "“a” b”"), ("“a “b”", "“a “b”"), ("\" a b \"", "a b")]:
      checkpoint typed
      for dialogue in [DESK_FIRST.said("write " & typed & " at 33"),
          DESK_FIRST.said("write " & typed, "33"), DESK_FIRST.said("write", "33", typed),
          DESK_FIRST.said("write: " & typed & " (at 33)")]:
        let (note, read) = (dialogue.state.things[^1], dialogue.state.toFile.toDesk.desk)
        check note.text == kept and note.at.toDigits == "33"
        check dialogue.last.get.given.anyIt(it.parameter == initText(kept))  # Before desk trims it.
        check read.things[^1].text == kept


  test "mark between name, words and place belongs to one of them":
    for (line, kept) in {
      "write:milk at 33": "milk", "write(draft) at 33": "(draft)",
      "write\"milk\" at 33": "milk", "write:“milk” at 33": "milk",
      "write - milk at 33": "milk", "write - (draft) at 33": "(draft)",
      "write : milk at 33": "milk", "write , milk at 33": "milk", "write; milk at 33": "milk",
      "write milk, at 33": "milk,", "write milk(at 33)": "milk", "write milk?(at 33)": "milk?",
      "write (milk)(at 33)": "(milk)", "write\t(a b)\tat 33": "(a b)",
      "write a \"b\"\tat 33": "a \"b\"",
      "write :) milk at 33": ":) milk", "write ? milk at 33": "? milk",
      "write ... milk at 33": "... milk", "write % of it at 33": "% of it",
      "write ( draft ) at 33": "( draft )", "write milk :) at 33": "milk :)",
      "write !important at 33": "!important", "write −5 degrees at 33": "−5 degrees",
    }:
      let dialogue = DESK_FIRST.said(line)
      checkpoint line
      check dialogue.state.things.len == DESK_FIRST.things.len + 1
      check dialogue.state.things[^1].text == kept
    check DESK_FIRST.said("write \" at 33").state == DESK_FIRST


  test "quote and bracket go where their partner stands outside words, and stay where it has none":
    for (line, kept) in {
      "write \"milk at 33\"": "milk", "\"write milk\" at 33": "milk",
      "\"write\" milk at 33": "milk", "write “milk at 33”": "milk", "“write milk” at 33": "milk",
      "write \"milk\"at 33": "milk", "write \" milk \" at 33": "milk",
      "write “ milk ” at 33": "milk", "write (milk at 33)": "milk",
      "write milk ( at 33 )": "milk", "write 5\" at 33": "5\"",
      "write 5\" pipe at 33": "5\" pipe",
      "write (a at 33": "(a", "write a) at 33": "a)", "write \"a\" b (at 33)": "\"a\" b",
      "write (a) b) at 33": "(a) b)",
    }:
      let dialogue = DESK_FIRST.said(line)
      checkpoint line
      check dialogue.state.things.len == DESK_FIRST.things.len + 1
      check dialogue.state.things[^1].text == kept
    check DESK_FIRST.said("\"write milk\"", "33").state.things[^1].text == "milk"


  test "line in brackets is exact form, and is words where action takes them and form is none":
    let waiting = DESK_FIRST.said("write", "33")
    for line in ["(draft)", "(move the", "(remove cup", "(a) b", "(5)", "(take) the train",
        "(remove cup) is on the list", "(leave) the door open", "(move clock 45) by Anna"]:
      var dialogue = waiting
      dialogue.say(line, Modality.Text, is_unsure = true)
      checkpoint line
      check dialogue.state == DESK_FIRST and dialogue.told == some(Message.SayYes.words)
      dialogue.say("yes", Modality.Text)
      check dialogue.state.things[^1].text == line
    for line in ["(no)", "(stop)", "(cancel)", "(yes)", "(Undo)", "(leave", "()", "(", "(!)"]:
      let dialogue = DESK_FIRST.said("write", "33", line)
      checkpoint line
      check dialogue.state == DESK_FIRST and dialogue.action == some(Action.Write)
      check dialogue.told.isSome
    for (line, count) in {"(move clock 45)": 0, "(remove cup)": -1}:
      let dialogue = DESK_FIRST.said("write", "33", line)
      checkpoint line
      check dialogue.state == DESK_FIRST.said(line).state
      check dialogue.state.things.len == DESK_FIRST.things.len + count
    check DESK_FIRST.said("write", "33", "(leave)").action.isNone


  test "typed apostrophe of phone reads as plain one":
    for line in ["go’i", "na go’i", "na go‘i"]:
      let dialogue = DESK_FIRST.said("remove the pictura", line)
      checkpoint line
      check dialogue.action.isNone and dialogue.told.isNone
    check DESK_FIRST.said("write it’s late at 82").state.things[^1].text == "it’s late"


  test "signals of one line that disagree run nothing, and question stays":
    const lines = @["yes no", "no, yes", "take it back", "ok next", "no, undo", "undo redo",
        "yes, yes, no", "never mind, go back", "done, undo"]
    for line in lines & "go'i na go'i":
      var dialogue = DESK_FIRST.said("remove the pictura", line)
      checkpoint line
      check dialogue.state == DESK_FIRST and dialogue.isReady
      check dialogue.told == some(Message.SayYes.words)
      dialogue.say("yes", Modality.Voice)
      check dialogue.state.thing("picture").isNone
    for line in lines:
      let dialogue = DESK_FIRST.said("write", "33", line)
      checkpoint line
      check dialogue.state == DESK_FIRST and dialogue.isWanting({Kind.Text})
      check dialogue.told == some(Message.OneAction.words) and dialogue.is_refused
      check DESK_FIRST.said("write " & line & " at 33").state.things[^1].text == line
    let strange = DESK_FIRST.said("remove the pictura", "yes fnord")
    check strange.state == DESK_FIRST and strange.told == some("fnord".wordUnknown)


  test "signals of one line that agree are one, and done ends what okay goes on with":
    for line in ["yes, done", "done, okay", "yes yes"]:
      checkpoint line
      check DESK_FIRST.said("remove the pictura", line).state.thing("picture").isNone
    for line in ["done", "okay, done", "done, okay"]:
      let dialogue = DESK_FIRST.said("write", "33", line)
      checkpoint line
      check dialogue.state == DESK_FIRST and dialogue.typed.len == 0
      check dialogue.told == some(Message.WordsMissing.words)
      let drawn = DESK_FIRST.said("draw", "22", "28", line)
      check drawn.state == DESK_FIRST.said("draw", "22", "28", "done").state
      check drawn.action.isNone


  test "signal heard with doubt runs nothing, and asks for it again":
    var dialogue = DESK_FIRST.said("move cup 45", "remove the pictura")
    let state = dialogue.state
    for line in ["yes", "no", "undo", "xruti"]:
      dialogue.say(line, Modality.Voice, is_unsure = true)
      checkpoint line
      check dialogue.state == state and dialogue.isReady
      check dialogue.told == some(Message.SayAgain.words)
    dialogue.say("yes", Modality.Voice)
    check dialogue.state.thing("picture").isNone


  test "each word that points takes focus as it stood then":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    dialogue.pointed = @[
      Pointed(at: "27".toPoint.get, near: some("clock"), by: Modality.Eyes),
      Pointed(at: "82".toPoint.get, by: Modality.Touch),
    ]
    dialogue.aim("55".toPoint.get, Modality.Eyes)
    dialogue.say("put this there", Modality.Voice)
    check dialogue.at("clock") == "82"
    let ran = dialogue.last.get
    check ran.given.mapIt(it.by) == @[Modality.Eyes, Modality.Touch] and
        ran.by_activation == Modality.Voice
    check "put this there, and that here".countPointing == 4


  test "each name that page shows works as input, in both languages":
    for language in Language:
      for action in Action:
        check DESK_FIRST.said(LUT_NAME_BY_ACTION[action][language]).action == some(action)
      for thing in DESK_FIRST.things:
        check DESK_FIRST.said(thing.shown(language)).near == some(thing.name)
      for direction in Direction:
        let name = LUT_NAME_BY_DIRECTION[direction][language]
        check DESK_FIRST.said("move cup 55", "push cup", name).last.get.action == Action.Push


  test "place takes no sign, and note keeps words that hold one":
    for line in ["move clock minus 45", "move clock negative 45", "move clock plus 45",
        "move clock pi 45", "move clock -45", "move clock -four five", "draw 12 minus 34",
        "move clock from 27 minus 45", "minus 45"]:
      let dialogue = DESK_FIRST.said(line)
      checkpoint line
      check dialogue.state == DESK_FIRST and dialogue.told == some(Message.PlaceNumber.words)
    for text in ["set fridge at minus 18", "meet at 3 plus 2", "profit in plus 12"]:
      let dialogue = DESK_FIRST.said("write " & text)
      checkpoint text
      check dialogue.isWanting({Kind.Place}) and dialogue.given.anyIt(it.parameter.text == text)

    # Dash between words is no sign, and so is "point" before place.
    check DESK_FIRST.said("move clock - 45").at("clock") == "45"
    check DESK_FIRST.said("move clock to point 45").at("clock") == "45"
    check DESK_FIRST.said("draw 12 - 34").state == DESK_FIRST.said("draw 12 34").state
    check DESK_FIRST.said("write - milk + tea at 33").at("milk") == "33"


suite "Internal: Lines of settings":
  test "value names its setting, and wins over name that cannot take it":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    for (line, light, shade) in [
      ("glass", 20, "glass"),
      ("light 35", 35, "glass"),
      ("letters cloth", 35, "cloth"),
      ("brighter", 45, "cloth"),
      ("light down to 20", 20, "cloth"),
      ("light up", 25, "cloth"),
      ("light more", 30, "cloth"),
      ("light +10", 40, "cloth"),
      ("light down by 5", 35, "cloth"),
      ("light up by ten", 45, "cloth"),
      ("light more by 5", 50, "cloth"),
      ("shade flip", 50, "paper"),
      ("clear glass", 50, "glass"),
    ]:
      checkpoint line
      dialogue.say(line, Modality.Text)
      check dialogue.state.values[Setting.Light] == $light
      check dialogue.state.values[Setting.Shade] == shade


  test "amount can hold fraction, stand below zero and take power of ten":
    for (line, setting, value) in [
      ("tilt 2.5", Setting.Tilt, "2.5"), ("tilt -2.5", Setting.Tilt, "-2.5"),
      ("tilt - 2.5", Setting.Tilt, "-2.5"), ("tilt −2.5", Setting.Tilt, "-2.5"),
      ("tilt +2", Setting.Tilt, "2"), ("tilt .5", Setting.Tilt, "0.5"),
      ("tilt -.5", Setting.Tilt, "-0.5"), ("tilt to 1.5.", Setting.Tilt, "1.5"),
      ("tilt two point five", Setting.Tilt, "2.5"), ("tilt point five", Setting.Tilt, "0.5"),
      ("tilt minus two point five", Setting.Tilt, "-2.5"), ("tilt negative 2", Setting.Tilt, "-2"),
      ("tilt plus one", Setting.Tilt, "1"), ("salpo li ni'u 2 pi 5", Setting.Tilt, "-2.5"),
      ("(tilt -2.5)", Setting.Tilt, "-2.5"), ("(tilt +=0.5)", Setting.Tilt, "0.5"),
      ("tilt +=1.5", Setting.Tilt, "1.5"), ("tilt -= 1", Setting.Tilt, "-1"),
      ("tilt+=1", Setting.Tilt, "1"), ("tilt up by one point five", Setting.Tilt, "1.5"),
      ("tilt down by 1.5", Setting.Tilt, "-1.5"), ("tilt by minus two", Setting.Tilt, "-2"),
      ("tilt down", Setting.Tilt, "-0.5"), ("tilt more", Setting.Tilt, "0.5"),
      ("steeper", Setting.Tilt, "1.5"), ("brighter tilt", Setting.Tilt, "0.5"),
      ("reach 1e-13", Setting.Reach, "1E-13"), ("reach 2.5E+3", Setting.Reach, "2500"),
      ("reach three point one four", Setting.Reach, "3.14"), ("reach 1,000", Setting.Reach, "1000"),
      ("reach 1,250.5", Setting.Reach, "1250.5"), ("reach -2", Setting.Reach, "1E-13"),
      ("light minus 5", Setting.Light, "15"), ("light plus ten", Setting.Light, "30"),
      ("light +=5", Setting.Light, "25"), ("light two five", Setting.Light, "25"),
      ("light by 5", Setting.Light, "5"), ("light,25", Setting.Light, "25"),

      # Sign goes with number word as with digits, and spaced dash is sign below zero alone.
      ("tilt -one", Setting.Tilt, "-1"), ("tilt - one", Setting.Tilt, "-1"),
      ("tilt -\t2", Setting.Tilt, "-2"), ("tilt to -one point five", Setting.Tilt, "-1.5"),
      ("tilt +one", Setting.Tilt, "1"), ("tilt −two", Setting.Tilt, "-2"),
      ("light -five", Setting.Light, "15"), ("light - 25", Setting.Light, "25"),
      ("light - five", Setting.Light, "5"), ("light + 5", Setting.Light, "25"),
      ("light twenty-five", Setting.Light, "25"),

      # Step word and sign agree, or line is refused.
      ("light down by minus 5", Setting.Light, "15"), ("tilt down by minus 1", Setting.Tilt, "-1"),
      ("tilt down by one point five", Setting.Tilt, "-1.5"), ("tilt up to -1", Setting.Tilt, "-1"),
      ("tilt up by -1", Setting.Tilt, ""), ("light up by minus 5", Setting.Light, ""),
      ("light down by plus 5", Setting.Light, ""),

      # Number with point of its own joins no other one, and comma groups thousands alone.
      ("reach 1 .5", Setting.Reach, ""), ("reach five .5", Setting.Reach, ""),
      ("reach 5 2.5", Setting.Reach, ""), ("reach 1.5 2", Setting.Reach, ""),
      ("reach 14 - 16", Setting.Reach, ""), ("reach 0,500", Setting.Reach, ""),
      ("reach 1.234,567", Setting.Reach, ""), ("reach 1234,567", Setting.Reach, ""),
      ("reach 12 1,000", Setting.Reach, ""), ("reach 1,000,000", Setting.Reach, "1000000"),
      ("reach 1,00", Setting.Reach, ""),
      ("light 2,5", Setting.Light, ""), ("tilt 2,5", Setting.Tilt, ""),
      ("tilt minus plus 2", Setting.Tilt, ""), ("tilt 1.2.3", Setting.Tilt, ""),
      ("tilt 1 point 2 point 3", Setting.Tilt, ""), ("tilt 2 minus 1", Setting.Tilt, ""),
      ("tilt 2.25", Setting.Tilt, ""), ("tilt 3d", Setting.Tilt, ""),
      ("tilt minus", Setting.Tilt, "")
    ]:
      var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      checkpoint line
      dialogue.say(line, Modality.Voice)
      if value.len > 0:
        check dialogue.state.values[setting] == value and dialogue.told.isNone
      else: check dialogue.state == initSettings[Setting]() and dialogue.told.isSome


  test "name of setting leads no number, though it is word that can":
    for (line, dial, value) in [("point 12", Dial.Point, "12"), ("point two", Dial.Point, "2"),
        ("point point 5", Dial.Point, "0.5"), ("point two point five", Dial.Point, "2.5"),
        ("tone 2 point 0", Dial.Tone, "2"), ("plus 5", Dial.Plus, "5"),
        ("tone minus two", Dial.Tone, "-2")]:
      var dialogue = initDialogue[Settings[Dial], Dial](initSettings[Dial]())
      dialogue.say(line, Modality.Voice)
      checkpoint line
      check dialogue.state.values[dial] == value and dialogue.told.isNone


  test "step that is no whole count says how far steps go, also where amount is smooth":
    for (line, scale) in [("reach up by 0.2", Setting.Reach.needs.slots[0].scale),
        ("reach +=0.7", Setting.Reach.needs.slots[0].scale),
        ("light up by 3", Setting.Light.needs.slots[0].scale)]:
      var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.state == initSettings[Setting]()
      check ("steps of " & scale.step.toText & ".") in dialogue.told.get[Language.English]


  test "word that opens with number is named whole":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.say("tilt 3d", Modality.Text)
    check dialogue.told == some("3d".wordUnknown)


  test "number tells which setting takes it, also below zero":
    for (line, setting) in [("soft 25", some(Setting.Light)), ("soft 2.5", none(Setting)),
        ("soft more", some(Setting.Light))]:
      var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.action == setting


  test "numbers that make no one amount are refused, and change nothing":
    for line in ["light 5 -3", "light 14-16", "light 5+5", "light 10 20", "light -5 -5"]:
      var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.state == initSettings[Setting]()
      check dialogue.told == some(Scale(low: 0, high: 60, step: 5).amountUnfit)


  test "line that names two settings, or value that its setting has no room for, runs none":
    for (line, told) in [("timer and glow off", Message.OneAction),
        ("cancel glass", Message.OneAction), ("light up down", Message.OneAction),
        ("glass and cloth", Message.OneAction), ("light off", Message.ParameterUnfit)]:
      var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      dialogue.say(line, Modality.Voice)
      checkpoint line
      check dialogue.state == initSettings[Setting]() and dialogue.told == some(told.words)


  test "line that action refuses is told from word that nobody knows":
    for (line, is_refused) in [("light 7", true), ("light 99", true), ("light 5-3", true),
        ("light off", true), ("glass and cloth", true), ("cancel glass", true), ("light 35", false),
        ("light", false), ("fnord", false), ("light fnord", false), ("under", false),
        ("off", false)]:
      var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.is_refused == is_refused


  test "setting stays open for next value alone":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.say("light", Modality.Voice)
    dialogue.say("thirty five", Modality.Voice)
    check dialogue.state.values[Setting.Light] == "35"
    dialogue.say("forty", Modality.Voice)
    check dialogue.state.values[Setting.Light] == "40"


  test "words of setting keep their case, after to":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.say("Set the label to Mi tavla do", Modality.Voice)
    check dialogue.state.values[Setting.Label] == "Mi tavla do"


  test "setting heard with doubt waits for yes, words of person too":
    for lines in [@["shade glass"], @["shade", "glass"], @["label my own lamp"],
        @["label", "my own lamp"], @["light up by ten"]]:
      var (sure, unsure) = (initDialogue[Lamp, Setting](initSettings[Setting]()),
        initDialogue[Lamp, Setting](initSettings[Setting]()))
      for line in lines:
        sure.say(line, Modality.Voice)
        unsure.say(line, Modality.Voice, is_unsure = line == lines[^1])
      checkpoint lines.join(", ")
      check unsure.state == initSettings[Setting]() and unsure.isReady
      unsure.say("yes", Modality.Voice)
      check unsure.state == sure.state and sure.state != initSettings[Setting]()


  test "words end their setting, and line of other setting is no words":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.say("label", Modality.Voice)
    dialogue.say("light 35", Modality.Voice)
    check dialogue.state.values[Setting.Light] == "35"
    check dialogue.state.values[Setting.Label] == "desk"
    for line in ["label", "light and dark"]: dialogue.say(line, Modality.Voice)
    check dialogue.state.values[Setting.Label] == "light and dark" and dialogue.action.isNone


  test "value that several settings take waits for one of them, and runs there":
    for (line, value) in [("off", "off"), ("hide", "off"), ("jarco", "on")]:
      var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      dialogue.say(line, Modality.Voice)
      checkpoint line
      check dialogue.between == @[Setting.Timer, Setting.Glow] and dialogue.action.isNone
      dialogue.say("glow", Modality.Voice)
      check dialogue.state.values[Setting.Glow] == value and dialogue.between.len == 0
      check dialogue.state.values[Setting.Timer] == "off"
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.say("timer on", Modality.Voice)
    check dialogue.state.values[Setting.Timer] == "on"


  test "signal in brackets does what its word does, and action of same name goes first":
    for signal in Signal:
      var (word, exact) = (initDialogue[Lamp, Setting](initSettings[Setting]()),
        initDialogue[Lamp, Setting](initSettings[Setting]()))
      for line in ["glow off", "light 35", "timer"]:
        word.say(line, Modality.Text)
        exact.say(line, Modality.Text)
      word.say($signal, Modality.Text)
      exact.say("(" & $signal & ")", Modality.Text)
      checkpoint $signal
      check word == exact
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.say("glow off", Modality.Voice)
    dialogue.say("(undo)", Modality.Voice, is_unsure = true)
    check dialogue.state.values[Setting.Glow] == "off"
    check dialogue.told == some(Message.SayAgain.words)
    for line in ["(undo 5)", "(\"undo\")", "(undone)"]:
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.state.values[Setting.Glow] == "off" and dialogue.told.isSome
    var turn = initDialogue[Settings[Turn], Turn](initSettings[Turn]())
    turn.say("(take on)", Modality.Text)
    check turn.state.values[Turn.Take] == "on"
    turn.say("(take)", Modality.Text)
    check turn.told == some(parametersUnfit(1, 0))
    check Key[Setting](chord: "F2").toLine == ""


  test "question that line left open ends with next line that names none of its settings":
    for line in ["zzz", "undo", "light 35", "glow 6", "soft", "timer glow", "label"]:
      var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      dialogue.say("off", Modality.Text)
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.between.len == (if line == "soft": 2 else: 0) and dialogue.meant.len == 0

      # Value that waited is gone too, so touch of setting changes nothing.
      let before = dialogue.state
      dialogue.begin(Setting.Glow, Modality.Touch)
      check dialogue.state == before
    for change in 0..3:
      var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      dialogue.say("light 35", Modality.Text)
      dialogue.say("off", Modality.Text)
      check dialogue.meant.len == 2
      case change
      of 0: dialogue.leave
      of 1: dialogue.turnBack
      of 2: dialogue.replace(initSettings[Setting]())
      else: dialogue.begin(Setting.Shade, Modality.Touch)
      checkpoint $change
      check dialogue.between.len == 0 and dialogue.meant.len == 0


  test "line that names setting with value goes before value that waits":
    for asked in ["off", "on", "jarco"]:
      for (line, setting, value) in [("glow on", Setting.Glow, "on"),
          ("(glow off)", Setting.Glow, "off"), ("timer on", Setting.Timer, "on"),
          ("shade cloth", Setting.Shade, "cloth"), ("light 35", Setting.Light, "35")]:
        for is_unsure in [false, true]:
          var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
          dialogue.say(asked, Modality.Text)
          dialogue.say(line, Modality.Text, is_unsure)
          if is_unsure: dialogue.say("yes", Modality.Text)
          checkpoint asked & ", " & line & ", " & $is_unsure
          check dialogue.state.values[setting] == value and dialogue.runs == 1
    for (asked, line, bench, value) in [("harder", "heat 30", Bench.Heat, "30"),
        ("harder", "speeed 30", Bench.Speed, "30"), ("bare", "crack plant", Bench.Crack, "on"),
        ("bare", "paint red", Bench.Paint, "red")]:
      var dialogue = initDialogue[Settings[Bench], Bench](initSettings[Bench]())
      dialogue.say(asked, Modality.Text)
      dialogue.say(line, Modality.Text)
      if dialogue.isReady: dialogue.say("yes", Modality.Text)
      checkpoint asked & ", " & line
      check dialogue.state.values[bench] == value and dialogue.runs == 1


  test "word for value belongs to settings that hold it, and to no other one":
    for (line, between) in [("plant", @[Bench.Crack, Bench.Leak]),
        ("bare", @[Bench.Crack, Bench.Paint]), ("harder", @[Bench.Heat, Bench.Speed]),
        ("harder by 5", @[Bench.Heat, Bench.Speed]), ("harder 5", @[Bench.Heat, Bench.Speed]),
        ("on", @[Bench.Crack, Bench.Leak, Bench.Motion])]:
      var dialogue = initDialogue[Settings[Bench], Bench](initSettings[Bench]())
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.between == between
    for (line, bench, value) in [("leak plant", Bench.Leak, "on"),
        ("paint bare", Bench.Paint, "none"), ("crack bare", Bench.Crack, "off"),
        ("heat harder", Bench.Heat, "22"), ("speed harder", Bench.Speed, "25")]:
      var dialogue = initDialogue[Settings[Bench], Bench](initSettings[Bench]())
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.last.isSome and dialogue.state.values[bench] == value

    # Setting that lacks word refuses it, and says which values it takes, where it has list.
    for (line, bench) in [("motion plant", Bench.Motion), ("leak bare", Bench.Leak),
        ("motion harder", Bench.Motion), ("crack harder", Bench.Crack),
        ("paint more", Bench.Paint), ("heat plant", Bench.Heat)]:
      var dialogue = initDialogue[Settings[Bench], Bench](initSettings[Bench]())
      dialogue.say(line, Modality.Text)
      checkpoint line
      let values = bench.described.values.mapIt(it.shown)
      check dialogue.is_refused and dialogue.told == some(
        if values.len > 0: valueUnfit(values) else: Message.ParameterUnfit.words)
      check dialogue.state == initSettings[Bench]()

    # Two values that no one setting takes together are two actions.
    for line in ["bare harder", "plant bare", "harder none", "red off", "red harder", "red more"]:
      var dialogue = initDialogue[Settings[Bench], Bench](initSettings[Bench]())
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.told == some(Message.OneAction.words) and dialogue.between.len == 0
      check dialogue.state == initSettings[Bench]() and dialogue.action.isNone


  test "line that fits several settings gives all of it to one that person names next":
    for (line, bench, value) in [("bare", Bench.Crack, "off"), ("bare", Bench.Paint, "none"),
        ("harder", Bench.Heat, "22"), ("harder", Bench.Speed, "25"),
        ("harder by 5", Bench.Heat, "25"), ("harder 5", Bench.Speed, "5")]:
      for modality in [Modality.Voice, Modality.Touch]:
        var dialogue = initDialogue[Settings[Bench], Bench](initSettings[Bench]())
        dialogue.say(line, Modality.Voice)
        if modality == Modality.Voice: dialogue.say($bench, modality)
        else: dialogue.begin(bench, modality)
        checkpoint line & ", " & $bench
        check dialogue.last.isSome and dialogue.state.values[bench] == value
        check dialogue.meant.len == 0

    # Setting that line does not fit takes nothing of it.
    for modality in [Modality.Voice, Modality.Touch]:
      var dialogue = initDialogue[Settings[Bench], Bench](initSettings[Bench]())
      dialogue.say("plant", Modality.Voice)
      if modality == Modality.Voice: dialogue.say("motion", modality)
      else: dialogue.begin(Bench.Motion, modality)
      check dialogue.state == initSettings[Bench]() and dialogue.action == some(Bench.Motion)


  test "words that no phrase holds lead on by what program finds":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.say("bright 35", Modality.Text)
    check dialogue.state.values[Setting.Light] == "35"
    dialogue.leave
    dialogue.say("soft", Modality.Text)
    check dialogue.between == @[Setting.Light, Setting.Shade] and dialogue.told.isSome

    # Value tells apart settings that word alone does not.
    for (line, light, shade) in [("soft 35", "35", "paper"), ("glass soft", "20", "glass"),
        ("soft 7", "20", "paper"), ("soft off", "20", "paper")]:
      dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.state.values[Setting.Light] == light
      check dialogue.state.values[Setting.Shade] == shade


  test "value that open setting cannot take asks for one that can":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.begin(Setting.Light, Modality.Keys)
    dialogue.say("off", Modality.Voice)
    check dialogue.between == @[Setting.Timer, Setting.Glow] and dialogue.action.isNone
    dialogue.begin(Setting.Glow, Modality.Keys)
    check dialogue.state.values[Setting.Glow] == "off"
    dialogue.say("on", Modality.Voice)
    check dialogue.state.values[Setting.Glow] == "on"


suite "Internal: Words":
  test "two languages share no message, save ones that stand in list":
    for message in Message:
      check message.words[Language.English] != message.words[Language.Lojban]
    for words in [Scale(low: 1, high: 5).amountUnfit,
        Scale(low: -2.5, high: 5e18, step: 0.5).amountUnfit, lettersUnfit(9), "x".keyTwice,
        valueUnfit([["off", "mipri"], ["on", "jarco"]]), "x".wordUnknown, "x".actionUnknown,
        "x".thingUnknown, "x".roomMissing, parametersUnfit(1, 2), "x".rootMissing]:
      check words[Language.English] != words[Language.Lojban] and words.allIt(it.len > 0)


  test "count of parameters takes its plural":
    check parametersUnfit(1, 0)[Language.English] == "This action takes 1 parameter; got 0."
    check parametersUnfit(2, 1)[Language.English] == "This action takes 2 parameters; got 1."
    check lettersUnfit(1)[Language.English] == "This takes at most 1 letter."
    check lettersUnfit(0)[Language.English] == "This takes at most 0 letters."
