## Define desk, things on it, and seven actions that change it: program that tests module on places.
##   Actions use all six kinds of parameter, since settings use three alone.
##   File of desk is list of actions that lead to it from empty desk, so line and file share form.
##     Cost: page writes file anew after each action, so comment of person is lost there.
##     Cost: order counts, since place that suits small thing is past edge for large one.
##       So size stands before place, and suite holds that each desk reads back.
##   Thing is as many cells wide and high as its size, so no result depends on shape of window.
##   Thing never leaves desk: place past edge gives nearest one that holds all of it.
##   Drawn line is thing too, whose place and size follow from its stroke.
##     So person moves, pushes and removes it by same actions.
##   Each name stands once, in both languages, and works as input as page shows it.
##     Lojban here is choice of model, and no skilled reader has checked it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, sequtils, strformat, strutils]
from std/unicode import runeLen

import ../src/tailor


type  #  Define desk, and actions on it.
  Action* {.pure.} = enum  ## Define each action by its name in text.
    Move = "move"
    Push = "push"
    Size = "size"
    Join = "join"
    Draw = "draw"
    Write = "write"
    Remove = "remove"

  Look* {.pure.} = enum  ## Define what thing is, by its name in text.
    Clock = "clock"
    Picture = "picture"
    Cup = "cup"
    Note = "note"
    Line = "line"

  Thing* = object  ## Define one thing on desk.
    name*: string
    look*: Look
    at*: Point  ## Hold its middle; line derives it from stroke.
    size*: int  ## Hold cells that it is wide and high.
    text*: string  ## Hold words of note.
    stroke*: seq[Point]  ## Hold places of line.

  Desk* = object  ## Define all that stands on desk.
    things*: seq[Thing]  ## Hold things from lowest to highest.
    joins*: seq[(string, string)]  ## Hold pairs that thread joins, names in order.

  Box* = tuple[left, top, right, bottom: int]
    ## Define edges of thing in half units, so that each one is whole.


const  #  Bound things, and name what no note takes as name.
  #   Bounds were chosen by hand: largest thing leaves room for others, and stroke of 400 places
  #       keeps line of file under 3,000 letters.
  ROOT* = "desk"  ## Open list of file.
  SIZE_MOST* = 5  ## Bound size of thing.
  SIZE_NEW* = 2  ## Hold size of new thing.
  STROKE_MOST* = 400  ## Bound places of one line.
  NEAR = 14.0  ## Bound units beside line that still count as line.
  LOOKS_KEPT = {Look.Clock, Look.Picture, Look.Cup}
    ## Hold looks that stand at most once, so look names thing.
  WORDS_TAKEN* = [
    "above", "and", "back", "below", "beside", "bigger", "bottom", "bring", "cancel", "center",
    "centre", "clear", "clock", "connect", "cup", "delete", "done", "down", "draw", "eight",
    "five", "four", "from", "here", "join", "larger", "leave", "left", "line", "link", "make",
    "middle", "move", "next", "nine", "note", "one", "onto", "over", "picture", "place", "push",
    "put", "redo", "remove", "resize", "right", "seven", "shove", "side", "six", "size", "slide",
    "smaller", "take", "ten", "that", "the", "there", "this", "three", "throw", "tie", "times",
    "top", "two", "under", "undo", "with", "write",
  ]
    ## List words that name no note, since line reads them as something else.



#[ Words ]#

const  #  Name actions and things, and say why action did nothing.
  LUT_NAME_BY_ACTION*: array[Action, Words] = [
    Action.Move: ["Move", "muvdu"],
    Action.Push: ["Push", "catke"],
    Action.Size: ["Size", "barda"],
    Action.Join: ["Join", "jorne"],
    Action.Draw: ["Draw", "barna"],
    Action.Write: ["Write", "ciska"],
    Action.Remove: ["Remove", "vimcu"],
  ]
  LUT_NAME_BY_LOOK*: array[Look, Words] = [
    Look.Clock: ["clock", "junla"],
    Look.Picture: ["picture", "pixra"],
    Look.Cup: ["cup", "kabri"],
    Look.Note: ["note", "notci"],
    Look.Line: ["line", "linji"],
  ]
  SYNONYMS = [
    ("bring", Action.Move), ("clear", Action.Remove), ("connect", Action.Join),
    ("delete", Action.Remove), ("draw a line", Action.Draw), ("draw line", Action.Draw),
    ("link", Action.Join), ("make", Action.Size), ("place", Action.Move), ("put", Action.Move),
    ("resize", Action.Size), ("shove", Action.Push), ("slide", Action.Push),
    ("throw", Action.Push), ("throw away", Action.Remove), ("tie", Action.Join),
  ]
    ## List other words by which person names action.
  STEPS_SAID = [("bigger", 1), ("larger", 1), ("smaller", -1)]
    ## List words that step size.
  REFUSED_THREAD: Words = ["A thread needs two things.", "lo cilta cu nitcu re dacti"]
  REFUSED_LINE: Words = [
    &"A line holds at most {STROKE_MOST} places.", &"lo linji cu vasru su'e {STROKE_MOST} stuzi"
  ]
  REFUSED_NOTE_EMPTY: Words = ["A note needs words.", "lo notci cu nitcu lo valsi"]
  REFUSED_NOTE_LONG: Words = [
    &"A note holds at most {LETTERS_MOST} letters.", &"lo notci cu vasru su'e {LETTERS_MOST} lerfu"
  ]


func wayClosed(name: string): Words =
  ## Say that thing stands at end of its way.
  [&"The {name} cannot go further that way.", &"la'o gy. {name} .gy. na kakne lo nu muvdu"]


func nameTaken(name: string): Words =
  ## Say that two things would share one name.
  [&"Two things are called `{name}`.", &"re da se cmene zoi gy. {name} .gy."]



#[ Things ]#

func index(desk: Desk, name: string): Option[int] =
  ## Find thing by name.
  for i, thing in desk.things:
    if thing.name == name: return some(i)


func thing*(desk: Desk, name: string): Option[Thing] =
  ## Read thing by name.
  let at = desk.index(name)
  if at.isSome: some(desk.things[at.get]) else: none(Thing)


func box*(at: Point, size: int): Box =
  ## Give edges of thing.
  let (x, y, reach) = (2 * at.x + 1, 2 * at.y + 1, size * CELL)
  (x - reach, y - reach, x + reach, y + reach)


func kept*(at: Point, size: int): Point =
  ## Give nearest place where whole thing stands on desk.
  let
    least = size * CELL div 2
    most = UNITS - 1 - least
  Point(x: max(least, min(most, at.x)), y: max(least, min(most, at.y)))


func span(stroke: seq[Point]): tuple[least, most: Point] =
  ## Give least and most of stroke, each way.
  result = (stroke[0], stroke[0])
  for point in stroke:
    result.least = Point(x: min(result.least.x, point.x), y: min(result.least.y, point.y))
    result.most = Point(x: max(result.most.x, point.x), y: max(result.most.y, point.y))


func derived(thing: Thing): Thing =
  ## Give line middle and size of its stroke.
  let
    (least, most) = thing.stroke.span
    reach = max(most.x - least.x, most.y - least.y)
  result = thing
  result.at = Point(x: (least.x + most.x) div 2, y: (least.y + most.y) div 2)
  result.size = max(1, min(SIZE_MOST, (reach + CELL div 2) div CELL))


func isAt(thing: Thing, point: Point): bool =
  ## Tell whether place lies on thing; line counts near its stroke alone.
  if thing.look != Look.Line:
    let (left, top, right, bottom) = box(thing.at, thing.size)
    return 2 * point.x + 1 in left..right and 2 * point.y + 1 in top..bottom
  for i in 0 ..< thing.stroke.high:
    if point.gap(thing.stroke[i], thing.stroke[i+1]) <= NEAR * NEAR: return true


func toName(desk: Desk, look: Look, text = ""): string =
  ## Name new thing by first word of its text, else by its look and number.

  # Take first word, where nothing else has that name.
  var word = ""
  for letter in text.strip.toLowerAscii:
    if letter notin {'a'..'z'}: break
    word.add letter
  if word.len in 3..12 and word notin WORDS_TAKEN and desk.index(word).isNone: return word

  # Count on until name is free.
  result = $look
  var count = 1
  while desk.index(result).isSome:
    inc count
    result = $look & $count



#[ Changes ]#

func slid(desk: Desk, thing: Thing, direction: Direction): Point =
  ## Slide thing until edge of desk or next thing stops it; lines lie flat and stop nothing.
  let own = box(thing.at, thing.size)
  var gap =
    case direction
    of Direction.Left: own.left
    of Direction.Up: own.top
    of Direction.Right: 2 * UNITS - own.right
    of Direction.Down: 2 * UNITS - own.bottom

  # Take least gap to thing that stands in way; one that already covers this one stops nothing.
  for other in desk.things:
    if other.name == thing.name or other.look == Look.Line: continue
    let
      edge = box(other.at, other.size)
      is_beside = edge.top < own.bottom and own.top < edge.bottom
      is_above = edge.left < own.right and own.left < edge.right
      (is_in_way, ahead) =
        case direction
        of Direction.Left: (is_beside, own.left - edge.right)
        of Direction.Up: (is_above, own.top - edge.bottom)
        of Direction.Right: (is_beside, edge.left - own.right)
        of Direction.Down: (is_above, edge.top - own.bottom)
    if is_in_way and ahead >= 0: gap = min(gap, ahead)

  # Go that far, in whole units.
  let units = max(0, gap) div 2
  if units == 0: thing.at else: thing.at.stepped(direction, units)


func moved(thing: Thing, at: Point): Thing =
  ## Put middle of thing at place, all of it on desk.
  result = thing
  if thing.look != Look.Line:
    result.at = at.kept(thing.size)
    return

  # Shift whole stroke, as far as desk allows.
  let
    (least, most) = thing.stroke.span
    x = max(-least.x, min(UNITS - 1 - most.x, at.x - thing.at.x))
    y = max(-least.y, min(UNITS - 1 - most.y, at.y - thing.at.y))
  for point in result.stroke.mitems: point = Point(x: point.x + x, y: point.y + y)
  result = result.derived


func sized(thing: Thing, size: int): Thing =
  ## Give thing that size around its middle.
  result = thing
  result.size = size
  if thing.look != Look.Line:
    result.at = thing.at.kept(size)
    return

  # Scale stroke around middle that keeps it on desk.
  let
    (least, most) = thing.stroke.span
    reach = max(1, max(most.x - least.x, most.y - least.y))
    goal = min(UNITS - 1, size * CELL)
    half_x = (most.x - least.x) * goal div (2 * reach) + 1
    half_y = (most.y - least.y) * goal div (2 * reach) + 1
    middle = Point(
      x: max(half_x, min(UNITS - 1 - half_x, thing.at.x)),
      y: max(half_y, min(UNITS - 1 - half_y, thing.at.y))
    )
  for point in result.stroke.mitems:
    point = initPoint(
      middle.x + (point.x - thing.at.x) * goal div reach,
      middle.y + (point.y - thing.at.y) * goal div reach
    )

  # Merge places that small line brought together, since file holds each one once.
  result.stroke = result.stroke.deduplicate(isSorted = true)
  result = result.derived



#[ Program ]#

func needs*(action: Action): Needs =
  ## Give parameters that action takes.
  const thing = Slot(kind: Kind.Thing)
  case action
  of Action.Move: Needs(slots: @[thing, Slot(kind: Kind.Place)])
  of Action.Push: Needs(slots: @[thing, Slot(kind: Kind.Direction)])
  of Action.Size: Needs(slots: @[thing, Slot(kind: Kind.Amount, low: 1, high: SIZE_MOST)])
  of Action.Join: Needs(slots: @[thing, thing])
  of Action.Draw: Needs(slots: @[Slot(kind: Kind.Stroke)], is_making: true)
  of Action.Write:
    Needs(slots: @[Slot(kind: Kind.Place), Slot(kind: Kind.Text)], is_making: true)
  of Action.Remove: Needs(slots: @[thing])


func find*(desk: Desk, point: Point): Option[string] =
  ## Name highest thing at place; lines show over all else, so they come first.
  for is_line in [true, false]:
    for i in countdown(desk.things.high, 0):
      let thing = desk.things[i]
      if (thing.look == Look.Line) == is_line and thing.isAt(point): return some(thing.name)


func isShowing*(desk: Desk, name: string): bool =
  ## Tell whether pointer and eyes reach thing: some place of line, or middle of some cell of it.
  let thing = desk.thing(name)
  if thing.isNone: return
  let (at, size) = (thing.get.at, thing.get.size)
  if thing.get.look == Look.Line: return thing.get.stroke.anyIt(desk.find(it) == some(name))
  for row in 0..<size:
    for column in 0..<size:
      let point = Point(
        x: at.x + (2 * column + 1 - size) * CELL div 2, y: at.y + (2 * row + 1 - size) * CELL div 2
      )
      if desk.find(point) == some(name): return true


func place*(desk: Desk, name: string): Option[Point] =
  ## Give middle of thing.
  let thing = desk.thing(name)
  if thing.isSome: some(thing.get.at) else: none(Point)


func offers*(desk: Desk, action: Option[Action], given: openArray[Parameter]): seq[string] =
  ## Name things that action does not hold yet, row by row; so steps reach what lies under another.
  let held =
    if action.isNone: @[]
    else: given.filterIt(it.kind == Kind.Thing).mapIt(it.thing)
  desk.things.sortedByIt((it.at.y div CELL, it.at.x, it.name)).mapIt(it.name)
      .filterIt(it notin held)


func current*(desk: Desk, action: Action, given: openArray[Parameter]): Option[Parameter] =
  ## Give size that thing has now, where steps start.
  for parameter in given:
    if action != Action.Size or parameter.kind != Kind.Thing: continue
    let thing = desk.thing(parameter.thing)
    if thing.isSome: return some(initAmount(thing.get.size))


func ran*(
  desk: Desk, action: Action, parameters: openArray[Parameter], name = none(string)
): Outcome[Desk] =
  ## Run action with its parameters, one for each slot, in that order.
  ##   Name goes to thing that action makes.
  doAssert parameters.mapIt(it.kind) == action.needs.slots.mapIt(it.kind),
    "Action takes one parameter for each slot; got `" & action.`$`.toText(parameters) & "`."
  result.state = desk
  template refuse(message: Words) =
    ## Leave desk as it was, and say why.
    result.problem = some(message)
    return

  # Find each thing that action names.
  var things: seq[int]
  for parameter in parameters:
    if parameter.kind != Kind.Thing: continue
    let at = desk.index(parameter.thing)
    if at.isNone: refuse parameter.thing.thingUnknown
    things.add at.get
    if things.len == 1: result.thing = some(parameter.thing)

  # Change desk; thing that moves comes to top.
  case action
  of Action.Move:
    result.state.things.delete things[0]
    result.state.things.add desk.things[things[0]].moved(parameters[1].place)
  of Action.Push:
    let
      thing = desk.things[things[0]]
      goal = desk.slid(thing, parameters[1].direction)
    if goal == thing.at: refuse thing.name.wayClosed
    result.state.things[things[0]] = thing.moved(goal)
  of Action.Size:
    let
      thing = desk.things[things[0]]
      scale = Scale(low: 1, high: SIZE_MOST)
      size =
        if parameters[1].is_step: scale.stepped(float(thing.size), parameters[1].amount)
        else: scale.fitted(parameters[1].amount)
    if size.isNone: refuse scale.amountUnfit
    result.state.things[things[0]] = thing.sized(int(size.get))
  of Action.Join:
    let
      (a, b) = (parameters[0].thing, parameters[1].thing)
      pair = if a < b: (a, b) else: (b, a)
    if a == b: refuse REFUSED_THREAD
    if pair in desk.joins: result.state.joins.keepItIf(it != pair)
    else: result.state.joins.add pair
  of Action.Draw:
    let stroke = parameters[0].stroke.deduplicate(isSorted = true)
    if stroke.len < 2: refuse Message.LineNeedsPlaces.words
    if stroke.len > STROKE_MOST: refuse REFUSED_LINE
    let line = Thing(name: name.get(desk.toName(Look.Line)), look: Look.Line, stroke: stroke)
    if desk.index(line.name).isSome: refuse line.name.nameTaken
    result.state.things.add line.derived
    result.thing = some(line.name)
  of Action.Write:
    let text = parameters[1].text.strip
    if text.len == 0: refuse REFUSED_NOTE_EMPTY
    if text.runeLen > LETTERS_MOST: refuse REFUSED_NOTE_LONG
    let note = Thing(
      name: name.get(desk.toName(Look.Note, text)),
      look: Look.Note,
      size: SIZE_NEW,
      text: text,
      at: parameters[0].place.kept(SIZE_NEW)
    )
    if desk.index(note.name).isSome: refuse note.name.nameTaken
    result.state.things.add note
    result.thing = some(note.name)
  of Action.Remove:
    result.state.things.delete things[0]
    result.state.joins.keepItIf(parameters[0].thing notin [it[0], it[1]])



#[ Lines ]#

func shown*(thing: Thing, language: Language): string =
  ## Name thing: its look in that language with its number, or first word of note as written.
  if not thing.name.startsWith($thing.look): return thing.name
  LUT_NAME_BY_LOOK[thing.look][language] & thing.name[($thing.look).len .. ^1]


func phrases*(desk: Desk): seq[Phrase[Action]] =
  ## List words that name actions, and things that stand there now; "line 2" is `line2`.
  for action in Action:
    for language in Language:
      let name = LUT_NAME_BY_ACTION[action][language].toLowerAscii
      result.add Phrase[Action](words: @[name], action: some(action))
  for (text, action) in SYNONYMS:
    result.add Phrase[Action](words: text.splitWhitespace, action: some(action))
  for (word, by) in STEPS_SAID:
    let parameter = initAmount(by, is_step = true)
    result.add Phrase[Action](words: @[word], action: some(Action.Size), parameters: @[parameter])

  # Name each thing in each language, with its number apart or not.
  for thing in desk.things:
    for name in [thing.shown(Language.English), thing.shown(Language.Lojban), thing.name]:
      let
        bare = name.strip(leading = false, chars = Digits)
        number = name[bare.len .. ^1]
        parameters = @[initThing(thing.name)]
      result.add Phrase[Action](words: @[name], parameters: parameters)
      if number.len > 0: result.add Phrase[Action](words: @[bare, number], parameters: parameters)


func beside*(
  desk: Desk, name: string, direction: Direction, mover: Option[string]
): Option[Point] =
  ## Give place next to thing, where whole mover fits; new note moves where nobody is named.
  const gap = 9  #  Hold units between both edges.
  let
    thing = desk.thing(name)
    size = if mover.isSome and desk.thing(mover.get).isSome: desk.thing(mover.get).get.size
      else: SIZE_NEW
  if thing.isNone: return
  let
    units = (thing.get.size + size) * CELL div 2 + gap
    (x, y) = (thing.get.at.x, thing.get.at.y)
    point =
      case direction
      of Direction.Left: Point(x: x - units, y: y)
      of Direction.Right: Point(x: x + units, y: y)
      of Direction.Up: Point(x: x, y: y - units)
      of Direction.Down: Point(x: x, y: y + units)
    kept = point.kept(size)
    is_across = direction in {Direction.Left, Direction.Right}
    is_fit = if is_across: kept.x == point.x else: kept.y == point.y
  if is_fit: some(kept) else: none(Point)


func sought*(desk: Desk, action: Option[Action], words: seq[string]): Sought[Action] =
  ## Give each word back, since desk has no tags to look it up by.
  Sought[Action](missed: words)



#[ File ]#

func toFile*(desk: Desk): string =
  ## Write actions that lead to desk from empty one, lowest thing first.
  var lines: seq[string]
  for thing in desk.things:
    let
      name = initThing(thing.name)
      size = toText($Action.Size, [name, initAmount(thing.size)])
      move = toText($Action.Move, [name, initPlace(thing.at)])
    case thing.look
    of Look.Line: lines.add toText($Action.Draw, [initStroke(thing.stroke)], some(thing.name))
    of Look.Note:
      # New note has size of its own, so small one near edge goes there last.
      lines.add toText($Action.Write, [initPlace(thing.at), initText(thing.text)], some(thing.name))
      if thing.size != SIZE_NEW: lines.add size
      if thing.at.kept(SIZE_NEW) != thing.at: lines.add move
    else: lines.add [size, move]
  for (a, b) in desk.joins: lines.add toText($Action.Join, [initThing(a), initThing(b)])
  ROOT.toFile(lines)


func toDesk*(text: string): tuple[desk: Desk, problems: seq[Problem]] =
  ## Build desk by actions of file, from empty one.
  let read = readActions[Action](text, ROOT)
  result.problems = read.problems
  let count_read = result.problems.len
  for told in read.actions:

    # Clock, picture and cup come onto desk where file first names them.
    if told.action in {Action.Move, Action.Size}:
      for look in LOOKS_KEPT:
        if $look != told.parameters[0].thing or result.desk.index($look).isSome: continue
        let middle = Point(x: UNITS div 2, y: UNITS div 2)
        result.desk.things.add Thing(name: $look, look: look, size: SIZE_NEW, at: middle)
    let outcome = result.desk.ran(told.action, told.parameters, told.name)
    if outcome.problem.isNone: result.desk = outcome.state
    else: result.problems.add Problem(line: told.line, words: outcome.problem.get)

  # Put them in order again only where desk added some, since page copies each one on its way.
  if result.problems.len > count_read: result.problems = result.problems.inOrder


const TEXT_FIRST* = VERSION & """

(desk 1
  (size picture 3)
  (move picture 34)
  (size clock 2)
  (move clock 27)
  (write note 73 "milk, bread, ink")
  (size cup 2)
  (move cup 67)
)
"""
  ## Hold desk of new person, as file.
