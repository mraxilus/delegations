## Read table of pages in `README.md`, one row for each published page.
##   Table is one source of title, state, text and picture of page. koch names page by its row, and
##     home draws card of page from it. So card, title of tab and record of GitHub say one thing.
##   Form of row is that of `GUIDE.md`, How to build home pages: `[Title][label] ![][label.svg]`,
##     then state, then text. Definition of each label stands on line of its own below table.
##   Copies rule of `curator/overseer/src/homes.nim`, for this form alone.
##     Cost: row in another form of that rule, as link inline, reads as no row here, and `checkRows`
##       then names its page.

{.experimental: "strictFuncs".}

import std/[strutils, tables]

import ../[guard, markdown]


type Row* = object  ## Define one published page, as its row gives it.
  title*, url*, state*, shows*: string
    ## Hold title, address, where page stands, and what it is or why it exists.
  picture*: string  ## Locate picture from folder of `README.md`; empty where row names none.


const PARTS_LINKED = 9
  ## Count parts that brackets cut first cell into: title, label of page and label of picture, with
  ##   what stands around them.



func definitions(readme: string): Table[string, string] =
  ## Read each definition of link, `[label]: target`, by its label.
  for line in readme.splitLines:
    let shut = line.find("]: ")
    if line.startsWith("[") and shut > 1: result[line[1..<shut]] = line[shut+3 .. ^1].strip


func rows*(readme: string): seq[Row] =
  ## Read each row that names page, in order; row of any other table names none.
  let targets = readme.definitions
  for node in readme.parseBlocks:
    if node.kind != KindBlock.Table: continue
    for line in node.lines:
      let
        cells = line.splitCells
        parts = cells[0].split({'[', ']'})
      if cells.len < 3 or parts.len != PARTS_LINKED: continue
      result.add Row(
        title: parts[1],
        url: targets.getOrDefault(parts[3]),
        state: cells[1],
        shows: cells[2],
        picture: targets.getOrDefault(parts[7]),
      )


func row*(rows: openArray[Row], url: string): Row =
  ## Find row of page by its address; empty row where page is unpublished, or no row names it.
  for row in rows:
    if url.len > 0 and row.url == url: return row


func checkRows*(
  rows: openArray[Row]; urls, states: Table[string, string]; path: string
): seq[Finding] =
  ## Hold table to published pages: row and picture of each, and state of each proposal.
  ##   `urls` gives address of each page by its name, and `states` where each proposal stands.
  ##   Card shows state, so row that lags record of its proposal would mislead there.
  for name, url in urls.pairs:
    let row = rows.row(url)
    if row.title.len == 0:
      result.add Finding(
        path: path,
        message: "Table of pages holds one row for each published page, as " &
            "`| [Title][label] ![][label.svg] | state | text |`; got none for `" & name & "`.",
      )
      continue
    if row.picture.len == 0:
      result.add Finding(
        path: path,
        message: "Row of page names its picture; got none for `" & name & "`.",
      )
    let state = states.getOrDefault(name, row.state)
    if row.state != state:
      result.add Finding(
        path: path,
        message: "Row of proposal gives state that its `claims.json` holds, `" & state &
            "`; got `" & row.state & "` for `" & name & "`.",
      )
