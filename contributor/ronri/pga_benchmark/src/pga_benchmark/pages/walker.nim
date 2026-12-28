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

import std/[algorithm, dom, options, sequtils, strutils, tables]

import ./[hops, words]


type
  Frame = object  ## Define rectangle of box or cell, as script reads it from page.
    element: Element
    id: string  ## Name id of box rectangle stands for; cell names box it stands for.
    left, top, right, bottom: float  ## Bound rectangle, in units of map.
    is_cell: bool
  Walk = object  ## Define what walker shows: selected box, its lineage, and where walker stands.
    selected: string  ## Name id of selected box; empty where none.
    members: seq[Member]  ## List lineage with selected box at hop 0, by hop, then place.
    hop: int  ## Count hop walker stands on.
    target: string  ## Name id of box walker took reader to.
    is_open: bool  ## Tell whether walker shows every name of hop, by block.


const
  NAMESPACE_SVG = "http://www.w3.org/2000/svg"  ## Name namespace of each element tag draws.
  CLASSES_LIT = ["lineage-lit", "lineage-up", "lineage-down", "lineage-selected", "lineage-hop",
    "lineage-target"]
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


func side(hop: int): string =
  ## Name side of hop as class does: up, down, or selected.
  if hop < 0: "up" elif hop > 0: "down" else: "selected"


proc main() =
  ## Wire map and walker: read frames once, then answer each tap.
  let
    svg = document.querySelector("svg.map")
    walker = document.createElement("div")
  if svg == nil: return
  walker.id = "walker"
  walker.setAttribute("hidden", "")
  walker.setAttribute("lang", cstring($LANGUAGE_SHOWN))  # Stands outside element of body.
  document.body.appendChild(walker)

  # Read each frame, text and dashed group of map once.
  var
    frames: seq[Frame]
    boxes: Table[string, Frame]
    texts: seq[(Element, float, float)]
    groups: seq[(Element, Element)]
  for element in svg.querySelectorAll("rect[data-hops], rect[data-box]"):
    let
      is_cell = element.hasAttribute("data-box")
      left = element.number("x")
      top = element.number("y")
      frame = Frame(
        element: element,
        id: if is_cell: element.attribute("data-box") else: $element.id,
        left: left,
        top: top,
        right: left + element.number("width"),
        bottom: top + element.number("height"),
        is_cell: is_cell,
      )
    frames.add frame
    if not is_cell: boxes[frame.id] = frame
  for element in svg.querySelectorAll("text"):
    if element.hasAttribute("x"): texts.add (element, element.number("x"), element.number("y"))
  for element in svg.querySelectorAll("rect.group"):
    var name = element.nextElement
    while name != nil and not name.classList.contains("groupname"): name = name.nextElement
    groups.add (element, name)
  var walk: Walk

  proc light(element: Element; side = "") =
    ## Mark element lit, on its side where it has one.
    if element == nil: return
    element.classList.add("lineage-lit")
    if side.len > 0: element.classList.add(cstring("lineage-" & side))

  proc lightFrame(frame: Frame; side: string) =
    ## Mark frame lit, with each text its rectangle holds, and dashed group that holds cell.
    frame.element.light(side)
    for (element, x, y) in texts:
      if x >= frame.left and x <= frame.right and y >= frame.top and y <= frame.bottom:
        element.light
    if not frame.is_cell: return
    for (group, name) in groups:
      let (left, top) = (group.number("x"), group.number("y"))
      if frame.left >= left and frame.top >= top and
          frame.right <= left + group.number("width") and
          frame.bottom <= top + group.number("height"):
        group.light
        name.light

  proc tag(frame: Frame; hop: int) =
    ## Draw tag of hop at top right corner of box, or under cell, in border of its side.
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
    let
      width = text.textLength + 2 * TAG_INSET
      x = if frame.is_cell: (frame.left + frame.right) / 2 else: frame.right - width / 2 - TAG_INSET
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
      for name in CLASSES_LIT: element.classList.remove(cstring(name))
    for element in svg.querySelectorAll("g.lineage-tag"): element.parentNode.removeChild(element)

  proc hop(id: string): Option[int] =
    ## Find hop of box in lineage; none where box stands outside it.
    for member in walk.members:
      if member.id == id: return some(member.hop)

  proc lightLineage() =
    ## Mark each box of lineage lit, each line that runs along it, and what line leaves and carries.
    svg.classList.add("lineage-shown")
    for element in svg.querySelectorAll("rect.block, text.blockname"): element.light
    for frame in frames:
      if frame.is_cell: continue
      let hop_box = hop(frame.id)
      if hop_box.isNone: continue
      frame.lightFrame(side(hop_box.get))
      if hop_box.get != 0: frame.tag(hop_box.get)
    for path in svg.querySelectorAll("path[data-from]"):
      let
        hop_from = hop(path.attribute("data-from"))
        hop_into = hop(path.attribute("data-into"))
      if hop_from.isNone or hop_into.isNone or not isLit(hop_from.get, hop_into.get): continue
      path.light(if hop_into.get <= 0: "up" else: "down")
      let cell = path.attribute("data-cell")
      if cell.len > 0:
        for frame in frames:
          if $frame.element.id == cell:
            frame.lightFrame(side(hop_from.get))
            if hop_from.get != 0: frame.tag(hop_from.get)  # Selection takes no tag, as its box.
      # Light formulas of each main route that draws line or shares it.
      var routes = @[path.closest("g.route")]
      if path.id.len > 0:
        routes.add svg.querySelectorAll(cstring("g.route[data-shares~=\"" & $path.id & "\"]"))
      for route in routes:
        if route == nil or route.classList.contains("tested") or route.classList.contains("faded"):
          continue
        for text in route.querySelectorAll("text"): text.light

  proc keep() =
    ## Scroll target into room between top of view and bar, on each axis it leaves.
    if walk.target.len == 0: return
    let
      element = boxes[walk.target].element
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
      if member.hop == walk.hop: boxes[member.id].element.classList.add("lineage-hop")
    if walk.target.len > 0: boxes[walk.target].element.classList.add("lineage-target")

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
      name = proc (id: string): string = boxes[id].element.attribute("data-name")
      block_of = proc (id: string): string = boxes[id].element.attribute("data-block")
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
      walk.members = @[(id: id, hop: 0)] & toMembers(boxes[id].element.attribute("data-hops"))
      lightLineage()
    render()

  proc walkTo(hop: int) =
    ## Walk to hop, onto its box nearest box walker leaves, on side walk runs.
    let
      sign = cmp(hop, walk.hop)
      ids = walk.members.filterIt(it.hop == hop).mapIt(it.id)
      centre = proc (id: string): Place =
        let frame = boxes[id]
        (x: (frame.left + frame.right) / 2, y: (frame.top + frame.bottom) / 2)
      picked = nearest(ids.mapIt(centre(it)), centre(walk.target), sign)
    walk.hop = hop
    if picked.isSome: walk.target = ids[picked.get]
    render()

  # Answer tap on map: frame under it selects its box; tap elsewhere, or on selection, clears.
  svg.addEventListener("click", proc (event: Event) =
    let element = Element(event.target)
    var id = ""
    let frame_element = element.closest("rect[data-hops], rect[data-box]")
    if frame_element != nil:
      for frame in frames:
        if frame.element == frame_element: id = frame.id
    else:
      let text = element.closest("text")
      if text != nil:
        let (x, y) = (text.number("x"), text.number("y"))
        for frame in frames:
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
