## Align columns of table in comment, where row holds ASCII alone, and fix it (I.4).
##   Table is run of whole-line comments that share one prefix: indent, marker and spaces.
##     Each row opens and closes on `|`, and one row at least separates.
##       Separator cell holds `-` alone, with one `:` at most at either end.
##       Run with no separator row is no table, as norm `|𝐦|` on line of its own.
##   Column takes width of its cell in first separator row, spaces included.
##   Row is read only where comment is whole line, since fixer writes whole line back.
##     Line that holds string or code before its comment is no row, so fix never reaches it.
##   Plain row holds printable ASCII alone, so no tab.
##     Font of fixed width draws each of its characters in one column.
##     So its cells align by count of characters, whatever font reader has.
##   Row with symbol passes check, however it stands.
##     Font of reader can draw symbol wider than Unicode says, and no checker sees font.
##   Fixer writes table only where each row is plain, so no table with symbol ever moves.
##     It pads or trims spaces at end of each cell, and keeps those at its start.
##     Column widens only where text does not fit, and space after text where cell holds one.
##   Fixer leaves these to hand, and check still reports each uneven plain row of them:
##     - table with symbol in any row;
##     - table whose row would pass `LINE_MAX`;
##     - table whose rows hold other counts of cells.
##
##   Rejected: width of each symbol from tables of Unicode.
##     Rule read them until 2026-10-04, and misaligned tables that hand had aligned in its font.
##   Cost: cell that holds `|`, in backticks too, splits.
##     Its table holds rows of other counts, so hand aligns it, and check reads its length alone.
##   Cost: table inside `#[ ]#` stays unread, since its rows open on no marker.
##   Cost: separator of other form opens no table, as `| --- |` with spaces or `|---+---|`.
##   Cost: row that lost bar at either end closes its table, so rows after it go unread.
##   Cost: two tables with no line between them read as one, so blank line of comment parts them.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
import ./[form, reports, views]


type  #  Define table of comment, and its rows.
  RowTable = object  ## Define one row: where it stands, and what stands between its bars.
    line: int  ## Locate row by zero-based line.
    cells: seq[string]  ## Hold text between bars, spaces included.
    is_plain: bool  ## Tell whether row holds printable ASCII alone.

  TableComment = object  ## Define run of rows that share one prefix, with one separator at least.
    prefix: string  ## Hold text before first bar: indent, marker and spaces.
    rows: seq[RowTable]  ## List rows from top to bottom.
    widths: seq[int]  ## Give width of each column, as first separator row gives it.


func isSeparator(cell: string): bool =
  ## Decide whether cell separates: `-` alone, with one `:` at most at either end.
  let text = cell.strip(chars = {':'})
  text.len > 0 and text.allCharsInSet({'-'}) and "::" notin cell


func isSeparator(cells: openArray[string]): bool = cells.len > 0 and cells.allIt(it.isSeparator)
  ## Decide whether row separates: each of its cells does.


func readRow(line: string): tuple[prefix: string, cells: seq[string]] =
  ## Read prefix and cells of line that is comment and row; both empty where it is neither.
  let
    text = line.strip(leading = false)
    marker = text.indentWidth
  if marker >= text.len or text[marker] != '#' or text[^1] != '|': return
  var open = marker
  while text[open] in {'#', ' '}: inc open
  if text[open] != '|' or open == text.high: return
  (text[0..<open], text[open+1..<text.high].split('|'))


func tables(source: string): seq[TableComment] =
  ## Read each table that comments of source hold, from top to bottom.
  if "|-" notin source and "|:" notin source: return  # No separator row stands in most files.
  let lines = source.split('\n')
  var table = TableComment()
  for k, line in source.codeAndComments.split('\n') & "":
    # Pass over line that view shows otherwise: view blanks string, and row there would delete it.
    let (prefix, cells) = (if k < lines.len and line == lines[k]: line else: "").readRow
    if prefix != table.prefix:
      if table.widths.len > 0: result.add table
      table = TableComment(prefix: prefix)
    if prefix.len == 0: continue
    if table.widths.len == 0 and cells.isSeparator: table.widths = cells.mapIt(it.len)
    table.rows.add RowTable(line: k, cells: cells, is_plain: line.allCharsInSet({' '..'~'}))


func widthRow(cells: openArray[string]): int =
  ## Count characters of row from its first bar to its last.
  cells.foldl(a + b.len + 1, 1)


func checkAlignment*(path, source: string): seq[Report] =
  ## Report each plain row whose cell does not fill its column, at first such cell.
  ##   Row of other count of cells is read by its whole length alone.
  for table in source.tables:
    for row in table.rows:
      if not row.is_plain: continue
      let place = table.prefix.len + 1

      # Compare whole row where its cells match no columns, and cell with its column elsewhere.
      if row.cells.len != table.widths.len:
        let (got, wanted) = (row.cells.widthRow, table.widths.foldl(a + b + 1, 1))
        if got == wanted: continue
        result.add initReport(
          path,
          row.line + 1,
          Rule.AlignmentTable,
          "Plain row of table is as long as its separator row; got `" & $got & "`.",
          expected = some($wanted),
          help = "give row as many characters as separator row, with one cell for each column",
          column = place,
          span = got,
        )
        continue
      var start = place
      for c, cell in row.cells:
        if cell.len != table.widths[c]:
          result.add initReport(
            path,
            row.line + 1,
            Rule.AlignmentTable,
            "Cell of plain row fills its column of table; got `" & $cell.len & "`.",
            expected = some($table.widths[c]),
            help =
            (if row.cells.isSeparator: "fill cell with `-`" else: "end cell in spaces") &
            " up to bar of its column, or widen column in each row",
            column = start + 1,
            span = cell.len,
          )
          break
        start += cell.len + 1


func colons(cell: string): tuple[head, tail: string] =
  ## Read `:` at either end of separator cell; empty where it holds none there.
  (":".repeat(int(cell[0] == ':')), ":".repeat(int(cell[^1] == ':')))


func shapedRow(cells: openArray[string], widths: openArray[int]): string =
  ## Render cells at widths of columns, from first bar to last.
  ##   Separator cell is filled with `-`, and keeps `:` at either end.
  ##   Other cell keeps its text and spaces at its start.
  result = "|"
  let is_separator = cells.isSeparator
  for c, cell in cells:
    if is_separator:
      let (head, tail) = cell.colons
      result.add head & '-'.repeat(widths[c] - head.len - tail.len) & tail
    else: result.add cell.strip(leading = false).alignLeft(widths[c])
    result.add '|'


func fixAlignment*(path, source: string): Fix =
  ## Render each table whose rows are all plain at widths of its columns.
  ##   Table stays as written where row holds other count of cells, or would pass `LINE_MAX`.
  let tables = source.tables
  if tables.len == 0: return Fix(source: source)  # Most files hold none, so none is split.
  var lines = source.split('\n')
  for table in tables:
    if table.rows.anyIt(not it.is_plain or it.cells.len != table.widths.len): continue

    # Widen column to text that does not fit, and to one space after it where cell holds one.
    #   Separator cell needs its `:` and one `-`.
    var widths = table.widths
    for row in table.rows:
      let is_separator = row.cells.isSeparator
      for c, cell in row.cells:
        let needed =
          if is_separator: cell.colons.head.len + cell.colons.tail.len + 1
          else: min(cell.strip(leading = false).len + 1, cell.len)
        if needed > widths[c]: widths[c] = needed

    # Write each row that stands otherwise, where no row passes `LINE_MAX`.
    let shaped = table.rows.mapIt(table.prefix & it.cells.shapedRow(widths))
    if shaped.anyIt(it.width > LINE_MAX): continue
    for k, row in table.rows:
      if shaped[k] == lines[row.line]: continue
      lines[row.line] = shaped[k]
      result.fixed.add initReport(path, row.line + 1, Rule.AlignmentTable)
  result.source = lines.join("\n")
