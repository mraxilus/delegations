## Do once what person waits on crier for, so `koch check-costs` can count it.
##   Each finding here is fixed text, so probe does same work in each run.

{.experimental: "strictFuncs".}

import std/[options, sequtils]
import ../../tallier/src/tallier/probes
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


var WRITTEN = 0  ## Hold bytes written, so compiler drops no probe; mutable since probes write it.


proc renderLines() {.apart.} =
  ## Render findings of run that fails, one on each line, as hook and runner read them.
  WRITTEN += FINDING.repeat(COUNT_FINDINGS).render(Form.Line).len


proc renderTerminal() {.apart.} =
  ## Render same findings for person at terminal, in color.
  WRITTEN += FINDING.repeat(COUNT_FINDINGS).render(Form.Terminal, is_colored = true).len


proc renderEnd() {.apart.} =
  ## Render table and sentence that close run.
  for row in FINDING.repeat(COUNT_FINDINGS).renderTally: WRITTEN += row.len


renderLines()
renderTerminal()
renderEnd()
if WRITTEN == 0: quit "Probes must write text."
