## Gather parameters of one action from every modality, and run action that is whole.
##   Action runs once each parameter is there and somebody gave deliberate signal: its activation.
##   Every modality makes same few signals: `begin` action, `give` parameter, `aim` input focus,
##       `step` and `take`.
##     So page holds no rule of any action, and suite drives each modality with no page.
##
##   |---------|-----------------------------------------------------|--------------------------|
##   | Signal  | Says                                                | Runs action              |
##   |---------|-----------------------------------------------------|--------------------------|
##   | `begin` | which action, for value given before, if any        | where it then lacks none |
##   | `give`  | one parameter, whole                                | where parameter was last |
##   | `aim`   | where input focus stands                            | never                    |
##   | `step`  | next thing, action, amount, letter or cell          | as direction alone       |
##   | `take`  | what focus or step stands on, as parameter wanted   | where parameter was last |
##   |---------|-----------------------------------------------------|--------------------------|
##
##   Input focus is one place that all modalities share; eyes, arrows, swipes and digits move it.
##     So eyes aim and key takes, and action cannot tell that two modalities made it.
##     Where nobody moved focus since action began, modality that takes it gives parameter itself.
##   Aim is no activation, since eyes also look at what they do not want.
##   Same place taken twice ends stroke, so one signal both adds to line and ends it.
##   Whoever can only step and take reaches each action, and suite walks each one so.
##
##   Program is state `S` and enum of actions `A`, and its module gives these routines.
##
##   |----------------------------------|------------------------------------------------------|
##   | Routine                          | Gives                                                |
##   |----------------------------------|------------------------------------------------------|
##   | `needs(action)`                  | parameters that action takes (`Needs`)               |
##   | `offers(state, action, given)`   | names of things to take next, in order of reading    |
##   | `ran(state, action, parameters)` | state after action, or why it refuses (`Outcome`)    |
##   | `find(state, point)`             | name of thing at place                               |
##   | `place(state, name)`             | middle of thing; none where program has no places    |
##   | `current(state, action, given)`  | value that stands before action, where steps start   |
##   |----------------------------------|------------------------------------------------------|
##
##   Program can give `actionsOffered(state, actions)` too, which orders its actions for steps.
##     Cost: compiler names no fault where it is not exported, or has other parameters.
##         Steps then take order of enum.
##   Program can give `isAlike(a, b)` too, which says that person sees two states alike.
##     State that wraps settings needs it: else choice of value that shows already is step of undo.
##   Page shows `choices[cursor]` while `is_choosing` holds, whichever modality steps, undo too.
##     Else take runs what person does not see.
##   Reader of lines asks for three more (`lines.nim`).
##   Cost: compiler names missing routine only where dialogue first calls it.
##   Cost: action that starts over loses parameters that person gave, save held thing.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]
from std/unicode import lastRune, runeLen

import ./[amounts, parameters, places, words]


type  #  Define modalities, signals and dialogue.
  Modality* {.pure.} = enum  ## Define way by which person gives parameter of action.
    Touch, Keys, Text, Voice, Eyes, Swipes, Button

  Given* = object  ## Define parameter with modality that gave it.
    parameter*: Parameter
    by*: Modality

  Ran*[A] = object  ## Define action that ran last, for person to read.
    action*: A
    given*: seq[Given]
    by_action*, by_activation*: Modality

  Choosing* {.pure.} = enum  ## Define what choice stands for.
    Action, Parameter, Letter, Back, Finish, Turn, Undo, Leave

  Board* {.pure.} = enum  ## Define boards of letters, which person turns from one to next.
    Small, Capitals, Signs

  Choice*[A] = object  ## Define one thing on offer, for modality that chooses in steps.
    group*: int  ## Hold group that one button steps through first.
    case kind*: Choosing
    of Choosing.Action: action*: A
    of Choosing.Parameter: parameter*: Parameter
    of Choosing.Letter: letter*: char
    else: discard

  Pointed* = object  ## Define where focus stood as person said "this" or "here".
    at*: Point
    near*: Option[string]
    by*: Modality

  Dialogue*[S, A] = object  ## Define state of program, action in making, and focus.
    state*: S
    action*: Option[A]
    by_action*: Modality
    given*: seq[Given]  ## Hold parameters so far; thing alone may stand here before its action.
    focus*: Point
    near*: Option[string]  ## Name thing that focus is on.
    by_focus*: Option[Modality]  ## Hold who aimed since action began.
    pointed*: seq[Pointed]  ## Hold focus at each word of line that points, in order.
    is_choosing*: bool  ## Tell whether steps walk over names of actions.
    cursor*: int  ## Hold which action or letter steps stand on.
    amount*: float  ## Hold amount that steps stand on.
    typed*: string  ## Hold words so far.
    board*: Board  ## Tell which board of letters lies open.
    traced*: seq[Point]  ## Hold places of stroke so far.
    digits*: string  ## Hold digits so far, where they give place.
    told*: Option[Words]  ## Hold what dialogue says of last signal.
    is_refused*: bool
      ## Tell whether last line was read whole and named action, and yet action refused it.
    between*: seq[A]  ## Hold actions that last line fits alike.
    meant*: seq[tuple[action: A, given: seq[Given]]]
      ## Hold what that line gives to each of those actions, until one of them is named.
    last*: Option[Ran[A]]
    runs*: int  ## Count actions that ran, so page tells new one from equal one in `last`.
    undone*, redone*: seq[S]
    group_undo*: string
      ## Name group that next change belongs to; changes of one group in row are one step of undo.
      ##   Page names it before quick steps of slider or letters of field, and empties it after.
      ##   Module has no clock, so page gives new name once person pauses.
    group_last: string  ## Hold group of last change; empty where next one starts step anyhow.


const  #  Hold board of letters, and bounds.
  LUT_LETTERS_BY_BOARD*: array[Board, string] = [
    "abcdefghijklmnopqrstuvwxyz,. '",
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ,. '",
    "0123456789-/:;_?!()+=*&@#%,. '",
  ]
    ## List letters of each board, so that name of model or file needs no other modality.
    ##   Its last four stand on each one, and `'` is letter of lojban.
    ##   Rejected: one board of six rows, which left desk 60 pixels high on phone.
    ##   Cost: each other letter, as `é` or `"`, needs keys, voice or file.
  COLUMNS* = 8  ## Count letters in row of board, so that four rows hold it and two choices.
  LISTED_MOST* = 9  ## Bound amounts that stand as choices, each by its number.
  UNDO_MOST* = 200
    ## Bound actions that person can take back; each holds whole state, so bound keeps memory small.
    ##   Chosen by hand, and nobody measured how far back people go.
  LETTERS_MOST* = 60
    ## Bound words of one parameter, so that they fit card and row (chosen by hand).


static:
  for letters in LUT_LETTERS_BY_BOARD:
    doAssert letters.len == 4 * COLUMNS - 2,
      "Letters and two choices should fill four rows; got `" & letters & "`."


func initDialogue*[S, A](state: S): Dialogue[S, A] =
  ## Build dialogue with focus in middle and nothing asked.
  Dialogue[S, A](state: state, focus: Point(x: UNITS div 2, y: UNITS div 2))



func answer*[S, A](dialogue: var Dialogue[S, A], message: Message) =
  ## Answer person by message.
  dialogue.told = some(message.words)



#[ Parameters ]#

func matched*[S, A](dialogue: Dialogue[S, A], action: A): seq[Option[Given]] =
  ## Match parameters to what action needs, each parameter once.
  ##   Direction stands for place one cell away, and spare thing for its own place.
  mixin needs, place
  var used = newSeq[bool](dialogue.given.len)
  for slot in action.needs.slots:

    # Take first parameter of that kind that no slot before it took.
    var found = none(Given)
    for i, given in dialogue.given:
      if used[i] or given.parameter.kind != slot.kind: continue
      used[i] = true
      found = some(given)
      break

    # Read place out of direction, or out of second thing, where first thing is there.
    let is_open = found.isNone and slot.kind == Kind.Place and result.len > 0 and
        result[0].isSome and result[0].get.parameter.kind == Kind.Thing
    if is_open:
      for i, given in dialogue.given:
        if used[i] or found.isSome: continue
        let point =
          case given.parameter.kind
          of Kind.Direction:
            let at = dialogue.state.place(result[0].get.parameter.thing)
            if at.isSome: some(at.get.stepped(given.parameter.direction)) else: none(Point)
          of Kind.Thing: dialogue.state.place(given.parameter.thing)
          else: none(Point)
        if point.isSome: found = some(Given(parameter: initPlace(point.get), by: given.by))
    result.add found


func wanted*[S, A](dialogue: Dialogue[S, A]): Option[Slot] =
  ## Give slot that action still lacks; none where action is whole or not named yet.
  mixin needs
  if dialogue.action.isNone: return
  let found = dialogue.matched(dialogue.action.get)
  for i, slot in dialogue.action.get.needs.slots:
    if found[i].isNone: return some(slot)


func isWanting*[S, A](dialogue: Dialogue[S, A], kinds: set[Kind]): bool =
  ## Tell whether action wants parameter of one of those kinds next.
  let slot = dialogue.wanted
  slot.isSome and slot.get.kind in kinds


func isReady*[S, A](dialogue: Dialogue[S, A]): bool =
  ## Tell whether action waits for activation alone.
  dialogue.action.isSome and dialogue.wanted.isNone


func parameter*[S, A](dialogue: Dialogue[S, A], kind: Kind): Option[Given] =
  ## Read parameter of that kind which action has already.
  if dialogue.action.isNone: return
  for found in dialogue.matched(dialogue.action.get):
    if found.isSome and found.get.parameter.kind == kind: return found


func offered*[S, A](dialogue: Dialogue[S, A]): seq[string] =
  ## Name things that action takes now, in order of reading.
  mixin offers
  dialogue.state.offers(dialogue.action, dialogue.given.mapIt(it.parameter))


func restarted[S, A](dialogue: var Dialogue[S, A]) =
  ## Forget what steps and letters stand on, and start them from what stands now.
  mixin current
  dialogue.typed = ""
  dialogue.board = Board.low
  dialogue.traced = @[]
  dialogue.digits = ""
  dialogue.cursor = 0
  if not dialogue.isWanting({Kind.Amount, Kind.Text}): return
  let now = dialogue.state.current(dialogue.action.get, dialogue.given.mapIt(it.parameter))
  if now.isNone: dialogue.amount = dialogue.wanted.get.low
  elif now.get.kind == Kind.Amount: dialogue.amount = now.get.amount
  elif now.get.kind == Kind.Text: dialogue.typed = now.get.text


func dropped[S, A](dialogue: var Dialogue[S, A]) =
  ## Forget action and its parameters.
  dialogue.between = @[]
  dialogue.meant = @[]
  dialogue.action = none(A)
  dialogue.given = @[]
  dialogue.is_choosing = false
  dialogue.restarted


func aimAt[S, A](dialogue: var Dialogue[S, A], name: string, by: Option[Modality]) =
  ## Put focus on thing, also where another one covers it.
  mixin place
  let at = dialogue.state.place(name)
  dialogue.near = some(name)
  if at.isSome: dialogue.focus = at.get
  dialogue.by_focus = by



#[ Actions ]#

func isAlike*[S](a, b: S): bool = a == b
  ## Tell whether person sees both states alike, so that no step of undo parts them.
  ##   Program whose state holds more than it shows has routine of its own, as settings have.


func change[S, A](dialogue: var Dialogue[S, A], state: S) =
  ## Put state in place of present one, and keep that one for undo; oldest one goes past bound.
  ##   State that looks alike leaves no step, as after copy, so undo takes back what person sees.
  ##     Cost: each action compares two states, so state of program needs `==`.
  ##   Group that leads back to its start leaves none either, as slider that comes back.
  mixin isAlike
  let is_grown = dialogue.group_undo.len > 0 and dialogue.group_undo == dialogue.group_last
  if not state.isAlike(dialogue.state):
    if not is_grown: dialogue.undone.add dialogue.state
    if dialogue.undone.len > UNDO_MOST: dialogue.undone.delete 0
    dialogue.redone = @[]
    dialogue.group_last = dialogue.group_undo
    if is_grown and state.isAlike(dialogue.undone[^1]):
      dialogue.undone.setLen dialogue.undone.high
      dialogue.group_last = ""
  dialogue.state = state


func isActivated[S, A](dialogue: var Dialogue[S, A], modality: Modality): bool =
  ## Run whole action and keep state before it; tell whether action ran.
  mixin needs, ran
  let
    action = dialogue.action.get
    given = dialogue.matched(action).mapIt(it.get)
    outcome = dialogue.state.ran(action, given.mapIt(it.parameter))
    by_action = dialogue.by_action
  dialogue.dropped
  dialogue.told = outcome.problem
  if outcome.problem.isSome: return false

  # Keep state before it for undo, and leave focus on what action touched.
  dialogue.change(outcome.state)
  inc dialogue.runs
  dialogue.last = some(Ran[A](
    action: action, given: given, by_action: by_action, by_activation: modality
  ))
  if outcome.thing.isSome: dialogue.aimAt(outcome.thing.get, none(Modality))

  # Leave lasting action open, so that person steps value on; words are whole, so they end it.
  if action.needs.is_lasting and action.needs.slots[^1].kind != Kind.Text:
    dialogue.action = some(action)
    dialogue.by_action = by_action
    dialogue.restarted
  true


func activate*[S, A](dialogue: var Dialogue[S, A], modality: Modality) =
  ## Run action where each parameter is there; else leave it waiting.
  if dialogue.isReady: discard dialogue.isActivated(modality)


func give*[S, A](
  dialogue: var Dialogue[S, A], parameter: Parameter, modality: Modality, is_activating = true
) =
  ## Add parameter; activation follows where signal that gave it was deliberate.
  dialogue.told = none(Words)

  # Newest held thing counts, until action is there and can want two.
  if dialogue.action.isNone:
    dialogue.given.keepItIf(it.parameter.kind != parameter.kind)
    dialogue.between = @[]
    dialogue.meant = @[]
  dialogue.given.add Given(parameter: parameter, by: modality)
  if parameter.kind == Kind.Thing: dialogue.aimAt(parameter.thing, some(modality))
  dialogue.restarted
  if is_activating: dialogue.activate(modality)


func begin*[S, A](
  dialogue: var Dialogue[S, A], action: A, modality: Modality, is_activating = true
) =
  ## Name action; thing that person holds goes into it, and older action is dropped.
  ##   Where last line fits several actions, one that is named now takes what line gives it.
  ##   Action that takes nothing runs at once, so page that only points passes no activation.
  mixin needs
  let
    held =
      if dialogue.action.isSome: @[]
      else: dialogue.given.filterIt(it.parameter.kind == Kind.Thing)
    meant = dialogue.meant.filterIt(it.action == action)
  dialogue.dropped
  dialogue.told = none(Words)
  dialogue.action = some(action)
  dialogue.by_action = modality
  dialogue.by_focus = none(Modality)
  if meant.len > 0:
    for each in meant[0].given: dialogue.give(each.parameter, each.by, is_activating = false)
    if is_activating: dialogue.activate(modality)
    return
  let slots = action.needs.slots
  if held.len > 0 and slots.anyIt(it.kind == Kind.Thing):
    dialogue.give(held[0].parameter, held[0].by, is_activating)
  else: dialogue.restarted
  if is_activating and slots.len == 0: dialogue.activate(modality)


func beginNear*[S, A](dialogue: var Dialogue[S, A], action: A, modality: Modality) =
  ## Name action on thing that focus is on, so that person looks or steps there and presses one key.
  mixin needs, offers
  if dialogue.action.isNone and dialogue.near.isSome and action.needs.slots.len > 0 and
      action.needs.slots[0].kind == Kind.Thing and
      dialogue.near.get in dialogue.state.offers(some(action), @[]):
    dialogue.given = @[
      Given(parameter: initThing(dialogue.near.get), by: dialogue.by_focus.get(modality))
    ]
  dialogue.begin(action, modality)
  dialogue.activate(modality)


func leave*[S, A](dialogue: var Dialogue[S, A]) =
  ## Drop action in making, or held thing.
  dialogue.dropped
  dialogue.near = none(string)
  dialogue.told = none(Words)


func turnBack*[S, A](dialogue: var Dialogue[S, A], is_redo = false) =
  ## Give back state before last action, or after it.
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
  dialogue.group_last = ""
  dialogue.dropped
  dialogue.near = dialogue.state.find(dialogue.focus)
  dialogue.last = none(Ran[A])
  dialogue.answer(if is_redo: Message.Redone else: Message.Undone)


func replace*[S, A](dialogue: var Dialogue[S, A], state: S) =
  ## Take whole state, as file gives it; action that waits for parameter ends.
  mixin find
  if state == dialogue.state: return
  dialogue.change(state)
  dialogue.dropped
  dialogue.near = dialogue.state.find(dialogue.focus)
  dialogue.last = none(Ran[A])


func join*[S, A](dialogue: var Dialogue[S, A], state: S) =
  ## Take state that somebody made elsewhere, as in second tab; action in making goes on.
  ##   Undo takes it back as it does change of this page, since one person made both.
  ##   Action that holds thing which went is refused as it runs, as any other one.
  mixin find
  dialogue.change(state)
  dialogue.near = dialogue.state.find(dialogue.focus)



#[ Choices ]#

func actionsOffered*[S, A](state: S, actions: typedesc[A]): seq[A] = A.toSeq
  ## List actions that person can choose, in order that steps walk them.
  ##   Program whose page orders them otherwise, or hides one, has routine of its own.


func next*(board: Board): Board =
  ## Name board that one turn leads to; last one leads to first.
  if board == Board.high: Board.low else: board.succ


func sample*(board: Board): string = LUT_LETTERS_BY_BOARD[board][0..2]
  ## Give first letters of board, for button that turns to it, as "ABC".


func shown*(board: Board): Words =
  ## Name what board holds, for hint of that button.
  case board
  of Board.Small: Message.BoardSmall.words
  of Board.Capitals: Message.BoardCapitals.words
  of Board.Signs: Message.BoardSigns.words


func choices*[S, A](dialogue: Dialogue[S, A]): seq[Choice[A]] =
  ## List all that person can choose now, for modality that takes one thing at time.
  mixin actionsOffered
  template offer(choosing: Choosing, at: int) =
    ## Add choice that gives no parameter.
    result.add Choice[A](kind: choosing, group: at)
  template offerParameter(given: Parameter, at: int) =
    ## Add choice that gives parameter.
    result.add Choice[A](kind: Choosing.Parameter, parameter: given, group: at)

  # Offer actions while none is named.
  if dialogue.action.isNone:
    for i, action in dialogue.state.actionsOffered(A):
      result.add Choice[A](kind: Choosing.Action, action: action, group: i)
    if dialogue.undone.len > 0: offer(Choosing.Undo, result.len)
    return

  # Offer activation where action is whole and waits for it alone.
  if dialogue.wanted.isNone:
    offer(Choosing.Finish, 0)
    offer(Choosing.Leave, 1)
    return

  # Offer each value of parameter that action wants next.
  let slot = dialogue.wanted.get
  case slot.kind
  of Kind.Thing:
    for i, name in dialogue.offered: offerParameter(initThing(name), i)
  of Kind.Direction:
    for direction in Direction: offerParameter(initDirection(direction), ord(direction))
  of Kind.Amount:
    let amounts = slot.scale.listed(LISTED_MOST)
    for i, amount in amounts: offerParameter(initAmount(amount), i)
    if amounts.len == 0:
      offerParameter(initAmount(-slot.step, is_step = true), 0)
      offerParameter(initAmount(slot.step, is_step = true), 1)
  of Kind.Place, Kind.Stroke:
    if dialogue.traced.len > 1: offer(Choosing.Finish, 0)
    for row in 1..SPLIT:
      for column in 1..SPLIT: offerParameter(initPlace(toPoint($row & $column).get), row)
  of Kind.Text:
    for i, letter in LUT_LETTERS_BY_BOARD[dialogue.board]:
      result.add Choice[A](kind: Choosing.Letter, letter: letter, group: i div COLUMNS)
    offer(Choosing.Back, result.len div COLUMNS)
    offer(Choosing.Finish, result.len div COLUMNS)
    offer(Choosing.Turn, result.len div COLUMNS)
  let last = if result.len > 0: result[^1].group else: -1  # Action can want thing with none left.
  offer(Choosing.Leave, last + 1)


func trace[S, A](dialogue: var Dialogue[S, A], point: Point, by, modality: Modality) =
  ## Add place that one modality aimed at and another took to stroke; same place again ends it.
  let is_end = dialogue.traced.len > 0 and dialogue.traced[^1] == point
  if not is_end:
    dialogue.traced.add point
    dialogue.digits = ""
    dialogue.told = none(Words)
  elif dialogue.traced.len < 2: dialogue.answer(Message.LineGoesOn)
  else:
    dialogue.give(initStroke(dialogue.traced), by, is_activating = false)
    dialogue.activate(modality)


func finish*[S, A](dialogue: var Dialogue[S, A], modality: Modality) =
  ## End stroke or words that person made so far, or run action that waits for activation alone.
  mixin needs
  if dialogue.isWanting({Kind.Stroke}):
    if dialogue.traced.len > 1: dialogue.give(initStroke(dialogue.traced), modality)
    else: dialogue.answer(Message.LineNeedsPlaces)
  elif dialogue.isWanting({Kind.Text}):
    # Setting can hold no words as its value; other action goes on waiting for some.
    if dialogue.typed.strip.len > 0 or dialogue.action.get.needs.is_lasting:
      dialogue.give(initText(dialogue.typed), modality)
    else: dialogue.answer(Message.WordsMissing)
  else: dialogue.activate(modality)


func pick*[S, A](dialogue: var Dialogue[S, A], choice: Choice[A], modality: Modality) =
  ## Take choice that person made.
  mixin find
  case choice.kind
  of Choosing.Action: dialogue.begin(choice.action, modality)
  of Choosing.Undo: dialogue.turnBack
  of Choosing.Leave: dialogue.leave
  of Choosing.Finish: dialogue.finish(modality)
  of Choosing.Turn: dialogue.board = dialogue.board.next
  of Choosing.Letter:
    let
      slot = dialogue.wanted
      most = if slot.isSome and slot.get.high > 0: int(slot.get.high) else: LETTERS_MOST
    if dialogue.typed.runeLen < most: dialogue.typed.add choice.letter
  of Choosing.Back:
    if dialogue.typed.len > 0:
      dialogue.typed.setLen dialogue.typed.len - dialogue.typed.lastRune(dialogue.typed.high)[1]
  of Choosing.Parameter:
    if choice.parameter.kind != Kind.Place:
      dialogue.give(choice.parameter, modality)
      return
    dialogue.focus = choice.parameter.place
    dialogue.near = dialogue.state.find(dialogue.focus)
    dialogue.by_focus = some(modality)
    if dialogue.isWanting({Kind.Stroke}): dialogue.trace(dialogue.focus, modality, modality)
    else: dialogue.give(choice.parameter, modality)



#[ Signals ]#

func aim*[S, A](dialogue: var Dialogue[S, A], point: Point, modality: Modality) =
  ## Put focus at place; nothing runs, since eyes aim too.
  mixin find
  dialogue.focus = point
  dialogue.near = dialogue.state.find(point)
  dialogue.by_focus = some(modality)


func isWalking*[S, A](dialogue: Dialogue[S, A]): bool =
  ## Tell whether steps walk over names, amounts or letters, and not over surface.
  dialogue.is_choosing or dialogue.isWanting({Kind.Amount, Kind.Text})


func stepAmount[S, A](dialogue: var Dialogue[S, A], direction: Direction, modality: Modality) =
  ## Go to next amount; lasting action takes it at once, and other one waits for take.
  mixin needs
  let
    slot = dialogue.wanted.get
    by = if direction in {Direction.Right, Direction.Up}: slot.step else: -slot.step
  if dialogue.action.get.needs.is_lasting: dialogue.give(initAmount(by, is_step = true), modality)
  else: dialogue.amount = slot.scale.stepped(dialogue.amount, by).get(dialogue.amount)


func stepChoice[S, A](dialogue: var Dialogue[S, A], direction: Direction) =
  ## Go to next action or letter; board of letters goes by rows too, and stops at its edge.
  let
    count = dialogue.choices.len
    is_on = direction in {Direction.Right, Direction.Down}
    is_row = dialogue.isWanting({Kind.Text}) and direction in {Direction.Up, Direction.Down}
    goal = dialogue.cursor + (if is_on: 1 else: -1) * (if is_row: COLUMNS else: 1)
    is_last_row = dialogue.cursor div COLUMNS == (count - 1) div COLUMNS
  if goal >= 0 and goal < count: dialogue.cursor = goal
  elif not is_row: dialogue.cursor = (goal + count) mod count
  elif is_on and not is_last_row: dialogue.cursor = count - 1


func stepThing[S, A](dialogue: var Dialogue[S, A], direction: Direction, modality: Modality) =
  ## Go to next thing in order of reading, also to one that lies under another.
  ##   Program that holds no thing, as one of settings, opens names of its actions instead.
  ##   Lasting action goes on from value that stands now, and takes next one at once.
  mixin current, needs
  let names = dialogue.offered
  if names.len == 0:
    dialogue.is_choosing = dialogue.action.isNone and dialogue.choices.len > 0
    if not dialogue.is_choosing: dialogue.answer(Message.NothingHere)
    return
  let
    is_lasting = dialogue.action.isSome and dialogue.action.get.needs.is_lasting
    now =
      if is_lasting: dialogue.state.current(dialogue.action.get, @[]).get.thing
      else: dialogue.near.get("")
    at = names.find(now)
    by = if direction in {Direction.Right, Direction.Down}: 1 else: -1
    goal = if at < 0: 0 else: (at + by + names.len) mod names.len
  if is_lasting:
    dialogue.give(initThing(names[goal]), modality)
    return
  dialogue.aimAt(names[goal], some(modality))
  if dialogue.action.isNone: dialogue.given = @[]


func step*[S, A](
  dialogue: var Dialogue[S, A], direction: Direction, modality: Modality, units: int = CELL
) =
  ## Go one step: to next thing, action, amount, letter or cell, by what action wants now.
  ##   Direction that action wants needs no step, since it is parameter itself.
  dialogue.told = none(Words)
  if dialogue.isWanting({Kind.Direction}): dialogue.give(initDirection(direction), modality)
  elif dialogue.isWanting({Kind.Amount}): dialogue.stepAmount(direction, modality)
  elif dialogue.isWalking: dialogue.stepChoice(direction)
  elif dialogue.action.isNone or dialogue.isWanting({Kind.Thing}):
    dialogue.stepThing(direction, modality)
  else: dialogue.aim(dialogue.focus.stepped(direction, units), modality)


func isTaken*[S, A](dialogue: var Dialogue[S, A], digit: char, modality: Modality): bool =
  ## Take digit as amount, or as half of pair that gives place; false where it means nothing.
  if digit notin {'1'..'9'} or dialogue.isWanting({Kind.Text, Kind.Direction}): return false
  dialogue.told = none(Words)

  # Read digit as amount, where each amount has one.
  if dialogue.isWanting({Kind.Amount}):
    let
      slot = dialogue.wanted.get
      amount = slot.scale.fitted(float(ord(digit) - ord('0')))
    if slot.high > 9 or slot.low < 0 or slot.is_smooth or slot.step < 1: return false
    if amount.isSome: dialogue.give(initAmount(amount.get), modality)
    else: dialogue.told = some(slot.scale.amountUnfit)
    return true

  # Read digits as place, and start anew past exact one.
  if dialogue.digits.len >= 2 * PAIRS: dialogue.digits = ""
  dialogue.digits.add digit
  let point = dialogue.digits.toPoint
  if point.isSome: dialogue.aim(point.get, modality)
  true


func take*[S, A](dialogue: var Dialogue[S, A], modality: Modality) =
  ## Take what focus or step stands on, as kind that action wants now.
  dialogue.told = none(Words)
  let by = dialogue.by_focus.get(modality)

  # Take name or letter, or open names of actions for thing under focus.
  if dialogue.is_choosing or dialogue.isWanting({Kind.Text}):
    let choices = dialogue.choices
    dialogue.pick(choices[min(dialogue.cursor, choices.high)], modality)
    return
  if dialogue.action.isNone:
    if dialogue.near.isSome: dialogue.give(initThing(dialogue.near.get), by)
    dialogue.is_choosing = dialogue.choices.len > 0
    if not dialogue.is_choosing: dialogue.answer(Message.NothingToTake)
    return
  if dialogue.isReady:
    dialogue.activate(modality)
    return

  # Take parameter that action wants next.
  case dialogue.wanted.get.kind
  of Kind.Thing:
    if dialogue.near.isNone or dialogue.near.get notin dialogue.offered:
      dialogue.answer(Message.NothingToTake)
      return
    dialogue.give(initThing(dialogue.near.get), by, is_activating = false)
    dialogue.activate(modality)
  of Kind.Place:
    dialogue.give(initPlace(dialogue.focus), by, is_activating = false)
    dialogue.activate(modality)
  of Kind.Stroke: dialogue.trace(dialogue.focus, by, modality)
  of Kind.Direction: dialogue.answer(Message.GiveDirection)
  of Kind.Amount: dialogue.give(initAmount(dialogue.amount), modality)
  of Kind.Text: discard
