## Test dialogue: each modality alone gives each action as text gives it, and two together give one.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ../../programs/desks, ../../src/tailor

import ./[lamps, samples]


type  #  Define what suite drives.
  Seat = Dialogue[Desk, Action]  ## Define dialogue of desk.
  Signals = int  ## Define count of signals that person makes.
  Way = proc (dialogue: var Seat, action: Action, parameters: seq[Parameter]): Signals {.nimcall.}
    ## Define how one modality alone gives action.


const SAMPLES = 300  #  Count random runs of actions, eight in each.

let DESK_FIRST = TEXT_FIRST.toDesk.desk  #  Hold desk that each dialogue starts from.


func initLampNamed(label: string): Lamp =
  ## Build lamp with that label.
  result = initSettings[Setting]()
  result.values[Setting.Label] = label


proc walk(dialogue: var Seat, goal: proc (dialogue: Seat): bool, direction: Direction): Signals =
  ## Step until goal stands under focus; one swipe goes any count of steps, so walk is one signal.
  if dialogue.goal: return
  for _ in 0..UNITS:
    dialogue.step(direction, Modality.Swipes)
    if dialogue.goal: return 1
  doAssert false, "Goal should lie on walk."


proc byKeys(dialogue: var Seat, action: Action, parameters: seq[Parameter]): Signals =
  ## Press letter of action, then arrows, digits and Enter.
  dialogue.begin(action, Modality.Keys)
  result = 1
  for parameter in parameters:
    case parameter.kind
    of Kind.Thing:
      while dialogue.near != some(parameter.thing):
        dialogue.step(Direction.Right, Modality.Keys)
        inc result
      dialogue.take(Modality.Keys)
      inc result
    of Kind.Place:
      for digit in parameter.place.toDigits: check dialogue.isTaken(digit, Modality.Keys)
      dialogue.take(Modality.Keys)
      result += parameter.place.toDigits.len + 1
    of Kind.Direction:
      dialogue.step(parameter.direction, Modality.Keys)
      inc result
    of Kind.Amount:
      check dialogue.isTaken(char(parameter.amount + ord('0')), Modality.Keys)
      inc result
    of Kind.Text:
      dialogue.give(parameter, Modality.Keys)
      result += parameter.text.len + 1
    of Kind.Stroke:
      # Same place taken twice ends stroke.
      for point in parameter.stroke & parameter.stroke[^1]:
        for digit in point.toDigits: check dialogue.isTaken(digit, Modality.Keys)
        dialogue.take(Modality.Keys)
        result += point.toDigits.len + 1


proc bySwipes(dialogue: var Seat, action: Action, parameters: seq[Parameter]): Signals =
  ## Give action by swipes and taps alone.
  proc tap(dialogue: var Seat): Signals =
    ## Take what stands under focus.
    dialogue.take(Modality.Swipes)
    1
  proc reach(dialogue: var Seat, at: Point): Signals =
    ## Bring focus to cell, first across and then down, and take it.
    let
      across = if at.x > dialogue.focus.x: Direction.Right else: Direction.Left
      down = if at.y > dialogue.focus.y: Direction.Down else: Direction.Up
    result += dialogue.walk(proc (dialogue: Seat): bool = dialogue.focus.x == at.x, across)
    result += dialogue.walk(proc (dialogue: Seat): bool = dialogue.focus.y == at.y, down)
    result += dialogue.tap
  proc choose(dialogue: var Seat, at, columns: int): Signals =
    ## Bring cursor to choice, by rows and then along row, and take it.
    let down = if at > dialogue.cursor: Direction.Down else: Direction.Up
    result += dialogue.walk(
      proc (dialogue: Seat): bool = dialogue.cursor div columns == at div columns, down)
    let across = if at > dialogue.cursor: Direction.Right else: Direction.Left
    result += dialogue.walk(proc (dialogue: Seat): bool = dialogue.cursor == at, across)
    result += dialogue.tap

  # Tap opens names of actions.
  result += dialogue.tap
  result += dialogue.choose(ord(action), ord(Action.high) + 1)
  for i in 0..parameters.high:
    let parameter = parameters[i]
    case parameter.kind
    of Kind.Thing:
      result += dialogue.walk(
        proc (dialogue: Seat): bool = dialogue.near == some(parameter.thing), Direction.Right)
      result += dialogue.tap
    of Kind.Place:
      dialogue.focus = dialogue.focus.toCell
      result += dialogue.reach(parameter.place)
    of Kind.Direction:
      dialogue.step(parameter.direction, Modality.Swipes)
      inc result
    of Kind.Amount:
      let direction = if parameter.amount > dialogue.amount: Direction.Right else: Direction.Left
      result += dialogue.walk(
        proc (dialogue: Seat): bool = dialogue.amount == parameter.amount, direction)
      result += dialogue.tap
    of Kind.Text:
      let letters = LUT_LETTERS_BY_BOARD[Board.Small]
      for letter in parameter.text: result += dialogue.choose(letters.find(letter), COLUMNS)
      result += dialogue.choose(letters.len + 1, COLUMNS)
    of Kind.Stroke:
      dialogue.focus = dialogue.focus.toCell
      for point in parameter.stroke: result += dialogue.reach(point)
      result += dialogue.tap


proc byButton(dialogue: var Seat, action: Action, parameters: seq[Parameter]): Signals =
  ## Press one button at right moment: on group first, then on choice in it; count waits.
  proc press(dialogue: var Seat, is_goal: proc (choice: Choice[Action]): bool): Signals =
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
    dialogue.pick(goal, Modality.Button)
  proc isFinish(choice: Choice[Action]): bool = choice.kind == Choosing.Finish
    ## Tell whether choice ends stroke or words.

  result += dialogue.press(
    proc (choice: Choice[Action]): bool =
      choice.kind == Choosing.Action and choice.action == action)
  for i in 0..parameters.high:
    let parameter = parameters[i]
    case parameter.kind
    of Kind.Text:
      for at in 0..parameter.text.high:
        let letter = parameter.text[at]
        result += dialogue.press(proc (choice: Choice[Action]): bool =
          choice.kind == Choosing.Letter and choice.letter == letter)
      result += dialogue.press(isFinish)
    of Kind.Stroke:
      for at in 0..parameter.stroke.high:
        let point = initPlace(parameter.stroke[at])
        result += dialogue.press(proc (choice: Choice[Action]): bool =
          choice.kind == Choosing.Parameter and choice.parameter == point)
      result += dialogue.press(isFinish)
    else:
      result += dialogue.press(proc (choice: Choice[Action]): bool =
        choice.kind == Choosing.Parameter and choice.parameter == parameter)


proc checkAlone(modality: Modality, way: Way, action: Action, signals_most: Signals) =
  ## Hold that modality alone gives action with each of its parameters as text does.
  ##   Count of its signals stays within bound.
  for parameters in DESK_FIRST.parametersAll(action):
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    let
      signals = dialogue.way(action, parameters)
      expected = DESK_FIRST.ran(action, parameters)
    checkpoint toText($action, parameters)
    check dialogue.state == expected.state and dialogue.action.isNone
    check dialogue.told == expected.problem
    check signals <= signals_most
    if expected.problem.isNone:
      let ran = dialogue.last.get
      check ran.given.allIt(it.by == modality) and ran.by_action == modality and
          ran.by_activation == modality


suite "Internal: One modality alone":
  # Bound of signals is most that any parameter took on 2026-12-28, so slower way shows here.
  test "keys give each action":
    for (action, most) in [(Action.Move, 9), (Action.Push, 7), (Action.Size, 7), (Action.Join, 10),
        (Action.Draw, 13), (Action.Write, 14), (Action.Remove, 6)]:
      checkAlone(Modality.Keys, byKeys, action, most)


  test "swipes and taps give each action":
    for (action, most) in [(Action.Move, 8), (Action.Push, 6), (Action.Size, 7), (Action.Join, 7),
        (Action.Draw, 14), (Action.Write, 34), (Action.Remove, 5)]:
      checkAlone(Modality.Swipes, bySwipes, action, most)


  test "one button gives each action":
    for (action, most) in [(Action.Move, 23), (Action.Push, 10), (Action.Size, 12),
        (Action.Join, 11), (Action.Draw, 45), (Action.Write, 88), (Action.Remove, 11)]:
      checkAlone(Modality.Button, byButton, action, most)


suite "Internal: Two modalities together":
  test "eyes aim, and nothing runs until key takes":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    dialogue.begin(Action.Move, Modality.Keys)
    dialogue.aim("27".toPoint.get, Modality.Eyes)
    check dialogue.state == DESK_FIRST and dialogue.isWanting({Kind.Thing})
    dialogue.take(Modality.Keys)
    for cell in toCells():
      dialogue.aim(cell, Modality.Eyes)
      check dialogue.state == DESK_FIRST
    dialogue.aim("73".toPoint.get, Modality.Eyes)
    dialogue.take(Modality.Keys)
    check dialogue.state.place("clock") == "73".toPoint
    let ran = dialogue.last.get
    check ran.given.allIt(it.by == Modality.Eyes) and ran.by_activation == Modality.Keys


  test "one key names action on thing that eyes look at":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    dialogue.aim("67".toPoint.get, Modality.Eyes)
    dialogue.beginNear(Action.Remove, Modality.Keys)
    check dialogue.state.thing("cup").isNone
    check dialogue.last.get.given[0].by == Modality.Eyes and
        dialogue.last.get.by_action == Modality.Keys


  test "thing and action come in either order, each from any modality":
    for first in Modality:
      for second in Modality:
        var (a, b) =
          (initDialogue[Desk, Action](DESK_FIRST), initDialogue[Desk, Action](DESK_FIRST))
        a.begin(Action.Size, first)
        a.give(initThing("cup"), second)
        b.give(initThing("cup"), second)
        b.begin(Action.Size, first)
        a.give(initAmount(3), second)
        b.give(initAmount(3), second)
        check a.state == b.state and a.state.thing("cup").get.size == 3
        check a.last.get.by_action == first and b.last.get.by_action == first


  test "direction stands for place one cell away, and spare thing for its own place":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    dialogue.give(initThing("cup"), Modality.Touch)
    dialogue.begin(Action.Move, Modality.Voice)
    dialogue.give(initDirection(Direction.Left), Modality.Voice)
    check dialogue.state.place("cup") == "66".toPoint
    dialogue.begin(Action.Move, Modality.Voice)
    dialogue.give(initThing("cup"), Modality.Voice, is_activating = false)
    dialogue.give(initThing("note"), Modality.Voice)
    check dialogue.state.place("cup") == DESK_FIRST.place("note")


suite "Internal: Dialogue":
  test "undo gives back each state, and redo leads on":
    var
      dialogue = initDialogue[Desk, Action](DESK_FIRST)
      states = @[DESK_FIRST]
    let text = "(desk (move cup 22) (push cup right) (write 82 \"tea\") (remove clock))"
    for told in readActions[Action](text, ROOT).actions:
      dialogue.begin(told.action, Modality.Text)
      for parameter in told.parameters: dialogue.give(parameter, Modality.Text)
      states.add dialogue.state
    for i in countdown(states.high - 1, 0):
      dialogue.turnBack
      check dialogue.state == states[i]
    dialogue.turnBack
    check dialogue.state == DESK_FIRST and dialogue.told == some(Message.NothingToUndo.words)
    for i in 1..states.high:
      dialogue.turnBack(is_redo = true)
      check dialogue.state == states[i]


  test "action that fails leaves state, and says why":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    dialogue.begin(Action.Size, Modality.Keys)
    dialogue.give(initThing("cup"), Modality.Keys)
    dialogue.give(initAmount(9), Modality.Keys)
    check dialogue.state == DESK_FIRST and dialogue.undone.len == 0 and dialogue.told.isSome
    check dialogue.runs == 0 and dialogue.last.isNone


  test "new action ends what could be done again":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    dialogue.say("move cup 22", Modality.Text)
    dialogue.turnBack
    check dialogue.redone.len == 1
    dialogue.say("move clock 22", Modality.Text)
    let after = dialogue.state
    dialogue.turnBack(is_redo = true)
    check dialogue.state == after and dialogue.told == some(Message.NothingToRedo.words)


  test "state of other tab is step of undo, and action in making goes on over it":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    let
      first = dialogue.state
      other = first.ran(Action.Move, [initThing("clock"), initPlace("52".toPoint.get)]).state
    dialogue.begin(Action.Write, Modality.Keys)
    dialogue.give(initPlace("15".toPoint.get), Modality.Keys)
    dialogue.typed = "tea and mi"
    dialogue.join(other)
    check dialogue.state == other and dialogue.typed == "tea and mi"
    check dialogue.action == some(Action.Write) and dialogue.given.len == 1
    dialogue.give(initText("tea and milk"), Modality.Keys)
    check "(move clock 52)" in dialogue.state.toFile and "tea and milk" in dialogue.state.toFile
    dialogue.turnBack
    check dialogue.state == other
    dialogue.turnBack
    check dialogue.state == first

    # Thing that other tab took away is refused as action runs.
    dialogue.begin(Action.Move, Modality.Keys)
    dialogue.give(initThing("clock"), Modality.Keys)
    dialogue.join(first.ran(Action.Remove, [initThing("clock")]).state)
    dialogue.give(initPlace("52".toPoint.get), Modality.Keys)
    check dialogue.told.isSome and "clock" notin dialogue.state.toFile


  test "states for undo stay within their bound, by action and by whole state":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    for i in 0 ..< UNDO_MOST + 5:
      dialogue.say("size cup " & $(i mod 2 + 1), Modality.Text)
      check dialogue.undone.len == min(i + 1, UNDO_MOST)
    for i in 0..5:
      dialogue.replace(
        DESK_FIRST.ran(Action.Size, [initThing("cup"), initAmount(i mod 2 + 1)]).state)
      check dialogue.undone.len == UNDO_MOST


  test "action whose thing is missing offers way out alone":
    for (desk, line) in [(Desk(), "move"), (Desk(), "push"), (Desk(), "size"), (Desk(), "join"),
        (Desk(), "remove"), ("(desk (move cup 55))".toDesk.desk, "join cup")]:
      var dialogue = initDialogue[Desk, Action](desk)
      dialogue.say(line, Modality.Text)
      checkpoint line
      check dialogue.isWanting({Kind.Thing})
      check dialogue.choices.mapIt(it.kind) == @[Choosing.Leave]
      dialogue.step(Direction.Right, Modality.Keys)
      check dialogue.told == some(Message.NothingHere.words)


  test "action that waits for yes offers activation and way out, for modality that steps":
    for (at, count) in [(0, 3), (1, 4)]:
      var dialogue = initDialogue[Desk, Action](DESK_FIRST)
      dialogue.say("remove the pictura", Modality.Voice)
      check dialogue.choices.mapIt(it.kind) == @[Choosing.Finish, Choosing.Leave]
      check dialogue.choices.mapIt(it.group) == @[0, 1]
      dialogue.pick(dialogue.choices[at], Modality.Button)
      check dialogue.state.things.len == count and dialogue.action.isNone


  test "steps go down board to its last choice, and stop there":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    dialogue.say("write", Modality.Text)
    dialogue.say("55", Modality.Text)
    for _ in 1..2: dialogue.step(Direction.Right, Modality.Swipes)
    let last = dialogue.choices.high
    check last div COLUMNS == 4 and last mod COLUMNS == 1  # Last row holds two choices alone.
    for at in [10, 18, 26, last, last]:
      dialogue.step(Direction.Down, Modality.Swipes)
      check dialogue.cursor == at


  test "boards give each letter by steps and by one button, and hold no letter twice":
    for letters in LUT_LETTERS_BY_BOARD: check letters.deduplicate.len == letters.len
    for modality in [Modality.Swipes, Modality.Button]:
      for board in Board:
        for letter in LUT_LETTERS_BY_BOARD[board]:
          var dialogue = initDialogue[Desk, Action](DESK_FIRST)
          dialogue.say("write", Modality.Text)
          dialogue.say("55", Modality.Text)
          proc take(is_goal: proc (choice: Choice[Action]): bool) =
            ## Go to choice by rows and then by letters, or press button on it, and take it.
            let at = dialogue.choices.mapIt(is_goal(it)).find(true)
            if modality == Modality.Button:
              dialogue.pick(dialogue.choices[at], modality)
              return
            while dialogue.cursor div COLUMNS != at div COLUMNS:
              dialogue.step((if dialogue.cursor < at: Direction.Down else: Direction.Up), modality)
            while dialogue.cursor != at:
              dialogue.step(
                (if dialogue.cursor < at: Direction.Right else: Direction.Left), modality)
            dialogue.take(modality)
          for _ in 1..ord(board):
            take(proc (choice: Choice[Action]): bool = choice.kind == Choosing.Turn)
          checkpoint $letter
          check dialogue.board == board
          take(proc (choice: Choice[Action]): bool =
            choice.kind == Choosing.Letter and choice.letter == letter)
          check dialogue.typed == $letter and dialogue.board == board


  test "turning goes over each board and back, and new words start on small letters":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    for _ in 1..2:
      dialogue.say("write", Modality.Text)
      dialogue.say("55", Modality.Text)
      check dialogue.board == Board.Small
      dialogue.pick(Choice[Action](kind: Choosing.Turn), Modality.Eyes)
      check dialogue.board == Board.Capitals and dialogue.typed == ""
      dialogue.leave
    check Board.toSeq.mapIt(it.next) == @[Board.Capitals, Board.Signs, Board.Small]
    check Board.toSeq.mapIt(it.sample) == @["abc", "ABC", "012"]
    check Board.toSeq.mapIt(it.shown[Language.English]) ==
        @["Small letters", "Capitals", "Digits and signs"]


  test "turn and way out stand in groups of their own, so one button takes each at once":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    dialogue.say("write", Modality.Text)
    dialogue.say("55", Modality.Text)
    for kind in [Choosing.Turn, Choosing.Leave]:
      let group = dialogue.choices.filterIt(it.kind == kind)[0].group
      checkpoint $kind
      check dialogue.choices.countIt(it.group == group) == 1


  test "line that fails leaves words, board and action as they stood":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    dialogue.say("write", Modality.Text)
    dialogue.say("55", Modality.Text)
    dialogue.pick(Choice[Action](kind: Choosing.Turn), Modality.Eyes)
    dialogue.pick(dialogue.choices[0], Modality.Eyes)
    dialogue.say("(size cup 99)", Modality.Keys)
    check dialogue.told.isSome and dialogue.action == some(Action.Write)
    check dialogue.typed == "A" and dialogue.board == Board.Capitals


  test "leaving drops action, its parameters and held thing":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    dialogue.begin(Action.Move, Modality.Keys)
    dialogue.give(initThing("cup"), Modality.Keys)
    dialogue.leave
    check dialogue.action.isNone and dialogue.given.len == 0 and dialogue.near.isNone


  test "steps reach thing that another one covers":
    var dialogue = initDialogue[Desk, Action](DESK_FIRST)
    for told in readActions[Action]("(desk (move cup 34))", ROOT).actions:
      dialogue.begin(told.action, Modality.Text)
      for parameter in told.parameters: dialogue.give(parameter, Modality.Text)
    check dialogue.state.find("34".toPoint.get) == some("cup")
    var seen: seq[string]
    for _ in 1..4:
      dialogue.step(Direction.Right, Modality.Keys)
      seen.add dialogue.near.get
    check seen.deduplicate.len == 4


suite "Internal: Program without places":
  test "lasting action stays open, and each step runs it":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.begin(Setting.Light, Modality.Keys)
    check dialogue.amount == 20
    for _ in 1..3: dialogue.step(Direction.Right, Modality.Keys)
    check dialogue.state.values[Setting.Light] == "35" and dialogue.amount == 35
    check dialogue.action == some(Setting.Light)
    check dialogue.undone.len == 3
    dialogue.leave
    check dialogue.action.isNone


  test "action that changes nothing to see leaves no step, so undo takes back last change":
    # Person can choose value that shows already, and file alone takes that.
    var generator = initRand(0)
    for _ in 1..SAMPLES:
      var
        dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
        seen = @[dialogue.state.values]
      for i in 1..8:
        let setting = generator.sample([Setting.Shade, Setting.Timer, Setting.Glow])
        dialogue.begin(setting, Modality.Keys)
        dialogue.give(initThing(generator.sample(setting.described.names)), Modality.Keys)
        check dialogue.last.get.action == setting and dialogue.told.isNone and dialogue.runs == i
        check setting in dialogue.state.chosen
        if dialogue.state.values != seen[^1]: seen.add dialogue.state.values
      for i in countdown(seen.high - 1, 0):
        dialogue.turnBack
        check dialogue.state.values == seen[i]
      check dialogue.undone.len == 0

      # What was taken back comes again, also after action that changes nothing.
      if seen.len < 3: continue
      dialogue.turnBack(is_redo = true)
      dialogue.begin(Setting.Glow, Modality.Keys)
      dialogue.give(dialogue.state.parameter(Setting.Glow), Modality.Keys)
      check dialogue.state.values == seen[1] and dialogue.redone.len == seen.high - 1


  test "changes of one group in row are one step, and group that leads back leaves none":
    proc run(changes: openArray[(string, int)], undone: openArray[int]) =
      ## Set light by each change in its group, and hold what each undo gives back.
      var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
      for (group, light) in changes:
        dialogue.group_undo = group
        dialogue.say("light " & $light, Modality.Touch)
        dialogue.group_undo = ""
      checkpoint $changes
      check dialogue.undone.len == undone.len
      for light in undone:
        dialogue.turnBack
        check dialogue.state.values[Setting.Light] == $light
    run([("a", 25), ("a", 30), ("a", 35)], [20])
    run([("a", 25), ("a", 30), ("b", 35)], [30, 20])
    run([("a", 25), ("", 30), ("a", 35)], [30, 25, 20])
    run([("", 25), ("", 30)], [25, 20])
    # Group that starts with no change takes no step of another one with it.
    run([("", 25), ("a", 25), ("a", 30), ("a", 35)], [25, 20])
    # Slider that comes back to its start leaves nothing to undo, and can go away again.
    run([("", 25), ("a", 30), ("a", 25)], [20])
    run([("", 25), ("a", 30), ("a", 25), ("a", 35), ("a", 40)], [25, 20])


  test "group stays one step at bound of states, and undo ends it":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    for i in 0..UNDO_MOST: dialogue.say("light " & $(25 + i mod 2 * 5), Modality.Text)
    let before = dialogue.state
    dialogue.group_undo = "a"
    for light in [35, 40, 45]: dialogue.say("light " & $light, Modality.Touch)
    check dialogue.undone.len == UNDO_MOST
    dialogue.turnBack
    check dialogue.state == before
    dialogue.say("light 50", Modality.Touch)
    dialogue.turnBack
    check dialogue.state == before


  test "amount that goes below zero or holds fraction steps by its own steps":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.begin(Setting.Tilt, Modality.Keys)
    for _ in 1..3: dialogue.step(Direction.Left, Modality.Keys)
    check dialogue.state.values[Setting.Tilt] == "-1.5" and dialogue.amount == -1.5

    # Key of digit gives no whole amount there, since `2` can open `2.5`; line takes it instead.
    for setting in [Setting.Tilt, Setting.Reach]:
      dialogue.begin(setting, Modality.Keys)
      let before = dialogue.state
      check not dialogue.isTaken('2', Modality.Keys) and dialogue.state == before


    # Digit opens fraction there, or gives half of what goes below zero, so it never runs.
    var dials = initDialogue[Settings[Dial], Dial](initSettings[Dial]())
    for dial in Dial:
      dials.begin(dial, Modality.Keys)
      check not dials.isTaken('1', Modality.Keys) and dials.state == initSettings[Dial]()


  test "one button steps long amount, and takes each value of short list":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.begin(Setting.Light, Modality.Button)
    check dialogue.choices.mapIt(it.kind) ==
        @[Choosing.Parameter, Choosing.Parameter, Choosing.Leave]
    dialogue.pick(dialogue.choices[1], Modality.Button)
    dialogue.pick(dialogue.choices[1], Modality.Button)
    check dialogue.state.values[Setting.Light] == "30"
    dialogue.begin(Setting.Shade, Modality.Button)
    for i, shade in Setting.Shade.described.names:
      dialogue.pick(dialogue.choices[i], Modality.Button)
      check dialogue.state.values[Setting.Shade] == shade


  test "words start from what stands now":
    var dialogue = initDialogue[Lamp, Setting](initSettings[Setting]())
    dialogue.begin(Setting.Label, Modality.Swipes)
    check dialogue.typed == "desk"
    dialogue.pick(Choice[Setting](kind: Choosing.Back), Modality.Swipes)
    dialogue.finish(Modality.Swipes)
    check dialogue.state.values[Setting.Label] == "des"


  test "letter back takes whole letter, of any alphabet, and bound counts letters":
    var dialogue = initDialogue[Lamp, Setting](initLampNamed("Café"))
    dialogue.begin(Setting.Label, Modality.Swipes)
    dialogue.pick(Choice[Setting](kind: Choosing.Back), Modality.Swipes)
    check dialogue.typed == "Caf"
    dialogue = initDialogue[Lamp, Setting](initLampNamed("настройки моей лам"))
    dialogue.begin(Setting.Label, Modality.Swipes)
    for _ in 1..4:
      dialogue.pick(Choice[Setting](kind: Choosing.Letter, letter: 'a'), Modality.Swipes)
    check dialogue.typed == "настройки моей ламaa"
    dialogue.finish(Modality.Swipes)
    check dialogue.state.values[Setting.Label] == "настройки моей ламaa"
