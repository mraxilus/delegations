## Show lineage of box tapped on library map, tag each member by hop, and walk lineage hop by hop.
##   Compiled to JavaScript and embedded in Progress page, as `find.nim` is in docket page.
##     Only DOM wiring lives here; rules are `hops.nim`, which suites run natively.
##   Page carries lineage of each box and ends of each main line from build (`lineages.nim`).
##     So script reads attributes, and reads geometry only to place tags and to scroll.
##   Walker grows in place (#1514D8 c): bar at foot of view, `↑` and `↓` at its ends walk one hop.
##     Label opens every name of hop, by block, and tap on name goes to its box.
##   Arrow goes to box of next hop nearest box it leaves, on side walk runs (`hops.nearest`).
##   Each tap keeps its box in room between top of view and bar (#1514D10).
##     Window and scroll box of map scroll by what box needs on each axis, once bar takes height.
##     `scrollIntoView` centred box in whole view, so bar that grew covered it.
##   Text lights with frame whose rectangle holds its anchor, as title, or numbers of metric.
##   Cost: JavaScript backend brings its runtime into page, as for `find.nim`.

{.experimental: "strictFuncs".}

import std/[algorithm, dom, math, options, sequtils, strutils, tables]

import ./[hops, words]


type
  Frame = object  ## Define rectangle of box or cell, as script reads it from page.
    element: Element
    id: string  ## Name id of box rectangle stands for; cell names box it stands for.
    left, top, right, bottom: float  ## Bound rectangle, in units of map.
    is_cell: bool
    lit: seq[Element]
      ## List what lights with frame: texts its rectangle holds, and dashed group that holds cell.
  Line = object  ## Define main line of map, as script reads it from page.
    element: Element
    id_from, id_into: string  ## Name boxes that line leaves and enters.
    cell: Option[int]  ## Name index of frame of cell that line leaves; none for line from box.
    lit: seq[Element]  ## List formulas of each main route that draws line or shares it.
  Walk = object  ## Define what walker shows: selected box, its lineage, and where walker stands.
    selected: string  ## Name id of selected box; empty where none.
    members: seq[Member]  ## List lineage with selected box at hop 0, by hop, then place.
    hop: int  ## Count hop walker stands on.
    target: string  ## Name id of box walker took reader to.
    is_open: bool  ## Tell whether walker shows every name of hop, by block.


const
  NAMESPACE_SVG = "http://www.w3.org/2000/svg"  ## Name namespace of each element tag draws.
  SIDES: array[-1..1, string] = ["up", "selected", "down"]
    ## Name side of lineage by sign of hop, as classes of page name it.
  CLASSES_SIDE: array[-1..1, cstring] = [
    cstring("lineage-" & SIDES[-1]), cstring("lineage-" & SIDES[0]), cstring("lineage-" & SIDES[1]),
  ]
    ## Name class of each side, as text that browser reads.
    ##   Text of Nim would be spelled again for each element that takes class.
  CLASSES_LIT = [
    cstring("lineage-lit"), "lineage-hop", "lineage-target", CLASSES_SIDE[-1], CLASSES_SIDE[0],
    CLASSES_SIDE[1],
  ]
    ## List classes selection gives, so clearing takes each back.
  ROOM_MARGIN = 8.0
    ## Keep box this far, in CSS pixels, from each edge of room.
    ##   Leaves ring of selected box whole, and shows ground past it (intended).
  TAG_HEIGHT = 18.0
    ## Set height of tag, in units of map; width follows its text.
    ##   Text of 12 units takes half of itself again as room.
  TAG_INSET = 6.0  ## Set room on each side of text in tag, in units of map: half of its size.
  TAG_BELOW = 13.0
    ## Set how far under cell middle of its tag stands, in units of map.
    ##   Leaves 4 units between cell and tag, past ring of cell (intended).
  TAG_BASELINE = 4.5
    ## Set how far under middle of tag its text stands, in units of map.
    ##   About half height of digit at 12 units, so digit stands in middle (intended).
  WORDS_SELECTED = words(Message.WalkSelected)  ## Bind words, so script carries no table.
  WORDS_UP = words(Message.WalkUp)  ## Bind name of arrow up.
  WORDS_DOWN = words(Message.WalkDown)  ## Bind name of arrow down.


proc closest(element: Element; selectors: cstring): Element {.importjs: "#.closest(#)".}
  ## Find nearest ancestor, element itself first, that matches selectors; nil where none.
proc nextElement(element: Element): Element {.importjs: "#.nextElementSibling".}
  ## Find element after this one under one parent; nil where none.
proc textLength(element: Element): float {.importjs: "#.getComputedTextLength()".}
  ## Measure length of text as drawn, in units of map.
proc scrollBy(element: Element; left, top: float; is_smooth: bool) {.
  importjs: "#.scrollBy({left: #, top: #, behavior: # ? 'smooth' : 'instant'})".}
  ## Scroll element by offset, smoothly where reader allows motion.
proc scrollWindowBy(left, top: float; is_smooth: bool) {.
  importjs: "window.scrollBy({left: #, top: #, behavior: # ? 'smooth' : 'instant'})".}
  ## Scroll page by offset, smoothly where reader allows motion.
proc isMotionReduced(): bool {.importjs: "matchMedia('(prefers-reduced-motion: reduce)').matches".}
  ## Tell whether reader asks for less motion.


proc attribute(element: Element; name: string): string =
  ## Read attribute of element; empty where absent, since DOM gives null there.
  if element.hasAttribute(cstring(name)): $element.getAttribute(cstring(name)) else: ""


proc number(element: Element; name: string): float =
  ## Read attribute of element as number of map; zero where absent.
  let text = element.attribute(name)
  if text.len == 0: 0.0 else: parseFloat(text)


func escaped(text: string): string =
  ## Escape text for HTML of walker.
  text.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))


func side(hop: int): string = SIDES[sgn(hop)]
  ## Name side of lineage that hop stands on, as class does.


proc main() =
  ## Wire map and walker, then answer each tap.
  let
    svg = document.querySelector("svg.map")
    walker = document.createElement("div")
  if svg == nil: return
  walker.id = "walker"
  walker.setAttribute("hidden", "")
  walker.setAttribute("lang", cstring($LANGUAGE_SHOWN))  # Stands outside element of body.
  document.body.appendChild(walker)

  var  # Hold map as first tap reads it, and what walker shows.
    frames: seq[Frame]
    boxes: Table[string, int]  # Index frame of box by its id.
    cells: Table[string, int]  # Index frame of cell by its id.
    lines: seq[Line]
    walk: Walk

  proc readMap() =
    ## Read each frame and line of map, with what lights beside it, so tap searches nothing.
    ##   First tap calls it, so page opens without its cost (PROVENANCE.md, `Selection on the map`).
    let texts = svg.querySelectorAll("text[x]")
    var places: seq[Place]  # Place of each text, read by index, since item of loop is copied.
    for at in 0..<texts.len: places.add (x: texts[at].number("x"), y: texts[at].number("y"))
    for element in svg.querySelectorAll("rect[data-hops], rect[data-box]"):
      let
        is_cell = element.hasAttribute("data-box")
        (left, top) = (element.number("x"), element.number("y"))
        (right, bottom) = (left + element.number("width"), top + element.number("height"))
      var lit: seq[Element]
      for at in 0..<texts.len:
        if places[at].x >= left and places[at].x <= right and places[at].y >= top and
            places[at].y <= bottom:
          lit.add texts[at]
      if is_cell: cells[$element.id] = frames.len else: boxes[$element.id] = frames.len
      frames.add Frame(
        element: element,
        id: if is_cell: element.attribute("data-box") else: $element.id,
        left: left,
        top: top,
        right: right,
        bottom: bottom,
        is_cell: is_cell,
        lit: lit,
      )
    for group in svg.querySelectorAll("rect.group"):
      let
        (left, top) = (group.number("x"), group.number("y"))
        (right, bottom) = (left + group.number("width"), top + group.number("height"))
      var name = group.nextElement
      while name != nil and not name.classList.contains("groupname"): name = name.nextElement
      for frame in frames.mitems:
        if frame.is_cell and frame.left >= left and frame.top >= top and frame.right <= right and
            frame.bottom <= bottom:
          frame.lit.add group
          if name != nil: frame.lit.add name
    var routes_by_line: Table[string, seq[Element]]  # Find routes that share line, by its id.
    for route in svg.querySelectorAll("g.route[data-shares]"):
      for id in route.attribute("data-shares").splitWhitespace:
        routes_by_line.mgetOrPut(id, @[]).add route
    for element in svg.querySelectorAll("path[data-from]"):
      var lit: seq[Element]
      for route in @[element.closest("g.route")] & routes_by_line.getOrDefault($element.id):
        if route == nil or route.classList.contains("tested") or route.classList.contains("faded"):
          continue
        for text in route.querySelectorAll("text"): lit.add text
      let cell = element.attribute("data-cell")
      lines.add Line(
        element: element,
        id_from: element.attribute("data-from"),
        id_into: element.attribute("data-into"),
        cell: if cell in cells: some(cells[cell]) else: none(int),
        lit: lit,
      )

  proc lightFrame(index, hop: int) =
    ## Mark frame lit on side of its hop, with what lights beside it.
    frames[index].element.classList.add("lineage-lit")
    frames[index].element.classList.add(CLASSES_SIDE[sgn(hop)])
    for element in frames[index].lit: element.classList.add("lineage-lit")

  proc drawTags(tagged: openArray[tuple[index, hop: int]]) =
    ## Draw tag of hop at top right corner of each box, or under each cell, in border of its side.
    ##   Each tag is drawn, then each measured, then each placed. Measure lays page out, so
    ##     measure between two drawings would lay it out once for each tag.
    var tags: seq[(Element, Element)]
    for (_, hop) in tagged:
      let
        group = document.createElementNS(NAMESPACE_SVG, "g")
        rectangle = document.createElementNS(NAMESPACE_SVG, "rect")
        text = document.createElementNS(NAMESPACE_SVG, "text")
      group.setAttribute("class", cstring("lineage-tag lineage-lit lineage-" & side(hop)))
      rectangle.setAttribute("class", "lineage-lit")
      text.setAttribute("class", "lineage-lit")
      text.textContent = cstring(arrow(hop))
      group.appendChild(rectangle)
      group.appendChild(text)
      svg.appendChild(group)
      tags.add (rectangle, text)
    let widths = tags.mapIt(it[1].textLength + 2 * TAG_INSET)
    for at, (rectangle, text) in tags:
      template frame: untyped = frames[tagged[at].index]
        ## Alias frame that tag stands at, since `let` would copy it.
      let
        width = widths[at]
        x =
          if frame.is_cell: (frame.left + frame.right) / 2
          else: frame.right - width / 2 - TAG_INSET
        y = if frame.is_cell: frame.bottom + TAG_BELOW else: frame.top
      rectangle.setAttribute("x", cstring($(x - width / 2)))
      rectangle.setAttribute("y", cstring($(y - TAG_HEIGHT / 2)))
      rectangle.setAttribute("width", cstring($width))
      rectangle.setAttribute("height", cstring($TAG_HEIGHT))
      rectangle.setAttribute("rx", cstring($(TAG_HEIGHT / 2)))
      text.setAttribute("x", cstring($x))
      text.setAttribute("y", cstring($(y + TAG_BASELINE)))
      text.setAttribute("text-anchor", "middle")

  proc clear() =
    ## Take back each light and tag of last selection.
    svg.classList.remove("lineage-shown")
    for element in svg.querySelectorAll(".lineage-lit, .lineage-hop, .lineage-target"):
      for name in CLASSES_LIT: element.classList.remove(name)
    for element in svg.querySelectorAll("g.lineage-tag"): element.parentNode.removeChild(element)

  proc lightLineage() =
    ## Mark each box of lineage lit, each line that runs along it, and what line leaves and carries.
    svg.classList.add("lineage-shown")
    for element in svg.querySelectorAll("rect.block, text.blockname"):
      element.classList.add("lineage-lit")
    var
      hops: Table[string, int]  # Find hop of box by its id; box outside lineage has none.
      tagged: seq[tuple[index, hop: int]]  # List frame of each tag; selection takes none.
    for (id, hop) in walk.members:
      hops[id] = hop
      lightFrame(boxes[id], hop)
      if hop != 0: tagged.add (index: boxes[id], hop: hop)
    for line in lines:
      if line.id_from notin hops or line.id_into notin hops: continue
      let (hop_from, hop_into) = (hops[line.id_from], hops[line.id_into])
      if not isLit(hop_from, hop_into): continue
      line.element.classList.add("lineage-lit")
      line.element.classList.add(CLASSES_SIDE[if hop_into <= 0: -1 else: 1])
      for element in line.lit: element.classList.add("lineage-lit")
      if line.cell.isNone: continue
      lightFrame(line.cell.get, hop_from)
      if hop_from != 0: tagged.add (index: line.cell.get, hop: hop_from)
    drawTags(tagged)

  proc keep() =
    ## Scroll target into room between top of view and bar, on each axis it leaves.
    if walk.target.len == 0: return
    let
      element = frames[boxes[walk.target]].element
      box = element.getBoundingClientRect
      art = element.closest(".figure-art")
      bar = if walker.hasAttribute("hidden"): float(window.innerHeight)
        else: walker.getBoundingClientRect.top
      (art_left, art_right) = if art == nil: (0.0, float(window.innerWidth))
        else: (art.getBoundingClientRect.left, art.getBoundingClientRect.right)
      dx = shift(box.left, box.right, max(art_left, 0.0) + ROOM_MARGIN,
        min(art_right, float(window.innerWidth)) - ROOM_MARGIN)
      dy = shift(box.top, box.bottom, ROOM_MARGIN, bar - ROOM_MARGIN)
      is_smooth = not isMotionReduced()
    if art != nil and abs(dx) >= 1: art.scrollBy(dx, 0, is_smooth)
    if abs(dy) >= 1: scrollWindowBy(0, dy, is_smooth)

  proc ring() =
    ## Mark each box of hop walker stands on, and box it took reader to.
    for element in svg.querySelectorAll(".lineage-hop, .lineage-target"):
      element.classList.remove("lineage-hop")
      element.classList.remove("lineage-target")
    for member in walk.members:
      if member.hop == walk.hop: frames[boxes[member.id]].element.classList.add("lineage-hop")
    if walk.target.len > 0: frames[boxes[walk.target]].element.classList.add("lineage-target")

  proc render() =
    ## Draw walker for hop it stands on, ring its boxes, then keep target in view.
    if walk.selected.len == 0:
      walker.setAttribute("hidden", "")
      return
    walker.removeAttribute("hidden")
    let
      hops = walk.members.mapIt(it.hop).deduplicate.sorted
      at = hops.find(walk.hop)
      members = walk.members.filterIt(it.hop == walk.hop and it.id != walk.selected)
      name = proc (id: string): string = frames[boxes[id]].element.attribute("data-name")
      block_of = proc (id: string): string = frames[boxes[id]].element.attribute("data-block")
      chip = proc (id: string): string =
        "<button class=\"walker-name\" data-box=\"" & id & "\">" & toData(escaped(name(id))) &
            "</button>"
    var blocks: seq[string]
    for member in members:
      if block_of(member.id) notin blocks: blocks.add block_of(member.id)
    let text =
      if walk.hop == 0: toData(escaped(name(walk.selected))) & " · " & WORDS_SELECTED
      else: escaped(textHop(members.len, blocks))
    var names = ""
    if walk.is_open:
      names.add "<div class=\"walker-grid\">"
      var last = ""
      for member in members:
        if block_of(member.id) != last:
          last = block_of(member.id)
          names.add "<span class=\"walker-block\">" & escaped(last) & "</span>"
        names.add chip(member.id)
      names.add "</div>"
    else: names = "<div class=\"walker-names\">" & members.mapIt(chip(it.id)).join & "</div>"
    walker.innerHTML = cstring(
      "<div class=\"walker-bar\"><button class=\"walker-arrow\" data-act=\"up\" aria-label=\"" &
      WORDS_UP & "\"" & (if at == 0: " disabled" else: "") & ">↑</button>" &
      "<div class=\"walker-middle\"><div class=\"walker-label\" data-act=\"toggle\" " &
      "role=\"button\" tabindex=\"0\" aria-expanded=\"" & $walk.is_open & "\"><span " &
      "class=\"walker-hop " & side(walk.hop) & "\">" & arrow(walk.hop) & "</span> " & text &
      "<span class=\"walker-grip\">" & (if walk.is_open: "▾" else: "▴") & "</span></div>" &
      names & "</div><button class=\"walker-arrow\" data-act=\"down\" aria-label=\"" &
      WORDS_DOWN & "\"" & (if at == hops.high: " disabled" else: "") & ">↓</button></div>")
    ring()
    keep()

  proc select(id: string) =
    ## Select box, or clear selection where id is empty, and show walker at its box.
    clear()
    walk = Walk(selected: id, target: id)
    if id.len > 0:
      walk.members = @[(id: id, hop: 0)] &
          toMembers(frames[boxes[id]].element.attribute("data-hops"))
      lightLineage()
    render()

  proc walkTo(hop: int) =
    ## Walk to hop, onto its box nearest box walker leaves, on side walk runs.
    let
      sign = cmp(hop, walk.hop)
      ids = walk.members.filterIt(it.hop == hop).mapIt(it.id)
      centre = proc (id: string): Place =
        template frame: untyped = frames[boxes[id]]
          ## Alias frame of box, since `let` would copy it.
        (x: (frame.left + frame.right) / 2, y: (frame.top + frame.bottom) / 2)
      picked = nearest(ids.mapIt(centre(it)), centre(walk.target), sign)
    walk.hop = hop
    if picked.isSome: walk.target = ids[picked.get]
    render()

  # Answer tap on map: frame under it selects its box; tap elsewhere, or on selection, clears.
  svg.addEventListener("click", proc (event: Event) =
    if frames.len == 0: readMap()
    let element = Element(event.target)
    var id = ""
    let frame_element = element.closest("rect[data-hops], rect[data-box]")
    if frame_element != nil:
      id =
        if frame_element.hasAttribute("data-box"): frame_element.attribute("data-box")
        else: $frame_element.id
    else:
      let text = element.closest("text")
      if text != nil:
        let (x, y) = (text.number("x"), text.number("y"))
        for at in 0..<frames.len:  # Item of loop over frames would copy what lights with each.
          template frame: untyped = frames[at]
            ## Alias frame, since `let` would copy it.
          if x >= frame.left and x <= frame.right and y >= frame.top and y <= frame.bottom:
            id = frame.id
    select(if id == walk.selected: "" else: id)
  )

  # Answer tap on walker: arrow walks, label opens names, name goes to its box.
  walker.addEventListener("click", proc (event: Event) =
    let target = Element(event.target).closest("button, [data-act]")
    if target == nil or target.hasAttribute("disabled"): return
    event.preventDefault()
    let
      hops = walk.members.mapIt(it.hop).deduplicate.sorted
      act = target.attribute("data-act")
    if target.hasAttribute("data-box"):
      walk.target = target.attribute("data-box")
      ring()
      keep()  # No render, so names keep their scroll.
    elif act == "toggle":
      walk.is_open = not walk.is_open
      render()
    elif act == "up": walkTo(hops[hops.find(walk.hop) - 1])
    elif act == "down": walkTo(hops[hops.find(walk.hop) + 1])
  )
  document.addEventListener("keydown", proc (event: Event) =
    if KeyboardEvent(event).key == "Escape" and walk.selected.len > 0: select("")
  )


main()
