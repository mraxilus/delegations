## Test model against workbook it was read from, and workbook against its own notes.
##
## Workbook is independent reference: it was written by hand, before model existed.
##   Every filled cell of its transitions is held to move that model derives for same pair.
##   Every row of its states is read into arms and named again, so no row is misread in silence.
##   What audit finds is pinned by count, so change of either side shows.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]

import ../../src/dance_ontology


const NOTED = 263
  ## Count states that second note allows: free, 25 for each single hold, and 81 for each pair.


func count(kind: KindFinding): int = audit().countIt(it.kind == kind)
  ## Count findings of one kind.


func nameHold(row: Row): string =
  ## Name hold of row as sheet does; empty where sheet has none.
  for name in HOLDS_WORKBOOK:
    if framesWorkbook(name)[0].hold == row.hold: return name



suite "the frame holds":
  test "each of the seven holds reads as a frame that the model has, and back":
    var seen: seq[Frame]
    for name in HOLDS_WORKBOOK:
      let frames = framesWorkbook(name)
      check frames.len > 0  # vocabulary: "frame hold" of its name
      for target in frames:
        check target.isValid
        check target in FRAMES
        check target notin seen
        check nameWorkbook(target) == some(name)
        seen.add target
    check seen.len == FRAMES.len  # vocabulary: its seven holds leave no frame out
    check framesWorkbook("shine").len == 0  # vocabulary: no hold named "shine"


  test "one hold is two frames, since the sheet leaves open which arm is over":
    # Its note leans to one state there, and its rotations list two.
    for name in HOLDS_WORKBOOK:
      let is_pair = name == "Left-to-left and Right-to-right"  # vocabulary: "X over Y, X around Y"
      check framesWorkbook(name).len == (if is_pair: 2 else: 1)
    let frames = framesWorkbook("Left-to-left and Right-to-right")
    check compound(frames[0], frames[1]) == some(Compound.Cut)  # vocabulary: "cut*"
    check count(KindFinding.HoldMerged) == 1


  test "the variants name holds of the sheet":
    for variant in VARIANTS: check variant.hold in HOLDS_WORKBOOK  # vocabulary: "variants"


  test "the transition helpers are read, including the synonym":
    check readHelper("collect") == some(Helper.Collect)  # vocabulary: "collect"
    check readHelper("drop") == readHelper("flick")  # vocabulary: "flick*", drop with momentum
    check readHelper("trace").isNone  # vocabulary: "trace*" goes across body
    check readHelper("place").isNone  # vocabulary: "place*" is collect then drop
    check readCompound(" cut ") == some(Compound.Cut)  # vocabulary: "cut*"
    check readCompound("place") == some(Compound.Place)  # vocabulary: "place*"
    check readCompound("collect").isNone  # vocabulary: "collect" has no star



suite "the transitions":
  test "each of the 16 filled cells names a known pair of holds, once":
    check CELLS.len == 16  # transitions: 16 filled cells, read row by row
    for index, cell in CELLS:
      check cell.source in HOLDS_WORKBOOK  # transitions: row of cell
      check cell.destination in HOLDS_WORKBOOK  # transitions: column of cell
      check cell.source != cell.destination  # transitions: "-" on its diagonal
      check textCell(cell.source, cell.destination) == some(cell.text)
      for later in index + 1 ..< CELLS.len:
        check (CELLS[later].source, CELLS[later].destination) != (cell.source, cell.destination)


  test "every filled cell is exactly the move the model derives":
    for cell in CELLS:
      for source in framesWorkbook(cell.source):
        for destination in framesWorkbook(cell.destination):
          check classify(source, destination) == readHelper(cell.text)  # transitions: its word
    check count(KindFinding.EdgeUnsupported) == 0
    check count(KindFinding.HelperDiffers) == 0


  test "the filled cells are every move that the model has":
    var pairs: seq[(string, string)]
    for source in FRAMES:
      for move in moves(source):
        pairs.add (nameWorkbook(source).get, nameWorkbook(move.to).get)
    check pairs.deduplicate.len == CELLS.len
    for (source, destination) in pairs: check textCell(source, destination).isSome
    check count(KindFinding.EdgeAbsent) == 0
    check count(KindFinding.ReverseAbsent) == 0


  test "the four hand-offs that the vocabulary stars have no cell":
    let finds = audit().filterIt(it.kind == KindFinding.CompoundAbsent)
    check finds.len == 4  # transitions: blank between each two holds of one follow's hand
    for finding in finds: check "place" in finding.detail  # vocabulary: "place*"



suite "the states":
  test "every row is read into arms, and named again as the sheet names it":
    check ROWS.len == 265  # states: its rows, read off all four pages
    check ROWS.mapIt(it.name).deduplicate.len == 263
    check ROWS.countIt(it.is_ticked) == 23  # states: "validated"
    for row in ROWS:
      check readRow(row.name).get.name == row.name
      check some(row.hold) in HOLDS_WORKBOOK.mapIt(some(framesWorkbook(it)[0].hold))
    for name in ["L-Lock–to–l", "L-Lock-Above–to–l", "L–to–x", "l–to–L", "Left to left", ""]:
      check readRow(name).isNone


  test "the rows stand by hold and then by name, as the sheet has them":
    for i in 1..ROWS.high:
      let (prev, curr) = (ROWS[i-1], ROWS[i])
      checkpoint curr.name
      check (prev.nameHold, prev.name) <= (curr.nameHold, curr.name)  # states: "hold", "state"


  test "the ticked rows are each plain hold, and each hold of two like hands with one modifier":
    var seen: seq[string]
    for row in ROWS:
      var count_wounds = 0
      for who in Dancer: count_wounds += row.wounds[who].countIt(it.isSome)
      let
        is_like = row.nameHold in ["Left to left", "Right to right"]
        is_easy = count_wounds == 0 or (count_wounds == 1 and is_like)
      checkpoint row.name
      check row.is_ticked == (is_easy and row.name notin seen)  # states: "validated"
      seen.add row.name


  test "a modifier stands on a hand that holds, and shows its height":
    let row = readRow("L–to–l-wrap-high and R-Lock-Low–to–r").get
    check row.wounds[Dancer.Follow][Side.Left] == some((Modifier.Wrap, Level.High))
    check row.wounds[Dancer.Lead][Side.Right] == some((Modifier.Lock, Level.Low))
    check row.wounds[Dancer.Lead][Side.Left].isNone
    for row in ROWS:
      for side in Side:
        if row.wounds[Dancer.Lead][side].isSome: check row.hold[side].isSome
        let site = if side == Side.Left: Site.LeftHand else: Site.RightHand
        if row.wounds[Dancer.Follow][side].isSome: check some(site) in row.hold


  test "every row with one connection is there, and nothing else with one":
    let
      single = ROWS.filterIt(it.hold.countIt(it.isSome) == 1).mapIt(it.name)
      noted = rowsNoted().filterIt(it.hold.countIt(it.isSome) == 1).mapIt(it.name)
    check single.len == 100  # states: 25 rows for each of four holds
    check single.deduplicate.len == 100
    for name in noted: check name in single


  test "with two connections, the rows allow one modifier for each and not for each dancer":
    check rowsNoted().len == NOTED  # note 2: one modifier at most for each dancer
    check count(KindFinding.RowDoubled) == 64  # states: as "L-Lock-Low–to–l and R-Lock-Low–to–r"
    check count(KindFinding.RowAbsent) == 64  # note 2: as "L-Lock-Low–to–l-lock-low and R–to–r"
    for finding in audit():
      if finding.kind == KindFinding.RowAbsent:
        check not readRow(finding.subject).get.isDoubled


  test "two rows stand twice, and 32 would hold one hand low and high at once":
    let twice = audit().filterIt(it.kind == KindFinding.RowRepeated).mapIt(it.subject)
    check twice == @["L–to–l and R–to–r", "L–to–r and R–to–l"]
    check count(KindFinding.RowSplit) == 32  # states: as "L-Lock-High–to–l-lock-low"
    for row in ROWS:
      if row.is_ticked: check not (row.isSplit or row.isDoubled)  # states: "validated"
