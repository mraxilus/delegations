## Read file that page saved, so terminal program runs what person saw there (`settings.nim`).
##   One table serves both programs, though each holds settings that other one lacks.
##     Page writes each setting; this program takes picture and faults, and passes over rest.
##     Rounds, texts and forms of report stand in options alone, since page has none of them.
##   Fault that stands in browser has no place here, so program names it and runs without it.
##   Line that nobody can read stops program, as wrong option does, since run would measure other
##       thing than person asked for. Page passes over such line, since person mends it there.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, sequtils, strformat, strutils]

import pkg/tailor/words

import ../src/works
import ./[
  options as asked,
  picks,
  settings,
]


type Unread* = object  ## Define line of file that program cannot read.
  line*: int  ## Count lines from 1; 0 stands for file itself.
  words*: string  ## Say why.
  source*: string  ## Hold line as it stands; empty where file itself is wrong.


proc readFileSettings*(path: string): tuple[ask: Ask, left_out: Faults, unread: seq[Unread]] =
  ## Read file as options that it stands for, with faults of browser that program leaves out.
  result.ask = initAsk()
  var text: string
  try: text = readFile(path).toReadable
  except IOError:
    result.unread.add Unread(words: "No file stands there.")
    return
  let read = text.readSettings(ROOT, KEPT_FIRST)
  for problem in read.problems.sortedByIt(it.line):
    result.unread.add Unread(
      line: problem.line,
      words: problem.words[words.Language.English],
      source: text.splitLines[problem.line-1],
    )

  # Take what this program knows; picture that file lacks leaves every work in run.
  let picks = read.settings.toPicks(Picks(), Extent.Fresh)
  if Setting.Picture in read.settings.chosen: result.ask.works = {Work(picks.work)}
  result.ask.faults = picks.faults * FAULTS_WORK
  result.left_out = picks.faults - FAULTS_WORK


func lineUnread*(path: string, unread: openArray[Unread]): string =
  ## Say which lines of file nobody could read.
  ##   Finding says more of each, but project can leave findings out, and this line stays.
  let lines = unread.filterIt(it.line > 0).mapIt($it.line).deduplicate(isSorted = true)
  case lines.len
  of 0: &"Refused: `{path}` cannot be read."
  of 1: &"Refused: line {lines[0]} of `{path}`."
  else: &"Refused: lines {lines.join(\", \")} of `{path}`."


func lineLeftOut*(faults: Faults): string =
  ## Name faults that stand in browser, and so in page alone.
  let names = faults.mapIt(toLowerAscii($it)).join(", ")
  &"Left out, since page alone has them: {names}."
