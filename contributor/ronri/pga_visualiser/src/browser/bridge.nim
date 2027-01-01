## Bridge interactive RGA panel to WebGL front end, compiled through Nim's JS backend.
##
## Browser offers join, meet, attitude, support, expansion, projection, pick and drag.
##   Same modules desktop draws through compute each of them.
##     `pga`, `objects`, `mesh`, `camera`, `scene`, `picking`, `interaction` and `storyboard`.
##   Only presentation (WebGL calls, DOM, pointer input) is JS's own.
##     OpenGL/SDL/Dear ImGui are likewise desktop's presentation over same CPU-side geometry.
## Full parity with desktop.
##   Add point; apply any catalogue operation to two picked operands.
##   Drag from one object onto another to derive third.
##   Edit any object's label, palette index, visibility or raw coefficients.
##   Remove object, save or load scene.
##   Orbit/pan/dolly camera by drag or typed numbers.
##   Entire surface `panel.nim` lays out for Dear ImGui.
##     It is offered as exported procs hand-written presentation layer drives.
## Not carried over: `scene.toCstring`, `format.appendMagnitude` and every desktop-only
## diagnostic.
##   Arena accounting and SDL/OpenGL loop timing depend on C FFI or on addresses JS has
##   no notion of.
##   What coefficient should read as is this project's rule.
##     So `nimFormatNumber` answers from `format.formatMagnitude` rather than JS `toFixed`.
##   Browser diagnostics substitute covers same purpose without pretending to same numbers.
##     It reads frame time via `requestAnimationFrame`, and JS heap where available.
## Desktop's file-path save/load becomes browser download/upload of identical scene file
## binary; see `scene.nim`.
##   This module exposes raw per-object fields rather than bytes.
##     Packing IEEE-754 doubles by hand in Nim/JS would reinvent browser's `DataView`.
##
## Browser entry point; see PROVENANCE.md's "Render paths" for module split.

{.experimental: "strictFuncs".}

import std/[options, strformat, strutils]

import pga, tallier
import ../pga_visualiser/[
  boundary, camera, exceedance, fingers, format, framing, help, history, interaction, marking,
  message, orrery, outline, picking, ramp, scene, selection, share, shown, storyboard, tessellate,
  timings, wording,
]
import ../pga_visualiser/shaders except Stage
from ../pga_visualiser/look import WIDTH_VIEW_SWITCHES

const IS_WORDS_STRETCHED {.define: "visualiser.is_words_stretched".} = false
  ## Say whether page shows each word longer than catalogue holds it, for drive alone.
  ##   `tools/build.nim stretched` sets it; page that ships never does.
when IS_WORDS_STRETCHED: import ../../tools/stretch


var SCRATCH: DrawScratch
  ## Hold where tessellation step assembles ribbon pieces before emitting them.
  ##   Fixed buffer rather than desktop's frame arena.
  ##     Frame arena casts pointer over global and carves typed slices.
  ##     Neither is possible on JS backend.
  ##   Sized by `LINES_GRID_MAX`, most one-piece chords grid family can lay.


type  #  Define flat buffers, keys of overlay, results of apply and drag, frame's data and times.
  FlatBuffer = ref object of RootObj
    ## Define opaque handle on JS `Float32Array`, never constructed in Nim.
    ##   Page's own memory, filled from here.
    ##     `seq[float32]` on this backend is JS `Array` of boxed doubles.
    ##     It is converted element by element into staging `Float32Array` `gl.bufferData` wants.
    ##     That is paid per frame purely as representation.
    ##     Written straight into typed array, `uploadBuffer` hands it to driver untouched.
    ##   Narrowing to `float32` moves from upload to fill; uploaded bytes are identical.

  FlatFloats = object
    ## Define flat buffer at full capacity, and how much of it this frame filled.
    ##   Allocated once at cap matching mesh is bounded by, never grown: fixed-capacity
    ##   rule `mesh.nim`'s caps state.
    values: FlatBuffer
    used: int

  SettingsOverlay = tuple
    ## Define everything overlay's shared draw extent and view-projection depend on.
    ##   Camera's whole placement, and viewport asked about.
    ##   Keyed on what camera holds, and never on read-outs.
    ##     Motor and depth are stance itself.
    ##     So two readings agreeing on them agree on eye, every axis, pivot and both angles.
    ##     `nimAnchorScreen` builds this for every overlay call.
    ##     So key built from pivot and both angles cost more than derivation it skips.
    ##       Measured: 488 us against 8 us repaired.
    ##     View origin beside motor, since motor is held about it.
    ##       Three coordinates, since `Position` refuses exact comparison.
    ##       This one must be exact.
    ##   Flat, as one constructor.
    ##     Tuple nested or built by call is copied again on JS backend, at every overlay call.
    origin_x, origin_y, origin_z: float
    motor: Motor
    distance, degrees_field_of_view, reach_near, reach_scene: float
    width, height: int

  ShapedOutline = tuple
    ## Define one shaped outline beside everything it was shaped from; see `OUTLINE_SHAPED`.
    handle: int
    width, height: int
    progress: float
    is_touch: bool
    swell: float
    travel: float
    settings: SettingsOverlay
    outline: ref Outline  ## Box outline, and box is point.
      ##   `Outline` is wide variant object (two pulse runs, loop, both bands).
      ##   JS backend deep-copies every value assignment through `nimCopy`.
      ##   Stored by value, memo's store-and-read copies outline twice.
      ##     It costs as much as shaping it replaces.
      ##   Behind ref, one copy at store, none at read.

  OperationResult = object  ## Define what applying catalogue operation produced.
    created_handle: cint  ## Name handle derived object was added at.
    message: cstring  ## Report outcome, for display as desktop panel's status line.
    kind_word: cstring  ## Name what derived object turned out to be.

  DragResult = object  ## Define what ending drag produced.
    created_handle: cint  ## Handle added, or `SLOT_NONE` where nothing was.
      ##   Over empty space, on own source, on pair making nothing, or on `more…`.
    message: cstring  ## Report outcome, for display as desktop panel's status line.
    is_more: bool  ## Tell whether release chose `more…`.
      ##   Builds nothing and leaves both operands selected for apply section.
    clicked_handle: cint  ## Name object press that never became drag came down on.
      ##   `SLOT_NONE` for every actual drag.
      ##   Caller selects it, alone or added where shift is held.

  FrameData = object
    ## Define one frame's vertex data plus transform it is drawn through.
    ##   Everything caller needs to issue this frame's `gl.drawArrays` calls.
    ribbon_vertices, point_vertices: FlatBuffer
    ring_records: FlatBuffer  ## Carry fourteen floats per ring, `mesh.RingRecord`'s field order.
      ##   One record per rim, where ribbon records per segment were most of all ribbon traffic.
      ##     Figures in `PROVENANCE.md`.
    disc_records: FlatBuffer  ## Carry thirteen floats per disc, `mesh.DiscRecord`'s field order.
      ##   For instanced quad draw.
    dome_records: FlatBuffer  ## Carry eight floats per dome, `mesh.DomeRecord`'s field order.
      ##   For instanced sphere draw.
    veil_runs: FlatBuffer  ## Carry translucent pass's draw order, three floats per run.
      ##   Kind (`mesh.VeilKind` ordinal), first record, count.
      ##   Walked in sequence so two veils blend in order scene emitted them.
      ##     See `mesh.VeilRuns`.
    view_projection: seq[float32]
    furniture_ribbon_vertices: FlatBuffer  ## Carry lattices and world axes alone, drawn first.
      ##   Built at own thinner width (`mesh.WIDTH_LINE_FURNITURE`), since ribbon carries width
      ##     as geometry.
    is_grown: bool  ## Tell whether every object has finished appearing by this frame.
      ##   Birth stamps are staggered on load, so this says when scene stops changing on its own.
      ##     See `BORN_LAST`.
    camera_eye_x, camera_eye_y, camera_eye_z: float32
    camera_forward_x, camera_forward_y, camera_forward_z: float32
    camera_depth_near, camera_tangent_half_view, camera_height_pixels: float32
      ## Carry what ribbon vertex shader needs of camera.
      ##   Exactly `mesh.DrawScale`'s same-named fields.
      ##   Widening, near clip and screen-constant width run on GPU.
    camera_depth_log: float32
      ## Carry scale every shader maps depth's logarithm by; see `camera.depthClip`.
    camera_right_x, camera_right_y, camera_right_z: float32
    camera_up_x, camera_up_y, camera_up_z: float32
      ## Carry camera's screen axes, point vertex shader spans each disc across.
      ##   `mesh.DrawScale.axis_right` and `axis_up`.
    fog_radius_full, fog_radius_gone: float32
      ## Carry furniture fog's two radii, for ribbon fragment shader's fade of fogged records.
      ##   `mesh.fogFurnitureFor`'s answer for this frame's reach.
    count_grid_segments: int
      ## Count ribbon records lattices are drawn from, one per lattice line.
      ##   Bounded per family by `mesh.LINES_GRID_MAX`.
      ##   Axes excluded, so budgeted number matches its budget.
    count_points, count_lines, count_planes, count_sky, count_preview, count_selected: int
      ## Count objects of each kind drawn, beside time that `TALLY_FRAME` holds for same kind.
      ##   Reader can divide: "is one expensive, or are there many?".
      ##   Counted here rather than by tally, since checks read them while nothing measures.
      ##   `sky` is horizon planes drawn first, `preview` staged edit and drag preview together,
      ##       and `selected` overlay tail, drawn again over cleared depth.
    count_points_culled: int  ## Count points skipped for lying outside view.
      ##   Beside `count_points`, so panel can say drawn of standing; see `isPointInView`.
    ribbon_over, ring_over, point_over, veil_run_over: int  ## Count how much of each stream's end
      ##   is overlay run, drawn after rest over cleared depth.
      ##   Count of tail rather than index it starts at, so glue subtracts nothing.
      ##     See `mesh.Mesh.index_overlay` and `renderer.drawRun`.
      ##   Vertices for points, records for ribbons and rings, whole runs for veils.

  FrameKept = object  ## Define one frame that tally keeps, for driven checks; NaN where absent.
    ms, ms_start, ms_rest, ms_browser, ms_tasks, ms_scripts, ms_task: float
    name_task: cstring

  FrameSlowest = object  ## Define slowest frame that tally keeps, as panel's two lines say it.
    time, split: cstring

  FramesShared = object  ## Define share of frames over each reference line, and their count.
    shares: seq[float]
    count_frames: int

# Mark every binding `sideEffect`.
#   Compiler assumes imported body is pure, so `func` calling one would compile.
#   Marked, only `proc` may reach effects, which is what makes `func` mean anything here.
proc newFlatBuffer(count: int): FlatBuffer {.sideEffect, importjs: "new Float32Array(#)".}
  ## Allocate typed array of `count` floats, once.

proc `[]=`(buffer: FlatBuffer, index: int, value: float32) {.sideEffect, importjs: "#[#] = #".}
  ## Write one float in place, compiling to plain indexed store.

proc prefix(buffer: FlatBuffer, count: int): FlatBuffer {.sideEffect, importjs: "#.subarray(0, #)".}
  ## Report first `count` entries as view.
  ##   No copy, and `instanceof Float32Array` still holds, so browser scripts uploads it with
  ##   nothing in between.

proc initFlatFloats(capacity: int): FlatFloats =
  ## Reserve flat buffer of `capacity` floats, empty.
  FlatFloats(values: newFlatBuffer(capacity), used: 0)

proc view(flat: FlatFloats): FlatBuffer = flat.values.prefix(flat.used)
  ## Report just part this frame filled, for upload.
  ##   One small view object per buffer per frame, seven in all.
  ##     It replaces whole buffer of element-by-element conversion.

proc `[]=`(flat: var FlatFloats, index: int, value: float32) = flat.values[index] = value
  ## Write one float into flat buffer.

# Fill fixed-size answers by template, not `openArray`.
#   Array literal passed to proc is `new Float32Array` per call on this backend.
#   Template expands to plain stores (read in emitted JS).
template emptied(flat: var FlatFloats): FlatBuffer =
  ## Report flat buffer as empty view.
  flat.used = 0
  flat.view

template fill2(flat: var FlatFloats; a, b: float32): FlatBuffer =
  ## Replace contents with two floats, and report them as view.
  flat[0] = a
  flat[1] = b
  flat.used = 2
  flat.view

template fill3(flat: var FlatFloats; a, b, c: float32): FlatBuffer =
  ## Replace contents with three floats, and report them as view.
  flat[0] = a
  flat[1] = b
  flat[2] = c
  flat.used = 3
  flat.view

template fill6(flat: var FlatFloats; a, b, c, d, e, f: float32): FlatBuffer =
  ## Replace contents with six floats, and report them as view.
  flat[0] = a
  flat[1] = b
  flat[2] = c
  flat[3] = d
  flat[4] = e
  flat[5] = f
  flat.used = 6
  flat.view



#[ Panel State ]#

const LANGUAGE_PAGE = LANGUAGE_DEFAULT
  ## Name language page shows: default, while table holds one (Article XIII.7).


template textShown(text: string): string =
  ## Read words as page shows them: as they stand, or longer in build that drive reads.
  when IS_WORDS_STRETCHED: text.lengthen else: text


template toShown(text: string): cstring = cstring(textShown(text))
  ## Give words to page. Every word crosses here, so `IS_WORDS_STRETCHED` reaches each.


var  #  Hold page's scene and camera, frame's meshes and placements, and state between calls.
  SCENE_PAGE: Scene
  CAMERA_PAGE: Camera
  MARKS_PICKED: array[OBJECTS_MAX, bool]  ## Mark each picked handle while frame is built.
    ##   Set and cleared around frame's loops; see `selection.markOnto`.
  MESHES_FURNITURE, MESHES_SCENE: Meshes  ## Hold meshes at module scope, reused every frame.
    ##   Cleared through `clearMeshes` rather than declared per frame.
    ##   `clearMeshes` resets each mesh's `count_vertices`, not storage.
    ##     This mirrors what `main.nim`'s `MESHES_SCENE` and `MESHES_FURNITURE` do.
    ##   As `nimBuildFrame` locals, each call reallocates and zero-fills whole fixed storage.
    ##     That holds regardless of object count.
    ##     `Meshes` reserves it up front, and JS backend has no stack allocation.
  SETTINGS_OVERLAY_FRAME = none(SettingsOverlay)  ## Hold what overlay's view was derived from in
    ##   this frame, or none before first reader of frame.
    ##   That view is `SCALE_OVERLAY` and `VIEW_PROJECTION_OVERLAY`.
    ##   Dropped by each frame build, so nothing derived survives into next frame.
  SCALE_OVERLAY: DrawExtent  ## Draw extent overlay calls share; see `ensureViewOverlay`.
  VIEW_PROJECTION_OVERLAY: Matrix4  ## Hold view-projection those same calls share.
  EXTENT_FRAME: DrawExtent  ## Draw extent frame build derived, at framebuffer height.
  SIGHT_FRAME = none(SettingsOverlay)  ## Remember camera `EXTENT_FRAME` was derived from.
    ##   Overlay reading same camera in same frame takes that extent at its own height.
    ##     It does not read stance and derive algebra twins again; see `ensureViewOverlay`.
    ##   Viewport fields name framebuffer and are never compared; see `isSameSight`.
  BOX_OUTLINE: ref Outline = new(Outline)  ## Hold one box every shaping fills.
    ##   Allocated once.
    ##     `Outline` reserves every outline kind's fixed arrays.
    ##       So `new` per shaping is kilobytes allocated and zeroed per selected object per frame.
    ##   `outlineFor` fills caller storage, so one box serves every call.
    ##     `nimSelectionPulse` reads back what `nimSelectionOutline` filled.
  OUTLINE_SHAPED = none(ShapedOutline)
    ## Remember outline `nimSelectionOutline` last shaped in this frame, and what shaped it.
    ##   Dropped by each frame build, as `SETTINGS_OVERLAY_FRAME` is.
    ##   `nimSelectionPulse` asked same question in same frame reads answer instead of shaping
    ##     again.
    ##   Sound because overlay draws each handle outline-then-pulse back to back.
    ##     It does so in one synchronous pass.
    ##     Outline call always shapes fresh and overwrites this.
    ##     Key carries every non-scene input, so pulse asked at other settings shapes for
    ##       itself.
    ##     Page passes every input: Nim default never reaches JS call, and `undefined` matches
    ##       no stored value.
    ##     Derived declarations make each parameter required.
    ##       See `tools/declarations.nim`'s `renderDeclaration`.
  INTERACTION_PAGE = Interaction(is_enabled: true)  ## Keep picking and drag always live here.
    ##   No storyboard-capture mode to switch them off for.
  FINGERS_PAGE: Fingers  ## Follow fingers that stand on view.
  MARKING_PAGE: Marking  ## Follow what mouse marks outside fields.
  POINTER_PICK: Option[PointerPick]  ## Pick made by pointer since camera was last offered.
    ##   Consumed by `framing.offerAim` in `nimBuildFrame`; see `nimPickByPointer`.
  PLACEMENTS_FRAME: array[2, PlacementsWhole]
    ## Hold what algebra says about each live handle, for this frame and frame before.
    ##   Page's frame arenas: two-frame lifetime desktop's frame arenas give, in two typed blocks.
    ##     JS backend cannot carve typed slices from bytes.
    ##     `turnFrame` flips which block is current as each frame build opens.
    ##       It allocates nothing; read through `placements` and `placementsPrevious`.
    ##   Every handle placed by every frame build; see `placeScene`.
    ##   Scene's handles only: preview and drag preview are placed where drawn.
    ##   Dead handles hold whatever last occupant left; every walk skips them.
  INDEX_FRAME = 0  ## Tell which block of `PLACEMENTS_FRAME` frame build places into.
  REVISION_PLACED = 0  ## Mark scene revision `placements` stand for.
    ##   Frame build places at scene's revision.
    ##   Edit between two frames moves past it, and `placeEdited` brings reader there.
  BORN_LAST = 0.0  ## Track latest birth stamp `stampBorn` has written.
    ##   What says scene has stopped animating; see `FrameData.is_grown`.
    ##     Every object fades in over `mesh.ANIMATION_SECONDS` from its stamp.
    ##       So frame past this plus window draws every object at full progress.
    ##   Watermark rather than scan of all `OBJECTS_MAX` stamps per frame; only rises.
  BORNS: array[OBJECTS_MAX, float]  ## Record birth stamps, one per handle, moment object is added.
    ##   Read by `nimBuildFrame` so it animates in as desktop's newly-added object does.
  SELECTION_PAGE: Selection  ## List objects picked right now, in pick order.
    ##   Each ringed by presentation layer's `refreshOverlay`.
    ##   Replaced by every construction path, driven by touch/click gestures.
    ##     They call `nimSelectOnly`, `nimSelectToggle` and `nimSelectClear`.
    ##   Presentation layer keeps no list: pick order names operands.
    ##     List lives in `selection.nim` for that reason.
  OPERATIONS: OperationMemory  ## Remember which operation each arity's picker opens on.
    ##   Carried from last apply.
  CLOCK_PULSE: PulseClock  ## Track each selected object's orientation-pulse phase, carried
    ##   between frames.
    ##   See `selection.PulseClock` for why phase off clock teleports.
  SECONDS_STEP_PULSE: float  ## Measure how long frame being drawn is, for that clock.
    ##   Held because `nimTickPulse` takes one reading.
    ##     Every `nimSelectionPulse` after it in same frame must advance by same step.
  TWEEN_CAMERA: CameraTween  ## Carry camera toward whatever is being built or edited.
    ##   See `camera.CameraTween`; aimed and advanced inside `nimBuildFrame`, from same rule
    ##     desktop uses.
  HISTORY_PAGE: History  ## Undo/redo timeline of scene-content edits.
    ##   Scoped as `main.HISTORY_DESKTOP` is; see `history.nim`.
    ##   Seeded via `initHistory` wherever `SCENE_PAGE` is replaced: `nimInit`, `nimLoadDemo`,
    ##     `nimSceneClear` and `nimSceneLoaded`.
  PREVIEW_EDIT = none(Multivector)  ## Hold multivector open edit session is staging.
    ##   Rendered every frame like live object but never added to `SCENE_PAGE`.
    ##     `nimSceneHandles`, undo, save and picking never see it.
    ##   Serves both session modes, composing and editing.
    ##   None where no session is open, or last committed or was abandoned.
  RADIUS_PREVIEW_EDIT = RADIUS_OBJECT_DEFAULT  ## Hold radius that session stages beside it.
  PREVIEW_APPLY = none(Preview)  ## Hold what open apply control would build.
    ##   Previewed while reader is choosing, as drag's rubber-band does.
    ##   Own handle rather than `PREVIEW_EDIT`'s, so which shows is decided by `staged` in Nim.
    ##   Written by `nimPreviewOperation`, dropped by `nimClearPreview`.

const INK_PREVIEW = Ink.Guide
  ## Tint preview in this ink, muted, reusing `Ink.Guide`'s "construction helper" role.


func toRgbSeq(c: Rgba): seq[float32] = @[c.red, c.green, c.blue]
  ## Format colour as `[r, g, b]` triple, for caller formatting CSS colour string itself.


func countOverlay(mesh: Mesh): int =
  ## Count how many of one mesh's vertices are its overlay run, drawn over cleared depth.
  ##   Zero where nothing asked to be drawn over; see `mesh.Mesh.index_overlay`.
  if mesh.index_overlay.isNone: return 0
  max(0, mesh.count_vertices - clamp(mesh.index_overlay.get, 0, mesh.count_vertices))


var  #  Hold one flat buffer per primitive, and culling and reach of frame.
  # Hold one flat buffer per primitive, refilled in place every frame.
  #   Fresh sequences would be allocations per frame feeding collector for data living
  #   one frame.
  #   Consumer uploads or reads within same frame and holds nothing across two.
  FLAT_RIBBON = initFlatFloats(RIBBONS_MAX * 16)
  FLAT_FURNITURE = initFlatFloats(RIBBONS_MAX * 16)
  FLAT_POINT = initFlatFloats(VERTICES_MAX * 8)
  FLAT_RING = initFlatFloats(RINGS_MAX * 14)
  FLAT_DISC = initFlatFloats(DISCS_MAX * 13)
  FLAT_DOME = initFlatFloats(DOMES_MAX * 8)
  FLAT_RUNS = initFlatFloats((DISCS_MAX + DOMES_MAX) * 3)
  # Hold small overlay answers asked per frame, refilled in place through `fill`.
  #   Fresh sequence per call was allocation per frame of every drag and open menu.
  FLAT_ANCHOR = initFlatFloats(3)
  FLAT_TINT = initFlatFloats(3)
  FLAT_COMET = initFlatFloats(2 * POINTS_OUTLINE_PULSE)
  FLAT_RULER = initFlatFloats(2)
  FLAT_PIVOT = initFlatFloats(3)
  FLAT_EYE = initFlatFloats(3)
  FLAT_MOTOR = initFlatFloats(ord(Basis.high) + 1)
  FLAT_LABEL = initFlatFloats(6)
  FLAT_LABEL_HELD = initFlatFloats(2)
  FLAT_ANCHOR_WORLD = initFlatFloats(3)
  FLAT_PAN_HELD = initFlatFloats(3)
  FLAT_MENU = initFlatFloats(3 * (ord(DragChoice.high) + 1))
  FLAT_MENU_CENTRE = initFlatFloats(2)
  FLAT_FINGER = initFlatFloats(2)
  FLAT_MENU_HUNG = initFlatFloats(2)
  FLAT_VIEW: seq[float32] = newSeq[float32](16)
  IS_CULLING = true  ## Tell whether points outside view are skipped before emitting.
    ##   Off only through `nimSetCulling`, for check that culling changes no pixel.
  REACH_SCENE = 0.0  ## Hold scene's reach from origin, measured with placements; see `placeScene`.
  REACH_NEAR = 0.0  ## Reach to nearest object that view holds; see `camera.scaleLocal`.
    ##   Measured once for each frame, in frame build, from that frame's placements.
    ##     Overlay call landing between frames reads that frame's figure.


# Comparison mockup, in page built with `-d:mockup` alone; see `exports_mockup.nim`.
#   Here, after last global it reads and before first hook that calls it.
when defined(mockup): include exports_mockup


proc flattenRibbonsInto(ribbons: RibbonMesh, destination: var FlatFloats) =
  ## Interleave one frame's ribbon records for instanced upload, sixteen floats each.
  ##   Tail xyz, head xyz, width, fog, tail rgba, head rgba: `RibbonRecord`'s field order.
  ##     Attribute setup in browser scripts reads it back apart.
  destination.used = ribbons.count * 16
  for i in 0..<ribbons.count:
    template r: untyped = ribbons.records[i]
      ## Read ribbon record `i` in place.
    destination[16*i+0] = r.tail_x
    destination[16*i+1] = r.tail_y
    destination[16*i+2] = r.tail_z
    destination[16*i+3] = r.head_x
    destination[16*i+4] = r.head_y
    destination[16*i+5] = r.head_z
    destination[16*i+6] = r.width
    destination[16*i+7] = r.fog
    destination[16*i+8] = r.tail_red
    destination[16*i+9] = r.tail_green
    destination[16*i+10] = r.tail_blue
    destination[16*i+11] = r.tail_alpha
    destination[16*i+12] = r.head_red
    destination[16*i+13] = r.head_green
    destination[16*i+14] = r.head_blue
    destination[16*i+15] = r.head_alpha


proc flattenDiscsInto(discs: DiscMesh, destination: var FlatFloats) =
  ## Interleave one frame's disc records for instanced upload, thirteen floats each.
  ##   Centre xyz, first arm xyz, second arm xyz, fill rgba: `DiscRecord`'s field order.
  destination.used = discs.count * 13
  for i in 0..<discs.count:
    template r: untyped = discs.records[i]
      ## Read disc record `i` in place.
    destination[13*i+0] = r.centre_x
    destination[13*i+1] = r.centre_y
    destination[13*i+2] = r.centre_z
    destination[13*i+3] = r.arm_first_x
    destination[13*i+4] = r.arm_first_y
    destination[13*i+5] = r.arm_first_z
    destination[13*i+6] = r.arm_second_x
    destination[13*i+7] = r.arm_second_y
    destination[13*i+8] = r.arm_second_z
    destination[13*i+9] = r.fill_red
    destination[13*i+10] = r.fill_green
    destination[13*i+11] = r.fill_blue
    destination[13*i+12] = r.fill_alpha


proc flattenRingsInto(rings: RingMesh, destination: var FlatFloats) =
  ## Interleave one frame's ring records for instanced upload, fourteen floats each.
  ##   `DiscRecord`'s thirteen in same order, then width.
  ##     So ring and disc attribute setups in browser scripts differ by one trailing attribute.
  destination.used = rings.count * 14
  for i in 0..<rings.count:
    template r: untyped = rings.records[i]
      ## Read ring record `i` in place.
    destination[14*i+0] = r.centre_x
    destination[14*i+1] = r.centre_y
    destination[14*i+2] = r.centre_z
    destination[14*i+3] = r.arm_first_x
    destination[14*i+4] = r.arm_first_y
    destination[14*i+5] = r.arm_first_z
    destination[14*i+6] = r.arm_second_x
    destination[14*i+7] = r.arm_second_y
    destination[14*i+8] = r.arm_second_z
    destination[14*i+9] = r.red
    destination[14*i+10] = r.green
    destination[14*i+11] = r.blue
    destination[14*i+12] = r.alpha
    destination[14*i+13] = r.width


proc flattenDomesInto(domes: DomeMesh, destination: var FlatFloats) =
  ## Interleave one frame's dome records for instanced upload, eight floats each.
  ##   Centre xyz, radius, rgba: `DomeRecord`'s field order.
  destination.used = domes.count * 8
  for i in 0..<domes.count:
    template r: untyped = domes.records[i]
      ## Read dome record `i` in place.
    destination[8*i+0] = r.centre_x
    destination[8*i+1] = r.centre_y
    destination[8*i+2] = r.centre_z
    destination[8*i+3] = r.radius
    destination[8*i+4] = r.red
    destination[8*i+5] = r.green
    destination[8*i+6] = r.blue
    destination[8*i+7] = r.alpha


proc flattenVeilRunsInto(veils: VeilRuns, destination: var FlatFloats) =
  ## Interleave veil draw order, three floats per run: kind ordinal, first, count.
  destination.used = veils.count * 3
  for i in 0..<veils.count:
    destination[3*i+0] = float32(ord(veils.runs[i].kind))
    destination[3*i+1] = float32(veils.runs[i].first)
    destination[3*i+2] = float32(veils.runs[i].count)


proc stampBorn(handle: int, born: float) =
  ## Record when object in `handle` arrived, and carry watermark with it.
  ##   One door birth stamps go through, so `BORN_LAST` cannot fall behind stamp written directly.
  ##     Stamp written directly would report scene grown while object still fades in.
  BORNS[handle] = born
  BORN_LAST = max(BORN_LAST, born)


proc flattenInto(mesh: Mesh, destination: var FlatFloats) =
  ## Interleave point records as `x, y, z, radius, r, g, b, a, ...` into `destination`.
  ##   Ready for `gl.bufferData`; `mesh.Vertex`'s field order.
  destination.used = mesh.count_vertices * 8
  for i in 0..<mesh.count_vertices:
    template v: untyped = mesh.vertices[i]
      ## Read vertex `i` in place.
    destination[8*i+0] = v.x
    destination[8*i+1] = v.y
    destination[8*i+2] = v.z
    destination[8*i+3] = v.radius
    destination[8*i+4] = v.red
    destination[8*i+5] = v.green
    destination[8*i+6] = v.blue
    destination[8*i+7] = v.alpha



#[ Setup ]#

proc placeSeeds(now: float) =
  ## Build same default scene desktop opens on with no saved scene.
  ##   Five seeds, nothing derived; mirrors `main.main`'s startup.
  ##   Arrives as replay, like demo and loaded file.
  ##     Watching it build states that these were placed one at time.
  ##     It states too that everything else is derived from them.
  SCENE_PAGE.restoreFrom initScene()
  addSeeds(SCENE_PAGE, now)
  SCENE_PAGE.replayFrom(now)
  for handle in 0..<SCENE_PAGE.len: stampBorn(handle, SCENE_PAGE.bornAt(handle))


proc nimInit(now: cfloat; width, height: cint) {.exportc.} =
  ## Build default interactive scene and place camera at default orbit desktop opens on.
  ##   `width` x `height` is canvas's frame, which opening fits seed scene across.
  placeSeeds(float(now))
  CAMERA_PAGE = initCameraDefault(int(width), int(height))
  INTERACTION_PAGE.speed_ship = speedOpening(int(width), int(height))
  SELECTION_PAGE.clear()
  HISTORY_PAGE.initHistory(SCENE_PAGE, CAMERA_PAGE)


proc nimSetCulling(is_on: bool) {.exportc.} =
  ## Turn culling of points outside view on or off.
  ##   Instrument for driven check that culling changes no pixel; next frame reads it.
  IS_CULLING = is_on


proc nimLoadDemo(scale_ordinal: cint; now: cfloat; width, height: cint) {.exportc.} =
  ## Replace current scene with orrery, as ordinary live objects.
  ##   One-click preset, free handles there to build in.
  ##     Every object is as editable, removable and pickable as anything built by hand.
  ##   Heaviest scene this build draws, at largest size, which is what demo is for.
  ##     Storyboard is unchanged and still what `visualiser --storyboard` captures; see
  ##     `orrery` and `storyboard.STEPS`.
  ##   Scene and camera come from `orrery.showOrrery`, which desktop's `--demo` calls too.
  ##     Preset is one copy shared by both front-ends.
  ##     Left here is only what this side keeps of its own about scene.
  ##   `scale_ordinal` names one of `orrery.ScaleOrrery`'s three sizes; see `nimDemoObjects`.
  let clock = float(now)
  showOrrery(SCENE_PAGE, CAMERA_PAGE, int(width), int(height), ScaleOrrery(scale_ordinal), clock)
  for handle in 0..<SCENE_PAGE.len: stampBorn(handle, SCENE_PAGE.bornAt(handle))
  SELECTION_PAGE.clear()
  HISTORY_PAGE.initHistory(SCENE_PAGE, CAMERA_PAGE)


proc nimDemoScales(): seq[cint] {.exportc.} =
  ## Report every size demo can be loaded at, smallest first, as `nimLoadDemo` ordinals.
  ##   Page builds one button per entry rather than carrying its own list.
  for scale in ScaleOrrery: result.add(cint(ord(scale)))


proc nimDemoObjects(scale_ordinal: cint): cint {.exportc.} =
  ## Report how many objects demo comes to at one size, for button that loads it.
  cint(countObjects(ScaleOrrery(scale_ordinal)))


proc nimDemoScaleDefault(): cint {.exportc.} = cint(ord(SCALE_ORRERY_DEFAULT))
  ## Report which size demo opens on when nobody has asked for another.



#[ Scene Inspection ]#

proc nimSceneCount(): cint {.exportc.} = cint(SCENE_PAGE.len)
  ## Report how many objects are alive in scene.

proc nimSceneCapacity(): cint {.exportc.} = cint(OBJECTS_MAX)
  ## Report fixed number of object handles this build reserves.

proc nimSceneRevision(): cint {.exportc.} =
  ## Report how many times scene's drawn content has changed; see `scene.revision`.
  ##   For presentation layer holding something derived from scene.
  ##     Object-pool strip redraws its cells when this moves and at no other time.
  cint(SCENE_PAGE.revision)


proc nimSceneHandles(): seq[cint] {.exportc.} =
  ## Report every live handle, in handle order.
  ##   Same dense-position-to-handle mapping `panel.layoutOperation`'s combo boxes rely on.
  ##   Walks handles directly rather than through `pairs`.
  ##     That iterator yields `Object` per live handle.
  ##     Under JS backend constructing `Object` copies whole `Scene` by value.
  for handle in 0..<SCENE_PAGE.bound:
    if SCENE_PAGE.isAlive(handle): result.add(cint(handle))


proc nimSceneHandlesCreated(): seq[cint] {.exportc.} =
  ## Report every live handle, oldest creation first, for browser scripts's scene writer.
  ##   Handle order and creation order part company once anything is removed.
  ##     Version-3 file promises latter.
  ##   Own export rather than reordering `nimSceneHandles`, whose callers want dense
  ##   positions their combo boxes index.
  var handles: array[OBJECTS_MAX, int]
  let count = SCENE_PAGE.handlesCreated(handles)
  for position in 0..<count: result.add(cint(handles[position]))


proc nimIsAlive(handle: cint): bool {.exportc.} = SCENE_PAGE.isAlive(int(handle))
  ## Report whether handle holds live object.

proc nimObjectLabel(handle: cint): cstring {.exportc.} =
  ## Report object's display label, by handle.
  cstring(SCENE_PAGE.labelAt(int(handle)).toText)


proc nimObjectInk(handle: cint): cint {.exportc.} = cint(SCENE_PAGE.inkAt(int(handle)))
  ## Report object's palette index, by handle.

proc nimObjectVisible(handle: cint): bool {.exportc.} = SCENE_PAGE.isVisible(int(handle))
  ## Report object's visibility, by handle.

proc nimObjectRadius(handle: cint): cfloat {.exportc.} = cfloat(SCENE_PAGE.radiusAt(int(handle)))
  ## Report object's drawn radius, in world units, by handle.

proc nimDefaultRadius(): cfloat {.exportc.} = cfloat(RADIUS_OBJECT_DEFAULT)
  ## Report radius freshly composed object starts out with.

proc nimRadiusHeld(radius: float): float {.exportc.} = radiusHeld(radius)
  ## Report radius that object takes for typed one; see `mesh.radiusHeld`.

proc nimObjectBorn(handle: cint): cfloat {.exportc.} = cfloat(BORNS[int(handle)])
  ## Report moment object was added, by handle, on same clock as every `now` here.
  ##   Lets browser's Objects panel sort by recency.

proc nimObjectKindWord(handle: cint): cstring {.exportc.} =
  ## Report object's kind, by handle, in words `scene.kindText` names it.
  ##   Same words desktop status line uses, same call.
  toShown(kindText(LANGUAGE_PAGE, SCENE_PAGE.geometryAt(int(handle))))


proc nimObjectCoefficients(handle: cint): seq[float] {.exportc.} =
  ## Report all sixteen basis coefficients of object's multivector, in library's `Basis` order.
  ##   Same order `scene.saveScene`/`loadScene` and `panel.layoutCoefficients` use.
  let geometry = SCENE_PAGE.geometryAt(int(handle))
  result = newSeq[float](ord(Basis.high) + 1)
  for b in Basis: result[ord(b)] = geometry[b]


proc nimFormatNumber(value: float): cstring {.exportc.} =
  ## Format one number for field, to same four significant digits desktop's drag widget shows.
  ##   3.5 reads `3.5`, not `3.5000`.
  ##   Every editable number goes through here.
  ##     Exported rather than left to JS `toFixed`.
  ##       How many digits number is worth is decision about this project's numbers.
  ##   `format.formatMagnitude` rather than `format.appendMagnitude`.
  ##     `snprintf` of latter needs C runtime; suite holds two to same answer.
  cstring(formatMagnitude(value))


proc nimFormatMultivector(handle: cint): cstring {.exportc.} =
  ## Format object's multivector for display, by handle, through `scene.multivectorText`.
  ##   Same writer desktop panel's object line uses.
  ##   Library's `$` writes at library's `%G`, not this project's four significant digits.
  cstring(multivectorText(SCENE_PAGE.geometryAt(int(handle))))



#[ Scene Mutation ]#

proc nimFinishAct(act: cint) {.exportc.} =
  ## Close act of that kind once engine painted frame that shows its result.
  if TALLY_ACT.isMeasuring: afterPaint(proc() = finishAct(Act(act)))


proc recordEdit() =
  ## Commit scene as it stands to undo timeline, as every edit of page does once.
  ##   Timed as act from here until page shows it: copy of scene, list, and paint.
  beginAct(Act.Edit)
  HISTORY_PAGE.record(SCENE_PAGE, CAMERA_PAGE)
  nimFinishAct(cint(Act.Edit))


proc nimDefaultLabel(): cstring {.exportc.} = cstring(&"m{SCENE_PAGE.len}")
  ## Report label freshly composed object starts out carrying.
  ##   For pre-filling edit session.

proc nimLetterFitting(kept, given: cstring): cstring {.exportc.} =
  ## Give as much of `given` as field of name takes beside what it keeps, in whole letters.
  ##   Name holds bytes, so sign of three takes room of three, in field of window too.
  ##   Tab comes as blank; see `typing.joinLines`, whose other blanks browser writes itself.
  let (text, room) = (($given).replace('\t', ' '), LABEL_MAX - 1 - len($kept))
  cstring(text[0..<text.lengthFitting(room)])


proc nimDefaultInk(): cint {.exportc.} = cint(SCENE_PAGE.inkNext)
  ## Report palette index freshly composed object starts out carrying.
  ##   Cycled as every construction path cycles it.

proc nimAddObject(
  coefficients: seq[float], label: cstring, ink_ordinal: cint, radius: cfloat, now: cfloat
): cint {.exportc.} =
  ## Commit composing edit session as fresh scene object.
  ##   Takes label, palette index and radius session staged.
  ##     All are editable before commit, unlike every other construction path.
  ##   Builds `geometry` coefficient by coefficient rather than reusing `nimSceneAddRaw`.
  ##     That one skips `HISTORY_PAGE.record` and stamps `BORNS` to 0.0.
  ##     It never touches `SELECTION_PAGE` either.
  ##     User-driven add must do all three.
  var geometry: Multivector
  for b in Basis: geometry[b] = coefficients[ord(b)]
  result = cint(SCENE_PAGE.addObject(
    geometry, $label, Ink(ink_ordinal), float(now), radius = float(radius)
  ))
  stampBorn(int(result), float(now))
  SELECTION_PAGE.selectOnly int(result)
  recordEdit()


proc nimCommitObject(
  handle: cint, coefficients: seq[float], label: cstring, ink_ordinal: cint, radius: cfloat
) {.exportc.} =
  ## Commit editing session onto object it was opened against.
  ##   Writes every staged field at once and records history exactly once.
  ##   "Edit committed" boundary `history.nim` asks of continuous widgets.
  ##     Timeline gains one entry per save rather than one per frame of input.
  let index = int(handle)
  var geometry = SCENE_PAGE.geometryAt(index)
  for b in Basis: geometry[b] = coefficients[ord(b)]
  SCENE_PAGE.setGeometryAt(index, geometry)
  SCENE_PAGE.setLabelAt(index, $label)
  SCENE_PAGE.setInk(index, Ink(ink_ordinal))
  SCENE_PAGE.setRadius(index, float(radius))
  recordEdit()


proc nimApplyOperation(
  operation_ordinal, handle_first, handle_second: cint; now: cfloat
): OperationResult {.exportc.} =
  ## Derive fresh object by applying catalogue operation to two picked operands.
  ##   As `panel.layoutOperation`'s apply button does.
  let
    operation = Operation(operation_ordinal)
    operand_first = SCENE_PAGE.geometryAt(int(handle_first))
    operand_second = SCENE_PAGE.geometryAt(int(handle_second))
    derived = applyOperation(operation, operand_first, operand_second)
    anchor = creationAnchor(operation, operand_first, operand_second, derived)
    name_first = SCENE_PAGE.labelAt(int(handle_first)).toText
    name_second = SCENE_PAGE.labelAt(int(handle_second)).toText
    label = notationSubstituted(operation, name_first, name_second)
    handle_created =
      SCENE_PAGE.addObject(derived, label, SCENE_PAGE.takeInk(), float(now), anchor)
  OPERATIONS.remember(operation)
  CLOCK_PULSE.forget(handle_created)  # Fresh object starts its comet at head.
  stampBorn(handle_created, float(now))
  SELECTION_PAGE.selectOnly(handle_created)
  recordEdit()
  let kind_word = kindText(LANGUAGE_PAGE, derived)
  OperationResult(
    created_handle: cint(handle_created),
    message: toShown(derivedMessage(LANGUAGE_PAGE, label, kind_word)),
    kind_word: toShown(kind_word),
  )


proc nimOperationRemembered(arity: cint): cint {.exportc.} =
  ## Report operation picker of this arity should open on.
  ##   Whatever was last applied at that arity, or catalogue's first choice.
  cint(ord(OPERATIONS.operationLast(if arity == 0: Arity.One else: Arity.Two)))


proc nimPreviewOperation(operation_ordinal, handle_first, handle_second: cint): bool
  {.exportc.} =
  ## Stage what applying operation to these operands would build, as preview.
  ##   Preview appearance open edit session wears, without touching scene or undo timeline.
  ##   Picker previews its answer moment one is chosen rather than once apply is pressed.
  ##   Through `scene.previewApplying`, so preview carries anchor and operands camera keeps in view.
  ##     Same construction drag offers.
  ##   False, and no preview, where either operand is gone or pair makes nothing drawable.
  PREVIEW_APPLY = SCENE_PAGE.previewApplying(
    Operation(operation_ordinal), int(handle_first), int(handle_second)
  )
  PREVIEW_APPLY.isSome


proc nimClearPreview() {.exportc.} =
  ## Drop whatever apply control was previewing, for one that has gone off screen.
  ##   Own call: presentation layer knows section has collapsed or picker has closed.
  PREVIEW_APPLY = none(Preview)


proc staged(): Option[Preview] =
  ## Resolve what this build offers as not-yet-committed.
  ##   Open edit session's geometry, else whatever apply control is previewing, else
  ##   nothing.
  ##   Session wins: session is being typed into, preview is passive reading of two
  ##   pickers.
  ##   Sibling is `panel.staged`; fix both or neither.
  if PREVIEW_EDIT.isSome: return some(previewStaging(PREVIEW_EDIT.get, RADIUS_PREVIEW_EDIT))
  PREVIEW_APPLY


proc nimSetVisible(handle: cint, is_visible: bool) {.exportc.} =
  ## Rewrite object's visibility, by handle.
  SCENE_PAGE.setVisible(int(handle), is_visible)
  recordEdit()


proc nimSetLabel(handle: cint, text: cstring) {.exportc.} =
  ## Rewrite object's display label, by handle.
  SCENE_PAGE.setLabelAt(int(handle), $text)


proc nimSetInk(handle: cint, ink_ordinal: cint) {.exportc.} =
  ## Rewrite object's palette index, by handle.
  SCENE_PAGE.setInk(int(handle), Ink(ink_ordinal))
  recordEdit()


proc nimSetRadius(handle: cint, radius: cfloat) {.exportc.} =
  ## Rewrite object's drawn radius, by handle.
  SCENE_PAGE.setRadius(int(handle), float(radius))
  recordEdit()


proc nimSetCoefficient(handle, basis_index: cint; value: cfloat) {.exportc.} =
  ## Rewrite one basis coefficient of object's multivector, by handle.
  var geometry = SCENE_PAGE.geometryAt(int(handle))
  geometry[Basis(basis_index)] = float(value)
  SCENE_PAGE.setGeometryAt(int(handle), geometry)


proc nimRemoveObject(handle: cint) {.exportc.} =
  ## Drop object from scene, freeing its handle for reuse.
  ##   Drops handle from selection too: freed handle goes straight to next add.
  ##     So pick left behind would reattach to unrelated new object.
  SCENE_PAGE.removeObject int(handle)
  SELECTION_PAGE.pruneDead(SCENE_PAGE)
  recordEdit()



#[ Preview Preview ]#

proc nimSetPreviewStaged(coefficients: seq[float], radius: cfloat) {.exportc.} =
  ## Rewrite staged preview multivector wholesale, from open session's JS-side state array.
  ##   On every `input` event, so preview tracks keystroke rather than blur.
  ##   `nimBuildFrame` reads it next frame and draws it tinted `INK_PREVIEW`, muted, at
  ##   `radius` where it is point.
  var geometry: Multivector
  for b in Basis: geometry[b] = coefficients[ord(b)]
  PREVIEW_EDIT = some(geometry)
  RADIUS_PREVIEW_EDIT = float(radius)


proc nimDescribeCoefficients(coefficients: seq[float]): cstring {.exportc.} =
  ## Report same `shape: equation` line object row shows, for staged multivector with no handle.
  ##   Composed row then previews exactly what it reads as once committed.
  var geometry: Multivector
  for b in Basis: geometry[b] = coefficients[ord(b)]
  let held = geometry.coefficientsHeld
  cstring(textShown(kindText(LANGUAGE_PAGE, held)) & ": " & multivectorText(held))


proc nimClearPreviewStaged() {.exportc.} =
  ## Discard preview, so `nimBuildFrame` stops drawing it.
  ##   Called once session commits or is abandoned.
  PREVIEW_EDIT = none(Multivector)



#[ Catalogue Metadata ]#

proc nimOperationCount(): cint {.exportc.} = cint(COUNT_OPERATION)
  ## Report how many catalogue operations exist.

proc nimOperationNotation(index: cint): cstring {.exportc.} =
  ## Report Nth catalogue operation's notation, symbols alone.
  ##   English name after them is several times wider.
  ##     It pushes picker's popover past hand's reach on phone.
  ##   From one table both render paths read.
  cstring(notationSymbolic(Operation(index)))


proc nimOperationSaid(index: cint): cstring {.exportc.} =
  ## Report Nth catalogue operation's name, which screen reader says for its notation.
  toShown(notationNamed(LANGUAGE_PAGE, Operation(index)))


proc nimOperationArity(index: cint): cint {.exportc.} =
  ## Report 0 for operation reading one operand, 1 for one reading two.
  ##   Matches `panel.layoutOperation`'s disabling of second operand picker.
  cint(LUT_ARITY_BY_OPERATION[Operation(index)])


proc nimBasisCount(): cint {.exportc.} = cint(ord(Basis.high) + 1)
  ## Report how many basis coefficients multivector carries in this build's dimension.

proc nimBasisName(index: cint): cstring {.exportc.} = cstring(LUT_NAME_BY_BASIS[Basis(index)])
  ## Report Nth basis element's name.


proc nimBasisSaid(index: cint): cstring {.exportc.} =
  ## Report Nth basis element's name as screen reader says it.
  toShown(basisSaid(LANGUAGE_PAGE, Basis(index)))


proc nimBasisGrade(index: cint): cint {.exportc.} = cint(ord(Basis(index).grade))
  ## Report Nth basis element's grade, for grouping coefficient grid.

proc nimInkIndicesChoosable(): seq[int] {.exportc.} =
  ## List palette indices colour picker may offer, as whole-palette ordinals.
  ##   For `nimInkName` and `nimInkColor`.
  ##   Structural inks left out, as object wearing one is invisible or reads as what it is not.
  ##     They are backdrop, world axis and selection outline.
  for index in 0..<COUNT_INK_CATEGORICAL: result.add(ord(inkCategorical(index)))


proc nimInkName(index: cint): cstring {.exportc.} = toShown($nameInk(LANGUAGE_PAGE, Ink(index)))
  ## Report Nth palette entry's name.


proc nimInkCount(): cint {.exportc.} = cint(ord(Ink.high) + 1)
  ## Report how many inks palette holds, structural and assignable alike.
  ##   Glue reads every ink's colour once at start-up, indexed by ordinal.

proc nimInkColor(index: cint): seq[float32] {.exportc.} = Ink(index).colour.toRgbSeq
  ## Report Nth palette entry's colour, as `[r, g, b]` triple.


proc nimInkBackdrop(): cint {.exportc.} = cint(ord(Ink.Backdrop))
  ## Report backdrop's palette index, for label halo drawn in scene's own ground colour.

proc nimBackdropColor(): seq[float32] {.exportc.} = Ink.Backdrop.colour.toRgbSeq
  ## Report canvas backdrop's colour, as `[r, g, b]` triple.


const INK_POOL_FREE = Ink.Grid
  ## Mirror `panel.INK_POOL_FREE`, duplicated since `panel` is desktop-only.
  ##   Palette's recessive furniture colour, which is what free object-pool handle is.


let FLAT_POOL = newFlatBuffer(OBJECTS_MAX * 3)
  ## Hold what `nimPoolCellColors` writes, kept across calls so it never allocates.
  ##   Allocated once, at module start: `let` of `ref` is never rebound, and `[]=` writes in place.
  ##   Always full, so whole buffer is strip, and no `FlatFloats` bound is needed.

proc nimPoolCellColors(): FlatBuffer {.exportc.} =
  ## Report object-pool strip's colours, one `[r, g, b]` triple per handle in handle order.
  ##   Cell wears ink of whatever object holds it and free one stays recessive; mirrors
  ##   `panel.layoutDiagnosticsObjectPool`'s cell loop.
  ##   Capacity, not watermark: strip whose subject is how much room is left has to show
  ##   room.
  ##   Fills kept buffer and hands it over itself: rebuilds on each scene edit while drawer is open.
  ##     Caller reads it before next call, and holds nothing across two: next fill rewrites it.
  ##     Rejected: `seq`, whose return copies buffer and each of its 15,120 floats: 15,121 per fill.
  ##     `counted.ts` counts copies of one fill against bound of none.
  for handle in 0..<OBJECTS_MAX:
    let colour =
      if SCENE_PAGE.isAlive(handle): SCENE_PAGE.inkAt(handle).colour else: INK_POOL_FREE.colour
    FLAT_POOL[3*handle] = colour.red
    FLAT_POOL[3*handle+1] = colour.green
    FLAT_POOL[3*handle+2] = colour.blue
  FLAT_POOL



#[ Shown Text ]#

proc readingText(write: proc(line: var openArray[char], cursor: var int)): cstring =
  ## Run one reading's appender into fresh line, and hand back text it wrote.
  var
    line: array[32, char]
    cursor = 0
  write(line, cursor)
  finishChars(line, cursor)
  toShown(line.toText)


proc nimLanguage(): cstring {.exportc.} = cstring($LANGUAGE_PAGE)
  ## Report language page shows, by its tag of BCP 47.


proc nimWording(key: cint): cstring {.exportc.} =
  ## Report text reader sees for one catalogue key.
  ##   Page names key through `Wording`.
  ##     `tools/build.nim`'s `declare` writes it out from catalogue's own enum.
  ##     So ordinal is never hand-copied and renamed key fails type check.
  ##   Out-of-range key cannot arrive from type-checked page.
  ##     It is refused rather than silently read past table's end.
  ##     Only untyped caller could produce one.
  doAssert key >= 0 and key <= cint(ord(Wording.high)),
    "Wording key must name an entry; got `" & $key & "`."
  when IS_WORDS_STRETCHED: toShown($wordingText(LANGUAGE_PAGE, Wording(key)))
  else: wordingText(LANGUAGE_PAGE, Wording(key))


proc nimActSaid(act: cint, label: cstring): cstring {.exportc.} =
  ## Name button of object's row for screen reader, by its act and object it does it to.
  toShown(actSaid(LANGUAGE_PAGE, Wording(act), $label))


proc nimDemoWording(objects: cint, is_default: bool): cstring {.exportc.} =
  ## Report text for one demo size, which names size it loads.
  toShown(demoWording(LANGUAGE_PAGE, int(objects), is_default))



#[ Marked Text ]#

proc nimMarkLine(boxes: seq[float]; x, y: cfloat): cint {.exportc.} =
  ## Find line that pointer means, by four numbers of each box; see `marking.nearest`.
  var lines = newSeq[Line](boxes.len div 4)
  for index, line in lines.mpairs:
    let at = 4 * index
    line = Line(
      left: boxes[at], top: boxes[at+1], width: boxes[at+2], height: boxes[at+3]
    )
  cint(lines.nearest(float(x), float(y)))


proc nimMarkGrown(text: cstring; at, grain: cint; as_windows: bool): seq[cint] {.exportc.} =
  ## Find both ends of what mark takes at once around place, in units of page's text.
  ##   Page counts letters in UTF-16, and core in bytes; each other export passes page's through.
  let
    units = ($text).toUnits
    (first, last) = grown($text, ($text).toByte(int(at)), Grain(grain), as_windows)
  @[cint(units[first]), cint(units[last])]


func toEnds(part, handle, row, index, first, last: cint): Ends =
  ## Read both ends that page took within one text.
  for side, at in [first, last]:
    result[side] = Place(
      part: int(part), handle: int(handle), row: int(row), index: int(index), at: int(at)
    )


proc nimMarkGrain(): cint {.exportc.} = cint(ord(MARKING_PAGE.grain))
  ## Tell what mark under way grows by, which press with shift keeps.


proc nimMarkPress(
  part, handle, row, index, first, last, grain: cint; is_stretching: bool
) {.exportc.} =
  ## Begin mark with what press took in one text, or stretch one that stands; see `marking.press`.
  MARKING_PAGE.press(toEnds(part, handle, row, index, first, last), Grain(grain), is_stretching)


proc nimMarkStretch(part, handle, row, index, first, last: cint) {.exportc.} =
  ## Move other end of mark to what pointer took; see `marking.stretch`.
  MARKING_PAGE.stretch(toEnds(part, handle, row, index, first, last))


proc nimMarkWithin(part, handle, row, index, length: cint): seq[cint] {.exportc.} =
  ## Find what marks take of text; see `marking.within`.
  let (first, last) =
    MARKING_PAGE.ends.within(toEnds(part, handle, row, index, 0, 0)[0], int(length))
  @[cint(first), cint(last)]


proc nimMarkHead(head: cint): cint {.exportc.} = cint(Head(head).toHandle)
  ## Name row that heads list as its objects are named; see `marking.Head`.


proc nimMarkHandles(): seq[cint] {.exportc.} =
  ## Name each object whose row holds end of marks.
  for place in MARKING_PAGE.rows: result.add cint(place.handle)


proc nimMarkFollow(handle, row: cint) {.exportc.} = MARKING_PAGE.follow(int(handle), int(row))
  ## Take rank that row of object has now; see `marking.follow`.


proc nimMarkLeave(part: cint) {.exportc.} = MARKING_PAGE.leave(int(part))
  ## Drop marks that end in part whose texts are counted anew.


proc nimMarkDrop() {.exportc.} = MARKING_PAGE.drop()
  ## Mark nothing.


proc nimIsMarked(): bool {.exportc.} = MARKING_PAGE.isStanding
  ## Tell whether anything is marked outside fields.


proc nimMarkAll() {.exportc.} = MARKING_PAGE.takeAll()
  ## Mark each text of panels; see `marking.takeAll`.


proc nimMarkScrolled(y, top, height, seconds: cfloat): cint {.exportc.} =
  ## Say how many pixels panel goes on by while drag stands at its edge; see `marking.scrolled`.
  cint(MARKING_PAGE.scrolled(float(y), float(top), float(height), float(seconds)))


proc nimMarkCopy(places: seq[cint]; texts: seq[cstring]; lines: seq[float]): cstring {.exportc.} =
  ## Join what marks take of texts; see `marking.copied`.
  ##   Takes part, object, row and index of each text, then top and height of its first line and
  ##       of its last one.
  if not MARKING_PAGE.isStanding: return ""
  var (ends, texts_copied) = (MARKING_PAGE.ends, newSeq[Copied](texts.len))
  for index, text in texts_copied.mpairs:
    let at = 4 * index
    text = Copied(
      place: toEnds(places[at], places[at+1], places[at+2], places[at+3], 0, 0)[0],
      text: $texts[index],
      first: Line(top: lines[at], height: lines[at+1]),
      last: Line(top: lines[at+2], height: lines[at+3]),
    )
    # Count letters of text that holds end in bytes, as core slices it.
    for place in ends.mitems:
      if place.isSame(text.place): place.at = text.text.toByte(place.at)
  cstring(ends.copied(texts_copied))



#[ Outcome Messages ]#

# Every sentence page says about outcome window also reports, and how long either holds it.
#   Page wrote its own copies and two drifted.
#     One press of `delete` counted what it removed here.
#     Same removal named whole selection instead there.
#   Sentence page alone can reach -- its download routes, its zips -- crosses here too, since
#   catalogue holds each word that reader meets.

proc nimMessageSeconds(): seq[float32] {.exportc.} =
  ## Report `[seconds_standing, seconds_fading]` outcome is shown for.
  ##   Toast then goes at same moment window's does, from one constant.
  ##     It does not come from `3200` written here against nothing at all written there.
  @[float32(SECONDS_MESSAGE), float32(SECONDS_MESSAGE_FADE)]


proc nimDeletedMessage(count: cint): cstring {.exportc.} =
  ## Report whole selection leaving scene.
  toShown(deletedMessage(LANGUAGE_PAGE, int(count)))


proc nimVisibilityMessage(count: cint, is_shown: bool): cstring {.exportc.} =
  ## Report whole selection being shown or hidden.
  toShown(visibilityMessage(LANGUAGE_PAGE, int(count), is_shown))


proc nimAddedMessage(label: cstring): cstring {.exportc.} =
  ## Report object joining scene under `label`.
  toShown(addedMessage(LANGUAGE_PAGE, ($label).tidied))


proc nimSavedMessage(label: cstring): cstring {.exportc.} =
  ## Report edit to object already in scene being committed.
  toShown(savedMessage(LANGUAGE_PAGE, ($label).tidied))


proc nimDeletedMessageLabel(label: cstring): cstring {.exportc.} =
  ## Report one object leaving scene.
  toShown(deletedMessage(LANGUAGE_PAGE, $label))


proc nimOrreryMessage(count, capacity: cint): cstring {.exportc.} =
  ## Report demo scene replacing whatever stood before it.
  toShown(orreryMessage(LANGUAGE_PAGE, int(count), int(capacity)))



#[ File Messages ]#

proc nimFileSavedMessage(name: cstring): cstring {.exportc.} =
  ## Report host having saved file under `name`.
  toShown(fileSavedMessage(LANGUAGE_PAGE, $name))


proc nimFileSharedMessage(name: cstring): cstring {.exportc.} =
  ## Report file handed to platform's share sheet.
  toShown(fileSharedMessage(LANGUAGE_PAGE, $name))


proc nimFileHandedMessage(name: cstring): cstring {.exportc.} =
  ## Report file handed to browser to download.
  toShown(fileHandedMessage(LANGUAGE_PAGE, $name))


proc nimSceneReadyMessage(count: cint): cstring {.exportc.} =
  ## Report scene file waiting behind link.
  toShown(sceneReadyMessage(LANGUAGE_PAGE, int(count)))


proc nimImageReadyMessage(width, height: cint): cstring {.exportc.} =
  ## Report image waiting behind link.
  toShown(imageReadyMessage(LANGUAGE_PAGE, int(width), int(height)))


proc nimLinkSaving(name: cstring): cstring {.exportc.} =
  ## Name link that saves file under `name`.
  toShown(linkSaving(LANGUAGE_PAGE, $name))


proc nimFileUnreadMessage(path: cstring): cstring {.exportc.} =
  ## Refuse file that could not be read at all.
  toShown(fileUnreadMessage(LANGUAGE_PAGE, $path))


proc nimFileForeignMessage(path: cstring): cstring {.exportc.} =
  ## Refuse file that is no scene file.
  toShown(fileForeignMessage(LANGUAGE_PAGE, $path))


proc nimFileVersionMessage(path: cstring): cstring {.exportc.} =
  ## Refuse scene file of version that this build cannot read.
  toShown(fileVersionMessage(LANGUAGE_PAGE, $path))


proc nimFileBasisMessage(path: cstring): cstring {.exportc.} =
  ## Refuse scene file of another algebra.
  toShown(fileBasisMessage(LANGUAGE_PAGE, $path, ord(Basis.high) + 1))


proc nimFileFullMessage(path: cstring, count: cint): cstring {.exportc.} =
  ## Refuse scene file that holds more objects than this build does.
  toShown(fileFullMessage(LANGUAGE_PAGE, $path, int(count), OBJECTS_MAX))


proc nimFileCutMessage(path: cstring; index, part: cint): cstring {.exportc.} =
  ## Refuse scene file that ends partway through object at `index`.
  toShown(fileCutMessage(LANGUAGE_PAGE, $path, int(index), FilePart(part)))


proc nimFileInkMessage(path: cstring, index: cint): cstring {.exportc.} =
  ## Refuse scene file whose object names ink or radius this build has none of.
  toShown(fileInkMessage(LANGUAGE_PAGE, $path, int(index)))


proc nimFileLoadedMessage(path: cstring, count: cint): cstring {.exportc.} =
  ## Report scene file replacing scene.
  toShown(fileLoadedMessage(LANGUAGE_PAGE, $path, int(count)))



#[ Diagnostic Readings ]#

proc nimDurationReading(milliseconds: float): cstring {.exportc.} =
  ## Report one duration, with its unit.
  toShown(durationReading(LANGUAGE_PAGE, milliseconds))


proc nimFrameReading(milliseconds: float): cstring {.exportc.} =
  ## Report mean time of one frame, and rate it gives, as window writes it.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendFrame(line, cursor, LANGUAGE_PAGE, milliseconds))


proc nimPoolReading(): cstring {.exportc.} =
  ## Report how many handles of pool hold object, and how many are free, as window writes it.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendPool(line, cursor, LANGUAGE_PAGE, SCENE_PAGE.len, OBJECTS_MAX - SCENE_PAGE.len))


var AXIS_CURVE: Axis
  ## Hold axis of exceedance curve as page last drew it.
  ##   Module state, since script that draws holds no Nim object.

proc nimMillisecondsBucket(): float {.exportc.} = MILLISECONDS_BUCKET
  ## Say how much of duration one bucket of curve spans.


proc nimLinesReference(): seq[float] {.exportc.} =
  ## List reference lines of curve, fastest first: rate, duration and band of each.
  for line in LINES_REFERENCE: result.add [line.rate, line.milliseconds, float(ord(line.speed))]


proc nimColoursSpeed(): seq[float32] {.exportc.} =
  ## List colour of each band, fastest first, three channels each.
  for colour in LUT_COLOUR_BY_SPEED: result.add [colour.red, colour.green, colour.blue]


proc nimSpeedAt(milliseconds: float): cint {.exportc.} = cint(ord(speedAt(milliseconds)))
  ## Name band that duration falls in, by its place among `nimColoursSpeed`.


proc nimSpanCurve(shares: seq[float]): seq[cint] {.exportc.} =
  ## Find buckets of fastest frame and of slowest; empty where no frame was shared.
  let found = span(shares)
  if found.isSome: result = @[cint(found.get.first), cint(found.get.last)]


proc nimTailCurve(shares: seq[float]): float {.exportc.} = tail(shares)
  ## Say duration that slowest frame in hundred took, or over.


proc nimExtentLeast(): float {.exportc.} = MILLISECONDS_AXIS_LEAST
  ## Say narrowest extent that axis takes.


proc nimEaseAxis(last: cint, now: float): float {.exportc.} =
  ## Carry axis toward bucket of slowest frame, `now` in milliseconds, and say its extent.
  AXIS_CURVE.ease(extentWanted(int(last)), now)
  AXIS_CURVE.milliseconds


proc nimIsAxisGliding(): bool {.exportc.} = AXIS_CURVE.is_gliding
  ## Tell whether axis still travels, so curve wants drawing in each frame.


proc nimIsAxisRestless(): bool {.exportc.} = AXIS_CURVE.since_restless.isSome
  ## Tell whether extent wanted differs from extent drawn, for driven checks.


proc nimHeightAt(share_below: float, is_logarithmic: bool): float {.exportc.} =
  ## Say how far up plot share of frames under duration stands, from 0 to 1.
  heightAt(share_below, is_logarithmic)


proc nimRulesCurve(is_logarithmic: bool): seq[float] {.exportc.} =
  ## List heights that scale rules, foot first, each as share of frames.
  for rule in rules(is_logarithmic): result.add rule.share


proc nimRulesLabels(is_logarithmic: bool): seq[cstring] {.exportc.} =
  ## List label of each height of `nimRulesCurve`, empty at foot.
  for rule in rules(is_logarithmic): result.add cstring(rule.label)


proc nimPlaceLines(
  widths: seq[float], width_plot, milliseconds_axis, width_rules: float
): seq[float] {.exportc.} =
  ## Place each reference line on plot, `widths` giving wider label of each; see `exceedance.place`.
  ##   Three figures each: whether it is shown, whether its labels stand left, and where line is.
  var widths_line: array[LINES_REFERENCE.len, float]
  for index in 0..<LINES_REFERENCE.len: widths_line[index] = widths[index]
  for placed in place(widths_line, width_plot, milliseconds_axis, width_rules):
    result.add [float(ord(placed.is_shown)), float(ord(placed.is_label_left)), placed.x]


proc nimTailReading(milliseconds: float, frames: cint): cstring {.exportc.} =
  ## Report what slowest frame in hundred took.
  toShown(tailReading(LANGUAGE_PAGE, milliseconds, int(frames)))


proc nimAxisReading(milliseconds: float, is_logarithmic: bool): cstring {.exportc.} =
  ## Report what axis of exceedance curve spans.
  toShown(axisReading(LANGUAGE_PAGE, milliseconds, is_logarithmic))


proc nimPhaseReading(recent, settled: float): cstring {.exportc.} =
  ## Report time of one step of frame, as window writes it.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendStageTime(line, cursor, LANGUAGE_PAGE, recent, settled))


proc nimTallyReading(drawn, standing: cint): cstring {.exportc.} =
  ## Report how many things step drew, of how many stand.
  toShown(tallyReading(LANGUAGE_PAGE, int(drawn), int(standing)))


proc nimShareReading(percent: float, samples: cint): cstring {.exportc.} =
  ## Report one side's share of busy samples, as window writes it.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendShare(line, cursor, LANGUAGE_PAGE, percent, int(samples)))


proc nimCrossingReading(mean: float, frames: cint): cstring {.exportc.} =
  ## Report values crossing boundary for each frame, as window writes them.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendCrossing(line, cursor, LANGUAGE_PAGE, mean, int(frames)))


proc nimMemoryReading(used, capacity: float): cstring {.exportc.} =
  ## Report bytes used of bytes there are, as window writes its arenas.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendMemory(line, cursor, LANGUAGE_PAGE, used, capacity))


proc nimObjectsHeld(): cstring {.exportc.} =
  ## Report how many objects scene holds, of how many it can, as window heads its list.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendObjectsHeld(line, cursor, LANGUAGE_PAGE, SCENE_PAGE.len, OBJECTS_MAX))


proc nimVerticesReading(): cstring {.exportc.} =
  ## Report how many vertices GPU shaded for last frame, as window writes it.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendVertices(
      line, cursor, LANGUAGE_PAGE, MESHES_SCENE.countCorners + MESHES_FURNITURE.countCorners
    ))


proc nimHandlesSaid(count, capacity: cint): cstring {.exportc.} =
  ## Report what picture of object pool shows, for screen reader.
  toShown(handlesSaid(LANGUAGE_PAGE, int(count), int(capacity)))



#[ Render Metrics ]#

proc nimRenderLineWidths(): seq[float32] {.exportc.} =
  ## Report `[least_point_diameter, furniture_line_width, object_line_width]`.
  ##   Browser's uniforms then draw at sizes desktop's `renderer.nim` does, without
  ##   hand-copied literal.
  @[DIAMETER_POINT_LEAST, WIDTH_LINE_FURNITURE, WIDTH_LINE_OBJECT]


proc nimPointCorners(): seq[float32] {.exportc.} = pointCorners()
  ## Report point quad's static corner buffer; see `mesh.pointCorners`.

proc nimCodepointsShown(): seq[cint] {.exportc.} =
  ## Report every codepoint build itself writes, with printable ASCII, for page's font faces check.
  ##   Same gathering desktop's `--drive-font-faces` asks of its atlas; see `shown`.
  for codepoint in codepointsShown(): result.add cint(codepoint)


proc nimRateFrameLeast(): cfloat {.exportc.} = cfloat(RATE_FRAME_LEAST)
  ## Report least workable frame rate, per second, which page's plots floor at.
  ##   Desktop reads same constant, so neither front-end states it twice.

proc nimMillisecondsReading(): cfloat {.exportc.} = cfloat(MILLISECONDS_READING)
  ## Report span that short mean of row covers, which window's rows keep too.

proc nimRateFrameFast(): cfloat {.exportc.} = cfloat(RATE_FRAME_FAST)
  ## Report rate of exceedance curve's fastest reference line, twice least workable rate.

proc nimFramesHistory(): cint {.exportc.} = cint(FRAMES_HISTORY)
  ## Report how many recent frame times page's sparkline keeps, as desktop's plot does.


var RING_SHARE_PAGE = initRingShare[CountsShare]()
  ## Accumulate page's PGA share over `share.SECONDS_SHARE`, as desktop's `main.RING_SHARE` does.
  ##   Browser's profiler hands page its samples; `share` names their owners and pools them.

proc nimShareOwner(name: cstring): cint {.exportc.} = cint(ord(ownerOfName($name)))
  ## Name owner of one function profiler sampled, by name JS backend gave it; see `share`.
  ##   As ordinal of `share.Owner`: 0 rest, 1 PGA, 2 algebra, 3 boundary, 4 Euclidean.

proc nimShareAdd(rest, pga, algebra, boundary, euclidean: cint) {.exportc.} =
  ## Count one profiler window's busy samples by owner, into whole second it closed in.
  RING_SHARE_PAGE.add(
    int(nowMilliseconds() / 1000.0),
    [Owner.Rest: int(rest), Owner.Pga: int(pga), Owner.Algebra: int(algebra),
      Owner.Boundary: int(boundary), Owner.Euclidean: int(euclidean)],
  )

proc nimSharePooled(): seq[cint] {.exportc.} =
  ## Report busy samples pooled over `share.SECONDS_SHARE`, in `share.Owner` order.
  let pooled = RING_SHARE_PAGE.pooled(int(nowMilliseconds() / 1000.0))
  for owner in Owner: result.add cint(pooled[owner])


var RING_CROSSING_PAGE = initRingShare[CountsCrossing]()
  ## Accumulate values crossing boundary over `share.SECONDS_SHARE`.
  ##   Desktop's `main.RING_CROSSING` does same.
  ##   `nimBuildFrame` drains `boundary`'s tally into it.

proc nimSetCountingCrossings(is_counting: bool) {.exportc.} = setCountingCrossings(is_counting)
  ## Open or close tally of values crossing boundary; page opens it while diagnostics show.

proc nimCrossingsPooled(): seq[cint] {.exportc.} =
  ## Report frames and values crossing each way, pooled over `share.SECONDS_SHARE`.
  ##   In `boundary.Crossing` order: frames, euclidean to algebra, algebra to euclidean.
  let pooled = RING_CROSSING_PAGE.pooled(int(nowMilliseconds() / 1000.0))
  for way in Crossing: result.add cint(pooled[way])


proc nimShadeAmbient(): cfloat {.exportc.} = cfloat(FRACTION_AMBIENT_SHADE)
  ## Report lit point's night-side brightness, for point fragment shader's uniform.


proc nimFactorGuard(): cfloat {.exportc.} = cfloat(FACTOR_GUARD)
  ## Report how many half-views wide ribbon's guard pyramid is, for ribbon vertex shader's
  ##   uniform; see `mesh.FACTOR_GUARD`.


proc nimRampPosition(share: float): float {.exportc.} = positionAt(share)
  ## Say how far along ramp share of frame stands; see `ramp.positionAt`.


proc nimRampKnee(): float {.exportc.} = SHARE_KNEE
  ## Say share that ramp turns from linear to logarithmic at.


proc nimRampAt(share: float): seq[float32] {.exportc.} =
  ## Read ramp at share of frame: label's rgb, then value's.
  for ramp in [RAMP_TREE_LABEL, RAMP_TREE_VALUE]:
    let colour = ramp.colourAt(share)
    result.add [colour.red, colour.green, colour.blue]


proc nimRampTree(): seq[float32] {.exportc.} =
  ## Report diagnostics tree's colour ramp, six floats per step.
  ##   Row's label rgb then value rgb, `STEPS_RAMP_TREE` steps from sliver of frame to
  ##   half of it.
  ##   Exported as every derived value is.
  ##     `ramp.nim` is table prototype's `check_ramp` regenerated from CET-I1.
  ##     Second copy in presentation layer would drift.
  for i in 0..<STEPS_RAMP_TREE:
    let (label, value) = (RAMP_TREE_LABEL[i], RAMP_TREE_VALUE[i])
    result.add(
      [
        float32(label[0]), float32(label[1]), float32(label[2]),
        float32(value[0]), float32(value[1]), float32(value[2]),
      ],
    )


proc nimDiscCorners(): seq[float32] {.exportc.} =
  ## Report disc quad's static corner buffer, uploaded once at start-up.
  ##   `mesh.discCorners`, one source desktop uploads from too, so browser carries no
  ##   table drifting from `mesh.expandDiscCorner`.
  discCorners()


proc nimRingCorners(): seq[float32] {.exportc.} =
  ## Report ring's static corner buffer, uploaded once at start-up.
  ##   Same one-source rule as `nimDiscCorners`, against `mesh.expandRingVertex`.
  ringCorners()


proc nimDomeCorners(): seq[float32] {.exportc.} =
  ## Report dome's static unit-sphere corner buffer, uploaded once at start-up.
  ##   Same rule, against `mesh.expandDomeVertex`.
  domeCorners()


proc nimOverlayMetrics(): seq[float32] {.exportc.} =
  ## Report overlay's weights: line width, two alphas, label height, halo width and alpha.
  ##   In that order, as `[overlay_line_width, selected_alpha, hover_alpha, label_height,
  ##   halo_width, halo_alpha]`.
  ##   Browser's SVG overlay then strokes outlines and drag rubber-band at desktop's weights.
  ##     Desktop strokes at them in `main.drawOutline`.
  ##   It sizes name label's font face to `outline.HEIGHT_OUTLINE_LABEL`.
  ##   It sizes label's halo to `WIDTH_OUTLINE_LABEL_HALO` at `ALPHA_OUTLINE_LABEL_HALO`.
  ##   Outline's size is not here: depends on shape marked, and comes back from
  ##   `nimSelectionOutline`.
  ##   Neither is orientation pulse's, shaped into path `nimSelectionPulse` reports and
  ##   filled rather than stroked.
  @[
    WIDTH_OUTLINE, ALPHA_OUTLINE_SELECTED, ALPHA_OUTLINE_HOVER, float32(HEIGHT_OUTLINE_LABEL),
    float32(WIDTH_OUTLINE_LABEL_HALO), ALPHA_OUTLINE_LABEL_HALO,
  ]


template placements: untyped = PLACEMENTS_FRAME[INDEX_FRAME]
  ## Read this frame's placements, by handle; between two frame builds, last frame's.
  ##   Indexed in place at each use, never bound: `let` deep-copies on JS backend.

template placementsPrevious: untyped = PLACEMENTS_FRAME[1-INDEX_FRAME]
  ## Read frame before's placements, by handle, for what reckons across two frames.
  ##   Handle dead or newly born in that frame holds nothing meaningful there.


proc turnFrame() =
  ## Turn page's frame arenas over as frame build opens, so frame before stays readable.
  ##   Block turned to holds frame before last until `placeScene` places every handle.
  INDEX_FRAME = 1 - INDEX_FRAME


proc placeScene() =
  ## Place every live handle, and measure scene's reach from those places.
  ##   Frame build's first step, on every frame; see `framing.placeEvery`.
  ##   Readers between two frames read these; see `placeEdited`.
  placements.placeEvery(SCENE_PAGE)
  # Scene's reach moves with same placements, so far clip follows; see `camera.distanceFar`.
  #   Passed to each extent, never kept in camera: `home` and every path replacing camera
  #   value would drop it.
  REACH_SCENE = reachFar(placements, SCENE_PAGE)
  REVISION_PLACED = SCENE_PAGE.revision


proc placeEdited() =
  ## Place handles edited since this frame placed scene, for reader landing between frames.
  ##   Pointer event after edit picks scene as it now stands, before next frame places it;
  ##   see `framing.placeStamped`.
  if REVISION_PLACED == SCENE_PAGE.revision: return
  placements.placeStamped(SCENE_PAGE, REVISION_PLACED)
  REACH_SCENE = reachFar(placements, SCENE_PAGE)
  REVISION_PLACED = SCENE_PAGE.revision


func isSameSight(a, b: SettingsOverlay): bool =
  ## Report whether two keys name same camera, viewport aside, field by field.
  a.origin_x == b.origin_x and a.origin_y == b.origin_y and a.origin_z == b.origin_z and
      a.motor == b.motor and a.distance == b.distance and
      a.degrees_field_of_view == b.degrees_field_of_view and a.reach_near == b.reach_near and
      a.reach_scene == b.reach_scene


proc ensureViewOverlay(width, height: int) =
  ## Derive draw extent and view-projection overlay calls share, once in frame.
  ##   `SCALE_OVERLAY` and `VIEW_PROJECTION_OVERLAY`.
  ##     Derived anew where camera or viewport moved within frame.
  ##     Derived too by first reader of each frame.
  ##   Every overlay call would otherwise derive both for itself.
  ##     Such calls are anchor, each outline, each pulse and hover ring.
  ##     Each derivation runs `camera.frame`'s joins twice.
  ##     Within one frame all are same answer: functions of placement and viewport alone.
  ##       That is what key holds.
  ##     `nimAnchorScreen` runs this for every overlay call.
  ##   Camera frame build drew is taken at overlay's height.
  ##     Stance is read and algebra twins are derived once in frame; see `SIGHT_FRAME`.
  ##   Callers read globals rather than copies.
  ##     Returning pair deep-copies `DrawExtent` full of multivectors per call on JS backend.
  CAMERA_PAGE.reach_near = REACH_NEAR
  let
    origin = CAMERA_PAGE.originView
    settings: SettingsOverlay = (
      origin.x, origin.y, origin.z, CAMERA_PAGE.motor, CAMERA_PAGE.distance,
      CAMERA_PAGE.degrees_field_of_view, CAMERA_PAGE.reach_near, REACH_SCENE, width, height,
    )
  if SETTINGS_OVERLAY_FRAME.isSome and SETTINGS_OVERLAY_FRAME.get == settings: return
  SETTINGS_OVERLAY_FRAME = some(settings)
  if SIGHT_FRAME.isSome and SIGHT_FRAME.get.isSameSight(settings):
    SCALE_OVERLAY = EXTENT_FRAME.atHeight(height)
  else:
    # Read eye and frame once for both; see `camera.drawExtentFor`.
    let (eye, frame) = CAMERA_PAGE.sight
    SCALE_OVERLAY = CAMERA_PAGE.drawExtentFor(eye, frame, height, REACH_SCENE)
  VIEW_PROJECTION_OVERLAY = CAMERA_PAGE.initMatrixViewProjection(
    SCALE_OVERLAY.eye,
    FrameCamera(
      axis_right: SCALE_OVERLAY.axisRight,
      axis_up: SCALE_OVERLAY.axisUp,
      forward: SCALE_OVERLAY.forward,
    ),
    float(width) / float(height),
  )



#[ Shaders ]#

proc nimShaderCount(): cint {.exportc.} = cint(ord(Shader.high) + 1)
  ## Report how many shaders `shaders` holds, so page compiles each without listing them.

proc nimShaderName(shader: cint): cstring {.exportc.} = cstring($Shader(shader))
  ## Name shader, for message that reports it failing to compile.

proc nimShaderStage(shader: cint): cint {.exportc.} = cint(ord(Shader(shader).stage))
  ## Report stage shader runs in, as ordinal of `shaders.Stage`.


proc nimShaderSource(shader, dialect: cint): cstring {.exportc.} =
  ## Report source of shader opened in dialect, each as its ordinal; see `shaders.source`.
  ##   Desktop compiles same source, opened in its own dialect, so neither front-end holds copy.
  cstring(Shader(shader).source(Dialect(dialect)))



#[ Camera ]#

proc nimCameraTurnAt(
  before_x, before_y, after_x, after_y: cfloat; width, height: cint
) {.exportc.} =
  ## Turn view by drag of finger or left mouse button, in whichever way its state reads.
  ##   See `interaction.turnFollowing`. Both ends of step, since what drag holds under one
  ##   end is carried to other.
  ##   Selection's reach from pivot is read off aim standing offer framed it with.
  ##     So sphere orbit holds spans what is picked.
  TWEEN_CAMERA.abandon()
  turnFollowing(
    CAMERA_PAGE,
    ScreenPosition(x: float(before_x), y: float(before_y)),
    ScreenPosition(x: float(after_x), y: float(after_y)),
    int(width),
    int(height),
    SELECTION_PAGE.len > 0,
    TWEEN_CAMERA.reachAimed(CAMERA_PAGE),
  )


proc nimCameraOrbit(turn, rise: cfloat) {.exportc.} =
  ## Turn eye about pivot by `turn` and `rise` radians, about camera's own axes.
  ##   Motion outright, not drag's rule, which looks where nothing is picked; see
  ##   `camera.orbit`. For checks that move view and ask what it rebuilt.
  TWEEN_CAMERA.abandon()
  camera.orbit(CAMERA_PAGE, float(turn), float(rise))


proc nimCameraRoll(radians: cfloat) {.exportc.} =
  ## Roll camera about its own sight axis by `radians`.
  ##   Motion outright, for checks that roll view and ask what it rebuilt; see `camera.roll`.
  TWEEN_CAMERA.abandon()
  camera.roll(CAMERA_PAGE, float(radians))


proc nimCameraDolly(factor: cfloat) {.exportc.} =
  ## Scale camera's distance from pivot by factor.
  TWEEN_CAMERA.abandon()
  camera.dolly(CAMERA_PAGE, float(factor))


const  #  Name modes that DOM's wheel counts travel in.
  MODE_WHEEL_LINE = 1  ## Mirror DOM's `WheelEvent.DOM_DELTA_LINE`: travel counted in lines.
  MODE_WHEEL_PAGE = 2  ## Mirror DOM's `WheelEvent.DOM_DELTA_PAGE`: travel counted in pages.


proc nimNotchesWheel(travel: cfloat, mode: cint): cfloat {.exportc.} =
  ## Count one wheel event's travel as notches turned away from reader, by core's notch.
  ##   `mode` is event's `deltaMode`; page counts one page as one notch.
  ##   Page counts travel toward reader, so sign turns.
  ##   Sibling of desktop's wheel in `main.handleEvent`, which counts pixels for each turn of SDL.
  ##     Change both together, and see `interaction.factorWheel`.
  let per_notch =
    if int(mode) == MODE_WHEEL_LINE: LINES_NOTCH
    elif int(mode) == MODE_WHEEL_PAGE: 1.0
    else: PIXELS_NOTCH
  cfloat(-float(travel) / per_notch)


proc nimCameraDollyAt(notches: cfloat; width, height: cint) {.exportc.} =
  ## Zoom camera by `notches` of wheel, toward whatever cursor is over.
  ##   See `interaction.dollyAtCursor`; scale is `interaction.factorWheel`, as on desktop.
  ##   Wheel's zoom: reads cursor this build tracks (`nimUpdateCursor`), as picking does.
  TWEEN_CAMERA.yieldOrHalt(SELECTION_PAGE.len > 0)
  # Read through frame's placements.
  #   `dollyAtCursor` asks `anchorZoomAt` what cursor is over, which is full pick.
  placeEdited()
  # Read through frame's overlay extent, shared with every overlay call at this camera.
  ensureViewOverlay(int(width), int(height))
  INTERACTION_PAGE.dollyAtCursor(
    CAMERA_PAGE,
    SCENE_PAGE,
    factorWheel(float(notches)),
    SCALE_OVERLAY,
    VIEW_PROJECTION_OVERLAY,
    int(width),
    int(height),
    SELECTION_PAGE.len > 0,
    placements,
  )


proc nimCameraPanGrab(width, height: cint) {.exportc.} =
  ## Take what right drag will hold, as it begins.
  ##   Called at press, while hover still reads what pointer is over; see
  ##   `interaction.grabPan`.
  INTERACTION_PAGE.grabPan(
    CAMERA_PAGE,
    int(width),
    int(height),
    SELECTION_PAGE.len > 0,
    TWEEN_CAMERA.reachAimed(CAMERA_PAGE),
  )


proc nimCameraPanAt(before_x, before_y, after_x, after_y: cfloat; width, height: cint) {.exportc.} =
  ## Move view by right drag, in whichever way its state reads.
  ##   See `interaction.panAcross`. Both ends of step rather than its length: pan carries
  ##   point between them, which `nimCameraPanGrab` took.
  TWEEN_CAMERA.yieldOrHalt(SELECTION_PAGE.len > 0)
  panAcross(
    CAMERA_PAGE,
    ScreenPosition(x: float(before_x), y: float(before_y)),
    ScreenPosition(x: float(after_x), y: float(after_y)),
    int(width),
    int(height),
    SELECTION_PAGE.len > 0,
    INTERACTION_PAGE.depth_pan,
    INTERACTION_PAGE.pointPanNow(CAMERA_PAGE),
    TWEEN_CAMERA.reachAimed(CAMERA_PAGE),
  )


proc nimCameraPanHeldAt(width, height: cint): FlatBuffer {.exportc.} =
  ## Project point right drag with selection holds onto screen pixels, as `[x, y, is_in_front]`.
  ##   For checks, which ask whether drag kept it under pointer; see `nimCameraPanGrab`.
  ##   Zeros where none is held, as in free flight.
  let held = INTERACTION_PAGE.pointPanNow(CAMERA_PAGE)
  if held.isNone: return FLAT_PAN_HELD.fill3(0.0'f32, 0.0'f32, 0.0'f32)
  let screen = projectToScreen(
    CAMERA_PAGE.initMatrixViewProjection(float(width) / float(height)),
    int(width),
    int(height),
    held.get,
  )
  FLAT_PAN_HELD.fill3(
    float32(screen.x), float32(screen.y), (if screen.isInFront: 1.0'f32 else: 0.0'f32)
  )


proc nimCameraAzimuth(): cfloat {.exportc.} = cfloat(CAMERA_PAGE.azimuth)
  ## Report angle about world up, in radians.

proc nimCameraElevation(): cfloat {.exportc.} = cfloat(CAMERA_PAGE.elevation)
  ## Report angle above horizontal plane, in radians.

proc nimCameraDistance(): cfloat {.exportc.} = cfloat(CAMERA_PAGE.distance)
  ## Report distance from pivot, in world units.

proc nimCameraScaleLocal(): cfloat {.exportc.} = cfloat(CAMERA_PAGE.scaleLocal)
  ## Report distance frustum and furniture take their scale from, in world units.
  ##   Reach to nearest object that view holds, or distance to pivot where it holds none; see
  ##   `camera.scaleLocal`.

proc nimSpeedShip(): cfloat {.exportc.} = cfloat(INTERACTION_PAGE.speed_ship)
  ## Report ship's own speed key flight climbs toward, in world units per second.

proc nimCameraFov(): cfloat {.exportc.} = cfloat(CAMERA_PAGE.degrees_field_of_view)
  ## Report vertical field of view, in degrees.

proc nimCameraCarrying(): bool {.exportc.} =
  ## Report whether ease is still carrying camera toward what it was aimed at.
  ##   True from frame `offerAim` arms ease until frame `advance` runs it out; see
  ##   `camera.CameraTween`.
  ##   Exists for driven checks.
  ##     Harness cannot tell camera at rest from camera not started yet by watching stance alone.
  ##     Reading stance before ease begins reads camera that never moved (repository issue 73).
  ##     Tween's own state answers that; stance cannot.
  ##   Derived rather than tracked beside tween, so no second copy can drift from it.
  TWEEN_CAMERA.goal.isSome and not TWEEN_CAMERA.is_arrived

proc nimCameraPivot(): FlatBuffer {.exportc.} =
  ## Report point camera orbits around, in world, as `[x, y, z]` view over `FLAT_PIVOT`.
  ##   Refilled per call; camera fields' tick asks five times second and compares before writing.
  ##     So fresh sequence here was allocation per tick.
  ##   World's, as every reading is; see `camera.stanceWorld`.
  let pivot = CAMERA_PAGE.pivotWorld
  FLAT_PIVOT.fill3(cfloat(pivot.x), cfloat(pivot.y), cfloat(pivot.z))


proc nimCameraEye(): FlatBuffer {.exportc.} =
  ## Report where eye stands, in world, as `[x, y, z]` view over `FLAT_EYE`.
  ##   Driven checks read sight line off eye and pivot, to tell zoom along it from slide across it.
  ##   Nothing on page asks.
  let eye = CAMERA_PAGE.eyeWorld
  FLAT_EYE.fill3(cfloat(eye.x), cfloat(eye.y), cfloat(eye.z))


proc nimCameraMotor(): FlatBuffer {.exportc.} =
  ## Report camera's motor as every basis coefficient in basis order, over `FLAT_MOTOR`.
  ##   Whole multivector, odd grades and all, since view shows it in grid objects use.
  ##   About world origin, as panel shows and takes it; see `camera.stanceWorld`.
  let m = CAMERA_PAGE.stanceWorld.motor.toMultivector
  for b in Basis: FLAT_MOTOR[ord(b)] = cfloat(m[b])
  FLAT_MOTOR.used = ord(Basis.high) + 1
  FLAT_MOTOR.view


proc nimSetCameraMotorAt(basis: cint, value: cfloat): bool {.exportc.} =
  ## Rewrite one coefficient of camera's motor, settling it on motion it then names.
  ##   One coefficient into live motor, not all sixteen from fields.
  ##     Field shows four digits, and writing all back would round fifteen nobody touched.
  ##   Reports whether coefficients name motion; where not, camera stands.
  ##   Motor is world's, as `nimCameraMotor` reports it.
  var typed = CAMERA_PAGE.stanceWorld.motor.toMultivector
  typed[Basis(basis)] = float(value)
  let settled = motorRigid(typed)
  if settled.isNone: return false
  TWEEN_CAMERA.halt()
  CAMERA_PAGE = CAMERA_PAGE.placedAtMotor(settled.get)
  true


proc nimCameraAzimuthReading(): cstring {.exportc.} =
  ## Report angle about world up, in degrees with its unit, as view section reads it.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendDegrees(line, cursor, LANGUAGE_PAGE, CAMERA_PAGE.azimuth))


proc nimCameraElevationReading(): cstring {.exportc.} =
  ## Report angle above level, in degrees with its unit, as view section reads it.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendDegrees(line, cursor, LANGUAGE_PAGE, CAMERA_PAGE.elevation))


proc nimCameraSpeedReading(): cstring {.exportc.} =
  ## Report ship's own speed, as multiple of speed of light with its unit.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendSpeedLight(line, cursor, LANGUAGE_PAGE, INTERACTION_PAGE.speedFlying / SPEED_LIGHT))


proc nimPlaceCamera(eye_x, eye_y, eye_z, pivot_x, pivot_y, pivot_z: cfloat) {.exportc.} =
  ## Stand camera at eye, facing pivot, level; lens untouched. See `camera.stanceFacing`.
  ##   One place names stance whole, since angles name none and pivot alone names half.
  TWEEN_CAMERA.halt()
  CAMERA_PAGE = CAMERA_PAGE.placed(stanceFacing(
    Position(x: float(eye_x), y: float(eye_y), z: float(eye_z)),
    Position(x: float(pivot_x), y: float(pivot_y), z: float(pivot_z)),
  ))


proc nimSetCameraDistance(v: cfloat) {.exportc.} =
  ## Rewrite distance from pivot, in world units.
  ##   Held inside both bounds of orbit distance; see `camera.distanceHeld`.
  TWEEN_CAMERA.halt()
  CAMERA_PAGE.dollyTo float(v)


proc nimDistanceLimitNear(): cfloat {.exportc.} = cfloat(DISTANCE_LIMIT_NEAR)
  ## Report nearest eye may orbit to pivot; see `camera.DISTANCE_LIMIT_NEAR`.

proc nimDistanceLimitFar(): cfloat {.exportc.} = cfloat(DISTANCE_LIMIT_FAR)
  ## Report farthest distance to pivot, which field past it lands on.

proc nimFieldOfViewLeast(): cfloat {.exportc.} = cfloat(DEGREES_FIELD_OF_VIEW_LEAST)
  ## Report narrowest field of view either front-end lets reader set, in degrees.

proc nimFieldOfViewMost(): cfloat {.exportc.} = cfloat(DEGREES_FIELD_OF_VIEW_MOST)
  ## Report widest field of view either front-end lets reader set, in degrees.

proc nimSetCameraFov(v: cfloat) {.exportc.} =
  ## Rewrite vertical field of view, in degrees, held inside its bounds.
  ##   See `camera.fieldOfViewHeld`, which desktop's field writes through too.
  CAMERA_PAGE.degrees_field_of_view = fieldOfViewHeld(float(v))

proc nimSetCountingLifts(is_counting: bool) {.exportc.} = setCountingLifts(is_counting)
  ## Open or close tally of motor lifts, for driven checks; see `boundary.setCountingLifts`.

proc nimCountLifts(): cint {.exportc.} = cint(countLifts())
  ## Report how many motors were lifted since tally last opened; see `boundary.countLifts`.



#[ Picking And Drag ]#

const SLOT_NONE = -1'i32
  ## Cross `{.exportc.}` boundary as "no handle".
  ##   `cint` cannot carry `Option[int]` into JS.
  ##     So every exported proc reporting optional handle translates through this one constant.
  ##     It does so at its return.
  ##   Everything on this side of that translation stays `Option[int]`.

proc nimUpdateCursor(x, y: cfloat) {.exportc.} =
  ## Forward to `interaction.updateCursor`.
  interaction.updateCursor(INTERACTION_PAGE, float(x), float(y))


proc nimSetCameraDragging(is_dragging: bool) {.exportc.} =
  ## Say whether pointer gesture is moving camera right now.
  ##   Orbit or pan drag, or two fingers on canvas.
  ##   What that means for hover is `interaction.updateHover`'s to say.
  INTERACTION_PAGE.is_dragging_camera = is_dragging


proc nimIsMovingCamera(): bool {.exportc.} = INTERACTION_PAGE.isMovingCamera
  ## Report whether pointer or key moves camera right now; see `interaction.isMovingCamera`.


proc nimLeaveView() {.exportc.} =
  ## Forward to `interaction.leaveView`.
  INTERACTION_PAGE.leaveView()


proc nimUpdateHover(width, height: cint) {.exportc.} =
  ## Forward to `interaction.updateHover`.
  # Stage counts in frame that is open, also where press picks between two callbacks.
  TALLY_FRAME.enter(Stage.Hover)
  # Derive what pick reads only where hover picks; see `interaction.isHoverPicking`.
  #   While camera moves, frame runs this step to drop hover, and nothing reads extent.
  #     Deriving it then asks library for view of moved camera, which build asks again.
  if INTERACTION_PAGE.isHoverPicking:
    # Read through frame's placements, so pick ranks what was drawn.
    #   `placeEdited` first, since pick can land between edit and frame that places it.
    placeEdited()
    # Read through frame's overlay extent.
    #   Each move would rebuild view matrix for camera that cannot have changed.
    ensureViewOverlay(int(width), int(height))
  interaction.updateHover(
    INTERACTION_PAGE,
    SCENE_PAGE,
    CAMERA_PAGE,
    SCALE_OVERLAY,
    VIEW_PROJECTION_OVERLAY,
    int(width),
    int(height),
    placements,
  )
  TALLY_FRAME.leave(Stage.Hover)


proc nimHoverHandle(): cint {.exportc.} =
  ## Report handle hovered, or `SLOT_NONE` where nothing is.
  if INTERACTION_PAGE.index_hover.isSome: cint(INTERACTION_PAGE.index_hover.get) else: SLOT_NONE


proc nimIsHoverBackdrop(): bool {.exportc.} = INTERACTION_PAGE.is_hover_backdrop
  ## Report whether hovered object is backdrop, as `interaction.is_hover_backdrop` defines it.
  ##   Starts no drag, see `interaction.beginDrag`, and tap on it means empty space to touch flow.

proc nimCanTouchConstruct(): bool {.exportc.} = INTERACTION_PAGE.isConstructibleByTouch
  ## Report whether finger's press where it stands may become construction drag; for driven checks.
  ##   Same answer `fingers.press` takes and `beginDrag` gives at slop.
  ##   See `interaction.isConstructibleByTouch`.

proc nimHoverRivals(): cint {.exportc.} = cint(INTERACTION_PAGE.count_hover_rivals)
  ## Report how many objects of hovered object's rank stood in reach; for driven checks.

proc nimClearHover() {.exportc.} =
  ## Discard whatever is hovered.
  ##   Touch has no continuous pointer position: `nimUpdateHover` runs only at touch-down point.
  ##     So once finger lifts last reading would sit stale and hover ring would keep drawing.
  ##     Ring would read as second selected object.
  INTERACTION_PAGE.index_hover = none(int)


proc nimSelectionHandles(): seq[int] {.exportc.} =
  ## List picked handles in pick order.
  ##   `refreshOverlay` rings each, object rows tick their checkboxes.
  for position in 0..<SELECTION_PAGE.len: result.add(SELECTION_PAGE.at(position))


proc nimSelectionCount(): cint {.exportc.} = cint(SELECTION_PAGE.len)
  ## Count picked objects.

proc nimSelectionRevision(): cint {.exportc.} = cint(SELECTION_PAGE.revision)
  ## Report how many times selection has changed; see `selection.revision`.
  ##   Objects list stamps it while searching, since search keeps selection listed.

proc nimSelectionArity(): cint {.exportc.} = cint(ord(SELECTION_PAGE.impliedArity))
  ## Report arity current selection implies; see `selection.impliedArity`.
  ##   Matches `nimOperationArity`'s convention: 0 unary, 1 binary.

proc nimSelectOnly(handle: cint) {.exportc.} = SELECTION_PAGE.selectOnly(int(handle))
  ## Replace whole selection with one handle.

proc nimSelectToggle(handle: cint) {.exportc.} = SELECTION_PAGE.toggle(int(handle))
  ## Add handle to end of selection, or drop it where already picked.
  ##   Pick order names operands m and n.

proc nimSelectAddAll(handles: seq[cint]) {.exportc.} =
  ## Add each of `handles` not yet picked, in order given; see `selection.addAll`.
  ##   Objects list hands over every row its search shows, in order shown.
  var picked = newSeq[int](handles.len)
  for position, handle in handles: picked[position] = int(handle)
  SELECTION_PAGE.addAll(picked)


proc nimPickByPointer(handle: cint) {.exportc.} =
  ## Note that `handle` was just picked by pointer standing at `INTERACTION_PAGE.cursor`.
  ##   Camera then centres it as it comes in; see `framing.PointerPick`.
  ##   Beside `nimSelectOnly`/`nimSelectToggle` rather than folded into them.
  ##     List and keyboard pick through those too, with no pointer to hold.
  POINTER_PICK = some(PointerPick(handle: int(handle)))


proc nimSelectClear() {.exportc.} = SELECTION_PAGE.clear()
  ## Drop every pick.

proc nimSelectionAllHidden(): bool {.exportc.} =
  ## Forward to `selection.isAllHidden`.
  SELECTION_PAGE.isAllHidden(SCENE_PAGE)


proc nimSetSelectionVisible(is_visible: bool) {.exportc.} =
  ## Show or hide every picked object, as one step of undo, as desktop's menu does.
  ##   Forwards to `selection.setVisibleAll`.
  SELECTION_PAGE.setVisibleAll(SCENE_PAGE, is_visible)
  recordEdit()


proc nimRemoveSelection() {.exportc.} =
  ## Remove every picked object, as one step of undo, as desktop's menu does.
  ##   Forwards to `selection.removeAll`, which drops every pick too.
  SELECTION_PAGE.removeAll(SCENE_PAGE)
  recordEdit()


proc nimAnimationMilliseconds(): cint {.exportc.} = cint(ANIMATION_MILLISECONDS)
  ## Report how long this build eases animation for.
  ##   Same `mesh` constant added object grows over, so presentation layer's transitions
  ##   run to it.

proc nimUndo(): bool {.exportc.} =
  ## Move scene back one step on its edit timeline; report whether there was earlier step.
  ##   Puts view back where that step was made from.
  ##   Keeps every pick that still names its object.
  ##   Tween adopts next aim as delivered, or aim it carried drags view off placement just restored.
  ##   Same pairing `panel.stepHistory` makes.
  result = HISTORY_PAGE.undo(SCENE_PAGE, CAMERA_PAGE, SELECTION_PAGE)
  if result: TWEEN_CAMERA.adoptNext()


proc nimRedo(): bool {.exportc.} =
  ## Move scene forward one step on its edit timeline; report whether there was later step.
  ##   View and all; keeps selection and adopts next aim as `nimUndo` does.
  result = HISTORY_PAGE.redo(SCENE_PAGE, CAMERA_PAGE, SELECTION_PAGE)
  if result: TWEEN_CAMERA.adoptNext()


proc nimCanUndo(): bool {.exportc.} =
  ## Report whether `nimUndo` would move anywhere, so UI can disable its undo button.
  HISTORY_PAGE.isUndoable


proc nimCanRedo(): bool {.exportc.} =
  ## Report whether `nimRedo` would move anywhere, mirroring `nimCanUndo`.
  HISTORY_PAGE.isRedoable


proc nimDragKindForButton(dom_button: cint): cint {.exportc.} =
  ## Say what pointer button starts.
  ##   `SLOT_NONE` for no drag, otherwise ordinal of `interaction.MenuArming` drag from
  ##   that button carries.
  ##   Only numbering is this build's own: `PointerEvent.button` counts 0 left, 1 middle, 2 right.
  ##   Each render path translates into `interaction.PointerButton` and asks one shared rule.
  let button = case dom_button
    of 0: some(PointerButton.Left)
    of 1: some(PointerButton.Middle)
    of 2: some(PointerButton.Right)
    else: none(PointerButton)
  if button.isNone: return SLOT_NONE
  let arming = arming(button.get)
  if arming.isNone: SLOT_NONE else: cint(ord(arming.get))


proc nimRevealsMenuOnButton(dom_button: cint): bool {.exportc.} =
  ## Say whether click of this pointer button brings selection menu up with it.
  ##   Same translation as `nimDragKindForButton`; what button means is `interaction`'s.
  case dom_button
  of 0: isMenuRevealedOn(PointerButton.Left)
  of 1: isMenuRevealedOn(PointerButton.Middle)
  of 2: isMenuRevealedOn(PointerButton.Right)
  else: false


proc nimRevealsWithoutPicking(has_selection, is_menu_shown: bool): bool {.exportc.} =
  ## Say whether menu-revealing click should only reveal, leaving selection alone.
  ##   Forwards to `interaction.isRevealingWithoutPicking`; desktop asks identical question.
  isRevealingWithoutPicking(has_selection, is_menu_shown)


proc nimMenuHung(x, y, width, height, width_menu, height_menu: cfloat): FlatBuffer {.exportc.} =
  ## Report point selection menu hangs from by its bottom middle, where no pointer opened it.
  ##   Forwards to `interaction.pointMenuHung` for anchor at `x`, `y` in canvas pixels.
  ##     It forwards menu of that size too.
  ##   Desktop's `layoutSelectionMenu` asks same rule.
  ##   View over `FLAT_MENU_HUNG`.
  let hung = pointMenuHung(
    ScreenPosition(x: float(x), y: float(y)),
    float(width),
    float(height),
    float(width_menu),
    float(height_menu),
  )
  FLAT_MENU_HUNG.fill2(float32(hung.x), float32(hung.y))


proc nimMenuBeside(x, y, width, height: cfloat): FlatBuffer {.exportc.} =
  ## Hold corner of menu that pointer opened inside view, as window holds its own.
  ##   View over `FLAT_MENU_HUNG`.
  let corner = pointMenuBeside(
    ScreenPosition(x: float(x), y: float(y)), float(width), float(height)
  )
  FLAT_MENU_HUNG.fill2(float32(corner.x), float32(corner.y))


proc nimTipBeside(x, y, width, height, width_tip, height_tip: cfloat): FlatBuffer {.exportc.} =
  ## Place words that say what control under pointer does, as window places its own.
  ##   View over `FLAT_MENU_HUNG`.
  let corner = pointTipBeside(
    ScreenPosition(x: float(x), y: float(y)),
    float(width), float(height), float(width_tip), float(height_tip),
  )
  FLAT_MENU_HUNG.fill2(float32(corner.x), float32(corner.y))


proc nimIsTextStanding(said, number: float): bool {.exportc.} = said.isStanding(number)
  ## Tell whether text of field still says number that its owner holds.

proc nimStepped(number, step: float, is_up: bool): float {.exportc.} = number.stepped(step, is_up)
  ## Find number one step up or down from another.

proc nimStepCoefficient(): cfloat {.exportc.} = cfloat(STEP_COEFFICIENT)
  ## Report how far arrow key moves coefficient, or size of point.

proc nimStepDistance(): cfloat {.exportc.} = cfloat(STEP_DISTANCE)
  ## Report how far it moves distance of camera.

proc nimStepLens(): cfloat {.exportc.} = cfloat(STEP_LENS)
  ## Report how far it moves field of view, in degrees.

proc nimPixelsStepDrag(): cfloat {.exportc.} = cfloat(PIXELS_STEP_DRAG)
  ## Report how many pixels of drag move number by one step.

proc nimPixelsDragLeast(): cfloat {.exportc.} = cfloat(PIXELS_DRAG_LEAST)
  ## Report how far pointer moves before press on number is drag.


proc nimWidthRowToggles(): cint {.exportc.} = cint(WIDTH_VIEW_SWITCHES)
  ## Report least width of view whose row of chips has room for switches of axes and grid.


proc nimTipMilliseconds(): cint {.exportc.} = cint(MILLISECONDS_TIP)
  ## Report how long pointer rests on control before those words show.


proc nimInsetMenuPointer(): cfloat {.exportc.} = cfloat(PIXELS_INSET_MENU_POINTER)
  ## Report how far corner of menu pointer opened stands from pointer, as desktop's does.


proc nimHelpEntries(): seq[cstring] {.exportc.} =
  ## Report every help entry flat, four strings each.
  ##   Tab, action, outcome, and `"1"` where touch does it, else `""`.
  ##   Flat rather than array of records, as `nimSelectionOutline` is.
  ##     Object crossing this boundary is second shape to keep in step.
  ##   Entries are `help.LUT_ENTRIES_BY_LANGUAGE`, which desktop panel renders too.
  for entry in LUT_ENTRIES_BY_LANGUAGE[LANGUAGE_PAGE]:
    result.add([
      toShown(title(LANGUAGE_PAGE, entry.path)), toShown(entry.action), toShown(entry.outcome),
      cstring(if entry.is_touch: "1" else: ""),
    ])


proc nimHelpDescriptions(): seq[cstring] {.exportc.} =
  ## Report what each tab is about, flat, two strings each.
  ##   Tab's title and its one-line description.
  ##   Own export rather than fifth string on `nimHelpEntries`, which is per row.
  ##   Keyed by title entries carry, so presentation layer joins on string it groups rows
  ##   by.
  for path in HelpPath:
    result.add([toShown(title(LANGUAGE_PAGE, path)), toShown(description(LANGUAGE_PAGE, path))])


proc nimBeginHold(handle: cint, now: cfloat) {.exportc.} =
  ## Forward to `interaction.beginHold`.
  interaction.beginHold(INTERACTION_PAGE, int(handle), float(now))


proc nimCancelHold() {.exportc.} =
  ## Forward to `interaction.cancelHold`.
  interaction.cancelHold(INTERACTION_PAGE)


proc nimHoldHandle(): cint {.exportc.} =
  ## Report which object press in progress is filling, or `SLOT_NONE` where none is.
  if INTERACTION_PAGE.hold.isSome: cint(INTERACTION_PAGE.hold.get.handle) else: SLOT_NONE


proc nimSwellHold(now: cfloat): cfloat {.exportc.} =
  ## Forward to `interaction.swellHold`.
  cfloat(interaction.swellHold(INTERACTION_PAGE, float(now)))


proc nimHoldProgress(now: cfloat): cfloat {.exportc.} =
  ## Forward to `interaction.progressHold`.
  ##   Exported rather than left to subtraction in presentation layer.
  ##     How long hold takes is rule about gesture.
  cfloat(progressHold(INTERACTION_PAGE, float(now)))


proc nimHoldMature(now: cfloat): bool {.exportc.} =
  ## Forward to `interaction.isHoldMature`.
  isHoldMature(INTERACTION_PAGE, float(now))


func keyFor(code: string): Option[Key] =
  ## Translate one DOM `KeyboardEvent.code` into key view knows it by, if it is one.
  ##   `code`, not `key`: names physical key, as desktop's scancodes do.
  ##     So W is same key under hand on every layout.
  ##     `key` binds browser to whatever layout prints (AZERTY names desktop's Z).
  ##     It also changes under shift, which means "faster".
  ##   What each key does is `interaction.motionFor` and `interaction.actionFor`'s.
  case code
  of "KeyW": some(Key.W)
  of "KeyA": some(Key.A)
  of "KeyS": some(Key.S)
  of "KeyD": some(Key.D)
  of "KeyQ": some(Key.Q)
  of "KeyE": some(Key.E)
  of "KeyF": some(Key.F)
  of "ShiftLeft", "ShiftRight": some(Key.Shift)
  of "Space": some(Key.Space)
  # Take either control key, on same reading as shift.
  of "ControlLeft", "ControlRight": some(Key.Control)
  of "ArrowLeft": some(Key.Left)
  of "ArrowRight": some(Key.Right)
  of "ArrowUp": some(Key.Up)
  of "ArrowDown": some(Key.Down)
  of "BracketLeft": some(Key.BracketLeft)
  of "BracketRight": some(Key.BracketRight)
  of "Minus": some(Key.Minus)
  # Map `Equal` to plus: physical key most layouts print `+` on carries `=`.
  of "Equal": some(Key.Plus)
  of "Enter": some(Key.Enter)
  of "Home": some(Key.Home)
  else: none(Key)


proc nimKeyBound(code: cstring): bool {.exportc.} =
  ## Report whether view answers this key at all.
  ##   Caller then knows whether to keep browser's default for it.
  ##     Arrow scrolling page under canvas is case that matters.
  keyFor($code).isSome


proc nimKeyDown(code: cstring; width, height: cint): cint {.exportc.} =
  ## Take one key press; report handle caller should select, or `SLOT_NONE`.
  ##   `width` x `height` is canvas's frame, which `home` fits opening to.
  ##   Holds it for `nimDriveHeld`, and carries out whatever it does at press.
  ##   One entry point for both kinds of binding.
  ##     So browser scripts carries no opinion about which keys move view.
  ##   Idempotent on key already down, which is what auto-repeat sends.
  ##     Re-run action is harmless for all four.
  let key = keyFor($code)
  if key.isNone: return SLOT_NONE
  INTERACTION_PAGE.holdKey(key.get)
  let action = actionFor(key.get)
  if action.isNone:
    # Abandon tween: key moving camera is camera move like any other.
    TWEEN_CAMERA.abandon()
    return SLOT_NONE
  let handle = applyAction(
    INTERACTION_PAGE,
    CAMERA_PAGE,
    SCENE_PAGE,
    action.get,
    int(width),
    int(height),
  )
  # Let go of goal standing offer holds, so next frame aims afresh.
  #   Framing is standing offer's job (`framing.offerAim`).
  if action.get == KeyAction.FrameSelection: TWEEN_CAMERA.release()
  else: TWEEN_CAMERA.abandon()
  if handle.isNone: SLOT_NONE else: cint(handle.get)


proc nimKeyUp(code: cstring) {.exportc.} =
  ## Take one key release, so whatever it was moving stops.
  let key = keyFor($code)
  if key.isSome: INTERACTION_PAGE.releaseKey(key.get)


proc nimReleaseKeysAll() {.exportc.} =
  ## Let go of every held key, for page that has stopped being told about releases.
  ##   Window losing focus, tab going to background; without it camera moves forever.
  INTERACTION_PAGE.releaseKeysAll()


proc nimDriveHeld(seconds: cfloat) {.exportc.} =
  ## Move camera by every held key, for one frame of `seconds`.
  ##   See `interaction.driveHeld`.
  ##   Abandons tween only when something is held, so frame with no key down leaves ease
  ##   alone.
  if INTERACTION_PAGE.keys_held.len == 0: return
  INTERACTION_PAGE.driveHeld(CAMERA_PAGE, float(seconds), SELECTION_PAGE.len > 0)
  TWEEN_CAMERA.abandon()


proc nimFocusHandle(): cint {.exportc.} =
  ## Report which object keyboard stands on, or `SLOT_NONE`.
  if INTERACTION_PAGE.index_focus.isSome: cint(INTERACTION_PAGE.index_focus.get) else: SLOT_NONE


proc nimTapSlop(): cfloat {.exportc.} = cfloat(PIXELS_TAP_SLOP)
  ## Report how far press may move and still be press; see `interaction.PIXELS_TAP_SLOP`.

proc nimTwistSlop(): cfloat {.exportc.} = cfloat(RADIANS_TWIST_SLOP)
  ## Report how far two fingers may turn before twist rolls.
  ##   See `interaction.RADIANS_TWIST_SLOP`.

proc nimPixelsNotch(): cfloat {.exportc.} = cfloat(PIXELS_NOTCH)
  ## Report how much wheel travel page counts as one notch; see `interaction.PIXELS_NOTCH`.

proc nimFactorDollyNotch(): cfloat {.exportc.} = cfloat(FACTOR_DOLLY_NOTCH)
  ## Report how much one notch scales distance to pivot; see `interaction.FACTOR_DOLLY_NOTCH`.

proc nimBeginPress(now: cfloat) {.exportc.} =
  ## Forward to `interaction.beginPress`; every press goes through it, camera ones too.
  interaction.beginPress(INTERACTION_PAGE, float(now))


proc nimIsClick(now: cfloat): bool {.exportc.} =
  ## Forward to `interaction.isClick`.
  ##   Reached directly only for press over empty space.
  ##     That press begins no drag and has no `nimEndDrag` to report through.
  isClick(INTERACTION_PAGE, float(now))


proc nimBeginDrag(arming_ordinal: cint, now: cfloat): bool {.exportc.} =
  ## Forward to `interaction.beginDrag`.
  ##   Arming as ordinal rather than flag: three of them, two reachable from mouse.
  ##   `nimDragArmingOnDwell` names one touch uses.
  let arming = MenuArming(clamp(int(arming_ordinal), ord(low(MenuArming)), ord(high(MenuArming))))
  interaction.beginDrag(INTERACTION_PAGE, arming, float(now))


proc nimUpdateDrag(now: cfloat) {.exportc.} =
  ## Forward to `interaction.updateDrag`.
  ##   Once per frame, after `nimUpdateHover`, before frame reading preview is built,
  ##   order `main.renderFrame` runs them in.
  interaction.updateDrag(INTERACTION_PAGE, SCENE_PAGE, float(now))


proc nimCancelDrag() {.exportc.} =
  ## Forward to `interaction.cancelDrag`.
  interaction.cancelDrag(INTERACTION_PAGE)


proc nimDragActive(): bool {.exportc.} = INTERACTION_PAGE.is_dragging
  ## Report whether drag is in progress.

proc nimBackOut(
  is_help_open, is_menu_top_open, is_editing, is_menu_selection_shown: bool
): cint {.exportc.} =
  ## Report what one press of Escape sheds, as `interaction.BackOut` ordinal, or -1 for nothing.
  ##   Page reports what its markup holds, and gesture and selection are read here.
  ##   Order is `interaction.backOut`'s, which desktop's `handleEvent` asks too.
  var standing: set[BackOut]
  if is_help_open: standing.incl BackOut.Help
  if is_menu_top_open: standing.incl BackOut.MenuTop
  if INTERACTION_PAGE.isGesturing: standing.incl BackOut.Gesture
  if is_editing: standing.incl BackOut.Edit
  if is_menu_selection_shown: standing.incl BackOut.MenuSelection
  if SELECTION_PAGE.len > 0: standing.incl BackOut.Selection
  let shed = backOut(standing)
  if shed.isSome: cint(ord(shed.get)) else: -1

proc nimDragSourceHandle(): cint {.exportc.} = cint(INTERACTION_PAGE.index_source)
  ## Report object drag started from; meaningful only while `nimDragActive()`.
  ##   Mirrors `interaction.index_source`, field already paired with that guard.

proc nimDragTint(): FlatBuffer {.exportc.} =
  ## Report colour rubber-band wears right now, as `[r, g, b]` triple.
  ##   From `interaction.inkOfDrag`, so this file keeps no copy of operation-to-ink table.
  ##   View over `FLAT_TINT`, refilled per frame of drag.
  # Bind colour once: `let` of it aliases on JS, so three reads share one slot (read in JS).
  let
    ink = inkOfDrag(INTERACTION_PAGE, SCENE_PAGE.inkNext)
    tint = ink.colour
  FLAT_TINT.fill3(tint.red, tint.green, tint.blue)


proc nimDragComet(width, height: cint): FlatBuffer {.exportc.} =
  ## Report drag band's head flat, `[x0, y0, x1, y1, ...]`, as one closed path.
  ##   For overlay to fill over band.
  ##   View over `FLAT_COMET`, refilled per frame of drag.
  ##   Shaped by `outline.cometFor`, aimed from where drag source is drawn.
  ##     Source drawn includes plane's creation anchor.
  ##     It aims at this module's cursor rather than presentation layer's.
  ##     Geometry belongs on side owning gesture.
  ##   Empty where no drag is in flight, source's anchor is behind eye, or cursor rests on
  ##   anchor.
  if not INTERACTION_PAGE.is_dragging: return FLAT_COMET.emptied
  # Read through frame's overlay extent and frame's placement of source.
  #   Runs per frame of every drag; fresh extent and matrix, or placing again, would be paid
  #   each time. `placeEdited` first, for edit landing since frame.
  placeEdited()
  ensureViewOverlay(int(width), int(height))
  let anchor = anchorFor(placements[INTERACTION_PAGE.index_source], SCALE_OVERLAY)
  if anchor.isNone: return FLAT_COMET.emptied
  let screen = projectToScreen(VIEW_PROJECTION_OVERLAY, int(width), int(height), anchor.get)
  if not screen.isInFront: return FLAT_COMET.emptied
  let comet = cometFor(screen, INTERACTION_PAGE.cursor)
  if comet.isNone: return FLAT_COMET.emptied
  for i, point in comet.get:
    FLAT_COMET[2*i] = float32(point.x)
    FLAT_COMET[2*i+1] = float32(point.y)
  FLAT_COMET.used = 2 * len(comet.get)
  FLAT_COMET.view


proc nimMenuMetrics(): seq[float32] {.exportc.} =
  ## Report sizes choice menu is drawn at.
  ##   Wedge height, label padding, corner rounding, border thickness, centre-dot radius.
  ##   Opacity of offered wedge then unoffered one follows.
  ##   Same arrangement `nimOverlayMetrics` uses for outline's sizes.
  @[
    float32(HEIGHT_MENU_WEDGE), float32(PADDING_MENU_WEDGE),
    float32(ROUNDING_MENU_WEDGE), float32(WIDTH_MENU_WEDGE_BORDER),
    float32(RADIUS_MENU_CENTRE),
    float32(ALPHA_MENU_WEDGE), float32(ALPHA_MENU_UNOFFERED),
  ]


proc nimDragMenuOpen(): bool {.exportc.} = INTERACTION_PAGE.menu.isSome
  ## Report whether choice menu is open on drag in progress.

proc nimDragMenuCentre(): FlatBuffer {.exportc.} =
  ## Report where open menu is centred, in canvas pixels, or empty where none is.
  ##   View over `FLAT_MENU_CENTRE`, refilled per frame menu is open.
  if INTERACTION_PAGE.menu.isNone: return FLAT_MENU_CENTRE.emptied
  FLAT_MENU_CENTRE.fill2(float32(INTERACTION_PAGE.menu.get.x), float32(INTERACTION_PAGE.menu.get.y))


proc nimDragMenuLabels(): seq[cstring] {.exportc.} =
  ## Name every wedge, in `DragChoice` order, order layout below is in.
  for choice in DragChoice: result.add(cstring(label(choice)))


proc nimDragMenuLayout(): FlatBuffer {.exportc.} =
  ## Lay open menu out, three floats per wedge in `DragChoice` order.
  ##   Centre x and y in canvas pixels, then offered as 1 or 0.
  ##   Flat as `nimSelectionOutline` is, view over `FLAT_MENU` refilled per frame menu is
  ##   open.
  ##   No hue: label wears `--ink`; `interaction.ink` answers for rubber-band and
  ##   drawer's legend.
  ##   Empty where no menu is open.
  if INTERACTION_PAGE.menu.isNone: return FLAT_MENU.emptied
  let
    centre = INTERACTION_PAGE.menu.get
    over = destination(INTERACTION_PAGE)
    is_pair_live =
        over.isSome and over.get != INTERACTION_PAGE.index_source and
        SCENE_PAGE.isAlive(over.get) and SCENE_PAGE.isAlive(INTERACTION_PAGE.index_source)
  for choice in DragChoice:
    let
      at = anchorWedge(centre, choice)
      is_offered =
        choice == DragChoice.More or
        (is_pair_live and isOffered(
          choice, SCENE_PAGE.geometryAt(INTERACTION_PAGE.index_source),
          SCENE_PAGE.geometryAt(over.get),
        ))
    let base = 3 * ord(choice)
    FLAT_MENU[base] = float32(at.x)
    FLAT_MENU[base+1] = float32(at.y)
    FLAT_MENU[base+2] = float32(ord(is_offered))
  FLAT_MENU.used = 3 * (ord(DragChoice.high) + 1)
  FLAT_MENU.view


proc nimDragMenuHighlighted(): cint {.exportc.} =
  ## Report which wedge cursor stands in as `DragChoice` ordinal, or `SLOT_NONE` at centre.
  ##   From `interaction.choosing`, same call release resolves through and preview is shaped
  ##   from.
  let choice = INTERACTION_PAGE.choosing
  if choice.isNone: SLOT_NONE else: cint(ord(choice.get))


proc nimEndDrag(now: cfloat): DragResult {.exportc.} =
  ## End drag in progress, applying whatever release resolved to.
  ##   Straight into `interaction.endDrag` for everything it reports.
  ##     It adds only this build's business: birth clock, selection, history entry.
  ##   `scene.toText` reads labels same on both backends; `$toCstring` is empty under JS.
  let outcome = interaction.endDrag(INTERACTION_PAGE, SCENE_PAGE, LANGUAGE_PAGE, float(now))
  if outcome.index_clicked.isSome:
    # Report press that never moved rather than act on it.
    #   Replace or join selection is shift key's to say, and caller reads that.
    return DragResult(
      created_handle: SLOT_NONE,
      clicked_handle: cint(outcome.index_clicked.get),
    )
  if outcome.index_created.isSome:
    let handle = outcome.index_created.get
    stampBorn(handle, float(now))
    SELECTION_PAGE.selectOnly(handle)
    recordEdit()
    return DragResult(
      created_handle: cint(handle),
      message: toShown(outcome.message),
      clicked_handle: SLOT_NONE,
    )
  if outcome.choice == some(DragChoice.More) and outcome.operands.isSome:
    # Select both operands in drag order, which apply section reads as m then n.
    #   Way out of gesture's three operations into rest of catalogue.
    SELECTION_PAGE.selectOnly(outcome.operands.get.source)
    SELECTION_PAGE.toggle(outcome.operands.get.destination)
    return DragResult(
      created_handle: SLOT_NONE,
      message: toShown(outcome.message),
      is_more: true,
      clicked_handle: SLOT_NONE,
    )
  DragResult(
    created_handle: SLOT_NONE,
    message: toShown(outcome.message),
    clicked_handle: SLOT_NONE,
  )


proc nimRuler(height: cint): FlatBuffer {.exportc.} =
  ## Report `[span, pixels]` of scale bar right now; see `camera.rulerFor`.
  ##   View over `FLAT_RULER`, refilled per call. `[0, 0]` where nothing is measured.
  ##   At CSS height, since bar is drawn in pixels pointer works in; see browser scripts.
  CAMERA_PAGE.reach_near = REACH_NEAR
  let (span, pixels) = CAMERA_PAGE.rulerFor(int(height))
  FLAT_RULER.fill2(float32(span), float32(pixels))


proc nimRulerReading(span: cfloat): cstring {.exportc.} =
  ## Report what scale bar claims, as its label reads; see `wording.appendRuler`.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendRuler(line, cursor, LANGUAGE_PAGE, float(span)))


proc nimAnchorScreen(handle, width, height: cint): FlatBuffer {.exportc.} =
  ## Project object's representative point onto screen pixels, as `[x, y, is_in_front]`.
  ##   View over `FLAT_ANCHOR`, refilled per call: asked per frame for band's source and
  ##   for menu's anchor.
  ##   Point `mesh.anchorFor` and `main.drawInteractionOverlay` use.
  ##     So browser's hover ring and drag rubber-band draw as 2D overlay where desktop draws them.
  ##   Object's drawn centre, through anchor-aware `anchorFor`.
  ##     Plane's disc is centred on stored creation anchor.
  ##       So band answering from support would meet plane nowhere on circle.
  ##   `is_in_front` is 0 or 1: caller draws nothing where 0, matching
  ##   `picking.isInFront`.
  ##     Also 0 where handle no longer holds live object.
  ##       Every caller reads handle carried across frames.
  ##       That handle can go stale when object is removed.
  ##   Horizon plane reports middle of view: it has no place in scene.
  ##     So menu goes to centre of frame `outline.outlineFrame` draws around it.
  ##   Duplicated by constraint in `main.anchorOfSelection`; fix both or neither.
  ##   Reads frame's placement, classified and anchored once in frame; see `placements`.
  if not SCENE_PAGE.isAlive(int(handle)): return FLAT_ANCHOR.fill3(0.0'f32, 0.0'f32, 0.0'f32)
  # Place edit landing since frame, so placement read is scene as it stands.
  placeEdited()
  if placements[int(handle)].kind == Case.PlaneEverywhere:
    return FLAT_ANCHOR.fill3(0.5'f32 * float32(width), 0.5'f32 * float32(height), 1.0'f32)
  ensureViewOverlay(int(width), int(height))
  let anchor = anchorFor(placements[int(handle)], SCALE_OVERLAY)
  if anchor.isNone: return FLAT_ANCHOR.fill3(0.0'f32, 0.0'f32, 0.0'f32)
  let screen = projectToScreen(VIEW_PROJECTION_OVERLAY, int(width), int(height), anchor.get)
  FLAT_ANCHOR.fill3(
    float32(screen.x), float32(screen.y), (if screen.isInFront: 1.0'f32 else: 0.0'f32)
  )


proc nimAnchorWorld(handle: cint): FlatBuffer {.exportc.} =
  ## Report object's representative point in world, as `[x, y, z, is_placed]`.
  ##   Same point `nimAnchorScreen` projects, before projection; driven checks read
  ##   depth of zoomed-onto object off it. `is_placed` 0 for dead handle and for plane at
  ##   horizon, which stands nowhere.
  if not SCENE_PAGE.isAlive(int(handle)): return FLAT_ANCHOR_WORLD.fill3(0.0'f32, 0.0'f32, 0.0'f32)
  placeEdited()
  if placements[int(handle)].kind == Case.PlaneEverywhere:
    return FLAT_ANCHOR_WORLD.fill3(0.0'f32, 0.0'f32, 0.0'f32)
  let anchor = anchorFor(placements[int(handle)], SCALE_OVERLAY)
  if anchor.isNone: return FLAT_ANCHOR_WORLD.fill3(0.0'f32, 0.0'f32, 0.0'f32)
  # Read back about world origin: anchor is about overlay's view origin.
  let world = anchor.get.toWorld(SCALE_OVERLAY.origin)
  FLAT_ANCHOR_WORLD.fill3(float32(world.x), float32(world.y), float32(world.z))


proc nimSelectionOutline(
  handle, width, height: cint; progress: cfloat; is_touch: bool; swell: cfloat = 0.0
): seq[float32] {.exportc.} =
  ## Form this object's selection/hover outline and report it flat, for SVG overlay to stroke.
  ##   `[kind, first, second, third, x0, y0, x1, y1, ...]`.
  ##   `kind` is `outline.OutlineKind`'s ordinal.
  ##   Three header handles after it mean whatever that kind needs.
  ##   So overlay reads fixed prefix then points:
  ##
  ##   | Kind      | first        | second        | third         | Points               |
  ##   |-----------|--------------|---------------|---------------|----------------------|
  ##   | 0 `Ring`  | --           | radius        | swept fraction| centre, part swept   |
  ##   | 1 `Rails` | --           | --            | --            | two per drawn piece  |
  ##   | 2 `Loop`  | closed       | --            | --            | around plane         |
  ##   | 3 `Bands` | first closed | first's count | second closed | both bands, in order |
  ##   | 4 `Frame` | closed       | --            | --            | around view          |
  ##
  ##   Point count is whatever is left, except `Bands`, which carries two runs and says
  ##   where first ends.
  ##   `is_touch` says finger is holding and `swell` how far clear of it path stands.
  ##     `nimSwellHold`'s answer, on its own clock; see `interaction.swellHold`.
  ##   `progress` draws outline part-built for press maturing into selection; pass 1 for
  ##   finished one.
  ##     What partial outline looks like is `outline.outlineFor`'s decision.
  ##   Empty where nothing to draw: dead handle, or geometry with no shape.
  ##     Callers read handle carried across frames, so any can go stale when object is removed.
  ##   Shaped from frame's placement, classified and anchored once in frame; see `placements`.
  if not SCENE_PAGE.isAlive(int(handle)): return
  # Place edit landing since frame, so outline shapes scene as it stands.
  placeEdited()
  ensureViewOverlay(int(width), int(height))
  # Kind with handle's current travel, though this call reports no pulse.
  #   Path is identical either way, and shaping whole outline once lets
  #   `nimSelectionPulse` reuse it.
  #   Clock is not advanced here; that stays pulse call's job.
  let travel = CLOCK_PULSE.travelAt(int(handle))
  # Kind straight into shared box pulse call reads back.
  #   Nothing allocates or copies `Outline`.
  if not outlineFor(
    placements[int(handle)],
    SCENE_PAGE.radiusAt(int(handle)),
    SCALE_OVERLAY,
    CAMERA_PAGE,
    VIEW_PROJECTION_OVERLAY,
    int(width),
    int(height),
    BOX_OUTLINE[],
    float(progress),
    is_touch,
    travel = some(travel),
    swell = float(swell),
  ):
    OUTLINE_SHAPED = none(ShapedOutline)
    return

  template outline: Outline = BOX_OUTLINE[]
    ## Read box every shaping fills, in place.

  # Keep this shaping beside what it read, so later call in same frame reads it again.
  OUTLINE_SHAPED = some(
    (
      int(handle), int(width), int(height), float(progress), is_touch, float(swell),
      travel, SETTINGS_OVERLAY_FRAME.get, BOX_OUTLINE,
    ),
  )
  result = @[cfloat(ord(outline.kind)), 0.0'f32, 0.0'f32, 0.0'f32]
  case outline.kind
  of OutlineKind.Ring:
    result[2] = cfloat(outline.radius)
    result[3] = cfloat(outline.fraction)
    result.add([cfloat(outline.centre.x), cfloat(outline.centre.y)])
    if outline.fraction >= 1.0: return  # Whole ring is circle, and has no points to count.
    for i in 0..<outline.countArc:
      let point = outline.pointArc(i)
      result.add([cfloat(point.x), cfloat(point.y)])
  of OutlineKind.Rails:
    for i in 0..<outline.count_segment:
      for point in outline.segments[i]:
        result.add([cfloat(point.x), cfloat(point.y)])
  of OutlineKind.Loop:
    result[1] = (if outline.is_closed: 1.0'f32 else: 0.0'f32)
    for i in 0..<outline.count_point:
      result.add([cfloat(outline.points[i].x), cfloat(outline.points[i].y)])
  of OutlineKind.Bands:
    result[1] = (if outline.are_closed_band[0]: 1.0'f32 else: 0.0'f32)
    result[2] = cfloat(outline.counts_band[0])
    result[3] = (if outline.are_closed_band[1]: 1.0'f32 else: 0.0'f32)
    for side in 0..1:
      for i in 0..<outline.counts_band[side]:
        result.add(
          [
            cfloat(outline.points_band[side][i].x), cfloat(outline.points_band[side][i].y)
          ],
        )
  of OutlineKind.Frame:
    result[1] = 1.0'f32  # Always closed: frame is screen space, never cut by eye.
    for i in 0..<outline.count_frame:
      result.add([cfloat(outline.points_frame[i].x), cfloat(outline.points_frame[i].y)])


proc nimTickPulse(now: cfloat) {.exportc.} =
  ## Take frame's clock reading for every orientation pulse on screen.
  ##   Once per frame, before any `nimSelectionPulse`.
  ##     So each selected object advances by same step.
  ##     Clock ticked per call would hand whole step to first handle asked.
  SECONDS_STEP_PULSE = CLOCK_PULSE.secondsStep(float(now))
  CLOCK_PULSE.tick float(now)


proc nimSelectionLabelAt(handle, width, height: cint): FlatBuffer {.exportc.} =
  ## Report where this object's name label goes, over `FLAT_LABEL`.
  ##   Six floats: `[x, y, is_shown, is_beside, away_x, away_y]`.
  ##   Place is outline's own (`outline.Outline.label_at`), so label sits above path
  ##       actually drawn, swollen or not.
  ##   Reads outline `nimSelectionOutline` just shaped for this handle.
  ##     It reads it wherever it stands in `OUTLINE_SHAPED`, and shapes plain one otherwise.
  ##   `is_shown` 0 for dead handle, no outline, or path with no top to sit above.
  ##   `is_beside` 1 where `x, y` is anchor on line and glue pushes label off it.
  ##     Glue pushes it along `away` by `nimLabelClearance`, measured with its own text.
  ##     See `outline.Outline.is_label_beside`.
  if not SCENE_PAGE.isAlive(int(handle)):
    return FLAT_LABEL.fill6(0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32)
  placeEdited()
  ensureViewOverlay(int(width), int(height))
  let at = int(handle)  #  Hold handle as scene indexes it, read once for every reader below.
  var held = (ref Outline)(nil)
  if OUTLINE_SHAPED.isSome:
    let stored = OUTLINE_SHAPED.get
    if stored.handle == at and stored.width == int(width) and
        stored.height == int(height):
      held = stored.outline
  if held == nil:
    OUTLINE_SHAPED = none(ShapedOutline)
    held = BOX_OUTLINE
    if not outlineFor(
      placements[at],
      SCENE_PAGE.radiusAt(at),
      SCALE_OVERLAY,
      CAMERA_PAGE,
      VIEW_PROJECTION_OVERLAY,
      int(width),
      int(height),
      held[],
    ): return FLAT_LABEL.fill6(0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32)

  template outline: Outline = held[]
    ## Read outline held for this handle, in place.

  # Report nothing where outline carries no label.
  if not outline.has_label:
    return FLAT_LABEL.fill6(0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32)
  FLAT_LABEL.fill6(
    float32(outline.label_at.x),
    float32(outline.label_at.y),
    1.0'f32,
    float32(ord(outline.is_label_beside)),
    float32(outline.label_away_x),
    float32(outline.label_away_y),
  )


proc nimLabelClearance(away_x, away_y, half_width: cfloat): cfloat {.exportc.} =
  ## Report how far label centre stands off line along `away`; see `outline.clearanceBeside`.
  ##   `half_width` is glue's measured text, half.
  cfloat(clearanceBeside(float(away_x), float(away_y), float(half_width)))


proc nimLabelInView(x, y, half_width, width, height: cfloat): FlatBuffer {.exportc.} =
  ## Report where label centred at `x, y` stands with its box wholly inside `width` x `height` view.
  ##   Reports it over `FLAT_LABEL_HELD`; see `outline.labelInView`.
  ##   Two floats, `[x, y]`. `half_width` is glue's measured text, half.
  let held = labelInView(float(x), float(y), float(half_width), float(width), float(height))
  FLAT_LABEL_HELD.fill2(float32(held[0]), float32(held[1]))


proc nimSelectionPulse(
  handle, width, height: cint; progress: cfloat; is_touch: bool; swell: cfloat = 0.0
): seq[float32] {.exportc.} =
  ## Report orientation pulse travelling along this object's outline, flat.
  ##   Run count then each run's point count followed by its points: `[runs, count0, x,
  ##   y, ..., count1, x, y, ...]`.
  ##   Each run is closed path to fill: run tapers, stroke has one width.
  ##   Own call rather than tail on `nimSelectionOutline`, whose format promises points are
  ##   "whatever is left".
  ##     Outline is still shaped once: that call leaves result in `OUTLINE_SHAPED`.
  ##       This reuses it wherever every input matches.
  ##   Takes same `progress`, `is_touch` and `swell` outline was asked for.
  ##     So pulse lies on path actually drawn; swollen outline's pulse swells with it.
  ##   Empty for anything with no orientation: point, horizon plane, dead handle, no
  ##   shape; see `outline.outlineFor`.
  ##   Clock is advanced whether or not run came out.
  ##     Returning early on empty run deadlocks line.
  ##       Every phase starts at 0; `samplePulse` clamps on open path.
  ##       So rail at phase 0 yields nothing, which would skip advance, for ever.
  ##     Plane's loop is closed and wraps, so only lines would stall.
  ##   Mirrors `main.drawSelectionOutline`.
  if not SCENE_PAGE.isAlive(int(handle)): return
  placeEdited()
  ensureViewOverlay(int(width), int(height))
  let
    travel = CLOCK_PULSE.travelAt(int(handle))
    at = int(handle)  #  Hold handle as scene indexes it, read once for every reader below.
  var held = (ref Outline)(nil)
  if OUTLINE_SHAPED.isSome:
    let stored = OUTLINE_SHAPED.get
    if stored.handle == at and stored.width == int(width) and
        stored.height == int(height) and stored.progress == float(progress) and
        stored.is_touch == is_touch and stored.swell == float(swell) and
        stored.travel == travel and stored.settings == SETTINGS_OVERLAY_FRAME.get:
      held = stored.outline
  if held == nil:
    # Reuse shared box, dropping its entry: stale key must not outlive overwrite.
    OUTLINE_SHAPED = none(ShapedOutline)
    held = BOX_OUTLINE
    if not outlineFor(
      placements[at],
      SCENE_PAGE.radiusAt(at),
      SCALE_OVERLAY,
      CAMERA_PAGE,
      VIEW_PROJECTION_OVERLAY,
      int(width),
      int(height),
      held[],
      float(progress),
      is_touch,
      travel = some(travel),
      swell = float(swell),
    ): return

  template outline: Outline = held[]
    ## Read outline held for this handle, in place.

  # Advance against length this outline came out at; see `selection.PulseClock`.
  #   Orbiting then changes where comet wraps and never how fast it travels.
  CLOCK_PULSE.advance(int(handle), outline, SECONDS_STEP_PULSE)
  if outline.count_run_pulse == 0: return
  result = @[cfloat(outline.count_run_pulse)]
  for run in 0..<outline.count_run_pulse:
    result.add cfloat(outline.counts_pulse[run])
    for i in 0..<outline.counts_pulse[run]:
      result.add([cfloat(outline.pulses[run][i].x), cfloat(outline.pulses[run][i].y)])


proc nimSetCountingShaped(is_counting: bool) {.exportc.} = setCountingShaped(is_counting)
  ## Open or close tally of outlines shaped, for driven checks; see `outline.setCountingShaped`.

proc nimCountShaped(): cint {.exportc.} = cint(countShaped())
  ## Report how many outlines were shaped since tally last opened; see `outline.countShaped`.

proc nimSetCountingKinds(is_counting: bool) {.exportc.} = setCountingKinds(is_counting)
  ## Open or close tally of classifications, for driven checks; see `objects.setCountingKinds`.

proc nimCountKinds(): cint {.exportc.} = cint(countKinds())
  ## Report classifications made since tally last opened; see `objects.countKinds`.



#[ Fingers ]#

func placed(x, y: cfloat): ScreenPosition = ScreenPosition(x: float(x), y: float(y))
  ## Place finger that page reports, in pixels of canvas.


proc nimFingerLand(id: cint; x, y, now: cfloat; width, height: cint) {.exportc.} =
  ## Take finger that came down on view; see `fingers.land`.
  ##   Picks on spot, not in frame: which object finger took decides whole gesture.
  ##   Two fingers grip through frame's placements and overlay: pick under each is full pick.
  case FINGERS_PAGE.land(INTERACTION_PAGE, int(id), placed(x, y))
  of FingerLanding.Lone:
    nimUpdateHover(width, height)
    FINGERS_PAGE.press(INTERACTION_PAGE, float(now))
  of FingerLanding.Pair:
    TWEEN_CAMERA.yieldOrHalt(SELECTION_PAGE.len > 0)
    placeEdited()
    ensureViewOverlay(int(width), int(height))
    INTERACTION_PAGE.grip = some(gripFingers(
      CAMERA_PAGE,
      SCENE_PAGE,
      SCALE_OVERLAY,
      VIEW_PROJECTION_OVERLAY,
      int(width),
      int(height),
      FINGERS_PAGE.pair.get,
      SELECTION_PAGE.len > 0,
      placements,
      TWEEN_CAMERA.reachAimed(CAMERA_PAGE),
    ))
  of FingerLanding.Crowd: discard


proc nimFingerMove(id: cint; x, y, now: cfloat; width, height: cint): bool {.exportc.} =
  ## Follow finger that moved, and report whether next frame must pick hover again.
  ##   See `fingers.move`. Two fingers move camera once in frame; see `nimCarryFingers`.
  let step = FINGERS_PAGE.move(INTERACTION_PAGE, int(id), placed(x, y), float(now))
  if step.motion == FingerMotion.Turning:
    nimCameraTurnAt(cfloat(step.before.x), cfloat(step.before.y), x, y, width, height)
  step.motion == FingerMotion.Building


proc nimCarryFingers(width, height: cint) {.exportc.} =
  ## Move camera so that two fingers stay on what they took, once in frame that either moved.
  ##   See `fingers.takePair` and `interaction.carryGrip`.
  ##   Frame that neither moved in asks no more.
  if not FINGERS_PAGE.is_pair_moved: return
  let pair = FINGERS_PAGE.takePair
  if pair.isNone or INTERACTION_PAGE.grip.isNone: return
  TWEEN_CAMERA.yieldOrHalt(SELECTION_PAGE.len > 0)
  carryGrip(INTERACTION_PAGE.grip.get, CAMERA_PAGE, pair.get, int(width), int(height))


proc nimFingerLift(id: cint, now: cfloat, is_cancelled: bool): cint {.exportc.} =
  ## Take finger away, and report what it ends with, as ordinal of `fingers.FingerLifting`.
  cint(ord(FINGERS_PAGE.lift(INTERACTION_PAGE, int(id), float(now), is_cancelled)))


proc nimIsFingerStanding(id: cint): bool {.exportc.} = FINGERS_PAGE.isStanding(int(id))
  ## Tell whether finger landed on view, and stands there yet.


proc nimFingersRest() {.exportc.} =
  ## Forward to `fingers.rest`, once what lift ended with is done.
  FINGERS_PAGE.rest(INTERACTION_PAGE)


proc nimFingerPlace(): FlatBuffer {.exportc.} =
  ## Report where last press of lone finger landed, as `[x, y]`, for menu to stand beside.
  FLAT_FINGER.fill2(float32(FINGERS_PAGE.place_pressed.x), float32(FINGERS_PAGE.place_pressed.y))


proc nimFingerTap(width, height: cint): cint {.exportc.} =
  ## Pick what tap fell on, and report what it does, as ordinal of `fingers.FingerTap`.
  let place = FINGERS_PAGE.place_pressed
  nimUpdateCursor(cfloat(place.x), cfloat(place.y))
  nimUpdateHover(width, height)
  cint(ord(INTERACTION_PAGE.tapped(SELECTION_PAGE.len > 0)))


proc nimTakeMaturedHold(now: cfloat): cint {.exportc.} =
  ## Forward to `fingers.mature`.
  ##   Handle that long press selects, reported exactly once, or `SLOT_NONE`.
  ##   Frame without press asks no more.
  if INTERACTION_PAGE.hold.isNone: return SLOT_NONE
  let taken = FINGERS_PAGE.mature(INTERACTION_PAGE, float(now))
  if taken.isNone: SLOT_NONE else: cint(taken.get)



#[ Objects Search ]#

proc nimSceneHandlesMatching(query: cstring, kept: seq[cint]): seq[cint] {.exportc.} =
  ## Report how many objects `query` matches, then every handle objects list shows for it.
  ##   Handles come oldest creation first.
  ##   Flat, as `nimSelectionOutline` is: first entry counts matches, and handles follow it.
  ##   List shows what `query` matches, every pick, and `kept`, whatever query says.
  ##     `kept` holds handle of row open for edit, where one is open.
  ##     List rather than sentinel, so page carries no copy of `SLOT_NONE`.
  ##   Rule is `scene.handlesMatching`'s, so window and page list one set.
  doAssert kept.len <= 1, &"At most one row is open for edit; got `{kept.len}`."
  var
    handles: array[OBJECTS_MAX, int]
    handles_kept: seq[int]
  for position in 0..<SELECTION_PAGE.len: handles_kept.add(SELECTION_PAGE.at(position))
  for handle in kept: handles_kept.add(int(handle))
  let counts = SCENE_PAGE.handlesMatching($query, LANGUAGE_PAGE, handles, handles_kept)
  result.add cint(counts.count_matched)
  for position in 0..<counts.count_shown: result.add(cint(handles[position]))


proc nimIsSearching(query: cstring): bool {.exportc.} = isSearching($query)
  ## Report whether `query` holds any word; see `scene.isSearching`.

proc nimShownCounted(shown, total: cint): cstring {.exportc.} =
  ## Say how many objects search leaves listed, of how many scene holds.
  ##   See `wording.appendShownCounted`, which window writes through too.
  readingText(proc(line: var openArray[char], cursor: var int) =
    appendShownCounted(line, cursor, LANGUAGE_PAGE, int(shown), int(total)))



#[ Scene Save/Load Primitives ]#

proc nimSceneMagic(): cstring {.exportc.} = cstring(MAGIC_SCENE)
  ## Report four bytes scene file opens with, for packer in browser scripts.

proc nimSceneReadsMagic(magic: cstring): bool {.exportc.} = isSceneMagic($magic)
  ## Report whether scene file opening with these bytes is one reader takes.
  ##   Rule rather than list in browser scripts: list is what drifts.

proc nimSceneExtension(): cstring {.exportc.} = cstring(EXTENSION_SCENE)
  ## Report extension packer names saved scene file with.

proc nimSceneExtensionsRead(): cstring {.exportc.} =
  ## Report each extension scene file is read under, comma-separated, as picker's `accept`.
  var joined = ""
  for extension in EXTENSIONS_SCENE_READ:
    if len(joined) > 0: joined.add ','
    joined.add extension
  cstring(joined)

proc nimSceneVersion(): cint {.exportc.} = cint(VERSION_SCENE)
  ## Report format version this build writes, for that packer.
  ##   Exported rather than written again in JavaScript; see `scene.MAGIC_SCENE`.
  ##     There literal survives bump, and browser stamps old version onto new content.

proc nimSceneReadsVersion(version: cint): bool {.exportc.} =
  ## Report whether this build can read scene file stamped with this version.
  ##   Rule rather than number: what build reads is range, two literals to drift.
  version >= 0 and version <= int(high(uint8)) and isSceneVersionReadable(uint8(version))

proc nimSceneHasRadius(version: cint): bool {.exportc.} =
  ## Report whether file of this version carries radius after each object's geometry.
  ##   Parser asks this rather than compare against literal; see `scene.isCarryingRadius`.
  version >= 0 and version <= int(high(uint8)) and isCarryingRadius(uint8(version))

proc nimSceneHasShine(version: cint): bool {.exportc.} =
  ## Report whether file of this version carries shines byte after each object's radius.
  ##   Parser skips it; see `scene.isCarryingShine`.
  version >= 0 and version <= int(high(uint8)) and isCarryingShine(uint8(version))


proc nimSceneClear() {.exportc.} =
  ## Discard live scene and start fresh empty one.
  SCENE_PAGE.restoreFrom initScene()
  SELECTION_PAGE.clear()
  HISTORY_PAGE.initHistory(SCENE_PAGE, CAMERA_PAGE)


proc toUpgraded(
  version, ink_ordinal: cint;
  is_visible: bool;
  label: cstring;
  coefficients: seq[float];
  radius: cfloat;
): Option[ObjectSaved] =
  ## Carry parsed fields of one object up from file's version, by chain that `loadScene` walks.
  ##   None where no version could have written object: corrupt or foreign file.
  ##   `radius` is whatever parser read, or anything at all where version wrote none.
  ##     Upgrade chain fills it there.
  var geometry: Multivector
  for b in Basis: geometry[b] = coefficients[ord(b)]
  objectUpgraded(
    ObjectSaved(
      ink_ordinal: int(ink_ordinal),
      is_visible: is_visible,
      label: $label,
      geometry: geometry,
      radius: float(radius),
    ),
    uint8(version),
  )


proc nimSceneTakes(
  version, ink_ordinal: cint;
  is_visible: bool;
  label: cstring;
  coefficients: seq[float];
  radius: cfloat;
): bool {.exportc.} =
  ## Report whether some version could have written object of these parsed fields.
  ##   Parser asks it of every object before live scene is touched, so refused file changes nothing.
  toUpgraded(version, ink_ordinal, is_visible, label, coefficients, radius).isSome


proc nimSceneAddRaw(
  version: cint,
  ink_ordinal: cint,
  is_visible: bool,
  label: cstring,
  coefficients: seq[float],
  radius: cfloat,
  count_total: cint,
  now: cfloat,
) {.exportc.} =
  ## Add one object straight from parsed scene file fields, for load path.
  ##   Presentation layer parses bytes into these fields and calls this once per object, in
  ##   file order, once `nimSceneTakes` passed each of them.
  ##   `count_total` is file's whole object count and `now` this frame's clock.
  ##     So arrival is staggered by `scene.bornReplaying`, same rule desktop stamps with.
  let carried = toUpgraded(version, ink_ordinal, is_visible, label, coefficients, radius)
  doAssert carried.isSome, &"Object must be one that `nimSceneTakes` passes; got `{label}`."
  # Take how many scene holds as this object's position in file.
  #   Scene was cleared before first of these.
  let
    born = bornReplaying(SCENE_PAGE.len, int(count_total), float(now))
    handle = SCENE_PAGE.addObject(
      carried.get.geometry,
      carried.get.label,
      Ink(carried.get.ink_ordinal),
      born,
      radius = carried.get.radius,
    )
  SCENE_PAGE.setVisible(handle, carried.get.is_visible)
  # Stamp rather than leave alone: handle could hold stale reading from earlier occupant.
  stampBorn(handle, born)


proc nimSceneLoaded() {.exportc.} =
  ## Start timeline and colours at scene that file brought, once its last object stands.
  ##   Undo under later edit then goes back to that scene, as desktop's `panel.startAfresh` has it.
  SCENE_PAGE.continueInks()
  HISTORY_PAGE.initHistory(SCENE_PAGE, CAMERA_PAGE)



#[ Frame Stages ]#

const  #  Fix step of clock that turns medians into means.
  MILLISECONDS_STEP_COARSE = 1.0
    ## Hold step of clock at or over which settled figure of row is mean, not median.
    ##   Stage under one step reads 0 in most frames, so median of those frames is 0.
    ##   Mean stays fair: step falls inside stage in share of frames that stage fills
    ##       (repository issue 724).
    ##   Firefox steps 1 ms, and Chromium 0.1 ms.


proc nimMeasureStages(is_wanted: bool) {.exportc.} =
  ## Measure each stage of page's frame, or stop, since panel shows or hides now.
  ##   Times alone: counts of copies slow small copies about three times on page.
  ##   Page closes each frame itself, first in its callback (`nimOpenFrame`).
  ##     Else that callback lies inside frame, and its own work reads as long task of browser.
  ##   Asked in every frame, and answers at once where nothing changed.
  if is_wanted == TALLY_FRAME.isMeasuring: return
  measureActs(is_wanted)
  if not is_wanted:
    TALLY_FRAME.stop()
    return
  TALLY_FRAME.start(is_counting = false)
  TALLY_FRAME.follow(is_closed_by_page = true)


proc nimMeasureSides(is_wanted: bool) {.exportc.} =
  ## Measure each side of algebra boundary, or stop, since its branch opens or shuts now.
  if is_wanted: TALLY_SIDE.start(is_counting = false) else: TALLY_SIDE.stop()


proc nimIsMeasuring(): bool {.exportc.} = TALLY_FRAME.isMeasuring
  ## Report whether stages are measured now.
  ##   Stopped tally keeps readings of last opening, which panel must not show as this one's.

proc nimIsMeasuringSides(): bool {.exportc.} = TALLY_SIDE.isMeasuring
  ## Report whether sides of boundary are measured now, for driven checks.


proc nimOpenFrame() {.exportc.} =
  ## Close last frame and open next one, as first act of page's own callback.
  ##   Tally that follows page keeps no frame through which page was hidden.
  ##     Sides hold no time of whole frame, so absence changes no figure of theirs.
  TALLY_FRAME.frame()
  TALLY_SIDE.frame()


proc nimSkipFrame() {.exportc.} = TALLY_FRAME.skipFrame()
  ## Open next frame and keep no reading of last one, for driven checks that feed frames.


proc nimEnterStage(stage: cint) {.exportc.} = TALLY_FRAME.enter(Stage(stage))
  ## Open stage that script of page brackets: upload, overlay or panels.

proc nimLeaveStage(stage: cint) {.exportc.} = TALLY_FRAME.leave(Stage(stage))
  ## Close stage that `nimEnterStage` opened.


proc nimBeginAct(act: cint, ms_from: float) {.exportc.} = beginAct(Act(act), ms_from)
  ## Open act of person, from press at `ms_from` on page's own clock.

proc nimActTaken(act: cint): float {.exportc.} =
  ## Report what newest act of that kind took, in ms; NaN where none ran since panel opened.
  MILLISECONDS_ACT[Act(act)].get(NaN)


proc isCoarse(): bool =
  ## Tell whether clock of page steps too far for median of short stage.
  TALLY_FRAME.instrument.ms_step.get(0.0) >= MILLISECONDS_STEP_COARSE


proc nimIsClockCoarse(): bool {.exportc.} = isCoarse()
  ## Report whether brackets hold mean, as note above rows says; false before first start.


proc nimFramesRecent(): cint {.exportc.} = cint(framesRecent())
  ## Report how many newest frames short mean of each row covers; see `timings.framesRecent`.


proc nimStageMean(stage, frames: cint; as_own: bool): cfloat {.exportc.} =
  ## Report mean of stage over newest frames that ran it, in ms; NaN where none did.
  ##   Frame that did not run it is left out, as in window's rows: row says what stage costs.
  ##   `as_own` leaves out stages inside it, which is what `build` holds and no row under it names.
  let named = Stage(stage)
  cfloat(TALLY_FRAME.mean(
    Unit.Frame, named, Measure.Time, as_own = as_own, as_ran = true, count = int(frames)
  ).get(NaN))


proc nimStageSettled(stage: cint, as_own: bool): cfloat {.exportc.} =
  ## Report settled figure of stage over kept frames that ran it, in ms; NaN where none did.
  let
    named = Stage(stage)
    settled =
      if isCoarse():
        TALLY_FRAME.mean(
          Unit.Frame, named, Measure.Time, as_own = as_own, as_ran = true
        )
      else:
        TALLY_FRAME.median(
          Unit.Frame, named, Measure.Time, as_own = as_own, as_ran = true
        )
  cfloat(settled.get(NaN))


proc nimSideMean(side, frames: cint): cfloat {.exportc.} =
  ## Report mean of one side of boundary over newest frames, in ms; NaN where none has it.
  ##   Stopped tally keeps readings of last opening, which are none of this one's.
  if not TALLY_SIDE.isMeasuring: return cfloat(NaN)
  cfloat(TALLY_SIDE.mean(
    Unit.Frame, Side(side), Measure.Time, as_ran = true, count = int(frames)
  ).get(NaN))


proc nimSideModules(side: cint): cstring {.exportc.} = Side(side).modules
  ## Name modules that side of boundary runs in, beside name of its row; see `timings.modules`.


proc nimSideSettled(side: cint): cfloat {.exportc.} =
  ## Report settled figure of one side of boundary, in ms; NaN where no frame has it.
  if not TALLY_SIDE.isMeasuring: return cfloat(NaN)
  let settled =
    if isCoarse(): TALLY_SIDE.mean(Unit.Frame, Side(side), Measure.Time, as_ran = true)
    else: TALLY_SIDE.median(Unit.Frame, Side(side), Measure.Time, as_ran = true)
  cfloat(settled.get(NaN))


proc nimFrameMean(frames: cint): cfloat {.exportc.} =
  ## Report mean of whole frame over newest ones, in ms; NaN before first one closed.
  cfloat(TALLY_FRAME.mean(Unit.Frame, Measure.Time, count = int(frames)).get(NaN))


proc partMean(part: Part, count = FRAMES_HISTORY): cfloat =
  ## Read mean of part of frame that no stage names, over newest frames, in ms; NaN without any.
  cfloat(TALLY_FRAME.mean(Unit.Frame, part, Measure.Time, count = count).get(NaN))


proc partSettled(part: Part): cfloat =
  ## Read settled figure of part of frame over frames that tally keeps, in ms.
  if isCoarse(): return partMean(part)
  cfloat(TALLY_FRAME.median(Unit.Frame, part, Measure.Time).get(NaN))


proc nimRestMean(frames: cint): cfloat {.exportc.} = partMean(Part.Rest, int(frames))
  ## Report mean of what no stage holds: display wait, and browser's own work.

proc nimRestSettled(): cfloat {.exportc.} = partSettled(Part.Rest)
  ## Report settled figure of what no stage holds, in ms.

proc nimBrowserMean(frames: cint): cfloat {.exportc.} = partMean(Part.Browser, int(frames))
  ## Report mean of what browser took to render over newest frames, in ms; NaN where none says.

proc nimBrowserSettled(): cfloat {.exportc.} = partSettled(Part.Browser)
  ## Report settled figure of what browser took to render, in ms.


proc nimFrameTimes(): seq[float] {.exportc.} =
  ## Report times of newest frames, oldest first, for line of them; none while nothing measures.
  if not TALLY_FRAME.isMeasuring: return
  result = newSeq[float](FRAMES_HISTORY)
  result.setLen(TALLY_FRAME.times(Unit.Frame, result))


proc nimFrameShares(): FramesShared {.exportc.} =
  ## Report share of frames that took at least each duration of `exceedance.DURATIONS`.
  ##   Counts no frame while nothing measures.
  if not TALLY_FRAME.isMeasuring: return
  result.shares = newSeq[float](BUCKETS)
  result.count_frames = TALLY_FRAME.shares(Unit.Frame, DURATIONS, result.shares)


proc nimFrameKept(age: cint): FrameKept {.exportc.} =
  ## Report one frame that tally keeps, newest at age 0, for driven checks alone.
  let found = TALLY_FRAME.reading(Unit.Frame, int(age))
  if found.isNone: return FrameKept(ms: NaN, name_task: "")
  let kept = found.get
  result = FrameKept(
    ms: kept.whole[Measure.Time].get(NaN),
    ms_start: kept.ms_start,
    ms_rest: kept.rest(Measure.Time).get(NaN),
    ms_browser: kept.ms_browser.get(NaN),
    ms_tasks: kept.ms_tasks.get(NaN),
    ms_scripts: kept.ms_scripts.get(NaN),
    ms_task: NaN,
    name_task: "",
  )
  if kept.task.isSome:
    result.ms_task = kept.task.get.ms
    result.name_task = cstring(kept.task.get.name)


proc nimFrameSlowest(): FrameSlowest {.exportc.} =
  ## Report slowest frame that tally keeps, split between page and browser; empty where none is.
  ##   Rows are means, which dilute one spike past telling whether page authored it.
  ##   Browser's part holds what engine reports: rendering, long tasks, and longest script by name.
  ##     Engine that reports no long tasks says nothing on either.
  let found = TALLY_FRAME.slowest(Unit.Frame)
  if found.isNone: return
  let
    slowest = found.get  # Bound once: each `get` copies whole reading on JS.
    whole = slowest.whole[Measure.Time].get(0.0)
  var milliseconds: array[Stage, float]
  for stage in STAGES_PAGE: milliseconds[stage] = slowest.rows[stage].whole[Measure.Time].get(0.0)
  let
    page = milliseconds.millisecondsOwn
    browser = whole - page

  # Name each stage of page that holds its share, largest first.
  var parts_page: seq[string]
  for stage in milliseconds.stagesNamed:
    parts_page.add slowestPart(
      LANGUAGE_PAGE, $wordingText(LANGUAGE_PAGE, stage.wordingSlowest.get), milliseconds[stage]
    )

  # Name what browser spent its part on, as far as engine says.
  var parts_browser: seq[string]
  template addPart(name: Wording, ms: float) =
    ## Add one part of browser, by its words.
    parts_browser.add slowestPart(LANGUAGE_PAGE, $wordingText(LANGUAGE_PAGE, name), ms)
  if slowest.ms_browser.isSome: addPart(NameSlowestRender, slowest.ms_browser.get)
  if slowest.ms_tasks.isSome:
    if slowest.ms_tasks.get > 0.0: addPart(NameSlowestTasks, slowest.ms_tasks.get)
    else: parts_browser.add $wordingText(LANGUAGE_PAGE, NameSlowestTasksLight)
  if slowest.ms_scripts.get(0.0) > 0.0: addPart(NameSlowestScript, slowest.ms_scripts.get)
  if slowest.task.isSome and slowest.task.get.name.len > 0:
    parts_browser.add slowestPart(
      LANGUAGE_PAGE, slowest.task.get.name, slowest.task.get.ms
    )
  FrameSlowest(
    time: toShown(durationReading(LANGUAGE_PAGE, whole)),
    split: toShown(slowestReading(LANGUAGE_PAGE, page, parts_page, browser, parts_browser)),
  )



#[ Frame Assembly ]#

proc nimBuildFrame(
  aspect, now: cfloat;
  height_pixels: cint;
  is_axes_shown, is_grid_shown: bool;
): FrameData {.exportc.} =
  ## Tessellate every visible object in live scene, at camera's current placement.
  ##   Through same `mesh.addObject` dispatch and `camera` transforms desktop draws through.
  ##     Every object at full colour, as desktop's interactive `assembleMeshes` draws.
  ##   Exceeds sixty-line default.
  ##     Mirrors `main.assembleMeshes`'s two-pass draw-order invariant.
  ##     Packs view-projection plus whole `FrameData`, packaging desktop never needs.
  ##     Splitting packaging out would return partial results across extra boundary for no
  ##     reader benefit.
  ##   Draws `PREVIEW_EDIT` too, tinted `INK_PREVIEW` and muted; see that var.
  ##   Every frame does same work, still or moving.
  ##     It places every object and builds furniture and scene records.
  ##     It flattens all of them for upload.
  # Open stages that panel lists; each bracket asks one flag while nobody reads.
  TALLY_FRAME.enter(Stage.Build)
  TALLY_FRAME.enter(Stage.Camera)
  # Take values that crossed boundary since last frame began, as that frame's.
  RING_CROSSING_PAGE.add(int(nowMilliseconds() / 1000.0), drainCrossings())
  # Guard focus as selection is guarded: handle carried across frames may have died.
  INTERACTION_PAGE.pruneFocus(SCENE_PAGE)
  # Open frame: what last frame derived for its overlay is not this frame's.
  SETTINGS_OVERLAY_FRAME = none(SettingsOverlay)
  OUTLINE_SHAPED = none(ShapedOutline)

  # Carry camera one frame further toward whatever is being worked on, then aim it again.
  #   From what this frame holds, same rule `main.assembleMeshes` applies.
  #   Advancing before `scale` is read keeps furniture extent consistent with where camera
  #   is.
  TWEEN_CAMERA.advance(CAMERA_PAGE, float(now), easeOutCubic)
  # Place every object first, so scene's reach is this frame's before extent reads far clip.
  #   Stage of its own: whole scene's placing side, beside which camera's is small.
  #   Into block frame arenas turn to, so last frame's placements stay readable beside them.
  TALLY_FRAME.leave(Stage.Camera)
  TALLY_FRAME.stage(Stage.Place):
    turnFrame()
    placeScene()
  TALLY_FRAME.enter(Stage.Camera)
  # Move view origin to eye, after ease moved camera, and read eye and frame about it once.
  #   Hand both to every reader: each `eye` or `frame` read lifts motor again; see
  #   `camera.drawExtentFor`.
  #   Written in place, as tuple returned is copy on JS backend.
  #   Motor kept below is one copy of eight floats.
  #     Both were read in emitted JS.
  var
    eye: Position
    frame: FrameCamera
  CAMERA_PAGE.moveOriginViewInto(eye, frame)
  var origin_view: Position
  CAMERA_PAGE.originViewInto(origin_view)
  # Derive sides of view, which nearest reach and cull of every point below both read.
  var bounds: ViewBounds
  bounds.sides.viewSidesInto(CAMERA_PAGE, eye, frame, float(aspect), int(height_pixels))
  # Read local scale once for this frame, before extent reads clip planes off it.
  #   Walks every placement, so here rather than in `ensureViewOverlay`; see `REACH_NEAR`.
  REACH_NEAR = reachNear(placements, SCENE_PAGE, bounds.sides)
  CAMERA_PAGE.reach_near = REACH_NEAR
  # Take framebuffer's height, not window's.
  #   Ribbon's width is measured in pixels drawn, and this build renders at
  #   device-pixel-ratio multiple.
  #   Kept with camera it was derived from, for overlay of this frame; see `SIGHT_FRAME`.
  EXTENT_FRAME.drawExtentInto(CAMERA_PAGE, eye, frame, int(height_pixels), REACH_SCENE)
  let sight: SettingsOverlay = (
    origin_view.x, origin_view.y, origin_view.z, CAMERA_PAGE.motor, CAMERA_PAGE.distance,
    CAMERA_PAGE.degrees_field_of_view, CAMERA_PAGE.reach_near, REACH_SCENE, 0,
    int(height_pixels),
  )
  SIGHT_FRAME = some(sight)

  template scale: DrawExtent = EXTENT_FRAME
    ## Read extent this frame build derived, in place.

  # Recover width of centred box from aspect, since this build is handed that.
  #   Motor is kept first, so hold that aim makes is seen below.
  let
    preview = staged()
    motor_offered = CAMERA_PAGE.motor
  TWEEN_CAMERA.offerAim(
    CAMERA_PAGE,
    SCENE_PAGE,
    SELECTION_PAGE,
    preview,
    scale,
    int(float(aspect) * float(height_pixels)),
    int(height_pixels),
    float(now),
    ANIMATION_SECONDS,
    POINTER_PICK,
    INTERACTION_PAGE.isMovingCamera,
    placements,
  )
  # Read both again only where aim's hold moved camera, so transform draws where it stands.
  #   Sides of view follow, as desktop's `assembleMeshes` derives them past hold, so cull reads
  #       stance frame draws.
  if CAMERA_PAGE.motor != motor_offered:
    (eye, frame) = CAMERA_PAGE.sight
    bounds.sides.viewSidesInto(CAMERA_PAGE, eye, frame, float(aspect), int(height_pixels))
  bounds.viewDepthsInto(CAMERA_PAGE, eye, REACH_SCENE)
  TALLY_FRAME.leave(Stage.Camera)

  # Emit scenery, lattice and axes apart.
  #   Axes are three lines, lattice is however many fog reaches on each plane picked.
  TALLY_FRAME.enter(Stage.Furniture)
  clearMeshes(MESHES_FURNITURE)
  if is_grid_shown:
    TALLY_FRAME.stage(Stage.Grid):
      addLatticesPicked(MESHES_FURNITURE, SCRATCH, scale, SCENE_PAGE, SELECTION_PAGE, placements)
  # Count between two, so figure is lattice's own; see `mesh.addSegmentAcross`.
  let count_grid_segments = MESHES_FURNITURE.ribbons.count
  if is_axes_shown:
    TALLY_FRAME.stage(Stage.Axes):
      addAxes(MESHES_FURNITURE, SCRATCH, scale.extentFurniture, scale)
  TALLY_FRAME.leave(Stage.Furniture)

  # Take whole of scene between scenery and transform: clearing, each walk, and overlay's mark.
  TALLY_FRAME.enter(Stage.Scene)
  let is_tallied = TALLY_FRAME.isMeasuring  # Read once, so whole walk agrees.
  var
    kind_open = none(Stage)
    counts: array[Case, int]  # Objects emitted of each kind, preview and picks apart.
    count_preview, count_selected, count_points_culled = 0
  clearMeshes(MESHES_SCENE)
  # Mark picks once and read mark per handle below; see `selection.markOnto`.
  SELECTION_PAGE.markOnto(MARKS_PICKED)
  defer: SELECTION_PAGE.markOnto(MARKS_PICKED, is_marked = false)
  # Emit horizon plane's dome first, before anything sharing translucent veil pass.
  #   Veil runs draw in append order, unsorted by depth.
  #     So dome first guarantees every ordinary plane's fill blends over it.
  #     See `main.assembleMeshes`.
  #   By-handle "At" accessors rather than `pairs`.
  #     Under JS backend `Object` holds `Scene` by value.
  #     So constructing one per live handle copies entire scene.
  #   To watermark, not capacity: `scene.bound` is high-water mark, which only rises.
  #   Sibling walk below takes same bound.
  #   Placement already answered sky or not, so walks sort on `placements[handle].kind`.
  #     They do not read multivector per handle per walk.
  for handle in 0..<SCENE_PAGE.bound:
    if not SCENE_PAGE.isAlive(handle) or MARKS_PICKED[handle]: continue
    if SCENE_PAGE.isVisible(handle):
      # Index in place, never bind to local; see STYLE.md §7, JS backend.
      #   `let placed = placements[handle]` is deep copy under JS backend, once per object
      #   per frame.
      if placements[handle].kind == Case.PlaneEverywhere:
        if is_tallied: kind_open.turnTo(some(Stage.Sky))
        let progress = animationProgress(float(now), BORNS[handle])
        discard tessellateObject(
          MESHES_SCENE,
          placements[handle],
          SCENE_PAGE.inkAt(handle).colour,
          scale,
          progress,
        )
        inc counts[Case.PlaneEverywhere]

  for handle in 0..<SCENE_PAGE.bound:
    if not SCENE_PAGE.isAlive(handle) or MARKS_PICKED[handle]: continue
    if SCENE_PAGE.isVisible(handle):
      if placements[handle].kind != Case.PlaneEverywhere:
        # Turn before test of view, so point skipped costs its test to points.
        if is_tallied: kind_open.turnTo(LUT_STAGE_BY_CASE[placements[handle].kind])
        # Skip point outside view before it costs emitting, flatten and upload.
        if IS_CULLING and
            not isPointInView(placements[handle], SCENE_PAGE.radiusAt(handle), bounds):
          inc count_points_culled
          continue
        let progress = animationProgress(float(now), BORNS[handle])
        discard tessellateObject(
          MESHES_SCENE,
          placements[handle],
          SCENE_PAGE.inkAt(handle).colour,
          scale,
          progress,
          SCENE_PAGE.radiusAt(handle),
        )
        inc counts[placements[handle].kind]

  # Emit open session's staged geometry, or apply control's preview where none.
  #   One preview for both; `staged` decides order.
  #   Centred on anchor commit stores, so previewed plane stays where previewed.
  #   `preview` read once in prologue; nothing since has touched session.
  if preview.isSome:
    if is_tallied: kind_open.turnTo(some(Stage.Preview))
    # Place here: preview is not handle, so `placeScene` never reaches it.
    let placement_staged = placeObject(preview.get.geometry, preview.get.anchor)
    discard tessellateObject(
      MESHES_SCENE,
      placement_staged,
      INK_PREVIEW.colour.muted(),
      scale,
      radius = preview.get.radius,
    )
    inc count_preview

  # Emit what drag in progress would build, in same preview ink.
  #   Reader learns one "not committed yet" appearance; mirrors
  #   `main.assembleMeshes`.
  if INTERACTION_PAGE.preview.isSome:
    if is_tallied: kind_open.turnTo(some(Stage.Preview))
    let placement_derived = placeObject(
      INTERACTION_PAGE.preview.get.geometry,
      INTERACTION_PAGE.preview.get.anchor,
    )
    discard tessellateObject(MESHES_SCENE, placement_derived, INK_PREVIEW.colour.muted(), scale)
    inc count_preview

  # Emit everything selected last, drawn over cleared depth.
  #   Picked object is then never buried.
  #   Mirrors `main.assembleMeshes`.
  markOverlay(MESHES_SCENE)
  for position in 0..<SELECTION_PAGE.len:
    let handle = SELECTION_PAGE.at(position)
    if not SCENE_PAGE.isAlive(handle) or not SCENE_PAGE.isVisible(handle): continue
    if is_tallied: kind_open.turnTo(some(Stage.Selected))
    if IS_CULLING and not isPointInView(placements[handle], SCENE_PAGE.radiusAt(handle), bounds):
      inc count_points_culled
      continue
    let progress = animationProgress(float(now), BORNS[handle])
    discard tessellateObject(
      MESHES_SCENE,
      placements[handle],
      SCENE_PAGE.inkAt(handle).colour,
      scale,
      progress,
      SCENE_PAGE.radiusAt(handle),
    )
    inc count_selected
  if is_tallied: kind_open.turnTo(none(Stage))
  TALLY_FRAME.leave(Stage.Scene)

  # About view origin, as records and overlay's own matrix are.
  TALLY_FRAME.enter(Stage.Matrix)
  let flat_view = CAMERA_PAGE.initMatrixViewProjection(eye, frame, float(aspect)).flattened
  for index in 0..15: FLAT_VIEW[index] = flat_view[index]
  TALLY_FRAME.leave(Stage.Matrix)

  # Flatten into locals rather than in constructor, so stage brackets it whole.
  TALLY_FRAME.enter(Stage.Flatten)
  flattenDiscsInto(MESHES_SCENE.discs, FLAT_DISC)
  flattenRingsInto(MESHES_SCENE.rings, FLAT_RING)
  flattenDomesInto(MESHES_SCENE.domes, FLAT_DOME)
  flattenVeilRunsInto(MESHES_SCENE.veils, FLAT_RUNS)
  flattenRibbonsInto(MESHES_SCENE.ribbons, FLAT_RIBBON)
  flattenInto(MESHES_SCENE.points, FLAT_POINT)
  flattenRibbonsInto(MESHES_FURNITURE.ribbons, FLAT_FURNITURE)
  TALLY_FRAME.leave(Stage.Flatten)

  result = FrameData(
    ring_records: FLAT_RING.view,
    disc_records: FLAT_DISC.view,
    dome_records: FLAT_DOME.view,
    veil_runs: FLAT_RUNS.view,
    ribbon_vertices: FLAT_RIBBON.view,
    point_vertices: FLAT_POINT.view,
    view_projection: FLAT_VIEW,
    furniture_ribbon_vertices: FLAT_FURNITURE.view,
    is_grown: float(now) >= BORN_LAST + ANIMATION_SECONDS,
    # Eye about view origin, frame shaders measure depth in: its remainder, about zero.
    camera_eye_x: float32(scale.eye.x),
    camera_eye_y: float32(scale.eye.y),
    camera_eye_z: float32(scale.eye.z),
    camera_forward_x: float32(scale.forward.x),
    camera_forward_y: float32(scale.forward.y),
    camera_forward_z: float32(scale.forward.z),
    camera_depth_near: float32(scale.depthNear),
    camera_depth_log: float32(scale.depthLog),
    camera_tangent_half_view: float32(scale.tangentHalfView),
    camera_height_pixels: float32(scale.heightPixels),
    camera_right_x: float32(scale.axisRight.x),
    camera_right_y: float32(scale.axisRight.y),
    camera_right_z: float32(scale.axisRight.z),
    camera_up_x: float32(scale.axisUp.x),
    camera_up_y: float32(scale.axisUp.y),
    camera_up_z: float32(scale.axisUp.z),
    fog_radius_full: float32(radiusFogFullFor(scale.extentFurniture)),
    fog_radius_gone: float32(radiusFogGoneFor(scale.extentFurniture)),
    count_grid_segments: count_grid_segments,
    count_points: counts[Case.PointAt] + counts[Case.PointToward],
    count_points_culled: count_points_culled,
    count_lines: counts[Case.LineThrough] + counts[Case.LineAcross],
    count_planes: counts[Case.PlaneOn],
    count_sky: counts[Case.PlaneEverywhere],
    count_preview: count_preview,
    count_selected: count_selected,
    # Split ribbons in records, veils in whole runs.
    #   Instanced draws take ranges of instances.
    ribbon_over: (if MESHES_SCENE.ribbons.index_overlay.isSome:
      max(0, MESHES_SCENE.ribbons.count - MESHES_SCENE.ribbons.index_overlay.get) else: 0),
    ring_over: (if MESHES_SCENE.rings.index_overlay.isSome:
      max(0, MESHES_SCENE.rings.count - MESHES_SCENE.rings.index_overlay.get) else: 0),
    point_over: countOverlay(MESHES_SCENE.points),
    veil_run_over: (if MESHES_SCENE.veils.index_overlay.isSome:
      max(0, MESHES_SCENE.veils.count - MESHES_SCENE.veils.index_overlay.get) else: 0),
  )
  # Close after record is built: scans of overlay and record itself are part of build too.
  #   No stage under build holds them, so they read in its row for what is left.
  TALLY_FRAME.leave(Stage.Build)
