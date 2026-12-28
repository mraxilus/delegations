## Gather parts of one act from every medium, and run act that is whole.
##   Act runs once each part is there and somebody gave deliberate signal, which is its go.
##   Every medium makes same few signals: `begin` act, `give` part, `aim` hand, `step`, `take`.
##     So page holds no rule of any act, and suite drives each medium with no page.
##
##   |---------|---------------------------------------------------|---------------------|
##   | Signal  | Says                                              | Runs act            |
##   |---------|---------------------------------------------------|---------------------|
##   | `begin` | which act, for thing in hand where there is one   | where thing is last |
##   | `give`  | one part, whole                                   | where part was last |
##   | `aim`   | where hand stands                                 | never               |
##   | `step`  | next thing, act, amount, letter or cell           | as direction alone  |
##   | `take`  | what hand or step stands on, as part wanted next  | where part was last |
##   |---------|---------------------------------------------------|---------------------|
##
##   Hand is one place that all media share; eyes, arrows, swipes and digits all move it.
##     So eyes aim and key takes, and act cannot tell that two media made it.
##     Medium that takes hand where nobody moved it since act began gives that part itself.
##   Aim is no go, since eyes also look at what they do not want.
##   Same place taken twice ends stroke, so one signal both adds to line and ends it.
##   Whoever can only step and take reaches each act, and suite walks each one so.
##
##   Program is state `S` and enum of acts `A`, and gives these routines, which stand in its module.
##
##   |------------------------------|----------------------------------------------------------|
##   | Routine                      | Gives                                                    |
##   |------------------------------|----------------------------------------------------------|
##   | `needs(act)`                 | parts that act takes (`Needs`)                           |
##   | `offers(state, act, given)`  | names of things that act takes next, as person reads     |
##   | `ran(state, act, parts)`     | state after act, or reason of refusal (`Outcome`)        |
##   | `find(state, point)`         | name of thing at place                                   |
##   | `place(state, name)`         | middle of thing; none where program has no places        |
##   | `current(state, act, given)` | part that act would leave as it is, where steps start    |
##   |------------------------------|----------------------------------------------------------|
##
##   Reader of lines asks for three more (`lines.nim`).
##   Cost: compiler names missing routine only where dialogue first calls it.
##   Cost: act that starts over loses parts that person gave, save thing in hand.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]
from std/unicode import lastRune, runeLen

import ./[parts, places, words]


type  #  Define media, signals and dialogue.
  Medium* {.pure.} = enum  ## Define way by which person gives part of act.
    Touch, Keys, Text, Voice, Eyes, Swipes, Button

  Given* = object  ## Define part with medium that gave it.
    part*: Part
    by*: Medium

  Ran*[A] = object  ## Define act that ran last, for person to read.
    act*: A
    given*: seq[Given]
    by_act*, by_go*: Medium

  Choosing* {.pure.} = enum  ## Define what choice stands for.
    Act, Part, Letter, Back, Finish, Undo, Leave

  Choice*[A] = object  ## Define one thing on offer, for medium that chooses in steps.
    group*: int  ## Hold group that one button steps through first.
    case kind*: Choosing
    of Choosing.Act: act*: A
    of Choosing.Part: part*: Part
    of Choosing.Letter: letter*: char
    else: discard

  Pointed* = object  ## Define where hand stood as person said "this" or "here".
    at*: Point
    near*: Option[string]
    by*: Medium

  Dialogue*[S, A] = object  ## Define state of program, act in making, and hand.
    state*: S
    act*: Option[A]
    by_act*: Medium
    given*: seq[Given]  ## Hold parts so far; thing alone may stand here before its act.
    hand*: Point
    near*: Option[string]  ## Name thing that hand is on.
    by_hand*: Option[Medium]  ## Hold who aimed since act began.
    pointed*: seq[Pointed]  ## Hold hand at each word of line that points, in order.
    is_choosing*: bool  ## Tell whether steps walk over names of acts.
    cursor*: int  ## Hold which act or letter steps stand on.
    amount*: int  ## Hold amount that steps stand on.
    typed*: string  ## Hold words so far.
    traced*: seq[Point]  ## Hold places of stroke so far.
    digits*: string  ## Hold digits so far, where they give place.
    told*: Option[Words]  ## Hold what dialogue says of last signal.
    is_refused*: bool
      ## Tell whether last line was read whole and named act, and yet act refused it.
    between*: seq[A]  ## Hold acts that last line fits alike.
    last*: Option[Ran[A]]
    undone*, redone*: seq[S]


const  #  Hold board of letters, and bounds.
  LETTERS* = "abcdefghijklmnopqrstuvwxyz,. '"
    ## List letters of board; `'` is letter of lojban, and fills its last row with two choices.
  COLUMNS* = 8  ## Count letters in row of board, so that four rows hold all 32 choices.
  LISTED_MOST* = 9  ## Bound amounts that stand as choices, each by its number.
  UNDO_MOST* = 200
    ## Bound acts that person can take back; each holds whole state, so bound keeps memory small.
    ##   Chosen by hand, and nobody measured how far back people go.
  LETTERS_MOST* = 60  ## Bound words of one part, so that they fit card and row (chosen by hand).


func initDialogue*[S, A](state: S): Dialogue[S, A] =
  ## Build dialogue with hand in middle and nothing asked.
  Dialogue[S, A](state: state, hand: Point(x: UNITS div 2, y: UNITS div 2))



func answer*[S, A](dialogue: var Dialogue[S, A], message: Message) =
  ## Answer person by message.
  dialogue.told = some(message.words)



#[ Parts ]#

func matched*[S, A](dialogue: Dialogue[S, A], act: A): seq[Option[Given]] =
  ## Match parts to what act needs, each part once.
  ##   Direction stands for place one cell away, and spare thing for its own place.
  mixin needs, place
  var used = newSeq[bool](dialogue.given.len)
  for slot in act.needs.slots:

    # Take first part of that kind that no slot before it took.
    var found = none(Given)
    for i, given in dialogue.given:
      if used[i] or given.part.kind != slot.kind: continue
      used[i] = true
      found = some(given)
      break

    # Read place out of direction, or out of second thing, where first thing is there.
    let is_open = found.isNone and slot.kind == Kind.Place and result.len > 0 and
        result[0].isSome and result[0].get.part.kind == Kind.Thing
    if is_open:
      for i, given in dialogue.given:
        if used[i] or found.isSome: continue
        let point =
          case given.part.kind
          of Kind.Direction:
            let at = dialogue.state.place(result[0].get.part.thing)
            if at.isSome: some(at.get.stepped(given.part.direction)) else: none(Point)
          of Kind.Thing: dialogue.state.place(given.part.thing)
          else: none(Point)
        if point.isSome: found = some(Given(part: initPlace(point.get), by: given.by))
    result.add found


func wanted*[S, A](dialogue: Dialogue[S, A]): Option[Slot] =
  ## Give slot that act still lacks; none where act is whole or not named yet.
  mixin needs
  if dialogue.act.isNone: return
  let found = dialogue.matched(dialogue.act.get)
  for i, slot in dialogue.act.get.needs.slots:
    if found[i].isNone: return some(slot)


func isWanting*[S, A](dialogue: Dialogue[S, A], kinds: set[Kind]): bool =
  ## Tell whether act wants part of one of those kinds next.
  let slot = dialogue.wanted
  slot.isSome and slot.get.kind in kinds


func isReady*[S, A](dialogue: Dialogue[S, A]): bool = dialogue.act.isSome and dialogue.wanted.isNone
  ## Tell whether act waits for go alone.


func part*[S, A](dialogue: Dialogue[S, A], kind: Kind): Option[Given] =
  ## Read part of that kind which act has already.
  if dialogue.act.isNone: return
  for found in dialogue.matched(dialogue.act.get):
    if found.isSome and found.get.part.kind == kind: return found


func offered*[S, A](dialogue: Dialogue[S, A]): seq[string] =
  ## Name things that act takes now, in order of reading.
  mixin offers
  dialogue.state.offers(dialogue.act, dialogue.given.mapIt(it.part))


func restarted[S, A](dialogue: var Dialogue[S, A]) =
  ## Forget what steps and letters stand on, and start them from what stands now.
  mixin current
  dialogue.typed = ""
  dialogue.traced = @[]
  dialogue.digits = ""
  dialogue.cursor = 0
  if not dialogue.isWanting({Kind.Amount, Kind.Text}): return
  let now = dialogue.state.current(dialogue.act.get, dialogue.given.mapIt(it.part))
  if now.isNone: dialogue.amount = dialogue.wanted.get.low
  elif now.get.kind == Kind.Amount: dialogue.amount = now.get.amount
  elif now.get.kind == Kind.Text: dialogue.typed = now.get.text


func dropped[S, A](dialogue: var Dialogue[S, A]) =
  ## Forget act and its parts.
  dialogue.between = @[]
  dialogue.act = none(A)
  dialogue.given = @[]
  dialogue.is_choosing = false
  dialogue.restarted


func aimAt[S, A](dialogue: var Dialogue[S, A], name: string, by: Option[Medium]) =
  ## Put hand on thing, also where another one covers it.
  mixin place
  let at = dialogue.state.place(name)
  dialogue.near = some(name)
  if at.isSome: dialogue.hand = at.get
  dialogue.by_hand = by



#[ Acts ]#

func keep[S, A](dialogue: var Dialogue[S, A]) =
  ## Keep state for undo, before other one takes its place; oldest one goes past bound.
  dialogue.undone.add dialogue.state
  if dialogue.undone.len > UNDO_MOST: dialogue.undone.delete 0
  dialogue.redone = @[]


func isGone[S, A](dialogue: var Dialogue[S, A], medium: Medium): bool =
  ## Run whole act and keep state before it; tell whether act ran.
  mixin needs, ran
  let
    act = dialogue.act.get
    given = dialogue.matched(act).mapIt(it.get)
    outcome = dialogue.state.ran(act, given.mapIt(it.part))
    by_act = dialogue.by_act
  dialogue.dropped
  dialogue.told = outcome.problem
  if outcome.problem.isSome: return false

  # Keep state for undo, and leave hand on what act touched.
  dialogue.keep
  dialogue.state = outcome.state
  dialogue.last = some(Ran[A](act: act, given: given, by_act: by_act, by_go: medium))
  if outcome.thing.isSome: dialogue.aimAt(outcome.thing.get, none(Medium))

  # Leave lasting act open, so that person steps value on; words are whole, so they end it.
  if act.needs.is_lasting and act.needs.slots[^1].kind != Kind.Text:
    dialogue.act = some(act)
    dialogue.by_act = by_act
    dialogue.restarted
  true


func go*[S, A](dialogue: var Dialogue[S, A], medium: Medium) =
  ## Run act where each part is there; else leave it waiting.
  if dialogue.isReady: discard dialogue.isGone(medium)


func give*[S, A](dialogue: var Dialogue[S, A], part: Part, medium: Medium, is_go = true) =
  ## Add part; go follows where signal that gave it was deliberate.
  dialogue.told = none(Words)

  # Newest thing in hand counts, until act is there and can want two.
  if dialogue.act.isNone: dialogue.given.keepItIf(it.part.kind != part.kind)
  dialogue.given.add Given(part: part, by: medium)
  if part.kind == Kind.Thing: dialogue.aimAt(part.thing, some(medium))
  dialogue.restarted
  if is_go: dialogue.go(medium)


func begin*[S, A](dialogue: var Dialogue[S, A], act: A, medium: Medium, is_go = true) =
  ## Name act; thing that person holds goes into it, and older act is dropped.
  mixin needs
  let held =
    if dialogue.act.isSome: @[]
    else: dialogue.given.filterIt(it.part.kind == Kind.Thing)
  dialogue.dropped
  dialogue.told = none(Words)
  dialogue.act = some(act)
  dialogue.by_act = medium
  dialogue.by_hand = none(Medium)
  let is_taking = act.needs.slots.anyIt(it.kind == Kind.Thing)
  if held.len > 0 and is_taking: dialogue.give(held[0].part, held[0].by, is_go)
  else: dialogue.restarted


func beginNear*[S, A](dialogue: var Dialogue[S, A], act: A, medium: Medium) =
  ## Name act on thing that hand is on, so that person looks or steps there and presses one key.
  mixin needs, offers
  if dialogue.act.isNone and dialogue.near.isSome and act.needs.slots.len > 0 and
      act.needs.slots[0].kind == Kind.Thing and
      dialogue.near.get in dialogue.state.offers(some(act), @[]):
    dialogue.given = @[Given(part: initThing(dialogue.near.get), by: dialogue.by_hand.get(medium))]
  dialogue.begin(act, medium)
  dialogue.go(medium)


func leave*[S, A](dialogue: var Dialogue[S, A]) =
  ## Drop act in making, or thing in hand.
  dialogue.dropped
  dialogue.near = none(string)
  dialogue.told = none(Words)


func turnBack*[S, A](dialogue: var Dialogue[S, A], is_redo = false) =
  ## Give back state before last act, or after it.
  mixin find
  let is_empty = if is_redo: dialogue.redone.len == 0 else: dialogue.undone.len == 0
  if is_empty:
    dialogue.answer(if is_redo: Message.NothingToRedo else: Message.NothingToUndo)
    return

  # Swap state with last one of that side.
  let state = if is_redo: dialogue.redone.pop else: dialogue.undone.pop
  if is_redo: dialogue.undone.add dialogue.state
  else: dialogue.redone.add dialogue.state
  dialogue.state = state
  dialogue.dropped
  dialogue.near = dialogue.state.find(dialogue.hand)
  dialogue.last = none(Ran[A])
  dialogue.answer(if is_redo: Message.Redone else: Message.Undone)


func replace*[S, A](dialogue: var Dialogue[S, A], state: S) =
  ## Take whole state, as file gives it.
  mixin find
  if state == dialogue.state: return
  dialogue.keep
  dialogue.state = state
  dialogue.dropped
  dialogue.near = dialogue.state.find(dialogue.hand)
  dialogue.last = none(Ran[A])



#[ Choices ]#

func isListed(slot: Slot): bool = (slot.high - slot.low) div slot.step < LISTED_MOST
  ## Tell whether each amount of slot stands as choice of its own.


func choices*[S, A](dialogue: Dialogue[S, A]): seq[Choice[A]] =
  ## List all that person can choose now, for medium that takes one thing at time.
  template offer(choosing: Choosing, at: int) =
    ## Add choice that gives no part.
    result.add Choice[A](kind: choosing, group: at)
  template offerPart(given: Part, at: int) =
    ## Add choice that gives part.
    result.add Choice[A](kind: Choosing.Part, part: given, group: at)

  # Offer acts while none is named.
  if dialogue.act.isNone:
    for act in A: result.add Choice[A](kind: Choosing.Act, act: act, group: ord(act))
    if dialogue.undone.len > 0: offer(Choosing.Undo, result.len)
    return

  # Offer go where act is whole and waits for it alone.
  if dialogue.wanted.isNone:
    offer(Choosing.Finish, 0)
    offer(Choosing.Leave, 1)
    return

  # Offer each value of part that act wants next.
  let slot = dialogue.wanted.get
  case slot.kind
  of Kind.Thing:
    for i, name in dialogue.offered: offerPart(initThing(name), i)
  of Kind.Direction:
    for direction in Direction: offerPart(initDirection(direction), ord(direction))
  of Kind.Amount:
    if slot.isListed:
      for i in 0 .. (slot.high - slot.low) div slot.step:
        offerPart(initAmount(slot.low + i * slot.step), i)
    else:
      offerPart(initAmount(-slot.step, is_step = true), 0)
      offerPart(initAmount(slot.step, is_step = true), 1)
  of Kind.Place, Kind.Stroke:
    if dialogue.traced.len > 1: offer(Choosing.Finish, 0)
    for row in 1..SPLIT:
      for column in 1..SPLIT: offerPart(initPlace(toPoint($row & $column).get), row)
  of Kind.Text:
    for i, letter in LETTERS:
      result.add Choice[A](kind: Choosing.Letter, letter: letter, group: i div COLUMNS)
    offer(Choosing.Back, LETTERS.len div COLUMNS)
    offer(Choosing.Finish, LETTERS.len div COLUMNS)
  let last = if result.len > 0: result[^1].group else: -1  # Act can want thing where none is left.
  offer(Choosing.Leave, last + ord(slot.kind != Kind.Text))


func trace[S, A](dialogue: var Dialogue[S, A], point: Point, by, medium: Medium) =
  ## Add place that one medium aimed at and another took to stroke; same place again ends it.
  let is_end = dialogue.traced.len > 0 and dialogue.traced[^1] == point
  if not is_end:
    dialogue.traced.add point
    dialogue.digits = ""
    dialogue.told = none(Words)
  elif dialogue.traced.len < 2: dialogue.answer(Message.LineGoesOn)
  else:
    dialogue.give(initStroke(dialogue.traced), by, is_go = false)
    dialogue.go(medium)


func finish*[S, A](dialogue: var Dialogue[S, A], medium: Medium) =
  ## End stroke or words that person made so far, or run act that waits for go alone.
  if dialogue.isWanting({Kind.Stroke}):
    if dialogue.traced.len > 1: dialogue.give(initStroke(dialogue.traced), medium)
    else: dialogue.answer(Message.LineNeedsPlaces)
  elif dialogue.isWanting({Kind.Text}): dialogue.give(initText(dialogue.typed), medium)
  else: dialogue.go(medium)


func pick*[S, A](dialogue: var Dialogue[S, A], choice: Choice[A], medium: Medium) =
  ## Take choice that person made.
  mixin find
  case choice.kind
  of Choosing.Act: dialogue.begin(choice.act, medium)
  of Choosing.Undo: dialogue.turnBack
  of Choosing.Leave: dialogue.leave
  of Choosing.Finish: dialogue.finish(medium)
  of Choosing.Letter:
    let
      slot = dialogue.wanted
      most = if slot.isSome and slot.get.high > 0: slot.get.high else: LETTERS_MOST
    if dialogue.typed.runeLen < most: dialogue.typed.add choice.letter
  of Choosing.Back:
    if dialogue.typed.len > 0:
      dialogue.typed.setLen dialogue.typed.len - dialogue.typed.lastRune(dialogue.typed.high)[1]
  of Choosing.Part:
    if choice.part.kind != Kind.Place:
      dialogue.give(choice.part, medium)
      return
    dialogue.hand = choice.part.place
    dialogue.near = dialogue.state.find(dialogue.hand)
    dialogue.by_hand = some(medium)
    if dialogue.isWanting({Kind.Stroke}): dialogue.trace(dialogue.hand, medium, medium)
    else: dialogue.give(choice.part, medium)



#[ Signals ]#

func aim*[S, A](dialogue: var Dialogue[S, A], point: Point, medium: Medium) =
  ## Put hand at place; nothing runs, since eyes aim too.
  mixin find
  dialogue.hand = point
  dialogue.near = dialogue.state.find(point)
  dialogue.by_hand = some(medium)


func isWalking*[S, A](dialogue: Dialogue[S, A]): bool =
  ## Tell whether steps walk over names, amounts or letters, and not over surface.
  dialogue.is_choosing or dialogue.isWanting({Kind.Amount, Kind.Text})


func stepAmount[S, A](dialogue: var Dialogue[S, A], direction: Direction, medium: Medium) =
  ## Go to next amount; lasting act takes it at once, and other one waits for take.
  mixin needs
  let
    slot = dialogue.wanted.get
    by = if direction in {Direction.Right, Direction.Up}: slot.step else: -slot.step
  if dialogue.act.get.needs.is_lasting: dialogue.give(initAmount(by, is_step = true), medium)
  else: dialogue.amount = max(slot.low, min(slot.high, dialogue.amount + by))


func stepChoice[S, A](dialogue: var Dialogue[S, A], direction: Direction) =
  ## Go to next act or letter; board of letters goes by rows too, and stops at its edge.
  let
    count = dialogue.choices.len
    is_on = direction in {Direction.Right, Direction.Down}
    is_row = dialogue.isWanting({Kind.Text}) and direction in {Direction.Up, Direction.Down}
    goal = dialogue.cursor + (if is_on: 1 else: -1) * (if is_row: COLUMNS else: 1)
    is_last_row = dialogue.cursor div COLUMNS == (count - 1) div COLUMNS
  if goal >= 0 and goal < count: dialogue.cursor = goal
  elif not is_row: dialogue.cursor = (goal + count) mod count
  elif is_on and not is_last_row: dialogue.cursor = count - 1


func stepThing[S, A](dialogue: var Dialogue[S, A], direction: Direction, medium: Medium) =
  ## Go to next thing in order of reading, also to one that lies under another.
  ##   Lasting act goes on from value that stands now, and takes next one at once.
  mixin current, needs
  let names = dialogue.offered
  if names.len == 0:
    dialogue.answer(Message.NothingHere)
    return
  let
    is_lasting = dialogue.act.isSome and dialogue.act.get.needs.is_lasting
    now =
      if is_lasting: dialogue.state.current(dialogue.act.get, @[]).get.thing
      else: dialogue.near.get("")
    at = names.find(now)
    by = if direction in {Direction.Right, Direction.Down}: 1 else: -1
    goal = if at < 0: 0 else: (at + by + names.len) mod names.len
  if is_lasting:
    dialogue.give(initThing(names[goal]), medium)
    return
  dialogue.aimAt(names[goal], some(medium))
  if dialogue.act.isNone: dialogue.given = @[]


func step*[S, A](
  dialogue: var Dialogue[S, A], direction: Direction, medium: Medium, units: int = CELL
) =
  ## Go one step: to next thing, act, amount, letter or cell, by what act wants now.
  ##   Direction that act wants needs no step, since it is part itself.
  dialogue.told = none(Words)
  if dialogue.isWanting({Kind.Direction}): dialogue.give(initDirection(direction), medium)
  elif dialogue.isWanting({Kind.Amount}): dialogue.stepAmount(direction, medium)
  elif dialogue.isWalking: dialogue.stepChoice(direction)
  elif dialogue.act.isNone or dialogue.isWanting({Kind.Thing}):
    dialogue.stepThing(direction, medium)
  else: dialogue.aim(dialogue.hand.stepped(direction, units), medium)


func isTaken*[S, A](dialogue: var Dialogue[S, A], digit: char, medium: Medium): bool =
  ## Take digit as amount, or as half of pair that gives place; false where it means nothing.
  if digit notin {'1'..'9'} or dialogue.isWanting({Kind.Text, Kind.Direction}): return false
  dialogue.told = none(Words)

  # Read digit as amount, where each amount has one.
  if dialogue.isWanting({Kind.Amount}):
    let
      slot = dialogue.wanted.get
      amount = ord(digit) - ord('0')
    if slot.high > 9: return false
    if amount in slot.low..slot.high: dialogue.give(initAmount(amount), medium)
    else: dialogue.told = some(amountUnfit(slot.low, slot.high, slot.step))
    return true

  # Read digits as place, and start anew past exact one.
  if dialogue.digits.len >= 2 * PAIRS: dialogue.digits = ""
  dialogue.digits.add digit
  let point = dialogue.digits.toPoint
  if point.isSome: dialogue.aim(point.get, medium)
  true


func take*[S, A](dialogue: var Dialogue[S, A], medium: Medium) =
  ## Take what hand or step stands on, as kind that act wants now.
  dialogue.told = none(Words)
  let by = dialogue.by_hand.get(medium)

  # Take name or letter, or open names of acts for thing under hand.
  if dialogue.is_choosing or dialogue.isWanting({Kind.Text}):
    let choices = dialogue.choices
    dialogue.pick(choices[min(dialogue.cursor, choices.high)], medium)
    return
  if dialogue.act.isNone:
    if dialogue.near.isSome: dialogue.give(initThing(dialogue.near.get), by)
    dialogue.is_choosing = true
    return
  if dialogue.isReady:
    dialogue.go(medium)
    return

  # Take part that act wants next.
  case dialogue.wanted.get.kind
  of Kind.Thing:
    if dialogue.near.isNone or dialogue.near.get notin dialogue.offered:
      dialogue.answer(Message.NothingToTake)
      return
    dialogue.give(initThing(dialogue.near.get), by, is_go = false)
    dialogue.go(medium)
  of Kind.Place:
    dialogue.give(initPlace(dialogue.hand), by, is_go = false)
    dialogue.go(medium)
  of Kind.Stroke: dialogue.trace(dialogue.hand, by, medium)
  of Kind.Direction: dialogue.answer(Message.GiveDirection)
  of Kind.Amount: dialogue.give(initAmount(dialogue.amount), medium)
  of Kind.Text: discard
