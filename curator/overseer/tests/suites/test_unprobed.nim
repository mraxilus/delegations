## Hold list of imported routines that no probe reaches, over project that compiler builds here.
##   Names of fixture are shared on purpose, since reader by name alone would mistake each of them.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, unittest]
import ../../src/[findings, layout, unprobed]
import ./fixtures


const  #  Write project that pins other one, and module that probes take their mark from.
  TAGGER = "contributor/bangu/tagger"  ## Name project that pins parser.
  CLONE = TAGGER & "/dependencies/parser/contributor/common/parser"  ## Locate parser in its clone.
  PROBES = TAGGER & "/" & PATH_PROBES  ## Locate probes of importer.
  FOLDER_TALLIER = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir /
      "contributor/common/tallier/src"  ## Locate tallier of this tree, whose mark probes carry.
  MODULE_PARSER = """
type Word* = object
  kind*: int

const LIMIT* = 3

func kind*(w: Word, by: int): int = w.kind + by

func replace*(w: Word): Word = w

iterator letters*(w: Word): int =
  for i in 0..w.kind: yield i

template twice*(w: Word): int = w.kind * 2

func slow*(w: Word): int =
  type Local = object
    value: int
  Local(value: w.kind + LIMIT).value

func late*(w: Word): int {.inline.} = w.kind

func lost*(w: Word): int = 3

func refused*(w: Word) {.error:
  "Ask nothing of it."
.}

func step_1*(w: Word): int = w.kind

func `+`*(v, w: Word): Word = Word(kind: v.kind + w.kind)

#[
func noted*(w: Word): int = 4
]#

when defined(js):
  func apart*(w: Word): int = 5
else:
  func apart*(w: Word): int = 6

func first*(w: Word): int = w.kind

func next*(w: Word): int = w.kind + 1

func inner*(w: Word): int = w.kind

func outer*(w: Word): int = w.inner
"""
    ## Hold module whose `kind` is field too, and whose `replace` is routine of `strutils` too.
  MODULE_TAGGER = """
import std/strutils
import parser

proc show*(w: Word): string =
  for i in w.letters: result.add $i
  result = result.replace("1", "2") & $w.kind & $w.twice

func step*(w: Word): int = w.step_1 + w.twice

func table(w: Word): int = first(w)

const ACTS = [table, next]

proc act*(w: Word): int =
  for each in ACTS: result += each(w)

when true:
  proc wait*(w: Word): int =
    w.slow +
      w.late

  proc calm*(w: Word): int = w.outer

proc join*(v, w: Word): int = (v + w).apart + w.inner
"""
    ## Hold module of importer: one routine that probe reaches, and one that none does.
  MODULE_PAGE = "import std/jsffi\nimport parser\nlet w = Word(kind: 2)\necho w.kind(3)\n"
    ## Hold page of importer, which compiler reads for JavaScript alone.
  MODULE_PROBES = """
import parser
import tallier/probes
import ../src/tagger

var WORD = Word(kind: 2)

proc showOnce() {.apart.} = discard WORD.show

proc stepOnce() {.apart.} = discard WORD.step

proc actOnce() {.apart.} = discard WORD.act

proc calmOnce() {.apart.} = discard WORD.calm

showOnce()
stepOnce()
actOnce()
calmOnce()
"""
    ## Hold probes that reach each routine of importer but `wait` and `join`.


proc repoImporter(probes: string): string =
  ## Write importer with its clone and its probes into repository of its own.
  result = repoTemp()
  result.writeInto(CLONE & "/src/parser.nim", MODULE_PARSER)
  result.writeInto(
    TAGGER & "/nim.cfg",
    "--path:\"dependencies/parser/contributor/common/parser/src\"\n--path:\"" & FOLDER_TALLIER &
    "\"\n",
  )
  result.writeInto(TAGGER & "/src/tagger.nim", MODULE_TAGGER)
  result.writeInto(TAGGER & "/app/page.nim", MODULE_PAGE)
  result.writeInto(PROBES, probes)
  # Project has to stand in tree too, since clone is read by names of its projects.
  result.writeInto("contributor/common/parser/src/parser.nim", MODULE_PARSER)


proc named(probes: string): seq[string] =
  ## Read findings of importer with those probes.
  let root = repoImporter(probes)
  defer: removeDir(root)
  checkUnprobed(root, TAGGER).mapIt(it.render)



suite "Unprobed routines":
  test "imported routine that no probe reaches is named at its first use, and no other one is":
    # Case: by name alone, 5 routines of `rickuhi` read as unreached, and none was (2027-01-01).
    #   `kind` is field, `replace` is routine of library, and two others leave no function in C.
    # Case: body of one line gave no line of its own in C, and C spells `step_1` as `step1`.
    #   Table of routines names them in constant, and `inner` is reached inside parser alone.
    let root = repoImporter(MODULE_PROBES)
    defer: removeDir(root)
    let all = checkUnprobed(root, TAGGER)
    check all.mapIt(it.rule) == ["koch.cost-unprobed"]
    let found = all.mapIt(it.render)
    check "`+ (src/tagger.nim:24), apart (src/tagger.nim:24), kind (app/page.nim:4), " &
      "late (src/tagger.nim:20), slow (src/tagger.nim:19)`." in
        found[0]
    check PROBES in found[0] and "contributor/common/parser" in found[0]


  test "line with reason explains routines that it names, and line without one does not":
    let explained = named(
      "## Unprobed: +, apart, late, slow: one start reads them once.\n" & MODULE_PROBES)
    check explained.len == 1
    check "`kind (app/page.nim:4)`." in explained[0]
    check named("## Unprobed: +, apart, late, slow:\n" & MODULE_PROBES) == named(MODULE_PROBES)


  test "routine that probe reaches through other routine, or calls itself, is no finding":
    let found = named(MODULE_PROBES &
      "\nproc waitOnce() {.apart.} = discard WORD.wait + WORD.kind(3)\n\nwaitOnce()\n" &
      "\nproc joinOnce() {.apart.} = discard WORD.join(WORD)\n\njoinOnce()\n")
    check found == newSeq[string]()


  test "mark takes lines of its own, closes inside its branch, and each line keeps its number":
    let
      marked = MODULE_PARSER.toDeprecated
      lines = marked.source.splitLines
      was = MODULE_PARSER.splitLines
      marks = lines.filterIt(it.strip in ["{.push deprecated.}", "{.pop.}"])
    check lines.filterIt(it notin marks) == was
    for k, line in lines:
      if line notin marks: check was[marked.numbers[k]-1] == line
    # Marks take turns, and each one closes at indent that it opened at.
    for k, mark in marks: check ("push" in mark) == (k mod 2 == 0)
    for k in 0 ..< marks.len div 2: check marks[2*k].find('{') == marks[2*k+1].find('{')
    check marked.names.mapIt(it.name).count("apart") == 2
    check "noted" notin marked.names.mapIt(it.name)  # block comment holds no code


  test "project that pins no other one is asked nothing":
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto(PROBES, "discard\n")
    check checkUnprobed(root, TAGGER).len == 0
