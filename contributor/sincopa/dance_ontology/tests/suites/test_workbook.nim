## Test model against workbook it was read from.
##
## Workbook is independent reference: it was written by hand, before model existed.
##   Every filled cell of `base` sheet that holds between two hand-to-hand frames is held to model.
##     It must agree with move model derives for same pair.
##   Cells that wait for place on body are pinned here, so size of what is deferred stays visible.

{.experimental: "strictFuncs".}

import std/[options, unittest]

import ../../src/dance_ontology



suite "the base sheet":
  test "seven of the sheet's nine states read as distinct valid frames":
    var seen: seq[Frame] = @[]
    for name in STATES_WORKBOOK:
      if name.isDeferred:
        check frameWorkbook(name).isNone  # base: "closed" and "half-closed" rest hand on body
        continue
      let target = frameWorkbook(name)
      check target.isSome  # base: row of its name
      check target.get.isValid  # base: row of its name
      check target.get notin seen  # base: nine rows, each its own state
      check nameWorkbook(target.get) == some(name)  # base: row of its name
      seen.add target.get
    check seen.len == 7  # base: nine states, two of them deferred
    check frameWorkbook("shine").isNone  # base: no row named "shine"


  test "the two deferred states are the ones that rest on the body":
    check STATES_DEFERRED == ["closed", "half-closed"]  # base: its first two rows
    check countCellsDeferred() == 9  # base: nine cells touch "closed" or "half-closed"
    check CELLS.len - countCellsDeferred() == 18  # base: hand-to-hand remainder


  test "each of the 27 filled cells names a known pair of states, once":
    check CELLS.len == 27  # base: 27 filled cells, read row by row
    for index, cell in CELLS:
      check cell.source in STATES_WORKBOOK  # base: row of cell
      check cell.destination in STATES_WORKBOOK  # base: column of cell
      check cell.source != cell.destination  # base: no cell on its diagonal
      check textCell(cell.source, cell.destination) == some(cell.text)  # base: cell's own words
      for later in index + 1 ..< CELLS.len:
        check not (CELLS[later].source == cell.source and
            CELLS[later].destination == cell.destination)  # base: one cell for each row and column


  test "every cell naming a slide reaches a deferred state":
    # Slide travels along body, so it needs place on body to reach.
    for cell in CELLS:
      if "slide" notin readCell(cell.text):
        continue
      check cell.source.isDeferred or cell.destination.isDeferred  # base: three "slide" cells


  test "the helper words of the ontology are read, including its synonyms":
    check readHelper("collect") == some(Helper.Collect)  # base: "collect", as its cells write it
    check readHelper("drop") == readHelper("flick")  # vocabulary: "flick", drop with momentum
    check readHelper("pass").isNone  # base: "pass" names compound, not helper
    check readHelper("slide").isNone  # base: "slide" cells, which reach deferred states
    check readHelper("dip").isNone  # base: no cell writes "dip"
    check readCompound(" cut ") == some(Compound.Cut)  # base: its two "cut" cells
    check readCompound("pass") == readCompound("place")  # base: writes both words
    check readCompound("collect").isNone  # base: "collect" names helper, not compound
    check readCell("place, drop, collect").len == 3  # base: its longest cell, into "half-closed"



suite "the audit of the base sheet":
  test "every checkable cell is exactly the move the model derives":
    var moves_named, compounds = 0
    for cell in CELLS:
      if cell.source.isDeferred or cell.destination.isDeferred:
        continue
      let
        source = frameWorkbook(cell.source).get
        destination = frameWorkbook(cell.destination).get
        named = readCompound(cell.text)
      if named.isSome:
        inc compounds
        check compound(source, destination) == named  # base: "pass" or "cut" cell
        check route(source, destination).len == 2  # base: cell of compound names two moves
        continue
      inc moves_named
      check classify(source, destination) == readHelper(cell.text)  # base: "collect" or "drop" cell
      check readHelper(cell.text).isSome  # base: cell names one helper
    check moves_named == 12  # base: six "collect" and six "drop" cells
    check compounds == 6  # base: four "pass" cells and two "cut" cells
    check moves_named + compounds == 18  # base: its 18 hand-to-hand cells


  test "the checkable cells are every move between the states they name":
    var derived = 0
    for source in STATES_WORKBOOK:
      for destination in STATES_WORKBOOK:
        if source.isDeferred or destination.isDeferred:
          continue
        let
          a = frameWorkbook(source).get
          b = frameWorkbook(destination).get
        if classify(a, b).isSome or compound(a, b).isSome:
          inc derived
    check derived == 18  # base: matches its 18 hand-to-hand cells, none over


  test "nothing in the hand-to-hand part of the sheet disagrees":
    for finding in audit():
      check finding.kind notin {
        KindFinding.EdgeAbsent,
        KindFinding.ReverseAbsent,
        KindFinding.EdgeCompound,
        KindFinding.HelperDiffers,
        KindFinding.EdgeUnsupported,
      }  # base: none of its 18 hand-to-hand cells disagrees


  test "what is left is two deferred states and one missing frame":
    var counted: array[KindFinding, int]
    for finding in audit():
      inc counted[finding.kind]
    check counted[KindFinding.StateDeferred] == 2  # base: "closed" and "half-closed"
    check counted[KindFinding.FrameAbsent] == 1  # base: no row for free frame
    check audit().len == 3  # base: two deferred states, and no row for free frame


  test "the missing frame is the one where nobody is holding on":
    for finding in audit():
      if finding.kind != KindFinding.FrameAbsent:
        continue
      check finding.subject == "free"  # base: sheet has no such row
