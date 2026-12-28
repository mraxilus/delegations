## Read options of terminal program, and tell each argument that it refuses.
##   One table names each option, so usage, reading and refusal never disagree (Article II.1).
##   Reading goes on past wrong argument, so person mends all of them at once.
##   Later option of one name wins, so script can add option of its own to command line.
##     Faults add up instead, since frame takes as many as person plants.
##   This module prints nothing, so project that wants no findings keeps it.
##     Finding of each refusal comes from crier (`refusals.nim`).
##   Each argument is read alone, by `std/parseopt`.
##     Reason: after bare `:`, that module takes next argument as value.
##       Refusal could then not tell which of both was wrong.

{.experimental: "strictFuncs".}

import std/[options, parseopt, sequtils, strformat, strutils, unicode, wordwrap]

import ../src/works


const  #  Fix rounds that person can ask for.
  ROUNDS_DEFAULT = 60  ## Count rounds of each work where person names none.
  ROUNDS_MAX = 100_000  ## Bound rounds, so mistyped count ends.
  FAULT_ALL = "all"  ## Name every fault in one frame.
  FAULT_EACH = "each"  ## Name one run for each fault, after run of what person named beside it.
  WIDTH_USAGE = 78  ## Bound runes of line of usage, which narrow terminal shows whole.

type  #  Define options, and what reading them gives.
  Setting* {.pure.} = enum  ## Define what person sets by option, in order that usage lists.
    Works
    Fault
    Rounds
    Texts
    Picture
    Report
    Help

  Layout* {.pure.} = enum  ## Define forms of refusal, which person can force (STYLE.md §3).
    Terminal  ## Print block over several lines.
    Line  ## Print one line for each refusal.

  Ask* = object  ## Define what person asked for.
    works*: set[Work]
    faults*: Faults  ## Hold faults that each run plants.
    is_each*: bool  ## Tell whether person asked for run of each other fault, planted on those.
    rounds*: int
    texts*: CountTexts
    has_picture*: bool
    layout*: Option[Layout]  ## Hold none where stream that takes refusals decides.
    has_help*: bool

  Reason* {.pure.} = enum  ## Define why program refuses argument.
    Argument  ## Say that it is no option.
    Name  ## Say that no option has its name.
    Value  ## Say that option takes other values.

  Refusal* = object  ## Define one argument that program refuses, and which part of it is wrong.
    argument*: int  ## Count arguments before it.
    column*: int  ## Count runes of argument before wrong part.
    reason*: Reason
    setting*: Option[Setting]  ## Name option whose value is wrong; none for other reasons.
    actual*: string  ## Hold wrong part.

const OPTIONS*: array[Setting, tuple[name, value, effect, absent: string]] = [
  Setting.Works: ("work", "<name>", "run this work alone", "run every work"),
  Setting.Fault: ("fault", "<name>", "plant this fault too", "plant none"),
  Setting.Rounds: (
    "rounds", "<count>", "run this many rounds of each work", &"run {ROUNDS_DEFAULT} rounds"
  ),
  Setting.Texts: ("texts", "<count>", "search this many texts", &"search {TEXTS_LIVE} texts"),
  Setting.Picture: (
    "picture", "", "print last frame of each picture, two cells to character", "print none"
  ),
  Setting.Report: (
    "form", "<name>", "print each refusal in this form", "let terminal or pipe choose it"
  ),
  Setting.Help: ("help", "", "print each option, and run nothing", "run works"),
]
  ## Hold name of each option, its value, and what program does with it and without it.



#[ Values ]#

func names*(setting: Setting): seq[string] =
  ## Give each name that option takes as value, none where it takes count or nothing.
  case setting
  of Setting.Works:
    for work in Work: result.add toLowerAscii($work)
  of Setting.Fault:
    for fault in FAULTS_WORK: result.add toLowerAscii($fault)
    result.add [FAULT_ALL, FAULT_EACH]
  of Setting.Report:
    for layout in Layout: result.add toLowerAscii($layout)
  of Setting.Rounds, Setting.Texts, Setting.Picture, Setting.Help: discard


func counts*(setting: Setting): Option[Slice[int]] =
  ## Give least and greatest count that option takes, none where it takes no count.
  case setting
  of Setting.Rounds: some(1..ROUNDS_MAX)
  of Setting.Texts: some(int(CountTexts.low)..int(CountTexts.high))
  of Setting.Works, Setting.Fault, Setting.Picture, Setting.Report, Setting.Help:
    none(Slice[int])


func values*(setting: Setting): string =
  ## Say which values option takes, as `line or terminal` or `1 to 9`; empty where it takes none.
  let (names, counts) = (setting.names, setting.counts)
  if counts.isSome: return &"{counts.get.a} to {counts.get.b}"
  if names.len == 0: return ""
  names[0..^2].join(", ") & " or " & names[^1]


func parsed[T: enum](text: string, among: set[T]): Option[T] =
  ## Read member of set by its name, with case ignored; none where set lacks it.
  for member in among:
    if cmpIgnoreCase($member, text) == 0: return some(member)


func parsed(text: string, among: Slice[int]): Option[int] =
  ## Read count in range; none where text holds none, or one outside.
  try:
    let count = text.parseInt
    if count in among: return some(count)
  except ValueError: discard


func take(ask: var Ask, setting: Setting, value: string): bool =
  ## Take value of option into what person asks for, and tell whether option has such value.
  ##   Wrong value changes nothing, so refusal of it says nothing of options before it.
  case setting
  of Setting.Works:
    let work = parsed(value, {Work.low..Work.high})
    if work.isSome: ask.works = {work.get}
    work.isSome
  of Setting.Fault:
    let
      fault = parsed(value, FAULTS_WORK)
      is_all = cmpIgnoreCase(value, FAULT_ALL) == 0
      is_each = cmpIgnoreCase(value, FAULT_EACH) == 0
    if fault.isSome: ask.faults.incl fault.get
    if is_all: ask.faults = FAULTS_WORK
    if is_each: ask.is_each = true
    fault.isSome or is_all or is_each
  of Setting.Rounds:
    let rounds = parsed(value, setting.counts.get)
    if rounds.isSome: ask.rounds = rounds.get
    rounds.isSome
  of Setting.Texts:
    let texts = parsed(value, setting.counts.get)
    if texts.isSome: ask.texts = texts.get
    texts.isSome
  of Setting.Report:
    let layout = parsed(value, {Layout.low..Layout.high})
    if layout.isSome: ask.layout = layout
    layout.isSome
  of Setting.Picture:
    if value.len == 0: ask.has_picture = true
    value.len == 0
  of Setting.Help:
    if value.len == 0: ask.has_help = true
    value.len == 0


func initAsk(): Ask =
  ## Give what program does where person names no option.
  Ask(
    works: {Work.low..Work.high},
    faults: {},
    is_each: false,
    rounds: ROUNDS_DEFAULT,
    texts: TEXTS_LIVE,
    has_picture: false,
    layout: none(Layout),
    has_help: false,
  )


func stacks*(ask: Ask): seq[Faults] =
  ## Give faults of each run, in order: those that person named, then each other one on top.
  result.add ask.faults
  if not ask.is_each: return
  for fault in FAULTS_WORK - ask.faults: result.add ask.faults + {fault}


func isTaken*(setting: Setting, value: string): bool =
  ## Tell whether option has such value, for finding that proposes one.
  var ask = initAsk()
  ask.take(setting, value)



#[ Reading ]#

proc readAsk*(arguments: openArray[string]): tuple[ask: Ask, refused: seq[Refusal]] =
  ## Read each argument of command line, and refuse each wrong one, in their order.
  result.ask = initAsk()
  for at, argument in arguments:
    var parser = initOptParser(@[argument])
    parser.next
    if parser.kind != cmdLongOption:
      result.refused.add Refusal(argument: at, reason: Reason.Argument, actual: argument)
      continue
    let setting = Setting.toSeq.filterIt(OPTIONS[it].name == parser.key)
    if setting.len == 0:
      result.refused.add Refusal(argument: at, reason: Reason.Name, actual: "--" & parser.key)
      continue
    if result.ask.take(setting[0], parser.val): continue
    result.refused.add Refusal(
      argument: at,
      column: argument.runeLen - parser.val.runeLen,
      reason: Reason.Value,
      setting: some(setting[0]),
      actual: parser.val,
    )


func spelled*(setting: Setting, value = OPTIONS[setting].value): string =
  ## Spell option as person writes it, as `--work:lace`.
  "--" & OPTIONS[setting].name & (if value.len > 0: ":" & value else: "")


func usage*(): string =
  ## Give text that names each option, with what program does with it and without it, and values.
  let width = max(Setting.mapIt(it.spelled.len)) + 4  # Two spaces on both sides.
  result = "Usage: works [option …]\n"
  for setting in Setting:
    var head = "  " & setting.spelled  # First line alone names option.
    for text in [&"{OPTIONS[setting].effect}; else {OPTIONS[setting].absent}", setting.values]:
      if text.len == 0: continue
      for line in text.wrapWords(WIDTH_USAGE - width).splitLines:
        result.add alignLeft(head, width) & line & "\n"
        head = ""
