## Make program of settings out of one table, so that project describes each setting and codes none.
##   Setting is act that lasts and takes one part: value out of short list, amount, or words.
##
##   |--------------------------|------------------------------------------------------------|
##   | Program gives            | Module derives                                             |
##   |--------------------------|------------------------------------------------------------|
##   | enum of settings         | acts, each by name that line and file hold                 |
##   | `described(setting)`     | each routine that dialogue and reader of lines ask for     |
##   | `sought`, if it wants    | what words lead to that table lacks, as by tags            |
##   |--------------------------|------------------------------------------------------------|
##
##   File holds node for each setting and node for each key, in any order (`files.nim`).
##     Order means nothing between two settings, and only values stand there, never steps.
##     Setting that file lacks has its first value, so file gives same state at each read.
##     It is not in `chosen` then, so page can put value there that browser gives, as language.
##     Change by any medium rewrites one value where it stands, so comments of person stay.
##   `flip` gives next value of short list, so that one key can turn it on and off.
##   Step stops at last amount, and step that changes nothing says between which amounts it goes.
##   Cost: value stands as text, so amount is read out of it at each step.
##   Cost: missing table is named as missing `described`, and not as routine that dialogue calls.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]
from std/unicode import runeLen

import ./[files, lines, parts, places, texts, words]


type  #  Define what table says of setting, and state of all of them.
  Value* = object  ## Define one value out of short list.
    name*: string  ## Hold name that file and line give it.
    shown*: Words
    said*: seq[string]  ## Hold other words that give it.

  Stepping* = tuple[word: string, by: int]  ## Define word that steps amount, as "bigger".

  Described* = object  ## Define all that media need to know of one setting.
    shown*, helps*: Words  ## Hold its name, and what it changes.
    said*: seq[string]  ## Hold other words that name it.
    kind*: Kind  ## Tell which part it takes: thing for value of list, amount or text.
    values*: seq[Value]
    low*, high*: int  ## Bound amount; high one bounds letters of text.
    step*: int = 1
    steps*: seq[Stepping]
    unit*: string
    first*: string  ## Hold value of new person.

  Settings*[A] = object  ## Define value of each setting, and which ones person chose.
    values*: array[A, string]  ## Hold each value as its text, without marks.
    chosen*: set[A]  ## Name settings that file or act gave value; page can work each other one out.


const  #  Name values that many settings share, and bound amounts.
  FLIP* = "flip"  ## Name next value of short list.
  AMOUNT_MOST = 999_999  ## Bound amount by six digits that line and file read (`parts.nim`).
  WORDS_FLIP = ["flip", "other", "switch", "toggle"]
  VALUES_SWITCH* = @[
    Value(name: "off", shown: ["off", "mipri"], said: @["disable", "hide", "remove", "without"]),
    Value(name: "on", shown: ["on", "jarco"], said: @["add", "enable", "show"]),
  ]
    ## Hold values of setting that is on or off; Lojban ones say hide and show.



#[ Values ]#

func names*(about: Described): seq[string] = about.values.mapIt(it.name)
  ## Name values out of short list, in order.


func toPart*(about: Described, value: string): Part =
  ## Give value as part that setting takes.
  case about.kind
  of Kind.Amount: initAmount(value.parseInt)
  of Kind.Text: initText(value)
  else: initThing(value)


func toValue(about: Described, now: string, part: Part): Result[string] =
  ## Give value that part leads to from one that stands, or say which values setting takes.
  template refuse(message: Words) =
    ## Give reason in place of value.
    result.problem = message
    return
  case part.kind
  of Kind.Thing:
    let at = about.names.find(if part.thing == FLIP: now else: part.thing)
    if at < 0: refuse valueUnfit(about.values.mapIt(it.shown))
    let goal = if part.thing == FLIP: (at + 1) mod about.values.len else: at
    result.value = some(about.values[goal].name)
  of Kind.Amount:
    # Step stops at last amount, and one that goes nowhere is refused.
    let
      amount = if part.is_step: now.parseInt + part.amount else: part.amount
      goal = if part.is_step: max(about.low, min(about.high, amount)) else: amount
      is_fit = goal in about.low..about.high and (goal - about.low) mod about.step == 0
    if not is_fit or (part.is_step and $goal == now):
      refuse amountUnfit(about.low, about.high, about.step)
    result.value = some($goal)
  else:
    if part.text.runeLen > about.high: refuse lettersUnfit(about.high)
    result.value = some(part.text)


func faults*(
  about: Described, languages: set[Language] = {Language.low..Language.high}
): seq[string] =
  ## Say what is wrong with row of table, for program that checks its table as it compiles.
  ##   Program names languages that it shows, and leaves cell of each other one empty.
  template expect(is_so: bool, fault: string) =
    ## Name fault where row breaks rule.
    if not is_so: result.add fault
  expect(about.kind in {Kind.Thing, Kind.Amount, Kind.Text}, "setting takes no such part")
  let shown = @[about.shown, about.helps] & about.values.mapIt(it.shown)
  for language in languages:
    expect(shown.allIt(it[language].len > 0), "words are missing in `" & $language & "`")
  expect(about.kind != Kind.Thing or about.values.len > 1, "list holds fewer than two values")
  expect(about.names.deduplicate.len == about.values.len, "two values share one name")
  expect(about.names.allIt(it.len > 0 and it != FLIP and it.allCharsInSet(Letters + Digits)),
    "name of value is no plain word")
  let is_stepped = about.step > 0 and about.low < about.high and
      (about.high - about.low) mod about.step == 0
  expect(about.kind != Kind.Amount or is_stepped, "steps miss one of two bounds")

  # Sign before number makes step of it, so amount below zero never reads back.
  expect(about.kind != Kind.Amount or (about.low >= 0 and about.high <= AMOUNT_MOST),
    "amount leaves numbers that file reads")
  if result.len > 0: return
  let is_number = about.first.len in 1..6 and about.first.allCharsInSet(Digits)
  expect(about.kind != Kind.Amount or is_number, "first value is no number")
  if result.len > 0: return
  expect(about.toValue(about.first, about.toPart(about.first)).value == some(about.first),
    "first value is none that setting takes")



#[ Program ]#

func initSettings*[A: enum](): Settings[A] =
  ## Build settings of new person.
  mixin described
  for act in A: result.values[act] = act.described.first


func part*[A: enum](settings: Settings[A], act: A): Part =
  ## Give value of setting as part that its act takes.
  mixin described
  act.described.toPart(settings.values[act])


func needs*[A: enum](act: A): Needs =
  ## Give one part that setting takes; act lasts, so that person steps value on.
  mixin described
  let about = act.described
  Needs(slots: @[Slot(kind: about.kind, low: about.low, high: about.high, step: about.step)],
      is_lasting: true)


func offers*[A: enum](
  settings: Settings[A], act: Option[A], given: openArray[Part]
): seq[string] =
  ## Name values out of short list, where act takes one.
  mixin described
  if act.isSome and act.get.described.kind == Kind.Thing: act.get.described.names else: @[]


func current*[A: enum](settings: Settings[A], act: A, given: openArray[Part]): Option[Part] =
  ## Give value that setting has now, where steps start.
  some(settings.part(act))


func ran*[A: enum](
  settings: Settings[A], act: A, parts: openArray[Part]
): Outcome[Settings[A]] =
  ## Set one value.
  mixin described
  result.state = settings
  let read = act.described.toValue(settings.values[act], parts[0])
  if read.value.isSome:
    result.state.values[act] = read.value.get
    result.state.chosen.incl act
  else: result.problem = some(read.problem)


func find*[A: enum](settings: Settings[A], point: Point): Option[string] = none(string)
  ## Name nothing, since settings have no places.

func place*[A: enum](settings: Settings[A], name: string): Option[Point] = none(Point)
  ## Give no place, for same reason.

func beside*[A: enum](
  settings: Settings[A], name: string, direction: Direction, mover: Option[string]
): Option[Point] = none(Point)
  ## Give no place, for same reason.



#[ Lines ]#

func phrases*[A: enum](settings: Settings[A]): seq[Phrase[A]] =
  ## List words that name each setting and value, in both languages.
  ##   Value that one setting alone has names that setting too, so "dark" is whole act.
  mixin described
  func spoken(name: string, shown: Words, said: seq[string]): seq[string] =
    ## List each word that gives setting or value, once; language that program lacks gives none.
    (@[name] & shown.toSeq & said).filterIt(it.len > 0).mapIt(it.toLowerAscii).deduplicate
  func spoken(value: Value): seq[string] = value.name.spoken(value.shown, value.said)
    ## List each word that gives value.
  var counts: seq[tuple[text: string, act: A]]
  for act in A:
    for value in act.described.values:
      for text in value.spoken: counts.add (text, act)

  # Name setting, then its values, and then words that step it.
  for act in A:
    let about = act.described
    for text in spoken($act, about.shown, about.said):
      result.add Phrase[A](words: text.toWords, act: some(act))
    for value in about.values:
      for text in value.spoken:
        let owner = if counts.countIt(it.text == text) == 1: some(act) else: none(A)
        result.add Phrase[A](words: text.toWords, act: owner,
          parts: @[initThing(value.name)])
    for (word, by) in about.steps:
      let parts = @[initAmount(by, is_step = true)]
      result.add Phrase[A](words: word.toWords, act: some(act), parts: parts)
  for word in WORDS_FLIP: result.add Phrase[A](words: @[word], parts: @[initThing(FLIP)])


func sought*[A: enum](settings: Settings[A], act: Option[A], words: seq[string]): Sought[A] =
  ## Give each word back; program with tags has routine of its own, which goes before this one.
  Sought[A](missed: words)



#[ File ]#

func toFile*[A: enum](
  settings: Settings[A], root: string, listed: openArray[A], keys: openArray[Key[A]] = []
): string =
  ## Write whole file of person who has none: each setting that menu lists, and then each key.
  var lines: seq[string]
  for act in listed: lines.add toText($act, [settings.part(act)])
  for key in keys: lines.add key.toText
  root.toFile(lines)


func readSettings*[A: enum](
  text, root: string, before: Settings[A]
): tuple[settings: Settings[A], keys: seq[Key[A]], problems: seq[Problem]] =
  ## Read each value and key of file, and give setting that file lacks its first value.
  ##   Setting whose node is broken keeps value from before, as each one does where list is lost.
  ##     So value that person types letter by letter never falls back between two letters.
  mixin described
  result.settings = before
  let read = readActs[A](text, root)
  result.keys = read.keys
  result.problems = read.problems
  if read.problems.anyIt(it.words == root.rootMissing): return
  for act in A:
    if act notin read.broken and not read.acts.anyIt(it.act == act):
      result.settings.values[act] = act.described.first
      result.settings.chosen.excl act

  # Take each value; step would give other state at each read.
  for told in read.acts:
    let
      part = told.parts[0]
      is_step = (part.kind == Kind.Amount and part.is_step) or
          (part.kind == Kind.Thing and part.thing == FLIP)
    if is_step:
      result.problems.add Problem(line: told.line, words: Message.StepInFile.words)
      continue
    let outcome = result.settings.ran(told.act, told.parts)
    if outcome.problem.isNone: result.settings = outcome.state
    else: result.problems.add Problem(line: told.line, words: outcome.problem.get)


func withSettings*[A: enum](text, root: string, before, after: Settings[A]): string =
  ## Write each value that changed or was chosen since page read file, and keep every other byte.
  ##   So node that person left broken stays as it is, until its own setting changes.
  ##   Value that page worked out stays out of file, until person chooses it.
  ##   Cost: undo of first choice writes value that stood before, so file holds it from then on.
  result = text
  for act in A:
    if before.values[act] != after.values[act] or act in after.chosen - before.chosen:
      result = result.withAct(root, $act, [after.part(act)])
