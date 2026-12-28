## Test dialogue: each medium alone gives each act as text gives it, and two together give one act.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]

import ../../programs/desks, ../../src/tailor

import ./[lamps, samples]


type  #  Define what suite drives.
  Seat = Dialogue[Desk, Act]  ## Define dialogue of desk.
  Signals = int  ## Define count of signals that person makes.
  Way = proc (dialogue: var Seat, act: Act, parts: seq[Part]): Signals {.nimcall.}
    ## Define how one medium alone gives act.


let DESK_FIRST = TEXT_FIRST.toDesk.desk  #  Hold desk that each dialogue starts from.


func initLampNamed(label: string): Lamp =
  ## Build lamp with that label.
  result = initSettings[Setting]()
  result.values[Setting.Label] = label


proc walk(dialogue: var Seat, goal: proc (dialogue: Seat): bool, direction: Direction): Signals =
  ## Step until goal stands under hand; one swipe goes any count of steps, so walk is one signal.
  if dialogue.goal: return
  for _ in 0..UNITS:
    dialogue.step(direction, Medium.Swipes)
    if dialogue.goal: return 1
  doAssert false, "Goal should lie on walk."


proc byKeys(dialogue: var Seat, act: Act, parts: seq[Part]): Signals =
  ## Press letter of act, then arrows, digits and Enter.
  dialogue.begin(act, Medium.Keys)
  result = 1
  for part in parts:
    case part.kind
    of Kind.Thing:
      while dialogue.near != some(part.thing):
        dialogue.step(Direction.Right, Medium.Keys)
        inc result
      dialogue.take(Medium.Keys)
      inc result
    of Kind.Place:
      for digit in part.place.toDigits: check dialogue.isTaken(digit, Medium.Keys)
      dialogue.take(Medium.Keys)
      result += part.place.toDigits.len + 1
    of Kind.Direction:
      dialogue.step(part.direction, Medium.Keys)
      inc result
    of Kind.Amount:
      check dialogue.isTaken(char(part.amount + ord('0')), Medium.Keys)
      inc result
    of Kind.Text:
      dialogue.give(part, Medium.Keys)
      result += part.text.len + 1
    of Kind.Stroke:
      # Same place taken twice ends stroke.
      for point in part.stroke & part.stroke[^1]:
        for digit in point.toDigits: check dialogue.isTaken(digit, Medium.Keys)
        dialogue.take(Medium.Keys)
        result += point.toDigits.len + 1


proc bySwipes(dialogue: var Seat, act: Act, parts: seq[Part]): Signals =
  ## Give act by swipes and taps alone.
  proc tap(dialogue: var Seat): Signals =
    ## Take what stands under hand.
    dialogue.take(Medium.Swipes)
    1
  proc reach(dialogue: var Seat, at: Point): Signals =
    ## Bring hand to cell, first across and then down, and take it.
    let
      across = if at.x > dialogue.hand.x: Direction.Right else: Direction.Left
      down = if at.y > dialogue.hand.y: Direction.Down else: Direction.Up
    result += dialogue.walk(proc (dialogue: Seat): bool = dialogue.hand.x == at.x, across)
    result += dialogue.walk(proc (dialogue: Seat): bool = dialogue.hand.y == at.y, down)
    result += dialogue.tap
  proc choose(dialogue: var Seat, at, columns: int): Signals =
    ## Bring cursor to choice, by rows and then along row, and take it.
    let down = if at > dialogue.cursor: Direction.Down else: Direction.Up
    result += dialogue.walk(
      proc (dialogue: Seat): bool = dialogue.cursor div columns == at div columns, down)
    let across = if at > dialogue.cursor: Direction.Right else: Direction.Left
    result += dialogue.walk(proc (dialogue: Seat): bool = dialogue.cursor == at, across)
    result += dialogue.tap

  # Tap opens names of acts.
  result += dialogue.tap
  result += dialogue.choose(ord(act), ord(Act.high) + 1)
  for i in 0..parts.high:
    let part = parts[i]
    case part.kind
    of Kind.Thing:
      result += dialogue.walk(
        proc (dialogue: Seat): bool = dialogue.near == some(part.thing), Direction.Right)
      result += dialogue.tap
    of Kind.Place:
      dialogue.hand = dialogue.hand.toCell
      result += dialogue.reach(part.place)
    of Kind.Direction:
      dialogue.step(part.direction, Medium.Swipes)
      inc result
    of Kind.Amount:
      let direction = if part.amount > dialogue.amount: Direction.Right else: Direction.Left
      result += dialogue.walk(
        proc (dialogue: Seat): bool = dialogue.amount == part.amount, direction)
      result += dialogue.tap
    of Kind.Text:
      for letter in part.text: result += dialogue.choose(LETTERS.find(letter), COLUMNS)
      result += dialogue.choose(LETTERS.len + 1, COLUMNS)
    of Kind.Stroke:
      dialogue.hand = dialogue.hand.toCell
      for point in part.stroke: result += dialogue.reach(point)
      result += dialogue.tap


proc byButton(dialogue: var Seat, act: Act, parts: seq[Part]): Signals =
  ## Press one button at right moment: on group first, then on choice in it; count waits.
  proc press(dialogue: var Seat, is_goal: proc (choice: Choice[Act]): bool): Signals =
    ## Wait for group of goal and then for goal, and take it.
    let
      choices = dialogue.choices
      goal = choices.filterIt(is_goal(it))[0]
      group = choices.filterIt(it.group == goal.group)
    result = choices.mapIt(it.group).deduplicate.find(goal.group) + 1
    if group.len > 1:
      inc result
      for choice in group:
        if is_goal(choice): break
        inc result
    dialogue.pick(goal, Medium.Button)
  proc isFinish(choice: Choice[Act]): bool = choice.kind == Choosing.Finish
    ## Tell whether choice ends stroke or words.

  result += dialogue.press(
    proc (choice: Choice[Act]): bool = choice.kind == Choosing.Act and choice.act == act)
  for i in 0..parts.high:
    let part = parts[i]
    case part.kind
    of Kind.Text:
      for at in 0..part.text.high:
        let letter = part.text[at]
        result += dialogue.press(proc (choice: Choice[Act]): bool =
          choice.kind == Choosing.Letter and choice.letter == letter)
      result += dialogue.press(isFinish)
    of Kind.Stroke:
      for at in 0..part.stroke.high:
        let point = initPlace(part.stroke[at])
        result += dialogue.press(proc (choice: Choice[Act]): bool =
          choice.kind == Choosing.Part and choice.part == point)
      result += dialogue.press(isFinish)
    else:
      result += dialogue.press(proc (choice: Choice[Act]): bool =
        choice.kind == Choosing.Part and choice.part == part)


proc checkAlone(medium: Medium, way: Way, act: Act, signals_most: Signals) =
  ## Hold that medium alone gives act with each of its parts as text does, within count of signals.
  for parts in DESK_FIRST.partsAll(act):
    var dialogue = initDialogue[Desk, Act](DESK_FIRST)
    let
      signals = dialogue.way(act, parts)
      expected = DESK_FIRST.ran(act, parts)
    checkpoint toText($act, parts)
    check dialogue.state == expected.state and dialogue.act.isNone
    check dialogue.told == expected.problem
    check signals <= signals_most
    if expected.problem.isNone:
      let ran = dialogue.last.get
      check ran.given.allIt(it.by == medium) and ran.by_act == medium and ran.by_go == medium


suite "Internal: One medium alone":
  # Bound of signals is most that any part took on 2026-12-28, so slower way shows here.
  test "keys give each act":
    for (act, most) in [(Act.Move, 9), (Act.Push, 7), (Act.Size, 7), (Act.Join, 10),
        (Act.Draw, 13), (Act.Write, 14), (Act.Remove, 6)]:
      checkAlone(Medium.Keys, byKeys, act, most)


  test "swipes and taps give each act":
    for (act, most) in [(Act.Move, 8), (Act.Push, 6), (Act.Size, 7), (Act.Join, 7),
        (Act.Draw, 14), (Act.Write, 34), (Act.Remove, 5)]:
      checkAlone(Medium.Swipes, bySwipes, act, most)


  test "one button gives each act":
    for (act, most) in [(Act.Move, 23), (Act.Push, 10), (Act.Size, 12), (Act.Join, 11),
        (Act.Draw, 45), (Act.Write, 88), (Act.Remove, 11)]:
      checkAlone(Medium.Button, byButton, act, most)


suite "Internal: Two media together":
  test "eyes aim, and nothing runs until key takes":
    var dialogue = initDialogue[Desk, Act](DESK_FIRST)
    dialogue.begin(Act.Move, Medium.Keys)
    dialogue.aim("27".toPoint.get, Medium.Eyes)
    check dialogue.state == DESK_FIRST and dialogue.isWanting({Kind.Thing})
    dialogue.take(Medium.Keys)
    for cell in toCells():
      dialogue.aim(cell, Medium.Eyes)
      check dialogue.state == DESK_FIRST
    dialogue.aim("73".toPoint.get, Medium.Eyes)
    dialogue.take(Medium.Keys)
    check dialogue.state.place("clock") == "73".toPoint
    let ran = dialogue.last.get
    check ran.given.allIt(it.by == Medium.Eyes) and ran.by_go == Medium.Keys


  test "one key names act on thing that eyes look at":
    var dialogue = initDialogue[Desk, Act](DESK_FIRST)
    dialogue.aim("67".toPoint.get, Medium.Eyes)
    dialogue.beginNear(Act.Remove, Medium.Keys)
    check dialogue.state.thing("cup").isNone
    check dialogue.last.get.given[0].by == Medium.Eyes and dialogue.last.get.by_act == Medium.Keys


  test "thing and act come in either order, each from any medium":
    for first in Medium:
      for second in Medium:
        var (a, b) = (initDialogue[Desk, Act](DESK_FIRST), initDialogue[Desk, Act](DESK_FIRST))
        a.begin(Act.Size, first)
        a.give(initThing("cup"), second)
        b.give(initThing("cup"), second)
        b.begin(Act.Size, first)
        a.give(initAmount(3), second)
        b.give(initAmount(3), second)
        check a.state == b.state and a.state.thing("cup").get.size == 3
        check a.last.get.by_act == first and b.last.get.by_act == first


  test "direction stands for place one cell away, and spare thing for its own place":
    var dialogue = initDialogue[Desk, Act](DESK_FIRST)
    dialogue.give(initThing("cup"), Medium.Touch)
    dialogue.begin(Act.Move, Medium.Voice)
    dialogue.give(initDirection(Direction.Left), Medium.Voice)
    check dialogue.state.place("cup") == "66".toPoint
    dialogue.begin(Act.Move, Medium.Voice)
    dialogue.give(initThing("cup"), Medium.Voice, is_go = false)
    dialogue.give(initThing("note"), Medium.Voice)
    check dialogue.state.place("cup") == DESK_FIRST.place("note")


suite "Internal: Dialogue":
  test "undo gives back each state, and redo leads on":
    var
      dialogue = initDialogue[Desk, Act](DESK_FIRST)
      states = @[DESK_FIRST]
    let text = "(desk (move cup 22) (push cup right) (write 82 \"tea\") (remove clock))"
    for told in readActs[Act](text, ROOT).acts:
      dialogue.begin(told.act, Medium.Text)
      for part in told.parts: dialogue.give(part, Medium.Text)
      states.add dialogue.state
    for i in countdown(states.high - 1, 0):
      dialogue.turnBack
      check dialogue.state == states[i]
    dialogue.turnBack
    check dialogue.state == DESK_FIRST and dialogue.told == some(Message.NothingToUndo.words)
    for i in 1..states.high:
      dialogue.turnBack(is_redo = true)
      check dialogue.state == states[i]


  test "act that fails leaves state, and says why":
    var dialogue = initDialogue[Desk, Act](DESK_FIRST)
    dialogue.begin(Act.Size, Medium.Keys)
    dialogue.give(initThing("cup"), Medium.Keys)
    dialogue.give(initAmount(9), Medium.Keys)
    check dialogue.state == DESK_FIRST and dialogue.undone.len == 0 and dialogue.told.isSome


  test "new act ends what could be done again":
    var dialogue = initDialogue[Desk, Act](DESK_FIRST)
    dialogue.say("move cup 22", Medium.Text)
    dialogue.turnBack
    check dialogue.redone.len == 1
    dialogue.say("move clock 22", Medium.Text)
    let after = dialogue.state
    dialogue.turnBack(is_redo = true)
    check dialogue.state == after and dialogue.told == some(Message.NothingToRedo.words)


  test "states for undo stay within their bound, by act and by whole state":
    var dialogue = initDialogue[Desk, Act](DESK_FIRST)
    for i in 0 ..< UNDO_MOST + 5:
      dialogue.say("size cup " & $(i mod 2 + 1), Medium.Text)
      check dialogue.undone.len == min(i + 1, UNDO_MOST)
    for i in 0..5:
      dialogue.replace(DESK_FIRST.ran(Act.Size, [initThing("cup"), initAmount(i mod 2 + 1)]).state)
      check dialogue.undone.len == UNDO_MOST


  test "act whose thing is missing offers way out alone":
    for (desk, line) in [(Desk(), "move"), (Desk(), "push"), (Desk(), "size"), (Desk(), "join"),
        (Desk(), "remove"), ("(desk (move cup 55))".toDesk.desk, "join cup")]:
      var dialogue = initDialogue[Desk, Act](desk)
      dialogue.say(line, Medium.Text)
      checkpoint line
      check dialogue.isWanting({Kind.Thing})
      check dialogue.choices.mapIt(it.kind) == @[Choosing.Leave]
      dialogue.step(Direction.Right, Medium.Keys)
      check dialogue.told == some(Message.NothingHere.words)


  test "act that waits for yes offers go and way out, for medium that chooses in steps":
    for (at, count) in [(0, 3), (1, 4)]:
      var dialogue = initDialogue[Desk, Act](DESK_FIRST)
      dialogue.say("remove the pictura", Medium.Voice)
      check dialogue.choices.mapIt(it.kind) == @[Choosing.Finish, Choosing.Leave]
      check dialogue.choices.mapIt(it.group) == @[0, 1]
      dialogue.pick(dialogue.choices[at], Medium.Button)
      check dialogue.state.things.len == count and dialogue.act.isNone


  test "steps go down board to its last choice, and stop there":
    var dialogue = initDialogue[Desk, Act](DESK_FIRST)
    dialogue.say("write", Medium.Text)
    dialogue.say("55", Medium.Text)
    dialogue.step(Direction.Right, Medium.Swipes)
    let last = dialogue.choices.high
    check last div COLUMNS == 4 and last mod COLUMNS == 0  # Last row holds one choice alone.
    for at in [9, 17, 25, last, last]:
      dialogue.step(Direction.Down, Medium.Swipes)
      check dialogue.cursor == at


  test "leaving drops act, its parts and thing in hand":
    var dialogue = initDialogue[Desk, Act](DESK_FIRST)
    dialogue.begin(Act.Move, Medium.Keys)
    dialogue.give(initThing("cup"), Medium.Keys)
    dialogue.leave
    check dialogue.act.isNone and dialogue.given.len == 0 and dialogue.near.isNone


  test "steps reach thing that another one covers":
    var dialogue = initDialogue[Desk, Act](DESK_FIRST)
    for told in readActs[Act]("(desk (move cup 34))", ROOT).acts:
      dialogue.begin(told.act, Medium.Text)
      for part in told.parts: dialogue.give(part, Medium.Text)
    check dialogue.state.find("34".toPoint.get) == some("cup")
    var seen: seq[string]
    for _ in 1..4:
      dialogue.step(Direction.Right, Medium.Keys)
      seen.add dialogue.near.get
    check seen.deduplicate.len == 4


suite "Internal: Program without places":
  test "lasting act stays open, and each step runs it":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.begin(Setting.Light, Medium.Keys)
    check dialogue.amount == 20
    for _ in 1..3: dialogue.step(Direction.Right, Medium.Keys)
    check dialogue.state.values[Setting.Light] == "35" and dialogue.amount == 35
    check dialogue.act == some(Setting.Light)
    check dialogue.undone.len == 3
    dialogue.leave
    check dialogue.act.isNone


  test "amount that goes below zero or holds fraction steps by its own steps":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.begin(Setting.Tilt, Medium.Keys)
    for _ in 1..3: dialogue.step(Direction.Left, Medium.Keys)
    check dialogue.state.values[Setting.Tilt] == "-1.5" and dialogue.amount == -1.5

    # Key of digit gives no whole amount there, since `2` can open `2.5`; line takes it instead.
    for setting in [Setting.Tilt, Setting.Reach]:
      dialogue.begin(setting, Medium.Keys)
      let before = dialogue.state
      check not dialogue.isTaken('2', Medium.Keys) and dialogue.state == before


    # Digit opens fraction there, or gives half of what goes below zero, so it never runs.
    var dials = initDialogue[Settings[Dial], Dial](initSettings[Dial]())
    for dial in Dial:
      dials.begin(dial, Medium.Keys)
      check not dials.isTaken('1', Medium.Keys) and dials.state == initSettings[Dial]()


  test "one button steps long amount, and takes each value of short list":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.begin(Setting.Light, Medium.Button)
    check dialogue.choices.mapIt(it.kind) == @[Choosing.Part, Choosing.Part, Choosing.Leave]
    dialogue.pick(dialogue.choices[1], Medium.Button)
    dialogue.pick(dialogue.choices[1], Medium.Button)
    check dialogue.state.values[Setting.Light] == "30"
    dialogue.begin(Setting.Shade, Medium.Button)
    for i, shade in Setting.Shade.described.names:
      dialogue.pick(dialogue.choices[i], Medium.Button)
      check dialogue.state.values[Setting.Shade] == shade


  test "words start from what stands now":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.begin(Setting.Label, Medium.Swipes)
    check dialogue.typed == "desk"
    dialogue.pick(Choice[Setting](kind: Choosing.Back), Medium.Swipes)
    dialogue.finish(Medium.Swipes)
    check dialogue.state.values[Setting.Label] == "des"


  test "letter back takes whole letter, of any alphabet, and bound counts letters":
    var dialogue = initDialogue[Lamp, Setting](initLampNamed("Café"))
    dialogue.begin(Setting.Label, Medium.Swipes)
    dialogue.pick(Choice[Setting](kind: Choosing.Back), Medium.Swipes)
    check dialogue.typed == "Caf"
    dialogue = initDialogue[Lamp, Setting](initLampNamed("настройки моей лам"))
    dialogue.begin(Setting.Label, Medium.Swipes)
    for _ in 1..4:
      dialogue.pick(Choice[Setting](kind: Choosing.Letter, letter: 'a'), Medium.Swipes)
    check dialogue.typed == "настройки моей ламaa"
    dialogue.finish(Medium.Swipes)
    check dialogue.state.values[Setting.Label] == "настройки моей ламaa"
