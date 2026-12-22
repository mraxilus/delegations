## Decide what selection on library map shows from hops alone; shared by page script and suites.
##   Hop counts main lines from selected box: negative up, to what box needs; positive down, to
##     what needs box; zero on box itself (`lineages.nim`).
##   Page carries lineage of each box as attribute of pairs, as `map-box-dot:-1 map-box-norm:2`.
##     `toAttribute` writes it at build and `toMembers` reads it in script, so both sides agree.
##   Imports no page module, so script carries rule alone, as `search.nim` does for docket.

{.experimental: "strictFuncs".}

import std/[math, options, strutils]


type
  Member* = tuple  ## Define one box of lineage: its id, and hops from selected box.
    id: string
    hop: int
  Place* = tuple  ## Define centre of box on map, in units of map.
    x, y: float


func toAttribute*(members: openArray[Member]): string =
  ## Write members of lineage as attribute of page, pairs apart by space, as `map-box-dot:-1`.
  for index, member in members:
    if index > 0: result.add ' '
    result.add member.id & ':' & $member.hop


func toMembers*(attribute: string): seq[Member] =
  ## Read members of lineage from attribute of page; empty attribute gives none.
  for word in attribute.splitWhitespace:
    let colon = word.rfind(':')
    result.add (id: word[0..<colon], hop: parseInt(word[colon+1..^1]))


func arrow*(hop: int): string =
  ## Spell hop as tag shows it: `↑2` up, `↓1` down, `this` on selected box.
  if hop < 0: "↑" & $(-hop)
  elif hop > 0: "↓" & $hop
  else: "this"


func isLit*(hop_from, hop_into: int): bool =
  ## Tell whether main line between two boxes of lineage lights, by side it runs on.
  ##   Up side: line into selection or box above it, from box above it.
  ##   Down side: line from selection or box below it, into box below it.
  ##   So line from box above into box below stays dark, since each path passes through selection.
  (hop_into <= 0 and hop_from < 0) or (hop_into > 0 and hop_from >= 0)


func label*(count: int; blocks: openArray[string]): string =
  ## Name hop as walker does: count of its boxes, then their block, or count of blocks.
  ##   List of names of blocks wrapped bar to six lines on phone, and grid names each block.
  $count & " in " & (if blocks.len == 1: blocks[0] else: $blocks.len & " blocks")


func nearest*(places: openArray[Place]; at: Place; sign: int): Option[int] =
  ## Pick box of hop that arrow walks to: nearest to box it leaves, on side walk runs.
  ##   Side is below for `↓`, `sign` 1, and above for `↑`, `sign` -1; row of box leaves counts.
  ##   Nearest of all where none stands on that side; none where hop holds no box.
  ##   Tie goes to first place, so to first block in order of map.
  ##   Architect chose nearest over first of hop, so arrow moves view least (#1514).
  var span_best = Inf
  for is_side_only in [true, false]:
    for index, place in places:
      if is_side_only and float(sign) * (place.y - at.y) < 0: continue
      let span = hypot(place.x - at.x, place.y - at.y)
      if span < span_best: (result, span_best) = (some(index), span)
    if result.isSome: return


func shift*(low, high, start, ending: float): float =
  ## Measure scroll that brings span into room, on one axis: none where span stands inside.
  ##   Else centre span in room, or bring its start to start of room where span outgrows room.
  if low >= start and high <= ending: 0.0
  elif high - low > ending - start: low - start
  else: (low + high) / 2 - (start + ending) / 2
