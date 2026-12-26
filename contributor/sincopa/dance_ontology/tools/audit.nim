## Print derived ontology and everything it has to say about workbook.
##
##   Reading tool for model: frame list, transition matrix and audit.
##     Each is printed for person rather than asserted for machine.
##   Everything is said in terms workbook uses.
##     So sheet and model can be compared by eye as well as by test.
##     Cost of speaking workbook's language: workbook cannot name everything model derives.
##       So frame it has no row for and move it has no cell for carry `*` mark instead of name.
##     Cost of comparing by eye: nothing here fails when two drift.
##       Agreement is enforced by `tests/suites/test_workbook.nim`, and this only makes it readable.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ../src/dance_ontology


proc printFrames() =
  ## List every frame, with its name and number of moves it carries.
  echo "frames (", FRAMES.len, "):"
  for target in FRAMES:
    let known = if nameWorkbook(target).isSome: "  " else: "* "
    echo "  ", known, target.key, "  ", target.describe.alignLeft(38),
      $moves(target).len, " moves"
  echo "  (* marks a frame the workbook has no row for)"


proc printMatrix() =
  ## Print every derived move, grouped by frame it starts from.
  echo "\nderived transitions, with the compound moves beneath the moves:"
  for source in FRAMES:
    echo "  from ", source.describe, "  [", source.key, "]"
    for move in moves(source):
      let
        cell = textCell(nameWorkbook(source).get(""), nameWorkbook(move.to).get(""))
        mark = if cell.isSome: "  " else: "* "
      echo "    ", mark, move.helper.name.alignLeft(9),
        move.to.describe.alignLeft(36), phrase(source, move)
    for target in FRAMES:
      let named = compound(source, target)
      if named.isNone:
        continue
      let
        cell = textCell(nameWorkbook(source).get(""), nameWorkbook(target).get(""))
        mark = if cell.isSome: "  " else: "* "
      echo "    ", mark, named.get.name.alignLeft(9),
        target.describe.alignLeft(36), phraseCompound(source, target)


proc printAudit() =
  ## Report what model says about workbook, grouped by kind, with first few of each.
  const shown_most = 4
  let findings = audit()
  echo "\naudit of the workbook (", findings.len, " findings, ", CELLS.len, " cells, ",
    ROWS.len, " rows of states):"
  for kind in KindFinding:
    let found = findings.filterIt(it.kind == kind)
    if found.len == 0: continue
    echo "\n  ", kind, " (", found.len, "):"
    for i, finding in found:
      if i == shown_most: break
      echo "    ", finding.subject
      echo "      ", finding.detail
    if found.len > shown_most: echo "    and ", found.len - shown_most, " more"


when isMainModule:
  printFrames()
  printMatrix()
  printAudit()
