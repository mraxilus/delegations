## Find each thing that page and window draw or say otherwise, so both are one product.
##   Page and window show and do same things, and Architect set that rule (repository issue 1760).
##     `front_ends.nim` holds words that each names; this holds where and how each is drawn.
##   Both walk one script of states by clicks on words that person reads, and log each frame that
##       script names: `--drive-alike` in window and `tools/drive/alike.ts` on page.
##   Line of log is kind, then left, top, width and height in pixels, then what kind alone has:
##     |---------|-----------------------------------------|
##     | text    | face, size of em square, colour, words  |
##     | box     | radius, sides with border, fill, border |
##     | tick    | whether it is on                        |
##     | mark    | how far it is turned, colour            |
##     | ring    | colour                                  |
##     | stop    | which press of Tab brought ring here    |
##     | pointer | shape, as style sheets name it          |
##     | keys    | what takes them: `control` or `view`    |
##     | marked  | text that mouse marked, as copy has it  |
##     | missed  | act of chance that found nothing        |
##     | said    | role, name, value, states, description  |
##     | list    | rank of lit entry, count of entries     |
##     | entry   | its rank from top, words                |
##     | field   | rank of entry that it shows             |
##     |---------|-----------------------------------------|
##   Last three tell of list that stands open, and its field; window alone has first and last one.
##   Pointer, keys, marked text, missed act and entry on page have no place, so their four figures
##       are zero. Marked text writes `⏎` for new line and `⇥` for tab.
##   Colour is red, green, blue in 0 .. 255 and alpha in 0 .. 1, with opacity of all over it.
##   Cost: curves, outlines and scene itself are in neither log, since page draws them on canvas or
##       as vectors; pictures beside each log hold them for eye.
##   Pure, so suite reaches it on both backends.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, strformat, strutils]



#[ Log of One Frame ]#

type
  Kind* {.pure.} = enum  ## Define what one line of log stands for.
    Box = "box"
    Entry = "entry"
    Field = "field"
    Keys = "keys"
    List = "list"
    Mark = "mark"
    Marked = "marked"
    Missed = "missed"
    Pointer = "pointer"
    Ring = "ring"
    Said = "said"
    Stop = "stop"
    Text = "text"
    Tick = "tick"

  Drawn* = object  ## Define one line of log.
    kind*: Kind
    x*, y*, width*, height*: float
    cells*: seq[string]  ## Hold what kind alone has, in order that header gives.

const  #  Fix how far two front-ends may stand apart before reader sees it.
  PIXELS_APART_MOST = 0.55
    ## Allow half pixel: both sides tell where thing is laid, before it goes to whole pixels.
  SIZE_APART_MOST = 0.05
  CHANNEL_APART_MOST = 2
  ALPHA_APART_MOST = 0.021
  TURN_APART_MOST = 0.05
  WIDTH_DRAWER = 400.0  ## Look for rows whose figures move this far from left edge.
  FOOT_ROWS = 860.0
    ## Read rows down to here: view cuts those under it, and bar of scale lies among them.
  NAME_CHIP_HELP = "?"  ## Leave out chip that stands over rows of narrow window, and never moves.
  PIXELS_ROW_MOST = 5.0  ## Take texts whose middles lie this near each other for one row.
  PIXELS_SAME_MOST = 40.0
    ## Take two of same words for one text where they stand at most this far apart.
  COUNT_CELLS: array[Kind, int] = [
    Kind.Box: 4, Kind.Entry: 2, Kind.Field: 1, Kind.Keys: 1, Kind.List: 2, Kind.Mark: 2,
    Kind.Marked: 1, Kind.Missed: 1, Kind.Pointer: 1, Kind.Ring: 1, Kind.Said: 5, Kind.Stop: 1,
    Kind.Text: 4, Kind.Tick: 1,
  ]


func toDrawn*(log: string): seq[Drawn] =
  ## Read each line of log.
  for line in log.splitLines:
    if line.len == 0: continue
    let
      cells = line.split('\t')
      one = Drawn(
        kind: parseEnum[Kind](cells[0]), x: cells[1].parseFloat, y: cells[2].parseFloat,
        width: cells[3].parseFloat, height: cells[4].parseFloat, cells: cells[5..^1],
      )
    doAssert one.cells.len == COUNT_CELLS[one.kind],
      &"Line of kind `{one.kind}` must hold `{COUNT_CELLS[one.kind]}` cells; got `{line}`."
    result.add one



#[ Comparison of Two Lines ]#

func isColourApart(a, b: string): bool =
  ## Tell whether two colours stand apart by more than reader would miss.
  let (channels_a, channels_b) = (a.split(','), b.split(','))
  # Colour that shows nothing is same in every tone.
  if channels_a[3].parseFloat == 0.0 and channels_b[3].parseFloat == 0.0: return
  for channel in 0..2:
    if abs(channels_a[channel].parseInt - channels_b[channel].parseInt) > CHANNEL_APART_MOST:
      return true
  abs(channels_a[3].parseFloat - channels_b[3].parseFloat) > ALPHA_APART_MOST


func distance(a, b: Drawn): float =
  ## Measure how far two lines stand apart: farthest of their edges.
  max([
    abs(a.x - b.x), abs(a.x + a.width - b.x - b.width), abs(a.y - b.y),
    abs(a.y + a.height - b.y - b.height),
  ])


func apart(a, b: Drawn): seq[string] =
  ## Name each way in which looks of two lines differ, wherever they stand.
  case a.kind
  of Kind.Box:
    if abs(a.cells[0].parseFloat - b.cells[0].parseFloat) > PIXELS_APART_MOST:
      result.add &"radius {b.cells[0]} for {a.cells[0]}"
    if a.cells[1] != b.cells[1]: result.add &"sides {b.cells[1]} for {a.cells[1]}"
    if isColourApart(a.cells[2], b.cells[2]): result.add &"fill {b.cells[2]} for {a.cells[2]}"
    if a.cells[1] != "0" and isColourApart(a.cells[3], b.cells[3]):
      result.add &"border {b.cells[3]} for {a.cells[3]}"
  of Kind.Entry, Kind.Field, Kind.List, Kind.Marked: discard  # See `compareListed` and next one.
  of Kind.Keys:
    if a.cells[0] != b.cells[0]: result.add &"taken by {b.cells[0]} for {a.cells[0]}"
  of Kind.Mark:
    if abs(a.cells[0].parseFloat - b.cells[0].parseFloat) > TURN_APART_MOST:
      result.add &"turned {b.cells[0]} for {a.cells[0]}"
    if isColourApart(a.cells[1], b.cells[1]): result.add &"colour {b.cells[1]} for {a.cells[1]}"
  of Kind.Missed:
    if a.cells[0] != b.cells[0]: result.add &"act `{b.cells[0]}` for `{a.cells[0]}`"
  of Kind.Text:
    if a.cells[0] != b.cells[0]: result.add &"font face {b.cells[0]} for {a.cells[0]}"
    if abs(a.cells[1].parseFloat - b.cells[1].parseFloat) > SIZE_APART_MOST:
      result.add &"size {b.cells[1]} for {a.cells[1]}"
    if isColourApart(a.cells[2], b.cells[2]): result.add &"colour {b.cells[2]} for {a.cells[2]}"
  of Kind.Pointer:
    if a.cells[0] != b.cells[0]: result.add &"shape {b.cells[0]} for {a.cells[0]}"
  of Kind.Ring:
    if isColourApart(a.cells[0], b.cells[0]): result.add &"colour {b.cells[0]} for {a.cells[0]}"
  of Kind.Said:
    for index, part in ["role", "name", "value", "states", "description"]:
      # Browser runs blanks together in name of control, and ear hears none.
      let (said_a, said_b) = (a.cells[index].splitWhitespace, b.cells[index].splitWhitespace)
      if said_a != said_b: result.add &"{part} `{b.cells[index]}` for `{a.cells[index]}`"
  of Kind.Stop: discard  # Same press of Tab names both, so place alone can differ.
  of Kind.Tick:
    if a.cells[0] != b.cells[0]: result.add &"on {b.cells[0]} for {a.cells[0]}"


func named(one: Drawn): string =
  ## Name line for person who reads finding.
  let place = &"{one.x:.1f}, {one.y:.1f}, {one.width:.1f} by {one.height:.1f}"
  if one.kind == Kind.Text: &"text `{one.cells[3]}` at {place}"
  elif one.kind == Kind.Said: &"{one.cells[0]} said `{one.cells[1]}` at {place}"
  elif one.kind == Kind.Stop: &"stop {one.cells[0]} at {place}"
  elif one.kind in {Kind.Keys, Kind.Pointer}: $one.kind
  elif one.kind == Kind.Missed: &"missed act `{one.cells[0]}`"
  else: &"{one.kind} at {place}"



#[ Comparison of Two Frames ]#

func compare*(page, window: seq[Drawn]): seq[string] =
  ## Name each thing that one of two still frames draws otherwise, page's first, by its place.
  var is_taken = newSeq[bool](window.len)
  for one in page:
    # Take nearest line of same kind and words for same thing.
    #   Among equals, one that differs in least ways wins, so two boxes at one place part by look.
    var
      found = none(int)
      least = (PIXELS_SAME_MOST, int.high)
    for index, other in window:
      if is_taken[index] or other.kind != one.kind: continue
      if one.kind == Kind.Text and one.cells[3] != other.cells[3]: continue
      if one.kind == Kind.Stop and one.cells[0] != other.cells[0]: continue
      if one.kind == Kind.Said and one.cells[0] != other.cells[0]: continue
      let measured = (round(distance(one, other), 1), apart(one, other).len)
      if measured < least or one.kind == Kind.Stop: (least, found) = (measured, some(index))
    if found.isNone:
      result.add &"page alone draws {one.named}"
      continue
    let other = window[found.get]
    is_taken[found.get] = true
    var differences = apart(one, other)
    if distance(one, other) > PIXELS_APART_MOST:
      differences.insert(
        &"stands at {other.x:.1f}, {other.y:.1f}, {other.width:.1f} by {other.height:.1f}", 0
      )
    let said = differences.join("; ")
    if said.len > 0: result.add &"{one.named}: window's {said}"
  for index, other in window:
    if not is_taken[index]: result.add &"window alone draws {other.named}"



#[ Comparison of Rows ]#

type Row = object  ## Define texts that stand on one line of drawer, from left on.
  name: string  ## Hold words of first one, with figures masked.
  y: float
  cells: seq[Drawn]
  mark: Option[Drawn]  ## Hold triangle that folds rows under it.

func masked(text: string): string =
  ## Write each run of digits as one sign, so figures that move read as same words.
  for letter in text:
    if letter notin Digits: result.add letter
    elif result.len == 0 or result[^1] != '#': result.add '#'


func rows(frame: seq[Drawn]): seq[Row] =
  ## Gather texts of drawer into rows, from top on.
  ##   Row whose first words hold figure is left out: it is rest of row above, whose figure wrapped.
  let texts = frame.filterIt(
    it.kind == Kind.Text and it.x < WIDTH_DRAWER and it.y < FOOT_ROWS and
        it.cells[3] != NAME_CHIP_HELP
  )
  for one in texts.sortedByIt((it.y, it.x)):
    let middle = one.y + 0.5 * one.height
    if result.len > 0 and abs(result[^1].y - middle) < PIXELS_ROW_MOST: result[^1].cells.add one
    else: result.add Row(y: middle, cells: @[one])
  for row in result.mitems:
    row.cells = row.cells.sortedByIt(it.x)
    row.name = row.cells[0].cells[3].masked
    for one in frame:
      if one.kind == Kind.Mark and one.x < WIDTH_DRAWER and
          abs(one.y + 0.5 * one.height - row.y) < PIXELS_ROW_MOST: row.mark = some(one)
  result.keepItIf('#' notin it.name)


func compareRows*(page, window: seq[Drawn], alone: seq[string]): seq[string] =
  ## Name each row of drawer that one front-end draws otherwise, where figures in it move.
  ##   Rows that one front-end alone has stand in `alone`, and push those under them down.
  ##     So row is judged by its room to row before it, where both front-ends hold that one there.
  ##   Colour of row follows time that it took, and modules behind it have names of their own.
  ##     So neither is judged here, and nor is colour of triangle that folds it.
  let (rows_page, rows_window) = (page.rows, window.rows)
  var last = none(tuple[page, window: int])
  for index, row in rows_page:
    let at = rows_window.findIt(it.name == row.name)
    if at < 0: continue
    let other = rows_window[at]
    if last == some((index - 1, at - 1)):
      let (room, room_other) = (row.y - rows_page[index-1].y, other.y - rows_window[at-1].y)
      if abs(room - room_other) > PIXELS_APART_MOST:
        result.add &"row `{row.name}` stands {room:.1f} under the one before it: window's " &
          &"{room_other:.1f}"
    last = some((index, at))
    if row.mark.isSome != other.mark.isSome:
      result.add &"row `{row.name}` has triangle on one side alone"
    elif row.mark.isSome:
      # Triangle stands off middle of its row by as much on both sides, wherever row itself is.
      let
        (mark, twin) = (row.mark.get, other.mark.get)
        drop = (mark.y - row.y) - (twin.y - other.y)
      if abs(mark.x - twin.x) > PIXELS_APART_MOST or abs(drop) > PIXELS_APART_MOST or
          abs(mark.cells[0].parseFloat - twin.cells[0].parseFloat) > TURN_APART_MOST:
        result.add &"row `{row.name}`: {mark.named}, window's {twin.named}"
    if row.cells.len != other.cells.len:
      result.add &"row `{row.name}` holds {row.cells.len} texts: window's {other.cells.len}"
      continue
    for cell, one in row.cells:
      let
        twin = other.cells[cell]
        # Judge each by end that its row holds it at: left for name, right for figure.
        shift =
          if cell == 0: abs(one.x - twin.x)
          else: min(abs(one.x - twin.x), abs(one.x + one.width - twin.x - twin.width))
      if shift > PIXELS_APART_MOST or one.cells[0..1] != twin.cells[0..1]:
        result.add &"row `{row.name}`: {one.named}, window's {twin.named}"

  # Leave out what stands under last shared row, since longer drawer pushes more out of view.
  if last.isNone: return @["no row stands on both"]
  let names_alone = alone.mapIt(it.masked)
  for (frame, other, end_shared, side) in [
    (rows_page, rows_window, last.get.page, "page"),
    (rows_window, rows_page, last.get.window, "window"),
  ]:
    for row in frame[0..<end_shared]:
      if other.anyIt(it.name == row.name) or row.name in names_alone: continue
      result.add &"{side} alone draws row `{row.name}`"



#[ Comparison of What Is Said ]#

func compareSaid*(page, window: seq[Drawn], alone: seq[string]): seq[string] =
  ## Name each control that one front-end says otherwise, where figures move, wherever it stands.
  ##   Figures are masked, and controls that one front-end alone has stand in `alone`.
  func said(frame: seq[Drawn]): seq[Drawn] =
    ## Take what frame says, in order that eye reads it.
    for one in frame.sortedByIt((it.y, it.x)):
      if one.kind == Kind.Said and one.cells[1] notin alone:
        result.add one
        for cell in result[^1].cells.mitems: cell = cell.masked
  let (said_page, said_window) = (page.said, window.said)
  func find(frame: seq[Drawn], one: Drawn): int = frame.findIt(it.cells[0..1] == one.cells[0..1])
    ## Find control of same role and name.
  for one in said_page:
    let at = said_window.find(one)
    if at < 0: continue
    let said = apart(one, said_window[at]).join("; ")
    if said.len > 0: result.add &"{one.named}: window's {said}"

  # Leave out what stands under last shared control, since longer drawer pushes more out of view.
  for (frame, other, side) in [
    (said_page, said_window, "page"), (said_window, said_page, "window"),
  ]:
    var end_shared = 0
    for index, one in frame:
      if other.find(one) >= 0: end_shared = index
    for one in frame[0..<end_shared]:
      if other.find(one) < 0: result.add &"{side} alone says {one.named}"


func findingsUnnamed(frame: seq[Drawn], side: string): seq[string] =
  ## Name each control that says no name, which comparison passes where both sides lack one.
  ##   Notice of outcome is its own words, and wears none.
  for one in frame:
    if one.kind == Kind.Said and one.cells[0] != "status" and one.cells[1].strip.len == 0:
      result.add &"{side} says no name of {one.named}"



#[ Script of States ]#

type WalkAlike* = tuple[name, scale, script: string]
  ## Define walk of both sides: its name, scale of screen that they walk it at, and its script.

const
  MARK_ALONE = "alone"  ## Open line of script that names words of one front-end alone.
  MARK_CHANCE* = "chance"
    ## Open script that `wander.nim` wrote: act that finds nothing goes to log there, and is no
    ##     fault by itself. Page marks no words outside fields then, as window marks none.
  SCRIPT_ALIKE* = """
alone | pga
alone | algebra
alone | boundary
alone | euclidean
alone | program arena
alone | frame arena
alone | Unavailable: this page was not served with Document-Policy: js-
alone | profiling.
alone | Unavailable: this build samples on Linux alone.
alone | flatten + pack
alone | browser
alone | display wait
alone | display wait + browser
alone | events + held keys
alone | hi-dpi
alone | js heap
alone | page
alone | page ·
alone | page · browser
alone | program
alone | program ·
alone | program · wait
alone | style + layout + paint
alone | vsync
alone | wait
alone | · browser
alone | · wait
alone | full pixel ratio
rest | 240
state | open
over | Delegations | 0
rest | 60
state | path-over
over | Ronri | 0
rest | 60
state | path-over-domain
move | 1200 120
travel | 1
state | travel-view
travel | 1
state | travel-path
travel | 1
state | travel-path-domain
travel | 1
state | travel-brand
travel | 6
travel | -3
state | travel-chips
press | left
lift | left
move | 508 365
state | object-over
press | left
move | 719 503
state | drag
move | 1200 120
lift | left
move | 508 365
press | right
move | 719 503
state | wheel
key | Escape
lift | right
move | 1200 120
state | drag-over
touch | 508 365
slide | 719 503
state | finger-drag
rest | 60
state | finger-wheel
key | Escape
raise | all
state | finger-lifted
touch | 508 365
slide | 719 503
raise | all
rest | 60
state | finger-built | sliding
tap | undo | 0
key | Home
rest | 480
touch | 600 700 800 700
slide | 500 700 900 700
state | finger-pinch
raise | all
touch | 900 200
slide | 1020 280
raise | all
rest | 60
state | finger-turned
key | Home
rest | 60
pace | 40
touch | 508 365
state | finger-hold
pace | 60
rest | 120
state | finger-held
raise | all
rest | 60
state | finger-picked
tap | apply | 0
state | finger-apply
tap | back | 0
pace | 20
touch | 1200 200
raise | all
pace | 60
state | finger-dropped
key | Home
rest | 60
tap | ? | 0
state | finger-help
tap | KEYS | 0
touch | 1000 780
slide | 1000 600
raise | all
rest | 60
state | finger-help-scrolled
tap | DRAG | 0
tap | ? | 0
click | PGA Visualiser | 0
click | ☰ | 0
touch | 200 700
slide | 200 600
state | finger-menu
raise | all
tap | search | 0
touch | 1300 700
slide | 1200 640
state | finger-field
raise | all
key | Home
rest | 60
click | PGA Visualiser | 0
over | add | 0
rest | 60
state | tip
over | undo | 0
rest | 60
state | tip-off
move | 1200 120
click | ☰ | 0
state | menu
travel | 7
state | travel-menu
click | ☰ | 0
over | ? | 0
state | help-over
pace | 32
click | ? | 0
state | help-fading | sliding
pace | 60
rest | 60
state | help
click | SELECT | 0
state | help-select
click | MENU | 0
state | help-menu
click | PANEL | 0
state | help-panel
click | CAMERA | 0
state | help-camera
click | KEYS | 0
state | help-keys
travel | 13
state | travel-help
click | OPERATIONS | 0
state | help-operations
click | DRAG | 0
over | KEYS | 0
state | tab-over
over | ✕ | 0
rest | 60
state | cross-over
click | ? | 0
pace | 23
click | PGA Visualiser | 0
state | drawer-sliding | sliding
pace | 60
rest | 60
state | drawer
over | search | 0
rest | 60
state | tip-lines
move | 1200 120
travel | 26
state | travel-drawer
click | ground | 0
state | picked
click | ground | 0
tick |  | 1
tick |  | 2
state | picked-two
key | /
travel | -16
state | travel-picks
click | apply | 1
state | picker
key | /
travel | -14
state | travel-picker
click | back | 0
click | ✕ | 0
click | edit | 1
state | edit
key | /
travel | 24
state | travel-edit
click | search | 0
type | point
state | edit-searched
click | select all | 0
state | edit-picked
click | ✕ | 1
click | point | 0
key | Escape
key | Escape
click | ✕ | 0
click | add | 0
state | add
click | m5 | 1
type | MW quay
key | ArrowLeft
state | typed
key | Shift+Home
key | Enter
state | marked
click | COEFFICIENTS | 0
key | /
travel | 14
state | travel-add
click | ✕ | 0
click | add | 0
click | m5 | 1
type | a->b>=
state | joined-typed
click | save | 0
rest | 60
state | joined
click | undo | 0
click | search | 0
type | point
state | search
move | 229 221
rest | 60
state | search-clear
move | 1200 120
click | select all | 0
state | search-picked
click | ✕ | 1
click | point | 0
key | Escape
type | zzz
state | search-none
key | Escape
pace | 20
click | hide | 1
state | hiding
pace | 60
rest | 60
state | hidden
click | show | 0
click | objects | 0
click | apply | 0
state | apply
click | binary | 0
state | apply-two
key | /
travel | -9
state | travel-apply
click | apply | 1
state | applied
click | undo | 0
state | undone
click | apply | 0
click | objects | 0
state | undone-list
click | objects | 0
click | search | 0
type | point
click | select all | 0
click | apply | 0
click | binary | 0
click | apply | 1
click | undo | 0
state | undone-picks
click | apply | 0
click | point | 0
key | Escape
key | Escape
click | view | 0
rest | 60
state | view
travel | 23
state | travel-view-section
tap | 45 | 0
state | finger-number
type | 60
key | Enter
state | finger-typed
tap | 60 | 0
type | 45
key | Enter
key | Escape
click | view | 0
click | diagnostics | 0
rest | 360
state | diagnostics | moving
click | build | 0
click | scenery | 0
click | PLACING AND EMITTING | 0
click | log | 0
rest | 240
state | diagnostics-open | moving
size | 320 844
rest | 60
state | phone-diagnostics | moving
size | 1440 900
rest | 60
click | diagnostics | 0
click | PGA Visualiser | 0
state | shut
size | 497 700
state | width-497
size | 496 700
state | width-496
size | 408 700
state | width-408
size | 407 700
state | width-407
size | 390 844
state | phone-shut
pace | 23
click | ◧ | 0
state | phone-sliding | sliding
pace | 60
rest | 60
state | phone
click | ☰ | 0
state | phone-menu
travel | 9
state | travel-phone
click | ☰ | 0
click | add | 0
click | COEFFICIENTS | 0
touch | 200 780
slide | 200 400
raise | all
rest | 240
state | phone-add
key | Escape
key | Escape
click | objects | 0
click | apply | 0
state | phone-apply
click | apply | 0
click | view | 0
state | phone-view
click | view | 0
click | objects | 0
tick | b | 3
click | ◧ | 0
rest | 60
state | phone-picks
click | apply | 0
rest | 60
state | phone-picker
click | ✕ | 0
click | ? | 0
rest | 60
state | phone-help
click | ? | 0
size | 320 568
click | ◧ | 0
state | small
tick | b | 3
click | ◧ | 0
rest | 60
state | small-picked
click | apply | 0
rest | 60
state | small-picker
click | ✕ | 0
over | redo | 0
rest | 60
state | small-tip
size | 600 800
click | PGA Visualiser | 0
state | sheet
size | 640 480
state | sheet-low
size | 641 480
state | beside-low
click | PGA Visualiser | 0
size | 1440 900
rest | 60
click | ☰ | 0
click | 60 | 0
rest | 240
state | demo
rest | 360
click | ☰ | 0
move | 1200 450
state | demo-over
move | 1200 120
click | PGA Visualiser | 0
state | demo-list
touch | 200 700
slide | 200 600
slide | 200 500
rest | 60
state | finger-scroll
raise | all
rest | 60
state | finger-scrolled
touch | 200 300
slide | 200 700
raise | all
rest | 60
tap | apply | 0
rest | 60
state | finger-tap
tap | apply | 0
key | /
travel | 40
state | travel-list
key | Enter
rest | 60
travel | 3
state | travel-removed
travel | -5
state | travel-back
key | /
type | att
state | demo-search
click | select all | 0
state | demo-picked
key | Escape
key | Escape
click | hide | 0
state | demo-hidden
click | objects | 0
click | apply | 0
click | binary | 0
state | demo-apply
click | apply | 0
click | objects | 0
size | 390 844
rest | 60
state | phone-demo
touch | 200 700
slide | 200 300
raise | all
rest | 120
state | phone-scrolled
size | 560 700
rest | 60
state | sheet-demo
size | 1440 900
rest | 60
state | demo-wide
""".replace(" | ", "\t")
    ## Hold script that both front-ends walk: one act to line, then words it finds, then which of
    ##     several that hold them. `ActAlike` of window's `main.nim` gives acts.
    ##   Lines of `alone` stand first, and speak to comparison alone.
  SCRIPT_FIELDS* = """
rest | 240
click | PGA Visualiser | 0
rest | 60
click | edit | 0
rest | 30
travel | 1
state | tab-after-edit
click | ✕ | 0
rest | 30
travel | 1
state | tab-after-close
click | edit | 0
rest | 30
travel | -1
state | back-after-edit
click | ✕ | 0
rest | 30
travel | -1
state | back-after-close
click | hide | 0
rest | 60
travel | 1
state | tab-after-hide
click | edit | 0
rest | 30
state | hidden-edit
click | save | 0
rest | 60
click | show | 0
rest | 60
click | edit | 0
rest | 30
travel | 3
state | edit-choice
move | 100 625
press | left
lift | left
key | Escape
key | Escape
rest | 30
travel | 1
state | tab-after-escape
over | edit | 0
press | left
move | 1200 120
lift | left
travel | 1
state | tab-after-slide
click | ground | 0
rest | 60
click | ground | 0
rest | 60
travel | 1
state | tab-after-name
click | ground | 0
rest | 60
click | ground | 0
rest | 60
travel | -1
state | back-after-name
click | ground | 0
rest | 60
click | ✕ | 0
rest | 60
travel | 1
state | tab-after-picks
click | ground | 0
rest | 60
click | ✕ | 0
rest | 60
travel | -1
rest | 60
state | back-after-picks
move | 200 800
press | left
lift | left
travel | 1
state | tab-after-beside
click | add | 0
click | save | 0
rest | 30
travel | 1
state | tab-after-save
click | undo | 0
rest | 30
travel | 1
state | tab-after-undo
click | redo | 0
rest | 30
travel | -1
state | back-after-redo
click | undo | 0
click | ? | 0
rest | 60
click | ✕ | 0
rest | 60
travel | -1
rest | 60
state | back-after-help
click | search | 0
travel | 2
key | Enter
rest | 30
state | edit-entered
travel | 1
key | Enter
rest | 30
state | close-entered
travel | 1
state | close-entered-tab
click | view | 0
rest | 60
travel | 1
state | tab-after-view
click | view | 0
rest | 60
click | view | 0
rest | 60
travel | 17
type | 200
key | Enter
state | lens-most
key | Shift+Home
type | 70.123456
travel | -1
rest | 30
state | lens-left
travel | 1
type | 60
key | Escape
rest | 30
state | lens-escaped
travel | 1
travel | -1
key | Backspace
state | lens-empty
key | Enter
state | lens-kept
key | Shift+Home
type | 6-1*2/3.4.5e2e
key | Enter
state | lens-odd
key | Escape
move | 290 861
press | left
move | 333 861
state | lens-dragged
move | 4333 861
move | 4323 861
lift | left
state | lens-dropped
move | 290 861
press | left
lift | left
type | 50
move | 330 861
press | left
lift | left
key | Enter
state | lens-clicked
key | Shift+Home
type | 45
key | Enter
key | Escape
move | 1200 120
click | view | 0
click | add | 0
click | 0 | 3
type | 1000
key | ArrowUp
type | 25
state | cell-stepped
travel | 1
type | -
travel | 1
rest | 30
state | cell-minus
type | -.5
key | ArrowUp
key | Escape
rest | 30
state | cell-escaped
move | 250 520
press | left
lift | left
type | 1e
key | ArrowUp
state | cell-worded
key | Shift+Home
type | 0.123456
key | Enter
type | 7
key | Backspace
travel | 1
state | cell-mended
key | Escape
press | left
move | 337 520
state | cell-dragged
move | 250 520
state | cell-returned
move | 500 520
lift | left
travel | 1
state | tab-after-drag
key | Escape
move | 250 520
press | left
lift | left
type | 2
key | Enter
key | Escape
press | left
lift | left
key | ArrowUp
key | Shift+Home
type | 2
key | Escape
state | cell-kept
press | left
lift | left
type | 1234.56
key | Enter
wheel | 1
rest | 30
state | cell-turned
key | Shift+Home
type | 1e18
key | Enter
wheel | 1
rest | 30
state | cell-still
key | Shift+Home
type | 1234.56
key | Enter
key | Escape
click | PGA Visualiser | 0
rest | 60
click | PGA Visualiser | 0
rest | 60
state | cell-forgotten
move | 1200 120
click | 0.08 | 0
type | 1000
key | ArrowUp
key | ArrowUp
state | size-stepped
key | Shift+Home
type | 0
key | Enter
state | size-least
click | ✕ | 0
click | ground | 0
click | view | 0
rest | 60
travel | 6
key | ArrowUp
state | motor-stepped | sliding
key | ArrowDown
travel | 11
type | 1000
key | ArrowUp
key | ArrowUp
state | distance-stepped | sliding
key | Escape
click | view | 0
rest | 60
click | view | 0
rest | 60
state | view-again | sliding
click | view | 0
click | ground | 0
key | Home
rest | 120
move | 1000 300
press | left
move | 1100 400
rest | 60
state | view-turned
over | axes | 0
rest | 60
state | view-turned-over
move | 1000 700
lift | left
press | right
move | 1100 500
rest | 60
state | view-slid
lift | right
move | 800 500
wheel | 3
rest | 90
state | view-near
wheel | -8
rest | 90
state | view-far
over | axes | 0
rest | 60
press | left
rest | 60
state | tip-held
lift | left
rest | 60
state | tip-hushed
press | left
over | grid | 0
rest | 60
state | tip-slid
lift | left
key | Escape
rest | 60
state | tip-keyed
click | c | 0
rest | 120
move | 1000 300
press | left
move | 1100 400
lift | left
press | right
move | 1000 600
lift | right
wheel | 2
rest | 90
state | point-turned
key | Escape
click | view | 0
rest | 60
move | 200 600
wheel | -2
rest | 90
state | drawer-scrolled
wheel | -30
rest | 90
over | 45 | 0
rest | 60
state | tip-field
press | left
lift | left
rest | 60
state | tip-field-hushed
wheel | 2
rest | 60
state | field-turned
wheel | -3
rest | 60
state | field-turned-back
key | Escape
rest | 60
state | tip-field-escaped
click | view | 0
rest | 60
click | view | 0
rest | 60
click | add | 0
move | 325 393
wheel | -3
rest | 90
key | Escape
rest | 60
state | form-shut
click | apply | 0
rest | 60
click | add | 0
rest | 60
click | save | 0
rest | 60
state | form-saved
move | 325 393
wheel | -9
rest | 90
click | undo | 0
rest | 60
state | row-undone
click | redo | 0
rest | 60
state | row-redone
move | 325 393
wheel | 9
rest | 90
click | apply | 0
rest | 60
click | view | 0
rest | 60
travel | 1
state | tab-round
travel | -1
state | tab-round-back
over | edit | 0
press | middle
lift | middle
travel | 1
state | tab-after-aside
key | /
type | o
click | axes | 0
key | /
key | Backspace
rest | 60
state | search-sought
click | apply | 0
click | unary | 0
click | apply | 1
rest | 30
state | note-operator
""".replace(" | ", "\t")
    ## Hold script of drawer's fields, of what Tab goes on from after press, of turns, slides and
    ##     zooms of view by mouse, and of words beside pointer.
    ##   Stands apart, so walk of it runs beside longest one.
  SCRIPT_TEXTS* = """
rest | 240
click | PGA Visualiser | 0
rest | 60
click | apply | 0
rest | 60
move | 140 202
press | left
lift | left
rest | 60
state | list-open
key | Escape
rest | 60
state | list-escaped
key | End
rest | 60
state | list-last
move | 1200 120
click | apply | 0
rest | 60
click | edit | 0
rest | 60
click | ground | 1
rest | 60
key | Control+a
type | one two.three f-g
move | 80 340
clicks | 2
rest | 60
state | text-word
key | Shift+ArrowLeft
rest | 30
state | text-word-less
move | 130 340
clicks | 2
rest | 60
state | text-word-next
key | Control+Shift+ArrowRight
rest | 30
state | text-word-more
move | 68 340
clicks | 2
rest | 60
state | text-blank
move | 80 340
clicks | 3
rest | 60
state | text-all
move | 200 340
clicks | 2
rest | 60
state | text-word-last
move | 60 340
press | left
rest | 10
move | 100 340
rest | 10
state | text-dragged
move | 100 380
rest | 10
state | text-dragged-below
move | 100 300
rest | 10
state | text-dragged-above
move | 500 400
rest | 10
state | text-dragged-out
lift | left
rest | 60
move | 80 340
press | left
lift | left
rest | 60
move | 160 340
press | left shift
lift | left
rest | 30
state | text-shift-pressed
move | 60 340
press | left shift
lift | left
rest | 60
state | text-shift-pressed-back
key | End
move | 80 340
press | left
type | q
move | 130 340
rest | 10
state | text-typed-held
lift | left
rest | 60
key | Control+a
type | 012345678901234567890123456789
key | Control+a
key | Control+c
key | End
type | abc
key | Control+v
rest | 30
state | text-overfilled
key | Control+z
rest | 30
state | text-overfilled-undone
key | Control+a
type | one two.three f-g
rest | 60
move | 60 340
press | left
move | 100 340
lift | left
rest | 30
move | 75 340
press | right
lift | right
rest | 30
state | text-pressed-inside
move | 150 340
press | right
lift | right
rest | 30
state | text-pressed-aside
move | 80 340
clicks | 2
rest | 60
move | 100 340
press | left
rest | 30
state | text-pressed-held
lift | left
rest | 60
move | 80 340
clicks | 2
rest | 60
move | 60 340
press | middle
lift | middle
rest | 60
state | text-pasted-marked
key | Control+z
rest | 30
state | text-pasted-undone
key | Control+a
key | Control+Delete
key | Control+Backspace
rest | 30
state | text-erased
key | Control+z
rest | 30
state | text-undone
key | Control+z
rest | 30
state | text-undone-typed
key | Control+y
rest | 30
state | text-redone
key | ArrowUp
rest | 30
state | text-up
key | Shift+ArrowDown
rest | 30
state | text-down-marked
key | ArrowDown
type | x
key | Tab
key | Tab
type | 0.5
rest | 30
key | Control+z
rest | 30
state | text-number-undone
key | Control+z
rest | 60
state | text-undone-before
key | Control+y
rest | 30
key | Control+y
rest | 60
state | text-redone-after
move | 300 454
press | right
lift | right
rest | 30
state | text-number-kept
move | 900 200
press | right
lift | right
rest | 60
state | text-number-left
move | 45 454
press | right
lift | right
rest | 60
state | text-number-pressed
key | Escape
rest | 60
state | text-escaped
move | 100 340
clicks | 2
rest | 60
move | 60 340
press | middle
key | Escape
lift | middle
rest | 60
press | left
lift | left
rest | 60
state | text-unpasted
key | Control+a
type | abc
key | Control+a
rest | 30
type | xyz
key | Control+a
rest | 30
key | End
move | 200 340
press | middle
lift | middle
rest | 60
state | text-pasted-remarked
move | 50 340
press | middle
key | End
lift | middle
rest | 60
state | text-pasted-end
key | Control+a
rest | 30
move | 60 340
press | middle
move | 200 340
lift | middle
rest | 60
state | text-pasted-dragged
move | 60 454
press | left
lift | left
rest | 60
key | Escape
rest | 90
press | left
lift | left
rest | 60
key | Shift+ArrowLeft
rest | 30
key | Escape
rest | 60
move | 200 340
press | middle
lift | middle
rest | 60
state | text-pasted-number
move | 60 454
press | left
lift | left
rest | 90
clicks | 2
rest | 60
key | Escape
rest | 60
move | 200 340
press | middle
lift | middle
rest | 60
state | text-pasted-number-whole
key | Control+a
type | one two 7
rest | 30
move | 60 340
clicks | 2
rest | 60
press | middle
lift | middle
rest | 60
state | text-pasted-inside
clicks | 2
rest | 60
press | middle
key | End
lift | middle
rest | 60
state | text-pasted-inside-keyed
key | Control+a
type | 7
key | Control+a
rest | 30
press | middle
move | 60 454
press | left
lift | left
lift | middle
rest | 60
state | text-pasted-elsewhere
key | Escape
rest | 90
move | 60 454
pace | 0
press | middle
lift | middle
pace | 60
rest | 60
state | text-pasted-soon
key | Escape
rest | 90
move | 60 340
clicks | 2
rest | 60
key | Escape
rest | 90
press | middle
move | 100 340
lift | middle
rest | 60
state | text-pasted-unheld
copy | ab\nc\n
key | Control+v
rest | 30
state | text-pasted-lines
move | 60 340
key | Escape
rest | 90
clicks | 2
rest | 60
key | Escape
rest | 90
press | left
rest | 60
move | 100 340
rest | 30
state | text-pressed-unheld
lift | left
rest | 60
key | Escape
rest | 60
key | Escape
rest | 60
click | edit | 0
rest | 60
click | ground | 1
rest | 60
key | Control+a
type | abcdefghijklmnopqrstuvwxyz0123456789ABCDEFGH
rest | 30
state | name-longest
key | Control+z
rest | 30
state | name-undone
key | Control+y
key | Control+a
key | Control+c
key | ArrowRight
key | ArrowLeft
key | Control+v
rest | 30
state | name-pasted-over
key | Control+a
type |   one  two
rest | 30
state | name-blanks
click | save | 0
rest | 60
state | name-blanks-saved
click | edit | 0
rest | 60
click | one two | 1
key | Control+a
key | Delete
rest | 30
state | name-none
key | PageDown
rest | 30
state | name-page-down
key | PageUp
rest | 30
state | name-page-up
key | Escape
rest | 30
state | name-escaped
key | Escape
rest | 60
state | name-shut
key | /
type | abcdefghijklmnopqrstuvwxyz0123456789ABCDEFGHIJ
rest | 60
state | search-longest
key | Control+a
key | Control+x
rest | 30
state | search-cut
key | Control+z
rest | 30
state | search-cut-undone
key | Escape
rest | 30
state | search-shed
key | Control+z
rest | 30
state | search-shed-kept
type | gro
rest | 30
state | search-typed
key | Control+z
rest | 30
state | search-undone
key | PageDown
rest | 30
state | search-page-down
key | Control+a
type | abcdefghijklmnopqrstuvwxyz0123456789ABC
key | Home
rest | 30
state | search-far-start
key | Control+a
rest | 30
state | search-far-all
key | ArrowRight
rest | 30
state | search-far-end
key | Shift+Home
rest | 30
state | search-far-marked
key | End
key | Tab
rest | 30
state | search-far-left
key | Shift+Tab
rest | 30
state | search-far-back
key | Escape
key | Escape
rest | 30
key | /
rest | 60
state | search-emptied
move | 40 221
press | left
lift | left
type | abc def
move | 40 221
clicks | 2
rest | 30
state | search-word
key | Escape
key | /
key | Backspace
rest | 60
state | search-again
move | 228 221
rest | 60
press | left
rest | 30
state | search-clear-held
lift | left
rest | 60
state | search-cleared
move | 1200 120
copy | ground plane: one three o point: two
key | Control+v
rest | 60
state | search-narrowed
key | Control+a
key | Backspace
copy | ground plane: one three o point two three four five
key | Control+v
rest | 60
state | search-narrowed-cut
key | Control+z
key | Control+y
rest | 60
state | search-narrowed-redone
key | Control+a
type | ground plane o point 12345678
key | ArrowLeft
key | ArrowLeft
copy | 0123456
key | Control+v
key | Control+z
rest | 60
state | search-undone-at-end
key | Control+y
rest | 60
state | search-caret-out
key | Control+a
type | 𝐞₄₁₂ x
rest | 60
state | search-equation
key | Control+a
key | Backspace
key | Escape
rest | 60
click | c | 0
click | edit | 0
rest | 60
move | 80 340
press | left
lift | left
key | Control+a
type | one
key | Control+z
rest | 60
state | text-undone-picked
""".replace(" | ", "\t")
    ## Hold script of what is typed into fields of text, and of what mouse marks there.
    ##   It undoes over fields, names object by most letters and by none, and overfills search.
    ##   It pastes into search that has room for text only until its count comes.
    ##   Last state undoes beside picked object, whose outline moves in each frame.
  SCRIPT_SCALED* = """
rest | 240
travel | 1
state | travel-view
travel | 1
state | travel-path
travel | 1
state | travel-brand
travel | 4
state | travel-chips
press | left
lift | left
move | 508 365
press | left
move | 719 503
state | drag
move | 1200 120
lift | left
over | add | 0
rest | 60
state | tip
move | 1200 120
click | ☰ | 0
state | menu
click | ☰ | 0
click | ? | 0
rest | 60
state | help
click | ? | 0
click | PGA Visualiser | 0
rest | 60
click | objects | 0
click | apply | 0
click | view | 0
rest | 60
state | sections
click | view | 0
move | 140 202
press | left
lift | left
key | ArrowDown
rest | 30
state | list
key | Escape
move | 1200 120
click | apply | 0
click | objects | 0
rest | 60
click | search | 0
type | abcdefghijklmnopqrstuvwxyz0123456789ABC
rest | 30
state | search-longest
key | Control+a
rest | 30
state | search-far-all
key | Home
rest | 30
state | search-far-start
key | Escape
key | Escape
rest | 60
click | ground | 0
click | apply | 1
state | picker
click | back | 0
click | edit | 1
state | edit
click | search | 0
type | point
state | edit-searched
key | Escape
key | Escape
size | 390 844
rest | 60
state | phone
size | 1440 900
rest | 60
click | ☰ | 0
click | 60 | 0
click | ☰ | 0
rest | 120
state | demo
""".replace(" | ", "\t")
    ## Hold script for other scales of screen: each kind of box, field and mark once, since both
    ##     sides walk it again at each.
  SCRIPT_LISTS* = """
rest | 240
click | PGA Visualiser | 0
rest | 60
move | 60 60
press | left
lift | left
travel | 1
state | tab-after-beside-opened
travel | -3
move | 60 60
press | left
lift | left
travel | 1
state | tab-after-beside-view
click | hide | 0
key | Tab
key | Enter
key | Tab
state | tick-tabbed
click | undo | 0
click | undo | 0
click | search | 0
travel | 1
key | /
rest | 60
state | search-from-box
key | Escape
click | hide | 0
rest | 60
click | undo | 0
rest | 60
state | hide-undone
move | 241 254
press | left
lift | left
rest | 30
state | corner-pressed
move | 394 62
state | corner-heading
move | 32 257
rest | 60
state | tip-edge
click | ☰ | 0
move | 1425 276
press | left
lift | left
rest | 30
state | corner-menu
move | 25 325
rest | 60
state | tick-over
press | left
rest | 30
state | tick-held
lift | left
rest | 60
state | tick-on-over
press | left
rest | 30
state | tick-on-held
lift | left
rest | 30
click | search | 0
type | 0.5
key | Control+a
key | Control+v
rest | 30
state | pasted-nothing
key | Control+z
rest | 30
state | pasted-nothing-undone
key | End
key | Control+x
rest | 30
state | cut-unmarked
key | Escape
key | Escape
click | add | 0
rest | 60
click | delete | 0
rest | 60
key | PageUp
rest | 90
state | panel-paged-gone
click | undo | 0
rest | 60
click | objects | 0
click | apply | 0
click | view | 0
rest | 60
key | End
rest | 90
click | PGA Visualiser | 0
rest | 60
key | /
rest | 60
state | search-reopened
type | x
click | objects | 0
key | /
key | Control+z
rest | 30
state | search-folded
key | Escape
key | Escape
click | view | 0
click | 𝐦⊖ | 0
key | End
key | Enter
click | unary | 0
rest | 60
state | arity-same
click | view | 0
rest | 60
click | delete | 0
move | 200 700
wheel | -3
rest | 90
click | undo | 0
rest | 60
state | row-back-under
click | objects | 0
click | objects | 0
rest | 60
state | objects-reopened
click | view | 0
click | apply | 0
rest | 60
move | 376 222
press | left
lift | left
rest | 60
state | search-end
type | 42
click | add | 0
rest | 60
click | save | 0
rest | 60
travel | 1
state | tab-after-save-sought
click | ✕ | 0
rest | 60
click | apply | 0
click | binary | 0
rest | 60
move | 140 202
press | left
rest | 30
state | list-pressed
lift | left
key | PageDown
rest | 30
state | list-paged
key | Home
key | ArrowDown
rest | 30
state | list-moved
key | Escape
rest | 60
state | list-left
travel | 1
state | tab-after-list-left
move | 140 202
press | left
lift | left
key | ArrowDown
key | ArrowUp
key | Enter
rest | 60
state | list-kept
travel | 1
key | Alt+ArrowDown
key | End
rest | 30
state | list-alted
type | c
rest | 30
state | list-lettered
key | Enter
rest | 60
state | list-lettered-taken
key | F4
key | ArrowUp
key | Alt+ArrowUp
rest | 60
state | list-shut-alted
move | 1200 120
click | view | 0
rest | 60
key | End
rest | 120
state | panel-ended
key | PageUp
rest | 120
state | panel-paged
click | view | 0
rest | 60
click | edit | 1
rest | 60
click | 0.08 | 0
key | Control+a
type | x
rest | 60
state | number-refused
type | 0.2
key | Control+a
type | xx
key | Control+z
rest | 60
state | number-refused-undone
copy | 1,000
key | Control+a
key | Control+v
rest | 60
state | number-pasted-part
copy | abc
key | Control+a
key | Control+v
rest | 60
state | number-pasted-none
key | Escape
key | Escape
key | Escape
click | ground | 0
rest | 60
key | Escape
key | Escape
rest | 240
state | gone-before
click | delete | 1
rest | 240
state | gone
""".replace(" | ", "\t")
    ## Hold script of lists that fields open, by press, by keys and by letters, and of keys that
    ##     scroll panel after press in it.
    ##   Last two states take away object that `apply` previews: view stays where it is.
  SCRIPT_MARKS* = """
rest | 240
click | PGA Visualiser | 0
rest | 60
move | 40 287
press | left
move | 90 287
state | marks-held
lift | left
rest | 30
state | marks-value
move | 90 348
press | left
move | 50 287
lift | left
rest | 30
state | marks-upward
click | hide | 0
rest | 60
state | marks-beside-button
click | show | 0
move | 60 287
clicks | 2
rest | 30
state | marks-word
clicks | 3
rest | 30
state | marks-text
move | 90 348
press | left shift
lift | left
rest | 30
state | marks-stretched
move | 64 265
press | left
move | 300 265
lift | left
rest | 30
state | marks-name
move | 200 560
press | left
lift | left
rest | 30
state | marks-dropped
move | 300 310
press | left
move | 300 470
lift | left
rest | 30
state | marks-beside-lines
move | 138 470
press | left
move | 300 470
lift | left
rest | 30
state | marks-from-half
click | view | 0
rest | 60
key | Control+a
rest | 30
state | marks-all
key | Control+c
click | search | 0
rest | 60
key | Control+v
rest | 30
state | marks-pasted
key | Control+a
key | Backspace
rest | 60
click | ? | 0
rest | 60
move | 1000 595
press | left
move | 1250 720
lift | left
rest | 30
state | marks-help
click | objects | 0
rest | 60
click | objects | 0
rest | 60
state | marks-help-kept
click | edit | 0
rest | 60
click | apply | 0
rest | 60
key | Control+a
rest | 30
state | marks-all-open
click | ☰ | 0
click | 60 | 0
rest | 240
click | ☰ | 0
click | ? | 0
rest | 60
move | 90 424
press | left
move | 90 899
rest | 600
state | marks-foot
lift | left
rest | 30
move | 90 700
press | left
move | 90 63
rest | 600
lift | left
rest | 30
state | marks-top
""".replace(" | ", "\t")
    ## Hold script of text that mouse marks outside fields, and of its copy.
    ##   Log of each state holds what copy would take. Last two states scroll list to either end,
    ##       since drag under way stands at another pixel by when its frames fall.
  SCRIPT_MARKS_KEPT* = """
rest | 240
click | PGA Visualiser | 0
rest | 60
move | 64 287
press | left
move | 20 326
lift | left
rest | 30
state | marks-to-next-text
move | 90 348
clicks | 2
rest | 60
key | Control+a
rest | 30
click | ? | 0
rest | 60
state | marks-all-then-help
move | 90 287
press | left shift
lift | left
rest | 30
state | marks-all-stretched
move | 881 580
press | left
move | 940 580
lift | left
rest | 30
state | marks-in-tab
click | SELECT | 0
rest | 60
state | marks-tab-changed
size | 1440 480
rest | 60
click | CAMERA | 0
rest | 60
move | 1320 200
clicks | 2
rest | 30
state | marks-help-low
move | 1423 200
press | left
lift | left
rest | 30
state | marks-bar-pressed
click | ✕ | 0
size | 1440 900
rest | 60
click | edit | 1
rest | 60
move | 75 685
clicks | 1
rest | 30
key | Control+a
type | 12345
rest | 30
click | save | 0
rest | 60
move | 90 348
press | left
move | 390 348
lift | left
rest | 30
state | marks-text-long
click | undo | 0
rest | 60
state | marks-text-shorter
click | edit | 0
rest | 60
click | ground | 1
rest | 60
key | Control+a
key | Backspace
rest | 30
click | save | 0
rest | 60
move | 60 265
press | left
move | 300 348
lift | left
rest | 30
state | marks-nameless
move | 350 265
click | delete | 0
rest | 60
click | delete | 0
rest | 60
click | delete | 0
rest | 60
click | delete | 0
rest | 60
click | delete | 0
rest | 60
move | 40 215
clicks | 2
rest | 30
state | marks-note
click | undo | 0
rest | 60
state | marks-note-gone
move | 64 265
clicks | 2
rest | 30
click | add | 0
rest | 60
move | 41 265
state | marks-row-moved
click | ☰ | 0
click | 60 | 0
rest | 240
click | edit | 0
rest | 60
move | 120 270
clicks | 1
rest | 30
key | Control+a
key | Backspace
rest | 30
click | save | 0
rest | 60
move | 330 200
press | left
lift | left
key | Control+a
rest | 30
move | 90 300
press | left
move | 90 899
rest | 600
lift | left
rest | 30
key | Control+a
rest | 30
state | marks-nameless-far
click | add | 0
rest | 60
move | 200 600
wheel | -60
rest | 120
key | Control+a
rest | 30
state | marks-new-far
wheel | 60
rest | 120
click | ✕ | 0
rest | 60
move | 200 600
wheel | -60
rest | 120
move | 259 789
clicks | 1
rest | 120
wheel | 60
rest | 120
key | Control+a
rest | 30
state | marks-form-far
""".replace(" | ", "\t")
    ## Hold script of what becomes of marks as texts under them change, go, come or stand far away.
    ##   Places of pointer name texts of five objects that page opens with.
  SCRIPT_HELD* = """
rest | 240
click | PGA Visualiser | 0
rest | 60
click | search | 0
rest | 30
travel | -1
rest | 30
state | heading-ringed
size | 1440 480
rest | 60
key | End
rest | 120
state | heading-ringed-scrolled
key | ArrowUp
rest | 120
state | panel-end-left
key | End
rest | 120
move | 300 131
rest | 60
state | pinned-ground
press | left
lift | left
rest | 30
key | PageUp
rest | 120
state | pinned-ground-paged
key | End
rest | 120
move | 300 80
rest | 60
state | pinned-heading
size | 1440 900
rest | 60
click | ☰ | 0
click | 60 | 0
rest | 240
click | search | 0
rest | 30
travel | 3
rest | 30
state | row-held
key | PageDown
rest | 120
key | PageDown
rest | 120
state | row-held-far
key | ArrowUp
rest | 120
state | row-held-far-moved
key | Enter
rest | 60
state | row-held-pressed
key | End
rest | 240
state | row-held-end
travel | 2
rest | 60
state | row-held-tab
key | End
rest | 240
travel | -3
rest | 60
state | row-held-back
key | End
rest | 240
key | Home
rest | 240
state | row-held-home
click | PGA Visualiser | 0
rest | 60
travel | 1
key | Control+a
rest | 30
state | marks-drawer-shut
""".replace(" | ", "\t")
    ## Hold script of panel that keyboard scrolls: ring of heading at its edge, step back from its
    ##     end, what lies under pinned search, and row that holds keyboard far out of view.
    ##   Last state marks everything with drawer shut, whose list keeps its rows and shows none.
  WALKS_ALIKE*: array[9, WalkAlike] = [
    ("whole", "1", SCRIPT_ALIKE), ("fields", "1", SCRIPT_FIELDS),
    ("texts", "1", SCRIPT_TEXTS), ("lists", "1", SCRIPT_LISTS), ("marks", "1", SCRIPT_MARKS),
    ("marks_kept", "1", SCRIPT_MARKS_KEPT), ("held", "1", SCRIPT_HELD),
    ("scale_1.25", "1.25", SCRIPT_SCALED), ("scale_1.5", "1.5", SCRIPT_SCALED),
  ]
    ## Name each walk, its scale of screen as person sets it in system, and script of both sides.
    ##   Last two leave fractions of pixel, so length that one side rounds otherwise shows there.
    ##     Scale 2 leaves half ones alone, and those stand at 1.5 too.


func wordsAlone*(script: string): seq[string] =
  ## Read words that script says one front-end alone shows.
  for line in script.splitLines:
    let cells = line.split('\t')
    if cells[0] == MARK_ALONE: result.add cells[1]


func states*(script: string): seq[tuple[name: string, is_moving: bool]] =
  ## Read each state that script names, and whether its figures move from run to run.
  for line in script.splitLines:
    let cells = line.split('\t')
    if cells[0] == "state": result.add (cells[1], cells.len > 2 and cells[2] == "moving")


const KINDS_LISTED = {Kind.Entry, Kind.Field, Kind.List}
  ## Name kinds of line that tell of list that stands open.


func isOn(one, box: Drawn): bool =
  ## Tell whether middle of `one` stands on `box`.
  let (x, y) = (one.x + 0.5 * one.width, one.y + 0.5 * one.height)
  x >= box.x and x < box.x + box.width and y >= box.y and y < box.y + box.height


func compareListed(page, window: seq[Drawn]): seq[string] =
  ## Compare entries of list that stands open, and what its field shows, by rank of each entry.
  ##   Browser draws its list itself. So page names its entries, but neither where they stand, nor
  ##     which one is lit, nor which one field shows once key moved there; pictures hold those.
  func words(text: string): string = text.splitWhitespace.join(" ")
    ## Run blanks together, as both draw them.
  let
    (offered, lists) = (page.filterIt(it.kind == Kind.Entry), window.filterIt(it.kind == Kind.List))
    opened = [offered.len > 0, lists.len > 0]
  if opened == [true, false]: return @["list stands open on page alone"]
  if opened == [false, true]: return @["list stands open on window alone"]
  if opened == [false, false]: return
  if lists[0].cells[1].parseInt != offered.len:
    result.add &"list: window's holds {lists[0].cells[1]} entries for {offered.len}"
  func entryNamed(rank: int): string =
    ## Read words of entry of page; empty where it has none of that rank.
    if rank in 0..offered.high: offered[rank].cells[1].words else: ""
  for one in window:
    case one.kind
    of Kind.Entry:
      let rank = one.cells[0].parseInt
      if one.cells[1].words != rank.entryNamed:
        result.add &"entry {rank} of list: window's words `{one.cells[1]}` for `{rank.entryNamed}`"
    of Kind.Field:
      let
        rank = one.cells[0].parseInt
        texts = window.filterIt(it.kind == Kind.Text and it.isOn(one)).mapIt(it.cells[3].words)
      if texts != @[rank.entryNamed]:
        result.add &"field of list: window shows {texts} for `{rank.entryNamed}`"
    else: discard


func compareMarked(page, window: seq[Drawn]; is_moving: bool): seq[string] =
  ## Compare what mouse marked outside fields, as copy of it has it.
  let texts = [page, window].mapIt(
    it.filterIt(it.kind == Kind.Marked).mapIt(
      if is_moving: it.cells[0].masked else: it.cells[0]
    ).join
  )
  if texts[0] != texts[1]: result.add &"marked `{texts[1]}` for `{texts[0]}`"


func withoutListed(drawn, window: seq[Drawn]): seq[Drawn] =
  ## Leave out lines of open list, and what is written on it and on its field; see `compareListed`.
  ##   Marked text goes too, since `compareMarked` holds it.
  let boxes = window.filterIt(it.kind in {Kind.Field, Kind.List})  # Window alone can tell where.
  for one in drawn:
    if one.kind in KINDS_LISTED + {Kind.Marked}: continue
    if one.kind == Kind.Text and boxes.anyIt(one.isOn(it)): continue
    result.add one


func compareState*(
  page, window: string; is_moving: bool; alone: seq[string]
): seq[string] =
  ## Compare logs of one state, by place where frame is still, and row by row where figures move.
  let
    (page_whole, window_whole) = (page.toDrawn, window.toDrawn)
    page_drawn = page_whole.withoutListed(window_whole)
    window_drawn = window_whole.withoutListed(window_whole)
  result = compareListed(page_whole, window_whole)
  result.add compareMarked(page_whole, window_whole, is_moving)
  result.add:
    if is_moving:
      compareRows(page_drawn, window_drawn, alone) & compareSaid(page_drawn, window_drawn, alone)
    else: compare(page_drawn, window_drawn)
  result.add findingsUnnamed(page_drawn, "page") & findingsUnnamed(window_drawn, "window")
