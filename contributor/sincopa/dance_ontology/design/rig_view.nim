## View sweeps and stills `design/rig` recorded: draw what engine collides.
##
##   Debug view, not illustration.
##     Every capsule engine was handed is drawn, at world ends engine reports.
##     Each is drawn at radius engine collides on.
##     Nothing is added for looks and nothing is left out.
##     Arm that is not holding is still drawn, because arm that is not holding is still in room.
##   Projection, painter's order and what each capsule is put down as are `drawn`'s.
##     `drawn` is pure and held to laws natively.
##     This file only puts ink on canvas in that order.
##   One list of entries: every still of Reference first, in page's order, then every sweep.
##     Stage shows one.
##     Every still is also drawn small beside its own card of Reference.
##     Clicking card puts it on stage.
##     Architect: lay Reference and simulation side by side, with next and previous.
##   Data is read in place through `jsffi`, never copied into Nim values.
##     Every copy on JS backend is deep (STYLE.md).
##     Data is read each time stage is drawn: each step of play (`TICK`).
##       Each drag, zoom, scrub and choice of entry draws stage too.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[dom, jsffi, math, options, strutils]

import ./drawn
from ../src/dance_ontology/measure import isNought


type Inks = object  ## Define every colour stage paints with, read once for each scheme.
  rule, ink: cstring
  arms: array[2, array[2, cstring]]  ## Hold arm's colour by side, then whose: lead, follow.
  body: array[0..LEVELS, cstring]  ## Hold body's colour at each step from shade to light.

const VERDICTS* = [
  "Holds. The simulation wound the couple here from rest, lifted their joined hands, and let the " &
  "pose settle.",
  "Holds. The simulation planned every arm through the turn, and the engine stood each " &
  "moment of the plan.",
  "No pose holds, at any distance the couple can stand.",
  "Nothing stops the turn inside the range this sweep tried.",
]
  ## List every whole sentence viewer shows as its verdict, in one table.
  ##   Still that holds says how simulation reached it, as recording marks it (`planned`):
  ##       wound from rest by walk (`walk.stood`), or planned arm by arm (`walk.plannedStill`).
  ##   Page is built in browser, so no page on disk carries these sentences.
  ##     So `test_marks` cannot read them.
  ##     Table is what `test_said` counts instead.
  ##     It holds them to same two rules as prose written into markup (Article VI.8).
  ##   Verdict of sweep that stops is not whole sentence.
  ##     It opens `Stops at <b>N</b> turns:` and closes with reason recorded by simulation.
  ##     So it is built at reading time and counted by nothing.


# Browser's own calls, one line each; `tests/test_said` reaches `toFixed` through `{.all.}`.
func rig(): JsObject {.importjs: "RIG@".}
func canvasOf(id: cstring): JsObject {.importjs: "document.getElementById(#)".}
func contextDrawing(canvas: JsObject): JsObject {.importjs: "(#).getContext('2d')".}
func toFixed(number: float, places: int): cstring {.importjs: "(#).toFixed(#)".}
func toFloat(item: JsObject): float {.importjs: "(#)".}
func count(list: JsObject): int {.importjs: "(#).length".}
func text(item: JsObject): cstring {.importjs: "(#)".}
func truth(item: JsObject): bool {.importjs: "(#)".}
func has(record: JsObject, name: cstring): bool {.importjs: "((#)[#] !== undefined)".}
func joined(a, b: JsObject): JsObject {.importjs: "(#).concat(#)".}
func isHosted(): bool {.importjs: "(window.claude !== undefined)".}

func entriesOn(event: Event): cstring {.importjs:
  "(#).currentTarget.getAttribute('data-entries')".}
  ## Read off card clicked at time of click.
  ##   Rejected: closure made in loop over cards, which sees every card's number as last one's.

func styleComputed(name: cstring): cstring {.importjs:
  "getComputedStyle(document.documentElement).getPropertyValue(#).trim()".}
  ## Read colour from page's own custom properties rather than writing it twice.

func queryDark(): JsObject {.importjs: "window.matchMedia('(prefers-color-scheme: dark)')@".}
  ## Read media query that matches while viewer's system is dark.

proc onThemeSet(handler: proc ()) {.importjs: "new MutationObserver(#).observe(" &
  "document.documentElement, {attributes: true, attributeFilter: ['data-theme']})".}
  ## Run `handler` when page's own `data-theme` is set, which picks scheme over system's.


const  #  Set strain margin, names of arms, start of camera and pace of play.
  NEAR = 5.0 * PI / 180.0  ## Set margin: within this of either end, joint reads as strained.
  SIDES = [cstring"left", cstring"right"]
  WHOSE = [cstring"lead", cstring"follow"]
  AZIMUTH_START = 0.6  ## Turn camera round world's up at start, radians.
  ELEVATION_START = 0.18  ## Set camera's tilt above floor at start.
  TICK = 40  ## Set milliseconds between two steps of play, which draw stage again.

#  Hold viewer's mutable state, which every handler reads and changes.
#    Browser calls handlers with nothing of their own, so state lives here.
var
  AZIMUTH = AZIMUTH_START
  ELEVATION = ELEVATION_START
  ZOOM = 1.0
  FRAMING_SHOWN: Framing = ([0.0, 0.0, 0.95], 1.2)
  ENTRIES_ALL: JsObject  ## List every still, then every sweep.
    ##   Reached by `tests/test_said` through `{.all.}`, as `PICK` is.
  PICK = 0  ## Hold which entry is shown.
  MOMENT_SHOWN = 0  ## Hold which moment of it is shown.
  IS_PLAYING = true
  IS_DRAGGING = false
  X_PREV, Y_PREV = 0.0
  LUT_ID_BY_ENTRY: seq[cstring]
    ## Name identifier of Reference card each entry belongs to, or empty.
  LUT_CARD_BY_ENTRY: seq[Option[Element]]  ## Hold card itself, or none.
  INKS_SHOWN: Inks  ## Hold colours of scheme shown.


proc readInks() =
  ## Read every colour stage paints with from page's own custom properties, for scheme shown.
  ##   Paint reads none, since each read asks browser for page's style again.
  ##   `draw/style` names same four for arms.
  ##     So arm here and arm on Reference are one arm to reader.
  ##     Dark scheme moves both together.
  const names = [[cstring"--left-deep", cstring"--left"],
                 [cstring"--right-deep", cstring"--right"]]
  INKS_SHOWN.rule = styleComputed("--rule")
  INKS_SHOWN.ink = styleComputed("--ink")
  for side in 0..1:
    for who in 0..1:
      INKS_SHOWN.arms[side][who] = styleComputed(names[side][who])
  let shades = initShades($styleComputed("--body-shade"), $styleComputed("--body-lit"))
  for step in 0..LEVELS:
    INKS_SHOWN.body[step] = cstring(shades[step])


proc inkArm(side, who: int): cstring =
  ## Colour arm with hue of side and shade of whose: plain for follow, deep for lead.
  INKS_SHOWN.arms[side][who]


# Entries of recording, read as viewer reads them.
proc entry(i: int): JsObject = ENTRIES_ALL[i]
proc sweep(): JsObject = entry(PICK)

proc moments(recording: JsObject): int = (if has(recording, "at"): count(recording.at) else: 0)
  ## Count moments of recording, none for still.

proc moments(): int = moments(sweep())
  ## Count moments of sweep picked.

proc isStill(recording: JsObject): bool = has(recording, "key")
  ## Tell whether recording is still, since still alone carries key of its ask.


proc ends(recording: JsObject; i, at: int): tuple[a, z: Spot] =
  ## Read capsule `i`'s two world ends at moment `at` of entry `recording`.
  let
    row = recording.points[at]
    k = i * 6
  ((x: row[k].toFloat, y: row[k+1].toFloat, z: row[k+2].toFloat),
   (x: row[k+3].toFloat, y: row[k+4].toFloat, z: row[k+5].toFloat))


proc paintOn(
  canvas: JsObject; recording: JsObject; at: int; azimuth, elevation, zoom: float; framing: Framing
) =
  ## Draw one moment of one entry on one canvas, seen from one place.
  ##   Hot path: stage paints at each tick (`TICK`) and each drag, and each thumb paints once.
  let
    context = contextDrawing(canvas)
    width = canvas.width.toFloat
    height = canvas.height.toFloat
    scale = min(width, height) / (2.2 * framing.reach) * zoom
    centre_x = width / 2.0
    centre_y = height / 2.0
  discard context.clearRect(0, 0, width, height)
  if moments(recording) == 0:
    return

  # Draw floor, so height and distance have something to be read against.
  context.lineWidth = 1.0.toJs
  context.strokeStyle = INKS_SHOWN.rule.toJs
  let span = 1.5
  var grid_offset = -span
  while grid_offset <= span:  # Each offset is exact in binary, so last line needs no slop.
    for way in 0..1:
      let
        a: Spot = (if way == 0: (framing.middle[0] + grid_offset, framing.middle[1] - span, 0.0)
                   else: (framing.middle[0] - span, framing.middle[1] + grid_offset, 0.0))
        b: Spot = (if way == 0: (framing.middle[0] + grid_offset, framing.middle[1] + span, 0.0)
                   else: (framing.middle[0] + span, framing.middle[1] + grid_offset, 0.0))
        seen_a = seen(a, azimuth, elevation, framing)
        seen_b = seen(b, azimuth, elevation, framing)
      discard context.beginPath()
      discard context.moveTo(centre_x + seen_a.x * scale, centre_y + seen_a.y * scale)
      discard context.lineTo(centre_x + seen_b.x * scale, centre_y + seen_b.y * scale)
      discard context.stroke()
    grid_offset += 0.5

  # Find where each dancer faces, on screen: body is lit from its own front.
  #   Capsule cannot say where it faces.
  #     Torso's section is symmetric front to back, and head is sphere.
  #   Facing is unit vector, and projection is linear.
  #     So its screen image is difference of two projected points.
  let look = recording.faces[at]
  var facing: array[2, Seen]
  for who in 0..1:
    let
      k = who * 4
      here: Spot = (look[k].toFloat, look[k+1].toFloat, 0.0)
      ahead: Spot = (here.x + look[k+2].toFloat, here.y + look[k+3].toFloat, 0.0)
      seen_here = seen(here, azimuth, elevation, framing)
      seen_ahead = seen(ahead, azimuth, elevation, framing)
    facing[who] = (
      x: seen_ahead.x - seen_here.x,
      y: seen_ahead.y - seen_here.y,
      depth: seen_ahead.depth - seen_here.depth,
    )

  # Paint capsules, furthest first, in order `drawn` gives.
  #   Linear in capsules times dabs of each, beside fixed floor; allocates pieces and gradients.
  #   Reads colours from `INKS_SHOWN`, and none from page's style.
  #   TODO: Hold capsules and pieces in arenas sized once from recording (Article IV.6).
  #     Fixed arrays of tuples stop growth alone: on JS each tuple is object, made at each write.
  #     `toOpenArray` of value copies on JS, and std `sort` allocates buffer of its own.
  #     Flat arrays of floats would allocate nothing, at cost of `drawn`'s tuples and their laws.
  #     Evidence needed: pair of measurements of paint, with what it allocates.
  let marks = rig().marks
  var capsules: seq[tuple[a, z: Spot]]
  for i in 0..<count(recording.radii):
    capsules.add ends(recording, i, at)
  context.lineCap = cstring("round").toJs
  for piece in drawOrder(capsules, azimuth, elevation, framing):
    let
      i = piece.capsule
      tag = recording.tag[i]
      mark = marks[int(tag[2].toFloat)].text
      (a, z) = (piece.a, piece.z)
      seen_a = seen(a, azimuth, elevation, framing)
      seen_z = seen(z, azimuth, elevation, framing)
      radius = recording.radii[i].toFloat
    var ink: JsObject
    if mark in [cstring"trunk", cstring"girdle", cstring"face"]:
      # Trunk, girdle and face: light across from back edge to front edge.
      #   Light runs along facing's image on screen, through piece's middle.
      let
        axis: Seen = (x: seen_z.x - seen_a.x, y: seen_z.y - seen_a.y, depth: 0.0)
        fore = lightAcross(facing[int(tag[0].toFloat)], axis)
        across = sqrt(fore.x * fore.x + fore.y * fore.y)
        middle_x = centre_x + (seen_a.x + seen_z.x) / 2.0 * scale
        middle_y = centre_y + (seen_a.y + seen_z.y) / 2.0 * scale
      if across < 0.02:
        ink = INKS_SHOWN.body[level(litAt(fore, 0.0))].toJs
      else:
        let
          (edge_x, edge_y) = (fore.x / across * radius * scale, fore.y / across * radius * scale)
          gradient = context.createLinearGradient(
            middle_x - edge_x,
            middle_y - edge_y,
            middle_x + edge_x,
            middle_y + edge_y,
          )
        for (stop, offset) in [(0.0, -1.0), (0.5, 0.0), (1.0, 1.0)]:
          discard gradient.addColorStop(stop, INKS_SHOWN.body[level(litAt(fore, offset))])
        ink = gradient
    else:
      ink = inkArm(int(tag[1].toFloat), int(tag[0].toFloat)).toJs
    case drawnAs(a, z)
    of Drawn.Stroke:
      context.lineWidth = toJs(2.0 * radius * scale)
      context.strokeStyle = ink
      discard context.beginPath()
      discard context.moveTo(centre_x + seen_a.x * scale, centre_y + seen_a.y * scale)
      discard context.lineTo(centre_x + seen_z.x * scale, centre_y + seen_z.y * scale)
      discard context.stroke()
    of Drawn.Disc:
      context.fillStyle = ink
      discard context.beginPath()
      discard context.arc(
        centre_x + seen_a.x * scale,
        centre_y + seen_a.y * scale,
        radius * scale,
        0.0,
        2.0 * PI,
      )
      discard context.fill()

  # Mark where hands are joined, and how far engine has pulled them apart.
  let joined = recording.joins[at]
  context.fillStyle = INKS_SHOWN.ink.toJs
  for k in 0 ..< count(joined) div 3:
    let seen_join = seen(
      (x: joined[k*3].toFloat, y: joined[k*3+1].toFloat,
                    z: joined[k*3+2].toFloat),
      azimuth,
      elevation,
      framing,
    )
    discard context.beginPath()
    discard context.arc(
      centre_x + seen_join.x * scale,
      centre_y + seen_join.y * scale,
      3.0,
      0.0,
      2.0 * PI,
    )
    discard context.fill()


proc paint() =
  ## Draw entry chosen, at moment shown, on stage.
  paintOn(canvasOf("view"), sweep(), MOMENT_SHOWN, AZIMUTH, ELEVATION, ZOOM, FRAMING_SHOWN)


proc showReadout() =
  ## Show every joint of every arm, beside range it is held between.
  let
    sweep_shown = sweep()
    dofs = rig().dofs
  var html = cstring""
  if moments() > 0:
    let angles = sweep_shown.angles[MOMENT_SHOWN]
    for arm in 0..<count(sweep_shown.arm):
      let
        who = int(sweep_shown.arm[arm][0].toFloat)
        side = int(sweep_shown.arm[arm][1].toFloat)
      # Label, not heading: heading would take serif font family (Article X.8).
      html = html & cstring"<div class='arm'><p class='who'><i style='background:" &
          inkArm(side, who) & cstring"'></i>" & WHOSE[who] & cstring" " &
          SIDES[side] & cstring"</p>"
      for dof in 0..<count(dofs):
        let
          k = arm * count(dofs) + dof
          angle = angles[k].toFloat
          lower = sweep_shown.lower[k].toFloat
          upper = sweep_shown.upper[k].toFloat
          width = (if isNought(upper - lower, TAU): 1.0 else: upper - lower)  # Radians.
          at = (angle - lower) / width
          is_strained = angle <= lower + NEAR or angle >= upper - NEAR
        html = html & cstring"<div class='dof" &
            (if is_strained: cstring" strained" else: cstring"") & cstring"'><span>" &
            dofs[dof].text & cstring"</span><div class='track'><b style='left:" &
            toFixed(max(0.0, min(1.0, at)) * 100.0, 1) & cstring"%'></b></div><em>" &
            toFixed(angle * 180.0 / PI, 0) & cstring"°</em><u>" &
            toFixed(lower * 180.0 / PI, 0) & cstring"…" &
            toFixed(upper * 180.0 / PI, 0) & cstring"</u></div>"
      html = html & cstring"</div>"
  document.getElementById("reads").innerHTML = html


proc apartAt(recording: JsObject, at: int): float =
  ## Measure metres between two dancers' axes at moment `at` of entry, as recording has each stand.
  ##   Read off each moment, not off `apart`.
  ##     Planned sweep moves couple as plan has them (`walk.wayPlanned`).
  ##     Its `apart` is where its path starts.
  let look = recording.faces[at]
  hypot(look[4].toFloat - look[0].toFloat, look[5].toFloat - look[1].toFloat)


proc where(recording: JsObject, at: int): cstring =
  ## Say where entry stands at moment `at`: its turns, and how far apart couple stand.
  ##   Markup returned and not written, so `test_said` reads it without document.
  if isStill(recording):
    if moments(recording) > 0:
      cstring"<b>" & toFixed(recording.turns.toFloat, 2) & cstring"</b> turns · stood <b>" &
          toFixed(apartAt(recording, 0), 2) & cstring"</b> m apart"
    else:
      cstring"<b>" & toFixed(recording.turns.toFloat, 2) & cstring"</b> turns · no pose holds"
  else:
    cstring"<b>" & toFixed(recording.at[at].toFloat, 2) & cstring"</b> turns · stood <b>" &
        toFixed(apartAt(recording, at), 2) & cstring"</b> m apart"


proc showCaption() =
  ## Say what entry shows: its turns and distance, how still was reached, or what stopped sweep.
  ##   Reached by `tests/test_said` through `{.all.}`.
  let sweep_shown = sweep()
  document.getElementById("where").innerHTML = where(sweep_shown, MOMENT_SHOWN)
  if isStill(sweep_shown):
    document.getElementById("verdict").innerHTML =
      (if moments() == 0: cstring(VERDICTS[2])
       elif truth(sweep_shown.planned): cstring(VERDICTS[1])
       else: cstring(VERDICTS[0]))
  else:
    document.getElementById("verdict").innerHTML =
      (if truth(sweep_shown.stopped):
         cstring"Stops at <b>" & toFixed(sweep_shown.turns.toFloat, 2) & cstring"</b> turns: " &
             text(sweep_shown.says)
       else:
         cstring(VERDICTS[3]))


proc framingEntry(recording: JsObject): Framing =
  ## Fit frame of one entry to what it holds, over every moment of it.
  ##   So view does not jump as couple turn, and nothing wanders off edge part way through.
  var
    lower = [1e9, 1e9, 1e9]
    upper = [-1e9, -1e9, -1e9]
  for moment in 0..<moments(recording):
    let row = recording.points[moment]
    for k in 0 ..< count(row) div 3:
      for axis in 0..2:
        let coordinate = row[k*3+axis].toFloat
        lower[axis] = min(lower[axis], coordinate)
        upper[axis] = max(upper[axis], coordinate)

  # Fit frame to capsules, not to floor.
  #   Rig is trunk upward and has no legs.
  #     So forcing floor into frame spends half of it on gap where legs would be.
  #   Grid is still drawn at nought and comes into view on zooming out.
  for axis in 0..2:
    result.middle[axis] = (lower[axis] + upper[axis]) / 2.0
  result.reach =
    max(max(upper[0] - lower[0], upper[1] - lower[1]), upper[2] - lower[2]) / 2.0 + 0.15


proc fit() =
  ## Fit camera to entry chosen, where it has any moment.
  if moments() > 0:
    FRAMING_SHOWN = framingEntry(sweep())


proc showReference() =
  ## Show Reference's own drawing of this entry's card beside stage, and mark card.
  for held in LUT_CARD_BY_ENTRY:
    if held.isSome:
      held.get.classList.remove(cstring"picked")
  let picked = LUT_CARD_BY_ENTRY[PICK]
  if picked.isNone:
    document.getElementById("ref").innerHTML = cstring""
    return
  let card = picked.get
  card.classList.add(cstring"picked")
  let
    art = card.querySelector(".art")
    caption = card.querySelector("figcaption")
  document.getElementById("ref").innerHTML =
    cstring"<div class='art'>" & art.innerHTML & cstring"</div>" & caption.outerHTML


proc show() =
  ## Redraw stage, readout and caption, and move scrub bar to moment shown.
  paint()
  showReadout()
  showCaption()
  let bar = canvasOf("scrub")
  bar.value = MOMENT_SHOWN.toJs


proc sizeCanvas() =
  ## Match canvas to its box at twice its pixels, then redraw.
  let canvas = canvasOf("view")
  canvas.width = toJs(canvas.clientWidth.toFloat * 2.0)
  canvas.height = toJs(canvas.clientHeight.toFloat * 2.0)
  show()


proc drawThumbs() =
  ## Draw every still small beside its own card, from one fixed place.
  for node in document.querySelectorAll("canvas.thumb"):
    let
      canvas = node.toJs
      index = parseInt($node.getAttribute("data-entry"))
      recording = entry(index)
      width = canvas.clientWidth.toFloat * 2.0
    canvas.width = width.toJs
    canvas.height = width.toJs
    if moments(recording) > 0:
      paintOn(canvas, recording, 0, AZIMUTH_START, ELEVATION_START, 1.0, framingEntry(recording))


proc changeScheme() =
  ## Read colours of scheme now shown, and draw stage, readout and every thumb in them.
  ##   Thumbs are drawn once, so without this they would keep colours of scheme they were drawn in.
  readInks()
  show()
  drawThumbs()


proc onSchemeChange(handler: proc ()) =
  ## Run `handler` when viewer's system turns dark or light, through whichever call query offers.
  ##   Safari before 14 offers `addListener` alone, and browser that offers neither is not heard.
  ##   Reached by `tests/test_said` through `{.all.}`.
  let query = queryDark()
  if has(query, "addEventListener"): discard query.addEventListener(cstring"change", handler)
  elif has(query, "addListener"): discard query.addListener(handler)


proc tick() =
  ## Step to next moment while playing, and redraw.
  ##   Hot path: runs every `TICK` milliseconds, and paints stage while playing.
  if IS_PLAYING and moments() > 1:
    MOMENT_SHOWN = (MOMENT_SHOWN + 1) mod moments()
    show()


proc choose(i: int) =
  ## Choose entry `i`, wrapped round, from its first moment.
  PICK = ((i mod count(ENTRIES_ALL)) + count(ENTRIES_ALL)) mod count(ENTRIES_ALL)
  MOMENT_SHOWN = 0
  fit()
  canvasOf("pick").value = toFixed(float(PICK), 0).toJs
  canvasOf("scrub").max = (max(0, moments() - 1)).toJs
  document.getElementById("transport").toJs.hidden = toJs(moments() <= 1)
  showReference()
  show()


proc surfaceDrag(canvas: Element): Element =
  ## Get element that takes drag and wheel of view: canvas itself, or layer over it on Claude host.
  ##   Host reads back each canvas that it finds under press, which can hold frame.
  ##     It finds none that takes no pointer event (CONTRIBUTOR.md, Pages and assets).
  ##   Layer stands on host alone, since nothing reads canvas of page opened from file.
  ##   It lets no text be selected from it (`rig_page.STYLE_SHEET`), as canvas starts no selection.
  ##     Text selected by drag is what browser would drag next, and view then never let go.
  ##   Verified by `tools/drive/drags.ts`, on host and off it.
  if not isHosted(): return canvas
  canvas.style.pointerEvents = "none"
  result = document.createElement("div")
  result.class = "drag"
  canvas.parentNode.appendChild(result)


proc start() =
  ## Read recording, tie each entry to its Reference card, and draw first.
  ENTRIES_ALL = joined(rig().stills, rig().sweeps)
  # Which card of Reference each entry belongs to, read off page itself.
  for i in 0..<count(ENTRIES_ALL):
    LUT_ID_BY_ENTRY.add cstring""
    LUT_CARD_BY_ENTRY.add none(Element)
  for node in document.querySelectorAll("figure[data-entries]"):
    let card = Element(node)
    for word in ($card.getAttribute("data-entries")).split(' '):
      if word.len == 0: continue
      let index = parseInt(word)
      LUT_ID_BY_ENTRY[index] = card.getAttribute("data-id")
      LUT_CARD_BY_ENTRY[index] = some(card)
    card.addEventListener("click", proc (event: Event) =
      let first = ($entriesOn(event)).split(' ')
      if first.len > 0 and first[0].len > 0:
        choose(parseInt(first[0]))
        window.scrollTo(0, 0))

  # Fill picker: stills by card and question, sweeps by hold and band.
  var option_list = cstring""
  for i in 0..<count(ENTRIES_ALL):
    let
      recording = entry(i)
      name = (if isStill(recording): LUT_ID_BY_ENTRY[i] & cstring" · " & text(recording.key)
              else: text(recording.hold) & cstring" · " & text(recording.band))
    option_list = option_list & cstring"<option value='" & toFixed(float(i), 0) &
        cstring"'>" & name & cstring"</option>"
  document.getElementById("pick").innerHTML = option_list

  # Let picker and its two arrows choose recording shown.
  document.getElementById("pick").addEventListener("change", proc (event: Event) =
    choose(parseInt($text(canvasOf("pick").value))))
  document.getElementById("prev").addEventListener("click", proc (event: Event) =
    choose(PICK - 1))
  document.getElementById("next").addEventListener("click", proc (event: Event) =
    choose(PICK + 1))
  document.addEventListener("keydown", proc (event: Event) =
    let tag = $text(event.target.toJs.tagName)
    if tag == "SELECT" or tag == "INPUT": return
    let key = $text(event.toJs.key)
    if key == "ArrowLeft": choose(PICK - 1)
    elif key == "ArrowRight": choose(PICK + 1))
  document.getElementById("play").addEventListener("click", proc (event: Event) =
    IS_PLAYING = not IS_PLAYING
    document.getElementById("play").innerHTML =
      (if IS_PLAYING: cstring"Pause" else: cstring"Play"))
  document.getElementById("scrub").addEventListener("input", proc (event: Event) =
    IS_PLAYING = false
    document.getElementById("play").innerHTML = cstring"Play"
    MOMENT_SHOWN = int(canvasOf("scrub").value.toFloat)
    show())

  # Let pointer turn and zoom view.
  let surface = document.getElementById("view").surfaceDrag
  surface.addEventListener("pointerdown", proc (event: Event) =
    IS_DRAGGING = true
    X_PREV = event.toJs.clientX.toFloat
    Y_PREV = event.toJs.clientY.toFloat)
  document.addEventListener("pointerup", proc (event: Event) = IS_DRAGGING = false)
  # Browser that takes drag for its own ends, as drag of selected text, sends this one instead.
  document.addEventListener("pointercancel", proc (event: Event) = IS_DRAGGING = false)
  document.addEventListener("pointermove", proc (event: Event) =
    if IS_DRAGGING:
      let
        x = event.toJs.clientX.toFloat
        y = event.toJs.clientY.toFloat
      AZIMUTH += (x - X_PREV) * 0.01
      ELEVATION = max(-1.4, min(1.4, ELEVATION + (y - Y_PREV) * 0.01))
      X_PREV = x
      Y_PREV = y
      paint())
  surface.addEventListener("wheel", proc (event: Event) =
    event.preventDefault()
    ZOOM = max(0.35, min(4.0, ZOOM * (if event.toJs.deltaY.toFloat > 0.0: 0.92 else: 1.08)))
    paint())

  # Fit view to window, and step animation each tick.
  window.addEventListener("resize", proc (event: Event) =
    sizeCanvas()
    drawThumbs())
  discard window.setInterval(proc () = tick(), TICK)

  # Read colours of scheme shown, and draw first, so no failure to listen stops first draw.
  readInks()
  choose(0)
  sizeCanvas()
  drawThumbs()

  # Read colours and draw again at each change of scheme, of page or of system.
  onThemeSet(changeScheme)
  onSchemeChange(changeScheme)


when isMainModule:
  window.addEventListener("DOMContentLoaded", proc (event: Event) = start())
