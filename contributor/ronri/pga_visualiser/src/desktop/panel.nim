## Lay out drawer, menus and messages that user edits scene and camera through.
##
## Panel holds what GUI needs between frames and scene does not own.
##   Which operands are picked, what open edit is staging, which control stands open.
##   Everything else is read straight off scene and camera.
##     So there is one source of truth and no synchronisation step.
##
##   |-------------|-------------------------------------------------------------------------|
##   | Part        | Offers                                                                  |
##   |-------------|-------------------------------------------------------------------------|
##   | Chips       | Open drawer; start new object, step history, toggle world furniture,    |
##   |             | open menu that saves and loads.                                         |
##   | Apply       | Apply any library operation of chosen arity to picked operands, both of |
##   |             | which current selection fills in.                                       |
##   | Diagnostics | Live frame time, vsync, stages of frame, PGA share, memory use of       |
##   |             | program arena, frame arenas and object pool, and all else this binary   |
##   |             | reserves for itself, added up.                                          |
##   | Objects     | Select, show, hide, delete; edit any object's label, colour and         |
##   |             | coefficients through one staged session, shared with composing new one. |
##   | View        | Motor, orbit, pivot, lens.                                              |
##   |-------------|-------------------------------------------------------------------------|
##
## Each part stands where page has it, and looks and acts as page's own does.
##   Look comes from `look.nim`, through `controls.nim`. Places are measures of `shell.html`,
##       named below, since browser flows its boxes and this window is told each place.
##   Drive opens both in one state after another, and compares each text and box
##       (`tools/drive/look.ts`).
## Drawer scrolls as one part, and heading of each section stays while its section passes.
##   Sections stand in alphabetical order, and objects alone are open at first.
## Coefficients and radius are staged as doubles.
##   Edit opened and saved unchanged writes back every bit (`--drive-edit`).
##     Never through 32-bit floats.
##       Two million units out, as demo's HD 222237 b stands, `float32` steps eighth of unit.
##       So unchanged save through them would move object.
##   Drag never rounds to four digits shown, which would move it hundreds of units.
## Multivectors are printed by `scene.formatMultivector` rather than library's `$`.
##   `$` returns fresh heap `string` once per visible item per frame.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}

import std/[hashes, math, options, sequtils, strformat]

import pga
import tallier
import ./[anchoring, controls, dialog, gui, sampler, speech, texts]
import ../pga_visualiser/[
  boundary, camera, exceedance, format, framing, help, history, interaction, look, marking, mesh,
  message, orrery, picking, ramp, scene, selection, share, tessellate, timings, typing, wording,
]
export controls.LANGUAGE_WINDOW, controls.words



#[ Measures of Page ]#

# Each stands in `pages/shell.html` too, and drive that compares both holds them equal.
const
  MARGIN = 14.0  ## Stand each part this far inside window.
  WIDTH_VIEW_BESIDE = 641.0
    ## Stand drawer beside view from window this wide on, and under it at foot of narrower one.
  WIDTH_VIEW_NAMED = 497.0
    ## Write name of application on its chip from this width on, and its mark alone below it.
  WIDTH_DRAWER* = 400.0
  SIZE_TEXT_AROUND = 16.0  ## Set text around fields in this size, as style sheet does for page.
  WIDTH_SECTION = 371.0  ## Give sections of drawer beside view this width, as style sheet does.
  SHARE_SHEET_MOST = 0.78  ## Give drawer at foot this share of window's height at most.
  HEIGHT_SHEET_MOST = 640.0
  GAP_SHEET = 22.0  ## Leave this much of window over it, past height of chips.
  RADIUS_SHEET = 18.0
  STAMP_STALE = -1  ## Mark height of row that was read at another width; no revision takes it.
  TOP_DRAWER = 62.0  ## Start what scrolls in drawer here, clear of chips over it.
  PAD_SECTION = 10.0  ## Leave this much under section, between heading and body, and beside pill.
  GAP_MARK = 8.0  ## Leave this much between triangle of heading and its words.
  GAP_NAME = 4.0  ## Leave this much between name of field and field under it.
  GAP_FIELD = 9.0  ## Leave this much between field and name of next one.
  GAP_COLUMN = 7.0  ## Leave this much between two fields that stand beside each other.
  GAP_CELL = 5.0  ## Leave this much between cells of one grade.
  GAP_GRADE = 6.0  ## Leave this much between rows of two grades.
  HEIGHT_CELL_NAME = 12.0  ## Give name over cell of coefficients this height, as style sheet does.
  CELLS_LINE_MOST = 5  ## Break grade of more elements than this into lines of three.
  CELLS_LINE_BROKEN = 3
  PAD_ROW = 9.0  ## Leave this much over and under row of object.
  PAD_SEARCH_END = 26.0  ## Keep text of search clear of button at its end, as style sheet does.
  GAP_ROW = 8.0  ## Leave this much between controls of row.
  LEFT_ROW_LINE = 23.0  ## Start coefficients and form of row here, under its name.
  GAP_ROW_LINE = 3.0
  SIDE_SWATCH = 10.0
  LEFT_TICK = 4.0  ## Start ticked box here in its row, as browsers inset their own.
  LEFT_SWATCH = 30.0
  LEFT_NAME = 48.0
  WIDTH_BAR_PENDING = 2.0  ## Draw bar beside row being composed.
  LEFT_PENDING = 10.0  ## Start content of that row here.
  TOP_MENU = 60.0  ## Drop top menu and message this far down.
  GAP_MENU = 6.0
  SIDE_CHIP_MENU = 34.0
  GAP_CHIP = 6.0  ## Leave this much between chips of one group.
  GAP_CHIP_GROUP = 8.0
  GAP_PICK = 5.0  ## Leave this much between buttons of menu of picks.
  WIDTH_REVEAL_MOST = 260.0  ## Open picker of that menu up to this wide.
  SIDE_HELP = 44.0
  GAP_HELP = 52.0  ## Stand panel of help this far over its button's foot.
  WIDTH_HELP = 560.0
  HEIGHT_HELP_MOST = 620.0
  SHARE_HELP_MOST = 0.82  ## Give it this share of window's height at most.
  ROOM_HELP_CLOSE = 26.0  ## Keep tabs of help clear of button in its corner by this much.
  WIDTH_ACTION_LEAST = 122.0  ## Give each column of help this width at least.
  WIDTH_MESSAGE_MOST = 420.0  ## Let message grow to this width, as `.toast` of style sheet does.
  PITCH_LINE = 6.0  ## Leave this much between rows of diagnostics.
  GAP_FIGURE = 8.0  ## Leave this much between figure of such row and its name, where figure wraps.
  INDENT_LINE = 12.0  ## Move rows under folded one right by this much.
  HEIGHT_CURVE = 74.0
  HEIGHT_TIMES = 40.0
  WIDTH_RAMP = 84.0
  HEIGHT_RAMP = 6.0



#[ Panel Configuration ]#

const  #  Fix bounds of text and rows, and inks of plots.
  WIDTH_OBJECT_LINE = WIDTH_KIND_WORD + WIDTH_MULTIVECTOR
    ## Bound one item's shape-and-coefficient line in bytes, redrawn every frame.
    ##   Sized from what two printers filling it declare: shape word then whole multivector.
    ##     Mixed-grade object prints every basis term.
  WIDTH_READING = 32
    ## Bound one reading view section writes, in bytes: magnitude, space and unit.
    ##   `%.4g` writes at most ten bytes, `-1.235e+100`, and unit is one word.
  FRAMES_REVEAL = 4
    ## Bring wanted row into view over this many frames.
    ##   First opens drawer and section, and rest follow heights that rows then show.
  HEIGHT_ROW_ESTIMATE = 60.0
    ## Take row for this tall until its text is read: one line of coefficients, which most have.
  WIDTH_FIGURE = 48  ## Bound figure of row in bytes, redrawn every frame.
  WIDTH_TEXT_TALLY = 24  ## Bound count beside name, as `(5038 of 5038)`.
  STEPS_LEGEND = 48  ## Draw ramp of legend in this many boxes, as page has stops.
  WIDTH_TEXT_CURVE = 192  ## Bound each line of text beside curve, as split that names six stages.
  ALPHA_AXIS_RULE = 0.18  ## Draw rules, reference lines and figures of curve as faint as page.
  ALPHA_AXIS_LINE = 0.30
  ALPHA_AXIS_TEXT = 0.75
  ALPHA_AXIS_HALO = 0.85
  STAGES_TALLIED = {
    Stage.Grid, Stage.Points, Stage.Lines, Stage.Planes, Stage.Sky, Stage.Preview, Stage.Selected
  }
    ## Name stages that draw kind of thing, whose rows say how many, as page's do.
  CELLS_POOL = [(6.0, 1.0), (5.0, 1.0), (4.0, 1.0), (3.0, 0.0), (2.0, 0.0), (1.0, 0.0)]
    ## Offer sides one object-pool cell may take, and gap after it, largest first, as page does.
  HEIGHT_POOL_MAX = 150.0
    ## Bound how tall object-pool grid may be, in pixels.
  CHANNELS_POOL_CELL = 3  ## Count floats one pool cell hands over: red, green and blue.
  INK_POOL_FREE = Ink.Grid  ## Draw free object-pool handle in palette's recessive furniture colour.

func groundOfHeading(): Rgba =
  ## Lay tone of drawer over scene's own ground, so rows that pass under heading are hidden.
  let (over, under) = (LUT_RGBA_BY_TONE[Tone.Surface], Ink.Backdrop.colour)
  func mix(a, b: float32): float32 = a * over.alpha + b * (1.0'f32 - over.alpha)
    ## Lay one channel over other.
  Rgba(
    red: mix(over.red, under.red), green: mix(over.green, under.green),
    blue: mix(over.blue, under.blue), alpha: 1.0,
  )

const GROUND_HEADING = groundOfHeading()  ## Fill box behind heading and search in this.


proc heightHeading(): float =
  ## Measure pill that opens and shuts section.
  LUT_LOOK_BY_CONTROL[Control.Heading].height + 2.0 * PAD_SECTION


proc heightSearch(): float =
  ## Measure search and band under it, over rows that pass below.
  LUT_LOOK_BY_CONTROL[Control.Field].heightBox + GAP_ROW


proc heightTrack(): float =
  ## Measure track that holds pair of switches, whose height each chip of one line takes.
  let look = LUT_LOOK_BY_CONTROL[Control.Track]
  LUT_LOOK_BY_CONTROL[Control.Switch].heightBox + 2.0 * look.pad_x + 2.0 * border()


proc heightFigure(): float = LUT_LOOK_BY_CONTROL[Control.Figure].height
  ## Measure row of diagnostics, which has height of its figure.


proc heightRowTop(): float = LUT_LOOK_BY_CONTROL[Control.ActRow].heightBox
  ## Measure first line of row of object, which has height of its buttons.


proc heightCellName(): float =
  ## Measure from top of name over cell to top of cell itself.
  ##   Browser stands field on baseline of text around it, which is larger than text in cell.
  let
    look = LUT_LOOK_BY_CONTROL[Control.Cell]
    around = Look(face: Face.Interface, size: SIZE_TEXT_AROUND)
    above = border() + look.pad_y + look.ascent
  HEIGHT_CELL_NAME + GAP_NAME + max(0.0, around.ascent - above)


proc heightLine(has_basis: bool): float =
  ## Measure line of coefficients, where basis elements ask for room of their own font face.
  let look = LUT_LOOK_BY_CONTROL[Control.ObjectLine]
  if has_basis: look.heightBasis else: look.height


proc heightRowLeast*(): float =
  ## Measure row of object with one plain line, so scripted run can bound how many one view holds.
  2.0 * PAD_ROW + heightRowTop() + GAP_ROW_LINE + heightLine(has_basis = false)



#[ Type Definitions ]#

static:
  doAssert LABEL_MAX <= BYTES_TYPED,
    &"Undo must hold whole name; got `{LABEL_MAX}` bytes over `{BYTES_TYPED}`."

type  #  Define staged edit session, resolved object row, and panel's state between frames.
  Section* {.pure.} = enum  ## Define sections of drawer, in order they stand in.
    Apply, Diagnostics, Objects, View,

  DrawerPlace = object  ## Define where drawer stands in window, in its pixels.
    x, y, width, height: float
    top: float  ## Start what scrolls in it here.
    is_footed: bool  ## Tell whether it stands at foot of window, and not beside view.

  Column = object  ## Define part of drawer that controls of section stand in, in window's pixels.
    x, width: float
    top, foot: float  ## Bound what shows of it, between edges of what scrolls.
    scroll: float  ## Hold how far it is scrolled.

  EditSession* = object  ## Define what open edit is staging, before any of it reaches scene.
    ##   One session at time, in one of two modes; see `handle`.
    handle*: Option[int]  ## Name object being edited; none while composing brand-new object.
    coefficients*: array[Basis, float]  ## Stage multivector, one per basis element.
      ##   Drawn every frame as muted preview.
      ##   Double, as scene holds it, so staging rounds nothing; see module header.
    label*: array[LABEL_MAX, char]  ## Stage label.
      ##   Staged because field writes straight through pointer, and scene's buffer must not
      ##     change before save.
    index_ink*: cint  ## Stage palette handle.
    radius*: float  ## Stage drawn radius, in world units; see `scene.radiusAt`.

  ObjectRow* = object  ## Define what one object row has resolved about itself.
    ##   Computed once at top of `layoutObject` and handed to each part of row, so three agree.
    handle*: Option[int]  ## Name object backing row; none for composing row.
    is_open*: bool  ## Tell whether this row's edit session is one open.
    is_visible*: bool  ## Tell whether object is shown in 3D view.
    tint*: Rgba  ## Colour row's name draws in.
      ##   Staged where session is open, so recolouring previews itself.

  PlacedRowButtons = object  ## Define words of one row's buttons, and where each starts.
    ##   Found before any is drawn, since name of row stands between its box and them for Tab.
    key_first, key_hide, key_last: Wording
    x_first, x_hide, x_last: float

  CurveShown* = object  ## Define what curve of frame times draws, taken as rows of stages are.
    ##   Text is kept as it was taken, since each line of it is composed in memory of its own.
    shares: array[BUCKETS, float]  ## Hold share of frames at duration of each bucket, or over.
    span*: Option[tuple[first, last: int]]
      ## Locate buckets of fastest frame and of slowest; none before first frame.
    axis*: Axis
    is_logarithmic*: bool  ## Tell whether curve reads against decades, which its switch asks.
    count_points*: int  ## Count points that last frame drew, for scripted run.
    count_times*: int  ## Count frames that plot under it drew last, for scripted run.
    lines*: set[0..LINES_REFERENCE.high]  ## Name reference lines drawn last, for scripted run.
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
    drawer*: Slide  ## Tell whether drawer is open, and how far on its way.
      ##   Shut at first, as page's is: 3D view leads.
    sections*: array[Section, Slide]  ## Tell which sections are open, and how far triangles turned.
    anchoring: Anchoring  ## Hold what reader sees in its place while rows above it change.
    heights_section: array[Section, float]
      ## Hold height of each section, last frame, which heading may not pass on its way up.
    help*: Slide  ## Tell whether help panel is showing.
      ##   Closed at startup: reference that opens itself is one returning user closes every
      ##     session.
    light_help: Slide  ## Hold how far button that opens it is lit, since its colours fade.
    path_help*: HelpPath  ## Name tab of help that is open.
    count_help_crossed*: int  ## Count rows whose action ran into its outcome, last frame.
    is_menu_top_open*: bool  ## Tell whether menu of files and demos stands open.
    box_menu_top: array[4, cfloat]  ## Locate that menu, last frame.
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
      ##   Each marked by `main.drawSelectionOutline`.
      ##   Picked through row's checkbox (toggles) or name (picks alone), replaced by every
      ##     construction path.
      ##   Cleared by successful undo or redo, since restored snapshot's handle numbers may not
      ##     match.
    tween_camera*: CameraTween  ## Carry camera toward whatever is being built or edited.
      ##   See `camera.CameraTween`; advanced once per frame by `main.renderFrame`.
    search*: array[LABEL_MAX, char]  ## Hold what reader typed into objects search.
      ##   Buffer its field writes straight through, read to its terminator.
    frames_row_wanted*: int
      ## Count frames left that bring row of `add` or menu's `edit` into view.
      ##   Consumed by `layoutPanel`, which opens drawer and section and scrolls row into view.
    is_search_held: bool  ## Tell whether that search holds keyboard, this frame.
    is_search_focus_wanted*: bool  ## Tell whether `/` asked for objects search since last layout.
      ##   Set by key handler, consumed by `layoutPanel` and `layoutObjects`, which open section
      ##     and hand field keyboard.
    handles_shown*: array[OBJECTS_MAX, int]  ## List handles search leaves listed, oldest first.
      ##   As `scene.handlesMatching` fills them; valid to `count_shown`.
    count_shown*: int  ## Count how many of `handles_shown` are filled.
    count_matched*: int  ## Count how many of `handles_shown` search matches, rather than keeps.
      ##   Zero while picks still stand is what list's note answers.
    heights_row*: array[OBJECTS_MAX, float32]
      ## Hold height of each row, without rule over it, as its text last gave it.
      ##   Scripted run of list reads them too, to click one row under others.
    stamps_row: array[OBJECTS_MAX, Option[int]]
      ## Record `scene.revisionPlacingAt` that height of each row was read at.
      ##   None where it was never read, and where row stood open, since its form counts then.
    width_rows, scale_rows: float
      ## Record width that those heights were read for, and scale of screen.
    handle_focused*: Option[int]  ## Name object whose row last held keyboard.
      ##   Kept once keyboard leaves list, since Dear ImGui hands it back to same control.
    is_row_focused: bool  ## Tell whether any row held it last frame, and took keys.
    count_rows_laid*: int  ## Count rows laid out last frame, for scripted run to bound.
    count_outlines_hover*: int
      ## Count outlines that hover and focus wore, last frame, for scripted run.
    box_help*: array[4, cfloat]  ## Locate help panel, last frame that showed it, likewise.
    box_rows_help: array[4, cfloat]  ## Locate part of it that scrolls.
    box_drawer*: array[4, cfloat]  ## Locate drawer, last frame, as left, top, width and height.
      ##   Scripted run clicks each box, since headless run has no eye to find it.
    box_scroller*, box_bar*: array[4, cfloat]
      ## Locate what scrolls in drawer, and thumb that says where it stands, last frame.
    box_bar_help: array[4, cfloat]  ## Locate thumb of help's rows, likewise.
    box_brand*: array[4, cfloat]  ## Locate chip that opens drawer, last frame.
    box_path*: array[4, cfloat]  ## Locate first link of path above name, last frame.
    boxes_heading*: array[Section, array[4, cfloat]]  ## Locate heading of each section, likewise.
    is_objects_open*: bool  ## Tell whether list of objects was laid out, last frame.
    box_add*: array[4, cfloat]  ## Locate chip row's `add`, last frame.
    box_menu_edit*: array[4, cfloat]  ## Locate selection menu's `edit`, last frame.
    tops_row_open*: array[2, float]  ## Measure top and bottom of row open for edit, last frame.
    height_row_open: float32  ## Measure how tall it stood then.
    box_rows*: array[4, cfloat]  ## Locate region rows show in, last frame.
    top_rows*: float  ## Measure how far rows were scrolled past top of that region, last frame.
    bottom_rows*: float  ## Measure where rows ended, from where they start, last frame.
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
    arity*: Arity  ## Hold arity that operation picker offers.
      ##   Filters list rather than greying second operand.
    operation_offered*: Option[Operation]
      ## Hold operation that `apply` showed when it was last laid out, for scripted run.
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
    reveal_picker: Slide  ## Hold how far that picker stands open.
    is_menu_selection_hovered*: bool  ## Tell whether pointer was over that menu as last laid out.
      ##   Dear ImGui's own reading, as `gui.wantsMouse` is, so both name one frame.
    is_pointer_outside*: bool  ## Tell whether pointer left window, and has not moved over it since.
    is_pointer_finger*: bool  ## Tell whether last pointer was finger, which leaves no cursor.
    box_menu_selection*: array[4, cfloat]
      ## Locate where that menu was laid out last, as left, top, width and height in window pixels.
      ##   Stands while object it follows is behind camera: menu that vanished for those frames
      ##     would be worse than one staying put.
    anchor_menu_selection*: array[2, cfloat]
      ## Locate where object that menu follows stood on screen, last time it was in front.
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
    file_asked*: Option[Asked]  ## Name file that menu asks for, until frame loop opens dialog.
      ##   Dialog hangs from window, which panel does not hold.
    is_undo_requested*, is_redo_requested*: bool  ## Tell whether key or button asked for step.
      ##   Set by key handler and consumed right after layout.
      ##     `handleEvent` has no `History`, and routing button and key through one call
      ##       stops them drifting.
    place_asked*: Option[int]
      ## Name place of `PLACES_PATH` whose page is asked for, until frame loop opens it.
    is_vsync_enabled*: bool  ## Tell whether swap waits for display refresh before returning.
    is_overlay_shown*: bool  ## Tell whether marks and names are drawn over scene, as experiment.
    count_vertices*: int  ## Count vertices that GPU shaded, last frame.
    counts_drawn*: array[Stage, int]
      ## Count objects that each kind drew last frame, and lines of lattices for `Grid`.
      ##   Zero for each stage that draws no kind; counted only while tally of stages runs.
    count_points_culled*: int
      ## Count points of last frame that lay outside view, so row says drawn of standing.
    path_export*: array[PATH_MAX, char]  ## Locate where exported frame is written.
    path_scene*: array[PATH_MAX, char]  ## Locate where scene is saved to and loaded from.
    message*: array[MESSAGE_MAX, char]  ## Report outcome of last action taken.
    said_message: float  ## Record clock reading `message` was set at.
      ##   Outcome stands `SECONDS_MESSAGE`, then fades.
    toast: Slide  ## Hold how far message shows, since it fades in and out.
    is_list_ink_forced*: bool  ## Tell whether to open edit's colour list with no click.
      ##   For scripted run; see `main.driveEscape`.
    count_demo_offered*: int  ## Count sizes menu's demo group offered, last time it was drawn.
      ##   Zero until menu has been opened once.
      ##   Read by scripted run's verdict.
      ##     That is only way headless run can say menu came up with its groups in it.
    curve*: CurveShown  ## Hold what curve of frame times draws, and slowest frame.
    box_log*: array[4, cfloat]  ## Locate switch of its scale, last frame, for scripted run.
    box_lens*: array[4, cfloat]  ## Locate field of lens in `view`, likewise.
    folds*: array[Stage, Slide]  ## Tell which stages show rows under them, and how far they turned.
    fold_sides*: Slide  ## Tell whether rows of both sides show.
    boxes_name*: array[Stage, array[4, cfloat]]  ## Locate name of each in its row, last frame.
    box_fold_sides*: array[4, cfloat]  ## Locate name that folds sides, last frame.
    box_ramp*: array[4, cfloat]  ## Locate legend of ramp that rows are coloured by, likewise.
    unaccounted*: StageShown  ## Hold what build takes and no stage inside it names.
    sides*: array[Side, StageShown]  ## Hold what each side of algebra boundary took.
    milliseconds_frame*: Option[float]
      ## Hold mean of frame that rows of stages take their share of; none before first frame closed.
    stages*: array[Stage, StageShown]  ## Hold figures that rows of stages show.
    said_stages: Option[float]  ## Record clock reading `stages` was taken at; none before first.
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
    is_diagnostics_open*: bool  ## Say whether diagnostics section was laid out last frame.
      ##   Sampler and tally run only while it is, so neither costs what nobody reads.
    is_sides_open*: bool  ## Say whether rows of both sides were laid out last frame, likewise.


func initPanel*(path_export: string): Panel =
  ## Construct panel with world furniture shown and export aimed at `path_export`.
  result.sections[Section.Objects] = initSlide(is_open = true)
  result.is_grid_shown = true
  result.is_axes_shown = true
  result.is_vsync_enabled = true
  result.is_overlay_shown = true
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
  panel.toast.turn(is_open = true, now)


func openObjects*(panel: var Panel, now: float) =
  ## Open drawer at its list of objects, as page's function of same name does.
  panel.drawer.turn(is_open = true, now)
  panel.sections[Section.Objects].turn(is_open = true, now)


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
  ##   Held in range, as scene holds it; see `objects.coefficientsHeld`.
  for b in Basis: result[b] = session.coefficients[b]
  result = result.coefficientsHeld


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

func toBox(x, y, width, height: float): array[4, cfloat] =
  ## Hold place and size as scripted runs read them.
  [cfloat(x), cfloat(y), cfloat(width), cfloat(height)]


func visibilityLabel(is_visible: bool; hide, show: Wording): Wording =
  ## Name button flipping visibility, from pair of keys caller names.
  ##   Takes its pair rather than fixing one.
  ##     Object row and menu over selection each name their own button, and both flip same way.
  ##     Conditional itself is written once.
  if is_visible: hide else: show


proc writeName(name: Wording; x, top: float): float =
  ## Write name over field; report where field starts.
  Control.FieldName.writeAt(x, top, words(name))
  top + LUT_LOOK_BY_CONTROL[Control.FieldName].height + GAP_NAME


type Grid {.pure.} = enum  ## Define grids of coefficients, so cells of two never share name.
  Edit,  ## Mark grid of row open for edit.
  View,  ## Mark grid of camera's motor.

const LUT_ID_BY_CELL = block:
  ## Hold name that Dear ImGui knows each cell by.
  var lut: array[Grid, array[Basis, string]]
  for grid in Grid:
    for b in Basis: lut[grid][b] = "##" & $grid & LUT_NAME_BY_BASIS[b]
  lut

const LUT_SAID_BY_BASIS = block:
  ## Hold name that each cell says, composed once.
  var lut: array[Basis, string]
  for b in Basis: lut[b] = basisSaid(LANGUAGE_WINDOW, b)
  lut


proc layoutCoefficientGrid(
  grid: Grid; x, top, width: float; staged: var array[Basis, float]; name: Wording; told: cstring
): tuple[bottom: float; basis: Option[Basis]; edited: Edited] =
  ## Lay out one field per basis coefficient; report which coefficient changed, and how.
  ##   Each under its basis name, each grade starting fresh line.
  ##   Grade comes from library's `grade`, so nothing hardcodes dimension.
  ##   Grade of six stands in two lines of three, since four digits with sign need that room.
  ##   Cells divide line they are on, so grade fills its row.
  ##   Only one change is reported per frame, which is all pointer can make.
  let height_cell = heightCellName() + LUT_LOOK_BY_CONTROL[Control.Cell].heightBox
  var line_top = top
  for g in Grade.low..Grade.high:
    var count_grade = 0
    for b in Basis:
      if b.grade == g: inc count_grade
    if count_grade == 0: continue
    if line_top > top: line_top += GAP_GRADE
    let line_most = if count_grade > CELLS_LINE_MOST: CELLS_LINE_BROKEN else: count_grade
    var placed = 0
    for b in Basis:
      if b.grade != g: continue
      let
        column = placed mod line_most
        count_line = min(line_most, count_grade - (placed - column))
        width_cell = (width - float(count_line - 1) * GAP_CELL) / float(count_line)
        across = float(column) * (width_cell + GAP_CELL)
        # Second column of three goes down to unit of browser, and third to nearest one.
        x_cell = x + (
          if column == 1: floor(across * unitsLayout() + 0.01) else: round(across * unitsLayout())
        ) / unitsLayout()
      if column == 0 and placed > 0: line_top += height_cell + GAP_CELL
      standLine(line_top, HEIGHT_CELL_NAME)
      Control.CellName.writeAt(x_cell, line_top, cstring(LUT_NAME_BY_BASIS[b]))
      let edited = Control.Cell.editNumber(
        cstring(LUT_ID_BY_CELL[grid][b]), x_cell, line_top + heightCellName(),
        width_cell, staged[b], STEP_COEFFICIENT, cstring(LUT_SAID_BY_BASIS[b]),
      )
      if edited.is_typed or edited.is_dragged or edited.is_settled:
        (result.basis, result.edited) = (some(b), edited)
      inc placed
    line_top += height_cell
  result.bottom = line_top
  Spoken.Group.say(x, top, width, line_top - top, words(name), told)



#[ Objects Panel ]#

func stampShown(scene: var Scene, selection: Selection, handle: int): int =
  ## Say what row of object shows, in one number: page builds row anew where any of it changes.
  ##   Read for each row near reader in each frame, and allocates nothing.
  var stamp = hash(ord(scene.inkAt(handle)))
  stamp = stamp !& hash(scene.isVisible(handle)) !& hash(handle in selection)
  for letter in scene.labelAt(handle):
    if letter == '\0': break
    stamp = stamp !& hash(letter)
  for b in Basis: stamp = stamp !& hash(scene.geometryAt(handle)[b])
  !$stamp


proc hold(
  panel: var Panel; column: Column; piece: Piece; rank: int; y: float; stamp = 0; rule = 0.0
): float =
  ## Tell `anchoring` of block that would stand at `y`, and say how far up it goes instead.
  ##   Block opens with `rule` that parts it from one above.
  let top = y - column.top + column.scroll + panel.anchoring.shift
  panel.anchoring.hold(Block(piece: piece, rank: rank, stamp: stamp, top: top, rule: rule))


proc reveal(column: Column, y: float) =
  ## Scroll drawer so that what stands at `y` comes under pinned heading and search.
  gui.scrollSet(cfloat(column.scroll + y - column.top - heightHeading() - heightSearch()))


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
    panel.say(addedMessage(LANGUAGE_WINDOW, session.label.toText.tidied), now)
  else:
    scene.setGeometryAt(session.handle.get, geometry)
    scene.setLabelAt(session.handle.get, session.label.toText)
    scene.setInk(session.handle.get, Ink(session.index_ink))
    scene.setRadius(session.handle.get, session.radius)
    panel.say(savedMessage(LANGUAGE_WINDOW, session.label.toText.tidied), now)
  history.recordEdit(scene, camera)
  panel.session = none(EditSession)


type LineObject = array[WIDTH_OBJECT_LINE, char]  ## Define text under name of object.


proc describe(geometry: Multivector, line: var LineObject): cstring {.discardable.} =
  ## Write shape word and coefficients of object into caller's storage.
  ##   Kind word first on same line, as page's `point: 3𝐞₁ - 2𝐞₂` has it.
  buildChars(line):
    describeKind(geometry, line, cursor, LANGUAGE_WINDOW)
    appendChars(line, cursor, ": ")
    formatMultivector(geometry, line, cursor)


func isBasisHeld(line: LineObject; first, count: int): bool =
  ## Tell whether part of line names basis element, whose font face asks for taller line.
  ##   Each is one letter of four bytes, and no other letter of line is.
  for at in first ..< first+count:
    if (uint8(line[at]) and 0xf0'u8) == 0xf0'u8: return true


proc heightLines(line: var LineObject, width: float): float =
  ## Measure text under name of object, over as many lines as it takes at this width.
  for first, count in Control.ObjectLine.lines(line.toCstring, width):
    result += heightLine(line.isBasisHeld(first, count))


proc writeLines(line: var LineObject; x, top, width: float): float =
  ## Write text under name of object; report where it ends.
  let look = LUT_LOOK_BY_CONTROL[Control.ObjectLine]
  result = top
  for first, count in Control.ObjectLine.lines(line.toCstring, width):
    let has_basis = line.isBasisHeld(first, count)
    standLine(result, heightLine(has_basis))
    Control.ObjectLine.writeAt(
      x, result + (if has_basis: look.ascentBasis - look.ascent else: 0.0),
      cast[cstring](addr line[first]), count = count, first = first,
    )
    result += heightLine(has_basis)


proc layoutSessionForm(panel: var Panel; is_pending: bool; x, top, width: float): float =
  ## Lay out label, colour and coefficient controls open session stages; report where they end.
  ##   Everything writes into session, never scene; nothing lands until save.
  let height_field = LUT_LOOK_BY_CONTROL[Control.Field].heightBox
  var y = writeName(NameRowLabel, x, top)
  Control.Field.editText("##label", x, y, width, panel.session.get.label, words(NameRowLabel))
  y = writeName(NameRowInk, x, y + height_field + GAP_FIELD)
  # Offer categorical run alone.
  #   Structural handles belong to furniture, and list counts positions within run.
  #   List reads names while it is drawn, so they stand on stack.
  var
    index_categorical = cint(categoricalIndex(Ink(panel.session.get.index_ink)))
    names_ink: array[COUNT_INK_CATEGORICAL, cstring]
  for index, name in names_ink.mpairs: name = nameInk(LANGUAGE_WINDOW, inkCategorical(index))
  if Control.Field.choose(
    "##colour", x, y, width, index_categorical, names_ink, words(NameRowInk),
    panel.is_list_ink_forced,
  ):
    panel.session.get.index_ink = cint(ord(inkCategorical(int(index_categorical))))
  # Size reads for point alone; line and plane take theirs from camera and horizon.
  y = writeName(NameRowSize, x, y + height_field + GAP_FIELD)
  discard Control.Field.editNumber(
    "##size", x, y, width, panel.session.get.radius, STEP_COEFFICIENT, words(NameRowSize),
    words(TipRowRadius),
  )
  panel.session.get.radius = radiusHeld(panel.session.get.radius)
  y = writeName(NameRowCoefficients, x, y + height_field + GAP_FIELD)
  let note = words(if is_pending: NoteCoefficientsNew else: NoteCoefficientsEdit)
  y += float(Control.Note.writeLines(x, y, width, note)) *
      LUT_LOOK_BY_CONTROL[Control.Note].heightLine
  layoutCoefficientGrid(
    Grid.Edit, x, y + GAP_GRADE, width, panel.session.get.coefficients, NameRowCoefficients, note
  ).bottom


proc placeRowButtons(row: ObjectRow, x_end: float): PlacedRowButtons =
  ## Name row's actions and find where each starts, ending at `x_end`.
  ##   Buttons end flush against panel's right edge, so they form one column down list.
  result.key_first = if row.is_open: NameRowCommit else: NameRowEdit
  result.key_hide = visibilityLabel(row.is_visible, NameRowHide, NameRowShow)
  result.key_last = if row.is_open: NameRowDiscard else: NameRowDelete
  result.x_last = x_end - Control.ActRow.widthAct(words(result.key_last))
  result.x_hide = result.x_last - GAP_ROW - Control.ActRow.widthAct(words(result.key_hide))
  result.x_first =
    (if row.is_open: result.x_last else: result.x_hide) - GAP_ROW -
      Control.ActRow.widthAct(words(result.key_first))


proc layoutRowButtons(
  panel: var Panel;
  scene: var Scene;
  camera: Camera;
  history: var History;
  row: ObjectRow;
  placed: PlacedRowButtons;
  label: cstring;
  top, now: float;
): bool =
  ## Lay out row's actions; report whether object goes.
  ##   Laid out from their start, since Tab walks controls in that order.
  ##   Each says object that it acts on by `label`, since ear meets it apart from its row.
  proc act(key, told: Wording; x: float; said: Wording; drop = 0.0): bool =
    ## Draw one button from `x`, and say what it does to which object.
    let name = if isHeard(): actSaid(LANGUAGE_WINDOW, said, $label) else: ""
    Control.ActRow.act(
      key, x, top - 0.5 * drop, drop = drop, told = words(told), said = cstring(name)
    )

  let told_first = if row.is_open: TipRowCommit else: TipRowEdit
  if act(placed.key_first, told_first, placed.x_first, placed.key_first):
    if not row.is_open: panel.beginSession(scene, row.handle)
    elif panel.session.isSome: panel.saveSession(scene, camera, history, now)
  if row.is_open:
    # Abandon session: composing row vanishes with nothing added, editing row reverts.
    #   Scene was never touched, so this only drops session.
    let told = if row.isPending: TipRowDiscardNew else: TipRowDiscardEdit
    if act(
      placed.key_last, told, placed.x_last, SayRowDiscard,
      LUT_LOOK_BY_CONTROL[Control.ActRow].dropCross,
    ):
      panel.session = none(EditSession)
    return
  # Offer hide and delete only where no session is open.
  #   They act on object as scene holds it, which open session is staging replacement for.
  #   Offering them mid-edit invites acting on one version while looking at another.
  #   Absent for composing row, whose object does not exist yet.
  if act(placed.key_hide, TipRowVisible, placed.x_hide, placed.key_hide):
    scene.setVisible(row.handle.get, not row.is_visible)
    history.recordEdit(scene, camera)
  act(placed.key_last, TipRowDelete, placed.x_last, placed.key_last)


proc layoutRow(
  panel: var Panel;
  scene: var Scene;
  camera: Camera;
  history: var History;
  handle: Option[int];
  column: Column;
  top, height, now: float;
  is_first: bool;
): tuple[bottom: float, is_removal_wanted: bool] =
  ## Lay out one item's controls; report where it ends, and whether user asked for it to go.
  ##   None `handle` lays out composing row: same shape, values from session.
  ##     It has no buttons acting on object that exists (hide, delete).
  ##   Hidden item's row dims rather than disappearing, and stays live.
  ##     So it stays readable and its show button clickable.
  ##   `height` is that of closed row, which its ground is drawn at before its text.
  let is_pending = handle.isNone
  gui.idPush(if is_pending: cint(OBJECTS_MAX) else: cint(handle.get))
  defer: gui.idPop()

  let is_open = is_pending or (panel.session.isSome and panel.session.get.handle == handle)
  var label_staged: Label  # Name as it is typed, shown as it will be saved.
  if is_open: toChars(panel.session.get.label.toText.tidied, label_staged)
  let
    # Bind ink first: `colour` lends, and C++ backend cannot lend from converted temporary.
    ink = if is_open: Ink(panel.session.get.index_ink) else: scene.inkAt(handle.get)
    row = ObjectRow(
      handle: handle,
      is_open: is_open,
      is_visible: is_pending or scene.isVisible(handle.get),
      tint: ink.colour,
    )
    is_picked = not is_pending and handle.get in panel.selection
    label = if is_open: label_staged.toCstring else: scene.labelAt(handle.get).toCstring
    x = if is_pending: column.x + LEFT_PENDING else: column.x
    x_end = column.x + column.width
    y_top = top + (if is_first: 0.0 else: border()) + PAD_ROW
    height_top =
      heightRowTop() + (if is_open: LUT_LOOK_BY_CONTROL[Control.ActRow].dropCross else: 0.0)

  # Draw what row stands on: rule over it, or ground of row that is picked.
  let rule = if is_first: {} else: {Edge.Top}
  if is_picked:
    drawBox(
      column.x - PAD_SECTION, top, column.width + 2.0 * PAD_SECTION, height, 8.0,
      Tone.AccentRow, Tone.Border, rule,
    )
  elif not is_first: drawRule(column.x, top, column.width)

  # Dim head of row whose object is hidden, until form under it, which is typed into.
  gui.dimBegin(if row.is_visible: 1.0 else: ALPHA_HIDDEN)

  # Lay out what picks row: box joins it to picks, and name picks it alone.
  #   Second and third object join in pick order, which names operands m and n.
  let y_tick = y_top + 0.5 * (height_top - SIDE_TICK)
  if tick(
    "##pick", x + LEFT_TICK, y_tick, is_picked, not is_pending, told = words(TipRowSelect),
    said = label,
  ):
    panel.selection.toggle(handle.get)
    panel.showSelectionMenu()  # Picking from list is picking.
  drawFill(
    x + LEFT_SWATCH, y_top + 0.5 * (height_top - SIDE_SWATCH), SIDE_SWATCH, SIDE_SWATCH,
    row.tint, 0.5 * SIDE_SWATCH,
  )
  let
    placed = row.placeRowButtons(x_end)
    look_name = LUT_LOOK_BY_CONTROL[Control.ObjectName]
    height_name = look_name.heightLine
    y_name = y_top + look_name.insetLine(height_top)
    width_name = placed.x_first - GAP_ROW - (x + LEFT_NAME)
  if not is_pending:
    let named = press("##name", x + LEFT_NAME, y_name, width_name, height_name, is_stop = false)
    if named.is_begun: freePress()
    if named.is_pressed and not isMarked():  # Drag over name marks it, and picks nothing.
      if is_picked and panel.selection.len == 1: panel.selection.clear()
      else: panel.selection.selectOnly(handle.get)
      panel.showSelectionMenu()
  result.is_removal_wanted = layoutRowButtons(
    panel, scene, camera, history, row, placed, label,
    y_top + 0.5 * (height_top - heightRowTop()), now,
  )

  # Write name and what it stands for, off session where it is open, so edit previews itself.
  #   Discard above can have closed session, and then row stands for nothing until next frame.
  let is_staged = is_open and panel.session.isSome
  if is_open and not is_staged:
    for _ in [Piece.Head, Piece.Open]: panel.anchoring.forget()
  if is_pending and not is_staged:
    gui.dimEnd()
    return (y_top + height_top + PAD_ROW, false)
  let name = if is_staged: label_staged.toCstring else: scene.labelAt(handle.get).toCstring
  Control.ObjectName.writeCut(x + LEFT_NAME, y_name, width_name, name, row.tint)
  var line: LineObject
  if is_staged: describe(panel.session.get.geometry, line)
  else: describe(scene.geometryAt(handle.get), line)
  result.bottom = line.writeLines(
    x + LEFT_ROW_LINE, y_top + height_top + GAP_ROW_LINE, x_end - (x + LEFT_ROW_LINE)
  )
  gui.dimEnd()
  if is_staged:
    var y_form = result.bottom + GAP_ROW
    let rank = handle.get(OBJECTS_MAX)
    panel.anchoring.note(Piece.Head, rank, y_form - top - (if is_first: 0.0 else: border()))
    y_form -= panel.hold(column, Piece.Form, rank, y_form)
    result.bottom = panel.layoutSessionForm(
      is_pending, x + LEFT_ROW_LINE, y_form, x_end - (x + LEFT_ROW_LINE)
    )
    panel.anchoring.note(
      Piece.Form, rank, result.bottom - y_form,
      is_typed = not panel.is_search_held and
        gui.isFieldTyped() and gui.isFocusWithin(cfloat(y_form), cfloat(result.bottom)),
    )
  result.bottom += PAD_ROW
  if is_pending:
    drawFill(
      column.x, top, WIDTH_BAR_PENDING, result.bottom - top, LUT_RGBA_BY_TONE[Tone.Accent]
    )


func positionFocused(panel: Panel): Option[int] =
  ## Find where list holds row that last held keyboard; none where search or removal took it out.
  if panel.handle_focused.isNone: return
  for position in 0..<panel.count_shown:
    if panel.handles_shown[position] == panel.handle_focused.get: return some(position)


proc measureRow(panel: var Panel; scene: Scene; handle: int; width: float) =
  ## Read height of closed row off its text, which wraps to width of drawer.
  var line: LineObject
  describe(scene.geometryAt(handle), line)
  panel.heights_row[handle] = float32(
    2.0 * PAD_ROW + heightRowTop() + GAP_ROW_LINE + line.heightLines(width - LEFT_ROW_LINE)
  )
  panel.stamps_row[handle] = some(scene.revisionPlacingAt(handle))


proc layoutRows(
  panel: var Panel;
  scene: var Scene;
  camera: Camera;
  history: var History;
  column: Column;
  top, now: float;
  is_headed: bool;
): tuple[bottom: float, removed: Option[int]] =
  ## Lay out each listed row that reader sees or keyboard can reach, and leave room for others.
  ##   Reports where list ends, and row whose removal was asked for.
  ##   Newest first, as browser lists them.
  ##   Height of row is read off its text once row comes within one view of reader, and stands
  ##       until its geometry changes. Row that nobody came near stands for one line.
  ##     Row above view that proves taller moves nothing that reader sees: scroll moves instead
  ##         (`anchoring.nim`).
  ##   Row open for edit has height of its own, since form grows as it is used.
  ##     Its closed height stands meanwhile, so list is as long as before once form shuts.
  ##   Keyboard reaches rows that nobody sees, and Tab moves it between laid out controls.
  ##     So row that holds it is laid out, with row before and row after.
  ##     So are first and last, which Tab reaches from controls above list and under it.
  ##   Hot path, once for each frame, and measured in `PROVENANCE.md`.
  ##     Linear in listed rows: comparisons alone, for each row left out.
  ##     Bounded by height of drawer: rows laid out, whose controls are whole cost.
  ##     Allocates nothing of its own.
  let
    height_view = column.foot - column.top
    position_focused = panel.positionFocused
  # Measure each row again once drawer is another width, since text wraps to it.
  #   Last height stands until then, so row at top of view keeps its place there.
  if panel.width_rows != column.width or panel.scale_rows != scaleScreen():
    (panel.width_rows, panel.scale_rows) = (column.width, scaleScreen())
    for stamp in panel.stamps_row.mitems:
      if stamp.isSome: stamp = some(STAMP_STALE)
  panel.count_rows_laid = 0
  var is_focused = false
  # Walk by heights of last frame too, since page picks by those which rows it reads.
  let thickness = border()  # Same for each row, and list can hold thousands.
  var
    (y, y_last) = (top, top)
    y_list = top  # List starts here, once anchor moved it.
  for position in countdown(panel.count_shown - 1, 0):
    let
      handle = panel.handles_shown[position]
      is_first = not is_headed and position == panel.count_shown - 1
      rule = if is_first: 0.0 else: thickness
      is_open = panel.session.isSome and panel.session.get.handle == some(handle)
      is_measured = panel.stamps_row[handle] == some(scene.revisionPlacingAt(handle))
    if panel.stamps_row[handle].isNone:
      panel.heights_row[handle] = HEIGHT_ROW_ESTIMATE
    let
      height_last = rule + float(panel.heights_row[handle])
      is_near =
        y_last + height_last > column.top - height_view and y_last < column.foot + height_view
    y_last += height_last
    if not is_open and not is_measured and (is_near or panel.is_list_whole):
      panel.measureRow(scene, handle, column.width)
    let
      height = rule + float(if is_open: panel.height_row_open else: panel.heights_row[handle])
      is_shown = y + height >= column.top and y <= column.foot
      is_end = position in [0, panel.count_shown - 1]
      is_beside_focus =
        position_focused.isSome and abs(position - position_focused.get) <= 1
    if is_near or is_open:
      # Keep row that reader sees in its place, whatever came or went above it.
      let y_before = y
      if is_open:
        y -= panel.hold(column, Piece.Open, handle, y, rule = rule)
        y -= panel.hold(column, Piece.Head, handle, y + rule)
      else:
        let stamp = scene.stampShown(panel.selection, handle)
        y -= panel.hold(column, Piece.Row, handle, y, stamp, rule)
        panel.anchoring.note(Piece.Row, handle, height)
      y_list += y - y_before
    if is_open and panel.frames_row_wanted > 0: column.reveal(y)
    if not (is_open or is_shown or is_end or is_beside_focus or panel.is_list_whole):
      y += height
      continue
    enterRow(
      handle, panel.count_shown - 1 - position + ord(is_headed),
      is_far = not (is_near or (is_beside_focus and panel.is_row_focused)),
    )
    let
      shift_row = panel.anchoring.shift
      laid = layoutRow(
        panel, scene, camera, history, some(handle), column, y, height, now, is_first
      )
      moved_form = panel.anchoring.shift - shift_row
    leaveRow()
    y_list -= moved_form
    if laid.is_removal_wanted: result.removed = some(handle)
    if is_open:
      panel.tops_row_open = [y - y_list, laid.bottom - y_list]
      panel.height_row_open = float32(laid.bottom + moved_form - y - rule)
      panel.anchoring.note(Piece.Open, handle, laid.bottom + moved_form - y)
    inc panel.count_rows_laid
    # Keep last row that matches, since earlier one can hold place that keyboard had last frame.
    #   Button that mouse pressed takes no keys, so page lets its row go; Tab still sets out there.
    if gui.isFocusWithin(cfloat(y), cfloat(laid.bottom)):
      (panel.handle_focused, is_focused) = (some(handle), gui.idFocused() != 0)
    y = if is_open: laid.bottom else: y + height
  result.bottom = y
  panel.bottom_rows = y - y_list
  panel.is_row_focused = is_focused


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


proc layoutSearch(panel: var Panel; scene: Scene; column: Column; top: float): bool =
  ## Lay out search over objects list, then what it leaves; report whether search changed.
  ##   What it leaves is count, and `select all`.
  ##   Pinned under heading while rows pass below it.
  ##   Count and `select all` show only while search narrows, as on page.
  ##   List is filtered between field and count, so both read what was typed this frame.
  ##     Field keeps width that count of last frame left it, since it is drawn first.
  let
    is_searching = isSearching(panel.search)
    width_select = Control.ActRow.widthAct(words(NameListSelect))
    height_field = LUT_LOOK_BY_CONTROL[Control.Field].heightBox
  gui.pinBegin()
  drawFill(
    column.x - PAD_SECTION, top, column.width + 2.0 * PAD_SECTION, heightSearch(), GROUND_HEADING
  )
  var line: array[32, char]
  func say(line: var array[32, char]; panel: Panel; scene: Scene): cstring =
    ## Write how many objects are shown, of how many scene holds.
    buildChars(line):
      appendShownCounted(line, cursor, LANGUAGE_WINDOW, panel.count_shown, scene.len)
  let
    width_shown = Control.Shown.widthLine(line.say(panel, scene))
    width_rest =
      if is_searching: width_shown + width_select + 2.0 * GAP_COLUMN else: 0.0
    width_field = column.width - width_rest
  # Offer way to empty field inside it, and lay it out first, so press on it reaches no text.
  let
    look_clear = LUT_LOOK_BY_CONTROL[Control.FieldClear]
    width_clear = Control.FieldClear.widthLine(words(NameListClear)) + 2.0 * look_clear.pad_x
    x_clear = column.x + width_field - 1.0 - width_clear
    clear =
      if panel.search[0] == '\0': Press()
      else: press("##clear", x_clear, top, width_clear, height_field, is_stop = false)
  if panel.search[0] != '\0':
    Spoken.Button.say(
      x_clear, top, width_clear, height_field, words(SayListClear), words(SayListClear)
    )
  # Ask for keyboard right before field, since it goes to whatever is laid out next.
  if panel.is_search_focus_wanted:
    gui.focusNext()
    panel.is_search_focus_wanted = false
  if clear.is_pressed:
    panel.search[0] = '\0'
    panel.is_search_focus_wanted = true  # Reader types next search at once.
  let is_edited = Control.Field.editText(
    "##search", column.x, top, width_field, panel.search, words(SayListSearch),
    words(NameListSearch), PAD_SEARCH_END - LUT_LOOK_BY_CONTROL[Control.Field].pad_x,
    words(TipListSearch),
  )
  panel.is_search_held = gui.isFocusWithin(cfloat(top), cfloat(top + height_field))
  result = is_edited or clear.is_pressed
  if panel.search[0] != '\0':
    Control.FieldClear.writeAt(
      x_clear + look_clear.pad_x, top + look_clear.insetLine(height_field),
      words(NameListClear), LUT_RGBA_BY_TONE[if clear.is_over: Tone.Body else: look_clear.ink],
    )
    tip(x_clear, top, width_clear, height_field, words(SayListClear))
  panel.refreshShown(scene)
  if is_searching:
    Control.Shown.writeAt(
      column.x + width_field + GAP_COLUMN,
      top + LUT_LOOK_BY_CONTROL[Control.Shown].insetLine(height_field),
      line.say(panel, scene),
    )
    let
      height_select = LUT_LOOK_BY_CONTROL[Control.ActRow].heightBox
      x = column.x + column.width - width_select
      y = top + 0.5 * (height_field - height_select)
      is_pressed = Control.ActRow.act(
        NameListSelect, x, y, is_enabled = panel.count_shown > 0, told = words(TipListSelect)
      )
    if is_pressed:
      # Rows in order shown, newest first, after picks already made, so operands reader picked
      #   stay first.
      var picked: array[OBJECTS_MAX, int]
      for position in 0..<panel.count_shown:
        picked[position] = panel.handles_shown[panel.count_shown-1-position]
      panel.selection.addAll picked.toOpenArray(0, panel.count_shown - 1)
      panel.showSelectionMenu()  # Picking from list is picking.
  gui.pinEnd()
  gui.pinFoot(cfloat(top + heightSearch()))


proc removeRow*(
  panel: var Panel; scene: var Scene; camera: Camera; history: var History; handle: int; now: float
) =
  ## Take object out of scene, as button of its row asks, in one step of undo.
  ##   Drops its session, which has nothing left to commit against.
  # Read label out before removal takes it, so sentence can still name what went.
  let label = scene.labelAt(handle).toText
  scene.removeObject(handle)
  panel.say(deletedMessage(LANGUAGE_WINDOW, label), now)
  # Shut menu's picker where one of its operands goes; menu itself stands as it stood.
  if handle in panel.selection: panel.is_menu_selection_picking = false
  panel.selection.pruneDead(scene)
  if panel.session.isSome and panel.session.get.handle == some(handle):
    panel.session = none(EditSession)
  history.recordEdit(scene, camera)


proc layoutObjects(
  panel: var Panel;
  scene: var Scene;
  camera: Camera;
  history: var History;
  column: Column;
  top, now: float;
): float =
  ## Lay out every item search leaves or keeps, plus row being composed if there is one.
  ##   Reports where they end.
  ##   At most one removal per frame, since click lands on one button.
  ##   `now` is forwarded to whichever row commits fresh object, so it animates in.
  let is_composing = panel.session.isSome and panel.session.get.handle.isNone
  proc note(head: Head; key: Wording; top: float): float =
    ## Write why list is empty; report where note ends.
    let y = top + GAP_ROW
    enterRow(head.toHandle, 0)
    defer: leaveRow()
    y + LUT_LOOK_BY_CONTROL[Control.Note].heightLine *
        float(Control.Note.writeLines(column.x, y, column.width, words(key)))
  if scene.len == 0 and not is_composing:
    panel.is_search_focus_wanted = false  # Nothing to search.
    return note(Head.Empty, NoteListEmpty, top)

  # Pin search under heading, until list itself leaves.
  let
    height_list = panel.heights_section[Section.Objects] - heightHeading() - 2.0 * PAD_SECTION
    y_search = max(top, min(column.top + heightHeading(), top + height_list - heightSearch()))
  let is_search_changed = panel.layoutSearch(scene, column, y_search)
  if is_search_changed: panel.anchoring.release()

  # Head list with composing row: newest thing here, with no `born` to sort by.
  var
    y = top + heightSearch()
    is_headed = false
  y -= panel.hold(column, Piece.List, 0, y)
  let
    y_list = y
    shift_list = panel.anchoring.shift
  if is_composing:
    if panel.frames_row_wanted > 0: column.reveal(y)
    for piece in [Piece.Open, Piece.Head]: y -= panel.hold(column, piece, OBJECTS_MAX, y)
    let
      (y_row, shift_row) = (y, panel.anchoring.shift)
      is_far = y + float(panel.height_row_open) <= 2.0 * column.top - column.foot
        # Page writes no row that stands more than one screen above view.
    enterRow(Head.New.toHandle, 0, is_far)
    y = layoutRow(
      panel, scene, camera, history, none(int), column, y, 0.0, now, is_first = true
    ).bottom
    leaveRow()
    let height_row = y + panel.anchoring.shift - shift_row - y_row
    panel.height_row_open = float32(height_row)
    panel.anchoring.note(Piece.Open, OBJECTS_MAX, height_row)
    is_headed = true
  # Note heads list where nothing matched, above any picks kept, so kept rows never read as
  #   matches.
  elif panel.count_matched == 0:
    y = note(Head.Unmatched, NoteListUnmatched, y)
    is_headed = true

  let
    rows = layoutRows(panel, scene, camera, history, column, y, now, is_headed)
    y_rows = column.top + heightHeading() + heightSearch()
  if is_search_changed:
    # Bring first row under search, where reader was scrolled past it, as page does.
    #   Narrowed list is shorter than one it replaced, and offset into longer one names nothing.
    if y_list < y_rows: column.reveal(y_list)
  panel.box_rows = toBox(column.x, y_rows, column.width, column.foot - y_rows)
  panel.top_rows = y_rows - y_list
  panel.anchoring.note(Piece.List, 0, rows.bottom + panel.anchoring.shift - shift_list - y_list)
  if rows.removed.isSome: panel.removeRow(scene, camera, history, rows.removed.get, now)
  rows.bottom



#[ Apply Section ]#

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


proc namesSaid(
  operations: array[COUNT_OPERATION, Operation], count: int
): array[COUNT_OPERATION, cstring] =
  ## Name operations offered as ear hears them, since symbols alone say nothing aloud.
  ##   Empty in frame that nobody hears.
  if not isHeard(): return
  for position in 0..<count: result[position] = words(operations[position].toWording)


func positionLast(panel: Panel, arity: Arity): cint =
  ## Find where list of this arity offers whatever was last applied at it.
  ##   List is filtered per arity, so position in other one names unrelated operation here.
  let (_, offered, count) = offerOperationsOfArity(arity)
  for position in 0..<count:
    if offered[position] == panel.operations.operationLast(arity): return cint(position)


func openArity(panel: var Panel, arity: Arity) =
  ## Offer operations of this arity in `apply`, on whatever was last applied at it.
  panel.arity = arity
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
  if panel.arity != arity_implied: panel.openArity(arity_implied)
  let position_first = positionCombo(handles, count, panel.selection.at(0))
  if position_first.isSome: panel.index_operand_first = position_first.get
  if panel.selection.len >= 2:
    let position_second = positionCombo(handles, count, panel.selection.at(1))
    if position_second.isSome: panel.index_operand_second = position_second.get


func settleOperands(panel: var Panel, handles: openArray[int], count: int) =
  ## Settle which objects operand pickers of `apply` name, as scene and picks now stand.
  ##   Fall back to first object where undo or removal left place past end of list, as page does.
  if int(panel.index_operand_first) >= count: panel.index_operand_first = 0
  if int(panel.index_operand_second) >= count: panel.index_operand_second = 0
  panel.adoptSelectionAsOperands(handles, count)


func operands(panel: Panel; handles: openArray[int]; count: int): tuple[first, second: int] =
  ## Read both operands that `apply` would take, as handles.
  ##   Unary operation ignores second; naming first keeps stale picker reading out.
  result.first = handles[clamp(int(panel.index_operand_first), 0, count-1)]
  result.second =
    if panel.arity == Arity.Two: handles[clamp(int(panel.index_operand_second), 0, count-1)]
    else: result.first


func previewAnew(panel: var Panel, scene: Scene) =
  ## Preview again what `apply` would build, where section under it changed scene or picks.
  ##   Section previewed scene that stood before, as object that is gone since: view would set
  ##     out to it for one frame, and stop there.
  panel.preview = none(Preview)
  var
    handles: array[OBJECTS_MAX, int]
    count = 0
  for handle, _ in scene.pairs:
    handles[count] = handle
    inc count
  if count == 0: return
  panel.settleOperands(handles, count)
  let
    (_, operations, count_offered) = offerOperationsOfArity(panel.arity)
    (first, second) = panel.operands(handles, count)
  panel.preview = scene.previewApplying(
    operations[clamp(int(panel.index_operation), 0, count_offered-1)], first, second
  )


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


proc layoutApply(
  panel: var Panel;
  scene: var Scene;
  camera: Camera;
  history: var History;
  column: Column;
  top, now: float;
): float =
  ## Lay out controls that derive fresh object by applying library operation to operands.
  ##   Reports where they end.
  ##   Longer than sixty-line default.
  ##     One run of controls over one set of offer lists.
  ##     Lists live exactly as long as controls indexing them.
  ##   Object names are `cstring`s borrowed from scene's label storage.
  let (x, width) = (column.x, column.width)
  if scene.len == 0:
    let count = Control.Note.writeLines(x, top, width, words(NoteSceneEmpty))
    return top + float(count) * LUT_LOOK_BY_CONTROL[Control.Note].heightLine

  # Offer every live item by label; `handles` translates list's dense position back.
  var
    names: array[OBJECTS_MAX, cstring]
    handles: array[OBJECTS_MAX, int]
    count = 0
  for handle, _ in scene.pairs:
    names[count] = scene.labelAt(handle).toCstring
    handles[count] = handle
    inc count
  panel.settleOperands(handles, count)

  # Offer arity as two switches in one pill: both choices show, and one press turns to other.
  let
    height_field = LUT_LOOK_BY_CONTROL[Control.Field].heightBox
    inset = LUT_LOOK_BY_CONTROL[Control.Track].pad_x + border()
    width_switch = 0.5 * (width - 2.0 * inset - GAP_CHIP)
  var y = writeName(NameApplyArity, x, top)
  Control.Track.drawBox(x, y, width, heightTrack())
  for (arity, key) in [(Arity.One, NameApplyUnary), (Arity.Two, NameApplyBinary)]:
    let x_switch = x + inset + float(ord(arity) - ord(Arity.low)) * (width_switch + GAP_CHIP)
    # Switch that is on already keeps operation that person chose.
    if switch(key, x_switch, y + inset, panel.arity == arity, width_switch) and
        panel.arity != arity:
      panel.openArity(arity)
  tip(x, y, width, heightTrack(), words(TipApplyArity))
  Spoken.Group.say(x, y, width, heightTrack(), words(NameApplyArity), words(TipApplyArity))

  let
    (notations, operations, count_offered) = offerOperationsOfArity(panel.arity)
    names_said = operations.namesSaid(count_offered)
  y = writeName(NameApplyOperation, x, y + heightTrack() + GAP_FIELD)
  Control.Field.choose(
    NameApplyOperation.toId, x, y, width, panel.index_operation,
    notations.toOpenArray(0, count_offered - 1), words(NameApplyOperation),
    told = words(TipApplyOperation), names = names_said.toOpenArray(0, count_offered - 1),
  )
  let
    operation = operations[clamp(int(panel.index_operation), 0, count_offered-1)]
    is_binary = panel.arity == Arity.Two
    top_operands = y + height_field + GAP_FIELD
    width_operand = if is_binary: 0.5 * (width - GAP_COLUMN) else: width
  panel.operation_offered = some(operation)

  proc pick(key, told: Wording; x: float; index: var cint) =
    ## Lay out picker of one operand.
    let y = writeName(key, x, top_operands)
    Control.Field.choose(
      key.toId, x, y, width_operand, index, names.toOpenArray(0, count - 1), words(key),
      told = words(told),
    )
  pick(NameApplyFirst, TipApplyFirst, x, panel.index_operand_first)
  if is_binary:
    pick(
      NameApplySecond, TipApplySecond, x + width_operand + GAP_COLUMN, panel.index_operand_second
    )
  y = top_operands + LUT_LOOK_BY_CONTROL[Control.FieldName].height + GAP_NAME + height_field

  let (first, second) = panel.operands(handles, count)
  # Preview what `apply` would build, from very three readings button passes on.
  #   Preview then cannot name different construction from commit
  #   (`applyPickedOperation`).
  #   Resolved here so it follows pickers as worked; closed section previews nothing.
  panel.preview = scene.previewApplying(operation, first, second)
  y += PAD_SECTION
  if Control.ActFirst.act(NameApplyAct, x, y, width):
    applyPickedOperation(panel, scene, camera, history, operation, first, second, now)
  y + LUT_LOOK_BY_CONTROL[Control.ActFirst].heightBox



#[ View Section ]#

func commitDistance*(panel: var Panel, camera: var Camera, distance: float) =
  ## Take distance view section's field settled on, and halt standing tween, as page's does.
  ##   Zero or below lands on near limit, through `camera.distanceHeld`, as on page
  ##   (repository issue 632). Typed entry left empty never reaches here: Dear ImGui keeps
  ##   value field held, as page's field does.
  camera.dollyTo distance
  panel.tween_camera.halt()


func commitMotor*(panel: var Panel; camera: var Camera; b: Basis; coefficient: float) =
  ## Take one coefficient view section's grid settled on, and halt standing tween, as page's does.
  ##   Changed one alone is written into live motor; fields hold doubles, as motor does.
  ##     Motor about world origin, as every reading is; see `camera.stanceWorld`.
  ##   Number that names no motion leaves camera where it stood; see `camera.motorRigid`.
  var typed = camera.stanceWorld.motor.toMultivector
  typed[b] = coefficient
  let settled = motorRigid(typed)
  if settled.isNone: return
  camera = camera.placedAtMotor(settled.get)
  panel.tween_camera.halt()


func commitFieldOfView*(camera: var Camera, degrees: float) =
  ## Take field of view view section's field settled on, held inside its bounds.
  ##   Through `camera.fieldOfViewHeld`, as page's field is (repository issue 632).
  ##   Typed entry passes widget's bounds, which hold drag alone.
  camera.degrees_field_of_view = fieldOfViewHeld(degrees)


proc layoutView(
  panel: var Panel; camera: var Camera; column: Column; top, speed: float
): float =
  ## Lay out camera's placement: motor as value, readings derived from it, and lens.
  ##   Reports where they end.
  ##   Motor is value, in grid object's own coefficients stand in. `motorRigid` settles
  ##   typed one on motion it names, so no field can carry camera off rigid.
  ##   Typed number settles as reader leaves its field, and dragged one at once.
  ##   Angles are read off motor, and never typed: two numbers name no roll.
  ##   Distance shows only with selection, which frame rule measures it from.
  ##   Speed shows only without, which is when camera flies.
  ##     `speed` is in units per second.
  ##   Typed placement halts standing tween, as page's own fields do; see `halt`.
  ##   World furniture toggles live in `layoutChips`, flipped constantly while orbiting.
  # Lay motor out, and take coefficient that reader changed.
  let
    motor = camera.stanceWorld.motor.toMultivector
    y_grid = writeName(NameViewMotor, column.x, top)
  tip(column.x, top, column.width, y_grid - top, words(TipViewMotor))
  var staged: array[Basis, float]
  for b in Basis: staged[b] = motor[b]
  let grid = layoutCoefficientGrid(
    Grid.View, column.x, y_grid, column.width, staged, NameViewMotor, words(TipViewMotor)
  )
  if grid.basis.isSome and (grid.edited.is_dragged or grid.edited.is_settled):
    panel.commitMotor(camera, grid.basis.get, staged[grid.basis.get])

  # Lay readings and fields out in two lines of two.
  let
    look_reading = LUT_LOOK_BY_CONTROL[Control.Reading]
    height_field = LUT_LOOK_BY_CONTROL[Control.Field].heightBox
    height_reading = look_reading.heightLine + 2.0 * look_reading.pad_y  # It wears no border.
    height_name = LUT_LOOK_BY_CONTROL[Control.FieldName].height + GAP_NAME
    width = 0.5 * (column.width - GAP_COLUMN)
    (x_left, x_right) = (column.x, column.x + width + GAP_COLUMN)
    top_readings = grid.bottom + GAP_FIELD
    top_fields = top_readings + height_name + height_reading
  var line: array[WIDTH_READING, char]
  proc read(key, told: Wording; x, top: float; text: cstring) =
    ## Write one reading under its name.
    let y = writeName(key, x, top)
    Control.Reading.writeAt(x, y + look_reading.pad_y, text)
    tip(x, y, width, height_reading, words(told))
  read(
    NameViewAzimuth, TipViewAzimuth, x_left, top_readings,
    buildChars(line, appendDegrees(line, cursor, LANGUAGE_WINDOW, camera.azimuth)),
  )
  read(
    NameViewElevation, TipViewElevation, x_right, top_readings,
    buildChars(line, appendDegrees(line, cursor, LANGUAGE_WINDOW, camera.elevation)),
  )
  if panel.selection.len > 0:
    var distance = camera.distance
    let
      y = writeName(NameViewDistance, x_left, top_fields)
      edited = Control.Field.editNumber(
        "##distance", x_left, y, width, distance, STEP_DISTANCE, words(NameViewDistance),
        words(TipViewDistance),
      )
    if edited.is_dragged or edited.is_settled: panel.commitDistance(camera, distance)
  else:
    read(
      NameViewSpeed, TipViewSpeed, x_left, top_fields,
      buildChars(
        line, appendSpeedLight(line, cursor, LANGUAGE_WINDOW, speed / SPEED_LIGHT)
      ),
    )
  block:
    var degrees = float(camera.degrees_field_of_view)
    let
      y = writeName(NameViewLens, x_right, top_fields)
      edited = Control.Field.editNumber(
        "##lens", x_right, y, width, degrees, STEP_LENS, words(NameViewLens), words(TipViewLens)
      )
    panel.box_lens = toBox(x_right, y, width, LUT_LOOK_BY_CONTROL[Control.Field].heightBox)
    if edited.is_dragged or edited.is_settled: commitFieldOfView(camera, degrees)
  top_fields + height_name +
    (if panel.selection.len > 0: height_field else: max(height_field, height_reading))



#[ Diagnostics Section ]#

type Flow = object  ## Define where next row of diagnostics starts.
  x, width: float
  bottom: float  ## Hold where last row ended.
  margin: float  ## Hold room it asks for under it; larger of two that meet stands, as on page.


func start(flow: Flow, margin = PITCH_LINE): float = flow.bottom + max(flow.margin, margin)
  ## Find where row that asks for this room over it starts.


func close(flow: var Flow; bottom: float; margin = PITCH_LINE) =
  ## End row here, with this room under it.
  (flow.bottom, flow.margin) = (bottom, margin)


type Phrase = object  ## Define words that follow on others with no blank, in look of their own.
  control: Control
  text: cstring
  lead: float  ## Leave this much before them.
  alpha: float


proc layoutPhrases(
  phrases: openArray[Phrase]; x, top, width: float; ink: Rgba; is_drawn: bool
): tuple[count: int, width: float] =
  ## Write phrases one after other, on one baseline, over as many lines as they take at `width`.
  ##   Reports count of lines, and width of widest one.
  ##   Line ends at blank or hyphen inside phrase, and never between two, as in browser.
  ##     So width of zero gives each part that no line can break its own line.
  let look = LUT_LOOK_BY_CONTROL[phrases[0].control]
  var (at, first) = (0, 0)  # Phrase that line starts in, and byte of it.
  while at < phrases.len:
    # Take each part that still fits, up to its break.
    var
      (at_end, end_line, width_line) = (-1, 0, 0.0)
      (p, until, used) = (at, first, 0.0)
    while p < phrases.len:
      let
        phrase = phrases[p]
        start = if p == at: first else: 0
        lead = if start == 0: phrase.lead else: 0.0
      if until < phrase.text.len: inc until
      while until < phrase.text.len and phrase.text[until] != ' ' and
          not gui.breaksAt(phrase.text, cint(until)): inc until
      let reached = used + lead +
          phrase.control.widthLine(cast[cstring](addr phrase.text[start]), until - start)
      if until == phrase.text.len and p < phrases.high:
        (p, until, used) = (p + 1, 0, reached)
        continue
      if at_end >= 0 and reached > width + 0.01: break
      (at_end, end_line, width_line) = (p, until, reached)
      if until == phrase.text.len: break

    # Write each phrase's share of line.
    var x_phrase = x
    let baseline = top + float(result.count) * look.heightLine + look.leading + look.ascent
    for p in at..at_end:
      let
        phrase = phrases[p]
        start = if p == at: first else: 0
        count = (if p == at_end: end_line else: phrase.text.len) - start
        text = cast[cstring](addr phrase.text[start])
      if start == 0: x_phrase += phrase.lead
      if is_drawn:
        standLine(top + float(result.count) * look.heightLine, look.heightLine)
        if p < at_end: joinLine()
        phrase.control.writeAt(
          x_phrase, baseline - LUT_LOOK_BY_CONTROL[phrase.control].ascent, text, ink,
          phrase.alpha, count, start,
        )
      x_phrase += phrase.control.widthLine(text, count)
    inc result.count
    result.width = max(result.width, width_line)
    (at, first) = (at_end, end_line)
    if phrases[at].text[first] == ' ': inc first
    if first >= phrases[at].text.len: (at, first) = (at + 1, 0)


proc shareRow(name, figure: openArray[Phrase], width: float): tuple[name, figure: float] =
  ## Split width of row between its name and its figure, as `.diagnostic-line` of page does.
  ##   Name keeps one line where window is wide, and gives in proportion where it is narrow.
  ##   Neither gets less than its widest part that no line can break.
  let
    ink = LUT_RGBA_BY_TONE[Tone.Body]
    whole_name = layoutPhrases(name, 0.0, 0.0, Inf, ink, is_drawn = false).width
    whole_figure = layoutPhrases(figure, 0.0, 0.0, Inf, ink, is_drawn = false).width
    room = width - GAP_FIGURE
  if whole_name + whole_figure <= room or float(gui.viewportWidth()) >= WIDTH_VIEW_NAMED:
    return (whole_name, room - whole_name)
  let
    least_name = layoutPhrases(name, 0.0, 0.0, 0.0, ink, is_drawn = false).width
    least_figure = layoutPhrases(figure, 0.0, 0.0, 0.0, ink, is_drawn = false).width
  result.name = max(least_name, room * whole_name / (whole_name + whole_figure))
  result.figure = room - result.name
  if result.figure < least_figure: result = (room - least_figure, least_figure)


proc layoutFigure(
  flow: var Flow; name, figure: cstring; indent = 0.0; where = cstring""; tally = cstring"";
  told = cstring""; ink_name = LUT_RGBA_BY_TONE[Tone.Muted];
  ink_figure = LUT_RGBA_BY_TONE[Tone.Body];
) =
  ## Lay out one row: name at left, figure at right.
  ##   `where` names modules behind row, and `tally` counts what stage drew; both follow name.
  let
    top = flow.start
    phrase_name = Phrase(control: Control.FigureName, text: name, alpha: 1.0)
    phrase_figure = Phrase(control: Control.Figure, text: figure, alpha: 1.0)
    phrases = [
      phrase_name,
      if tally.len > 0:
        Phrase(
          control: Control.FigureName, text: tally, lead: Control.FigureName.widthLine(" "),
          alpha: 1.0,
        )
      else:
        Phrase(control: Control.FigureWhere, text: where, lead: PITCH_LINE, alpha: ALPHA_WHERE),
    ]
    last = if tally.len > 0 or where.len > 0: 1 else: 0
    widths = shareRow(phrases.toOpenArray(0, last), [phrase_figure], flow.width - indent)
    named = layoutPhrases(
      phrases.toOpenArray(0, last), flow.x + indent, top, widths.name, ink_name, is_drawn = true
    )
  # Wrap figure that its row has no room for under itself, each line ending where row ends.
  var bottom = top
  for first, count in Control.Figure.lines(figure, widths.figure):
    let line = cast[cstring](addr figure[first])
    Control.Figure.writeAt(
      flow.x + flow.width - Control.Figure.widthLine(line, count), bottom, line, ink_figure,
      count = count, first = first,
    )
    bottom += heightFigure()
  bottom = max([
    bottom, top + heightFigure(),
    top + float(named.count) * LUT_LOOK_BY_CONTROL[Control.FigureName].heightLine,
  ])
  if told.len > 0: tip(flow.x, top - 3.0, flow.width, bottom - top + 6.0, told)
  flow.close(bottom)


proc layoutLegend(flow: var Flow, name: Wording): float =
  ## Lay out words over rows that follow; report where they start.
  result = flow.start(2.0)
  Control.Legend.writeAt(flow.x, result, words(name))
  flow.close(result + LUT_LOOK_BY_CONTROL[Control.Legend].height, 8.0)


proc layoutNote(flow: var Flow, note: Wording) =
  ## Lay out sentence across whole width.
  let
    top = flow.start
    count = Control.FigureNote.writeLines(flow.x, top, flow.width, words(note))
  flow.close(top + float(count) * LUT_LOOK_BY_CONTROL[Control.FigureNote].heightLine)


proc drawAxis(curve: var CurveShown, box: array[4, cfloat]) =
  ## Draw rules and reference lines of curve under it, in box of plot.
  ##   Rule wears its label under its line at left margin, but foot of plot, where curve starts.
  ##   Reference line is dashed, and named twice: rate at its top, and duration at its foot.
  let
    (left, top) = (float(box[0]), float(box[1]))
    (width, height) = (float(box[2]), float(box[3]))
    ink = LUT_RGBA_BY_TONE[Tone.Muted]
    halo = block:
      var ground = LUT_RGBA_BY_TONE[Tone.SurfaceSolid]
      ground.alpha = ALPHA_AXIS_HALO
      ground
    height_text = LUT_LOOK_BY_CONTROL[Control.Plot].height
  proc line(x1, y1, x2, y2, alpha: float) =
    ## Stroke one thin line of plot.
    var points = [cfloat(x1), cfloat(y1), cfloat(x2), cfloat(y2)]
    gui.stroke(addr points[0], 2, false, 1.0, MITER_CANVAS, ink.channels, cfloat(alpha))
  var width_rules = 0.0
  for rule in rules(curve.is_logarithmic):
    let
      up = heightAt(rule.share, curve.is_logarithmic)
      y = clamp(round((1.0 - up) * height) + 0.5, 0.5, height - 0.5)
    line(left, top + y, left + width, top + y, ALPHA_AXIS_RULE)
    if rule.label.len > 0:
      width_rules = max(width_rules, Control.Plot.widthLine(cstring(rule.label)))
      Control.Plot.writeAt(left + 2.0, top + y, cstring(rule.label), ALPHA_AXIS_TEXT)

  # Measure both labels of each reference line, then place each whose labels find room.
  var
    labels: array[LINES_REFERENCE.len, array[2, array[8, char]]]
    widths: array[LINES_REFERENCE.len, float]
  for index, line in LINES_REFERENCE:
    for (at, value, digits) in [(0, line.rate, 0), (1, line.milliseconds, 1)]:
      let label = buildChars(labels[index][at]):
        appendFixed(labels[index][at], cursor, value, digits)
      widths[index] = max(widths[index], Control.Plot.widthLine(label))
  curve.lines = {}
  for index, placed in place(widths, width, curve.axis.milliseconds, width_rules):
    if not placed.is_shown: continue
    curve.lines.incl index
    let x = left + placed.x
    for dash in 0 .. int(height / 5.0):
      let y = top + 5.0 * float(dash)
      line(x, y, x, min(y + 2.0, top + height), ALPHA_AXIS_LINE)
    for at in 0..1:
      let
        label = cstring(addr labels[index][at][0])
        x_label = if placed.is_label_left: x - 2.0 - Control.Plot.widthLine(label) else: x + 2.0
        y_label = if at == 0: top else: top + height - 1.0 - height_text
      Control.Plot.writeHaloed(
        x_label, y_label, label, ink, halo, 0.5 * PIXELS_HALO, ALPHA_AXIS_TEXT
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
  template strokeRun() =
    ## Draw points gathered in colour of their band.
    gui.stroke(
      addr points[0], cint(count), false, 1.5, MITER_CANVAS,
      LUT_COLOUR_BY_SPEED[speed].channels, 1.0,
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
      strokeRun()
      (points[0], points[1]) = (points[2*count-2], points[2*count-1])
      (count, speed) = (1, speed_here)
  strokeRun()


template textOrAbsent(line: untyped): cstring =
  ## Read line beside curve, or dash before first frame gave one, as page's rows start.
  ##   Template, so address is taken of caller's own storage; see `scene.toCstring`.
  if line[0] == '\0': words(NameDiagnosticsAbsent) else: line.toCstring


proc layoutCurve(panel: var Panel; flow: var Flow; now: float) =
  ## Lay out curve that says how often frame runs long, then its axis, switch and tail.
  ##   Same reference lines, bands, axis and glide as page's, from `exceedance`.
  ##   Axis is eased in each frame, and shares under it are taken five times in second.
  let
    top_plot = flow.start(0.0)
    box = toBox(flow.x, roundScreen(top_plot), flow.width, HEIGHT_CURVE)
  tip(flow.x, float(box[1]), flow.width, HEIGHT_CURVE, words(TipDiagnosticsCurve))
  Spoken.Image.say(
    flow.x, float(box[1]), flow.width, HEIGHT_CURVE, words(SayDiagnosticsCurve),
    words(TipDiagnosticsCurve),
  )
  gui.lookPause(true)  # Page paints plot on canvas, whose letters no log of it holds.
  if panel.curve.span.isSome:
    panel.curve.axis.ease(extentWanted(panel.curve.span.get.last), 1000.0 * now)
    # Cut curve at edge of plot, as canvas of page does: axis that glides ends short of it.
    gui.clipBegin(box[0], box[1], box[2], box[3])
    panel.curve.drawAxis(box)
    panel.curve.drawCurve(box)
    gui.clipEnd()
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
  gui.lookPause(false)
  flow.close(top_plot + HEIGHT_CURVE, 0.0)

  # Say what axis reads beside its switch, and tail on line of its own.
  let
    top = flow.start(2.0)
    height_switch = LUT_LOOK_BY_CONTROL[Control.SwitchSmall].heightBox
    height_text = LUT_LOOK_BY_CONTROL[Control.LegendAxis].height
    text_axis = panel.curve.text_axis.textOrAbsent
    x_switch = flow.x + Control.LegendAxis.widthLine(text_axis) + GAP_CHIP
  Control.LegendAxis.writeAt(
    flow.x, top + LUT_LOOK_BY_CONTROL[Control.LegendAxis].insetLine(height_switch), text_axis
  )
  if switch(
    NameDiagnosticsLog, x_switch, top, panel.curve.is_logarithmic, is_small = true,
    said = words(SayDiagnosticsLog),
  ):
    panel.curve.is_logarithmic = not panel.curve.is_logarithmic
  panel.box_log =
    toBox(x_switch, top, Control.SwitchSmall.widthAct(words(NameDiagnosticsLog)), height_switch)
  let top_tail = top + height_switch + 2.0
  Control.LegendFigure.writeAt(flow.x, top_tail, panel.curve.text_tail.textOrAbsent)
  flow.close(top_tail + height_text, 8.0)


proc layoutTimes(curve: var CurveShown, flow: var Flow) =
  ## Lay out plot of last frames, newest at right edge, as page draws its own.
  ##   Line starts at first frame since section opened, and nothing stands before it.
  let
    top = flow.start(0.0)
    box = toBox(flow.x, roundScreen(top), flow.width, HEIGHT_TIMES)
  tip(flow.x, float(box[1]), flow.width, HEIGHT_TIMES, words(TipDiagnosticsFrames))
  Spoken.Image.say(
    flow.x, float(box[1]), flow.width, HEIGHT_TIMES, words(SayDiagnosticsTimes),
    words(TipDiagnosticsFrames),
  )
  flow.close(top + HEIGHT_TIMES, 0.0)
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
  gui.clipBegin(box[0], box[1], box[2], box[3])
  gui.stroke(
    addr points[0], cint(count), false, 1.5, MITER_CANVAS, LUT_RGBA_BY_TONE[Tone.Accent].channels,
    1.0,
  )
  gui.clipEnd()
  curve.count_times = count


proc layoutSwitches(panel: var Panel, flow: var Flow) =
  ## Lay out experiments: each switches one suspect off, so its cost can be read from rows below.
  let
    height = LUT_LOOK_BY_CONTROL[Control.SwitchSmall].heightBox
    top = flow.start
    y_name = top + LUT_LOOK_BY_CONTROL[Control.FigureName].leading
  Control.FigureName.writeAt(flow.x, y_name, words(NameDiagnosticsExperiments))
  let
    width_overlay = Control.SwitchSmall.widthAct(words(NameDiagnosticsOverlay))
    width_vsync = Control.SwitchSmall.widthAct(words(NameDiagnosticsVsync))
    x_overlay = flow.x + flow.width - width_overlay
    x_vsync = x_overlay - GAP_CHIP - width_vsync
  if switch(
    NameDiagnosticsVsync, x_vsync, top, panel.is_vsync_enabled, is_small = true,
    told = words(TipDiagnosticsVsync),
  ):
    panel.is_vsync_enabled = not panel.is_vsync_enabled
  if switch(
    NameDiagnosticsOverlay, x_overlay, top, panel.is_overlay_shown, is_small = true,
    said = words(SayDiagnosticsOverlay),
  ):
    panel.is_overlay_shown = not panel.is_overlay_shown
  Spoken.Group.say(
    x_vsync, top, flow.x + flow.width - x_vsync, height, words(NameDiagnosticsExperiments)
  )
  flow.close(top + height)


proc layoutFrame(panel: var Panel; flow: var Flow; now: float) =
  ## Lay out what whole frame takes: curve of times, their plot, mean, vertices and slowest.
  panel.layoutCurve(flow, now)
  panel.curve.layoutTimes(flow)
  var line: array[WIDTH_FIGURE, char]
  # Take mean that rows below take, so page and window say one number of one frame.
  flow.layoutFigure(
    words(NameDiagnosticsFrame),
    if panel.milliseconds_frame.isNone: words(NameDiagnosticsAbsent)
    else: buildChars(
      line, appendFrame(line, cursor, LANGUAGE_WINDOW, panel.milliseconds_frame.get)
    ),
  )
  block:
    let top = flow.start
    Control.FigureMuted.writeAt(
      flow.x, top + LUT_LOOK_BY_CONTROL[Control.FigureMuted].leading,
      buildChars(line, appendVertices(line, cursor, LANGUAGE_WINDOW, panel.count_vertices)),
    )
    flow.close(top + LUT_LOOK_BY_CONTROL[Control.FigureMuted].heightLine)
  flow.layoutFigure(words(NameDiagnosticsSlowest), panel.curve.text_slowest.textOrAbsent)
  flow.layoutFigure(
    words(NameDiagnosticsSplitWait), panel.curve.text_split.textOrAbsent, INDENT_LINE
  )
  panel.layoutSwitches(flow)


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


func tints(shown: StageShown, milliseconds_frame: Option[float]): tuple[label, value: Rgba] =
  ## Read colours of name and of figures off ramp, by share of frame that row took.
  if shown.milliseconds.isNone: return (LUT_RGBA_BY_TONE[Tone.Muted], LUT_RGBA_BY_TONE[Tone.Muted])
  let share = shown.milliseconds.get / max(milliseconds_frame.get(0.0), 0.001)
  (RAMP_TREE_LABEL.colourAt(share), RAMP_TREE_VALUE.colourAt(share))


proc layoutRamp(panel: var Panel; flow: var Flow) =
  ## Lay out ramp that rows of stages take their colours from, over share of frame.
  ##   Drawn by same reading as rows, so key cannot disagree with them.
  let
    top = flow.layoutLegend(NameDiagnosticsRamp)
    height = LUT_LOOK_BY_CONTROL[Control.Legend].height
    y_figure = top + LUT_LOOK_BY_CONTROL[Control.LegendFigure].insetLine(height)
    y_ramp = top + 0.5 * (height - HEIGHT_RAMP)
    x_end = flow.x + flow.width - Control.LegendFigure.widthLine("1")
    x_ramp = x_end - GAP_CHIP - WIDTH_RAMP
    width_step = WIDTH_RAMP / float(STEPS_LEGEND)
  panel.box_ramp = toBox(flow.x, top, flow.width, height)
  tip(flow.x, top, flow.width, height, words(TipDiagnosticsStages))
  Control.LegendFigure.writeAt(
    x_ramp - GAP_CHIP - Control.LegendFigure.widthLine("0"), y_figure, "0"
  )
  Control.LegendFigure.writeAt(x_end, y_figure, "1")
  gui.lookPause(true)  # Page draws ramp as one gradient, which no log of it holds.
  for step in 0..<STEPS_LEGEND:
    # Round both ends as style sheet does, by drawing first and last step as short pills.
    let
      tint = RAMP_TREE_LABEL.colourAt((float(step) + 0.5) / float(STEPS_LEGEND))
      x = x_ramp + float(step) * width_step
    if step == 0: drawFill(x, y_ramp, HEIGHT_RAMP, HEIGHT_RAMP, tint, 3.0)
    elif step == STEPS_LEGEND - 1:
      drawFill(x_end - GAP_CHIP - HEIGHT_RAMP, y_ramp, HEIGHT_RAMP, HEIGHT_RAMP, tint, 3.0)
    elif x >= x_ramp + 3.0 and x + width_step <= x_ramp + WIDTH_RAMP - 3.0:
      drawFill(x, y_ramp, width_step + 1.0, HEIGHT_RAMP, tint)
  gui.lookPause(false)


func isShown*(panel: Panel, stage: Stage): bool =
  ## Tell whether row of stage stands under no folded one.
  var above = stage.parent
  while above.isSome:
    if not panel.folds[above.get].is_open: return false
    above = above.get.parent
  true


func rowsShown*(panel: Panel): int =
  ## Count rows of stages that stand under no folded one.
  for stage in STAGES_WINDOW:
    if panel.isShown(stage): inc result


proc toFigure(shown: StageShown, line: var array[WIDTH_FIGURE, char]): cstring =
  ## Write mean and median of one row; dash where nobody took them.
  if shown.milliseconds.isNone or shown.milliseconds_median.isNone:
    return words(NameDiagnosticsAbsent)
  buildChars(line):
    appendStageTime(
      line, cursor, LANGUAGE_WINDOW, shown.milliseconds.get, shown.milliseconds_median.get
    )


proc toCopies(shown: StageShown, line: var array[WIDTH_FIGURE, char]): cstring =
  ## Write what stage copied, for reader who rests on its row; nothing where nobody counted.
  if shown.copies.isNone or shown.bytes_copied.isNone: return ""
  buildChars(line):
    appendStageCopies(
      line, cursor, LANGUAGE_WINDOW, shown.copies.get, shown.bytes_copied.get
    )


proc layoutFold(
  flow: Flow; name: Wording; figure: cstring; slide: var Slide; indent, now: float; ink: Rgba
): bool =
  ## Take press of row that folds others, and draw its triangle; report whether it is open.
  ##   `figure` is what row reads, which describes it.
  let
    (look_name, look_mark) =
      (LUT_LOOK_BY_CONTROL[Control.FigureName], LUT_LOOK_BY_CONTROL[Control.FigureMark])
    top = flow.start
    state = press(name.toId, flow.x, top - 3.0, flow.width, heightFigure() + 6.0, 4.0)
    # Triangle stands on baseline of name, in line of its own.
    baseline = top + look_name.leading + look_name.ascent
    top_mark = baseline - look_mark.leading - look_mark.ascent
  Spoken.Button.say(
    flow.x, top - 3.0, flow.width, heightFigure() + 6.0, words(name), figure,
    turned = some((State.Expanded, slide.is_open)),
  )
  if state.is_pressed:
    slide.turn(not slide.is_open, now)
    leavePart(PartTold.Diagnostics)
  Control.FigureMark.drawMark(
    flow.x + indent, baseline, flow.x + indent, top_mark, slide.share(now),
    if state.is_over or state.is_focused: LUT_RGBA_BY_TONE[Tone.Accent] else: ink,
    down = 0.5 * look_mark.heightLine,
  )
  slide.is_open


proc layoutSides(panel: var Panel; flow: var Flow; now: float) =
  ## Lay out second cut of same time: working out where geometry goes, and turning it into vertices.
  ##   Shut at first, since both sides read clock for each object: they are timed only while it
  ##       stands open.
  # Rule and room over words are block's own, and stand clear of room that row before asks for.
  let
    top = flow.start + PAD_SECTION
    look = LUT_LOOK_BY_CONTROL[Control.Cut]
    y_text = top + border() + 6.0
    bottom = y_text + look.height + look.dropCross  # Triangle comes from font face of cross.
    state = press("##sides", flow.x, top, flow.width, bottom - top, 4.0)
    tone = if state.is_over or state.is_focused: Tone.Accent else: Tone.Faint
  Spoken.Button.say(
    flow.x, top, flow.width, bottom - top, words(NameDiagnosticsCut),
    turned = some((State.Expanded, panel.fold_sides.is_open)),
  )
  if state.is_pressed:
    panel.fold_sides.turn(not panel.fold_sides.is_open, now)
    leavePart(PartTold.Diagnostics)
  drawRule(flow.x, top, flow.width)
  Control.FigureMark.drawMark(
    flow.x, y_text + look.ascent, flow.x, y_text, panel.fold_sides.share(now),
    LUT_RGBA_BY_TONE[tone],
  )
  Control.Cut.writeAt(flow.x + WIDTH_MARK, y_text, words(NameDiagnosticsCut))
  panel.box_fold_sides = toBox(
    flow.x, y_text, WIDTH_MARK + Control.Cut.widthLine(words(NameDiagnosticsCut)), look.height
  )
  flow.close(bottom + 2.0)
  panel.is_sides_open = panel.fold_sides.is_open
  if not panel.is_sides_open: return
  for (side, name) in [(Side.Placing, NamePhasePlacing), (Side.Emitting, NamePhaseEmitting)]:
    var line, line_copies: array[WIDTH_FIGURE, char]
    let
      shown = panel.sides[side]
      inks = shown.tints(panel.milliseconds_frame)
    flow.layoutFigure(
      words(name), shown.toFigure(line), INDENT_LINE, side.modules,
      told = shown.toCopies(line_copies), ink_name = inks.label, ink_figure = inks.value,
    )


proc layoutStages(panel: var Panel; flow: var Flow; now: float) =
  ## Lay out time of each stage of one frame, as tree of them.
  ##   Stage that no kept frame ran keeps its row, with dash, so rows do not jump.
  ##   Row takes colour by its share of frame, off ramp that page's rows take theirs from.
  ##     Wait for display takes none: it is rest of frame and no work, so on calm frame it would
  ##         wear hottest colour of all.
  ##   Stage that holds others folds them, shut at first, as page's branches are.
  ##   What stage copied is told where pointer rests on its row: page counts no copies.
  panel.takeStages(now)
  let milliseconds_frame = panel.milliseconds_frame
  panel.layoutRamp(flow)
  proc row(
    flow: var Flow; name: Wording; shown: var StageShown; indent: float; where, tally: cstring
  ) =
    ## Lay out one row in its colours.
    var line, line_copies: array[WIDTH_FIGURE, char]
    let
      is_wait = name == NamePhaseSwap
      inks = shown.tints(milliseconds_frame)
      muted = LUT_RGBA_BY_TONE[Tone.Muted]
    shown.tint = if is_wait: muted else: inks.label
    flow.layoutFigure(
      words(name), shown.toFigure(line), indent, where, tally, shown.toCopies(line_copies),
      ink_name = shown.tint,
      ink_figure =
        if is_wait or shown.milliseconds.isNone: LUT_RGBA_BY_TONE[Tone.Body] else: inks.value,
    )

  for stage in STAGES_WINDOW:
    if stage == Stage.Hover: panel.layoutSides(flow, now)  # Stands after build, as on page.
    if not panel.isShown(stage): continue
    let
      indent = INDENT_LINE * float(stage.depth)
      name = stage.toWording
      indent_name = indent + (if stage.isHolding: WIDTH_MARK else: 0.0)
      tally =
        if stage in STAGES_TALLIED: panel.stages[stage].text_tally.toCstring else: cstring""
    if stage.isHolding:
      let ink = panel.stages[stage].tints(milliseconds_frame).label
      var line: array[WIDTH_FIGURE, char]
      let figure = if isHeard(): panel.stages[stage].toFigure(line) else: ""
      discard flow.layoutFold(name, figure, panel.folds[stage], indent, now, ink)
    panel.boxes_name[stage] = toBox(
      flow.x + indent, flow.start - 2.0,
      indent_name - indent + Control.FigureName.widthLine(words(name)),
      LUT_LOOK_BY_CONTROL[Control.FigureName].height,
    )
    hideTexts(stage.isHolding):
      flow.row(name, panel.stages[stage], indent_name, stage.modules, tally)
    if stage == Stage.Matrix:
      flow.row(NamePhaseUnaccounted, panel.unaccounted, indent, "", "")


proc layoutActs(flow: var Flow) =
  ## Lay out what newest act of each kind took, from its frame to screen.
  let top = flow.layoutLegend(NameDiagnosticsActs)
  tip(
    flow.x, top, flow.width, LUT_LOOK_BY_CONTROL[Control.Legend].height, words(TipDiagnosticsActs)
  )
  for act in Act:
    var line: array[WIDTH_FIGURE, char]
    flow.layoutFigure(
      words(act.toWording),
      if MILLISECONDS_ACT[act].isNone: words(NameDiagnosticsAbsent)
      else: buildChars(
        line, appendDuration(line, cursor, LANGUAGE_WINDOW, MILLISECONDS_ACT[act].get)
      ),
    )


proc layoutShare(panel: Panel, flow: var Flow) =
  ## Lay out share of busy samples in PGA and on each side of boundary.
  ##   Build that cannot sample says why, in place of every share.
  ##   Values crossing boundary each way follow, as mean for each frame over same window.
  var line: array[WIDTH_FIGURE, char]
  discard flow.layoutLegend(NameDiagnosticsShare)
  when not defined(linux): flow.layoutNote(NoteDiagnosticsShareLinux)
  elif not IS_SAMPLER_BUILT: flow.layoutNote(NoteDiagnosticsShareFrames)
  else:
    let rows = [
      (Owner.Pga, NameDiagnosticsPga, TipDiagnosticsPga),
      (Owner.Algebra, NameDiagnosticsAlgebra, TipDiagnosticsAlgebra),
      (Owner.Boundary, NameDiagnosticsBoundary, TipDiagnosticsBoundary),
      (Owner.Euclidean, NameDiagnosticsEuclidean, TipDiagnosticsEuclidean),
    ]
    for (owner, name, told) in rows:
      let figure =
        if panel.counts_share.busy == 0: words(NoteDiagnosticsShareWaiting)
        else:
          buildChars(line):
            let (percent, samples) = (panel.counts_share.percent(owner), panel.counts_share.busy)
            appendShare(line, cursor, LANGUAGE_WINDOW, percent, samples)
      flow.layoutFigure(words(name), figure, told = words(told))
  # Values crossing boundary need no sampler, so they stand on every build.
  let rows_crossing = [
    (Crossing.ToAlgebra, NameDiagnosticsToAlgebra, TipDiagnosticsToAlgebra),
    (Crossing.ToEuclidean, NameDiagnosticsToEuclidean, TipDiagnosticsToEuclidean),
  ]
  for (way, name, told) in rows_crossing:
    let
      frames = panel.counts_crossing[Crossing.Frames]
      figure =
        if frames == 0: words(NoteDiagnosticsCrossingWaiting)
        else:
          buildChars(line):
            let mean = panel.counts_crossing.perFrame(way)
            appendCrossing(line, cursor, LANGUAGE_WINDOW, mean, frames)
    flow.layoutFigure(words(name), figure, told = words(told))


proc layoutMemory(panel: Panel; flow: var Flow) =
  ## Lay out what this binary reserves, where page has what its engine holds.
  const
    bytes_per_handle = sizeof(Scene) div OBJECTS_MAX
    tip_total = totalTip(LANGUAGE_WINDOW, CAPACITY_HISTORY)
      ## Fold to one literal, so tooltip is `cstring` that points at static text.
  var line: array[WIDTH_FIGURE, char]
  flow.layoutFigure(
    words(NameDiagnosticsProgram),
    buildChars(
      line,
      appendMemory(
        line, cursor, LANGUAGE_WINDOW, float(panel.bytes_arena_program_used),
        float(panel.bytes_arena_program_capacity),
      ),
    ),
    told = words(TipDiagnosticsProgram),
  )
  flow.layoutFigure(
    words(NameDiagnosticsFrameArena),
    buildChars(
      line,
      appendMemoryPeak(
        line, cursor, LANGUAGE_WINDOW, float(panel.bytes_arena_frame_peak),
        float(panel.bytes_arena_frame_capacity),
      ),
    ),
    told = words(TipDiagnosticsFrameArena),
  )
  flow.layoutFigure(
    words(NameDiagnosticsHandle),
    buildChars(line, appendHandleMemory(line, cursor, LANGUAGE_WINDOW, bytes_per_handle)),
    told = words(TipDiagnosticsScene),
  )
  flow.layoutFigure(
    words(NameDiagnosticsTotal),
    buildChars(
      line, appendMemoryTotal(line, cursor, LANGUAGE_WINDOW, float(panel.bytes_memory_total))
    ),
    told = cstring(tip_total),
  )


proc layoutPool(flow: var Flow, scene: Scene) =
  ## Lay out object pool: how full it is, and one square for each handle.
  ##   Square takes ink of object that holds it, so picture reads as scene.
  ##   Largest square whose wrapped grid fits is drawn, and smallest where none does.
  let top_rule = flow.start(PAD_SECTION)
  drawRule(flow.x, top_rule, flow.width)
  flow.close(top_rule + border(), PAD_SECTION)
  var line: array[WIDTH_FIGURE, char]
  flow.layoutFigure(
    words(NameDiagnosticsPool),
    buildChars(line, appendPool(line, cursor, LANGUAGE_WINDOW, scene.len, OBJECTS_MAX - scene.len)),
  )
  var
    side, pitch, height = 0.0
    columns = 1
  for (side_try, gap) in CELLS_POOL:
    (side, pitch) = (side_try, side_try + gap)
    columns = max(1, int((flow.width + gap) / pitch))
    height = float((OBJECTS_MAX + columns - 1) div columns) * pitch - gap
    if height <= HEIGHT_POOL_MAX: break
  let top = flow.start
  drawBox(flow.x, top, flow.width, height, 3.0, Tone.SurfaceSolid, Tone.None)
  var cells: array[OBJECTS_MAX*CHANNELS_POOL_CELL, cfloat]
  for handle in 0..<OBJECTS_MAX:
    let colour = if scene.isAlive(handle): scene.inkAt(handle).colour else: INK_POOL_FREE.colour
    cells[handle*CHANNELS_POOL_CELL+0] = cfloat(colour.red)
    cells[handle*CHANNELS_POOL_CELL+1] = cfloat(colour.green)
    cells[handle*CHANNELS_POOL_CELL+2] = cfloat(colour.blue)
  gui.cells(
    cfloat(flow.x), cfloat(top), cfloat(side), cfloat(pitch), cint(columns), addr cells[0],
    cint(OBJECTS_MAX),
  )
  tip(flow.x, top, flow.width, height, words(TipDiagnosticsPool))
  let said = if isHeard(): handlesSaid(LANGUAGE_WINDOW, scene.len, OBJECTS_MAX) else: ""
  Spoken.Image.say(flow.x, top, flow.width, height, cstring(said), words(TipDiagnosticsPool))
  flow.close(top + height)


proc layoutDiagnostics(
  panel: var Panel; scene: Scene; column: Column; top, now: float
): float =
  ## Lay out live performance and memory readouts; report where they end.
  ##   Closed by default, since nothing here is needed to use visualiser.
  ##     Needed only to understand what using it costs.
  var flow = Flow(x: column.x, width: column.width, bottom: top)
  let top_note = flow.start
  flow.layoutNote(NoteDiagnostics)
  tip(flow.x, top_note, flow.width, flow.bottom - top_note, words(NoteDiagnosticsAbout))
  panel.layoutFrame(flow, now)
  panel.layoutStages(flow, now)
  flow.layoutActs()
  panel.layoutShare(flow)
  panel.layoutMemory(flow)
  flow.layoutPool(scene)
  flow.bottom + flow.margin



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


proc placeMenu(
  panel: var Panel; anchor: Option[tuple[x, y: cfloat]]; width, height: float
): tuple[x, y: float] =
  ## Find where menu of picks stands: beside pointer that opened it, or over object it follows.
  ##   Stays where it last was while object is behind camera.
  let (width_view, height_view) = (float(gui.viewportWidth()), float(gui.viewportHeight()))
  if anchor.isSome: panel.anchor_menu_selection = [anchor.get.x, anchor.get.y]
  # Turn pointer's corner into offset from object once both are known.
  #   Menu then follows object at that offset; see `showSelectionMenuAt`.
  var corner = panel.corner_menu_pointer
  if corner.isSome and anchor.isSome:
    panel.offset_menu_selection =
      some([corner.get[0] - anchor.get.x, corner.get[1] - anchor.get.y])
    panel.corner_menu_pointer = none(array[2, cfloat])
  elif anchor.isSome and panel.offset_menu_selection.isSome:
    let offset = panel.offset_menu_selection.get
    corner = some([anchor.get.x + offset[0], anchor.get.y + offset[1]])
  if corner.isSome:
    let beside = pointMenuBeside(
      ScreenPosition(x: corner.get[0], y: corner.get[1]), width_view, height_view
    )
    return (beside.x, beside.y)
  if anchor.isNone: return (float(panel.box_menu_selection[0]), float(panel.box_menu_selection[1]))
  # Hang from point core names, as page hangs it; see `interaction.pointMenuHung`.
  #   In whole pixels, as browser measures its own.
  let
    (across, tall) = (round(width), round(height))
    hung = pointMenuHung(
      ScreenPosition(x: anchor.get.x, y: anchor.get.y), width_view, height_view, across, tall
    )
  (hung.x - 0.5 * across, hung.y - tall)


proc layoutSelectionMenu*(
  panel: var Panel;
  scene: var Scene;
  camera: Camera;
  history: var History;
  anchor: Option[tuple[x, y: cfloat]];
  now: float;
) =
  ## Lay out floating menu over whatever is picked: apply, edit, hide, delete, close.
  ##   Follows most recently picked object rather than middle of them all.
  ##     Middle would jump as membership changes.
  ##   `anchor` is where that object is on screen; none where behind camera, which leaves
  ##   menu where it last was.
  ##   `apply` has both roles: first press opens picker beside it, second commits what it shows.
  ##     It never moves or relabels, so picker reads as opening out of it.
  ##     Three picks or more have no operand pickers here, so menu offers nothing rather than
  ##         guessing.
  ##   Longer than sixty-line default.
  ##     Width has to be known before any of it is placed, and each button says its own.
  panel.is_menu_selection_hovered = false
  if panel.selection.len == 0: panel.hideSelectionMenu()  # However last pick went, menu goes too.
  if not panel.is_menu_selection_shown: return
  panel.reveal_picker.turn(panel.is_menu_selection_picking, now)

  # Measure what stands in menu, from left to right.
  let
    count = panel.selection.len
    is_applying = count <= 2
    is_picking = panel.is_menu_selection_picking
    is_editing = count == 1 and not is_picking
    key_hide = visibilityLabel(not panel.selection.isAllHidden(scene), NamePickHide, NamePickShow)
    (notations, operations, count_offered) = offerOperationsOfArity(panel.selection.impliedArity)
    names_said = operations.namesSaid(count_offered)
  proc widthAct(key: Wording): float = Control.ActPick.widthAct(words(key))
    ## Measure one button.
  var width_picker = 0.0
  for index in 0..<count_offered:
    width_picker = max(width_picker, Control.Field.widthLine(notations[index]))
  # Browser gives list whole pixels for its widest item.
  width_picker = ceilScreen(width_picker) + 2.0 * LUT_LOOK_BY_CONTROL[Control.Field].pad_x +
      2.0 * border()
  let
    share_reveal = panel.reveal_picker.share(now)
    width_reveal = min(
      WIDTH_REVEAL_MOST * share_reveal, width_picker + GAP_PICK + widthAct(NamePickBack)
    )
    look = LUT_LOOK_BY_CONTROL[Control.MenuPick]
    height_act = LUT_LOOK_BY_CONTROL[Control.ActPick].heightBox
    drop_cross = LUT_LOOK_BY_CONTROL[Control.ActPick].dropCross
    height = height_act + drop_cross + 2.0 * look.pad_y + 2.0 * border()
  var width = 2.0 * look.pad_x + 2.0 * border() + width_reveal + widthAct(NamePickClose)
  if is_applying: width += widthAct(NamePickApply) + GAP_PICK
  if is_editing: width += widthAct(NamePickEdit) + GAP_PICK
  if not is_picking: width += widthAct(key_hide) + widthAct(NamePickDelete) + 2.0 * GAP_PICK
  width += GAP_PICK

  let place = panel.placeMenu(anchor, width, height)
  gui.sheetBegin(
    Sheet.MenuSelection, cfloat(place.x), cfloat(place.y), cfloat(width), cfloat(height),
    radius = cfloat(LUT_LOOK_BY_CONTROL[Control.MenuPick].radius),
  )
  defer: gui.sheetEnd()
  panel.is_menu_selection_hovered = gui.isWindowHovered()
  panel.box_menu_selection = toBox(place.x, place.y, width, height)
  Control.MenuPick.drawMenu(place.x, place.y, width, height)
  var x = place.x + border() + look.pad_x
  let
    y_cross = place.y + border() + look.pad_y
    y = y_cross + 0.5 * drop_cross
  proc act(key, told: Wording; drop = 0.0; said = cstring""): bool =
    ## Lay out one button, and move on past it.
    result = Control.ActPick.act(
      key, x, (if drop > 0.0: y_cross else: y), drop = drop, told = words(told), said = said
    )
    x += widthAct(key) + GAP_PICK

  let
    first = panel.selection.at(0)
    second = if count >= 2: panel.selection.at(1) else: first
  if is_applying:
    let
      is_pressed = act(NamePickApply, TipPickApply)
      index = clamp(int(panel.index_operation_menu), 0, count_offered - 1)
    if is_pressed and is_picking:
      applyPickedOperation(panel, scene, camera, history, operations[index], first, second, now)
      return
    if is_pressed:
      panel.openSelectionMenuPicker()
      panel.reveal_picker.turn(is_open = true, now)  # On this frame, as every slide starts.
  if is_editing:
    let box = toBox(x, y, widthAct(NamePickEdit), height_act)
    panel.box_menu_edit = box
    if act(NamePickEdit, TipPickEdit):
      panel.openPanelTo(scene, some(first))
      panel.hideSelectionMenu()  # Panel owns it now; pick itself stays.

  # Reveal picker between, clipped to how far it stands open.
  if width_reveal > 0.0:
    gui.clipBegin(cfloat(x), cfloat(place.y), cfloat(width_reveal), cfloat(height))
    let y_field = place.y + 0.5 * (height - LUT_LOOK_BY_CONTROL[Control.Field].heightBox)
    if is_picking:
      # Preview whatever picker shows, from same two handles and index button commits with.
      #   Only while picker is revealed: previewing behind closed `apply` puts object on
      #   screen nothing names.
      #   Written after `main.offerCameraAim` has run this frame, so camera takes it up
      #   next one; offer is re-made every frame.
      let index = clamp(int(panel.index_operation_menu), 0, count_offered - 1)
      panel.preview = scene.previewApplying(operations[index], first, second)
    Control.Field.choose(
      "##operation_menu", x, y_field, width_picker, panel.index_operation_menu,
      notations.toOpenArray(0, count_offered - 1), words(SayPickOperation),
      told = words(TipPickOperation), names = names_said.toOpenArray(0, count_offered - 1),
    )
    let x_reveal = x
    x += width_picker + GAP_PICK
    if act(NamePickBack, TipPickBack, said = words(SayPickBack)):
      panel.is_menu_selection_picking = false
    x = x_reveal + width_reveal
    gui.clipEnd()
  x += GAP_PICK

  # Stand edit and two bulk actions aside while operation is being picked.
  #   Row then stays one line at any width; closing stays reachable throughout.
  if not is_picking:
    if act(key_hide, TipPickVisible): panel.hideSelected(scene, camera, history, now)
    if act(NamePickDelete, TipPickDelete):
      panel.deleteSelected(scene, camera, history, now)
  if act(NamePickClose, TipPickClose, drop_cross, words(SayPickClose)):
    panel.selection.clear()
    panel.hideSelectionMenu()



#[ Help ]#

const
  LUT_TITLE_BY_PATH = block:
    ## Hold name of each tab, composed once, since open panel reads each one in each frame.
    var lut: array[HelpPath, string]
    for path in HelpPath: lut[path] = title(LANGUAGE_WINDOW, path)
    lut
  LUT_NOTE_BY_PATH = block:
    ## Hold what each tab is about, likewise.
    var lut: array[HelpPath, string]
    for path in HelpPath: lut[path] = description(LANGUAGE_WINDOW, path)
    lut


proc layoutHelpTabs(
  panel: var Panel; x, y, width_strip: float; is_drawn: bool
): float {.discardable.} =
  ## Lay out one tab per path, over as many lines as they take, and take press of one; report
  ##     their height.
  const gap = 4.0
  let height = LUT_LOOK_BY_CONTROL[Control.HelpTab].heightBox
  var (x_tab, y_tab) = (x, y)
  for path in HelpPath:
    let
      name = cstring(LUT_TITLE_BY_PATH[path])
      width = Control.HelpTab.widthAct(name)
    if x_tab > x and x_tab + width > x + width_strip: (x_tab, y_tab) = (x, y_tab + height + gap)
    defer: x_tab += width + gap
    if not is_drawn: continue
    let
      is_open = path == panel.path_help
      kind = if is_open: Control.HelpTabOn else: Control.HelpTab
      look = LUT_LOOK_BY_CONTROL[kind]
      state = press(cstring(LUT_TITLE_BY_PATH[path]), x_tab, y_tab, width, height, look.radius)
      is_lit = (state.is_over or state.is_focused) and not is_open
    Spoken.Tab.say(
      x_tab, y_tab, width, height, name, turned = some((State.Selected, is_open))
    )
    drawBox(
      x_tab, y_tab, width, height, look.radius, Tone.None,
      if is_lit: Tone.Border else: look.border,
    )
    kind.writeAt(
      x_tab + border() + look.pad_x, y_tab + border() + look.pad_y, name,
      LUT_RGBA_BY_TONE[if is_lit: Tone.Body else: look.ink],
    )
    if state.is_pressed:
      panel.path_help = path
      leavePart(PartTold.Help)
  y_tab + height - y


proc widthTouch(): float = Control.HelpTouch.widthAct(words(NameHelpTouch))
  ## Measure pill that marks touch row.


proc layoutHelpRows(
  panel: var Panel; path: HelpPath; x, y, width: float; is_drawn: bool
): float {.discardable.} =
  ## Lay out rows of one tab: what reader does, then what happens; report their height.
  ##   Column of actions is as wide as widest one, so columns read as columns.
  ##     Outcomes keep room of their own, and longer action breaks then.
  let
    look_action = LUT_LOOK_BY_CONTROL[Control.HelpAction]
    look_outcome = LUT_LOOK_BY_CONTROL[Control.HelpOutcome]
  var width_action = WIDTH_ACTION_LEAST
  for entry in LUT_ENTRIES_BY_LANGUAGE[LANGUAGE_WINDOW]:
    if entry.path != path: continue
    let width_touch = if entry.is_touch: GAP_MENU + widthTouch() else: 0.0
    width_action =
      max(width_action, Control.HelpAction.widthLine(cstring(entry.action)) + width_touch)
  width_action = min(width_action, width - PAD_SECTION - WIDTH_ACTION_LEAST)
  let
    x_outcome = x + width_action + PAD_SECTION
    width_outcome = x + width - x_outcome
  var top = y
  if is_drawn: panel.count_help_crossed = 0
  for entry in LUT_ENTRIES_BY_LANGUAGE[LANGUAGE_WINDOW]:
    if entry.path != path: continue
    let
      (action, outcome) = (cstring(entry.action), cstring(entry.outcome))
      width_mark = if entry.is_touch: GAP_MENU + widthTouch() else: 0.0
      lines_action = Control.HelpAction.countLines(action, width_action, width_mark)
      lines_outcome = Control.HelpOutcome.countLines(outcome, width_outcome)
    if is_drawn:
      Control.HelpAction.writeLines(x, top + 2.0, width_action, action, tail = width_mark)
      var end_action = x
      for first, count in Control.HelpAction.lines(action, width_action, width_mark):
        end_action = x + Control.HelpAction.widthLine(cast[cstring](addr action[first]), count)
      if end_action + width_mark > x_outcome: inc panel.count_help_crossed
      # Mark touch rows in word rather than only tint, after last word of action.
      #   Survives reader who cannot tell two greys apart.
      if entry.is_touch:
        let
          look = LUT_LOOK_BY_CONTROL[Control.HelpTouch]
          baseline = top + 2.0 + float(lines_action - 1) * look_action.heightLine +
              look_action.leading + look_action.ascent
          (x_pill, y_pill) = (end_action + GAP_MENU, baseline - look.ascent - border())
        Control.HelpTouch.drawBox(x_pill, y_pill, widthTouch(), look.height + 2.0 * border())
        standLine(
          top + 2.0 + float(lines_action - 1) * look_action.heightLine, look_action.heightLine
        )
        Control.HelpTouch.writeAt(
          x_pill + border() + look.pad_x, y_pill + border(), words(NameHelpTouch)
        )
      Control.HelpOutcome.writeLines(x_outcome, top + 2.0, width_outcome, outcome)
    top += 4.0 + max(
      float(lines_action) * look_action.heightLine, float(lines_outcome) * look_outcome.heightLine
    )
  top - y


proc layoutHelp*(panel: var Panel; now: float; path_forced = none(HelpPath)) =
  ## Lay out help affordance: `?` in bottom-right corner, and panel it opens.
  ##   Reachable when drawer is thing reader does not understand.
  ##   Panel says what tab is about, over rows that assume it, and rows alone scroll where window
  ##       holds no more.
  ##   `path_forced` opens one tab whatever reader last chose.
  ##     Only `--drive-help` passes it.
  let
    (width_view, height_view) = (float(gui.viewportWidth()), float(gui.viewportHeight()))
    (x_open, y_open) = (width_view - MARGIN - SIDE_HELP, height_view - MARGIN - SIDE_HELP)
  gui.sheetBegin(
    Sheet.HelpOpen, cfloat(x_open), cfloat(y_open), SIDE_HELP, SIDE_HELP,
    radius = cfloat(LUT_LOOK_BY_CONTROL[Control.HelpOpen].radius),
  )
  block:
    let
      look = LUT_LOOK_BY_CONTROL[Control.HelpOpen]
      state = press("##help", x_open, y_open, SIDE_HELP, SIDE_HELP, look.radius)
      label = words(NameChipHelp)
    Spoken.Button.say(
      x_open, y_open, SIDE_HELP, SIDE_HELP, words(SayChipHelp),
      turned = some((State.Expanded, panel.help.is_open)),
    )
    panel.light_help.turn(state.is_over or state.is_focused, now)
    let
      share_light = panel.light_help.share(now)
      border = blend(LUT_RGBA_BY_TONE[look.border], LUT_RGBA_BY_TONE[Tone.Accent], share_light)
      ink = blend(LUT_RGBA_BY_TONE[look.ink], LUT_RGBA_BY_TONE[Tone.AccentBody], share_light)
    drawBox(
      x_open, y_open, SIDE_HELP, SIDE_HELP, look.radius, LUT_RGBA_BY_TONE[look.fill], border
    )
    Control.HelpOpen.writeAt(
      x_open + 0.5 * (SIDE_HELP - Control.HelpOpen.widthLine(label)),
      y_open + look.insetLine(SIDE_HELP), label, ink,
    )
    if state.is_pressed: panel.help.turn(not panel.help.is_open, now)
  gui.sheetEnd()

  let share = panel.help.share(now)
  if share <= 0.0: return
  if path_forced.isSome: panel.path_help = path_forced.get

  # Measure panel from what open tab holds, up to share of window.
  let
    look = LUT_LOOK_BY_CONTROL[Control.HelpPanel]
    width = min(WIDTH_HELP, width_view - 2.0 * MARGIN)
    width_inside = width - 2.0 * look.pad_x - 2.0 * border()
    note = cstring(LUT_NOTE_BY_PATH[panel.path_help])
    height_note = LUT_LOOK_BY_CONTROL[Control.HelpNote].heightLine *
        float(Control.HelpNote.countLines(note, width_inside))
    width_tabs = width_inside - ROOM_HELP_CLOSE
    height_tabs = panel.layoutHelpTabs(0.0, 0.0, width_tabs, is_drawn = false) + 8.0 + border()
    height_rows = panel.layoutHelpRows(panel.path_help, 0.0, 0.0, width_inside, is_drawn = false)
    height_head = border() + look.pad_y + height_tabs + PAD_SECTION + height_note + PAD_SECTION
    height_foot = 14.0 + border()
    height = min(
      height_head + height_rows + height_foot,
      min(SHARE_HELP_MOST * height_view, HEIGHT_HELP_MOST),
    )
    x = width_view - MARGIN - width
    y = height_view - MARGIN - GAP_HELP - height + 6.0 * (1.0 - share)
    x_inside = x + border() + look.pad_x
  gui.sheetBegin(
    Sheet.HelpPanel, cfloat(x), cfloat(y), cfloat(width), cfloat(height), cfloat(share),
    is_passing = not panel.help.is_open,
    radius = cfloat(LUT_LOOK_BY_CONTROL[Control.HelpPanel].radius),
  )
  Control.HelpPanel.drawBox(x, y, width, height)
  Spoken.Dialog.say(x, y, width, height, words(SayHelp))
  # Lay close button into corner, before tabs, since Tab reaches it first.
  block:
    let
      look = LUT_LOOK_BY_CONTROL[Control.HelpClose]
      label = words(NameHelpClose)
      width_close = Control.HelpClose.widthLine(label) + 2.0 * look.pad_x
      height_close = look.heightLine + 2.0 * look.pad_y
      (x_close, y_close) = (x + width - border() - 8.0 - width_close, y + border() + 6.0)
      state = press("##help_close", x_close, y_close, width_close, height_close, look.radius)
    Spoken.Button.say(
      x_close, y_close, width_close, height_close, words(SayHelpClose), words(SayHelpClose)
    )
    if state.is_over:
      drawBox(
        x_close, y_close, width_close, height_close, look.radius, Tone.SurfaceRaised, Tone.None
      )
    Control.HelpClose.writeAt(
      x_close + look.pad_x, y_close + look.insetLine(height_close), label,
      LUT_RGBA_BY_TONE[if state.is_over: Tone.Body else: look.ink],
    )
    tip(x_close, y_close, width_close, height_close, words(SayHelpClose), look.radius)
    if state.is_pressed: panel.help.turn(is_open = false, now)

  let y_tabs = y + border() + look.pad_y
  panel.layoutHelpTabs(x_inside, y_tabs, width_tabs, is_drawn = true)
  Spoken.TabList.say(x_inside, y_tabs, width_inside, height_tabs, words(SayHelpTabs))
  drawRule(x_inside, y_tabs + height_tabs - border(), width_inside)
  let y_note = y_tabs + height_tabs + PAD_SECTION
  enterPart(PartTold.Help)
  panel.box_help = toBox(x, y, width, height)
  Control.HelpNote.writeLines(x_inside, y_note, width_inside, note)

  let
    y_rows = y + height_head
    height_shown = height - height_head - height_foot
    scroll = float(gui.scrollBegin(
      cstring(LUT_TITLE_BY_PATH[panel.path_help]), cfloat(x_inside), cfloat(y_rows),
      cfloat(width_inside + look.pad_x), cfloat(height_shown),  # Bar stands in margin of panel.
    ))
  panel.box_rows_help = toBox(x_inside, y_rows, width_inside, height_shown)
  panel.layoutHelpRows(panel.path_help, x_inside, y_rows - scroll, width_inside, is_drawn = true)
  gui.scrollEnd(
    cfloat(height_rows), cfloat(scrollMost(height_rows, height_shown)),
    LUT_RGBA_BY_TONE[Tone.Border].channels, panel.box_bar_help,
  )
  gui.sheetEnd()



#[ Message ]#

func isMessageTurning*(panel: Panel, now: float): bool = panel.toast.isTurning(now)
  ## Report whether notice fades in or out, for scripted run that waits for it.


proc layoutMessage*(panel: var Panel, now: float) =
  ## Float outcome of last action over scene, and take it away again by itself.
  ##   Top centre, clear of drawer, chips and `?`, and it takes no pointer.
  ##   Fades in and out over span of every transition.
  if panel.toast.is_open and now - panel.said_message >= SECONDS_MESSAGE:
    panel.toast.turn(is_open = false, now)
  let share = panel.toast.share(now)
  if share <= 0.0 or panel.message[0] == '\0': return
  let
    look = LUT_LOOK_BY_CONTROL[Control.Message]
    text = panel.message.toCstring
    width_view = float(gui.viewportWidth())
    frame = 2.0 * look.pad_x + 2.0 * border()
    width_most = min(WIDTH_MESSAGE_MOST, width_view - 2.0 * MARGIN) - frame
    width_text = min(width_most, Control.Message.widthLine(text))
    count = Control.Message.countLines(text, width_text)
    width = width_text + frame
    height = float(count) * look.heightLine + 2.0 * look.pad_y + 2.0 * border()
    x = 0.5 * (width_view - width)
  gui.sheetBegin(
    Sheet.Message, cfloat(x), TOP_MENU, cfloat(width), cfloat(height), cfloat(share),
    is_passing = true,
  )

  # Draw box where page puts it: on whole pixels first, then half its width to left.
  let
    middle = 0.5 * width_view
    (left, right) = (roundScreen(middle), roundScreen(middle + width))
  gui.plateFree(
    cfloat(left - 0.5 * width), TOP_MENU, cfloat(right - left), cfloat(height),
    cfloat(look.radius), LUT_RGBA_BY_TONE[look.fill].channels,
    LUT_RGBA_BY_TONE[look.border].channels, 1.0,
  )

  Spoken.Status.say(
    left - 0.5 * width, TOP_MENU, right - left, height, "", value = text
  )

  # Write lines, each centred.
  var y = TOP_MENU + border() + look.pad_y + look.leading
  for first, count_line in Control.Message.lines(text, width_text):
    let line = cast[cstring](addr text[first])
    Control.Message.writeAt(
      x + 0.5 * (width - Control.Message.widthLine(line, count_line)), y, line, count = count_line
    )
    y += look.heightLine
  gui.sheetEnd()



#[ Top Bar ]#

func startAfresh(panel: var Panel, scene: Scene, camera: Camera, history: var History) =
  ## Drop each pick, edit and step of undo, once another scene stands in place of last one.
  ##   Each names object by its handle, and same handle holds another object now.
  ##     So does height of each row, which is read again as reader comes near it.
  ##   Page drops same ones around `nimSceneClear` and `nimLoadDemo`.
  reset(panel.stamps_row)
  panel.selection.clear()
  panel.hideSelectionMenu()
  panel.session = none(EditSession)
  history.initHistory(scene, camera)


proc openScene*(
  panel: var Panel, scene: var Scene, camera: Camera, history: var History, now: float
) =
  ## Load scene file at path that person chose, and start afresh around it.
  ##   File that is refused leaves scene at its revision, so pick, edit and timeline stay too.
  ##   Answer of dialog loads through here, and so does `main.driveLoad`.
  # Pass this frame's clock, so file arrives as replay; see `scene.bornReplaying`.
  beginAct(Act.Load)
  let revision = scene.revision
  panel.say(loadScene(scene, panel.path_scene.toText, LANGUAGE_WINDOW, now), now)
  if scene.revision != revision: panel.startAfresh(scene, camera, history)


proc storeScene*(panel: var Panel, scene: Scene, now: float) =
  ## Write scene to path that person chose, and say what happened.
  ##   Answer of dialog saves through here, and so does `main.driveLoad`.
  beginAct(Act.Save)
  panel.say(saveScene(scene, panel.path_scene.toText, LANGUAGE_WINDOW), now)


proc shareWidths(widths: var openArray[float]; width: float) =
  ## Give each button of one row equal share of its width, or room its words need where that is
  ##     more; rest share what is left, as browsers divide such row.
  var is_held: array[8, bool]
  let count = widths.len
  while true:
    var (left, free) = (width - GAP_MENU * float(count - 1), 0)
    for index, one in widths:
      if is_held[index]: left -= one
      else: inc free
    if free == 0: return
    let share = left / float(free)
    var is_settled = true
    for index, one in widths:
      if is_held[index] or one <= share: continue
      is_held[index] = true
      is_settled = false
    if not is_settled: continue
    for index, one in widths.mpairs:
      if not is_held[index]: one = share
    return


proc widthTrack(): float =
  ## Measure track of both switches, where each is as wide as its word.
  let inset = LUT_LOOK_BY_CONTROL[Control.Track].pad_x + border()
  Control.Switch.widthAct(words(NameChipAxes)) + Control.Switch.widthAct(words(NameChipGrid)) +
      GAP_CHIP + 2.0 * inset


proc hasSwitchesInRow(): bool = float(gui.viewportWidth()) >= WIDTH_VIEW_SWITCHES
  ## Tell whether window is wide enough for switches of axes and grid to stand among chips.


proc heightChips(): float =
  ## Measure row of chips: track of switches is tallest of them, where it stands there.
  if hasSwitchesInRow(): heightTrack() else: LUT_LOOK_BY_CONTROL[Control.Act].heightBox


proc layoutSwitchesFurniture(panel: var Panel; x, y, width: float) =
  ## Lay out switches that show axes and grid, on track of theirs, which they share evenly where
  ##     it is wider than their words.
  let inset = LUT_LOOK_BY_CONTROL[Control.Track].pad_x + border()
  var widths = [
    Control.Switch.widthAct(words(NameChipAxes)), Control.Switch.widthAct(words(NameChipGrid)),
  ]
  if width > widthTrack(): shareWidths(widths, width - 2.0 * inset)
  let x_grid = x + inset + widths[0] + GAP_CHIP
  Control.Track.drawBox(x, y, width, heightTrack())
  if switch(
    NameChipAxes, x + inset, y + inset, panel.is_axes_shown, widths[0], told = words(TipChipAxes)
  ):
    panel.is_axes_shown = not panel.is_axes_shown
  if switch(
    NameChipGrid, x_grid, y + inset, panel.is_grid_shown, widths[1], told = words(TipChipGrid)
  ):
    panel.is_grid_shown = not panel.is_grid_shown


proc layoutMenu(
  panel: var Panel; scene: var Scene; camera: var Camera; history: var History; now: float
) =
  ## Lay out menu holding what is reached for rarely: where scene is written, and preset.
  ##   Demo group is built from `orrery.ScaleOrrery` rather than written out.
  ##     Page's is built from `nimDemoScales` in same way.
  ##   Press outside puts it away, but press of its own chip, which does so itself.
  if not panel.is_menu_top_open: return
  const count_demo = ord(ScaleOrrery.high) - ord(ScaleOrrery.low) + 1
  let
    look = LUT_LOOK_BY_CONTROL[Control.MenuTop]
    height_title = LUT_LOOK_BY_CONTROL[Control.MenuTitle].height
    height_act = LUT_LOOK_BY_CONTROL[Control.Act].heightBox
    height_rule = 2.0 + border() + 8.0  # Rule over title, with room above and under it.
  proc widthAct(key: Wording): float = Control.Act.widthAct(words(key))
    ## Measure one button.

  # Write sizes of demo first, since each stands on its button.
  var
    names_demo: array[count_demo, array[16, char]]
    widths_save = [widthAct(NameMenuSaveScene), widthAct(NameMenuSaveImage)]
    widths_load = [widthAct(NameMenuLoadScene)]
    widths_demo: array[count_demo, float]
  for scale in ScaleOrrery:
    let label = buildChars(names_demo[ord(scale)]):
      appendInt(names_demo[ord(scale)], cursor, countObjects(scale))
    widths_demo[ord(scale)] = Control.Act.widthAct(label)
  func whole(widths: openArray[float]): float = sum(widths) + GAP_MENU * float(widths.len - 1)
    ## Measure row of buttons.
  let
    is_switching = not hasSwitchesInRow()
    width_inside = max([whole(widths_save), whole(widths_load), whole(widths_demo)])
    width = width_inside + 2.0 * look.pad_x + 2.0 * border()
    height_switches =
      if is_switching: GAP_MENU + height_rule + height_title + 2.0 + heightTrack() else: 0.0
    height = 2.0 * look.pad_y + 2.0 * border() + 3.0 * (height_title + GAP_MENU + height_act) +
        2.0 * (GAP_MENU + height_rule) + height_switches
    x = float(gui.viewportWidth()) - MARGIN - width
    x_inside = x + border() + look.pad_x
  shareWidths(widths_save, width_inside)
  shareWidths(widths_load, width_inside)
  shareWidths(widths_demo, width_inside)

  panel.box_menu_top = toBox(x, TOP_MENU, width, height)
  gui.sheetBegin(
    Sheet.MenuTop, cfloat(x), TOP_MENU, cfloat(width), cfloat(height),
    radius = cfloat(LUT_LOOK_BY_CONTROL[Control.MenuTop].radius),
  )
  defer: gui.sheetEnd()
  Control.MenuTop.drawMenu(x, TOP_MENU, width, height)
  var y = TOP_MENU + border() + look.pad_y
  proc title(key: Wording) =
    ## Write name of group, under rule where another one stands over it.
    if y > TOP_MENU + border() + look.pad_y:
      y += GAP_MENU + 2.0
      drawRule(x_inside, y, width_inside)
      y += border() + 8.0
    Control.MenuTitle.writeAt(x_inside + 2.0, y, words(key))
    y += height_title + GAP_MENU
  proc act(id, label, told: cstring; x: var float; width: float; said = cstring""): bool =
    ## Lay out one button, and move on past it.
    result = Control.Act.act(id, x, y, label, width, told = told, said = said)
    x += width + GAP_MENU
  proc act(key, told, said: Wording; x: var float; width: float): bool =
    ## Lay out one button with words of catalogue.
    act(key.toId, words(key), words(told), x, width, words(said))

  title(NameMenuSave)
  block:
    var x = x_inside
    if act(NameMenuSaveScene, TipMenuSaveScene, SayMenuSaveScene, x, widths_save[0]):
      panel.file_asked = some(Asked.SaveScene)
    if act(NameMenuSaveImage, TipMenuSaveImage, SayMenuSaveImage, x, widths_save[1]):
      panel.file_asked = some(Asked.SaveImage)
  y += height_act
  title(NameMenuLoad)
  block:
    var x = x_inside
    if act(NameMenuLoadScene, TipMenuLoadScene, SayMenuLoadScene, x, widths_load[0]):
      panel.file_asked = some(Asked.LoadScene)
  y += height_act
  title(NameMenuDemo)
  Spoken.Group.say(x_inside, y, width_inside, height_act, words(SayMenuDemo))
  panel.count_demo_offered = 0
  var x_demo = x_inside
  for scale in ScaleOrrery:
    # Bound before it is passed, so string outlives call rather than being temporary.
    #   Sentence carries size only this loop knows.
    #     So `wording` composes it from parts it holds rather than storing one row per size.
    let told = demoWording(LANGUAGE_WINDOW, countObjects(scale), scale == SCALE_ORRERY_DEFAULT)
    inc panel.count_demo_offered
    let label = names_demo[ord(scale)].toCstring
    if act(label, label, cstring(told), x_demo, widths_demo[ord(scale)]):
      # Frame for window as it stands, in pixels of screen, as browser passes size of its canvas.
      beginAct(Act.Load)
      let (width_drawn, height_drawn) = (
        int(round(gui.viewportWidth() * scaleScreen())),
        int(round(gui.viewportHeight() * scaleScreen())),
      )
      showOrrery(scene, camera, width_drawn, height_drawn, scale, now)
      panel.startAfresh(scene, camera, history)
      panel.say(orreryMessage(LANGUAGE_WINDOW, scene.len, OBJECTS_MAX), now)

  # Keep switches here where row of chips has no room for them.
  if is_switching:
    y += height_act
    title(NameMenuShow)
    panel.layoutSwitchesFurniture(x_inside, y - GAP_MENU + 2.0, width_inside)

  let is_over_chip = gui.isPressedOutside(
    cfloat(float(gui.viewportWidth()) - MARGIN - SIDE_CHIP_MENU), MARGIN, SIDE_CHIP_MENU,
    SIDE_CHIP_MENU, cfloat(LUT_LOOK_BY_CONTROL[Control.Brand].radius),
  )
  if is_over_chip and gui.isPressedOutside(
    cfloat(x), TOP_MENU, cfloat(width), cfloat(height),
    cfloat(LUT_LOOK_BY_CONTROL[Control.MenuTop].radius),
  ):
    panel.is_menu_top_open = false


proc leaveMenu*(panel: var Panel, place: ScreenPosition) =
  ## Shut that menu where finger lands off it, as page does; its own chip shuts it by tap.
  proc isWithin(box: array[4, cfloat]): bool =
    ## Tell whether finger landed in box.
    let (across, down) = (place.x - float(box[0]), place.y - float(box[1]))
    across >= 0.0 and across < float(box[2]) and down >= 0.0 and down < float(box[3])
  let x_chip = float(gui.viewportWidth()) - MARGIN - SIDE_CHIP_MENU
  if isWithin(panel.box_menu_top): return
  if isWithin(toBox(x_chip, MARGIN, SIDE_CHIP_MENU, SIDE_CHIP_MENU)): return
  panel.is_menu_top_open = false


proc writeMark(key: Wording; x, y: float; is_on: bool) =
  ## Write mark in middle of square chip, lit while what it opens stands open.
  let
    look = LUT_LOOK_BY_CONTROL[Control.HelpClose]
    label = words(key)
  Control.HelpClose.writeAt(
    x + 0.5 * (SIDE_CHIP_MENU - Control.HelpClose.widthLine(label)),
    y + look.insetLine(SIDE_CHIP_MENU), label,
    LUT_RGBA_BY_TONE[if is_on: Tone.AccentBody else: Tone.Body],
  )


const IDS_PATH = block:  ## Name each link of path for Dear ImGui.
  var ids: array[len(PLACES_PATH), string]
  for i, id in ids.mpairs: id = "##path_" & $i
  ids


proc layoutPath(panel: var Panel) =
  ## Lay out path above name of application, whose names open page of repository and of domain.
  ##   It fills margin over row of chips, so no chip moves for it.
  ##   Call it after chip of name, since ring of its links stands over that chip.
  let
    look = LUT_LOOK_BY_CONTROL[Control.Path]
    height = look.heightLine
    y = MARGIN - height
    width_blank = Control.Path.widthLine(" ")
    width_parting = 2.0 * width_blank + Control.Path.widthLine(MARK_PATH)
  var
    boxes: array[len(PLACES_PATH), array[4, cfloat]]
    x = MARGIN
  for i, box in boxes.mpairs:
    if i > 0: x += width_parting
    let width = Control.Path.widthLine(cstring(PLACES_PATH[i].name))
    box = toBox(x, y, width, height)
    x += width
  panel.box_path = boxes[0]
  gui.sheetBegin(Sheet.Path, MARGIN, cfloat(y), cfloat(x - MARGIN), cfloat(height))
  Spoken.Navigation.say(MARGIN, y, x - MARGIN, height, words(SayPath))
  proc write(x: float; text: cstring; tone: Tone) =
    ## Write one part over shadow, since it stands over scene as words of scale bar do.
    Control.Path.writeShadowed(
      x, y + look.leading, text, Ink.Backdrop.colour, LUT_RGBA_BY_TONE[tone]
    )
  for i, box in boxes:
    let
      (x_link, width) = (float(box[0]), float(box[2]))
      name = cstring(PLACES_PATH[i].name)
      state = press(cstring(IDS_PATH[i]), x_link, y, width, height, offset = 0.0)
      is_lit = state.is_over or state.is_focused
    if state.is_pressed and not state.is_spaced: panel.place_asked = some(int(i))
    if i > 0:
      hushLines: write(x_link - width_parting + width_blank, MARK_PATH, look.ink)
    Spoken.Link.say(x_link, y, width, height, name)
    write(x_link, name, if is_lit: Tone.Body else: look.ink)
  gui.sheetEnd()


proc layoutBrand(panel: var Panel, now: float) =
  ## Lay out chip that wears name of application, and opens drawer.
  ##   Narrow window has room for its mark alone, on same square chip as mark of menu.
  let
    look = LUT_LOOK_BY_CONTROL[Control.Brand]
    label = words(NameTitle)
    is_named = float(gui.viewportWidth()) >= WIDTH_VIEW_NAMED
    width = if is_named: Control.Brand.widthAct(label) else: SIDE_CHIP_MENU
    height = if is_named: look.heightBox else: SIDE_CHIP_MENU
  panel.box_brand = toBox(MARGIN, MARGIN, width, height)
  gui.sheetBegin(
    Sheet.Brand, MARGIN, MARGIN, cfloat(width), cfloat(height), radius = cfloat(look.radius)
  )
  if press("##drawer", MARGIN, MARGIN, width, height, look.radius).is_pressed:
    panel.drawer.turn(not panel.drawer.is_open, now)
  Spoken.Button.say(
    MARGIN, MARGIN, width, height, label, turned = some((State.Expanded, panel.drawer.is_open))
  )
  drawBox(
    MARGIN, MARGIN, width, height, look.radius, look.fill,
    if panel.drawer.is_open: Tone.Accent else: look.border,
  )
  if is_named:
    Control.Brand.writeAt(MARGIN + border() + look.pad_x, MARGIN + border() + look.pad_y, label)
  else: writeMark(NameChipDrawer, MARGIN, MARGIN, panel.drawer.is_open)
  gui.sheetEnd()


proc layoutChips*(
  panel: var Panel; scene: var Scene; camera: var Camera; history: var History; now: float
) =
  ## Lay out controls reached for constantly, over scene and over drawer alike.
  ##   `add` has to live outside `objects`, since pressing it opens that section.
  ##   Undo and redo step scene-content edits only; see `history.nim`.
  ##     Each greys out where its side of timeline is empty.
  panel.layoutBrand(now)
  panel.layoutPath()
  let
    x_end = float(gui.viewportWidth()) - MARGIN
    widths_act = [
      Control.Act.widthAct(words(NameChipAdd)), Control.Act.widthAct(words(NameChipUndo)),
      Control.Act.widthAct(words(NameChipRedo)),
    ]
    has_switches = hasSwitchesInRow()
    width_track = widthTrack()
    height = heightChips()
    width = sum(widths_act) + 2.0 * GAP_CHIP + GAP_CHIP_GROUP + SIDE_CHIP_MENU +
        (if has_switches: width_track + GAP_CHIP_GROUP else: 0.0)
    x_start = x_end - width
  gui.sheetBegin(Sheet.Chips, cfloat(x_start), MARGIN, cfloat(width), cfloat(height))

  # Act on scene: add, undo, redo.
  var x = x_start
  proc act(
    key, told: Wording; width: float; is_enabled: bool; said = cstring""
  ): bool =
    ## Lay out one button as tall as track beside it, and move on past it.
    let drop = height - LUT_LOOK_BY_CONTROL[Control.Act].heightBox
    result = Control.Act.act(
      key, x, MARGIN, width, drop, is_enabled, is_centred = true, told = words(told), said = said
    )
    x += width + GAP_CHIP
  panel.box_add = toBox(x, MARGIN, widths_act[0], height)
  if act(
    NameChipAdd, TipChipAdd, widths_act[0], panel.session.isNone and not scene.isFull,
    words(SayChipAdd),
  ):
    panel.openPanelTo(scene, none(int))
  # Ask for step as keys do, so it lands before next frame lays out sections.
  #   Step taken here would leave camera preview of scene before it, and carry view off again.
  if act(NameChipUndo, TipChipUndo, widths_act[1], history.isUndoable):
    panel.is_undo_requested = true
  if act(NameChipRedo, TipChipRedo, widths_act[2], history.isRedoable):
    panel.is_redo_requested = true

  # Flip furniture: axes, grid.
  x += GAP_CHIP_GROUP - GAP_CHIP
  if has_switches:
    panel.layoutSwitchesFurniture(x, MARGIN, width_track)
    x += width_track + GAP_CHIP_GROUP

  # Everything reached for rarely is behind menu.
  let look = LUT_LOOK_BY_CONTROL[Control.Brand]
  if press("##menu", x, MARGIN, SIDE_CHIP_MENU, SIDE_CHIP_MENU, look.radius).is_pressed:
    panel.is_menu_top_open = not panel.is_menu_top_open
  Spoken.Button.say(
    x, MARGIN, SIDE_CHIP_MENU, SIDE_CHIP_MENU, words(SayChipMenu),
    turned = some((State.Expanded, panel.is_menu_top_open)),
  )
  drawBox(
    x, MARGIN, SIDE_CHIP_MENU, SIDE_CHIP_MENU, look.radius, look.fill,
    if panel.is_menu_top_open: Tone.Accent else: look.border,
  )
  writeMark(NameChipMenu, x, MARGIN, panel.is_menu_top_open)
  gui.sheetEnd()
  layoutMenu(panel, scene, camera, history, now)



#[ Whole Drawer ]#

proc layoutHeading(
  panel: var Panel; section: Section; scene: Scene; column: Column; top, now: float
): bool =
  ## Lay out heading of section, and take press that opens or shuts it; report whether it is open.
  ##   Stays at top of drawer while its own section scrolls past, so collapsing long list never
  ##       means scrolling back for control that does it.
  ##   Ground behind pill hides rows that pass under it, and pill is drawn over that ground.
  const lut_name_by_section = [
    Section.Apply: NameHeadApply,
    Section.Diagnostics: NameHeadDiagnostics,
    Section.Objects: NameHeadObjects,
    Section.View: NameHeadView,
  ]
  let
    look = LUT_LOOK_BY_CONTROL[Control.Heading]
    limit = top + panel.heights_section[section] - PAD_SECTION - heightHeading()
    (x, y) = (column.x - PAD_SECTION, max(top, min(column.top, limit)))
    width = column.width + 2.0 * PAD_SECTION
    name = words(lut_name_by_section[section])
    look_mark = LUT_LOOK_BY_CONTROL[Control.HeadingMark]
  panel.boxes_heading[section] = toBox(x, y, width, heightHeading())
  gui.pinBegin()
  drawFill(x, y, width, heightHeading(), GROUND_HEADING)
  Control.Heading.drawBox(x, y, width, heightHeading())
  # Ring covers edge of pill, since page cannot draw outside it over bar that scrolls drawer.
  if press(
    cstring(name), x, y, width, heightHeading(), look.radius, is_cut = false, offset = -2.0
  ).is_pressed:
    panel.sections[section].turn(not panel.sections[section].is_open, now)
  var line: array[32, char]
  let held =
    if section != Section.Objects: cstring""
    else: buildChars(
      line, appendObjectsHeld(line, cursor, LANGUAGE_WINDOW, scene.len, OBJECTS_MAX)
    )
  Spoken.Button.say(
    x, y, width, heightHeading(), name, held,
    turned = some((State.Expanded, panel.sections[section].is_open)),
  )
  # Triangle stands in middle of its column, and hangs over foot of line that its font face sets.
  Control.HeadingMark.drawMark(
    column.x + 0.5 * (WIDTH_MARK - Control.HeadingMark.widthLine("▶")),
    y + look_mark.insetLine(heightHeading()) + look_mark.ascent,
    column.x, y + 0.5 * (heightHeading() - HEIGHT_MARK), panel.sections[section].share(now),
    LUT_RGBA_BY_TONE[Tone.Muted],
  )
  Control.Heading.writeAt(column.x + WIDTH_MARK + GAP_MARK, y + look.pad_y, name)
  if section == Section.Objects:
    Control.HeadingCount.writeEndingAt(
      column.x + column.width,
      y + LUT_LOOK_BY_CONTROL[Control.HeadingCount].insetLine(heightHeading()),
      held,
      LUT_RGBA_BY_TONE[Tone.Faint],
    )
  gui.pinEnd()
  panel.sections[section].is_open


proc place(panel: Panel; width_view, height_view, share: float): DrawerPlace =
  ## Stand drawer beside view, or at foot of narrow window, `share` of its way in.
  if width_view >= WIDTH_VIEW_BESIDE:
    return DrawerPlace(
      x: -WIDTH_DRAWER * (1.0 - share), y: 0.0, width: WIDTH_DRAWER, height: height_view,
      top: TOP_DRAWER, is_footed: false,
    )
  # Take whole pixels, as page does, so rows and marks in it stand sharp.
  let height = roundScreen(min([
    SHARE_SHEET_MOST * height_view, HEIGHT_SHEET_MOST, height_view - heightChips() - GAP_SHEET
  ]))
  DrawerPlace(
    x: 0.0, y: height_view - height * share, width: width_view, height: height,
    top: height_view - height * share + border() + MARGIN, is_footed: true,
  )


func headList(panel: Panel, scene: Scene): Option[Head] =
  ## Name row that list opens with where that names none of its objects.
  if panel.session.isSome and panel.session.get.handle.isNone: some(Head.New)
  elif scene.len == 0: some(Head.Empty)
  elif panel.count_matched == 0: some(Head.Unmatched)
  else: none(Head)


proc openMarks*(panel: Panel, scene: Scene) =
  ## Begin frame of marks outside fields, before any panel writes its texts.
  openTexts(
    panel.handles_shown.toOpenArray(0, panel.count_shown - 1), panel.headList(scene)
  )


proc textMarked*(panel: Panel, scene: Scene): string =
  ## Join what is marked, and with it rows of list that stand out of view now.
  ##   Row that is open for edit, or that heads list, is laid out always, so others are closed.
  let
    ends = endsMarked()
    row_last = panel.count_shown - 1 + ord(panel.headList(scene).isSome)
  var
    texts = textsTold()
    are_told: array[OBJECTS_MAX, bool]
  for text in texts:
    if text.place.handle >= 0: are_told[text.place.handle] = true
  if panel.is_objects_open:
    for position in 0..<panel.count_shown:
      let handle = panel.handles_shown[position]
      # Object that this frame deleted stays in list until next one.
      if are_told[handle] or not scene.isAlive(handle): continue
      var
        line: LineObject
        place = Place(part: ord(PartTold.Objects), handle: handle, row: row_last - position)
        place_past = place
      place_past.index = 2
      if not (ends[0] < place_past and place < ends[1]): continue
      for text in [scene[handle].label.toText, $describe(scene.geometryAt(handle), line)]:
        if text.isBlank: continue
        let (first, last) = ends.within(place, text.len)
        if first < last: texts.add Copied(place: place, text: text)
        inc place.index
  ends.copied(texts)


proc settleMarks*(
  panel: Panel, scene: Scene, now: float
): tuple[copied, chosen: string] =
  ## End it, once each panel wrote its texts; give what clipboard and middle button take.
  ##   See `texts.settleTexts`.
  func toView(box: array[4, cfloat]): View =
    (float(box[0]), float(box[1]), float(box[2]), float(box[3]))
  let (is_copied, is_chosen) = settleTexts(
    panel.box_help.toView, panel.box_rows_help.toView, panel.box_scroller.toView, now
  )
  if is_copied: result.copied = panel.textMarked(scene)
  if is_chosen: result.chosen = panel.textMarked(scene)


proc layoutPanel*(
  panel: var Panel; scene: var Scene; camera: var Camera; history: var History; speed, now: float
) =
  ## Lay out drawer: every section in it, under chips that stand over both.
  ##   `now` is this frame's clock reading, passed to whichever construct control adds
  ##   item, so it animates in.
  ##   `speed` is free flight's own, in units per second, for view's reading of it.
  # Drop last frame's apply preview, so only control on screen this frame can put one back.
  #   Closed section never writes; no flag says whether section is open.
  panel.preview = none(Preview)
  # Say what stands behind every sheet, which page's canvas says of itself.
  gui.drawOn(Layer.Scene)
  Spoken.View.say(
    0.0, 0.0, float(gui.viewportWidth()), float(gui.viewportHeight()), words(SayScene)
  )
  gui.drawOn(Layer.Sheet)

  # `/`, `add` and `edit` open drawer at its list, since each asks for part of it.
  if panel.is_search_focus_wanted or panel.frames_row_wanted > 0: panel.openObjects(now)
  let
    share = panel.drawer.share(now)
    place = panel.place(float(gui.viewportWidth()), float(gui.viewportHeight()), share)
    was_objects_open = panel.is_objects_open
  panel.box_drawer = toBox(place.x, place.y, place.width, place.height)
  panel.is_objects_open = share > 0.0 and panel.sections[Section.Objects].is_open
  panel.is_diagnostics_open = share > 0.0 and panel.sections[Section.Diagnostics].is_open
  if not panel.is_diagnostics_open:
    panel.is_sides_open = false
    panel.forgetStages()
  if share <= 0.0: return
  if panel.is_objects_open and not was_objects_open: beginAct(Act.List)

  gui.sheetBegin(
    Sheet.Drawer, cfloat(place.x), cfloat(place.y), cfloat(place.width), cfloat(place.height)
  )
  let look = LUT_LOOK_BY_CONTROL[Control.Drawer]
  if place.is_footed:
    gui.plateFooted(
      cfloat(place.x), cfloat(place.y), cfloat(place.width), cfloat(place.height), RADIUS_SHEET,
      LUT_RGBA_BY_TONE[look.fill].channels, LUT_RGBA_BY_TONE[look.border].channels, 1.0,
    )
  else: Control.Drawer.drawBox(place.x, place.y, place.width, place.height, {Edge.Right})
  let
    foot = place.y + place.height
    width = place.width - (if place.is_footed: 0.0 else: border())  # Rule beside view takes one.
    scroll = float(gui.scrollBegin(
      "##sections", cfloat(place.x), cfloat(place.top), cfloat(width), cfloat(foot - place.top)
    ))
    # Style sheet states width of sections beside view, so thinner rule there widens none.
    width_column = if place.is_footed: width - 2.0 * MARGIN else: WIDTH_SECTION
    column = Column(
      x: place.x + MARGIN, width: width_column, top: place.top, foot: foot, scroll: scroll
    )
  panel.is_search_held = false
  panel.anchoring.begin(
    scroll, foot - place.top, is_free = panel.frames_row_wanted > 0,
    is_anew = gui.isRefocused(), is_typing = gui.isTypedWithin(),
  )
  const lut_part_by_section = [
    Section.Apply: PartTold.Apply, Section.Diagnostics: PartTold.Diagnostics,
    Section.Objects: PartTold.Objects, Section.View: PartTold.View,
  ]
  var
    top = place.top - scroll
    previewed = none(tuple[scene, picks: int])  # Revisions that preview of `apply` was read from.
  for section in Section:
    let is_open = panel.sections[section].is_open
    top -= panel.hold(column, Piece.Section, ord(section), top)
    if is_open: top -= panel.hold(column, Piece.Body, ord(section), top + heightHeading())
    let shift_section = panel.anchoring.shift
    var bottom = top + heightHeading()
    if panel.layoutHeading(section, scene, column, top, now):
      let top_body = bottom + PAD_SECTION
      enterPart(lut_part_by_section[section])
      gui.pinFoot(panel.boxes_heading[section][1] + panel.boxes_heading[section][3])
      bottom = case section
        of Section.Apply:
          previewed = some((scene.revision, panel.selection.revision))
          layoutApply(panel, scene, camera, history, column, top_body, now)
        of Section.Diagnostics: layoutDiagnostics(panel, scene, column, top_body, now)
        of Section.Objects:
          layoutObjects(panel, scene, camera, history, column, top_body, now)
        of Section.View: layoutView(panel, camera, column, top_body, speed)
      gui.pinFoot(-Inf)
      panel.anchoring.note(
        Piece.Body, ord(section),
        bottom + panel.anchoring.shift - shift_section - top - heightHeading(),
        is_typed = section != Section.Objects and not panel.is_search_held and
          gui.isFieldTyped() and gui.isFocusWithin(cfloat(top_body), cfloat(bottom)),
      )
    elif is_open: panel.anchoring.forget()
    bottom += PAD_SECTION
    panel.heights_section[section] = bottom - top + panel.anchoring.shift - shift_section
    panel.anchoring.note(Piece.Section, ord(section), panel.heights_section[section])
    top = bottom
  if previewed.isSome and previewed.get != (scene.revision, panel.selection.revision):
    panel.previewAnew(scene)
  if panel.frames_row_wanted > 0: dec panel.frames_row_wanted
  panel.box_scroller = toBox(place.x, place.top, width, foot - place.top)
  let height_whole = top + panel.anchoring.shift + scroll - place.top + MARGIN
  panel.anchoring.finish(height_whole)
  if panel.anchoring.shift != 0.0: gui.scrollShift(cfloat(panel.anchoring.shift))
  gui.scrollEnd(
    cfloat(height_whole), cfloat(scrollMost(height_whole, foot - place.top)),
    LUT_RGBA_BY_TONE[Tone.Border].channels, panel.box_bar,
  )
  gui.sheetEnd()
