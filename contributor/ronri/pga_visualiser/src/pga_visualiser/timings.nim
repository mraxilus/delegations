## Measure what each side of algebra boundary cost this frame.
##
## Panel could say what each *stage* of frame cost.
## It could not say how much went on geometric algebra against turning its answers into triangles.
## That is question project exists to ask.
##   `tessellate` resolves every place through algebra and emits afterwards.
##     See `mesh.RibbonPiece`.
##     So there is seam with two sides to bracket.
##   `Placing` is working out where things are; `Emitting` is turning places into vertices.
##   Emitting is pure by construction: reached through `mesh`, which imports `euclid` alone.
##   Placing is dominated by algebra but not free of Euclidean arithmetic.
##     Lattice line's across-vector is one cross product.
##     Each piece's two fade colours are scalar work.
##     Both charged here.
##     Saying so beats claiming purity loop lacks.
## Clock is chosen at compile time, not installed at run time.
##   Two builds share no clock, and proc variable would put indirect call in every bracket.
## Also carries few figures that cannot be measured inside one frame; see `FrameRecord`.
##
## Names each stage of frame too (`Stage`), which `tallier` times and counts for window's panel.
##   Import of `tallier` is justified by what it reaches: it counts copies that no line here can.
##     It is folder `curator/tallier` of this repository, pinned by `atlas.lock`.
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.

{.experimental: "strictFuncs".}

import std/[algorithm, macros, options]

import tallier

when defined(js):
  proc nowMilliseconds*(): float {.sideEffect, importjs: "performance.now()".}
    ## Read page's monotonic clock, in milliseconds.
else:
  import std/monotimes
  proc nowMilliseconds*(): float =
    ## Read process's monotonic clock, in milliseconds.
    float(getMonoTime().ticks) / 1_000_000.0


const  #  Fix floor and fast mark of frame rate, and spans of history and exceedance.
  RATE_FRAME_LEAST* = 120.0
    ## Hold least workable frame rate, per second, as Architect sets it (repository issue 346).
    ##   Floor rather than goal: goal is as fast as machine allows, and nothing is held to it.
    ##   Scripted run steps its clock at it, and both frame-time plots floor their range at it.
  RATE_FRAME_FAST* = 2.0 * RATE_FRAME_LEAST
    ## Name frame twice as fast as floor, fastest mark exceedance curve draws.
    ##   Nothing is held to it; frame under it wears fast band.
  SECONDS_HISTORY = 4.0
    ## Span each front-end's frame-time plot holds, long enough to see stutter land and scroll off.
  FRAMES_HISTORY* = int(SECONDS_HISTORY * RATE_FRAME_LEAST)
    ## Bound how many recent frame times each front-end's plot keeps: `SECONDS_HISTORY` at floor.
    ##   Machine faster than floor fills it in less time.
  SECONDS_EXCEEDANCE = 17.0
    ## Set span page's exceedance curve summarises, in seconds.
    ##   Long enough to hold stall.
    ##   Short enough that one ages out again rather than flattening curve for minute.
  FRAMES_EXCEEDANCE* = int(SECONDS_EXCEEDANCE * RATE_FRAME_LEAST)
    ## Bound how many recent frames exceedance curve summarises: `SECONDS_EXCEEDANCE` at floor.
  SHARE_STAGE_NAMED* = 0.1
    ## Name stage beside slowest frame only where it holds this share of program's own part, or more.
    ##   Smaller ones add to that part unnamed, so line stays short where one stage holds most.
  MILLISECONDS_READING* = 200.0
    ## Span that short mean of row covers, and span between two refreshes of it.
    ##   Long enough that digits hold still, short enough that stall shows while it happens.



#[ Type Definitions ]#

type  #  Define stage of frame, side of boundary, and record frame carries to next one.
  Stage* {.pure.} = enum  ## Define each stage of frame, in order panel lists them.
    Build,  ## Turn scene into vertices, from ease of camera to last object.
    Camera,  ## Ease camera, and read its reach, extent and aim.
    Place,  ## Place every object through algebra.
    Furniture,  ## Emit scenery.
    Grid, Axes,
    Scene,  ## Emit objects of scene.
    Points, Lines, Planes, Sky,
    Preview,  ## Emit staged edit and preview of drag.
    Selected,  ## Emit picked objects, drawn again over cleared depth.
    Matrix,  ## Build transform from world to clip space.
    Hover,  ## Pick under cursor, and carry drag.
    Upload,  ## Pass vertices to GPU, and issue its draws.
    Overlay,  ## Draw markers, menu of picks, wheel and ruler.
    Ui,  ## Lay panels out, and draw them.
    Events,  ## Answer events since last frame, and carry held keys.
    Swap  ## Swap buffers, which waits on display and GPU.

  Side* {.pure.} = enum  ## Define which side of boundary stretch of work sat on.
    Placing,  ## Mark working out where geometry is: algebra, and little that rides along.
    Emitting  ## Mark turning places into vertices: `mesh`, which cannot reach algebra.

  FrameRecord* = object
    ## Define what frame measured that *next* frame reports.
    ##   Only for work outside frame's own build.
    ##   On browser, hover picking runs from event handlers.
    ##     So no bracket inside `nimBuildFrame` sees it; measured where it happens.
    ms_hover_pick*: float  ## Measure what picking under cursor cost since last frame.



#[ Frame State ]#

var TALLY_FRAME*: Tally[Stage]
  ## Hold what each stage of last frames took, while somebody reads it.
  ##   Module state for reason `SPENT_SIDE` gives: stages lie across modules, and signatures of
  ##       their procs describe drawing.
  ##   Stopped, each bracket asks one flag. Front-end starts it as its panel opens.


var  #  Hold cost of each side, and records of this frame and last.
  SPENT_SIDE: array[Side, float]
    ## Accumulate what each side has cost since `openFrameTimings`.
    ##   Module state because that is what instrumentation is.
    ##   Signatures of tessellation procs describe drawing.
    ##     Threading accumulator through every one of them would put measurement into them.

  RECORDS_FRAME: array[2, FrameRecord]
    ## Hold this frame's record and last frame's, turned over per frame.
  INDEX_RECORD_CURRENT = 0  ## Locate record this frame writes.

func parent*(stage: Stage): Option[Stage] =
  ## Name stage that holds this one, none for each stage that stands alone in frame.
  ##   Stages that stand alone, and what none of them holds, add up to frame.
  case stage
  of Stage.Camera, Stage.Place, Stage.Furniture, Stage.Scene, Stage.Matrix: some(Stage.Build)
  of Stage.Grid, Stage.Axes: some(Stage.Furniture)
  of Stage.Points, Stage.Lines, Stage.Planes, Stage.Sky, Stage.Preview, Stage.Selected:
    some(Stage.Scene)
  of Stage.Build, Stage.Hover, Stage.Upload, Stage.Overlay, Stage.Ui, Stage.Events, Stage.Swap:
    none(Stage)


func isHolding*(stage: Stage): bool =
  ## Tell whether stage holds others, so its row folds them.
  for other in Stage:
    if other.parent == some(stage): return true
  false


func isOwn*(stage: Stage): bool = stage.parent.isNone and stage != Stage.Swap
  ## Tell whether stage is one part of program's own share of frame.
  ##   `Swap` waits on display, and stage that another holds stands in that one's time.


func millisecondsOwn*(milliseconds: array[Stage, float]): float =
  ## Sum what program itself took of one frame, whose stages took these times.
  for stage in Stage:
    if stage.isOwn: result += milliseconds[stage]


func stagesNamed*(milliseconds: array[Stage, float]): seq[Stage] =
  ## List stages that line of slowest frame names, largest first.
  ##   Share is of program's own part: long wait for display would else hide each stage.
  let floor_named = SHARE_STAGE_NAMED * milliseconds.millisecondsOwn
  for stage in Stage:
    if stage.isOwn and milliseconds[stage] > 0.0 and milliseconds[stage] >= floor_named:
      result.add stage
  result.sort(func(a, b: Stage): int = cmp(milliseconds[b], milliseconds[a]))


func modules*(stage: Stage): cstring =
  ## Name modules of window that stage runs in, as page names its own in each row.
  ##   Names of code, and no words of table; stage that only holds others names none.
  ##   Kinds of scene share modules of `Place`, so they name none either.
  case stage
  of Stage.Camera: "camera, framing"
  of Stage.Place: "tessellate"
  of Stage.Matrix: "camera"
  of Stage.Hover: "picking, interaction"
  of Stage.Upload: "renderer, OpenGL"
  of Stage.Overlay: "marker, gui"
  of Stage.Ui: "panel, Dear ImGui"
  of Stage.Events: "main, interaction"
  of Stage.Swap: "SDL3"
  else: ""


func depth*(stage: Stage): int =
  ## Count stages that hold this one.
  var above = stage.parent
  while above.isSome:
    inc result
    above = above.get.parent


proc turnTo*(open: var Option[Stage], stage: Option[Stage]) =
  ## Close stage of objects that is open, and open this one, where they differ.
  ##   Walk over objects calls it for each one, and with none after last one.
  ##   So clock is read where kind changes, and never for each object: 5,038 reads of it cost
  ##       page 5 ms (repository issue 743).
  ##   Object that keeps stage open counts as one more call of it, so calls are objects.
  ##   Walk asks tally once, before its first object, whether to call this at all.
  ##     Build with no optimiser else spends 300 instructions on each object that nobody reads.
  if open == stage:
    if stage.isSome: TALLY_FRAME.count(stage.get)
    return
  if open.isSome: TALLY_FRAME.leave(open.get)
  if stage.isSome: TALLY_FRAME.enter(stage.get)
  open = stage


func framesRecent*(times: openArray[float]): int =
  ## Count newest of `times`, oldest first, that fill `MILLISECONDS_READING`, and one at least.
  ##   Counted in durations of frames, never assumed from rate: labouring phone fills it in two.
  var spanned = 0.0
  for position in countdown(times.high, 0):
    spanned += times[position]
    inc result
    if spanned >= MILLISECONDS_READING: return
  result = max(result, 1)


proc framesRecent*(): int =
  ## Count newest frames of tally that fill `MILLISECONDS_READING`, and one at least.
  var times: array[FRAMES_HISTORY, float]
  let count = TALLY_FRAME.times(Unit.Frame, times)
  framesRecent(times.toOpenArray(0, count - 1))


proc openFrameTimings*() =
  ## Begin frame: forget both sides' totals, and turn record pair over.
  ##   Same two-frame lifetime draw scratch has (`arena.ArenasFrame`).
  ##   Incoming record is cleared on way *in*, so last frame's stays readable until this
  ##   frame replaces it.
  for side in Side: SPENT_SIDE[side] = 0.0
  INDEX_RECORD_CURRENT = 1 - INDEX_RECORD_CURRENT
  RECORDS_FRAME[INDEX_RECORD_CURRENT] = FrameRecord()


var IS_TALLYING = false
  ## Say whether anyone reads per-side and per-kind breakdowns this frame.
  ##   Instrumentation this fine must be switchable, because it runs per object.
  ##     `timed` brackets both halves of *one object*: two clock reads per object per frame.
  ##       They are paid for rows nothing displays, unless gated (Art. VII.4).
  ##   *Counts* are not gated: increment each, true whether or not anyone watches.
  ##   Defaults off, for window: it shows no row of either side, so it reads no clock for them.

proc setTallying*(is_wanted: bool) =
  ## Say whether per-side and per-kind breakdowns are being read.
  ##   Call once per frame, before `openFrameTimings`; see `IS_TALLYING`.
  IS_TALLYING = is_wanted


proc isTallying*(): bool = IS_TALLYING
  ## Report whether fine breakdowns are gathered this frame.


func statementLeaving(body: NimNode, loops: int, labels: seq[string]): NimNode {.compileTime.} =
  ## Find statement that leaves `body` before its end, or empty node where none does.
  ##   `return` always leaves.
  ##   `break` and `continue` leave unless loop or block inside `body` catches them.
  ##     `loops` counts loops entered so far, `labels` names blocks.
  ##     Unnamed block enters as empty name: it catches bare `break`, never named one.
  ##   Routine declared inside is scope of its own: its `return` leaves it, not `body`.
  case body.kind
  of nnkReturnStmt:
    return body
  of nnkBreakStmt:
    let is_caught =
      if body[0].kind == nnkEmpty: loops > 0 or labels.len > 0
      else: body[0].strVal in labels
    return (if is_caught: newEmptyNode() else: body)
  of nnkContinueStmt:
    return (if loops > 0: newEmptyNode() else: body)
  of RoutineNodes:
    return newEmptyNode()
  else:
    discard
  let loops_inner = loops + ord(body.kind in {nnkForStmt, nnkWhileStmt})
  var labels_inner = labels
  if body.kind in {nnkBlockStmt, nnkBlockExpr}:
    labels_inner.add(if body[0].kind == nnkEmpty: "" else: body[0].strVal)
  for child in body:
    let leaving = statementLeaving(child, loops_inner, labels_inner)
    if leaving.kind != nnkEmpty: return leaving
  newEmptyNode()


macro refuseLeaving(body: untyped): untyped =
  ## Fail build where `body` of `timed` leaves before its end; expand to nothing otherwise.
  ##   Leaving skips closing clock read: stretch is never charged, and nothing says so.
  let leaving = statementLeaving(body, 0, @[])
  if leaving.kind != nnkEmpty:
    error("Leave timed stretch only at its end, or its time is never charged; got `" &
      leaving.repr & "` in `timed`.", leaving)
  newStmtList()


template timed*(side: Side, body: untyped) =
  ## Charge whatever `body` does to one side of boundary.
  ##   Never nest two: inner stretch would be counted by both, undetectably.
  ##     Call sites bracket disjoint halves of one proc.
  ##   Never leave before end: build refuses `return` (`refuseLeaving`).
  ##     It refuses `break` or `continue` too, where no loop or block inside catches it.
  ##     Closing clock read is last statement, so stretch that leaves is never charged.
  ##   Body runs either way; only two clock reads are skipped.
  ##     One body with guarded pair, not two branches, so measured and unmeasured paths
  ##     cannot differ.
  refuseLeaving(body)
  let ms_entered_timed = (if IS_TALLYING: nowMilliseconds() else: 0.0)
  body
  if IS_TALLYING: SPENT_SIDE[side] += nowMilliseconds() - ms_entered_timed


proc spentOn*(side: Side): float = SPENT_SIDE[side]
  ## Report what one side has cost this frame, in milliseconds.


proc recordThisFrame*(): var FrameRecord = RECORDS_FRAME[INDEX_RECORD_CURRENT]
  ## Reach record this frame is writing.

proc recordLastFrame*(): FrameRecord = RECORDS_FRAME[1-INDEX_RECORD_CURRENT]
  ## Read what previous frame measured.
  ##   Anything happening between frames is reported from here.
