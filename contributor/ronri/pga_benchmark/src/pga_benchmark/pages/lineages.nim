## Derive lineage of each box of library map, and write it on page for selection to read.
##   Lineage of box holds each box it needs and each that needs it, by main lines alone (`links`).
##     So lineage shows what library builds box from, and where box flows; tests stay out.
##   Hop counts lines on shortest walk: negative up, to what box needs; positive down, to what
##     needs box. Each side walks apart; derivation holds no cycle, so no box stands on both.
##   Lineage resolves at build, once for each box, since map is static (Article II.2).
##     Rectangle of each box carries it as `data-hops`, by hop, then top, then left.
##     Blocks stack, so that order runs by block too. Script reads lineage and walks nothing.
##     Cost: every pair of box and member rides in page; walk at load would send ends of lines
##       alone, at cost of second walk in script that suites could not run.
##   Each main line carries box it leaves and box it reaches, and cell it leaves, so script lights
##     line by hops of its ends alone (`hops.isLit`). Each cell takes id for that.
##   Box carries its name and block too, which walker shows; map text needs no reading in script.

{.experimental: "strictFuncs".}

import std/[algorithm, options, strutils, tables]

import ../markdown
import ./[completion, hops]


const PREFIX_CELL* = "map-cell-"  ## Open id build gives each cell, by order of cells in file.


func lineage*(links: openArray[Link], id: string): seq[Member] =
  ## Walk main lines up from box, then down, and give each box reached with its hop.
  ##   Box itself stands out of lineage; members come in order walk reaches them.
  var hops = {id: 0}.toOrderedTable
  for sign in [-1, 1]:
    var
      frontier = @[id]
      step = 0
    while frontier.len > 0:
      step += 1
      var next: seq[string]
      for link in links:
        let (near, far) =
          if sign < 0: (link.box_into, link.box_from) else: (link.box_from, link.box_into)
        if near notin frontier or far in hops: continue
        hops[far] = sign * step
        next.add far
      frontier = next
  for member, hop in hops.pairs:
    if member != id: result.add (id: member, hop: hop)


func svgLineages*(svg: string): string =
  ## Copy map with lineage of each box on its rectangle, and ends of each main line on its path.
  ##   Box takes `data-hops`, `data-name` and `data-block`.
  ##   Main line takes `data-from` and `data-into`, and `data-cell` where it leaves cell.
  ##   Each cell takes id under `PREFIX_CELL`.
  let
    boxes = frames(svg)
    links = links(svg)
  var
    by_id: Table[string, Frame]
    inserts: seq[(int, string)]
  for box in boxes: by_id[box.id] = box

  # Gather attributes of each tag, keyed by where tag opens.
  for box in boxes:
    let members = lineage(links, box.id).sortedByIt(
      (it.hop, by_id.getOrDefault(it.id).top, by_id.getOrDefault(it.id).left))
    inserts.add (box.place, " data-hops=\"" & members.toAttribute & "\" data-name=\"" &
        escapeHtml(box.name) & "\" data-block=\"" & escapeHtml(box.section) & "\"")
  for index, cell in frames(svg, kind = KindFrame.Cell):
    inserts.add (cell.place, " id=\"" & PREFIX_CELL & $index & "\"")
  for link in links:
    var attributes = " data-from=\"" & link.box_from & "\" data-into=\"" & link.box_into & "\""
    if link.cell.isSome: attributes.add " data-cell=\"" & PREFIX_CELL & $link.cell.get & "\""
    inserts.add (link.place, attributes)

  # Write attributes before end of each tag, in order of file.
  inserts.sort
  var at = 0
  for (place, attributes) in inserts:
    var ending = svg.find('>', place)
    if svg[ending-1] == '/': ending -= 1
    result.add svg[at..<ending] & attributes
    at = ending
  result.add svg[at..^1]
