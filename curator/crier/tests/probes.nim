## Do once what person waits on crier for, so `koch check-costs` can count it.
##   Each finding here is fixed text, so probe does same work in each run.
##   Each names file of its own, as findings of whole tree do, since tables group rows by file.

{.experimental: "strictFuncs".}

import std/[options, sequtils, sugar]
import ../../../contributor/common/tallier/src/tallier/probes
import ../src/crier


const  #  Fix findings that probes render.
  FINDING = Notice(
    path: "pga/algebra.nim", line: 186, column: 11, span: 10, rule: "name-cut",
    summary: "name puts `anti` after the word it qualifies", actual: some("antiscalar"),
    expected: some("scalar_anti"), help: "rename it by hand",
    source: some("      let antiscalar = ("),
  )
    ## Hold finding with each part that most findings give.
  COUNT_FINDINGS = 20  ## Count findings of one run of check that fails, as person meets it.


func notices(): seq[Notice] =
  ## Copy finding into files and lines of their own.
  for k in 1..COUNT_FINDINGS:
    result.add FINDING
    result[^1].path = "pga/algebra_" & $k & ".nim"
    result[^1].line = 9 * k


let
  NOTICES = notices()  ## Hold findings of run, so no probe counts their making.
  FIXES = NOTICES.mapIt(it.dup(group = GroupNotice.Auto))
    ## Hold same findings as run that fixes each of them gives them.
var WRITTEN = 0  ## Hold bytes written, so compiler drops no probe; mutable since probes write it.


proc renderLines() {.apart.} =
  ## Render findings of run that fails, one on each line, as hook and runner read them.
  WRITTEN += NOTICES.render(Form.Line).len


proc renderTerminal() {.apart.} =
  ## Render same findings for person at terminal, in color.
  WRITTEN += NOTICES.render(Form.Terminal, is_colored = true).len


proc renderEnd() {.apart.} =
  ## Render table and sentence that close run.
  for row in NOTICES.renderTally: WRITTEN += row.len


proc renderFixes() {.apart.} =
  ## Render row of each file that run of `fix` rewrote.
  for row in FIXES.renderRows(is_fixed = true): WRITTEN += row.len


proc main() =
  ## Run each probe once, and leave by failure where one writes nothing, since it does no work then.
  for probe in [renderLines, renderTerminal, renderEnd, renderFixes]:
    let before = WRITTEN
    probe()
    if WRITTEN == before: quit "Each probe must write text."


main()
