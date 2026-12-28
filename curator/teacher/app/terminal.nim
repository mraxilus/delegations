## Run four works in terminal, and report where time of each goes: `works [option …]`.
##
##   |---------------------|----------------------------------------------------------------|
##   | Option              | Effect                                                         |
##   |---------------------|----------------------------------------------------------------|
##   | `--work:<name>`     | run this work alone: attractor, julia, lace or texts           |
##   | `--fault:<name>`    | plant this fault, i.e. name of `Form` in `forms.nim`; or `all` |
##   | `--rounds:<count>`  | run this many rounds of each, 60 where none is given           |
##   | `--picture`         | print last frame of each picture, two cells to character       |
##   |---------------------|----------------------------------------------------------------|
##   Exit: 0 done, 2 usage error.
##
##   Report has one line for whole round, and one for each stage in it (`stages.nim`).
##     Time is median and slowest over last 64 rounds, which tally keeps.
##     Counts are most that one round gave: runs, steps, copies, blocks of memory, and bytes that
##         stay held.
##     `-` says that tallier cannot take such count in this build.
##       Under steps, it says that stage rested in some round, or that nothing in it counts steps.
##
##   Program has two builds, since one that ships hides its blocks.
##     `binaries/works` ships: allocator of Nim says what program holds, and hides its blocks.
##     `binaries/works_blocks` takes memory from C library, by `-d:useMalloc`, so tallier sees each
##         block; its times are those of another allocator.
##     Rejected: `-d:nimAllocStats`, which shows both, since it slows each block that times cover.
##
##   Round takes six acts of person, as six turns of wheel come in one frame of page (#1698).
##     Lean form answers them once, so fault `Form.Bursting` has acts to answer.
##   Tallier is package (Article II.8): it times stages and counts what each one copies and takes.
##   Faults of browser have no place in terminal, so they are refused.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, parseopt, strformat, strutils]

import pkg/tallier

import ../src/works
import ./counts


const  #  Fix usage, rounds and size of printed picture.
  USAGE = "Usage: works [--work:<attractor|julia|lace|texts>] [--fault:<name>|all] " &
      "[--rounds:<count>] [--picture]\n"
    ## Hold text printed on usage error.
  ROUNDS_DEFAULT = 60  ## Count rounds of each work where person names none.
  ROUNDS_MAX = 100_000  ## Bound rounds, so mistyped count ends.
  ROUNDS_WARM = 5
    ## Count rounds before first timed one.
    ##   First rounds take memory and fill caches; five are few beside `ROUNDS_DEFAULT`.
  ACTS = 6  ## Count acts of person in one round.
  TURN_ACT = 0.0005  ## Turn colours by this in each act, in whole turns.
  SECONDS_ROUND_WORKS = 1 / 60  ## Move works by this time in each round.
  COLUMNS = 64  ## Count characters of printed picture in one line.
  WORDS_TYPED = ["amber", "spider", "rose", "teal c", "0007"]
    ## Hold queries that person types, letter by letter, one in each round.
  LINE_ABSENT = when defined(useMalloc):
      "This build counts blocks. For times and bytes held, run `binaries/works`."
    else:
      "This build counts no blocks. `nim r tools/build.nim blocks` compiles one that does."
    ## Hold line under report, which says where to read counts that stand as `-`.

# Validate that printed picture covers sheet, with whole cells in each character.
#   Then refuse flag that slows each block, since person reads times of this program.
static:
  doAssert SIDE mod COLUMNS == 0,
    &"Side of sheet should be multiple of `{COLUMNS}`, count of columns; got `{SIDE}`."
  doAssert not defined(nimAllocStats),
    "Times should come from build without `-d:nimAllocStats`; count blocks with `-d:useMalloc`."


type Ask = object  ## Define what person asked for.
  works: set[Work]
  forms: set[Form]
  rounds: int
  has_picture: bool

var  #  Hold state of works in globals, since their size would cross stack.
  STUDIO_TERMINAL: Studio
  TEXTS_TERMINAL = initTexts()
  TALLY_TERMINAL: Tally[Stage]  ## Hold what tallier measured of one work and fault.



#[ Options ]#

func parsed[T: enum](text: string, among: set[T]): Option[T] =
  ## Read member of set by its name, with case ignored; none where set lacks it.
  for member in among:
    if cmpIgnoreCase($member, text) == 0: return some(member)


proc readAsk(): Option[Ask] =
  ## Read options of command line; none where one is unknown or has no such value.
  var ask = Ask(
    works: {Work.low..Work.high},
    forms: {Form.Lean},
    rounds: ROUNDS_DEFAULT,
    has_picture: false
  )
  const forms_work = {Form.low..Form.high} - FORMS_BROWSER
  for kind, key, value in getopt():
    case (if kind == cmdLongOption: key else: "")
    of "work":
      let work = parsed(value, {Work.low..Work.high})
      if work.isNone: return none(Ask)
      ask.works = {work.get}
    of "fault":
      let form = parsed(value, forms_work)
      if value == "all": ask.forms = forms_work
      elif form.isSome: ask.forms = {form.get}
      else: return none(Ask)
    of "rounds":
      try: ask.rounds = value.parseInt
      except ValueError: return none(Ask)
      if ask.rounds notin 1..ROUNDS_MAX: return none(Ask)
    of "picture": ask.has_picture = true
    else: return none(Ask)
  some(ask)



#[ Rounds ]#

template timed(name: Stage, steps: untyped) = TALLY_TERMINAL.stageCounted(name, steps)
  ## Run stage of work under clock of tally, and count its steps beside it.


proc runRound(work: Work, form: Form, round: int) =
  ## Run one round of work, with acts of person before it.
  if work in WORKS_DRAWN:
    var turns: array[ACTS, float]
    for turn in turns.mitems: turn = TURN_ACT
    TALLY_TERMINAL.run:
      STUDIO_TERMINAL.drawStaged(work, SECONDS_ROUND_WORKS, turns, form, false, timed)
    return
  var queries: seq[string]
  let word = WORDS_TYPED[round mod WORDS_TYPED.len]
  for last in 0..<min(word.len, ACTS): queries.add word[0..last]
  TALLY_TERMINAL.run: TEXTS_TERMINAL.drawStaged(queries, form, timed)


proc measureRounds(work: Work, form: Form, rounds: int) =
  ## Run so many rounds of work and fault under tally, after few that nobody times.
  TALLY_TERMINAL.stop
  for round in 0..<ROUNDS_WARM: runRound(work, form, round)
  TALLY_TERMINAL.start
  for round in 0..<rounds: runRound(work, form, round)



#[ Printing ]#

func meanAt(pixels: Pixels; row, column: int): Colour =
  ## Give mean colour of square of cells that one half of character stands for.
  const cells = SIDE div COLUMNS
  for down in 0..<cells:
    for right in 0..<cells:
      let pixel = pixels[(row*cells+down)*SIDE+column*cells+right]
      result.red += float(pixel and 0xff)
      result.green += float(pixel shr 8 and 0xff)
      result.blue += float(pixel shr 16 and 0xff)
  const count = float(cells * cells)
  result = Colour(red: result.red / count, green: result.green / count, blue: result.blue / count)


proc printPicture(pixels: Pixels) =
  ## Print picture by half blocks: upper cell as ink of character, and lower one as its ground.

  func code(colour: Colour): string =
    ## Give three lights as terminal reads them.
    &"{int(colour.red)};{int(colour.green)};{int(colour.blue)}"

  for line in 0 ..< COLUMNS div 2:
    var text = ""
    for column in 0..<COLUMNS:
      let (above, below) = (pixels.meanAt(2 * line, column), pixels.meanAt(2 * line + 1, column))
      text.add &"\e[38;2;{above.code};48;2;{below.code}m▀"
    echo text, "\e[0m"


func shown(milliseconds: Option[float]): string =
  ## Render time in milliseconds, for column of report.
  if milliseconds.isNone: "-" else: milliseconds.get.formatFloat(ffDecimal, 3)


func shown(steps: Option[int]): string =
  ## Render count of steps, for column of report; `-` where some round took none.
  if steps.isNone: "-" else: insertSep($steps.get, ',')


func shown(count: Count, measure: Measure): string =
  ## Render count of measure, for column of report; `-` where tallier cannot take it.
  if count.amounts[measure].isNone: "-" else: insertSep($count.whole(measure), ',')


proc printReport(work: Work, form: Form) =
  ## Print line of whole round, and line of each stage that ran.
  ##   Stage takes its place by order of frame, so two faults compare line by line.
  let counts = TALLY_TERMINAL.takeCounts(Unit.Run)
  echo alignLeft($work, 11), alignLeft($form, 11), alignLeft("round", 9),
      align(TALLY_TERMINAL.median(Unit.Run, Measure.Time).shown, 9),
      align(TALLY_TERMINAL.most(Unit.Run, Measure.Time).shown, 12)
  for stage in StageShown.low..StageShown.high:
    let count = counts[stage]
    if count.runs == 0: continue
    echo repeat(' ', 22), alignLeft(($stage).toLowerAscii, 9),
        align(TALLY_TERMINAL.median(Unit.Run, stage, Measure.Time, as_own = true).shown, 9),
        align(TALLY_TERMINAL.most(Unit.Run, stage, Measure.Time, as_own = true).shown, 12),
        align($count.runs, 6), align(count.steps.shown, 12),
        align(count.shown(Measure.Copies), 11), align(count.shown(Measure.BytesCopied), 13),
        align(count.shown(Measure.Allocations), 9), align(count.shown(Measure.BytesHeld), 12)


proc main(): int =
  ## Run each work that person asked for, in each form, and print one row for each pair.
  let ask = readAsk()
  if ask.isNone:
    stderr.write &"Options should be as usage says; got `{commandLineParams().join(\" \")}`.\n"
    stderr.write USAGE
    return 2
  STUDIO_TERMINAL.prepare
  echo "work       fault      stage    median ms  slowest ms  runs       steps     copies  " &
      " bytes copied   blocks  bytes held"
  for work in ask.get.works:
    for form in ask.get.forms:
      measureRounds(work, form, ask.get.rounds)
      printReport(work, form)
    if work == Work.Texts:
      echo &"  {TEXTS_TERMINAL.found} texts hold `{TEXTS_TERMINAL.query}`; first of them:"
      for place in TEXTS_TERMINAL.rows: echo "  ", TEXTS_TERMINAL.text(place)
    elif ask.get.has_picture: STUDIO_TERMINAL.sheet(work).pixels.printPicture
  echo LINE_ABSENT


when isMainModule:
  quit main()
