## Test desk: each action keeps it whole, and its file gives same desk back.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ../../programs/desks, ../../src/tailor

const
  SAMPLES = 2000  #  Count actions of random walk.
  FLOOR = 1200  #  Bound actions that have to run, so that refusals hide nothing.
  THINGS = 3..12  #  Bound things of random desk, so that walk neither ends nor crowds.
  TEXTS = ["milk \"two\"", "call (him)", "a", "tea # 4", "note", "tea, milk"]
    #  List words of notes, with bytes that text escapes.
  STROKE = 2..10  #  Bound places of random stroke.


proc parametersRandom(generator: var Rand, desk: Desk, action: Action): seq[Parameter] =
  ## Give random parameters that action takes, each thing out of desk.
  proc pointRandom(generator: var Rand): Point =
    ## Give any place.
    Point(x: generator.rand(UNITS - 1), y: generator.rand(UNITS - 1))
  for slot in action.needs.slots:
    result.add(
      case slot.kind
      of Kind.Thing: initThing(generator.sample(desk.things).name)
      of Kind.Place: initPlace(generator.pointRandom)
      of Kind.Direction: initDirection(generator.sample(Direction.toSeq))
      of Kind.Amount: initAmount(generator.rand(slot.low .. slot.high))
      of Kind.Text: initText(generator.sample(TEXTS))
      of Kind.Stroke:
        initStroke(newSeqWith(generator.rand(STROKE), generator.pointRandom))
    )


func isWhole(desk: Desk): bool =
  ## Tell whether each thing stands on desk, once by name, and each thread holds two of them.
  for thing in desk.things:
    let edge = box(thing.at, thing.size)
    if thing.look == Look.Line:
      if not thing.stroke.allIt(it == initPoint(it.x, it.y)): return false
    elif min(edge.left, edge.top) < 0 or max(edge.right, edge.bottom) > 2 * UNITS: return false
  let names = desk.things.mapIt(it.name)
  names.deduplicate.len == names.len and desk.joins.allIt(it[0] in names and it[1] in names)


suite "Internal: Desk":
  test "desk of new person reads whole":
    let read = TEXT_FIRST.toDesk
    check read.problems.len == 0
    check read.desk.toFile == TEXT_FIRST


  test "random actions keep desk whole, and its file gives same desk back":
    var
      generator = initRand(0)
      desk = TEXT_FIRST.toDesk.desk
      count = 0
    for _ in 1..SAMPLES:
      let action = generator.sample(Action.toSeq)
      if action == Action.Remove and desk.things.len <= THINGS.a: continue
      if action in {Action.Draw, Action.Write} and desk.things.len >= THINGS.b: continue

      # Refused action leaves desk alone, and other one leaves desk that reads back.
      let outcome = desk.ran(action, generator.parametersRandom(desk, action))
      if outcome.problem.isSome:
        check outcome.state == desk
        continue
      desk = outcome.state
      inc count
      check desk.isWhole
      let read = desk.toFile.toDesk
      check read.problems.len == 0 and read.desk == desk
    check count >= FLOOR


  test "pushed thing touches edge or next thing, and covers none that it did not cover":
    var generator = initRand(0)
    func isOver(a, b: Thing): bool =
      ## Tell whether two things lie over each other.
      let (first, last) = (box(a.at, a.size), box(b.at, b.size))
      first.left < last.right and last.left < first.right and
          first.top < last.bottom and last.top < first.bottom
    for _ in 1..SAMPLES:
      var desk = Desk()
      for name in ["clock", "cup", "picture"]:
        let at = Point(x: generator.rand(121..607), y: generator.rand(121..607))
        desk.things.add Thing(name: name, look: Look.Clock, size: generator.rand(1..3), at: at)
      let
        direction = generator.sample(Direction.toSeq)
        pushed = desk.ran(Action.Push, [initThing("clock"), initDirection(direction)])
      for i in 1..2:
        if desk.things[0].isOver(desk.things[i]): continue
        check not pushed.state.things[0].isOver(pushed.state.things[i])
      let again = pushed.state.ran(Action.Push, [initThing("clock"), initDirection(direction)])
      check again.problem.isSome


  test "file of desk can hold one action many times, and names no such one":
    let read = "(desk 1 (move cup 22) (move cup 34) (move cup 45))".toDesk
    check read.problems.len == 0 and read.desk.place("cup") == "45".toPoint


  test "broken node of file loses itself alone, and is named at its line":
    let read = TEXT_FIRST.replace("(move cup 67)", "(move cup 60)").toDesk
    check read.problems.mapIt(it.line) == @[9]
    check read.desk.things.mapIt(it.name) == @["picture", "clock", "note", "cup"]
    let other = TEXT_FIRST.replace("(size cup 2)", "(fly cup) (size lamp 2) (size cup)").toDesk
    check other.problems.len == 3


  test "problems of desk come in order of its lines":
    let read = "(desk 1\n (move clock 45)\n (move lamp 12)\n (turn clock)\n word\n)".toDesk
    check read.problems.mapIt(it.line) == @[3, 4, 5]


  test "note takes its first word as name, save word that line reads":
    let
      desk = TEXT_FIRST.toDesk.desk
      place = initPlace(Point(x: 100, y: 100))
    for (text, name) in [("milk at ten", "milk"), ("Milk", "milk"), ("7 eggs", "note2"),
        ("clock", "note2"), ("to Anna", "note2")]:
      check desk.ran(Action.Write, [place, initText(text)]).thing == some(name)
    for word in WORDS_TAKEN:
      check desk.ran(Action.Write, [place, initText(word)]).thing == some("note2")


  test "action that makes thing names it by any words, and file gives them back":
    for name in ["tea", "Alice's Adventures", "2nd note", "жук", "a (b) #c", "\"x\""]:
      let
        place = [initPlace(Point(x: 300, y: 300)), initText("milk")]
        stroke = [initStroke(@["22".toPoint.get, "28".toPoint.get])]
      checkpoint name
      for (action, parameters) in [(Action.Write, place.toSeq), (Action.Draw, stroke.toSeq)]:
        let desk = Desk().ran(action, parameters, some(name)).state
        check desk.things.mapIt(it.name) == @[name]
        let read = desk.toFile.toDesk
        check read.problems.len == 0 and read.desk == desk


  test "note counts its letters, of any alphabet":
    let (desk, place) = (TEXT_FIRST.toDesk.desk, initPlace(Point(x: 100, y: 100)))
    check desk.ran(Action.Write, [place, initText("ж".repeat(LETTERS_MOST))]).problem.isNone
    check desk.ran(Action.Write, [place, initText("ж".repeat(LETTERS_MOST + 1))]).problem.isSome


  test "thing that another one covers whole shows nowhere":
    var desk = TEXT_FIRST.toDesk.desk
    for thing in desk.things: check desk.isShowing(thing.name)
    const text = "(desk (move cup 34) (draw 22 28) (move picture 34))"
    for told in readActions[Action](text, ROOT).actions:
      desk = desk.ran(told.action, told.parameters).state
    for thing in desk.things: check desk.isShowing(thing.name) == (thing.name != "cup")


  test "line follows move, size and push as thing does":
    const text = "(desk (draw 22 24 44) (move line 55) (size line +1) (push line left))"
    var desk = TEXT_FIRST.toDesk.desk
    for told in readActions[Action](text, ROOT).actions:
      let outcome = desk.ran(told.action, told.parameters)
      check outcome.problem.isNone
      desk = outcome.state
    let line = desk.thing("line").get
    check line.stroke.mapIt(it.x).min == 0 and line.size == 3
