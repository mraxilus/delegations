## Describe each setting that person keeps in file, in one table, so `tailor` can read that file.
##   File is text of NIF that person writes and changes by hand, comments among it.
##     Its list `rictadni` holds node for each setting, as `(effort high)`; `README.md` shows it.
##   Table names no credential, no endpoint, no workspace and no path, so file can name none.
##     Person can give file away, and take one of other person.
##     File that named endpoint could send credential of person to host of its writer.
##   Line that reader cannot take is problem, and not guess, since run can cost money.
##     Problem quotes node of setting from that line too, since most words of `tailor` name none.
##       It quotes nothing else, since person can put credential in file by mistake.
##   Setting that file lacks stays without value, and `suggester` then takes that of service.
##   Words here are for terminal, so no table of shown words holds them (Article XIII.2).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, sequtils, strutils]

import tailor/[parameters, settings]
from tailor/words as spoken import nil

import ../src/rictadni/suggestions as asked


type
  Setting* {.pure.} = enum  ## Define each setting, by name that file gives it.
    Service = "service"
    Model = "model"
    Effort = "effort"
    Port = "port"

  Kept* = object  ## Define what file of settings gives.
    values*: array[Setting, Option[string]]  ## Hold value of each setting that file names.
    problems*: seq[string]  ## Say what is wrong with each line that reader cannot take, in order.

const  #  Fix root of file, and bounds of its values.
  ROOT = "rictadni"  ## Open list of file.
  PORT_SERVED_DEFAULT* = 8461  ## Hold port of `suggester --serve` where person names none.
  PORT_MAX* = 65_535  ## Bound port from above, as TCP does.
  PROBLEMS_SHOWN_MAX = 20
    ## Bound problems that report names, since broken file can hold two for each of its bytes.
  LETTERS_MODEL_MAX = 200
    ## Bound letters of model; project cap, past length of names that services list.


func toWords(english: string): spoken.Words = [spoken.Language.English: english, ""]
  ## Give words in English alone, since terminal shows no other language.


func toValues[E: enum](): seq[Value] =
  ## Give each member of enum as value of setting, by name that file and environment give it.
  for member in E: result.add Value(name: $member, shown: ($member).toWords)


const LUT_DESCRIBED_BY_SETTING: array[Setting, Described] = [
  Setting.Service: Described(
    shown: "Service".toWords, helps: "Service that suggests gismu".toWords,
    kind: Kind.Thing, values: toValues[asked.Service](), first: $asked.Service.Claude,
  ),
  Setting.Model: Described(
    shown: "Model".toWords, helps: "Model of that service, or its own where empty".toWords,
    kind: Kind.Text, high: LETTERS_MODEL_MAX, first: "",
  ),
  Setting.Effort: Described(
    shown: "Effort".toWords, helps: "How long that model thinks".toWords,
    kind: Kind.Thing, values: toValues[asked.Effort](), first: $EFFORT_DEFAULT,
  ),
  Setting.Port: Described(
    shown: "Port".toWords, helps: "Port that serves tag page on this machine".toWords,
    kind: Kind.Amount, low: 1, high: PORT_MAX, first: $PORT_SERVED_DEFAULT,
  ),
]
  ## Hold row of each setting.

static:
  for setting in Setting:
    let faults = LUT_DESCRIBED_BY_SETTING[setting].faults({spoken.Language.English})
    doAssert faults.len == 0,
      "Row of `" & $setting & "` should be whole; got `" & faults.join("; ") & "`."


template described*(setting: Setting): Described = LUT_DESCRIBED_BY_SETTING[setting]
  ## Name row of setting; each routine of `tailor` asks for it by this name.


func quoted(line: string): string =
  ## Give each node of line that opens with name of setting, and nothing that stands beside it.
  for setting in Setting:
    let opening = "(" & $setting
    var at = line.find(opening)
    while at >= 0:
      let
        after = at + opening.len
        closing = line.find(')', after)
        stop = if closing < 0: line.high else: closing
      if after > line.high or line[after] notin IdentChars:
        result.add (if result.len > 0: " " else: "") & line[at..stop]
      at = line.find(opening, after)


func readKept*(text, path: string): Kept =
  ## Read file of settings out of its text; path stands before line of each problem.
  let
    read = text.readSettings(ROOT, initSettings[Setting]())
    lines = text.split('\n')
    problems = read.problems.sortedByIt(it.line)
  for problem in problems[0 ..< min(problems.len, PROBLEMS_SHOWN_MAX)]:
    let quote = lines[problem.line-1].quoted
    result.problems.add path & ":" & $problem.line & ": " &
        problem.words[spoken.Language.English].toPrintable(RUNES_SHOWN) &
        (if quote.len > 0: " Line holds `" & quote.toPrintable(RUNES_SHOWN) & "`." else: "")
  if problems.len > PROBLEMS_SHOWN_MAX:
    result.problems.add path & ": " & $(problems.len - PROBLEMS_SHOWN_MAX) & " more problems."
  if result.problems.len > 0: return
  for setting in read.settings.chosen:
    if read.settings.values[setting].len > 0:
      result.values[setting] = some(read.settings.values[setting])
