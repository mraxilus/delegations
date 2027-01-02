## Make program of settings out of one table, so that project describes each setting and codes none.
##   Setting is action that lasts and takes one parameter: value out of short list, amount or words.
##     Row with no value is button, whose name alone runs it, as "clear each fault".
##
##   |-----------------------|--------------------------------------------------------|
##   | Program gives         | Module derives                                         |
##   |-----------------------|--------------------------------------------------------|
##   | enum of settings      | actions, each by name that line and file hold          |
##   | `described(setting)`  | each routine that dialogue and reader of lines ask for |
##   | `sought`, if it wants | what words lead to that table lacks, as by tags        |
##   | `pressed`, for button | nothing, since program alone knows what button does    |
##   | `ran`, if it wants    | refusal that no table can say, in file as in line      |
##   |-----------------------|--------------------------------------------------------|
##
##   Own `ran` leads to one of module where it names type, as `ran[Row](settings, action, given)`.
##     It judges each value alone, since values of file come in any order.
##     Cost: without that type it calls itself, until program runs out of stack.
##   File holds node for each setting and node for each key, in any order (`files.nim`).
##     Order means nothing between two settings, and only values stand there, never steps.
##     Setting that file lacks has its first value, so file gives same state at each read.
##     It is not in `chosen` then, so page can put value there that browser gives, as language.
##     Change by any modality rewrites one value where it stands, so comments of person stay.
##   `flip` gives next value of short list, so that one key can turn it on and off.
##   Step stops at last amount, and step that changes nothing says between which amounts it goes.
##     Amount can hold fraction and stand below zero, and its table says so by its bounds alone.
##   Table is constant, so compiler makes list of its words once, and no line pays for it.
##     Declare `described` as template that names row of constant, as `LUT[setting]`.
##       Routine works too, and copies whole row at each call in browser.
##     Cost: table that program builds as it runs does not compile; compiler then says that it
##         "requires too many iterations", or that it cannot evaluate at compile time.
##     Cost: list adds about 2 kB to script of page for each switch.
##   Cost: value stands as text, so amount is read out of it at each step.
##   Cost: missing table is named as missing `described`, and not as routine that dialogue calls.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]
from std/unicode import runeLen

import ./[amounts, files, lines, parameters, places, texts, words]


type  #  Define what table says of setting, and state of all of them.
  Value* = object  ## Define one value out of short list.
    name*: string  ## Hold name that file and line give it.
    shown*: Words
    said*: seq[string]  ## Hold other words that give it.

  Stepping* = tuple[word: string, by: float]  ## Define word that steps amount, as "bigger".

  Described* = object  ## Define all that modalities need to know of one setting.
    shown*: Words
    helps*: Words  ## Hold what it changes; empty where its name says so already.
    said*: seq[string]  ## Hold other words that name it.
    has_value*: bool = true
      ## Tell whether it holds value; one without is button, as "clear", or takes words, as "find".
    kind*: Kind  ## Tell which parameter it takes: thing for value of list, amount or text.
    values*: seq[Value]
    low*, high*: float  ## Bound amount; high one bounds letters of text.
    step*: float = 1
    is_smooth*: bool  ## Tell whether amount can stand between two steps, as one that drag gives.
    steps*: seq[Stepping]
    unit*: string
    first*: string  ## Hold value of new person.

  Settings*[A] = object  ## Define value of each setting, and which ones person chose.
    values*: array[A, string]  ## Hold each value as its text, without marks.
    chosen*: set[A]
      ## Name settings that file or action gave value; page can work each other one out.
    revision*: int
      ## Hold number of what program keeps itself, as text, so one undo gives back that too.
      ##   Program lists each version, and gives place of new one with state to `replace`.
      ##     Letters that follow change that version in place, else each one takes step of undo.
      ##   Module only carries it: no file holds it, and neither setting nor button moves it.


const  #  Name values that many settings share.
  FLIP* = "flip"  ## Name next value of short list.
  WORDS_FLIP = ["flip", "other", "switch", "toggle"]
  VALUES_SWITCH* = @[
    Value(name: "off", shown: ["off", "mipri"], said: @["disable", "hide", "remove", "without"]),
    Value(name: "on", shown: ["on", "jarco"], said: @["add", "enable", "show"]),
  ]
    ## Hold values of setting that is on or off; Lojban ones say hide and show.



#[ Values ]#

func names*(about: Described): seq[string] = about.values.mapIt(it.name)
  ## Name values out of short list, in order.


func toSlot(about: Described): Slot =
  ## Give slot that setting takes.
  Slot(kind: about.kind, low: about.low, high: about.high, step: about.step,
      is_smooth: about.is_smooth)


func toParameter*(about: Described, value: string): Parameter =
  ## Give value as parameter that setting takes.
  case about.kind
  of Kind.Amount: initAmount(value.toAmount.get)
  of Kind.Text: initText(value)
  else: initThing(value)


func toValue(about: Described, now: string, parameter: Parameter): Result[string] =
  ## Give value that parameter leads to from one that stands, or say which values setting takes.
  template refuse(message: Words) =
    ## Give reason in place of value.
    result.problem = message
    return
  case parameter.kind
  of Kind.Thing:
    let at = about.names.find(if parameter.thing == FLIP: now else: parameter.thing)
    if at < 0: refuse valueUnfit(about.values.mapIt(it.shown))
    let goal = if parameter.thing == FLIP: (at + 1) mod about.values.len else: at
    result.value = some(about.values[goal].name)
  of Kind.Amount:
    # Step stops at last amount, and one that goes nowhere is refused.
    let
      scale = about.toSlot.scale
      goal = if parameter.is_step: scale.stepped(now.toAmount.get, parameter.amount)
        else: scale.fitted(parameter.amount)
    if goal.isNone or (parameter.is_step and goal.get.toText == now):
      refuse scale.amountUnfit(parameter.is_step)
    result.value = some(goal.get.toText)
  else:
    if parameter.text.runeLen > int(about.high): refuse lettersUnfit(int(about.high))
    result.value = some(parameter.text)


func faults*(
  about: Described, languages: set[Language] = {Language.low..Language.high}
): seq[string] =
  ## Say what is wrong with row of table, for program that checks its table as it compiles.
  ##   Program names languages that it shows, and leaves cell of each other one empty.
  template expect(is_so: bool, fault: string) =
    ## Name fault where row breaks rule.
    if not is_so: result.add fault
  expect(about.kind in {Kind.Thing, Kind.Amount, Kind.Text}, "setting takes no such parameter")
  let
    is_helped = languages.anyIt(about.helps[it].len > 0)
    shown = @[about.shown] & about.values.mapIt(it.shown) &
        (if is_helped: @[about.helps] else: @[])
  for language in languages:
    expect(shown.allIt(it[language].len > 0), "words are missing in `" & $language & "`")
  if not about.has_value:
    # Row of words keeps their kind and their bound; each other field would mean nothing.
    var bare = Described(shown: about.shown, helps: about.helps, said: about.said, has_value: false)
    if about.kind == Kind.Text and about.high >= 1:
      (bare.kind, bare.high) = (about.kind, about.high)
    expect(about == bare, "row that holds no value has one, or bound of one")
    return
  expect(about.kind != Kind.Thing or about.values.len > 1, "list holds fewer than two values")
  expect(about.names.deduplicate.len == about.values.len, "two values share one name")
  expect(about.names.allIt(it.len > 0 and it != FLIP and it.allCharsInSet(Letters + Digits)),
    "name of value is no plain word")

  # Check amounts, and that each word which steps them goes by whole steps.
  if about.kind == Kind.Amount:
    let scale = about.toSlot.scale
    result.add scale.faults
    if result.len > 0: return
    for (word, by) in about.steps:
      expect(scale.stepped(about.low, by).isSome, "`" & word & "` goes by no whole count of steps")
    expect(about.first.toAmount.isSome, "first value is no number")
  if result.len > 0: return
  expect(about.toValue(about.first, about.toParameter(about.first)).value == some(about.first),
    "first value is none that setting takes")



#[ Program ]#

func initSettings*[A: enum](): Settings[A] =
  ## Build settings of new person.
  mixin described
  for action in A: result.values[action] = action.described.first


func isAlike*[A: enum](a, b: Settings[A]): bool = a.values == b.values and a.revision == b.revision
  ## Tell whether both hold same values, since `chosen` shows in file alone.


func parameter*[A: enum](settings: Settings[A], action: A): Parameter =
  ## Give value of setting as parameter that its action takes.
  mixin described
  action.described.toParameter(settings.values[action])


func needs*[A: enum](action: A): Needs =
  ## Give one parameter that setting takes; action lasts, so that person steps value on.
  ##   Button takes none, so its name alone runs it; action of words ends once it has them.
  mixin described
  let about = action.described
  if about.has_value or about.kind == Kind.Text:
    Needs(slots: @[about.toSlot], is_lasting: about.has_value)
  else: Needs()


func offers*[A: enum](
  settings: Settings[A], action: Option[A], given: openArray[Parameter]
): seq[string] =
  ## Name values out of short list, where action takes one.
  mixin described
  if action.isSome and action.get.described.kind == Kind.Thing: action.get.described.names else: @[]


func current*[A: enum](
  settings: Settings[A], action: A, given: openArray[Parameter]
): Option[Parameter] =
  ## Give value that setting has now, where steps start.
  some(settings.parameter(action))


func withFirst*[A: enum](settings: Settings[A], actions: set[A]): Settings[A] =
  ## Give several settings their first value at once, as button that clears them does.
  mixin described
  result = settings
  for action in actions: result.values[action] = action.described.first


func pressed*[A: enum](settings: Settings[A], action: A): Settings[A] {.error:
  "Give `pressed(settings, action)`, since table holds button, and program alone knows its work."
.}
  ## Refuse build of program whose table holds button, and that does not say what button does.


func isHoldingButton[A: enum](): bool =
  ## Tell whether table holds row with neither value nor words.
  mixin described
  for action in A:
    if not action.described.has_value and action.described.kind != Kind.Text: return true


func ran*[A: enum](
  settings: Settings[A], action: A, parameters: openArray[Parameter]
): Outcome[Settings[A]] =
  ## Set one value, or press button; action of words changes none, and page reads words in `last`.
  mixin described, pressed
  result.state = settings
  if parameters.len == 0:
    when isHoldingButton[A]():
      result.state = settings.pressed(action)
      result.state.revision = settings.revision  # Button that starts all over keeps text.
    return
  let read = action.described.toValue(settings.values[action], parameters[0])
  if read.value.isNone: result.problem = some(read.problem)
  elif action.described.has_value:
    result.state.values[action] = read.value.get
    result.state.chosen.incl action
  elif read.value.get.strip.len == 0: result.problem = some(Message.WordsMissing.words)


func find*[A: enum](settings: Settings[A], point: Point): Option[string] = none(string)
  ## Name nothing, since settings have no places.

func place*[A: enum](settings: Settings[A], name: string): Option[Point] = none(Point)
  ## Give no place, for same reason.

func beside*[A: enum](
  settings: Settings[A], name: string, direction: Direction, mover: Option[string]
): Option[Point] = none(Point)
  ## Give no place, for same reason.



#[ Lines ]#

func phrasesDescribed[A: enum](): seq[Phrase[A]] =
  ## List words that name each setting and value, in both languages, and words that step it.
  mixin described
  func spoken(name: string, shown: Words, said: seq[string]): seq[string] =
    ## List each word that gives setting or value, once; language that program lacks gives none.
    (@[name] & shown.toSeq & said).filterIt(it.len > 0).mapIt(it.toLowerAscii).deduplicate
  for action in A:
    let about = action.described
    for text in spoken($action, about.shown, about.said):
      result.add Phrase[A](words: text.toWords, action: some(action))
    for value in about.values:
      let parameters = @[initThing(value.name)]
      for text in value.name.spoken(value.shown, value.said):
        result.add Phrase[A](words: text.toWords, action: some(action), parameters: parameters)
    for (word, by) in about.steps:
      let parameters = @[initAmount(by, is_step = true)]
      result.add Phrase[A](words: word.toWords, action: some(action), parameters: parameters)
  for word in WORDS_FLIP: result.add Phrase[A](words: @[word], parameters: @[initThing(FLIP)])


func phrases*[A: enum](settings: Settings[A]): seq[Phrase[A]] =
  ## List words that name each setting and value.
  ##   Value that one setting alone has names that setting too, so "dark" is whole action.
  mixin described
  const known = phrasesDescribed[A]()
  known


func sought*[A: enum](settings: Settings[A], action: Option[A], words: seq[string]): Sought[A] =
  ## Give each word back; program with tags has routine of its own, which goes before this one.
  Sought[A](missed: words)



#[ File ]#

func toFile*[A: enum](
  settings: Settings[A], root: string, listed: openArray[A], keys: openArray[Key[A]] = []
): string =
  ## Write whole file of person who has none: each setting that menu lists, and then each key.
  ##   It names version of program where keys do, so no key that person takes out comes back.
  ##     Program whose own action is named `version` writes none, since build refuses `withKeys`.
  mixin described
  var lines: seq[string]
  for action in listed:
    if action.described.has_value: lines.add toText($action, [settings.parameter(action)])
  for key in keys: lines.add key.toText
  result = root.toFile(lines)
  when compiles(result.withKeys(root, keys)): result = result.withKeys(root, keys)


func readSettings*[A: enum](
  text, root: string, before: Settings[A]
): tuple[settings: Settings[A], keys: seq[Key[A]], problems: seq[Problem]] =
  ## Read each value and key of file, and give setting that file lacks its first value.
  ##   Setting whose node is broken keeps value from before, as each one does where list is lost.
  ##     So value that person types letter by letter never falls back between two letters.
  ##   Program that has `ran` of its own decides here too, so file and line refuse same values.
  mixin described, ran
  result.settings = before
  let read = readActions[A](text, root)
  result.keys = read.keys
  result.problems = read.problems
  if read.problems.anyIt(it.words == root.rootMissing): return
  for action in A:
    if action notin read.broken and not read.actions.anyIt(it.action == action):
      result.settings.values[action] = action.described.first
      result.settings.chosen.excl action

  # Take each value; step would give other state at each read, and row without value holds none.
  #   Setting that stands more than once takes its last value that counts, and is named there.
  var
    counts: array[A, int]
    lines: array[A, int]
  for told in read.actions:
    let is_step = not told.action.described.has_value or
        (told.parameters[0].kind == Kind.Amount and told.parameters[0].is_step) or
        (told.parameters[0].kind == Kind.Thing and told.parameters[0].thing == FLIP)
    if is_step:
      result.problems.add Problem(line: told.line, words: Message.StepInFile.words)
      continue
    let outcome = result.settings.ran(told.action, told.parameters)
    if outcome.problem.isSome:
      result.problems.add Problem(line: told.line, words: outcome.problem.get)
      continue
    result.settings = outcome.state
    inc counts[told.action]
    lines[told.action] = told.line
  for action in A:
    if counts[action] > 1:
      result.problems.add Problem(line: lines[action], words: ($action).settingTwice)
  result.problems.sortByLine


func withSettings*[A: enum](text, root: string, before, after: Settings[A]): string =
  ## Write each value that changed or was chosen since page read file, and keep every other byte.
  ##   So node that person left broken stays as it is, until its own setting changes.
  ##   Value that page worked out stays out of file, until person chooses it.
  ##   Cost: undo of first choice writes value that stood before, so file holds it from then on.
  result = text
  for action in A:
    if before.values[action] != after.values[action] or action in after.chosen - before.chosen:
      result = result.withAction(root, $action, [after.parameter(action)])
