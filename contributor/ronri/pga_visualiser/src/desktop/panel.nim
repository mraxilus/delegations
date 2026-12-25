## Lay out panels user edits scene and camera through.
##
## Panel holds what GUI needs between frames and scene does not own.
##   Which operands are picked, what open edit is staging, where to export.
##   Everything else is read straight off scene and camera.
##     So there is one source of truth and no synchronisation step.
##
##   |-------------|-------------------------------------------------------------------------|
##   | Panel       | Offers                                                                  |
##   |-------------|-------------------------------------------------------------------------|
##   | Top bar     | Start new object, toggle world furniture, save or load scene.           |
##   | Apply       | Apply any library operation of chosen arity to picked operands, both of |
##   |             | which current selection fills in.                                       |
##   | Diagnostics | Live frame time, vsync, stages of frame, PGA share, memory use of       |
##   |             | program arena, frame arenas and object pool, and all else this binary   |
##   |             | reserves for itself, added up.                                          |
##   | Objects     | Select, show, hide, remove; edit any object's label, colour and         |
##   |             | coefficients through one staged session, shared with composing new one. |
##   | View        | Orbit, pivot, lens, PNG export.                                         |
##   |-------------|-------------------------------------------------------------------------|
##
## Every panel except top bar is collapsing header.
##   Ordered alphabetically and matching browser drawer section for section.
##   Top bar sits outside them all, because its `add` button has to open Objects.
##   Only Objects opens by default: what returning session looks at first.
##     Opening all four buries 3D view.
## Coefficients and radius are staged as doubles, through Dear ImGui's double widget.
##   Edit opened and saved unchanged writes back every bit (`--drive-edit`).
##     Never through 32-bit floats.
##       Two million units out, as demo's HD 222237 b stands, `float32` steps eighth of unit.
##       So unchanged save through them would move object.
##   Drag never rounds to four digits shown, which would move it hundreds of units.
## Multivectors are printed by `scene.formatMultivector` rather than library's `$`.
##   `$` returns fresh heap `string` once per visible item per frame.
##   Atlas carries mathematical bold and subscript blocks library writes basis elements
##   in.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}

import std/[math, options, sequtils, strformat]

import pga
import tallier
import ./[gui, sampler]
import ../pga_visualiser/[
  boundary, camera, exceedance, format, framing, help, history, interaction, mesh, message,
  orrery, picking, ramp, scene, selection, share, tessellate, timings, wording,
]



#[ Panel Configuration ]#

const LANGUAGE_WINDOW* = LANGUAGE_DEFAULT
  ## Name language window shows: default, while table holds one (Article XIII.7).


const  #  Fix panel's widths, inks, rows, margins and chips, and cells of object pool.
  PATH_MAX* = 256  ## Bound length of export path user may type.
  WIDTH_PANEL* = 440.0'f32
    ## Set width panels open at, in pixels.
    ##   Wide enough that six coefficient cells share one line, close to browser drawer's.
    ##   Opening editor must not resize window, so this holds whether or not one is open.
  SPEED_DRAG* = 0.01'f32  ## Set how fast coefficient moves per pixel dragged.
  WIDTH_OBJECT_LINE = WIDTH_KIND_WORD + WIDTH_MULTIVECTOR
    ## Bound one item's shape-and-coefficient line in bytes, redrawn every frame.
    ##   Sized from what two printers filling it declare: shape word then whole multivector.
    ##     Mixed-grade object prints every basis term.
  WIDTH_READING = 32
    ## Bound one reading view section writes, in bytes: magnitude, space and unit.
    ##   `%.4g` writes at most ten bytes, `-1.235e+100`, and unit is one word.
  COEFFICIENTS_PER_ROW = 6
    ## Wrap grade's elements after this many.
    ##   In 4D metric largest grade holds exactly six.
    ##     So every grade fits one line and grid matches browser's grade row.
    ##   Wrap point, not divisor: line's cells share line between however many are on it.
  INK_LABEL = Rgba(red: 0.357, green: 0.400, blue: 0.451, alpha: 1.0)
    ## Draw control's name in this, browser's `--ink-faint`.
    ##   Name is read once, value beside it keeps changing.
  WIDTH_OBJECT_LABEL = 150.0'f32
    ## Set width item row's selectable label spans, leaving three buttons room on line.
  SIZE_SWATCH = 10.0'f32
    ## Draw circle of object's colour this wide before its name, as browser's `.swatch` is.
  ALPHA_OBJECT_HIDDEN = 0.45'f32
    ## Dim hidden item's row to this fraction, matching browser's `.item-row.hidden-item`.
  WIDTH_LABEL_FIELD = 96.0'f32  ## Reserve column left of each field for its name; see `fieldLabel`.
  ROWS_OBJECTS_BELOW = 2
    ## Count rows bounded list leaves below itself, for what has to stay reachable.
    ##   `view` header, plus one so list's own edge is not flush against it.
    ##   Was four while separator and pinned message line stood under `view`.
    ##     Both left when outcome became toast over scene, and list takes room they held.
  ROWS_OBJECTS_LEAST = 6
    ## Set floor on bounded list's height, for window too short to give it more.
    ##   Region smaller than this shows less than one object and scrolls by fractions.
  FRAMES_REVEAL = 4
    ## Bring wanted row into view over this many frames.
    ##   First reaches region of list, second its row, and rest follow panel that grew by them.
  MARGIN_MESSAGE = 60.0'f32
    ## Drop outcome this far below window's top, centred across it.
    ##   Same `max(60px, safe-area-inset-top)` page pins its own toast at, and far enough
    ##   down to clear chip row sitting on `MARGIN_CHIP`.
  MARGIN_CHIP = 16.0'f32
    ## Inset chip row from window's own top and right edges.
    ##   Same inset `?` takes from bottom and right, so two overlays sit on one margin.
  WIDTH_CHIP_MENU = 34.0'f32
    ## Set width of menu's own chip, wider than its one glyph asks for.
    ##   `☰` set at interface size in button sized to it reads as mark rather than as control.
    ##   Browser draws same character on round chip far wider than glyph.
  GAP_CHIP_GROUP = 12.0'f32
    ## Set space between chip row's groups, wider than space inside one.
    ##   Gap is what says which controls belong together, since no box is drawn around them.
    ##   Browser draws its `.toggles` on pill and leans on same gap either side.
  WIDTH_MENU_FIELD = 210.0'f32
    ## Set width of path field inside menu.
    ##   Fixed rather than read from content region.
    ##     Popup sizes itself to what is in it.
    ##     So field asking for what is left would ask before anything had set it.
  WIDTH_TOGGLE_CHIP = 72.0'f32
    ## Set width of one top-bar chip, so `axes` and `grid` read as pair.
    ##   They would otherwise read as two buttons that happen to sit together.
    ##   Fixed rather than measured.
    ##     Browser's own chips are padding around label and come out near this.
    ##     Pair of equal chips is what makes row read as group.
  SPACING_SEGMENT = 8.0'f32
    ## Separate segments of segmented control, matching gap `sameLine` leaves.
  WIDTH_OVERLAY_TEXT = 48  ## Bound length of bar or graph's overlay text, redrawn every frame.
  OFFSET_STAGE_TIME = 188.0'f32
    ## Start column of times in rows of stages, clear of deepest and longest name with its count.
  OFFSET_STAGE_COPIES = 308.0'f32  ## Start column of copies there, clear of `99.99 (99.99)`.
  OFFSET_STAGE_COPIED = 368.0'f32  ## Start column of their size, clear of `99999`.
  WIDTH_TEXT_TALLY = 24  ## Bound count beside name, as `(5038 of 5038)`.
  TEXT_STAGES_MAX = 4096  ## Bound text of those rows that scripted run reads back.
  HEIGHT_CURVE = 96.0'f32
    ## Draw curve of frame times this tall: page's 74 px, at size of window's own letters.
  SIZE_TEXT_CURVE = 12.0'f32  ## Write marks and rules of curve this tall, over plot itself.
  HEIGHT_LEGEND = 8.0'f32  ## Draw ramp of legend this tall.
  HEIGHT_LINE_LEGEND = 16.0'f32  ## Set height of its line, which its two ends are written on.
  STEPS_LEGEND = 48  ## Draw ramp of legend in this many boxes, as page has stops.
  WIDTH_TOGGLE_LOG = 44.0'f32  ## Set width of switch of curve's scale.
  HEIGHT_TIMES = 60.0'f32  ## Draw plot of last frames this tall: page's 40 px, sized as curve is.
  INK_TIMES = Rgba(red: 0.0, green: 0.655, blue: 0.647, alpha: 1.0)
    ## Draw that plot in this, page's `--accent`.
  INK_AXIS = Rgba(red: 0.545, green: 0.588, blue: 0.639, alpha: 1.0)
    ## Draw rules and marks of curve in this, page's `--ink-muted`.
  WIDTH_TEXT_CURVE = 192  ## Bound each line of text beside curve, as split that names six stages.
  INDENT_STAGE = 10.0'f32  ## Move name of stage right by this much for each stage that holds it.
  SPACING_TALLY = 4.0'f32  ## Set count of what stage drew so far after its name.
  STAGES_TALLIED = {
    Stage.Grid, Stage.Points, Stage.Lines, Stage.Planes, Stage.Sky, Stage.Preview, Stage.Selected
  }
    ## Name stages that draw kind of thing, whose rows say how many, as page's do.
  SIZES_POOL_CELL = [14.0'f32, 10.0'f32, 6.0'f32, 4.0'f32, 3.0'f32, 2.0'f32]
    ## Offer sides one object-pool cell may take, in pixels, largest first.
    ##   Chosen against capacity, not fixed: largest cell wraps off bottom of panel at
    ##   today's capacity.
    ##   `sizePoolCell` picks largest that fits `HEIGHT_POOL_MAX`, same rule browser's
    ##   `CELLS_POOL` follows.
  SPACING_POOL_CELL = 1.0'f32
    ## Record how much `gui.poolBar` leaves between two cells, in pixels; see its shim.

  HEIGHT_POOL_MAX = 150.0'f32
    ## Bound how tall object-pool grid may be, in pixels.
    ##   Block taken in at glance beside memory bars, not page to scroll past.
  CHANNELS_POOL_CELL = 3
    ## Count floats one pool cell contributes to `gui.poolBar`'s buffer.
    ##   Red, green, blue, no alpha, since every cell is opaque.
  INK_POOL_FREE = Ink.Grid  ## Draw free object-pool handle in palette's recessive furniture colour.



#[ Type Definitions ]#

type  #  Define staged edit session, resolved object row, and panel's state between frames.
  EditSession* = object  ## Define what open edit is staging, before any of it reaches scene.
    ##   One session at time, in one of two modes; see `handle`.
    handle*: Option[int]  ## Name object being edited; none while composing brand-new object.
    coefficients*: array[Basis, float]  ## Stage multivector, one per basis element.
      ##   Drawn every frame as muted preview.
      ##   Double, as scene holds it, so staging rounds nothing; see module header.
    label*: array[LABEL_MAX, char]  ## Stage label.
      ##   Staged because `gui.inputText` writes straight through pointer, and scene's buffer
      ##     must not change before save.
    index_ink*: cint  ## Stage palette handle.
    radius*: float  ## Stage drawn radius, in world units; see `scene.radiusAt`.

  ObjectRow* = object  ## Define what one object row has resolved about itself.
    ##   Computed once at top of `layoutObject` and handed to each part of row, so three agree.
    handle*: Option[int]  ## Name object backing row; none for composing row.
    is_open*: bool  ## Tell whether this row's edit session is one open.
    is_visible*: bool  ## Tell whether object is shown in 3D view.
    tint*: Rgba  ## Colour row's name draws in.
      ##   Staged where session is open, so recolouring previews itself.

  CurveShown* = object  ## Define what curve of frame times draws, taken as rows of stages are.
    ##   Text is kept as it was taken, since each line of it is composed in memory of its own.
    shares: array[BUCKETS, float]  ## Hold share of frames at duration of each bucket, or over.
    span*: Option[tuple[first, last: int]]
      ## Locate buckets of fastest frame and of slowest; none before first frame.
    axis*: Axis
    is_logarithmic*: bool  ## Tell whether curve reads against decades, which its switch asks.
    count_points*: int  ## Count points that last frame drew, for scripted run.
    count_times*: int  ## Count frames that plot under it drew last, for scripted run.
    marks*: set[0..MARKS.high]  ## Name marks that last frame drew, for scripted run.
    speeds*: set[Speed]  ## Name bands that last frame drew curve in, for scripted run.
    said_axis: Option[tuple[milliseconds: int, is_logarithmic: bool]]
      ## Record what `text_axis` was composed for, so still axis composes nothing.
    text_axis*, text_tail*, text_slowest*, text_split*: array[WIDTH_TEXT_CURVE, char]
    milliseconds_slowest*: array[Stage, float]
      ## Hold time of each stage in slowest frame, which `text_split` was written from.

  StageShown* = object  ## Define figures of one stage, as row shows them until next reading.
    milliseconds*, milliseconds_median*: Option[float]
    copies*, bytes_copied*: Option[float]
    text_tally*: array[WIDTH_TEXT_TALLY, char]
      ## Hold count of what stage drew, as it stands beside name; empty where it draws no kind.
    tint*: Rgba  ## Hold colour that last frame drew name in, for scripted run.

  Panel* = object  ## Define GUI's state between frames.
    is_help_open*: bool  ## Tell whether help panel is showing.
      ##   Closed at startup: reference that opens itself is one returning user closes every
      ##     session.
    path_help: HelpPath  ## Name tab open last frame, whose rows panel is sized to.
    count_help_crossed*: int  ## Count rows whose action ran into its outcome, last frame.
    session*: Option[EditSession]  ## Hold edit in progress, if any.
      ##   Its staged multivector is what `main.assembleMeshes` draws as preview, read later in
      ##     same frame.
    preview*: Option[Preview]  ## Hold what open apply control would build.
      ##   Previewed while reader is choosing, as drag's rubber-band does.
      ##   Written by whichever apply control is on screen, and cleared at top of every frame
      ##     by `layoutPanel`.
      ##     Closed section never writes, which is whole of "shown while choosing".
      ##   Loses to `session` where both stand: session is being typed into.
      ##   Its `Preview.operands` has camera frame result beside its objects.
      ##     See `framing.watched`.
    selection*: Selection  ## List objects picked right now, in pick order.
      ##   Each marked by `main.drawSelectionMarker`.
      ##   Picked through row's checkbox (toggles) or name (picks alone), replaced by every
      ##     construction path.
      ##   Cleared by successful undo or redo, since restored snapshot's handle numbers may not
      ##     match.
    tween_camera*: CameraTween  ## Carry camera toward whatever is being built or edited.
      ##   See `camera.CameraTween`; advanced once per frame by `main.renderFrame`.
    search*: array[LABEL_MAX, char]  ## Hold what reader typed into objects search.
      ##   Buffer `gui.inputSearch` writes straight through, read to its terminator.
    frames_row_wanted*: int
      ## Count frames left that bring row of `add` or menu's `edit` into view.
      ##   Consumed by `layoutObjects`, which opens section and scrolls row into view.
    is_search_focus_wanted*: bool  ## Tell whether `/` asked for objects search since last layout.
      ##   Set by key handler, consumed by `layoutObjects`, which opens section and hands field
      ##     keyboard.
    handles_shown*: array[OBJECTS_MAX, int]  ## List handles search leaves listed, oldest first.
      ##   As `scene.handlesMatching` fills them; valid to `count_shown`.
    count_shown*: int  ## Count how many of `handles_shown` are filled.
    count_matched*: int  ## Count how many of `handles_shown` search matches, rather than keeps.
      ##   Zero while picks still stand is what list's note answers.
    heights_row: array[OBJECTS_MAX, cfloat]  ## Hold height of each row, as last laid out.
    stamps_row: array[OBJECTS_MAX, Option[int]]
      ## Record `scene.revisionPlacingAt` that height of each row was read at.
      ##   None where it was never read, and where row stood open, since its form counts then.
    width_rows: cfloat  ## Hold width that heights were read at; coefficients wrap to it.
    handle_focused*: Option[int]  ## Name object whose row last held keyboard.
      ##   Kept once keyboard leaves list, since Dear ImGui hands it back to same widget.
    count_rows_laid*: int  ## Count rows laid out last frame, for scripted run to bound.
    box_panel*: array[4, cfloat]  ## Locate window that sections stand in, last frame.
    is_panel_folded*: bool  ## Tell whether that window was folded to its title, last frame.
    count_markers_hover*: int
      ## Count markers that hover and focus wore, last frame, for scripted run.
    box_head_apply*: array[4, cfloat]  ## Locate heading of `apply`, last frame.
    box_head_objects*: array[4, cfloat]  ## Locate heading of objects list, last frame.
    is_objects_open*: bool  ## Tell whether that list was laid out, last frame.
    box_add*: array[4, cfloat]  ## Locate chip row's `add`, last frame.
    box_menu_edit*: array[4, cfloat]  ## Locate selection menu's `edit`, last frame.
      ##   Scripted run clicks each box, since headless run has no eye to find it.
    tops_row_open*: array[2, float]  ## Measure top and bottom of row open for edit, last frame.
    box_rows*: array[4, cfloat]  ## Locate region rows scroll in, last frame.
    top_rows*: float  ## Measure how far that region was scrolled, last frame.
    bottom_rows*: float  ## Measure where rows ended in that region's content, last frame.
    is_list_whole*: bool  ## Tell whether to lay out every row, as reference for scripted run.
    stamp_shown*: Option[tuple[
      revision: int, search: array[LABEL_MAX, char], kept: Option[int],
      revision_selection: Option[int]
    ]]
      ## Record what list was last filtered against.
      ##   Scene's revision, search, row kept open and, while searching, selection's revision.
      ##   None before first layout.
      ##   Filtered again only when one of four moves, never per frame.
      ##     Sorting and matching per frame is most of desktop's frame at capacity.
    index_operand_first*: cint  ## Name object picked as left operand.
    index_operand_second*: cint  ## Name object picked as right operand.
    revision_selection_synced*: int  ## Record `selection.revision` apply controls were defaulted
      ##   against.
      ##   `layoutApply` re-derives arity and operands only when selection changes.
      ##     Panel redraws every frame, and unconditional resync would fight reader's later
      ##       manual pick.
    operations*: OperationMemory  ## Remember which operation each arity's picker opens on.
      ##   Carried from last apply.
    index_operation*: cint  ## Name operation picked from catalogue.
    index_arity*: cint  ## Hold arity filter operation picker offers.
    operation_offered*: Option[Operation]
      ## Hold operation that `apply` showed when it was last laid out, for scripted run.
      ##   0 unary, 1 binary, matching `Arity`'s ordinals.
      ##   Filters list rather than greying second operand.
    pointer_pick*: Option[PointerPick]  ## Pick made by pointer since camera was last offered.
      ##   Consumed by `framing.offerAim` next frame: object stays under pointer as camera comes
      ##     in.
    is_menu_selection_shown*: bool  ## Tell whether floating selection menu is on screen.
      ##   See `layoutSelectionMenu`.
      ##   Not derived from selection being non-empty.
      ##     Every construction leaves result selected.
      ##     Menu over each new object would sit in way of next drag.
      ##   Raised by gestures that pick, and lowered by ones that build.
      ##     Browser's `refreshSelectionMenu` and `adoptConstructionSelection` pair does so.
    is_menu_selection_picking*: bool  ## Tell whether that menu's operation picker is revealed.
      ##   Its `apply` button opens it before committing.
    is_menu_selection_hovered*: bool  ## Tell whether pointer was over that menu as last laid out.
      ##   Dear ImGui's own reading, as `gui.wantsMouse` is, so both name one frame.
    is_pointer_outside*: bool  ## Tell whether pointer left window, and has not moved over it since.
    position_menu_selection*: array[2, cfloat]  ## Locate where that menu sits, in window pixels.
    box_menu_selection*: array[4, cfloat]
      ## Locate where that menu was laid out last, as left, top, width and height in window pixels.
      ##   Its size keeps next frame's menu inside view.
      ##   Read by scripted run's verdict, which asks where menu hangs, not where it was asked to.
    anchor_menu_selection*: array[2, cfloat]  ## Place of object menu last followed, likewise.
      ##   Kept between frames.
      ##     Object it follows can pass behind camera.
      ##     Menu that vanished for those frames would be worse than one staying put.
    corner_menu_pointer*: Option[array[2, cfloat]]  ## Locate where pointer that opened menu asked
      ##   its top-left corner to stand.
      ##   Field holds it until first layout turns it into offset below.
    offset_menu_selection*: Option[array[2, cfloat]]  ## Locate where menu's corner stands from
      ##   object's anchor while pointer placed it.
      ##   None where it sits above object.
      ##   Offset rather than fixed spot, so orbiting carries menu with object.
    index_operation_menu*: cint  ## Name operation picked in that menu.
      ##   Own reading: section's list is indexed per arity reader chose there.
      ##     Menu's is always arity selection implies.
    is_grid_shown*: bool  ## Tell whether each picked plane is ruled with lattice.
    is_axes_shown*: bool  ## Tell whether world axes are drawn.
    is_export_requested*: bool  ## Tell whether frame should be written out after drawing.
    is_undo_requested*, is_redo_requested*: bool  ## Tell whether key asked to step timeline.
      ##   Set by key handler and consumed right after layout.
      ##     `handleEvent` has no `History`, and routing button and key through one call
      ##       stops them drifting.
    is_vsync_enabled*: bool  ## Tell whether swap waits for display refresh before returning.
    count_vertices*: int  ## Count vertices that GPU shaded, last frame.
    counts_drawn*: array[Stage, int]
      ## Count objects that each kind drew last frame, and lines of lattices for `Grid`.
      ##   Zero for each stage that draws no kind; counted only while tally of stages runs.
    count_points_culled*: int
      ## Count points of last frame that lay outside view, so row says drawn of standing.
    path_export*: array[PATH_MAX, char]  ## Locate where exported frame is written.
    path_scene*: array[PATH_MAX, char]  ## Locate where scene is saved to and loaded from.
    message*: array[MESSAGE_MAX, char]  ## Report outcome of last action taken.
      ##   Empty where action had nothing to report, which is said by saying nothing.
    said_message*: float  ## Record clock reading `message` was set at.
      ##   Outcome stands `SECONDS_MESSAGE`, fades over `SECONDS_MESSAGE_FADE`, and is gone.
      ##     Sentence is about action reader just took.
      ##     Line pinned to panel's foot outlived its own occasion by whole session.
      ##     Page has always shown its own as toast; this is that, in window.
    is_menu_top_forced*: bool  ## Tell whether to open top menu with no click, for scripted run.
      ##   Headless run has no pointer to press `☰` with, exactly as it has none for help's tabs.
      ##     See `main.--drive-menu`.
    is_menu_top_open*: bool  ## Tell whether top menu showed last frame, for Escape to shed.
    is_list_ink_forced*: bool  ## Tell whether to open edit's colour list with no click.
      ##   For scripted run, as `is_menu_top_forced` opens top menu; see `main.driveEscape`.
    is_menu_top_shut*: bool  ## Tell whether to close top menu at its next draw, as Escape asks.
    count_demo_offered*: int  ## Count sizes menu's demo group offered, last time it was drawn.
      ##   Zero until menu has been opened once.
      ##   Read by scripted run's verdict.
      ##     That is only way headless run can say menu came up with its groups in it.
    room_under_sections*: cfloat  ## Measure height window had left once every section had drawn.
      ##   Negative means what follows sections is off window's bottom.
      ##     Reader then has to scroll window to reach it.
      ##     Written each frame by `layoutPanel`, read by scripted run's verdict.
      ##       Only way headless run can say list long enough to bury rest of panel did not.
    curve*: CurveShown  ## Hold what curve of frame times draws, and slowest frame.
    box_log*: array[4, cfloat]  ## Locate switch of its scale, last frame, for scripted run.
    stages_folded*: set[Stage]  ## Name stages whose rows under them were shut, last frame.
    boxes_name*: array[Stage, array[4, cfloat]]  ## Locate name of each in its row, last frame.
    box_heads_stage*: array[4, cfloat]  ## Locate heads of their columns, last frame.
    unaccounted*: StageShown  ## Hold what build takes and no stage inside it names.
    sides*: array[Side, StageShown]  ## Hold what each side of algebra boundary took.
    is_sides_open*: bool  ## Tell whether rows of both sides showed, last frame.
    box_fold_sides*: array[4, cfloat]  ## Locate name that folds them, last frame.
    milliseconds_frame*: Option[float]
      ## Hold mean of frame that rows of stages take their share of; none before first frame closed.
    stages*: array[Stage, StageShown]  ## Hold figures that rows of stages show.
    said_stages: Option[float]  ## Record clock reading `stages` was taken at; none before first.
    is_text_stages_kept*: bool  ## Tell whether to keep text of those rows, for scripted run.
    text_stages*: array[TEXT_STAGES_MAX, char]  ## Hold that text, as rows drew it.
    bytes_arena_program_used*: int  ## Hold snapshot of program arena's `used`.
    bytes_arena_program_capacity*: int  ## Hold snapshot of program arena's `capacity`.
    bytes_arena_frame_peak*: int  ## Hold snapshot of frame arenas' `peakUsed`: most either held.
    bytes_arena_frame_capacity*: int  ## Hold snapshot of one frame arena's capacity.
    bytes_memory_total*: int  ## Tally every fixed reservation this binary makes.
      ##   Computed where every piece is visible, since `panel` cannot see arenas' backing
      ##     storage.
    counts_share*: CountsShare  ## Hold snapshot of samples pooled over `share.SECONDS_SHARE`.
    counts_crossing*: CountsCrossing
      ## Hold snapshot of values crossing boundary, pooled over same window.
    is_diagnostics_open*: bool  ## Say whether diagnostics section was open last frame.
      ##   Sampler and tally run only while it is, so neither costs what nobody reads.
    box_head_diagnostics*: array[4, cfloat]  ## Locate heading of that section, last frame.
      ##   Scripted run clicks there, since headless run has no eye to find it.


func words*(key: Wording): cstring {.inline.} = wordingText(LANGUAGE_WINDOW, key)
  ## Read words of `key` in language window shows.
  ##   One place names that language for every control, since each control reads through here.


func initPanel*(path_export: string): Panel =
  ## Construct panel with world furniture shown and export aimed at `path_export`.
  result.is_grid_shown = true
  result.is_axes_shown = true
  result.is_vsync_enabled = true
  toChars(path_export, result.path_export)
  toChars($words(NameFileScene) & EXTENSION_SCENE, result.path_scene)


proc say*(panel: var Panel, text: string, now: float) =
  ## Report outcome of action reader just took, timed from `now`.
  ##   One door for every outcome.
  ##     Sentence that arrived by any other route would have no reading to fade from.
  ##     It would stand for rest of session.
  ##   Empty text says nothing rather than raising empty toast -- drag released over empty
  ##   space, say. Page guards its own toast this way (`state.toast`); this is that guard,
  ##   on this side.
  if len(text) == 0: return
  toChars(text, panel.message)
  panel.said_message = now


proc recordEdit*(history: var History, scene: Scene, camera: Camera) =
  ## Commit scene as it stands to undo timeline, as every edit of window does once.
  ##   Timed as act from here until window shows it.
  beginAct(Act.Edit)
  history.record(scene, camera)


func isPending*(row: ObjectRow): bool = row.handle.isNone
  ## Report whether row is composing object that does not exist yet.


func showSelectionMenu*(panel: var Panel) =
  ## Bring floating selection menu up above whatever is picked, closed on picker.
  ##   For pick with no pointer over scene: objects list, keyboard. Every gesture that
  ##   builds calls `hideSelectionMenu`.
  panel.is_menu_selection_shown = true
  panel.is_menu_selection_picking = false
  panel.offset_menu_selection = none(array[2, cfloat])
  panel.corner_menu_pointer = none(array[2, cfloat])


func showSelectionMenuAt*(panel: var Panel, pointer: ScreenPosition) =
  ## Bring floating selection menu up beside `pointer`, as context menu does.
  ##   Menu then keeps its offset from object as camera moves; see `layoutSelectionMenu`.
  panel.showSelectionMenu()
  panel.corner_menu_pointer = some(
    [
      cfloat(pointer.x + PIXELS_INSET_MENU_POINTER), cfloat(pointer.y + PIXELS_INSET_MENU_POINTER),
    ],
  )


func hideSelectionMenu*(panel: var Panel) =
  ## Put floating selection menu away, leaving selection alone.
  panel.is_menu_selection_shown = false
  panel.is_menu_selection_picking = false
  panel.corner_menu_pointer = none(array[2, cfloat])
  panel.offset_menu_selection = none(array[2, cfloat])


func geometry*(session: EditSession): Multivector =
  ## Read what session is staging, as multivector saving it would commit.
  ##   Copy, never conversion: both hold doubles.
  for b in Basis: result[b] = session.coefficients[b]


func stage*(session: var EditSession, geometry: Multivector) =
  ## Load multivector into session, as values its widgets edit.
  ##   Inverse of `geometry`, and only other place two representations meet.
  for b in Basis: session.coefficients[b] = geometry[b]


func staged*(panel: Panel): Option[Preview] =
  ## Resolve what this panel offers as not-yet-committed.
  ##   Open edit session's geometry, else whatever apply control is previewing, else
  ##   nothing.
  ##   Session wins: session is being typed into, preview is passive reading of two
  ##   pickers.
  ##   Sibling is `browser_bridge.staged`; fix both or neither.
  if panel.session.isSome:
    return some(previewStaging(panel.session.get.geometry, panel.session.get.radius))
  panel.preview



#[ Field Layout ]#

proc widthPushField() =
  ## Fit controls that follow to whatever line has left once names have taken their column.
  ##   Field then ends flush with panel's right edge at any width.
  gui.widthPush(gui.contentWidth() - WIDTH_LABEL_FIELD)


func visibilityLabel(is_visible: bool; hide, show: Wording): cstring =
  ## Report word button flipping visibility wears, from pair of keys caller names.
  ##   Takes its pair rather than fixing one.
  ##     Object row and menu over selection each name their own button, and both flip same way.
  ##     Conditional itself is written once.
  if is_visible: words(hide) else: words(show)


proc fieldLabel(name: cstring) =
  ## Name control, to its left, and leave line open for control itself.
  ##   Dear ImGui draws widget's label to its right, which reads backwards.
  ##   Every control below gets hidden ImGui label (`##name`) and its name is written here first.
  ##   `sameLineAt` puts every control in one column.
  gui.textTinted(name, INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
  gui.sameLineAt(WIDTH_LABEL_FIELD)



#[ Objects Panel ]#

proc layoutCoefficientGrid(staged: var array[Basis, float]): Option[Basis] =
  ## Lay out one drag widget per basis coefficient; report which coefficient changed.
  ##   Each under its basis name, at most six per line, each grade starting fresh line.
  ##   Grade comes from library's `grade`, so nothing hardcodes dimension.
  ##     In 4D grades hold 1, 4, 6, 4 and 1 elements, each fitting one line.
  ##   Name above cell, matching browser's `.coeff-grid`.
  ##     Beside costs every cell width of longest name, which forces panel far wider.
  ##   Cells divide line they are on rather than fixed sixth, so grade fills its row.
  ##     Browser's `flex: 1 1 56px` written out.
  ##   `groupBegin`/`groupEnd` makes name and widget advance `sameLine` as one item.
  ##   Only one change is reported per frame, which is all pointer can make.
  # Read width once, before anything is placed.
  #   `contentWidth` reports what is left on current line.
  let width_content = gui.contentWidth()
  for g in Grade.low..Grade.high:
    var count_grade = 0
    for b in Basis:
      if b.grade == g: inc count_grade
    var placed = 0
    for b in Basis:
      if b.grade != g: continue
      let
        column = placed mod COEFFICIENTS_PER_ROW
        count_line = min(COEFFICIENTS_PER_ROW, count_grade - (placed - column))
        width_cell =
          (width_content - float32(count_line - 1) * SPACING_SEGMENT) / float32(count_line)
      if column > 0: gui.sameLine()
      gui.groupBegin()
      gui.widthPush(width_cell)
      # Let name recede and number read, as browser's `--ink-faint` label does.
      gui.textTinted(cstring(LUT_NAME_BY_BASIS[b]), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
      if gui.dragDouble(cstring("##" & LUT_NAME_BY_BASIS[b]), addr staged[b], SPEED_DRAG, 0.0, 0.0):
        result = some(b)
      gui.widthPop()
      gui.groupEnd()
      inc placed


func beginSession*(panel: var Panel, scene: var Scene, handle: Option[int]) =
  ## Open edit session against `handle`, or composing one where handle is none.
  ##   Composing session starts on same auto-label and cycled ink.
  ##     Every other construction path assigns those same two.
  ##     Both are editable before object exists.
  ##   Does not aim camera: session's staged geometry is offered to tween every frame by
  ##   `layoutObjects`.
  ##   Row's edit button opens session through here, and so does `main.driveEdit`.
  var session = EditSession(handle: handle)
  if handle.isSome:
    session.stage scene.geometryAt(handle.get)
    session.label = scene.labelAt(handle.get)
    session.index_ink = cint(scene.inkAt(handle.get))
    session.radius = scene.radiusAt(handle.get)
  else:
    toChars(&"m{scene.len}", session.label)
    session.index_ink = cint(scene.inkNext)
    session.radius = RADIUS_OBJECT_DEFAULT
  panel.session = some(session)


func openPanelTo*(panel: var Panel, scene: var Scene, handle: Option[int]) =
  ## Open edit session on `handle`, or composing one, and bring its row into view.
  ##   Chip row's `add` and selection menu's `edit` stand outside list, so row can be anywhere.
  ##     Row's own edit button calls `beginSession`, since reader already sees that row.
  ##   Mirrors page's function of same name in `drawer.ts`.
  panel.beginSession(scene, handle)
  panel.frames_row_wanted = FRAMES_REVEAL


proc saveSession*(
  panel: var Panel, scene: var Scene, camera: Camera, history: var History, now: float
) =
  ## Commit open session to scene: add object it composes, or write edited one back.
  ##   Records one step of history, and closes session.
  ##   Composed object that full scene has no room for stays open, and message says why.
  ##   Row's save button saves through here, and so does `main.driveEdit`, so driven run
  ##   saves as reader does.
  let
    session = panel.session.get
    geometry = session.geometry
  if session.handle.isNone:
    if scene.isFull:
      panel.say($words(NoteSceneFull), now)
      return
    let handle_added = scene.addObject(
      geometry,
      session.label.toText,
      Ink(session.index_ink),
      now,
      radius = session.radius,
    )
    panel.selection.selectOnly(handle_added)
    panel.hideSelectionMenu()  # Built something; see `showSelectionMenu`.
    panel.say(addedMessage(LANGUAGE_WINDOW, session.label.toText), now)
  else:
    scene.setGeometryAt(session.handle.get, geometry)
    scene.labelAt(session.handle.get) = session.label
    scene.setInk(session.handle.get, Ink(session.index_ink))
    scene.setRadius(session.handle.get, session.radius)
    panel.say(savedMessage(LANGUAGE_WINDOW, session.label.toText), now)
  history.recordEdit(scene, camera)
  panel.session = none(EditSession)


proc layoutSessionFields(panel: var Panel, is_pending: bool) =
  ## Lay out label, colour and coefficient controls open session stages.
  ##   Everything writes into session, never scene; nothing lands until save.
  widthPushField()
  fieldLabel(words(NameRowLabel))
  discard gui.inputText("##label", panel.session.get.label.toCstring, cint(LABEL_MAX))
  # Offer categorical run alone.
  #   Structural handles belong to furniture, and combo counts positions within run.
  #   Dear ImGui reads names while combo is drawn, so they stand on stack.
  var
    index_categorical = cint(categoricalIndex(Ink(panel.session.get.index_ink)))
    names_ink: array[COUNT_INK_CATEGORICAL, cstring]
  for index, name in names_ink.mpairs: name = nameInk(LANGUAGE_WINDOW, inkCategorical(index))
  fieldLabel(words(NameRowInk))
  if panel.is_list_ink_forced: gui.openCombo("##colour")
  if gui.combo(
    "##colour",
    addr index_categorical,
    addr names_ink[0],
    cint(COUNT_INK_CATEGORICAL),
  ):
    panel.session.get.index_ink = cint(ord(inkCategorical(int(index_categorical))))
  # Size reads for point alone; line and plane take theirs from camera and horizon.
  #   Bounds of widget hold drag alone, so typed size is held here before frame's rows save it.
  fieldLabel(words(NameRowSize))
  discard gui.dragDouble(
    "##size",
    addr panel.session.get.radius,
    SPEED_DRAG,
    RADIUS_OBJECT_LEAST,
    RADIUS_OBJECT_MOST,
  )
  panel.session.get.radius = radiusHeld(panel.session.get.radius)
  gui.tooltip words(TipRowRadius)
  gui.widthPop()
  gui.textTinted(words(NameRowCoefficients), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
  gui.sameLine()
  gui.helpMarker(
    if is_pending: words(NoteCoefficientsNew)
    else: words(NoteCoefficientsEdit),
  )
  discard layoutCoefficientGrid(panel.session.get.coefficients)


proc layoutObjectName(panel: var Panel, scene: var Scene, row: ObjectRow) =
  ## Lay out row's leading checkbox and its name.
  ##   Checkbox toggles membership, as browser's row checkbox does.
  ##     Second and third object join in pick order, which names operands m and n.
  ##   Name picks that one alone.
  ##     Browser gets single-select from canvas click, which this build has no equivalent of.
  var is_selected = (not row.isPending) and row.handle.get in panel.selection
  gui.disabledPush(row.isPending)  # Nothing to select until it exists.
  if gui.checkbox("", addr is_selected):
    panel.selection.toggle(row.handle.get)
    panel.showSelectionMenu()  # Picking from list is picking.
  gui.disabledPop()
  gui.tooltip words(TipRowSelect)
  gui.sameLine()

  let label_shown =
    if row.is_open: panel.session.get.label.toCstring
    else: scene.labelAt(row.handle.get).toCstring
  gui.swatch(SIZE_SWATCH, row.tint.red, row.tint.green, row.tint.blue)
  gui.sameLine()
  gui.textColorPush(row.tint.red, row.tint.green, row.tint.blue)
  if gui.selectable(label_shown, is_selected, WIDTH_OBJECT_LABEL) and not row.isPending:
    if is_selected and panel.selection.len == 1: panel.selection.clear()
    else: panel.selection.selectOnly(row.handle.get)
    panel.showSelectionMenu()
  gui.textColorPop()


proc layoutObjectButtons(
  panel: var Panel,
  scene: var Scene,
  camera: Camera,
  history: var History,
  row: ObjectRow,
  now: float,
): bool =
  ## Lay out row's actions; report whether user asked for object to go.
  ##   Longer than sixty-line default.
  ##     Run's whole width has to be measured before any of it is placed.
  ##     So buttons cannot move out without measuring twice.
  ##   Buttons end flush against panel's right edge, as browser's row does.
  ##     They form one column down list; `buttonSmallWidth` measures run first.
  let
    label_commit =
      if row.is_open: words(NameRowCommit) else: words(NameRowEdit)
    width_buttons =
      gui.buttonSmallWidth(label_commit) +
      (
        if row.is_open: gui.buttonSmallWidth(words(NameRowDiscard)) + SPACING_SEGMENT
        else: 0.0'f32
      ) +
      (
        if row.isPending or row.is_open: 0.0'f32
        else:
          gui.buttonSmallWidth(visibilityLabel(row.is_visible, NameRowHide, NameRowShow)) +
              gui.buttonSmallWidth(words(NameRowRemove)) + 2.0'f32 * SPACING_SEGMENT
      )
  gui.alignRight(width_buttons)
  if gui.buttonSmall(label_commit):
    if not row.is_open: beginSession(panel, scene, row.handle)
    else: saveSession(panel, scene, camera, history, now)
  gui.tooltip(if row.is_open: words(TipRowCommit) else: words(TipRowEdit))

  if row.is_open:
    # Abandon session: composing row vanishes with nothing added, editing row reverts.
    #   Scene was never touched, so this only drops session.
    gui.sameLine()
    if gui.buttonSmall(words(NameRowDiscard)): panel.session = none(EditSession)
    gui.tooltip(
      if row.isPending: words(TipRowDiscardNew) else: words(TipRowDiscardEdit)
    )

  # Offer hide and remove only where no session is open.
  #   They act on object as scene holds it, which open session is staging replacement for.
  #   Offering them mid-edit invites acting on one version while looking at another.
  #   Absent for composing row, whose object does not exist yet.
  if not (row.isPending or row.is_open):
    gui.sameLine()
    if gui.buttonSmall(visibilityLabel(row.is_visible, NameRowHide, NameRowShow)):
      scene.setVisible(row.handle.get, not row.is_visible)
      history.recordEdit(scene, camera)
    gui.tooltip words(TipRowVisible)
    gui.sameLine()
    result = gui.buttonSmall(words(NameRowRemove))
    gui.tooltip words(TipRowRemove)


proc layoutObjectDescription(panel: Panel, scene: var Scene, row: ObjectRow) =
  ## Lay out row's shape word and coefficients, on one line.
  ##   Built into stack buffer rather than `string`, since every visible item redraws this
  ##   every frame.
  ##   Kind word first on same line, matching browser's `point: 3e1 - 2e2`; two lines
  ##   would double every row's height.
  let geometry_shown =
    if row.is_open: panel.session.get.geometry else: scene.geometryAt(row.handle.get)
  var line: array[WIDTH_OBJECT_LINE, char]
  let description = buildChars(line):
    appendChars(line, cursor, "  ")
    describeKind(geometry_shown, line, cursor, LANGUAGE_WINDOW)
    appendChars(line, cursor, ": ")
    formatMultivector(geometry_shown, line, cursor)
  # Mono role: line is notation, and its columns are what reader compares row to row.
  #   Same choice page makes for `.object-coefficient`.
  gui.monoPush()
  gui.textWrapped(description)
  gui.monoPop()


proc layoutObject(
  panel: var Panel,
  scene: var Scene,
  camera: Camera,
  history: var History,
  handle: Option[int],
  now: float,
): bool =
  ## Lay out one item's controls; report whether user asked for it to be removed.
  ##   None `handle` lays out composing row: same shape, values from session.
  ##     It has no buttons acting on object that exists (hide, remove).
  ##   Hidden item's row dims rather than disappearing: `alphaPush`, not `disabledPush`.
  ##     So it stays readable and its show button clickable.
  ##   Orchestrator over row's three parts: name, actions on it, what it says.
  let is_pending = handle.isNone
  gui.idPush(if is_pending: cint(OBJECTS_MAX) else: cint(handle.get))
  defer: gui.idPop()

  let row = block:
    let is_open = is_pending or
        (panel.session.isSome and panel.session.get.handle == handle)
    # Bind ink first: `colour` lends, and C++ backend cannot lend from converted temporary.
    let ink = if is_open: Ink(panel.session.get.index_ink) else: scene.inkAt(handle.get)
    ObjectRow(
      handle: handle,
      is_open: is_open,
      is_visible: is_pending or scene.isVisible(handle.get),
      tint: ink.colour,
    )
  if not row.is_visible: gui.alphaPush(ALPHA_OBJECT_HIDDEN)
  defer:
    if not row.is_visible: gui.alphaPop()

  layoutObjectName(panel, scene, row)
  result = layoutObjectButtons(panel, scene, camera, history, row, now)
  layoutObjectDescription(panel, scene, row)
  if row.is_open: layoutSessionFields(panel, is_pending)
  gui.separator()


func positionFocused(panel: Panel): Option[int] =
  ## Find where list holds row that last held keyboard; none where search or removal took it out.
  if panel.handle_focused.isNone: return
  for position in 0..<panel.count_shown:
    if panel.handles_shown[position] == panel.handle_focused.get: return some(position)


proc layoutRows(
  panel: var Panel; scene: var Scene; camera: Camera; history: var History; now: float
): Option[int] =
  ## Lay out each listed row that reader sees or keyboard can reach, and leave room for others.
  ##   Reports row whose removal was asked for.
  ##   Newest first, as browser lists them.
  ##   Height of row is read as it is laid out, and stands until its geometry or width of region
  ##       changes.
  ##     Coefficients wrap, so rows differ, and only laying one out says its height.
  ##     So row whose height is unknown is laid out wherever it stands.
  ##     Load of scene costs one frame of whole list, or two where scroll bar comes or goes and
  ##         takes width.
  ##   Row open for edit has no height that stands, since form grows as it is used.
  ##   Keyboard reaches rows that nobody sees, and Dear ImGui moves it between laid out widgets.
  ##     So row that holds it is laid out, with row before and row after, for Tab and arrows.
  ##     So are first and last, which Tab, Home and End reach, and rows that key of page searches.
  ##   Hot path, once for each frame, and measured in `PROVENANCE.md`.
  ##     Linear in listed rows: comparisons alone, for each row left out.
  ##     Bounded by height of region: rows laid out, whose widgets are whole cost.
  ##     Allocates nothing of its own.
  let
    width = gui.contentWidth()
    height_view = gui.windowBox()[3]
    edge_top = gui.scrollTop()
    edge_bottom = edge_top + height_view
    position_focused = panel.positionFocused
    sought = gui.focusSought()
  if width != panel.width_rows:
    panel.width_rows = width
    for stamp in panel.stamps_row.mitems: stamp = none(int)
  panel.count_rows_laid = 0

  var
    top = gui.cursorTop()
    room = 0.0'f32  # Height of rows left out since last one laid out.
  for position in countdown(panel.count_shown - 1, 0):
    let
      handle = panel.handles_shown[position]
      height = panel.heights_row[handle]
      is_open = panel.session.isSome and panel.session.get.handle == some(handle)
      is_measured =
        not is_open and panel.stamps_row[handle] == some(scene.revisionPlacingAt(handle))
      is_shown = top + height >= edge_top and top <= edge_bottom
      is_end = position in [0, panel.count_shown - 1]
      is_beside_focus =
        position_focused.isSome and abs(position - position_focused.get) <= 1
      # Widen span by one view, since key lands on nearest row, which can stand past it.
      is_sought =
        sought.isSome and top + height >= sought.get.top - height_view and
        top <= sought.get.bottom + height_view
      is_reached = is_shown or is_end or is_beside_focus or is_sought
    if is_measured and not (is_reached or panel.is_list_whole):
      top += height
      room += height
      continue
    if room > 0.0: gui.rowsSkip(room)
    room = 0.0
    top = gui.cursorTop()
    if layoutObject(panel, scene, camera, history, some(handle), now): result = some(handle)
    if is_open:
      panel.tops_row_open = [float(top), float(gui.cursorTop())]
      if panel.frames_row_wanted > 0: gui.scrollTo(top)
    inc panel.count_rows_laid
    let bottom = gui.cursorTop()
    # Keep last row that matches, since earlier one can hold place that keyboard had last frame.
    if gui.isFocusWithin(top, bottom): panel.handle_focused = some(handle)
    panel.heights_row[handle] = bottom - top
    panel.stamps_row[handle] =
      if is_open: none(int) else: some(scene.revisionPlacingAt(handle))
    top = bottom
  panel.bottom_rows = float(top)


proc refreshShown(panel: var Panel, scene: Scene) =
  ## Filter list against search again, where scene, search, selection or row kept open has
  ##   moved.
  ##   Selection and row open for edit stay whatever search says, as on page.
  ##     They count only while something is typed, since blank search lists everything anyway.
  let
    is_searching = isSearching(panel.search)
    kept =
      if panel.session.isSome and is_searching: panel.session.get.handle
      else: none(int)
    revision_selection = if is_searching: some(panel.selection.revision) else: none(int)
    stamp = (
      revision: scene.revision, search: panel.search, kept: kept,
      revision_selection: revision_selection,
    )
  if panel.stamp_shown == some(stamp): return
  var
    handles_kept: array[OBJECTS_MAX+1, int]
    count_kept = 0
  if is_searching:
    for position in 0..<panel.selection.len:
      handles_kept[count_kept] = panel.selection.at(position)
      inc count_kept
  if kept.isSome:
    handles_kept[count_kept] = kept.get
    inc count_kept
  let counts = scene.handlesMatching(
    panel.search,
    LANGUAGE_WINDOW,
    panel.handles_shown,
    handles_kept.toOpenArray(0, count_kept - 1),
  )
  panel.count_shown = counts.count_shown
  panel.count_matched = counts.count_matched
  panel.stamp_shown = some(stamp)


proc layoutSearch(panel: var Panel, scene: var Scene) =
  ## Lay out search over objects list, then what it leaves: count, and `select all`.
  ##   Above list's scrolling region, so it stays put however far list runs.
  ##     Page pins its own under heading: two mechanisms, one rule, as heading itself has.
  ##   Count and `select all` show only while search narrows, as on page.
  ##   List is filtered between field and count, so both read what was typed this frame.
  ##   Field leaves room for widest count there can be, so it never jumps as count changes.
  var widest: array[32, char]
  let
    text_widest = buildChars(widest):
      appendShownCounted(widest, cursor, LANGUAGE_WINDOW, OBJECTS_MAX, OBJECTS_MAX)
    width_rest =
      if isSearching(panel.search):
        gui.textWidth(text_widest) + gui.buttonSmallWidth(words(NameListSelect)) +
            2.0'f32 * SPACING_SEGMENT
      else: 0.0'f32
  if panel.is_search_focus_wanted:
    gui.focusNext()
    panel.is_search_focus_wanted = false
  gui.widthPush(gui.contentWidth() - width_rest)
  discard gui.inputSearch(
    "##search", words(NameListSearch), panel.search.toCstring, cint(LABEL_MAX)
  )
  gui.widthPop()
  gui.tooltip words(TipListSearch)
  panel.refreshShown(scene)
  if not isSearching(panel.search): return

  var line: array[32, char]
  let shown = buildChars(line):
    appendShownCounted(line, cursor, LANGUAGE_WINDOW, panel.count_shown, scene.len)
  gui.sameLine()
  gui.textTinted(shown, INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
  gui.sameLine()
  gui.disabledPush(panel.count_shown == 0)
  if gui.buttonSmall(words(NameListSelect)):
    # Rows in order shown, newest first, after picks already made, so operands reader picked
    #   stay first.
    var picked: array[OBJECTS_MAX, int]
    for position in 0..<panel.count_shown:
      picked[position] = panel.handles_shown[panel.count_shown-1-position]
    panel.selection.addAll picked.toOpenArray(0, panel.count_shown - 1)
    panel.showSelectionMenu()  # Picking from list is picking.
  gui.disabledPop()
  gui.tooltip words(TipListSelect)


proc revealList(panel: var Panel) =
  ## Scroll panel to region of list just laid out, while row in it is wanted in view.
  if panel.frames_row_wanted == 0: return
  gui.itemReveal()
  dec panel.frames_row_wanted


proc removeRow*(
  panel: var Panel; scene: var Scene; camera: Camera; history: var History; handle: int; now: float
) =
  ## Take object out of scene, as button of its row asks, in one step of undo.
  ##   Drops its session, which has nothing left to commit against.
  # Read label out before removal takes it, so sentence can still name what went.
  let label = scene.labelAt(handle).toText
  scene.removeObject(handle)
  panel.say(removedMessage(LANGUAGE_WINDOW, label), now)
  # Shut menu's picker where one of its operands goes; menu itself stands as it stood.
  if handle in panel.selection: panel.is_menu_selection_picking = false
  panel.selection.pruneDead(scene)
  if panel.session.isSome and panel.session.get.handle == some(handle):
    panel.session = none(EditSession)
  history.recordEdit(scene, camera)


proc layoutObjects*(
  panel: var Panel, scene: var Scene, camera: Camera, history: var History, now: float
) =
  ## Lay out every item search leaves or keeps, plus row being composed if there is one.
  ##   At most one removal per frame, since click lands on one button.
  ##   `now` is forwarded to whichever row commits fresh object, so it animates in.
  var header: array[32, char]
  let label = buildChars(header):
    appendWording(header, cursor, LANGUAGE_WINDOW, NameHeadObjects)
    appendChars(header, cursor, " ")
    appendObjectsHeld(header, cursor, LANGUAGE_WINDOW, scene.len, OBJECTS_MAX)
  # `/`, `add` and `edit` open section whatever reader left it at, since each asks for part of it.
  if panel.is_search_focus_wanted or panel.frames_row_wanted > 0: gui.openNext()
  let was_open = panel.is_objects_open
  panel.is_objects_open = gui.header(label, is_open_first = true)
  panel.box_head_objects = gui.itemBox()
  if not panel.is_objects_open: return
  if not was_open: beginAct(Act.List)

  let is_composing =
    panel.session.isSome and panel.session.get.handle.isNone
  if scene.len == 0 and not is_composing:
    gui.text words(NoteListEmpty)
    panel.is_search_focus_wanted = false  # Nothing to search.
    return
  layoutSearch(panel, scene)

  # Scroll list inside its own region rather than scrolling whole window.
  #   Reader scrolling long list had to scroll all way back up to reach and collapse this header.
  #   Header sits outside region below, so it stays put however far list runs.
  #   Region is as tall as list until window runs out, then scrolls.
  #   Rejected: fixed height, which leaves five-object scene sitting in blank.
  #   Browser answers same rule with `position: sticky` on its own header. Two mechanisms,
  #   one rule: header naming section stays reachable while section's list moves.
  let height_max = max(
    gui.childHeightForRows(cint(ROWS_OBJECTS_LEAST)),
    gui.contentHeight() - gui.childHeightForRows(cint(ROWS_OBJECTS_BELOW)),
  )
  # Region wholly outside panel is not laid out, so it is scrolled to before row is.
  if not gui.childBeginBounded("##objects_list", 0.0, height_max):
    gui.childEnd()
    panel.revealList()
    return

  # Head list with composing row: newest thing here, with no `born` to sort by.
  if is_composing:
    discard layoutObject(panel, scene, camera, history, none(int), now)
    if panel.frames_row_wanted > 0: gui.scrollTo(0.0)
  # Note heads list where nothing matched, above any picks kept, so kept rows never read as
  #   matches.
  if panel.count_matched == 0 and not is_composing:
    gui.textWrapped words(NoteListUnmatched)

  # Filtered once per edit or keystroke, never per frame.
  #   Sorting per frame is most of desktop's CPU frame at capacity; figures in `PROVENANCE.md`.
  panel.box_rows = gui.windowBox()
  panel.top_rows = float(gui.scrollTop())
  let handle_removed = layoutRows(panel, scene, camera, history, now)
  gui.childEnd()
  panel.revealList()
  if handle_removed.isSome: panel.removeRow(scene, camera, history, handle_removed.get, now)



#[ Construct Panel ]#

func offerOperationsOfArity*(
  arity: Arity,
): (array[COUNT_OPERATION, cstring], array[COUNT_OPERATION, Operation], int) =
  ## List catalogue's operations of one arity.
  ##   With notation each is offered under and operation each offered position names.
  ##   Only chosen arity rather than all with second operand greyed.
  ##     Halving catalogue is difference between scanning and hunting.
  ##   Operations beside notations because combo hands back dense position.
  ##     Dense position names nothing once list is filtered.
  ##   `cstring`s point into this build's storage rather than `const` table.
  ##     Combo keeps address of first entry while list is open.
  for operation in Operation:
    if LUT_ARITY_BY_OPERATION[operation] != arity: continue
    result[0][result[2]] = cstring(notationSymbolic(operation))
    result[1][result[2]] = operation
    inc result[2]


func positionLast(panel: Panel, arity: Arity): cint =
  ## Find where list of this arity offers whatever was last applied at it.
  ##   List is filtered per arity, so position in other one names unrelated operation here.
  let (_, offered, count) = offerOperationsOfArity(arity)
  for position in 0..<count:
    if offered[position] == panel.operations.operationLast(arity): return cint(position)


func openArity(panel: var Panel, arity: Arity) =
  ## Offer operations of this arity in `apply`, on whatever was last applied at it.
  panel.index_arity = cint(ord(arity))
  panel.index_operation = panel.positionLast(arity)


func adoptSelectionAsOperands(panel: var Panel, handles: openArray[int], count: int) =
  ## Fill arity and operand pickers in from whatever is selected in 3D view.
  ##   How many are picked names arity, pick order names m and n.
  ##   Only when selection itself changes (see `revision_selection_synced`), so later
  ##   manual pick sticks.
  if panel.selection.revision == panel.revision_selection_synced: return
  panel.revision_selection_synced = panel.selection.revision
  if panel.selection.len == 0: return

  func positionCombo(handles: openArray[int]; count, handle: int): Option[cint] =
    ## Translate handle back to operand combo's dense position.
    for position in 0..<count:
      if handles[position] == handle: return some(cint(position))

  let arity_implied = panel.selection.impliedArity
  if panel.index_arity != cint(ord(arity_implied)): panel.openArity(arity_implied)
  let position_first = positionCombo(handles, count, panel.selection.at(0))
  if position_first.isSome: panel.index_operand_first = position_first.get
  if panel.selection.len >= 2:
    let position_second = positionCombo(handles, count, panel.selection.at(1))
    if position_second.isSome: panel.index_operand_second = position_second.get


func openSelectionMenuPicker*(panel: var Panel) =
  ## Reveal selection menu's operation picker, on operation last applied at implied arity.
  ##   Shared by that menu's `apply` and by drag wheel's `more…`.
  ##     `more…` lands here rather than in drawer's apply section.
  ##     Sending it to panel buries two objects it just named under every other control;
  ##     see `main.handleEvent`.
  panel.is_menu_selection_shown = true
  panel.is_menu_selection_picking = true
  panel.index_operation_menu = panel.positionLast(panel.selection.impliedArity)


proc applyPickedOperation(
  panel: var Panel;
  scene: var Scene;
  camera: Camera;
  history: var History;
  operation: Operation;
  first, second: int;
  now: float;
) =
  ## Derive fresh object from picked operation and operands, and say what it gave.
  ##   Leaves result solely selected, which carries camera to it through
  ##   `main.offerCameraAim`.
  ##   Operands as handles, not picker positions.
  ##     Apply section reads combos, selection menu reads selection.
  ##     Neither learns other's indexing.
  ##   Unary operation names same handle twice.
  ##   Full scene builds nothing, and message says why, as page's does.
  if scene.isFull:
    panel.say($words(NoteSceneFull), now)
    return
  let
    operand_first = scene[first].geometry
    operand_second = scene[second].geometry
    derived = applyOperation(operation, operand_first, operand_second)
    anchor = creationAnchor(operation, operand_first, operand_second, derived)
    name_first = scene.labelAt(first).toText
    name_second = scene.labelAt(second).toText
    label = notationSubstituted(operation, name_first, name_second)
  panel.operations.remember(operation)
  panel.selection.selectOnly scene.addObject(derived, label, scene.takeInk(), now, anchor)
  history.recordEdit(scene, camera)

  panel.say(derivedMessage(LANGUAGE_WINDOW, label, kindText(LANGUAGE_WINDOW, derived)), now)
  panel.hideSelectionMenu()  # Built something; see `showSelectionMenu`.


proc layoutApply*(
  panel: var Panel, scene: var Scene, camera: Camera, history: var History, now: float
) =
  ## Lay out controls that derive fresh object by applying library operation to operands.
  ##   Longer than sixty-line default.
  ##     One run of controls over one set of offer lists.
  ##     Lists live exactly as long as controls indexing them.
  ##   Object names are `cstring`s borrowed from scene's label storage.
  let is_open = gui.header(words(NameHeadApply), is_open_first = false)
  panel.box_head_apply = gui.itemBox()
  if not is_open: return
  if scene.len == 0:
    gui.text(words(NoteSceneEmpty))
    return

  # Offer every live item by label; `handles` translates combo's dense position back.
  var
    names: array[OBJECTS_MAX, cstring]
    handles: array[OBJECTS_MAX, int]
    count = 0
  for handle, _ in scene.pairs:
    names[count] = scene.labelAt(handle).toCstring
    handles[count] = handle
    inc count

  adoptSelectionAsOperands(panel, handles, count)

  let
    arity_wanted = Arity(panel.index_arity)
    (notations, operations, count_offered) = offerOperationsOfArity(arity_wanted)

  # Offer arity as segmented control rather than dropdown.
  #   Exactly two choices, both worth seeing, one click to switch; matches browser's
  #   `.toggles` pill.
  let lut_name_by_arity =
    [Arity.One: words(NameApplyUnary), Arity.Two: words(NameApplyBinary)]
  fieldLabel(words(NameApplyArity))
  let width_segment = (gui.contentWidth() - SPACING_SEGMENT) / 2.0'f32
  for arity in Arity:
    if arity != Arity.low: gui.sameLine()
    if gui.buttonToggle(
      lut_name_by_arity[arity], panel.index_arity == cint(ord(arity)), width_segment
    ):
      panel.openArity(arity)
  gui.tooltip words(TipApplyArity)

  widthPushField()

  let index_offered = clamp(int(panel.index_operation), 0, count_offered - 1)
  panel.index_operation = cint(index_offered)
  fieldLabel(words(NameApplyOperation))
  discard gui.combo(
    "##operation",
    addr panel.index_operation,
    addr notations[0],
    cint(count_offered),
  )
  gui.tooltip words(TipApplyOperation)
  let
    operation = operations[clamp(int(panel.index_operation), 0, count_offered-1)]
    is_binary = arity_wanted == Arity.Two
  panel.operation_offered = some(operation)

  fieldLabel(words(NameApplyFirst))
  discard gui.combo("##operand_m", addr panel.index_operand_first, addr names[0], cint(count))
  gui.tooltip words(TipApplyFirst)
  if is_binary:
    fieldLabel(words(NameApplySecond))
    discard gui.combo("##operand_n", addr panel.index_operand_second, addr names[0], cint(count))
    gui.tooltip words(TipApplySecond)
  gui.widthPop()

  let
    first = handles[clamp(int(panel.index_operand_first), 0, count-1)]
    second =
      if is_binary: handles[clamp(int(panel.index_operand_second), 0, count-1)]
      else: first  # Unary ignores second; naming first keeps stale picker reading out.
  # Preview what `apply` would build, from very three readings button passes on.
  #   Preview then cannot name different construction from commit
  #   (`applyPickedOperation`).
  #   Resolved here so it follows pickers as worked; closed section previews nothing.
  panel.preview = scene.previewApplying(operation, first, second)

  if gui.buttonWide(words(NameApplyAct), gui.contentWidth()):
    applyPickedOperation(panel, scene, camera, history, operation, first, second, now)



#[ View Panel ]#

func commitDistance*(panel: var Panel, camera: var Camera, distance: float) =
  ## Take distance view section's field settled on, and halt standing tween, as page's does.
  ##   Zero or below lands on near limit, through `camera.distanceHeld`, as on page
  ##   (repository issue 632). Typed entry left empty never reaches here: Dear ImGui keeps
  ##   value field held, as page's field does.
  camera.dollyTo distance
  panel.tween_camera.halt()


func commitFieldOfView*(camera: var Camera, degrees: float) =
  ## Take field of view view section's field settled on, held inside its bounds.
  ##   Through `camera.fieldOfViewHeld`, as page's field is (repository issue 632).
  ##   Typed entry passes widget's bounds, which hold drag alone.
  camera.degrees_field_of_view = fieldOfViewHeld(degrees)


proc layoutView*(panel: var Panel, camera: var Camera, speed: float) =
  ## Lay out camera's placement: motor as value, readings derived from it, and lens.
  ##   Motor is value, in grid object's own coefficients stand in. `motorRigid` settles
  ##   typed one on motion it names, so no field can carry camera off rigid.
  ##   Angles are read off motor, and never typed: two numbers name no roll.
  ##   Distance shows only with selection, which frame rule measures it from.
  ##   Speed shows only without, which is when camera flies.
  ##     `speed` is in units per second.
  ##   Typed placement halts standing tween, as page's own fields do; see `halt`.
  ##   World furniture toggles live in `layoutTopBar`, flipped constantly while orbiting.
  if not gui.header(words(NameHeadView), is_open_first = false): return
  gui.textTinted(words(NameViewMotor), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
  gui.tooltip words(TipViewMotor)
  # Changed coefficient alone is written into live motor; fields hold doubles, as motor does.
  #   Motor about world origin, as every reading is; see `camera.stanceWorld`.
  var
    typed = camera.stanceWorld.motor.toMultivector
    staged: array[Basis, float]
  for b in Basis: staged[b] = typed[b]
  let changed = layoutCoefficientGrid(staged)
  if changed.isSome:
    typed[changed.get] = staged[changed.get]
    let settled = motorRigid(typed)
    if settled.isSome:
      camera = camera.placedAtMotor(settled.get)
      panel.tween_camera.halt()

  widthPushField()
  var line: array[WIDTH_READING, char]
  fieldLabel(words(NameViewAzimuth))
  gui.text buildChars(line, appendDegrees(line, cursor, LANGUAGE_WINDOW, camera.azimuth))
  gui.tooltip words(TipViewAzimuth)
  fieldLabel(words(NameViewElevation))
  gui.text buildChars(line, appendDegrees(line, cursor, LANGUAGE_WINDOW, camera.elevation))
  gui.tooltip words(TipViewElevation)
  if panel.selection.len > 0:
    var distance = cfloat(camera.distance)
    fieldLabel(words(NameViewDistance))
    # Leave unbounded at widget, floored by `distanceHeld` on way in.
    #   No ceiling on orbit distance, and one value it may not take is stated in `camera`.
    if gui.dragFloat("##distance", addr distance, 0.05, 0.0, 0.0):
      panel.commitDistance(camera, float(distance))
    gui.tooltip words(TipViewDistance)
  else:
    fieldLabel(words(NameViewSpeed))
    gui.text buildChars(line, appendSpeedLight(line, cursor, LANGUAGE_WINDOW, speed / SPEED_LIGHT))
    gui.tooltip words(TipViewSpeed)

  var field_of_view = cfloat(camera.degrees_field_of_view)
  fieldLabel(words(NameViewLens))
  # Widget bounds drag alone: typed value passes them, and `commitFieldOfView` holds it.
  if gui.dragFloat(
    "##field_of_view",
    addr field_of_view,
    0.2,
    cfloat(DEGREES_FIELD_OF_VIEW_LEAST),
    cfloat(DEGREES_FIELD_OF_VIEW_MOST),
  ):
    commitFieldOfView(camera, float(field_of_view))
  gui.tooltip words(TipViewLens)
  gui.widthPop()



#[ Diagnostics Panel ]#

proc drawAxis(curve: var CurveShown, box: array[4, cfloat]) =
  ## Draw rules and marks of curve under it, in box that `gui.canvas` reserved.
  ##   Rule wears its label under its line at left margin, but foot of plot, where curve starts.
  ##   Mark is dashed line named twice: rate at its top, and duration at its foot.
  let (left, top, width, height) = (box[0], box[1], box[2], box[3])
  proc line(x1, y1, x2, y2: cfloat, alpha: cfloat) =
    ## Stroke one thin line of plot.
    var points = [x1, y1, x2, y2]
    gui.canvasPolyline(
      addr points[0], 2, INK_AXIS.red, INK_AXIS.green, INK_AXIS.blue, alpha, 1.0
    )
  var width_rules = 0.0
  for rule in rules(curve.is_logarithmic):
    let
      up = cfloat(heightAt(rule.share, curve.is_logarithmic))
      y = clamp(round(top + (1.0'f32 - up) * height), top + 0.5'f32, top + height - 0.5'f32)
    line(left, y, left + width, y, 0.18)
    if rule.label.len > 0:
      width_rules =
        max(width_rules, float(gui.canvasTextWidth(cstring(rule.label), SIZE_TEXT_CURVE)))
      gui.canvasText(
        left + 2.0, y + 1.0, cstring(rule.label), SIZE_TEXT_CURVE, INK_AXIS.red, INK_AXIS.green,
        INK_AXIS.blue, 0.75,
      )

  # Measure both labels of each mark, then place each mark whose labels find room.
  var
    labels: array[MARKS.len, array[2, array[8, char]]]
    widths: array[MARKS.len, float]
  for index, mark in MARKS:
    for (at, value, digits) in [(0, mark.rate, 0), (1, mark.milliseconds, 1)]:
      let label = buildChars(labels[index][at]):
        appendFixed(labels[index][at], cursor, value, digits)
      widths[index] = max(widths[index], float(gui.canvasTextWidth(label, SIZE_TEXT_CURVE)))
  curve.marks = {}
  for index, placed in place(widths, float(width), curve.axis.milliseconds, width_rules):
    if not placed.is_shown: continue
    curve.marks.incl index
    let x = left + cfloat(placed.x)
    for dash in 0 ..< int(height / 5.0'f32):
      let y = top + 5.0'f32 * cfloat(dash)
      line(x, y, x, y + 2.0'f32, 0.45)
    for at in 0..1:
      let
        label = cstring(addr labels[index][at][0])
        x_label =
          if placed.is_label_left:
            x - 2.0'f32 - gui.canvasTextWidth(label, SIZE_TEXT_CURVE)
          else: x + 2.0'f32
        y_label = if at == 0: top + 1.0'f32 else: top + height - SIZE_TEXT_CURVE - 1.0'f32
      gui.canvasText(
        x_label, y_label, label, SIZE_TEXT_CURVE, INK_AXIS.red, INK_AXIS.green, INK_AXIS.blue,
        0.75,
      )


proc drawCurve(curve: var CurveShown, box: array[4, cfloat]) =
  ## Draw share of frames under each duration, in one run for each band, in colour of band.
  ##   Run starts where last one ended, so line is whole across change of colour.
  ##   Last point is upper edge of slowest bucket, where each frame is under.
  let (first, last) = curve.span.get
  var
    points: array[2 * (BUCKETS + 1), cfloat]
    count = 0
    speed = speedAt(float(first) * MILLISECONDS_BUCKET)
  template stroke() =
    ## Draw points gathered in colour of their band.
    let colour = LUT_COLOUR_BY_SPEED[speed]
    gui.canvasPolyline(
      addr points[0], cint(count), colour.red, colour.green, colour.blue, 1.0, 1.5
    )
    curve.speeds.incl speed
  curve.count_points = 0
  curve.speeds = {}
  for bucket in first..last+1:
    let
      milliseconds = float(bucket) * MILLISECONDS_BUCKET
      share_below = if bucket > last: 1.0 else: 1.0 - curve.shares[bucket]
      up = heightAt(share_below, curve.is_logarithmic)
      speed_here = if bucket > last: speed else: speedAt(milliseconds)
    points[2*count] = box[0] + cfloat(milliseconds / curve.axis.milliseconds) * box[2]
    points[2*count+1] = box[1] + cfloat(1.0 - up) * box[3]
    inc count
    inc curve.count_points
    if speed_here != speed:
      stroke()
      (points[0], points[1]) = (points[2*count-2], points[2*count-1])
      (count, speed) = (1, speed_here)
  stroke()


template textOrAbsent(line: untyped): cstring =
  ## Read line beside curve, or dash before first frame gave one, as page's rows start.
  ##   Template, so address is taken of caller's own storage; see `scene.toCstring`.
  if line[0] == '\0': words(NameDiagnosticsAbsent) else: line.toCstring


proc layoutCurve(panel: var Panel, now: float) =
  ## Lay out curve that says how often frame runs long, then its axis, switch and tail.
  ##   Same marks, bands, axis and glide as page's, from `exceedance`.
  ##   Axis is eased in each frame, and shares under it are taken five times in second.
  let box = gui.canvas(HEIGHT_CURVE)
  gui.canvasGround(box)
  gui.tooltip words(TipDiagnosticsFrames)
  if panel.curve.span.isSome:
    panel.curve.axis.ease(extentWanted(panel.curve.span.get.last), 1000.0 * now)
    panel.curve.drawAxis(box)
    panel.curve.drawCurve(box)
    let said = some((
      milliseconds: int(round(panel.curve.axis.milliseconds)),
      is_logarithmic: panel.curve.is_logarithmic,
    ))
    if panel.curve.said_axis != said:
      panel.curve.said_axis = said
      toChars(
        axisReading(
          LANGUAGE_WINDOW, panel.curve.axis.milliseconds, panel.curve.is_logarithmic
        ),
        panel.curve.text_axis,
      )
  gui.monoPush()
  gui.text(panel.curve.text_axis.textOrAbsent)
  gui.monoPop()
  gui.sameLine()
  if gui.buttonToggle(words(NameDiagnosticsLog), panel.curve.is_logarithmic, WIDTH_TOGGLE_LOG):
    panel.curve.is_logarithmic = not panel.curve.is_logarithmic
  panel.box_log = gui.itemBox()
  gui.monoPush()
  gui.text(panel.curve.text_tail.textOrAbsent)
  gui.monoPop()


proc layoutTimes(curve: var CurveShown) =
  ## Lay out plot of last frames, newest at right edge, as page draws its own.
  ##   Line starts at first frame since panel opened, and nothing stands before it.
  ##     Plot of Dear ImGui draws frame that never ran as one of 0 ms.
  let box = gui.canvas(HEIGHT_TIMES)
  gui.canvasGround(box)
  gui.tooltip words(TipDiagnosticsFrames)
  curve.count_times = 0
  if not TALLY_FRAME.isMeasuring: return
  var
    times: array[FRAMES_HISTORY, float]
    points: array[2 * FRAMES_HISTORY, cfloat]
    highest = 1000.0 / RATE_FRAME_LEAST  # At least workable rate, so smooth run shows no noise.
  let
    count = TALLY_FRAME.times(Unit.Frame, times)
    first = FRAMES_HISTORY - count
  for position in 0..<count: highest = max(highest, times[position])
  for position in 0..<count:
    let along = float(first + position) / float(FRAMES_HISTORY - 1)
    points[2*position] = box[0] + cfloat(along) * box[2]
    points[2*position+1] = box[1] + cfloat(1.0 - times[position] / highest) * box[3]
  gui.canvasSteps(
    addr points[0], cint(count), INK_TIMES.red, INK_TIMES.green, INK_TIMES.blue, 1.0, 1.5
  )
  curve.count_times = count


proc layoutDiagnosticsFrameTime(panel: var Panel, now: float) =
  ## Lay out "frame time" section.
  ##   Curve of frame times, then rolling plot of them, vsync toggle, current rate, count of
  ##       vertices and slowest frame.
  gui.separatorText words(NameDiagnosticsFrame)
  panel.layoutCurve(now)
  panel.curve.layoutTimes()

  discard gui.checkbox(words(NameDiagnosticsVsync), addr panel.is_vsync_enabled)
  gui.tooltip words(TipDiagnosticsVsync)
  var line: array[WIDTH_OBJECT_LINE, char]
  # Take mean that rows below take, so page and window say one number of one frame.
  let text_frame =
    if panel.milliseconds_frame.isNone: words(NameDiagnosticsAbsent)
    else:
      buildChars(line): appendFrame(line, cursor, LANGUAGE_WINDOW, panel.milliseconds_frame.get)
  gui.monoPush()
  gui.text(text_frame)
  gui.monoPop()
  let text_vertices = buildChars(line):
    appendVertices(line, cursor, LANGUAGE_WINDOW, panel.count_vertices)
  gui.monoPush()
  gui.text(text_vertices)
  gui.monoPop()
  gui.textTinted(words(NameDiagnosticsSlowest), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
  # Wrap split, since frame that several stages share names each of them.
  gui.monoPush()
  gui.sameLine()
  gui.text(panel.curve.text_slowest.textOrAbsent)
  gui.monoPop()
  gui.textTinted(words(NameDiagnosticsSplitWait), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
  gui.monoPush()
  gui.sameLine()
  gui.textWrapped(panel.curve.text_split.textOrAbsent)
  gui.monoPop()


func toWording*(stage: Stage): Wording =
  ## Name words that row of stage shows.
  case stage
  of Stage.Build: NamePhaseBuild
  of Stage.Camera: NamePhaseCamera
  of Stage.Place: NamePhasePlace
  of Stage.Furniture: NamePhaseFurniture
  of Stage.Grid: NamePhaseGrid
  of Stage.Axes: NamePhaseAxes
  of Stage.Scene: NamePhaseScene
  of Stage.Points: NamePhasePoints
  of Stage.Lines: NamePhaseLines
  of Stage.Planes: NamePhasePlanes
  of Stage.Sky: NamePhaseSky
  of Stage.Preview: NamePhasePreview
  of Stage.Selected: NamePhaseSelected
  of Stage.Matrix: NamePhaseMatrix
  of Stage.Flatten: NamePhaseFlatten
  of Stage.Hover: NamePhaseHover
  of Stage.Upload: NamePhaseUpload
  of Stage.Overlay: NamePhaseOverlay
  of Stage.Ui: NamePhaseUi
  of Stage.Events: NamePhaseEvents
  of Stage.Swap: NamePhaseSwap


proc takeCurve(curve: var CurveShown) =
  ## Take shares of frames again, and slowest frame with stages that made most of it.
  ##   Shares walk each frame time that tally keeps, 2,048 at most.
  let count = TALLY_FRAME.shares(Unit.Frame, DURATIONS, curve.shares)
  curve.span = if count > 0: span(curve.shares) else: none(tuple[first, last: int])
  if count > 0:
    toChars(tailReading(LANGUAGE_WINDOW, tail(curve.shares), count), curve.text_tail)

  # Split slowest frame between program and wait for display, and name stages of program.
  let slowest = TALLY_FRAME.slowest(Unit.Frame)
  if slowest.isNone: return
  for stage in Stage:
    curve.milliseconds_slowest[stage] = slowest.get.rows[stage].whole[Measure.Time].get(0.0)
  let
    milliseconds = curve.milliseconds_slowest
    whole = slowest.get.whole[Measure.Time].get(0.0)
    own = milliseconds.millisecondsOwn
  proc toPart(stage: Stage): string =
    ## Write stage as split spells it, with its time in that frame.
    let name = stage.wordingSlowest.get(stage.toWording)
    slowestPart(LANGUAGE_WINDOW, $words(name), milliseconds[stage])
  toChars(durationReading(LANGUAGE_WINDOW, whole), curve.text_slowest)
  toChars(
    slowestReading(
      LANGUAGE_WINDOW,
      own = own,
      parts_own = milliseconds.stagesNamed.mapIt(it.toPart),
      rest = whole - own,
      parts_rest = [
        slowestPart(LANGUAGE_WINDOW, $words(NameSlowestWait), milliseconds[Stage.Swap])
      ],
    ),
    curve.text_split,
  )


func forgetStages(panel: var Panel) =
  ## Clear rows and curve, whose figures are of opening that ended; switch of scale stays.
  if panel.said_stages.isNone: return
  reset(panel.stages)
  reset(panel.unaccounted)
  reset(panel.sides)
  reset(panel.milliseconds_frame)
  panel.curve = CurveShown(is_logarithmic: panel.curve.is_logarithmic)
  panel.said_stages = none(float)


func settled(shown: StageShown): StageShown =
  ## Let settled figure stand in for mean that no newest frame gives, as page's rows do.
  ##   Stage idle for that short is still step that runs, and dash would say it never did.
  result = shown
  if result.milliseconds.isNone: result.milliseconds = result.milliseconds_median


proc takeStages(panel: var Panel, now: float) =
  ## Take figures of each row again, where `MILLISECONDS_READING` passed since last time.
  ##   Runs five times in second, so digits hold still, and other frames only draw them.
  ##   Median walks each frame that tally keeps, once for each row.
  ##   Tally does not measure yet in first frame of opening, so rows stay empty there.
  if not TALLY_FRAME.isMeasuring: return
  if not TALLY_SIDE.isMeasuring: reset(panel.sides)
  if panel.said_stages.isSome and
      abs(now - panel.said_stages.get) * 1000.0 < MILLISECONDS_READING:
    return
  panel.said_stages = some(now)
  let count = framesRecent()
  panel.milliseconds_frame = TALLY_FRAME.mean(Unit.Frame, Measure.Time, count = count)
  panel.curve.takeCurve()
  panel.unaccounted = settled StageShown(
    milliseconds: TALLY_FRAME.mean(
      Unit.Frame, Stage.Build, Measure.Time, as_own = true, as_ran = true, count = count
    ),
    milliseconds_median:
      TALLY_FRAME.median(Unit.Frame, Stage.Build, Measure.Time, as_own = true, as_ran = true),
    copies: TALLY_FRAME.mean(
      Unit.Frame, Stage.Build, Measure.Copies, as_own = true, as_ran = true, count = count
    ),
    bytes_copied: TALLY_FRAME.mean(
      Unit.Frame, Stage.Build, Measure.BytesCopied, as_own = true, as_ran = true, count = count
    ),
  )
  if TALLY_SIDE.isMeasuring:
    for side in Side:
      panel.sides[side] = settled StageShown(
        milliseconds:
          TALLY_SIDE.mean(Unit.Frame, side, Measure.Time, as_ran = true, count = count),
        milliseconds_median: TALLY_SIDE.median(Unit.Frame, side, Measure.Time, as_ran = true),
      )
  for stage in STAGES_WINDOW:
    panel.stages[stage] = settled StageShown(
      milliseconds:
        TALLY_FRAME.mean(Unit.Frame, stage, Measure.Time, as_ran = true, count = count),
      milliseconds_median: TALLY_FRAME.median(Unit.Frame, stage, Measure.Time, as_ran = true),
      copies: TALLY_FRAME.mean(Unit.Frame, stage, Measure.Copies, as_ran = true, count = count),
      bytes_copied:
        TALLY_FRAME.mean(Unit.Frame, stage, Measure.BytesCopied, as_ran = true, count = count),
    )
    if stage in STAGES_TALLIED:
      let
        drawn = panel.counts_drawn[stage]
        standing = if stage == Stage.Points: drawn + panel.count_points_culled else: drawn
      toChars(tallyReading(LANGUAGE_WINDOW, drawn, standing), panel.stages[stage].text_tally)


proc layoutLegend() =
  ## Lay out ramp that rows of stages take their colours from, over share of frame.
  ##   Drawn by same reading as rows, so key cannot disagree with them.
  gui.textTinted(words(NameDiagnosticsRamp), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
  gui.sameLine()
  gui.monoPush()
  gui.text "0"
  gui.sameLine()
  let
    box = gui.canvas(HEIGHT_LINE_LEGEND, room_right = gui.textWidth("1") + SPACING_SEGMENT)
    width = box[2] / cfloat(STEPS_LEGEND)
    top = box[1] + 0.5'f32 * (HEIGHT_LINE_LEGEND - HEIGHT_LEGEND)
  for step in 0..<STEPS_LEGEND:
    let tint = RAMP_TREE_LABEL.colourAt((float(step) + 0.5) / float(STEPS_LEGEND))
    gui.canvasBox(
      box[0] + cfloat(step) * width, top, width, HEIGHT_LEGEND, tint.red, tint.green, tint.blue
    )
  gui.sameLine()
  gui.text "1"
  gui.monoPop()


func rowsShown*(panel: Panel): int =
  ## Count rows of stages that stand under no folded one.
  for stage in STAGES_WINDOW:
    if stage.parent.isNone or stage.parent.get notin panel.stages_folded: inc result


proc layoutFigures(shown: StageShown, tint: Rgba) =
  ## Lay out time, copies and size of copies of one row, each in its column.
  ##   Figure that nobody took shows dash.
  var line_time, line_copies, line_copied: array[WIDTH_OVERLAY_TEXT, char]
  let
    text_time =
      if shown.milliseconds.isNone or shown.milliseconds_median.isNone:
        words(NameDiagnosticsAbsent)
      else:
        buildChars(line_time):
          appendStageTime(
            line_time,
            cursor,
            LANGUAGE_WINDOW,
            shown.milliseconds.get,
            shown.milliseconds_median.get,
          )
    text_copies =
      if shown.copies.isNone: words(NameDiagnosticsAbsent)
      else:
        buildChars(line_copies):
          appendStageAmount(line_copies, cursor, LANGUAGE_WINDOW, shown.copies.get, 0)
    text_copied =
      if shown.bytes_copied.isNone: words(NameDiagnosticsAbsent)
      else:
        buildChars(line_copied):
          let kibibytes = shown.bytes_copied.get / 1024.0
          # Column holds five characters, so size of thousand or more drops its decimal.
          let digits = if kibibytes < 999.95: 1 else: 0
          appendStageAmount(line_copied, cursor, LANGUAGE_WINDOW, kibibytes, digits)
  gui.monoPush()
  gui.sameLineAt(OFFSET_STAGE_TIME)
  gui.textTinted(text_time, tint.red, tint.green, tint.blue)
  gui.sameLineAt(OFFSET_STAGE_COPIES)
  gui.text(text_copies)
  gui.sameLineAt(OFFSET_STAGE_COPIED)
  gui.text(text_copied)
  gui.monoPop()


func tints(shown: StageShown, milliseconds_frame: Option[float]): tuple[label, value: Rgba] =
  ## Read colours of name and of figures off ramp, by share of frame that row took.
  if shown.milliseconds.isNone: return (INK_LABEL, INK_LABEL)
  let share = shown.milliseconds.get / max(milliseconds_frame.get(0.0), 0.001)
  (RAMP_TREE_LABEL.colourAt(share), RAMP_TREE_VALUE.colourAt(share))


proc layoutRow(
  name: Wording; shown: StageShown; milliseconds_frame: Option[float]; depth: int;
  modules = cstring""
) =
  ## Lay out one row that is no stage of its own, as rows of stages are.
  let tint = shown.tints(milliseconds_frame)
  gui.lineIndent(INDENT_STAGE * cfloat(depth) + gui.foldSpacing())
  gui.textTinted(words(name), tint.label.red, tint.label.green, tint.label.blue)
  if modules.len > 0: gui.tooltip modules
  layoutFigures(shown, tint.value)


proc layoutSides(panel: var Panel) =
  ## Lay out second cut of same time: working out where geometry goes, and turning it into vertices.
  ##   Shut at first, since both sides read clock for each object: they are timed only while it
  ##       stands open. Its columns of copies stay empty, since only first cut counts those.
  panel.is_sides_open =
    gui.fold(words(NameDiagnosticsCut), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
  panel.box_fold_sides = gui.itemBox()
  if not panel.is_sides_open: return
  for (side, name) in [(Side.Placing, NamePhasePlacing), (Side.Emitting, NamePhaseEmitting)]:
    layoutRow(name, panel.sides[side], panel.milliseconds_frame, 1, side.modules)


proc layoutDiagnosticsStages(panel: var Panel, now: float) =
  ## Lay out "stages of one frame" section: time and copies of each stage, as tree of them.
  ##   Stage that no kept frame ran keeps its row, with dash, so rows do not jump.
  ##   Row takes colour by its share of frame, off ramp that page's rows take theirs from.
  ##     Wait for display takes none: it is rest of frame and no work, so on calm frame it would
  ##         wear hottest colour of all.
  ##   Stage that holds others folds them, shut at first, as page's branches are.
  gui.separatorText words(NameDiagnosticsStages)
  panel.takeStages(now)
  layoutLegend()
  if panel.is_text_stages_kept: gui.textKeep()
  gui.groupBegin()
  gui.groupBegin()
  gui.lineIndent(OFFSET_STAGE_TIME)
  for (offset, name) in [
    (OFFSET_STAGE_TIME, NameStagesTime),
    (OFFSET_STAGE_COPIES, NameStagesCopies),
    (OFFSET_STAGE_COPIED, NameStagesCopied),
  ]:
    if name != NameStagesTime: gui.sameLineAt(offset)
    gui.textTinted(words(name), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
  gui.groupEnd()
  panel.box_heads_stage = gui.itemBox()
  gui.tooltip words(TipDiagnosticsStages)  # On heads alone, since each row has tooltip of its own.
  for stage in STAGES_WINDOW:
    if stage == Stage.Hover: panel.layoutSides()  # Stands after build, folded or not, as on page.
    # Leave out rows under stage that is folded, and fold rows under each of them.
    if stage.parent.isSome and stage.parent.get in panel.stages_folded:
      panel.stages_folded.incl stage
      continue
    let
      shown = panel.stages[stage]
      (tint_label, tint_value) =
        if stage == Stage.Swap: (INK_LABEL, INK_LABEL)
        else: shown.tints(panel.milliseconds_frame)
    panel.stages[stage].tint = tint_label
    # Set name that folds nothing clear of arrow, so names of one depth stand under each other.
    gui.lineIndent(
      INDENT_STAGE * cfloat(stage.depth) + (if stage.isHolding: 0.0'f32 else: gui.foldSpacing())
    )
    panel.stages_folded.excl stage
    if stage.isHolding:
      if not gui.fold(
        words(stage.toWording), tint_label.red, tint_label.green, tint_label.blue
      ):
        panel.stages_folded.incl stage
    else:
      gui.textTinted(
        words(stage.toWording), tint_label.red, tint_label.green, tint_label.blue
      )
    panel.boxes_name[stage] = gui.itemBox()
    if stage.modules.len > 0: gui.tooltip stage.modules
    if stage in STAGES_TALLIED:
      gui.sameLineGap(SPACING_TALLY)
      gui.textTinted(
        panel.stages[stage].text_tally.toCstring, INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue
      )
    layoutFigures(shown, tint_value)
    if stage == Stage.Matrix:
      layoutRow(NamePhaseUnaccounted, panel.unaccounted, panel.milliseconds_frame, stage.depth)
  gui.groupEnd()
  if panel.is_text_stages_kept: gui.textKept(panel.text_stages)


proc layoutDiagnosticsActs() =
  ## Lay out "acts" section: what newest act of each kind took, from its frame to screen.
  gui.separatorText words(NameDiagnosticsActs)
  gui.tooltip words(TipDiagnosticsActs)
  for act in Act:
    var line: array[WIDTH_OVERLAY_TEXT, char]
    let text =
      if MILLISECONDS_ACT[act].isNone: words(NameDiagnosticsAbsent)
      else:
        buildChars(line): appendDuration(line, cursor, LANGUAGE_WINDOW, MILLISECONDS_ACT[act].get)
    gui.textTinted(words(act.toWording), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
    gui.monoPush()
    gui.sameLine()
    gui.text(text)
    gui.monoPop()


proc layoutDiagnosticsShare(panel: Panel) =
  ## Lay out "PGA share" section: share of busy samples in PGA and on each side of boundary.
  ##   Build that cannot sample says why, in place of every share.
  ##   Values crossing boundary each way follow, as mean for each frame over same window.
  gui.separatorText words(NameDiagnosticsShare)
  when not defined(linux):
    gui.textWrapped words(NoteDiagnosticsShareLinux)
  elif not IS_SAMPLER_BUILT:
    gui.textWrapped words(NoteDiagnosticsShareFrames)
  else:
    let rows = [
      (Owner.Pga, NameDiagnosticsPga, TipDiagnosticsPga),
      (Owner.Algebra, NameDiagnosticsAlgebra, TipDiagnosticsAlgebra),
      (Owner.Boundary, NameDiagnosticsBoundary, TipDiagnosticsBoundary),
      (Owner.Euclidean, NameDiagnosticsEuclidean, TipDiagnosticsEuclidean),
    ]
    for (owner, name, tip) in rows:
      gui.textTinted(words(name), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
      gui.sameLine()
      var line: array[WIDTH_OVERLAY_TEXT, char]
      let text_share =
        if panel.counts_share.busy == 0: words(NoteDiagnosticsShareWaiting)
        else:
          buildChars(line):
            let (percent, samples) = (panel.counts_share.percent(owner), panel.counts_share.busy)
            appendShare(line, cursor, LANGUAGE_WINDOW, percent, samples)
      gui.monoPush()
      gui.text(text_share)
      gui.monoPop()
      gui.tooltip words(tip)
  # Values crossing boundary need no sampler, so they stand on every build.
  let rows_crossing = [
    (Crossing.ToAlgebra, NameDiagnosticsToAlgebra, TipDiagnosticsToAlgebra),
    (Crossing.ToEuclidean, NameDiagnosticsToEuclidean, TipDiagnosticsToEuclidean),
  ]
  for (way, name, tip) in rows_crossing:
    gui.textTinted(words(name), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue)
    gui.sameLine()
    var line: array[WIDTH_OVERLAY_TEXT, char]
    let
      frames = panel.counts_crossing[Crossing.Frames]
      text_crossing =
        if frames == 0: words(NoteDiagnosticsCrossingWaiting)
        else:
          buildChars(line):
            let mean = panel.counts_crossing.perFrame(way)
            appendCrossing(line, cursor, LANGUAGE_WINDOW, mean, frames)
    gui.monoPush()
    gui.text(text_crossing)
    gui.monoPop()
    gui.tooltip words(tip)


proc layoutDiagnosticsMemory(panel: Panel) =
  ## Lay out "memory" section: program arena's and frame arenas' usage bars.
  gui.separatorText words(NameDiagnosticsMemory)
  block:
    let
      used = float(panel.bytes_arena_program_used)
      capacity = float(panel.bytes_arena_program_capacity)
    var text: array[WIDTH_OVERLAY_TEXT, char]
    let overlay_text = buildChars(text):
      appendMemory(text, cursor, LANGUAGE_WINDOW, used, capacity)
    gui.textTinted(
      words(NameDiagnosticsProgram), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue
    )
    gui.progressBar(
      cfloat(used / max(capacity, 1.0)),
      overlay_text,
      gui.contentWidth(),
      0.0,
      0.298,
      0.482,
      0.929,
      0.15,
      0.15,
      0.18,
    )
    gui.tooltip words(TipDiagnosticsProgram)

  block:
    let
      peak = float(panel.bytes_arena_frame_peak)
      capacity = float(panel.bytes_arena_frame_capacity)
    var text: array[WIDTH_OVERLAY_TEXT, char]
    let overlay_text = buildChars(text):
      appendMemoryPeak(text, cursor, LANGUAGE_WINDOW, peak, capacity)
    gui.textTinted(
      words(NameDiagnosticsFrameArena), INK_LABEL.red, INK_LABEL.green, INK_LABEL.blue
    )
    gui.progressBar(
      cfloat(peak / max(capacity, 1.0)),
      overlay_text,
      gui.contentWidth(),
      0.0,
      0.561,
      0.737,
      0.353,
      0.15,
      0.15,
      0.18,
    )
    gui.tooltip words(TipDiagnosticsFrameArena)


func sizePoolCell(width: cfloat): cfloat =
  ## Report side to draw one object-pool cell at, for panel this wide.
  ##   Largest offered whose wrapped grid fits `HEIGHT_POOL_MAX`.
  ##     Smallest offered where none does.
  ##   Every handle keeps cell either way.
  for side in SIZES_POOL_CELL:
    let
      columns = max(1, int(width / (side + SPACING_POOL_CELL)))
      rows = (OBJECTS_MAX + columns - 1) div columns
    if float32(rows) * (side + SPACING_POOL_CELL) <= HEIGHT_POOL_MAX: return side
  SIZES_POOL_CELL[len(SIZES_POOL_CELL)-1]


proc layoutDiagnosticsObjectPool(scene: Scene) =
  ## Lay out "object pool" section: live/free handle strip and byte accounting.
  gui.separatorText words(NameDiagnosticsPool)
  # Colour occupied cell with its object's ink, so strip reads as scene.
  #   Which handle object sits in, and how `inkCycled` has spread palette.
  var cells: array[OBJECTS_MAX*CHANNELS_POOL_CELL, cfloat]
  for handle in 0..<OBJECTS_MAX:
    let colour = if scene.isAlive(handle): scene.inkAt(handle).colour else: INK_POOL_FREE.colour
    cells[handle*CHANNELS_POOL_CELL+0] = cfloat(colour.red)
    cells[handle*CHANNELS_POOL_CELL+1] = cfloat(colour.green)
    cells[handle*CHANNELS_POOL_CELL+2] = cfloat(colour.blue)
  gui.poolBar(addr cells[0], cint(OBJECTS_MAX), sizePoolCell(gui.contentWidth()))
  gui.tooltip words(TipDiagnosticsPool)
  var summary: array[WIDTH_OBJECT_LINE, char]
  let text_summary = buildChars(summary):
    appendPool(summary, cursor, LANGUAGE_WINDOW, scene.len, OBJECTS_MAX - scene.len)
  gui.monoPush()
  gui.text(text_summary)
  gui.monoPop()

  const
    bytes_scene = sizeof(Scene)
    bytes_per_handle = bytes_scene div OBJECTS_MAX
  # Per-handle figure on line of its own.
  #   With `KiB` one line overran panel's width, and full pool adds four digits to used figure.
  var pool_memory: array[WIDTH_OBJECT_LINE, char]
  let text_pool = buildChars(pool_memory):
    appendPoolMemory(
      pool_memory, cursor, LANGUAGE_WINDOW, float(bytes_scene), float(scene.len * bytes_per_handle)
    )
  var handle_memory: array[WIDTH_OBJECT_LINE, char]
  let text_handle = buildChars(handle_memory):
    appendHandleMemory(handle_memory, cursor, LANGUAGE_WINDOW, bytes_per_handle)
  gui.groupBegin()
  gui.monoPush()
  gui.text(text_pool)
  gui.text(text_handle)
  gui.monoPop()
  gui.groupEnd()
  gui.tooltip words(TipDiagnosticsScene)


proc layoutDiagnosticsTotal(panel: Panel) =
  ## Lay out "total" section: every fixed reservation this binary makes, added up.
  gui.separatorText words(NameDiagnosticsTotal)
  var total: array[WIDTH_OVERLAY_TEXT, char]
  let text_total = buildChars(total):
    appendMemoryTotal(total, cursor, LANGUAGE_WINDOW, float(panel.bytes_memory_total))
  gui.monoPush()
  gui.text(text_total)
  gui.monoPop()
  # Fold to one literal, so tooltip is still `cstring` pointing at static text.
  const tip_total = totalTip(LANGUAGE_WINDOW, CAPACITY_HISTORY)
  gui.tooltip(tip_total)


proc layoutDiagnostics*(panel: var Panel, scene: Scene, now: float) =
  ## Lay out live performance and memory readouts.
  ##   Closed by default, since nothing here is needed to use visualiser.
  ##     Needed only to understand what using it costs.
  panel.is_diagnostics_open = gui.header(words(NameHeadDiagnostics), is_open_first = false)
  panel.box_head_diagnostics = gui.itemBox()
  if not panel.is_diagnostics_open:
    panel.forgetStages()
    return
  gui.text words(NoteDiagnostics)
  gui.sameLine()
  gui.helpMarker words(NoteDiagnosticsAbout)

  layoutDiagnosticsFrameTime(panel, now)
  layoutDiagnosticsStages(panel, now)
  layoutDiagnosticsActs()
  layoutDiagnosticsShare(panel)
  layoutDiagnosticsMemory(panel)
  layoutDiagnosticsObjectPool(scene)
  layoutDiagnosticsTotal(panel)



#[ History Stepping ]#

proc stepHistory*(
  panel: var Panel, scene: var Scene, camera: var Camera, history: var History, is_undo: bool
): bool =
  ## Step timeline one way, putting view back where restored edit was made.
  ##   Drops whatever open edit was staged against.
  ##   Reports whether anything moved.
  ##   One proc for buttons and keys.
  ##     Restored snapshot's handle numbers need not match ones session held.
  ##     That is easy to forget in second place.
  ##   Keeps every pick that still names its object, so frame rule still binds.
  ##   Tween adopts next aim as delivered: left running it drags view off placement just
  ##   restored; see `CameraTween.adoptNext`.
  ##   Timed as act, as each one below that begins one is; `main` ends it once frame is shown.
  beginAct(Act.Undo)
  result =
    if is_undo: history.undo(scene, camera, panel.selection)
    else: history.redo(scene, camera, panel.selection)
  if result:
    panel.session = none(EditSession)
    panel.hideSelectionMenu()
    panel.tween_camera.adoptNext()



#[ Selection Menu ]#

const  #  Pad picker of selection menu past widest notation.
  PADDING_MENU_PICKER = 36.0'f32
    ## Pad widest notation offered by this much, for combo's frame and arrow.

proc layoutSelectionMenuApply(
  panel: var Panel, scene: var Scene, camera: Camera, history: var History, now: float
) =
  ## Lay out menu's `apply` button and operation picker it reveals beside it.
  ##   One button in both roles: first press opens picker, second commits what it shows.
  ##     `apply` never moves or relabels, so picker reads as opening out of it.
  ##   Only for one or two picked objects.
  ##     Three or more have no operand pickers here, so menu offers nothing rather than guessing.
  ##   Matches browser's `refreshSelectionMenu`.
  let
    count = panel.selection.len
    arity = panel.selection.impliedArity
    (notations, operations, count_offered) = offerOperationsOfArity(arity)
  if gui.buttonSmall(words(NamePickApply)):
    if not panel.is_menu_selection_picking:
      panel.openSelectionMenuPicker()
    else:
      let
        index = clamp(int(panel.index_operation_menu), 0, count_offered - 1)
        first = panel.selection.at(0)
        second = if count >= 2: panel.selection.at(1) else: first
      applyPickedOperation(panel, scene, camera, history, operations[index], first, second, now)
  gui.tooltip words(TipPickApply)
  if not panel.is_menu_selection_picking: return

  # Preview whatever picker shows, from same two handles and index button commits with.
  #   Only while picker is revealed: previewing behind closed `apply` puts object on
  #   screen nothing names.
  #   Written after `main.offerCameraAim` has run this frame, so camera takes it up
  #   next one; offer is re-made every frame.
  block:
    let
      index = clamp(int(panel.index_operation_menu), 0, count_offered - 1)
      first = panel.selection.at(0)
      second = if count >= 2: panel.selection.at(1) else: first
    panel.preview = scene.previewApplying(operations[index], first, second)

  var width_picker = 0.0'f32
  for index in 0..<count_offered:
    width_picker = max(width_picker, gui.textWidth(notations[index]))
  gui.sameLine()
  gui.widthPush(width_picker + PADDING_MENU_PICKER)
  discard gui.combo(
    "##operation_menu",
    addr panel.index_operation_menu,
    addr notations[0],
    cint(count_offered),
  )
  gui.widthPop()
  gui.tooltip words(TipPickOperation)
  gui.sameLine()
  if gui.buttonSmall(words(NamePickBack)):
    panel.is_menu_selection_picking = false
  gui.tooltip words(TipPickBack)


proc hideSelected*(
  panel: var Panel, scene: var Scene, camera: Camera, history: var History, now: float
) =
  ## Show every picked object where all are hidden, else hide them all, as one step of undo.
  ##   Selection menu's `hide` does this, as page's does (repository issue 632).
  let is_all_hidden = panel.selection.isAllHidden(scene)
  panel.selection.setVisibleAll(scene, is_all_hidden)
  history.recordEdit(scene, camera)
  panel.say(visibilityMessage(LANGUAGE_WINDOW, panel.selection.len, is_all_hidden), now)


proc deleteSelected*(
  panel: var Panel, scene: var Scene, camera: Camera, history: var History, now: float
) =
  ## Remove every picked object as one step of undo, and close menu.
  ##   Selection menu's `delete` does this, as page's does (repository issue 632).
  ##   Drops open session against one of them, which has nothing left to commit against;
  ##   same guard `layoutObjects` keeps.
  let count = panel.selection.len
  if panel.session.isSome and panel.session.get.handle.isSome and
      panel.session.get.handle.get in panel.selection:
    panel.session = none(EditSession)
  panel.selection.removeAll(scene)
  history.recordEdit(scene, camera)
  panel.say(deletedMessage(LANGUAGE_WINDOW, count), now)
  panel.hideSelectionMenu()


proc layoutSelectionMenu*(
  panel: var Panel,
  scene: var Scene,
  camera: Camera,
  history: var History,
  anchor: Option[tuple[x, y: cfloat]],
  now: float,
) =
  ## Lay out floating menu over whatever is picked: apply, edit, hide, delete, close.
  ##   Follows most recently picked object rather than middle of them all.
  ##     Middle would jump as membership changes.
  ##   `anchor` is where that object is on screen; none where behind camera, which leaves
  ##   menu where it last was.
  ##   Longer than sixty-line default.
  ##     Past `apply`, one run of buttons whose only shared state is which is on line so far.
  panel.is_menu_selection_hovered = false
  if panel.selection.len == 0: panel.hideSelectionMenu()  # However last pick went, menu goes too.
  if not panel.is_menu_selection_shown: return
  if anchor.isSome: panel.anchor_menu_selection = [anchor.get.x, anchor.get.y]
  # Turn pointer's corner into offset from object once both are known.
  #   Menu then follows object at that offset; see `showSelectionMenu`.
  if panel.corner_menu_pointer.isSome:
    let corner = panel.corner_menu_pointer.get
    panel.position_menu_selection = corner
    if anchor.isSome:
      panel.offset_menu_selection =
        some([corner[0] - anchor.get.x, corner[1] - anchor.get.y])
      panel.corner_menu_pointer = none(array[2, cfloat])
  elif anchor.isSome and panel.offset_menu_selection.isSome:
    let offset = panel.offset_menu_selection.get
    panel.position_menu_selection = [anchor.get.x + offset[0], anchor.get.y + offset[1]]
  elif anchor.isSome:
    # Hang from point core names, as page hangs it; see `interaction.pointMenuHung`.
    #   Size is last frame's: window takes its size from what it holds, once laid out.
    let hung = pointMenuHung(
      ScreenPosition(x: anchor.get.x, y: anchor.get.y),
      gui.viewportWidth(),
      gui.viewportHeight(),
      panel.box_menu_selection[2],
      panel.box_menu_selection[3],
    )
    panel.position_menu_selection = [cfloat(hung.x), cfloat(hung.y)]
  # Hang pointer-placed menu from its top-left corner, anchored one from bottom middle.
  #   Anchored menu stands above object; pointer-placed one beside pointer.
  let
    is_by_pointer = panel.offset_menu_selection.isSome or panel.corner_menu_pointer.isSome
    (pivot_x, pivot_y) = if is_by_pointer: (0.0'f32, 0.0'f32) else: (0.5'f32, 1.0'f32)
    count = panel.selection.len
  var is_line_started = false  # Whether anything is on row yet; first button placed then
    # does not ask for `sameLine` with nothing to continue.
  if gui.windowBeginPinned(
    "##selection_menu",
    clamp(
      panel.position_menu_selection[0],
      PIXELS_MARGIN_MENU_SELECTION,
      gui.viewportWidth() - PIXELS_MARGIN_MENU_SELECTION,
    ),
    clamp(
      panel.position_menu_selection[1],
      PIXELS_MARGIN_MENU_SELECTION,
      gui.viewportHeight() - PIXELS_MARGIN_MENU_SELECTION,
    ),
    pivot_x,
    pivot_y,
  ):
    panel.is_menu_selection_hovered = gui.isWindowHovered()
    panel.box_menu_selection = gui.windowBox()
    if count <= 2:
      layoutSelectionMenuApply(panel, scene, camera, history, now)
      is_line_started = true

    # Stand edit and two bulk actions aside while operation is being picked.
    #   Row then stays one line at any width; closing stays reachable throughout.
    if not panel.is_menu_selection_picking:
      if count == 1:
        if is_line_started: gui.sameLine()
        is_line_started = true
        let is_edit_pressed = gui.buttonSmall(words(NamePickEdit))
        panel.box_menu_edit = gui.itemBox()
        if is_edit_pressed:
          panel.openPanelTo(scene, some(panel.selection.at(0)))
          panel.hideSelectionMenu()  # Panel owns it now; pick itself stays.
        gui.tooltip words(TipPickEdit)

      let is_all_hidden = panel.selection.isAllHidden(scene)
      if is_line_started: gui.sameLine()
      is_line_started = true
      if gui.buttonSmall(visibilityLabel(not is_all_hidden, NamePickHide, NamePickShow)):
        panel.hideSelected(scene, camera, history, now)
      gui.tooltip words(TipPickVisible)

      gui.sameLine()
      if gui.buttonSmall(words(NamePickDelete)):
        panel.deleteSelected(scene, camera, history, now)
      gui.tooltip words(TipPickDelete)

    gui.sameLine()
    if gui.buttonSmall(words(NamePickClose)):
      panel.selection.clear()
      panel.hideSelectionMenu()
    gui.tooltip words(TipPickClose)
  gui.windowEnd()



#[ Help ]#

const  #  Place help affordance and panel, and part help's columns.
  MARGIN_HELP = 16.0'f32  ## Hold help affordance this far off bottom-right corner, in pixels.
  GAP_HELP_COLUMN = 18.0'f32
    ## Separate entry's action from its outcome by at least this much.
    ##   Columns then read as columns.
  MARGIN_HELP_PANEL = 96.0'f32
    ## Leave this much of window unclaimed by help panel.
    ##   `?` button below it, tab strip above its rows, window's frame.

const LUT_ACTION_BY_ENTRY = block:
  ## Hold each entry's action as panel draws it, indent and touch marker included.
  ##   One home, because column is sized by measuring exactly what is then drawn.
  ##   Composed at compile time, since open panel reads each row twice in each frame.
  var lut: array[LUT_ENTRIES_BY_LANGUAGE[LANGUAGE_WINDOW].len, string]
  for index, entry in LUT_ENTRIES_BY_LANGUAGE[LANGUAGE_WINDOW]:
    lut[index] = "  " &
        (if entry.is_touch: touchMarked(LANGUAGE_WINDOW, entry.action) else: entry.action)
  lut


proc layoutHelpTab(
  panel: var Panel; path: HelpPath; offset_outcome, width_rows, height_available: cfloat
) =
  ## Lay out one help tab: its description, then its rows in region sized to them.
  ##   `offset_outcome` is where outcome column starts.
  ##     `layoutHelp` measures it from widest action of this tab.
  # Say what tab is about, before rows that assume it.
  #   Wrapped, and outside rows child so it stays put while they scroll.
  gui.textWrappedAt(cstring(description(LANGUAGE_WINDOW, path)), width_rows)
  # Size tab as tall as its rows need, up to what window has.
  #   Fixed height for largest leaves `menu`'s five rows floating in blank.
  let height_rows = min(gui.childHeightForRows(cint(countEntries(path))), height_available)
  panel.count_help_crossed = 0
  if gui.childBegin(cstring("##help_rows"), width_rows, height_rows):
    for index, entry in LUT_ENTRIES_BY_LANGUAGE[LANGUAGE_WINDOW]:
      if entry.path != path: continue
      # Mark touch rows in word rather than only tint.
      #   Survives reader who cannot tell two greys apart.
      gui.monoPush()
      gui.textTinted(cstring(LUT_ACTION_BY_ENTRY[index]), 0.74, 0.95, 0.94)
      gui.monoPop()
      let box_action = gui.itemBox()
      gui.sameLineAt(offset_outcome)
      gui.text cstring(entry.outcome)
      if box_action[0] + box_action[2] > gui.itemBox()[0]: inc panel.count_help_crossed
  gui.childEnd()


proc layoutHelp*(panel: var Panel, path_forced = none(HelpPath)) =
  ## Lay out help affordance: `?` pinned to bottom-right corner, and panel it opens.
  ##   In corner rather than inside panel window.
  ##     Reachable when panel is thing reader does not understand.
  ##     Browser puts it in same corner; both read `help.nim`.
  ##   `path_forced` opens one tab whatever reader last chose.
  ##     Only `--drive-help` passes it: headless run cannot click tab strip.
  let (width, height) = (gui.viewportWidth(), gui.viewportHeight())
  if gui.windowBeginPinned("##help_open", width - MARGIN_HELP, height - MARGIN_HELP, 1.0, 1.0):
    if gui.button(words(NameChipHelp)): panel.is_help_open = not panel.is_help_open
  gui.windowEnd()

  if not panel.is_help_open: return
  # Measure where outcome column starts, and how wide pair is, from widest entries of open tab.
  #   Hand-tuned number runs long entry into its outcome.
  #   Measured only while panel is open, so closed panel pays nothing for table's metrics.
  #   Each in font face it is drawn in: action is mono, and outcome is not.
  #   Rejected: widest entry of every tab, which laid panel over list of objects at 1,440 px.
  #     Cost: panel changes width with its tab, one frame after click on it.
  if path_forced.isSome: panel.path_help = path_forced.get
  var offset_outcome, width_outcome = 0.0'f32
  for index, entry in LUT_ENTRIES_BY_LANGUAGE[LANGUAGE_WINDOW]:
    if entry.path != panel.path_help: continue
    gui.monoPush()
    offset_outcome = max(offset_outcome, gui.textWidth(cstring(LUT_ACTION_BY_ENTRY[index])))
    gui.monoPop()
    width_outcome = max(width_outcome, gui.textWidth(cstring(entry.outcome)))
  offset_outcome += GAP_HELP_COLUMN
  if gui.windowBeginPinned(
    "##help_panel", width - MARGIN_HELP, height - MARGIN_HELP - 44.0, 1.0, 1.0
  ):
    # Lay out one tab per path.
    #   Window auto-sizes and grows upward from corner with no scrollbar.
    #     So tall panel silently loses top rows.
    #   Region below is bounded to what window has and scrolls.
    #   `ENTRIES_MAX_PATH` keeps scrollbar from being way this is read.
    let
      # Size from both columns.
      #   Bounded region asked to fill nothing in auto-sizing window collapses to widest item.
      #     Every outcome past that is clipped.
      width_rows = offset_outcome + width_outcome + GAP_HELP_COLUMN
      height_available = height - MARGIN_HELP_PANEL
    # Close button in top right corner, as page has it, on line that tabs fill from left.
    gui.lineIndent(width_rows - gui.buttonSmallWidth(words(NameHelpClose)))
    if gui.buttonSmall(words(NameHelpClose)): panel.is_help_open = false
    gui.tooltip words(SayHelpClose)
    gui.sameLineStart()
    if gui.tabBarBegin("##help_tabs"):
      for path in HelpPath:
        let name = title(LANGUAGE_WINDOW, path)
        if not gui.tabBegin(cstring(name), path_forced == some(path)): continue
        panel.path_help = path
        panel.layoutHelpTab(path, offset_outcome, width_rows, height_available)
        gui.tabEnd()
      gui.tabBarEnd()
  gui.windowEnd()


proc layoutMessage*(panel: Panel, now: float) =
  ## Float outcome of last action over scene, and take it away again by itself.
  ##   Overlay by same door `?` and chip row use.
  ##     `windowBeginPinned` sizes itself to its one line and takes no title bar.
  ##     So toast is sentence and border around it.
  ##   Top centre, which is where page puts its own.
  ##     Clear of panel on left, chip row on right and `?` in far corner.
  ##     So nothing it covers while it stands is control.
  ##   Fades rather than blinking out, over same 350 ms every transition on page takes.
  if panel.message[0] == '\0': return
  let faded = messageFade(now - panel.said_message)
  if faded <= 0.0: return
  # Alpha pushed before window opens, so ground and border fade with letters standing on them.
  #   Pushed after, it would leave box behind once sentence had gone.
  gui.alphaPush cfloat(faded)
  if gui.windowBeginPinned("##message", 0.5 * gui.viewportWidth(), MARGIN_MESSAGE, 0.5, 0.0):
    # Mono role: outcome carries notation and object names, as page's own toast does.
    gui.monoPush()
    gui.text(panel.message.toCstring)
    gui.monoPop()
  gui.windowEnd()
  gui.alphaPop()



#[ Top Bar ]#

func startAfresh(panel: var Panel, scene: Scene, camera: Camera, history: var History) =
  ## Drop each pick, edit and step of undo, once another scene stands in place of last one.
  ##   Each names object by its handle, and same handle holds another object now.
  ##   Page drops same three around `nimSceneClear` and `nimLoadDemo`.
  panel.selection.clear()
  panel.hideSelectionMenu()
  panel.session = none(EditSession)
  history.initHistory(scene, camera)


proc openScene*(
  panel: var Panel, scene: var Scene, camera: Camera, history: var History, now: float
) =
  ## Load scene file that menu names, and start afresh around it.
  ##   File that is refused leaves scene at its revision, so pick, edit and timeline stay too.
  ##   Menu's button loads through here, and so does `main.driveLoad`.
  # Pass this frame's clock, so file arrives as replay; see `scene.bornReplaying`.
  beginAct(Act.Load)
  let revision = scene.revision
  panel.say(loadScene(scene, panel.path_scene.toText, LANGUAGE_WINDOW, now), now)
  if scene.revision != revision: panel.startAfresh(scene, camera, history)


proc storeScene*(panel: var Panel, scene: Scene, now: float) =
  ## Write scene to file that menu names, and say what happened.
  ##   Menu's button saves through here, and so does `main.driveLoad`.
  beginAct(Act.Save)
  panel.say(saveScene(scene, panel.path_scene.toText, LANGUAGE_WINDOW), now)


proc layoutMenu(
  panel: var Panel, scene: var Scene, camera: var Camera, history: var History, now: float
) =
  ## Lay out menu holding what is reached for rarely: where scene is written, and preset.
  ##   Same `☰`, same three groups, same order as browser's `.top-menu`: save, load, demo.
  ##   Browser hides these because its chip row is one line on phone.
  ##   Desktop follows it so reader meeting both meets one arrangement rather than two.
  ##     See repository issue 136.
  ##   `☰` is U+2630, same character browser's button carries.
  ##   Interface font face merges symbol range it is in.
  ##     So it draws here without any font face being pushed.
  ##   Paths sit above groups rather than beside their buttons: both groups read them.
  ##   Browser has no such field only because of how its own save and load go.
  ##     They go through download and file picker rather than through file system.
  ##   Demo group is built from `orrery.ScaleOrrery` rather than written out.
  ##     Browser's is built from `nimDemoScales` in same way.
  ##     Size added there arrives in both menus untouched.
  panel.is_menu_top_open = gui.menuBegin(
    words(NameChipMenu), "##menu_top", WIDTH_CHIP_MENU, panel.is_menu_top_forced
  )
  if not panel.is_menu_top_open:
    panel.is_menu_top_shut = false
    return
  if panel.is_menu_top_shut:
    # Shut from this frame on, so next press of Escape passes to what stands under it.
    (panel.is_menu_top_shut, panel.is_menu_top_open) = (false, false)
    gui.menuClose()

  gui.widthPush(WIDTH_MENU_FIELD)
  fieldLabel(words(NameMenuSceneFile))
  discard gui.inputText("##scene_file", panel.path_scene.toCstring, cint(PATH_MAX))
  gui.tooltip words(TipMenuSceneFile)
  fieldLabel(words(NameMenuImageFile))
  discard gui.inputText("##path_export", panel.path_export.toCstring, cint(PATH_MAX))
  gui.tooltip words(TipMenuImageFile)
  gui.widthPop()

  gui.separatorText words(NameMenuSave)
  # Two buttons wear one word, so each takes id of its own key rather than of its label.
  gui.idPush cint(ord(NameMenuSaveScene))
  if gui.button(words(NameMenuSaveScene)): panel.storeScene(scene, now)
  gui.tooltip words(TipMenuSaveScene)
  gui.idPop()
  gui.sameLine()
  if gui.button(words(NameMenuSaveImage)): panel.is_export_requested = true
  gui.tooltip words(TipMenuSaveImage)

  gui.separatorText words(NameMenuLoad)
  gui.idPush cint(ord(NameMenuLoadScene))
  if gui.button(words(NameMenuLoadScene)):
    panel.openScene(scene, camera, history, now)
  gui.tooltip words(TipMenuLoadScene)
  gui.idPop()

  gui.separatorText words(NameMenuDemo)
  panel.count_demo_offered = 0
  for scale in ScaleOrrery:
    if scale != ScaleOrrery.low: gui.sameLine()
    var name: array[16, char]
    let label = buildChars(name):
      appendInt(name, cursor, countObjects(scale))
    inc panel.count_demo_offered
    if gui.button(label):
      # Frame for window as it stands, which is what browser passes its canvas size for.
      beginAct(Act.Load)
      showOrrery(scene, camera, int(gui.viewportWidth()), int(gui.viewportHeight()), scale, now)
      panel.startAfresh(scene, camera, history)
      panel.say(orreryMessage(LANGUAGE_WINDOW, scene.len, OBJECTS_MAX), now)
    # Bound before it is passed, so string outlives call rather than being temporary.
    #   Sentence carries size only this loop knows.
    #     So `wording` composes it from parts it holds rather than storing one row per size.
    let told = demoWording(LANGUAGE_WINDOW, countObjects(scale), scale == SCALE_ORRERY_DEFAULT)
    gui.tooltip cstring(told)

  gui.menuEnd()


proc layoutChipRow*(
  panel: var Panel, scene: var Scene, camera: var Camera, history: var History, now: float
) =
  ## Lay out controls reached for constantly, in overlay of their own over scene.
  ##   Browser floats these over its canvas in `.chip-row` rather than putting them in drawer.
  ##     It reaches them whether drawer is open or shut.
  ##   This is that row: same three groups in same order, on one line, pinned to same corner.
  ##     Inside panel window they moved with it and went with it when it collapsed.
  ##       That is two arrangements for one set of controls (repository issue 137).
  ##   Overlay rather than section, by same door `?` uses.
  ##     `windowBeginPinned` auto-sizes to what is in it and takes no title bar.
  ##     So row is its own controls and nothing else.
  ##   Top right rather than top left: panel window opens top left.
  ##     Two overlays sharing corner would sit on each other at any window width.
  ##   Browser has room for brand chip on its left because its drawer slides out from under it.
  ##     This window does not.
  ##   `add` has to live outside `objects`, since pressing it opens that section.
  if not gui.windowBeginPinned(
    "##chip_row", gui.viewportWidth() - MARGIN_CHIP, MARGIN_CHIP, 1.0, 0.0
  ):
    gui.windowEnd()
    return

  # Act on scene: add, undo, redo -- browser's `.action-group`.
  gui.disabledPush(panel.session.isSome or scene.isFull)
  if gui.button(words(NameChipAdd)): panel.openPanelTo(scene, none(int))
  panel.box_add = gui.itemBox()
  gui.disabledPop()
  gui.tooltip words(TipChipAdd)
  gui.sameLine()
  # Step scene-content edits only; see `history.nim`.
  #   Orbit is not step, though each step restores view it was made from.
  #   Each button greys out where its side of timeline is empty.
  #   Successful step drops open session too.
  gui.disabledPush(not history.isUndoable)
  if gui.button(words(NameChipUndo)):
    if not stepHistory(panel, scene, camera, history, is_undo = true):
      panel.say($words(NoteUndoEnd), now)
  gui.disabledPop()
  gui.tooltip words(TipChipUndo)
  gui.sameLine()
  gui.disabledPush(not history.isRedoable)
  if gui.button(words(NameChipRedo)):
    if not stepHistory(panel, scene, camera, history, is_undo = false):
      panel.say($words(NoteRedoEnd), now)
  gui.disabledPop()
  gui.tooltip words(TipChipRedo)
  gui.sameLineGap(GAP_CHIP_GROUP)

  # Flip furniture: axes, grid -- browser's `.toggles`, in pill its own segment wears.
  #   Checkbox said same thing in another shape, and two front-ends drew one control two ways.
  #   `buttonToggle` is already this project's answer for `arity` (see `layoutApply`).
  if gui.buttonToggle(words(NameChipAxes), panel.is_axes_shown, WIDTH_TOGGLE_CHIP):
    panel.is_axes_shown = not panel.is_axes_shown
  gui.tooltip words(TipChipAxes)
  gui.sameLine()
  if gui.buttonToggle(words(NameChipGrid), panel.is_grid_shown, WIDTH_TOGGLE_CHIP):
    panel.is_grid_shown = not panel.is_grid_shown
  gui.tooltip words(TipChipGrid)

  # Everything reached for rarely is behind menu, as browser's `.top-menu` has it.
  gui.sameLineGap(GAP_CHIP_GROUP)
  layoutMenu(panel, scene, camera, history, now)
  gui.windowEnd()



#[ Whole Panel ]#

proc layoutPanel*(
  panel: var Panel; scene: var Scene; camera: var Camera; history: var History; speed, now: float
) =
  ## Lay out every panel inside one window.
  ##   `now` is this frame's clock reading, passed to whichever construct control adds
  ##   item, so it animates in.
  ##   `speed` is free flight's own, in units per second, for view's reading of it.
  # Drop last frame's apply preview, so only control on screen this frame can put one back.
  #   Closed section never writes; no flag says whether section is open.
  panel.preview = none(Preview)
  gui.windowPlace(16.0, 16.0, WIDTH_PANEL, 720.0)
  if panel.is_search_focus_wanted or panel.frames_row_wanted > 0: gui.windowOpenNext()
  let is_begun = gui.windowBegin(words(NameTitle))
  (panel.box_panel, panel.is_panel_folded) = (gui.windowBox(), gui.isWindowFolded())
  if is_begun:
    # Straight to sections, as browser's drawer is.
    #   Four lines of prose stood here teaching drag, its three wedges and right-drag.
    #     Every one of them is in help's drag tab, which `?` opens in corner of both UIs.
    #   Browser dropped its own copy of that line.
    #     This was last one, which is drift `help.nim`'s own header is about.
    #   Wedge words were taught here alone, so they moved rather than went.
    #     They are read from `interaction.word` in `help.description`, which both render.
    #   Row of constant controls left too, for overlay of its own; see `layoutChipRow`.
    # Lay sections out in alphabetical order, matching browser's drawer.
    #   `objects` open by default.
    layoutApply(panel, scene, camera, history, now)
    layoutDiagnostics(panel, scene, now)
    layoutObjects(panel, scene, camera, history, now)
    layoutView(panel, camera, speed)
    # Read what every section left, which is figure verdict about long list asks for.
    panel.room_under_sections = gui.contentHeight()
  else:
    # Panel folded to its title shows no row, so nothing measures them, as in page's shut drawer.
    (panel.is_diagnostics_open, panel.is_sides_open) = (false, false)
    panel.forgetStages()
  gui.windowEnd()
