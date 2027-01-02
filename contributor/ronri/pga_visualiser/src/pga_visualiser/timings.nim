## Name each stage of frame, and each side of algebra boundary, for panel of either front-end.
##
## `tallier` times each stage, counts what it copies, and keeps last readings.
##   This module holds names alone, order that panels list them in, and spans both panels share.
##   Import of `tallier` is justified by what it reaches: it counts copies that no line here can.
##     It is folder `contributor/common/tallier` of this repository, pinned by `atlas.lock`.
##
## Stages say where frame went; they cannot say how much went on geometric algebra against turning
##     its answers into triangles, which is question project exists to ask.
##   So `Side` cuts same time second way, in tally of its own.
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
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.

{.experimental: "strictFuncs".}

import std/[algorithm, options]

import tallier
import ./wording

when defined(js):
  proc nowMilliseconds*(): float {.sideEffect, importjs: "performance.now()".}
    ## Read page's monotonic clock, in milliseconds.
else:
  import std/monotimes
  proc nowMilliseconds*(): float =
    ## Read process's monotonic clock, in milliseconds.
    float(getMonoTime().ticks) / 1_000_000.0


const  #  Fix floor and fast line of frame rate, and spans that panels show.
  RATE_FRAME_LEAST* = 120.0
    ## Hold least workable frame rate, per second, as Architect sets it (repository issue 346).
    ##   Floor rather than goal: goal is as fast as machine allows, and nothing is held to it.
    ##   Scripted run steps its clock at it, and both frame-time plots floor their range at it.
  RATE_FRAME_FAST* = 2.0 * RATE_FRAME_LEAST
    ## Name frame twice as fast as floor, fastest reference line of exceedance curve.
    ##   Nothing is held to it; frame under it wears fast band.
  SECONDS_HISTORY = 4.0
    ## Span each front-end's frame-time plot holds, long enough to see stutter land and scroll off.
  FRAMES_HISTORY* = int(SECONDS_HISTORY * RATE_FRAME_LEAST)
    ## Bound how many recent frame times each front-end's plot keeps: `SECONDS_HISTORY` at floor.
    ##   Machine faster than floor fills it in less time.
  SHARE_STAGE_NAMED* = 0.1
    ## Name stage beside slowest frame only where it holds this share of program's part, or more.
    ##   Smaller ones add to that part unnamed, so line stays short where one stage holds most.
  MILLISECONDS_READING* = 200.0
    ## Span that short mean of row covers, and span between two refreshes of it.
    ##   Long enough that digits hold still, short enough that stall shows while it happens.



#[ Type Definitions ]#

type  #  Define stage of frame, and side of boundary.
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
    Flatten,  ## Copy records into arrays that page uploads.
    Hover,  ## Pick under cursor, and carry drag.
    Upload,  ## Pass vertices to GPU, and issue its draws.
    Overlay,  ## Draw outlines, menu of picks, wheel and ruler.
    Ui,  ## Lay panels out, and draw them.
    Events,  ## Answer events since last frame, and carry held keys.
    Swap  ## Swap buffers, which waits on display and GPU.

  Side* {.pure.} = enum  ## Define which side of boundary stretch of work sat on.
    Placing,  ## Mark working out where geometry is: algebra, and little that rides along.
    Emitting  ## Mark turning places into vertices: `mesh`, which cannot reach algebra.

  Act* {.pure.} = enum  ## Define each act of person that panel times whole, in order it lists them.
    Load,  ## Read scene from file, or build one of demos.
    Edit,  ## Change scene by one step that undo can take back.
    Undo,  ## Step timeline either way.
    Save,  ## Write scene out.
    List  ## Open list of objects, which lays every row out once.


const  #  Hold stages that each front-end can run, which its panel lists.
  STAGES_PAGE* = {Stage.Build..Stage.Ui}
    ## Hold stages of page. Browser answers events and swaps buffers outside every script here.
  STAGES_WINDOW* = {Stage.low..Stage.high} - {Stage.Flatten}
    ## Hold stages of window. GPU takes records as `mesh` lays them, so nothing is flattened.



#[ Frame State ]#

var  #  Hold what each stage of last frames took, and each side, while somebody reads it.
  TALLY_FRAME*: Tally[Stage]
    ## Hold each stage of last frames.
    ##   Module state because that is what instrumentation is.
    ##     Stages lie across modules, and signatures of their procs describe drawing.
    ##   Stopped, each bracket asks one flag. Front-end starts it as its panel opens.
  TALLY_SIDE*: Tally[Side]
    ## Hold each side of boundary, in tally of its own, since its cut crosses stages.
    ##   It brackets both halves of each object: 4 reads of clock for each object of 5,038.
    ##     So each front-end starts it only while its branch of panel stands open.
  TALLY_ACT*: Tally[Act]
    ## Hold each act, in tally of its own, since act spans frames that tally above cuts.
    ##   Front-end starts it with that one, as its panel opens.
  MILLISECONDS_ACT*: array[Act, Option[float]]
    ## Hold what newest act of each kind took since that start, for row of panel; none when shut.
    ##   Read once as each act ends: form of reading costs page 0.2 ms, and row is drawn on.
  OPENINGS_ACT: array[Act, Option[Opening]]
    ## Hold number of act of each kind that runs now, by which that one alone closes.


func parent*(stage: Stage): Option[Stage] =
  ## Name stage that holds this one, none for each stage that stands alone in frame.
  ##   Stages that stand alone, and what none of them holds, add up to frame.
  case stage
  of Stage.Camera, Stage.Place, Stage.Furniture, Stage.Scene, Stage.Matrix, Stage.Flatten:
    some(Stage.Build)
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
  ## Add up what program itself took of one frame, whose stages took these times.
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


func wordingSlowest*(stage: Stage): Option[Wording] =
  ## Name short words that stage wears beside slowest frame, none where its row's own are short.
  case stage
  of Stage.Build: some(NameSlowestBuild)
  of Stage.Hover: some(NameSlowestHover)
  of Stage.Upload: some(NameSlowestUpload)
  of Stage.Overlay: some(NameSlowestOverlay)
  of Stage.Ui: some(NameSlowestUi)
  else: none(Wording)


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
  of Stage.Overlay: "outline, gui"
  of Stage.Ui: "panel, Dear ImGui"
  of Stage.Events: "main, interaction"
  of Stage.Swap: "SDL3"
  else: ""


func modules*(side: Side): cstring =
  ## Name modules that each side of boundary runs in, on either front-end.
  case side
  of Side.Placing: "pga, objects, boundary"
  of Side.Emitting: "mesh, euclid"


func depth*(stage: Stage): int =
  ## Count stages that hold this one.
  var above = stage.parent
  while above.isSome:
    inc result
    above = above.get.parent


func toWording*(act: Act): Wording =
  ## Name words of row that act wears.
  case act
  of Act.Load: NameActLoad
  of Act.Edit: NameActEdit
  of Act.Undo: NameActUndo
  of Act.Save: NameActSave
  of Act.List: NameActList


proc measureActs*(is_wanted: bool) =
  ## Measure each act from now on, or stop, since panel that shows them opens or shuts.
  ##   Stop forgets acts of that opening, so next one starts empty.
  ##   Times alone: counts slow small copies about three times on page.
  if is_wanted == TALLY_ACT.isMeasuring: return
  if is_wanted:
    TALLY_ACT.start(is_counting = false)
    return
  TALLY_ACT.stop()
  reset(MILLISECONDS_ACT)
  reset(OPENINGS_ACT)


proc beginAct*(act: Act, ms_from = Inf) =
  ## Open act of person, from now, or from `ms_from` where press came before its handler.
  if TALLY_ACT.isMeasuring: OPENINGS_ACT[act] = some(TALLY_ACT.begin(act, ms_from))


proc finishAct*(act: Act) =
  ## Close act of that kind, once its result stands in view, and keep what it took.
  ##   Does nothing where none runs, so window asks for each kind after each frame.
  if OPENINGS_ACT[act].isNone: return
  TALLY_ACT.finish(OPENINGS_ACT[act].get)
  OPENINGS_ACT[act] = none(Opening)
  let reading = TALLY_ACT.reading(Unit.Act)
  if reading.isSome: MILLISECONDS_ACT[act] = reading.get.whole[Measure.Time]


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
