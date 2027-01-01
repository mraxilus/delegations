## Visualise and manipulate geometric objects of RGA, live, in SDL3 window.
##
## Prototype covers 4D rigid PGA only, i.e. 3D Euclidean space, where grade names object.
##   Grade 1 is point, grade 2 is line, grade 3 is plane.
##   Conformal metric is out of scope until library's round objects settle.
## Everything drawn is asked of library rather than derived beside it:
##
##   |-------------------|----------|------------------------------------------------|
##   | Expression        | Lengyel  | Meaning                                        |
##   |-------------------|----------|------------------------------------------------|
##   | p ∧ q             | join     | Line through two points.                       |
##   | p ∧ q ∧ r         | join     | Plane through three points.                    |
##   | g ∨ h             | meet     | Line where two planes cross.                   |
##   | L ∨ g             | meet     | Point where line pierces plane.                |
##   | ∩m                | sup(m)   | Point of object nearest origin.                |
##   | ⊖m                | att(m)   | Direction of object, standing at horizon.      |
##   | e ∧ t             | join     | Camera's sight axis, and frame from it.        |
##   |-------------------|----------|------------------------------------------------|
##
## Bootstrap order, left to right:
##
##   ```text
##   pga -> objects -> mesh -> scene -> panel ------------> main
##                       |       ^--------^                  ^
##   camera -> picking --+-> interaction ---------------------
##                       +-> outline ---------------------------
##   sdl3 -> gui ----------------------------------------------
##   opengl -> renderer -----------------------------------------
##   scene -> storyboard -------------------------------------------
##   ```
##
##   `objects` reads drawable quantities out of multivectors.
##   `mesh` tessellates those quantities into vertices, into fixed storage.
##   `camera` orbits, and assembles transforms from its RGA-derived frame.
##   `picking` hit-tests scene objects in screen space, against same transforms.
##   `outline` shapes what surrounds picked or hovered object, in same space.
##   `renderer` owns OpenGL names and draws meshes.
##   `scene` holds objects and catalogue of operations that derive new ones.
##   `selection` holds which objects are picked, in order naming operation's operands.
##   `interaction` tracks mouse drag from one object to another, and applies what they make.
##   `panel` lays out widgets user edits scene through.
##   `storyboard` scripts construction, one operation per exported frame.
##   `image` encodes frame readback as PNG.
##
## Render paths: this file is native desktop entry point; `src/browser/bridge.nim` is
## browser's.
##   Desktop is SDL3/OpenGL/Dear ImGui, built by `tools/build.nim`'s `desktop` subcommand.
##     That subcommand is where `cpp` backend Dear ImGui needs is asked for.
##   Project carries no `.nim.cfg` beside any entry point.
##     Build script owns every compiler invocation.
##     So flags are read where builds are run rather than found later beside file.
##   Browser is built by that same build script's `web` subcommand, through JS backend.
##     Presentation is by hand-written TypeScript under `src/browser/`.
##   Neither imports other, and nothing shared imports either front-end's presentation layer.
## Directory module sits in is which front-end may reach it.
##   Boundary is read off layout rather than off table kept in step with it:
##
##   |----------------------|--------------------------------------------------------|
##   | Directory            | Reachable from                                         |
##   |----------------------|--------------------------------------------------------|
##   | `src/pga_visualiser` | Both. Geometry, scene, and everything derived from it. |
##   | `src/desktop`        | This file only. SDL3, OpenGL, Dear ImGui, PNG, GIF.    |
##   | `src/browser`        | `bridge.nim` only. Bridge, markup, glue.               |
##   |----------------------|--------------------------------------------------------|
##
##   `pga` is Atlas dependency of whole project, pinned by `atlas.lock` and shared by both.
##   Shared core imports nothing outside itself, `pga` and `tallier`, which times stages.
##     `desktop` and `browser` each import that core and never each other.
##   Core module needing something only one path has states that as `when not defined(js)`.
##     Suite exercises it on both backends.
## Controls:
##   Drag from one object to another to derive third.
##     What it derives is read off two grades, not off button, and previewed while dragging.
##     Rubber-band is tinted to match, and wears reserved magenta over pair that makes
##     nothing.
##     Left takes that answer; right opens four-way choice menu, as does holding still
##     over target.
##     `more…` hands both operands to apply section, for other twenty-four.
##   Drag from empty space to move camera.
##     Left orbits, right pans, wheel zooms toward whatever pointer is over.
##   Finger does as it does on page: hold selects, tap adds, drag from object builds, drag from
##     empty space turns, and two pinch; see `fingers.nim`.
##     On panel, tap presses and drag scrolls; see `touch.nim`.
##   `ctrl+S` writes current frame to export path.
##   `Escape` sheds one thing for each press, in `interaction.BackOut`'s order.
##     Order is help, top menu, drag, edit, selection menu, selection.
##   `ctrl+Z` and `ctrl+shift+Z` step same timeline panel's undo and redo buttons do.
##   `ctrl+Q` quits; `Escape` does not.
##     Pressing it twice to be sure of cancel would throw away unsaved scene.
##   `?` in bottom-right corner says all of this, from `help.nim`, which browser's help
##   panel reads too.
##   Every panel is collapsing header; `diagnostics` starts closed.
##     It holds live frame time, stages of frame, and memory use of program arena, frame arenas
##         and object pool.
## Command line, for validating build without sitting in front of it:
##   `--screenshot:PATH` writes one PNG, `--frames:N` exits after N frames.
##   `--hidden` never maps window.
##   `--storyboard:DIR` writes one frame per scripted construction step and quits.
##   `--timings` reports frame-time statistics, stages of frame and PGA share over
##       `--frames:N` run.
##     Statistics are mean and percentiles; each stage gives its time and its copies.
##     Copies are counted all along, so each time holds cost of that; `PROVENANCE.md` gives it.
##   `--novsync` disables vsync from startup, `--fill` tops scene up to capacity first.
##   `--drive-drag` scripts construction drag through SDL's event queue.
##     So headless run can be caught mid-gesture with choice menu open.
##   `--drive-keys` scripts run of view keys and reports what camera and focus did.
##   `--drive-undo` builds something, orbits away and undoes it, so where undo leaves view
##   can be looked at.
##   `--drive-edit` opens edit on object far out and saves it unchanged.
##     So what staging keeps of its coefficients can be read.
##   `--drive-escape` stands up everything Escape sheds and presses it until nothing stands.
##   `--drive-chords` holds keys under control and alt, and undoes by key printed.
##   `--drive-list` scrolls objects list by its bar, and compares it with every row laid out.
##   `--drive-load` loads scene file over pick, edit and undo that stand.
##   `--drive-acts` edits, undoes, saves, loads and opens list, reading what each took.
##   `--drive-glide` scrolls drawer by wheel and by key, reading how far it moved in each frame.
##   `--drive-outside` opens drawer and turns wheel over it and over number, by mouse of Windows.
##     Other window holds keyboard as it begins, so first click has to bring this one forward too.
##     It shows its window, since Windows gives mouse to none that is hidden.
##   `--drive-picks` picks by name, saves, opens `apply` and deletes, reading menu of picks.
##   `--drive-reveal` presses menu's `edit` and `add` with panel folded and list shut.
##   `--drive-diagnostics` opens and shuts diagnostics by clicks, and reads their stages.
##   `--drive-turn` turns view once about eye, reading scale of grid in each frame.
##   `--drive-speech` takes place of screen reader: it reads tree of controls, and asks by it.
##   `--drive-touch` posts fingers, one gesture after another, and reads what each left.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[
  algorithm, math, monotimes, options, os, parseopt, sequtils, strformat, strutils, sugar, tables,
  typetraits
]
from std/unicode import runeLen, runeStrAtPos

import pga
import tallier
import ../pga_visualiser/[
  boundary, camera, exceedance, fingers, format, framing, help, history, interaction, look, orrery,
  outline, picking, scene, selection, share, shown, storyboard, tessellate, timings, wording,
]
import ./[
  arena, controls, dialog, extent, gif, glide, gui, image, opengl as gl, panel, renderer, sampler,
  screen, sdl3, speech, texts, touch,
]
when defined(windows): import ./outside



#[ Application Configuration ]#

const  #  Fix window's title and size, font faces and their variables, and export path.
  TITLE* = captionWindow(LANGUAGE_WINDOW)
    ## Name window wears in whatever bar host draws for it.
    ##   Read from `wording.captionWindow` rather than typed again.
    ##     Product naming itself two ways is exactly drift catalogue exists to stop.
    ##     That drift happened: window spelled its own name one way where page spelled it another.
    ##   Composition lives there rather than here so suite can hold it.
    ##     Nothing importing this file links without SDL and GL.
  PIXELS_WIDTH* = 1440
  PIXELS_HEIGHT* = 900
  WIDTH_WINDOW_LEAST = 320
    ## Bound how narrow person may make window: smallest phone that page is walked at.
  HEIGHT_WINDOW_LEAST = 480
  DIRECTORY_FONT_FACES* {.define: "visualiser.directory_font_faces".} = "../build/fonts"
    ## Name directory shipped font faces sit in, relative to binary rather than to any machine.
    ##   `tools/build.nim assets` fetches them there, each pinned by tag and digest.
    ##   `binaries/` sits beside `build/`.
    ##     So binary and font faces move together and neither is found by absolute path.
    ##     See Article X.8 and CONTRIBUTOR.md, "System dependencies".
  FONT_FACE* = "NotoSans-Regular.ttf"
    ## Carry UI's text: Latin, punctuation, subscripts and combining marks.
    ##   `PGA_FONT` names another outright, for reason `fontFaceAt` gives. Three below follow
    ##   same pattern.
  FONT_FACE_MATH* = "NotoSansMath-Regular.ttf"
    ## Carry operators notation is written with, and Lengyel's bold operands.
    ##   Neither is in Noto Sans; merged into same atlas font; see `gui_shim.cpp`.
  FONT_FACE_SYMBOL* = "NotoSansSymbols2-Regular.ttf"
    ## Carry bulk and weight dual stars and abandon button's cross. Merged same way.
  FONT_FACE_STRONG* = "NotoSans-SemiBold.ttf"
    ## Set names of objects and words of buttons, at weight that page sets both at.
  FONT_FACE_TITLE* = "NotoSerif-SemiBold.ttf"
    ## Set every heading, which is title role page's stylesheet names as well.
    ##   Serif against interface's sans.
    ##     So heading is told from row beneath it by shape rather than by weight alone.
    ##   Semibold rather than regular, matching 600 page sets its own titles at.
    ##     Same role is drawn at same weight through both mechanisms.
  FONT_FACE_MONO* = "commit-mono-latin-400-normal.otf"
    ## Set notation, figures and message line: text whose columns carry meaning.
    ##   Page's own file, which `tools/build.nim` unpacks from `woff2`.
    ##     `stb_truetype` reads its CFF outlines, driven rather than assumed.
    ##   Forms that suit neighbours are read by `alternates.nim`, as browsers read them.
  ENV_FONT* = "PGA_FONT"
    ## Name environment variable locating interface font face, where machine keeps its own.
  ENV_FONT_MATH* = "PGA_FONT_MATH"  ## Name environment variable locating operator font face.
  ENV_FONT_SYMBOL* = "PGA_FONT_SYMBOL"  ## Name environment variable locating symbol font face.
  ENV_FONT_STRONG* = "PGA_FONT_STRONG"  ## Name environment variable locating semibold font face.
  ENV_FONT_TITLE* = "PGA_FONT_TITLE"  ## Name environment variable locating title font face.
  ENV_FONT_MONO* = "PGA_FONT_MONO"  ## Name environment variable locating mono font face.
  PATH_EXPORT_DEFAULT* = $words(NameFileImage) & ".png"

const  #  Fix settling, preview ink, GIF timing, export bounds, arena capacities and driven runs.
  FRAMES_SETTLE = 2  ## Draw this many frames before capturing, so widget layout has settled.
  INK_PREVIEW = Ink.Guide
    ## Tint add panel's uncommitted multivector in this palette handle, muted.
    ##   Reuses `Ink.Guide`'s "construction helper" role; mirrors `browser_bridge.INK_PREVIEW`.
  FRAMES_GIF_GROW = 6  ## Set how many sub-frames sweep each storyboard step's appear animation.
  FRAMES_GIF_HOLD = 4  ## Set how many repeated frames hold on step's settled result.
  CENTISECONDS_GIF_DELAY = 8  ## Set hold time per GIF frame, in hundredths of second.
  STRIDE_GIF = 2
    ## Keep every this-many-th pixel in both directions.
    ##   Storyboard's GIF then stays short preview.
  WIDTH_EXPORT_MAX* = 5120
    ## Bound largest window, in pixels of screen, that image is saved of; larger one is refused.
    ##   Window counts by all its pixels, so one of another shape can be wider or taller.
    ##   Covers screen of 5K, or window of 2048 by 1152 at scale 2.5.
    ##   Cost: memory for its pixels, which system hands out only once image that large is saved.
  HEIGHT_EXPORT_MAX* = 2880
  BYTES_EXPORT_MAX = WIDTH_EXPORT_MAX * HEIGHT_EXPORT_MAX * 3  ## Hold red, green and blue of each.
  CAPACITY_SCRATCH_EXPORT* =
      2 * BYTES_EXPORT_MAX + 8 * 1024 * 1024
    ## Set export's scratch, carved once from program arena and overwritten by each export.
    ##   PNG's filtered scanlines and room for them packed, or GIF's indices and LZW output.
  CAPACITY_ARENA_PROGRAM* =
      136 * 1024 * 1024 + BYTES_EXPORT_MAX + CAPACITY_SCRATCH_EXPORT
    ## Set program arena's size, one arena for program's whole life.
    ##   Pixel readback buffer, every storyboard GIF frame and export's scratch live here.
    ##   Sized for `STRIDE_GIF`'s downsample plus `WIDTH_EXPORT_MAX`x`HEIGHT_EXPORT_MAX` readback.
    ##     Size adds headroom, and room for `CAPACITY_SCRATCH_EXPORT`.
    ##   GIF storage scales with `STEPS`.
  CAPACITY_ARENA_FRAME* =
      OBJECTS_MAX * sizeof(Placement) + 256 * 1024
    ## Set each frame arena's size.
    ##   Two of them: last frame's bytes are still there to read; see `arena.ArenasFrame`.
    ##   Frame's placements carve first, one for each handle.
    ##     That is 645,120 bytes at shipped 5040 handles, `sizeof(Placement)` reading 128.
    ##   Draw scratch carves after them, in 256 KiB of its own.
    ##     Largest is lattice's, bounded by `mesh.LINES_GRID_MAX` chords, well under that.
    ##     Figures are in `PROVENANCE.md`.
  FRAMES_DRIVEN* = 480
    ## Draw this many frames for scripted run given no `--frames` of its own.
    ##   Bound for every drive rather than for longest: keys is longest script.
    ##     Each drive returns on step it does not recognise.
    ##     So surplus frames cost nothing but let tween and ease settle before verdict reads camera.
    ##   Measured rather than guessed: every drive `driven` runs reaches its verdict inside this.
  FRAMES_GLIDE_DRIVEN = 30
    ## Watch drawer this many frames after `--drive-glide` asked it, past longest glide.
  PIXELS_TURN_DRIVEN = when defined(windows): 100.0 else: 120.0
    ## Expect one notch of wheel to count so many pixels, as browser of same system gives page.
    ##   Windows scrolls three lines for it where person set no other count, and so does Wine.
  CRUMBS_GLIDE_DRIVEN = 24  ## Send this many small parts of notch, one in each frame.
  TURN_CRUMB_DRIVEN = 0.003
    ## Turn wheel this far for each: less than half pixel, as slow touchpad does.
  SIZE_OUTSIDE_DRIVEN: Extent = (900, 640)
    ## Open its window at this size, which screen of 1024 by 768 pixels holds whole.
  SECONDS_FRAME_DRIVEN* = 1.0 / RATE_FRAME_LEAST
    ## Advance scripted run's clock by this much for each frame drawn, whatever machine takes.
    ##   One frame at `timings.RATE_FRAME_LEAST`, so scripted run shows what reader at that
    ##   floor sees.
    ##   Animations, held keys and camera ease all read that clock.
    ##     So what scripted frame shows is same on every machine, and verdict with it.
    ##     Slow machine takes longer to draw same frames.
    ##   Speed is measured by `--timings`, which keeps real clock.
  FRAMES_TIMING_MAX* = 20_000
    ## Bound how many per-frame timings `--timings` can record.
    ##   Independent of arenas, since benchmark run is not interactive draw loop.
  BYTES_MEMORY_TOTAL* =
      CAPACITY_ARENA_PROGRAM + 2 * CAPACITY_ARENA_FRAME +
      2 * sizeof(Meshes) + sizeof(Scene) + sizeof(History) + sizeof(Panel) +
      FRAMES_TIMING_MAX * sizeof(float32)
    ## Tally every fixed-size reservation this binary makes.
    ##   Program arena and both frame arenas at full capacity, in data segment regardless of use.
    ##   Both mesh sets and object pool.
    ##   Undo timeline, `history.CAPACITY_HISTORY` whole copies of that pool.
    ##   Panel's state and `--timings` buffer.
    ##   Placing side of every handle sits inside frame arenas, so their term counts it.
    ##   Excludes anything Dear ImGui, SDL or driver allocate.
    ##   Timeline is largest term at capacity; figure omitting its biggest entry is worse
    ##   than none.

static:
  doAssert PIXELS_WIDTH >= WIDTH_WINDOW_LEAST and PIXELS_HEIGHT >= HEIGHT_WINDOW_LEAST,
    &"Window must be at least {WIDTH_WINDOW_LEAST}x{HEIGHT_WINDOW_LEAST}; got " &
      &"`{PIXELS_WIDTH}x{PIXELS_HEIGHT}`."
  doAssert PIXELS_WIDTH <= WIDTH_EXPORT_MAX and PIXELS_HEIGHT <= HEIGHT_EXPORT_MAX,
    &"Window must fit within the {WIDTH_EXPORT_MAX}x{HEIGHT_EXPORT_MAX} export bound; " &
    &"raise `WIDTH_EXPORT_MAX` or `HEIGHT_EXPORT_MAX`."
  # Carved memory is uninitialised bytes, and never traced.
  #   Placement holding GC'd field would then hold garbage reference.
  doAssert supportsCopyMem(Placement),
    &"Placements carve from frame arenas, so they must hold plain values; got `{$Placement}`."
  doAssert CAPACITY_ARENA_FRAME >= OBJECTS_MAX * sizeof(Placement) + sizeof(DrawScratch),
    &"Each frame arena must hold placement for each handle and draw scratch; got " &
    &"`{CAPACITY_ARENA_FRAME}` for `CAPACITY_ARENA_FRAME`."

var  #  Hold state at module scope that outlives each frame: meshes, marks, pulse, history.
  MESHES_SCENE: Meshes  ## Hold every scene object, excluding world furniture below.
  MARKS_PICKED: array[OBJECTS_MAX, bool]  ## Mark each picked handle while meshes assemble.
    ##   Set and cleared around loops of `assembleMeshes`; see `selection.markOnto`.
  MESHES_FURNITURE: Meshes  ## Hold lattices and world axes alone, drawn in own pass first.
    ##   Every object's translucent veil then blends over reference marks.
    ##   Thinner width (`mesh.WIDTH_LINE_FURNITURE`) is geometry, not draw setting; this
    ##     ordering needs pass.
  CLOCK_PULSE: PulseClock  ## Track each selected object's orientation-pulse phase, held across
    ##   frames.
    ##   Module scope as `HISTORY_DESKTOP` is: too large for stack, outlives frames.
  HISTORY_DESKTOP: History  ## Undo/redo timeline of scene-content edits.
    ##   Too large for stack (`history.CAPACITY_HISTORY * sizeof(Scene)`).
    ##   Zeroed placeholder until `main` seeds it via `initHistory` once startup scene is built.


#  Reserve one program arena for program's whole life, and two frame arenas turned each frame.
#    What one frame carved is still readable through next; see `arena.ArenasFrame`.
#    Third region, object pool, is `Scene`'s own; see `arena`.
var
  BUFFER_ARENA_PROGRAM: array[CAPACITY_ARENA_PROGRAM, byte]
  ARENA_PROGRAM = initArena(BUFFER_ARENA_PROGRAM)
  BUFFER_ARENA_FRAME_FIRST: array[CAPACITY_ARENA_FRAME, byte]
  BUFFER_ARENA_FRAME_SECOND: array[CAPACITY_ARENA_FRAME, byte]
  ARENAS_FRAME = initArenasFrame(BUFFER_ARENA_FRAME_FIRST, BUFFER_ARENA_FRAME_SECOND)

# Carve pixel readback every export reuses, once, from program arena.
var PIXELS_READBACK = push[uint8](ARENA_PROGRAM, BYTES_EXPORT_MAX)
  ## Hold RGB pixels read back from framebuffer, for each export and each GIF frame.

#  Bound size and count of GIF frames storyboard run collects.
#    Frames stand back to back in `GIF_FRAMES`, before `writeGif` reads them all at end.
const
  WIDTH_GIF_MAX = PIXELS_WIDTH div STRIDE_GIF
  HEIGHT_GIF_MAX = PIXELS_HEIGHT div STRIDE_GIF
  COUNT_GIF_FRAMES_MAX = (len(STEPS) + 1) * (FRAMES_GIF_GROW + FRAMES_GIF_HOLD)
var GIF_FRAMES =
  push[uint8](ARENA_PROGRAM, COUNT_GIF_FRAMES_MAX * WIDTH_GIF_MAX * HEIGHT_GIF_MAX * 3)
  ## Carve every GIF frame storyboard run collects, once, from program arena.

#  Carve export's scratch once from program arena; each export overwrites it from start.
#    At most one export runs in frame, and each finishes inside its own call.
var
  SCRATCH_EXPORT = push[byte](ARENA_PROGRAM, CAPACITY_SCRATCH_EXPORT)
  ARENA_SCRATCH_EXPORT = initArena(SCRATCH_EXPORT.toOpenArray(0, CAPACITY_SCRATCH_EXPORT - 1))
    ## Carve export's buffers from `SCRATCH_EXPORT`, reset as each export begins.

#  Accumulate PGA share, and values crossing boundary, over `share.SECONDS_SHARE` for panel, and
#    over whole `--timings` run.
#    Filled from `sampler` and `boundary` in each frame's snapshot; see `renderFrame`.
var
  RING_SHARE = initRingShare[CountsShare]()
  COUNTS_SHARE_RUN: CountsShare
  RING_CROSSING = initRingShare[CountsCrossing]()
  COUNTS_CROSSING_RUN: CountsCrossing

# Hold timing buffer at module scope as `MESHES_SCENE` is.
#   Too large for stack, touched only by `--timings` run.
var TIMINGS_FRAME_MILLISECONDS: array[FRAMES_TIMING_MAX, float32]  ## Hold each frame's time.

#  Hold placements of this frame and last, with revision and reaches they stand for.
#    Placing side for every live handle, placed by every frame as browser places it.
#      See `framing.placeEvery`.
#      Read by every walk of that frame: reach, local scale, cull, emission, hover pick.
#      Carved first from frame arena at each turn, so frame before stays readable.
#        See `turnFrame`.
#      Frame arenas' capacity counts it.
var
  PLACEMENTS = ARENAS_FRAME.current.push[:PlacementsWhole](1)
    ## Hold this frame's placements, by handle, in frame arena this frame carves.
    ##   One block, whole by its type; read through `placements`.
    ##   Between two frames still last frame's, which is what event handler reads.
    ##   Carved here once before first frame, so handler before it reads zeroed block.
    ##     Block holds kind `Nothing` for every handle.
  PLACEMENTS_PREVIOUS = PLACEMENTS
    ## Hold frame before's placements, by handle, in frame arena that frame carved.
    ##   Readable until next turn reclaims it; read through `placementsPrevious`.
  REVISION_PLACED = 0  ## Mark scene revision `PLACEMENTS` stand for; see `placeEdited`.
  REACH_SCENE = 0.0
    ## Hold scene's reach from origin, measured from frame's placements, so far clip follows.
    ##   Passed to each extent rather than kept in camera: `home` replaces camera value.
  REACH_NEAR = 0.0
    ## Reach to nearest object that view holds; see `camera.scaleLocal`.
    ##   Moves with camera as well as with scene, so it is read once for each frame.


template placements: untyped = PLACEMENTS[0]
  ## Read this frame's placements whole, by handle; between two frames, last frame's.

template placementsPrevious: untyped = PLACEMENTS_PREVIOUS[0]
  ## Read frame before's placements whole, by handle, for what reckons across two frames.
  ##   Handle dead or newly born in that frame holds nothing meaningful there.


proc turnFrame() =
  ## Turn frame arenas over, and carve this frame's placements first from one it reclaims.
  ##   What last frame placed stays readable as `placementsPrevious` until next turn.
  ##   Every path that turns them places straight after, through `renderFrame`.
  ##     Interactive loop and storyboard's capture alike.
  PLACEMENTS_PREVIOUS = PLACEMENTS
  ARENAS_FRAME.swap()
  PLACEMENTS = ARENAS_FRAME.current.push[:PlacementsWhole](1)


proc placeScene(scene: Scene) =
  ## Place every live handle, and measure scene's reach from those places.
  ##   Frame's first step, on every frame; see `framing.placeEvery`.
  placements.placeEvery(scene)
  REACH_SCENE = reachFar(placements, scene)
  REVISION_PLACED = scene.revision


proc placeEdited(scene: Scene) =
  ## Place handles edited since this frame placed scene: menu edit lands mid-frame.
  ##   Hover pick and emission then read scene as it now stands; see `framing.placeStamped`.
  if REVISION_PLACED == scene.revision: return
  placements.placeStamped(scene, REVISION_PLACED)
  REACH_SCENE = reachFar(placements, scene)
  REVISION_PLACED = scene.revision



#[ Command Line ]#

type  #  Define options of command line, and state of each scripted drive.
  Options = object  ## Define what command line asked of this run.
    path_screenshot: string  ## Locate where one-shot export is written; empty for none.
    path_storyboard: string  ## Name directory scripted construction is written to; empty for none.
    path_load_scene: string  ## Name scene file to open instead of built-in demo; empty for none.
    count_frames: int  ## Count frames to draw before quitting; 0 to run until closed.
    is_hidden: bool  ## Tell whether window is left unmapped.
    is_timed: bool  ## Tell whether to record and report per-frame timing statistics.
    is_novsync: bool  ## Tell whether to disable vsync from startup, for uncapped timing runs.
    is_filled: bool  ## Tell whether to top scene up to capacity with synthetic objects.
      ##   For timing heaviest tessellation and draw load.
    scale_demo: Option[ScaleOrrery]  ## Tell which size of orrery preset to open on, if any.
      ##   Instead of storyboard's seeds, through same `orrery.showOrrery` browser's demo buttons
      ##     load.
      ##   `Option`, not `bool` and size: "no demo" and "demo at default size" differ.
      ##     Sentinel size would put absence inside value's range.
    is_drag_driven: bool  ## Tell whether to script construction drag through event queue.
      ##   Headless run then shows drag mid-gesture; see `driveDrag`.
    is_key_driven: bool  ## Tell whether to script run of view keys through event queue.
      ##   Headless run then shows they reach view; see `driveKeys`.
    is_select_driven: bool  ## Tell whether to script clicks picking one, two and three objects.
      ##   Headless run then shows floating selection menu at each; see `driveSelect`.
    is_undo_driven: bool  ## Tell whether to script construction, orbit away and undo.
      ##   Headless run then shows where undo leaves view; see `driveUndo`.
    is_sky_driven: bool  ## Tell whether to script drag and click on bare sky.
      ##   Headless run then shows press on it still reaches camera; see `driveSky`.
    is_search_driven: bool  ## Tell whether to script `/` and typed label.
      ##   Headless run then shows search reaches objects list; see `driveSearch`.
    is_menu_driven: bool  ## Tell whether to open top menu at startup, with no click.
      ##   Headless run has no pointer to press `☰` with, exactly as it has none for help's tabs.
      ##     Verdict then reads what menu laid out.
    is_font_faces_driven: bool  ## Tell whether to ask each role's font face per codepoint shown.
      ##   Headless run then shows no text drawn falls to `.notdef`; see `shown`.
    is_edit_driven: bool  ## Tell whether to open edit on object far out and save it unchanged.
      ##   Headless run then shows what staging keeps of it; see `driveEdit`.
    is_wheel_driven: bool  ## Tell whether to pick object, then turn wheel over menu pick opens.
      ##   Headless run then shows where that wheel goes; see `driveWheel`.
    is_escape_driven: bool  ## Tell whether to stand up all Escape sheds, then press it repeatedly.
      ##   Headless run then shows what each press shed; see `driveEscape`.
    is_chords_driven: bool  ## Tell whether to hold keys under modifiers, and undo by key printed.
      ##   Headless run then shows what control, alt and layout do; see `driveChords`.
    is_bulk_driven: bool  ## Tell whether to hide two objects from menu, undo, delete them, undo.
      ##   Headless run then shows each act takes one step of undo; see `driveBulk`.
    is_fields_driven: bool  ## Tell whether to hand view section's two fields values past bounds.
      ##   Headless run then shows where each lands; see `driveFields`.
    is_list_driven: bool  ## Tell whether to scroll objects list by its bar.
    is_load_driven: bool  ## Tell whether to load file over pick, edit and undo that stand.
    is_picks_driven: bool  ## Tell whether to pick, save, apply and remove, reading menu of picks.
    is_acts_driven: bool  ## Tell whether to undo, save, load and open list under open diagnostics.
    is_glide_driven: bool  ## Tell whether to scroll drawer by wheel and by key.
    is_outside_driven: bool  ## Tell whether to open and scroll drawer by mouse of system.
    is_reveal_driven: bool  ## Tell whether to ask for row with panel folded and list shut.
    is_reveal_under: bool  ## Tell whether to open diagnostics above list first.
    is_diagnostics_driven: bool  ## Tell whether to open and shut diagnostics by clicks.
    is_touch_driven: bool  ## Tell whether to post fingers, one gesture after another.
    is_hover_driven: bool  ## Tell whether to pick under still pointer, then hold arrow key.
      ##   Headless run then shows when hover stands; see `driveHover`.
    is_turn_driven: bool  ## Tell whether to turn view once about eye, reading scale of grid.
    is_speech_driven: bool  ## Tell whether to read tree of controls, and to ask by it.
    directory_alike: string  ## Name directory that holds script of states, and takes log of each.
      ##   Empty for none. Page walks same script; see `driveAlike`.
    path_help_driven: Option[HelpPath]  ## Tell which help tab to open at startup, if any.
      ##   Headless run cannot click tab strip, so `--drive-help:<tab>` names one.

  KeyStep = object  ## Define one frame of scripted keyboard run; see `KEYS_DRIVEN`.
    ##   Frame carrying no key is point of `Option`.
    ##     Held key moves camera on frames between press and release.
    ##     Script sending event every frame could never leave it held.
    pressed: Option[tuple[scancode: Scancode, keycode: uint32]]
    is_down: bool  ## Tell whether this step presses key or lets go of it.

  EscapeDrive = object  ## Define what `--drive-escape` carries between frames, for its verdict.
    seen: seq[string]
      ## Record what stood before first press, then after each, as `LETTERS_STANDING` spells it.
    standing_list: array[2, string]
      ## Record what stood with edit's colour list open, before Escape and after it.
    is_list_open: array[2, bool]  ## Record whether any popup stood open, before and after.

  ChordDrive = object  ## Define what `--drive-chords` carries between frames, for its verdict.
    eye_rest, eye_raised, eye_lowered, eye_alted: Position
      ## Record eye before space, after it, after control, and after W held under alt.
    count_added, count_undone, count_redone: int
      ## Count objects once one is added, then after undo and redo by key printed.
    is_control_read: bool  ## Tell whether Dear ImGui read control while view held it.
    is_image_written, is_image_again: bool
      ## Tell whether control with key printed S wrote image, and whether it did as key was held.

  MoreSeen = object  ## Define what `--drive-drag` found frame after letting go on `more…`.
    is_picking: bool  ## Tell whether selection menu stood with its operation picker open.
    corner: array[2, cfloat]  ## Locate where that menu sat, by corner pointer placed it from.
    cursor: ScreenPosition  ## Locate where pointer let go.

  BulkDrive = object  ## Define what `--drive-bulk` reads between frames, for its verdict.
    picked: Option[array[2, int]]  ## Name two objects it hides, then deletes.
    shown_hidden, shown_undone: array[2, bool]
      ## Tell whether each was shown after hide, and after one undo of it.
    alive_deleted, alive_undone: array[2, bool]
      ## Tell whether each stood after delete, and after one undo of it.

  FieldsDrive = object  ## Define what `--drive-fields` reads, for its verdict.
    is_run: bool  ## Tell whether it handed fields their values.
    degrees_wide, degrees_narrow: float  ## Measure field of view after 200, and after 1.
    distance_zero, distance_below, distance_past: float
      ## Measure distance after 0, after -5, and after one past far limit.
    radii: array[3, float]  ## Measure staged size after each of `RADII_FIELDS_DRIVEN`.
    radius_saved: Option[float]  ## Measure size that save left on object, after 0 was typed.
    count_motor_held: int  ## Count huge numbers in motor's grid that left camera standing.
    count_object_held: int
      ## Count huge numbers in object's grid that save held: in range, or marked as no number.

  HoverDrive = object  ## Define what `--drive-hover` reads between frames, for its verdict.
    is_eased: bool  ## Tell whether pick's ease was seen under way.
    picked: Option[int]  ## Name object keyboard picked, once its ease arrived.
    hovered_eased: Option[int]  ## Hover then, under pointer that never moved.
    outlines_eased: int  ## Count outlines that hover and focus wore then, over picked object.
    frame_held: Option[int]  ## Mark frame arrow key went down.
    frames_lit: int  ## Count frames hover stood while arrow was held.
    hovered_after: Option[int]  ## Hover once move ended.
    hovered_menu, hovered_back, hovered_outside: Option[int]
      ## Hover with menu over pointer, once menu shut, and with pointer outside window.

  TouchStage {.pure.} = enum  ## Define gestures `--drive-touch` makes, in order.
    Hold, Tap, Drop, Build, Pause, Beside, Turn, Pinch, Mouse, Brand, Scroll, Click, Path, Done

  TouchDrive = object  ## Define what `--drive-touch` reads between frames, for its verdict.
    stage: TouchStage
    frame: int  ## Mark frame that stage began.
    is_over: bool  ## Tell whether stage has read all it reads, and waits for camera alone.
    camera_before: Camera
    count_before: int  ## Count objects as stage began.
    source, target, bare, held: ScreenPosition
      ## Place objects pressed, place over nothing, and heading dragged, as stage began.
    progress_half, swell_held: float
    count_half, count_held, count_lifted, count_tapped, count_dropped: int
      ## Count selected objects after each of those acts.
    is_menu_held, is_hold_left, is_menu_dropped: bool
    is_dragging, has_turned, is_wheel_open, is_drag_left: bool
    count_built, count_cancelled, count_beside: int  ## Count objects that each drag added.
    has_aimed, is_gripped, is_grip_left: bool
    travel_aimed, travel_pinched: float  ## Measure how far eye went under one finger, and two.
    is_drawer_shut_before, is_drawer_open, is_section_open: bool
    top_before, top_dragged, top_run, top_rested: cfloat  ## Read top of thumb of drawer.
    is_hover_left: bool
    mouse: ScreenPosition  ## Place object that mouse rests on, while fingers do else.
    hovered_mouse, hovered_tapped: Option[int]
      ## Hover under that mouse, and once finger has tapped sheet beside it.
    count_clicked_sheet, count_clicked_view: int
      ## Count selected objects after click of that mouse, which moved nothing since finger.
    is_asked_tapped, is_asked_spaced, is_asked_entered: bool
      ## Tell whether tap, Space and Enter on path asked for page of repository.

  TurnDrive = object  ## Define what `--drive-turn` reads in each frame, for its verdict.
    frames: int  ## Count frames read.
    radians: float  ## Measure how far view has turned.
    azimuth, scale: float  ## Remember both as frame before left them.
    ratio_most: float  ## Measure most that one frame moved scale, either way.
    bars_lost: int  ## Count frames that drew no scale bar.

  NodeRead = tuple[id: uint64; role, name, value, told, rest: string]
    ## Define one node of tree that screen reader is told, as library writes it.

  SpeechDrive = object  ## Define what `--drive-speech` reads, for its verdict.
    count_nodes: int  ## Count nodes of tree, once drawer stands open.
    apart: seq[string]  ## Name each control that log and tree say otherwise.
    strays: seq[uint64]  ## Name nodes that not exactly one other node holds, or that tree lacks.
    trees_still: int  ## Count trees told while nothing changed.
    are_axes_shown, are_axes_said: array[2, bool]
      ## Tell whether axes are drawn, and said to be, before reader presses their switch and after.
    is_focus_said: bool  ## Tell whether search was said to hold keyboard, once reader asked so.
    counts_shown: array[2, int]  ## Count rows before reader writes in search, and after.
    text_said: string  ## Keep what search said after that, where person had typed there before.
    values: array[4, string]
      ## Keep what field of number said at first, once reader raised it, and after each text that is
      ##     no number of size.
    are_lists_open: array[2, bool]  ## Tell whether list stood open after each of two presses.
    names_tabbed: array[2, string]
      ## Name control that Tab reached, at once and after click on what is no control.
    counts_huge: array[2, int]
      ## Count fields of number that took one past what scene holds, and those left with camera that
      ##     stands somewhere.

  ActList = enum  ## Define acts that `--drive-list` takes, one for each step of its script.
    DragBar,  ## Drag bar of list to share of its height.
    EditRow,  ## Give row in middle of list geometry that wraps to more lines.
    OpenRow,  ## Open row for edit that stands near head of list.
    CompareWhole,  ## Read list, then read it again with every row laid out.
    TurnWheel,  ## Scroll list by wheel, away from row that holds keyboard.
    ClickFoot,  ## Click heading under list, which Tab then sets out from.
    ClickRow,  ## Click name of third row while list stands at its top.
    PressKey,  ## Press key and let it go.

  StepList = object  ## Define one step of `--drive-list`: act, and what that act reads.
    act: ActList
    share: float  ## Place bar here, of height of list; read by `DragBar`.
    notches: float  ## Turn wheel so far, away from reader; read by `TurnWheel`.
    scancode: Scancode
    keycode: uint32
    modifiers: uint16

  ReadingList = object  ## Define what one `CompareWhole` reads: list as shown, and with every row.
    rows_laid, rows_whole: int
    pixels_apart: int  ## Count bytes of region that differ between both.
    top, top_whole: float  ## Measure how far list was scrolled.
    bottom_whole, bottom_after: float
      ## Measure where rows end with every row laid out, and frame after, with those in view alone.
    is_open: bool  ## Tell whether row stood open for edit.
    drop_heading: float  ## Measure how far heading of list stood under top of what scrolls.
    is_foot_shown: bool  ## Tell whether heading of section after list stood in view.

  ListDrive = object  ## Define what `--drive-list` reads, for its verdict.
    readings: seq[ReadingList]
    top_wheeled: float  ## Remember how far list was scrolled as wheel found it.
    count_wheels_still: int  ## Count turns of wheel that moved nothing, which test nothing.
    handles_focused: array[bool, seq[Option[int]]]
      ## Name row that held keyboard after each key, by whether every row was laid out.
    tops_keyed: array[bool, seq[float]]  ## Measure how far list was scrolled then, likewise.

  LoadDrive = object  ## Define what `--drive-load` reads, for its verdict.
    is_kept: bool  ## Tell whether refused file left pick, edit and undo standing.
    is_afresh: bool  ## Tell whether loaded one left none of them.
    message_refused: string  ## Keep what refused file was told.
    message_loaded: string  ## Keep what loaded one was told.
    messages_unwritten: array[2, string]
      ## Keep what scene, then image, was told at path that takes no file.
    are_told: array[2, bool]  ## Tell whether each of those says that nothing was saved.

  PicksDrive = object  ## Define what `--drive-picks` reads, for its verdict.
    picks_named: array[2, int]  ## Count picks after one click on name in list, and after two.
    are_menus_named: array[2, bool]  ## Tell whether menu of picks stood after each.
    are_menus_added: array[2, bool]  ## Tell whether it stood before save of new object, and after.
    is_added_picked: bool  ## Tell whether that object was then picked alone.
    operations: array[3, Option[Operation]]
      ## Name what `apply` offers for one pick, for two picks, and for one again.
    are_menus_removed: array[bool, bool]
      ## Tell whether menu stood once row of another object was removed, by whether it stood before.
    are_pickers_removed: array[2, bool]
      ## Tell whether picker of menu stood before its operand was removed, and after.
    is_word_marked: bool  ## Tell whether two slow clicks on figure of row marked word of it.

  ActsDrive = object  ## Define what `--drive-acts` reads, for its verdict.
    is_list_shut: bool  ## Tell whether list stood shut before click that opened it.
    milliseconds: array[Act, Option[float]]  ## Keep what row of each act read, once each had run.
    milliseconds_shut: array[Act, Option[float]]  ## Keep what each read once section was shut.

  AskGlide {.pure.} = enum  ## Define what `--drive-glide` does to drawer, in order.
    Notch, Part, Crumbs, Tab, Arrow,  # Ways that it moves.
    Foot, Lens, Up, Back, Again, Rest, Rested, Tremble,  # Field that comes under pointer.

  GlideDrive = object  ## Define what `--drive-glide` reads, for its verdict.
    top: float  ## Hold where heading of drawer stood before drawer moved.
    moves: array[AskGlide, array[FRAMES_GLIDE_DRIVEN, float]]
      ## Measure how far drawer has moved, by frames drawn since it was asked.
    box_lens: array[4, cfloat]  ## Hold where field of lens stood as click opened it.
    is_lens_back: bool  ## Tell whether it stood there again, under pointer.
    degrees: array[4, float]
      ## Read lens as field opened, after wheel ran on over it, after it had rested, and at last.

  AskOutside {.pure.} = enum  ## Define what `--drive-outside` does by mouse of system, in order.
    Brand, View,  # Clicks that open drawer, and section that makes it longer than window.
    Notch, Foot,  # Turns of wheel over drawer, by one notch and down to its foot.
    Lens, Step,  # Click into number there, and turn over it.

  ReadOutside = object  ## Define what each of them changes.
    boxes: array[2, array[4, cfloat]]  ## Hold where heading of diagnostics and field of lens stand.
      ##   First moves with drawer, and second stands once `view` is open.
    degrees: float  ## Hold number that field of lens shows.
    is_typing: bool  ## Tell whether field takes keys.

  OutsideDrive = object  ## Define what `--drive-outside` reads, for its verdict.
    count_begun: int  ## Count asks begun so far.
    frames: int  ## Count frames since last of them.
    reads: array[AskOutside, array[bool, ReadOutside]]  ## Keep what stood before ask, and after it.
    frames_changed: array[AskOutside, array[bool, int]]
      ## Count frames from ask to first change and to last one; 0 where nothing changed.
    is_over: bool  ## Tell whether last ask came to rest, or one changed nothing in time.
    is_behind: bool  ## Tell whether other window held keyboard as first click came.

  RevealDrive = object  ## Define what `--drive-reveal` reads, for its verdict.
    is_hidden: array[bool, bool]  ## Tell whether panel was folded, or list shut, before press.
      ##   Indexed by whether press was `add`'s, as rest here is.
    is_shown: array[bool, bool]  ## Tell whether both stood open after it.
    tops_row: array[bool, array[2, float]]  ## Measure top and bottom of row after it.
    tops_view: array[bool, array[2, float]]  ## Measure top and bottom of view of list after it.
    is_answered: array[bool, bool]  ## Tell whether list was laid out since, inside panel.
    message_full: string  ## Keep what saving composed object into full scene was told.
    is_composing_kept: bool  ## Tell whether that object still stood open for edit.

  DiagnosticsDrive = object  ## Define what `--drive-diagnostics` reads, for its verdict.
    is_measuring_shut: bool  ## Tell whether tally ran before section opened.
    is_measuring_open: bool  ## Tell whether it ran while section stood open.
    is_measuring_after: bool  ## Tell whether it ran once section was shut again.
    calls: array[Stage, int]  ## Count calls of each stage in one frame.
    rows_drawn: int  ## Count stages whose row was drawn with its name and time.
    copies_ui: Option[float]  ## Count copies of stage that writes text of panels.
    share_unnamed: float  ## Measure part of frame that no stage holds.
    is_open_again: bool  ## Tell whether section opened second time.
    rows_stale: int  ## Count rows that showed figure as it opened second time.
    is_measuring_sides_shut: bool  ## Tell whether both sides were timed before their rows showed.
    is_measuring_sides_open: bool  ## Tell whether they were while their rows stood open.
    rows_cut: int  ## Count rows of second cut, and of what no stage names, drawn with their time.
    rows_folded: int  ## Count rows on show before any was opened.
    rows_open: int  ## Count rows on show once each was.
    tint_plain: Rgba  ## Keep colour of row before any figure stood in it.
    curve: CurveShown  ## Keep curve and slowest frame as they were last drawn.
    is_logarithmic: bool  ## Tell whether click on switch turned curve to log scale.
    text_axis_logarithmic: string  ## Keep what axis said on that scale.
    stages: array[Stage, StageShown]  ## Keep each row as it was last drawn.
    tallies: array[Stage, string]  ## Keep count that row of each stage wrote beside its name.
    is_kept_shut: bool  ## Tell whether curve or row kept figure once section was shut.
    count_unawaited: int  ## Count frames drawn that window did not wait for before next one.
    modules_told: string  ## Keep modules that row of `STAGE_TOLD_DIAGNOSTICS` names.
    told_ramp: string  ## Keep tooltip over ramp of rows.
    is_shut_first: bool  ## Tell whether drawer stood shut before anybody opened it.
    is_open_clicked: bool  ## Tell whether click on name of application slid it in.
    shown_idle: StageShown  ## Keep row of stage that ran in earlier frames alone.
    is_measuring_unfolded: bool  ## Tell whether both tallies ran just before drawer was shut.
    is_folded: bool  ## Tell whether drawer then stood shut.
    is_measuring_folded: bool  ## Tell whether either tally ran while it stood so.
    is_kept_folded: bool  ## Tell whether curve or row kept figure while it stood so.

  ActAlike {.pure.} = enum  ## Define acts of script that window and page both walk.
    Click = "click"  ## Click text that stands on screen, `index` naming which of several.
    Clicks = "clicks"  ## Press button and let it go so many times at once, where pointer is.
    Copy = "copy"  ## Put text on clipboard, as another program does; `\n` in it ends line.
    Key = "key"  ## Press key and let it go.
    Lift = "lift"  ## Let go of button, by its name.
    Move = "move"  ## Move pointer to place in window, as `x y`.
    Over = "over"  ## Hold pointer over text, as `Click` finds it, until next act.
    Pace = "pace"  ## Give each act after this so many frames, so state can show slide under way.
    Press = "press"  ## Hold button down where pointer is, by its name; `shift` after it holds that.
    Raise = "raise"  ## Lift every finger that `Touch` put down.
    Rest = "rest"  ## Let so many frames pass.
    Shut = "shut"  ## Shut list of choices where one stands open, by Escape.
    Size = "size"  ## Make window this wide and this tall, as `width height`.
    Slide = "slide"  ## Move those fingers, each to place in window, as `x y`, then next one's.
    State = "state"  ## Write log of each text and box that this frame draws, under this name.
    Tap = "tap"  ## Touch text that stands on screen with finger, as `Click` finds it.
    Tick = "tick"  ## Click ticked box, `index` naming which from top.
    Touch = "touch"  ## Put one finger down, or two, at places written as `Slide` has them.
    Travel = "travel"  ## Press Tab so many times, and log ring each leaves; back where negative.
    Type = "type"  ## Write text into field that holds keyboard.
    Wheel = "wheel"  ## Turn wheel by so many notches, away from person where above zero.

  StepAlike = object  ## Define one step of that script.
    act: ActAlike
    text: string
    index: int

  AlikeDrive = object  ## Define what `--drive-alike` carries between frames, for its verdict.
    steps: seq[StepAlike]
    index: int  ## Name step under way.
    frame: int  ## Mark frame that step began.
    frames_act: int  ## Count frames that each act is given, as `Pace` last set them.
    is_met: bool  ## Tell whether step found what it names.
    is_kept: bool  ## Tell whether its key is kept from view.
    box_aimed: array[4, cfloat]  ## Keep where that stood as pointer was moved over it.
    button: MouseButton  ## Hold which button is held.
    missed: seq[string]  ## Name each step that found nothing on screen to act on.
    is_chance: bool  ## Tell whether chance wrote script, so such step is no fault, and is logged.
    apart: seq[string]  ## Name what screen reader is told otherwise than log, by state.
    stops: seq[string]  ## Keep line for each place that `Travel` brought keyboard to.
    fingers: seq[ScreenPosition]  ## Keep places of fingers that are down.
    letter: string  ## Keep letter that `Type` writes, until its event is read.

  WheelDrive = object  ## Define what `--drive-wheel` carries between frames, for its verdict.
    handle: Option[int]  ## Name object it picks; none until found by label.
    is_eased: bool  ## Tell whether pick's ease was seen under way.
    frame_menu: Option[int]  ## Mark frame pointer moved onto menu, once that ease arrived.
    camera_before: Camera  ## Remember camera as wheel found it.
    is_over_menu: bool  ## Tell whether Dear ImGui read pointer over menu as wheel turned.


func toScaleOrrery(value: string): Option[ScaleOrrery] =
  ## Resolve `--demo:<objects>` size by its object count, or none where no size matches.
  ##   Counts come from `countObjects`, so size added in `orrery` is accepted here untouched.
  for scale in ScaleOrrery:
    if $countObjects(scale) == value: return some(scale)


proc applyOption(options: var Options; key, value: string) =
  ## Apply one named command-line option, rejecting anything unrecognised.
  case key
  of "screenshot": options.path_screenshot = value
  of "storyboard": options.path_storyboard = value
  of "load-scene": options.path_load_scene = value
  of "frames": options.count_frames = parseInt(value)
  of "hidden": options.is_hidden = true
  of "timings": options.is_timed = true
  of "novsync": options.is_novsync = true
  of "fill": options.is_filled = true
  of "demo":
    options.scale_demo =
      if len(value) == 0: some(SCALE_ORRERY_DEFAULT) else: value.toScaleOrrery
    var counts: seq[string]
    for scale in ScaleOrrery: counts.add($countObjects(scale))
    doAssert options.scale_demo.isSome,
      "Demo size must be one of " & counts.join(", ") &
      &", or `--demo` alone for the default; got `{value}`."
  of "drive-drag": options.is_drag_driven = true
  of "drive-keys": options.is_key_driven = true
  of "drive-select": options.is_select_driven = true
  of "drive-undo": options.is_undo_driven = true
  of "drive-sky": options.is_sky_driven = true
  of "drive-search": options.is_search_driven = true
  of "drive-menu": options.is_menu_driven = true
  of "drive-font-faces": options.is_font_faces_driven = true
  of "drive-edit": options.is_edit_driven = true
  of "drive-wheel": options.is_wheel_driven = true
  of "drive-escape": options.is_escape_driven = true
  of "drive-chords": options.is_chords_driven = true
  of "drive-bulk": options.is_bulk_driven = true
  of "drive-fields": options.is_fields_driven = true
  of "drive-hover": options.is_hover_driven = true
  of "drive-diagnostics": options.is_diagnostics_driven = true
  of "drive-turn": options.is_turn_driven = true
  of "drive-speech": options.is_speech_driven = true
  of "drive-touch": options.is_touch_driven = true
  of "drive-list": options.is_list_driven = true
  of "drive-load": options.is_load_driven = true
  of "drive-picks": options.is_picks_driven = true
  of "drive-acts": options.is_acts_driven = true
  of "drive-glide": options.is_glide_driven = true
  of "drive-outside":
    doAssert defined(windows),
      &"Only window for Windows can move mouse of its system; got `{hostOS}`."
    options.is_outside_driven = true
  of "drive-alike": options.directory_alike = value
  of "drive-reveal":
    options.is_reveal_driven = true
    options.is_reveal_under = value == "diagnostics"
  of "drive-help":
    for path in HelpPath:
      if identifier(path) == value: options.path_help_driven = some(path)
    doAssert options.path_help_driven.isSome,
      &"Help tab must be one this build has; got `{value}`."
  else:
    doAssert false,
      "Option must be one of screenshot, storyboard, load-scene, frames, hidden, " &
      "timings, novsync, fill, demo[:<objects>], drive-drag, drive-keys, " &
      "drive-select, drive-undo, drive-sky, drive-search, drive-menu, drive-font-faces, " &
      "drive-edit, drive-wheel, drive-escape, drive-chords, drive-bulk, drive-fields, " &
      "drive-hover, drive-diagnostics, drive-list, drive-load, drive-picks, drive-acts, " &
      "drive-glide, drive-outside, drive-reveal, drive-turn, drive-speech, drive-touch, " &
      "drive-alike or drive-help; " &
      &"got `--{key}`."


func isPictured(drive: AlikeDrive): bool =
  ## Report whether script has frame under way photographed, as each state that it names is.
  drive.index in 0..drive.steps.high and drive.steps[drive.index].act == ActAlike.State


func isDriven(options: Options): bool =
  ## Report whether any scripted run was asked for.
  options.is_drag_driven or options.is_key_driven or options.is_select_driven or
      options.is_undo_driven or options.is_sky_driven or options.is_search_driven or
      options.is_menu_driven or options.is_font_faces_driven or options.is_edit_driven or
      options.is_wheel_driven or options.is_escape_driven or options.is_chords_driven or
      options.is_bulk_driven or options.is_fields_driven or options.is_hover_driven or
      options.is_diagnostics_driven or options.is_list_driven or options.is_load_driven or
      options.is_reveal_driven or options.is_picks_driven or options.is_acts_driven or
      options.is_glide_driven or options.is_outside_driven or options.is_turn_driven or
      options.is_touch_driven or options.is_speech_driven or options.directory_alike.len > 0 or
      options.path_help_driven.isSome


proc parseOptions(): Options =
  ## Read command line into options, rejecting anything unrecognised.
  ##   Scripted run gets frame bound whether or not caller gave one.
  ##     Run ends only on that bound.
  ##     So driven run without it drives its events and then sits in loop for ever.
  ##   Reader asking for scripted run is asking for answer, not for window.
  ##     So subcommand supplies what run needs to reach one.
  ##   `FRAMES_DRIVEN` is bound for every script, not for longest.
  ##     One number is what makes this defaulting readable.
  ##     Drives cost nothing once past their last step.
  ##     Each returns on step it does not recognise.
  ##   Rejected: deriving bound per drive from its own step count.
  ##     It is better number, and it wants every drive's steps lifted out of proc it is local to.
  ##     That is five refactors for run that already ends in under three seconds.
  for kind, key, value in getopt():
    case kind
    of cmdLongOption, cmdShortOption: result.applyOption(key, value)
    of cmdArgument: doAssert false, &"Every input must be a named option; got `{key}`."
    of cmdEnd: discard
  if result.isDriven and result.count_frames == 0: result.count_frames = FRAMES_DRIVEN



#[ Frame Assembly ]#

proc fontFaceAt(name_environment, font_face: string): string =
  ## Read font face's location from environment, else from font faces this build ships.
  ##   Empty where neither holds it.
  ##   Shipped font face is found beside binary rather than at absolute path.
  ##     No machine's layout is named in source, and checkout moves without editing anything.
  ##   Environment first because machine keeping its own font faces says so rather than rebuilding.
  ##   Empty variable counts as unset, since exporting nothing is how shell clears one.
  ##   Empty result rather than raising: `gui.init` skips font face whose path is empty.
  ##     So interface draws in what is left and run reaches its verdict.
  ##   Dear ImGui asserts on path it cannot open, and assertion is abort rather than finding.
  ##     So path it cannot open must not reach it (repository issue 93).
  ##   Says which font face and what to install, since finding naming neither is one nobody acts
  ##   on.
  let
    named = getEnv(name_environment)
    path = if named.len > 0: named else: getAppDir() / DIRECTORY_FONT_FACES / font_face
  if fileExists(path): return path
  echo &"No font face at `{path}`; set `{name_environment}`, or run `tools/build.nim assets`."
  ""


proc secondsNow(): float =
  ## Read monotonic clock as seconds, for animating how recently object was added.
  ##   Nanosecond ticks since no fixed epoch, only ever differenced within one process.
  float(getMonoTime().ticks) / 1_000_000_000.0


func offerCameraAim(
  panel: var Panel;
  scene: Scene;
  camera: var Camera;
  scale: DrawExtent;
  now: float;
  width, height: int;
  is_moving_camera: bool;
  placed: PlacementsWhole;
) =
  ## Offer camera whatever is being worked on to frame, from one rule.
  ##   Rule is `framing.offerAim`, shared with browser.
  ##     This hands it panel's staged session and selection, and frame's pixel dimensions.
  ##     It hands it frame's placements too, which it reads each object watched from.
  ##   Every construction path leaves new object selected.
  ##     So all frame result without knowing about camera.
  ##   Pointer pick recorded since last frame goes with it, and is spent here.
  panel.tween_camera.offerAim(
    camera,
    scene,
    panel.selection,
    panel.staged,
    scale,
    width,
    height,
    now,
    ANIMATION_SECONDS,
    panel.pointer_pick,
    is_moving_camera,
    placed,
  )


proc assembleMeshes(
  panel: var Panel;
  scene: Scene;
  interaction: Interaction;
  camera: Camera;
  eye: Position;
  frame: FrameCamera;
  now: float;
  scale: DrawExtent;
  width, height: int;
  are_dimmed = default(array[OBJECTS_MAX, bool]);
) =
  ## Refill vertex storage from scene as it stands this frame.
  ##   `are_dimmed` grays object out rather than skipping it.
  ##     Empty for interactive rendering, filled by storyboard's rolling emphasis alone.
  ##   Assembles alone: where camera should look is `offerCameraAim`'s job.
  ##   `eye` and `frame` are read off camera's stance once for frame, by `renderFrame`.
  ##   Emits frame's own placements, `placements`, which `renderFrame` filled.
  ##   Furniture and scene are built every frame, still or moving.
  # Carve where grid assembles pieces before emitting, from frame arena.
  #   Per-frame scratch that arena was waiting for, handed back clean at top of every
  #   frame.
  let scratch = ARENAS_FRAME.current.push[:DrawScratch](1)
  # Derive frustum once, for cull of every point below; see `tessellate.isPointInView`.
  let bounds = camera.viewBoundsFor(
    eye, frame, float(width) / float(max(height, 1)), scale.scale.heightPixels, REACH_SCENE
  )
  TALLY_FRAME.stage(Stage.Furniture):
    MESHES_FURNITURE.clearMeshes
    if panel.is_grid_shown:
      TALLY_FRAME.stage(Stage.Grid):
        MESHES_FURNITURE.addLatticesPicked(scratch[0], scale, scene, panel.selection, placements)
    # Count between two, so figure is lattice's own; see `mesh.addSegmentAcross`.
    if TALLY_FRAME.isMeasuring:
      panel.counts_drawn = default(array[Stage, int])
      panel.count_points_culled = 0
      panel.counts_drawn[Stage.Grid] = MESHES_FURNITURE.ribbons.count
    if panel.is_axes_shown:
      TALLY_FRAME.stage(Stage.Axes):
        MESHES_FURNITURE.addAxes(scratch[0], scale.extentFurniture, scale)

  TALLY_FRAME.enter(Stage.Scene)
  defer: TALLY_FRAME.leave(Stage.Scene)
  let is_tallied = TALLY_FRAME.isMeasuring  # Read once, so whole walk agrees.
  var
    kind_open = none(Stage)
    count_emitted = 0
  template countDrawn() =
    ## Count object just emitted, and to stage that is open while panel reads rows of stages.
    inc count_emitted
    if kind_open.isSome: inc panel.counts_drawn[kind_open.get]
  MESHES_SCENE.clearMeshes
  # Mark picks once and read mark per handle below; see `selection.markOnto`.
  panel.selection.markOnto(MARKS_PICKED)
  defer: panel.selection.markOnto(MARKS_PICKED, is_marked = false)
  # Emit horizon plane's dome first, before anything sharing translucent veil pass.
  #   Veil runs draw in append order, unsorted by depth.
  #     So dome first guarantees every ordinary plane's fill blends over it.
  #     That holds whatever handle either occupies.
  #   Placement already answered sky or not, as browser's walk reads it.
  for handle, one in scene.pairs:
    if not one.isVisible or placements[handle].kind != Case.PlaneEverywhere or
        MARKS_PICKED[handle]:
      continue
    if is_tallied: kind_open.turnTo(some(Stage.Sky))
    let
      progress = animationProgress(now, one.born)
      tint = if are_dimmed[handle]: muted(one.ink.colour) else: one.ink.colour
    discard MESHES_SCENE.tessellateObject(placements[handle], tint, scale, progress)
    countDrawn()

  for handle, one in scene.pairs:
    if not one.isVisible or placements[handle].kind == Case.PlaneEverywhere or
        MARKS_PICKED[handle]:
      continue
    if is_tallied: kind_open.turnTo(LUT_STAGE_BY_CASE[placements[handle].kind])
    # Skip point outside view before it costs emitting; see `tessellate.isPointInView`.
    if not isPointInView(placements[handle], one.radius, bounds):
      if is_tallied: inc panel.count_points_culled
      continue
    let
      progress = animationProgress(now, one.born)
      tint = if are_dimmed[handle]: muted(one.ink.colour) else: one.ink.colour
    discard MESHES_SCENE.tessellateObject(placements[handle], tint, scale, progress, one.radius)
    countDrawn()

  # Emit open edit session's staged multivector, through same dispatch real object uses.
  #   Composing then shows exactly what saving gives.
  #   Never enters `scene`; all-zero staging degrades to "nothing to draw".
  #   While editing existing object, preview draws beside it.
  #   Or, with no session open, whatever apply control previews: one preview for both;
  #   `panel.staged` decides order.
  if is_tallied and (panel.staged.isSome or interaction.preview.isSome):
    kind_open.turnTo(some(Stage.Preview))
  let staged = panel.staged
  if staged.isSome:
    discard MESHES_SCENE.addObject(
      scratch[0],
      staged.get.geometry,
      muted(INK_PREVIEW.colour),
      scale,
      anchor_override = staged.get.anchor,
      radius = staged.get.radius,
    )
    countDrawn()

  # Emit what drag in progress would build, in same preview ink.
  #   Reader learns one "not committed yet" appearance.
  #   Centred on anchor commit stores, so previewed plane stays where previewed.
  if interaction.preview.isSome:
    discard MESHES_SCENE.addObject(
      scratch[0],
      interaction.preview.get.geometry,
      muted(INK_PREVIEW.colour),
      scale,
      anchor_override = interaction.preview.get.anchor,
    )
    countDrawn()

  # Emit everything selected last, drawn over cleared depth.
  #   Picked object is then never buried by whatever stands between it and camera.
  #   Lasts as long as selection does.
  #   Horizon plane selected comes through here too, costing its dome first-in-bucket place above.
  #   Sky drawn over one plane while selected is point of this pass.
  MESHES_SCENE.markOverlay
  for position in 0..<panel.selection.len:
    let handle = panel.selection.at(position)
    if not scene.isAlive(handle) or not scene[handle].isVisible: continue
    if is_tallied: kind_open.turnTo(some(Stage.Selected))
    let one = scene[handle]
    if not isPointInView(placements[handle], one.radius, bounds):
      if is_tallied: inc panel.count_points_culled
      continue
    let
      progress = animationProgress(now, one.born)
      tint = if are_dimmed[handle]: muted(one.ink.colour) else: one.ink.colour
    discard MESHES_SCENE.tessellateObject(placements[handle], tint, scale, progress, one.radius)
    countDrawn()
  if is_tallied: kind_open.turnTo(none(Stage))
  assert count_emitted <= scene.len + ord(staged.isSome) + ord(interaction.preview.isSome),
    &"Frame must emit each object once, as stores are sized; got `{count_emitted}`."

  panel.count_vertices = MESHES_SCENE.countCorners + MESHES_FURNITURE.countCorners


proc drawOutlinePulse(outline: Outline, tint: Rgba, alpha: float32) =
  ## Fill orientation pulse travelling along outline's path, if it has one.
  ##   Over path rather than instead of it.
  ##     Pulse is path swelling along stretch of itself.
  ##     It tapers back to path's width so only its head is edge.
  ##   Kind of what pulses is `outline.nim`'s business; every run arrives closed and in
  ##   screen space.
  for run in 0..<outline.count_run_pulse:
    var points: array[2*POINTS_OUTLINE_PULSE, cfloat]
    for i in 0..<outline.counts_pulse[run]:
      points[2*i] = cfloat(outline.pulses[run][i].x)
      points[2*i+1] = cfloat(outline.pulses[run][i].y)
    gui.ribbon(addr points[0], cint(outline.counts_pulse[run]), tint.channels, alpha)


proc drawLine(source, destination: ScreenPosition; tint: Rgba; alpha: float32) =
  ## Stroke one line of outline's own width.
  var points = [
    cfloat(source.x), cfloat(source.y), cfloat(destination.x), cfloat(destination.y),
  ]
  gui.stroke(addr points[0], 2, false, WIDTH_OUTLINE, MITER_DRAWING, tint.channels, alpha)


proc drawOutline(outline: Outline, tint: Rgba, alpha: float32) =
  ## Stroke one outline onto foreground layer, in whichever shape its kind asked for.
  ##   Alpha separate from `tint`.
  ##     So selection and hover reach this through identical call and differ only in weight.
  drawOutlinePulse(outline, tint, alpha)
  case outline.kind
  of OutlineKind.Ring:
    let count = outline.countArc
    if count > 0:
      var points: array[2*(SEGMENTS_OUTLINE_ARC+1), cfloat]
      for i in 0..<count:
        let point = outline.pointArc(i)
        (points[2*i], points[2*i+1]) = (cfloat(point.x), cfloat(point.y))
      gui.stroke(
        addr points[0], cint(count), false, WIDTH_OUTLINE, MITER_DRAWING, tint.channels, alpha,
      )
    elif outline.fraction > 0.0:
      gui.ring(
        cfloat(outline.centre.x), cfloat(outline.centre.y), cfloat(outline.radius), WIDTH_OUTLINE,
        tint.channels, alpha,
      )
  of OutlineKind.Rails:
    for i in 0..<outline.count_segment:
      let piece = outline.segments[i]
      drawLine(piece[0], piece[1], tint, alpha)
  of OutlineKind.Loop:
    # Flatten to x/y pairs shim's path call takes.
    #   Stack storage, bound is compile-time.
    var points: array[2*SEGMENTS_OUTLINE_LOOP, cfloat]
    for i in 0..<outline.count_point:
      points[2*i] = cfloat(outline.points[i].x)
      points[2*i+1] = cfloat(outline.points[i].y)
    gui.stroke(
      addr points[0], cint(outline.count_point), outline.is_closed, WIDTH_OUTLINE, MITER_DRAWING,
      tint.channels, alpha,
    )
  of OutlineKind.Bands:
    # Stroke two independent runs.
    #   Each band is cut by eye on its own, so one may be closed ring while other is arc.
    for side in 0..1:
      if outline.counts_band[side] == 0: continue
      var points: array[2*SEGMENTS_OUTLINE_BANDS, cfloat]
      for i in 0..<outline.counts_band[side]:
        points[2*i] = cfloat(outline.points_band[side][i].x)
        points[2*i+1] = cfloat(outline.points_band[side][i].y)
      gui.stroke(
        addr points[0], cint(outline.counts_band[side]), outline.are_closed_band[side],
        WIDTH_OUTLINE, MITER_DRAWING, tint.channels, alpha,
      )
  of OutlineKind.Frame:
    # Close unconditionally: built in screen space, no eye to cut it.
    var points: array[2*(SEGMENTS_OUTLINE_FRAME+CORNERS_OUTLINE_FRAME), cfloat]
    for i in 0..<outline.count_frame:
      points[2*i] = cfloat(outline.points_frame[i].x)
      points[2*i+1] = cfloat(outline.points_frame[i].y)
    gui.stroke(
      addr points[0], cint(outline.count_frame), true, WIDTH_OUTLINE, MITER_DRAWING,
      tint.channels, alpha,
    )


proc drawOutlineLabel(outline: Outline, one: Object, width, height: int) =
  ## Name object above its outline, in one's own ink haloed in backdrop's colour.
  ##   Label storage is terminated fixed chars, read in place; see `scene.toCstring`.
  if not outline.has_label: return
  let fill = one.ink.colour
  var halo = Ink.Backdrop.colour
  halo.alpha = ALPHA_OUTLINE_LABEL_HALO
  # Push line's label off its anchor by its own measured box; see `is_label_beside`.
  #   Then hold every label wholly inside window; see `labelInView`.
  var at = outline.label_at
  let half_width = 0.5 * Control.LabelObject.widthLine(one.label.toCstring)
  if outline.is_label_beside:
    let clearance = clearanceBeside(outline.label_away_x, outline.label_away_y, half_width)
    at.x += clearance * outline.label_away_x
    at.y += clearance * outline.label_away_y
  let held = labelInView(at.x, at.y, half_width, float(width), float(height))
  Control.LabelObject.writeHaloed(
    held[0] - half_width, held[1] - 0.5 * LUT_LOOK_BY_CONTROL[Control.LabelObject].height,
    one.label.toCstring, fill, halo, 0.5 * WIDTH_OUTLINE_LABEL_HALO,
  )


proc drawSelectionOutline(
  scene: Scene;
  selection: Selection;
  clock: var PulseClock;
  camera: Camera;
  view_projection: Matrix4;
  width, height: int;
  scale: DrawExtent;
  seconds_step: float;
  held = none(int);
): int {.discardable.} =
  ## Draw one outline per selected object onto foreground layer; report how many were drawn.
  ##   Shaped by `outline.outlineFor` from frame's placement, and tinted `Ink.Outline`.
  ##     Placement holds kind and anchor, so outline classifies nothing again.
  ##   One per selected handle: operation reads two operands.
  ##     Selection that cannot be seen is not worth much.
  ##     Count lets test assert what was drawn without reading pixels.
  ##   Unconditional, unlike hover/drag.
  ##     Storyboard step uses this outline to show what it built, with interaction disabled.
  ##   `held` names object under finger, whose own swollen outline `drawHoldOutline` draws.
  let tint = Ink.Outline.colour
  for position in 0..<selection.len:
    let handle = selection.at(position)
    if held == some(handle): continue
    if not (scene.isAlive(handle) and scene[handle].isVisible): continue
    let one = scene[handle]
    # Pass phase, which says "this one is selected".
    #   Places orientation pulse; hover and focus pass none, so motion means selected.
    var outline: Outline
    if not outlineFor(
      placements[handle],
      one.radius,
      scale,
      camera,
      view_projection,
      width,
      height,
      outline,
      travel = some(clock.travelAt(handle)),
    ): continue
    # Advance against lap this outline came out with.
    #   Orbiting then changes where comet wraps and never how fast it travels; see
    #   `PulseClock`.
    clock.advance(handle, outline, seconds_step)
    drawOutline(outline, tint, ALPHA_OUTLINE_SELECTED)
    drawOutlineLabel(outline, one, width, height)
    result.inc


proc drawHoldOutline(
  interaction: Interaction;
  scene: Scene;
  selection: Selection;
  camera: Camera;
  view_projection: Matrix4;
  width, height: int;
  scale: DrawExtent;
  now: float;
) =
  ## Fill pressed object's own outline as press matures, swollen clear of finger that fills it.
  ##   Wait then reads as filling rather than as nothing happening.
  ##   Drawn even once object is selected: outline stays swollen until finger lifts, then settles.
  ##     Name rides up with it from there.
  ##   Finger alone holds, so outline always stands clear of one; see `fingers.press`.
  if interaction.hold.isNone or not scene.isAlive(interaction.hold.get.handle): return
  let handle = interaction.hold.get.handle
  var outline: Outline
  if not outlineFor(
    placements[handle],
    scene.radiusAt(handle),
    scale,
    camera,
    view_projection,
    width,
    height,
    outline,
    progress = interaction.progressHold(now),
    is_touch = true,
    swell = interaction.swellHold(now),
  ): return
  drawOutline(outline, Ink.Outline.colour, ALPHA_OUTLINE_SELECTED)
  if handle in selection: drawOutlineLabel(outline, scene[handle], width, height)


proc drawChoiceMenu(interaction: Interaction, scene: Scene) =
  ## Draw four wedges of open choice menu onto foreground layer.
  ##   Every wedge at every opening, at fixed compass point, offered or not.
  ##     So position of `meet` is learned once.
  ##   Which one cursor stands in is `interaction.choosing`'s answer, same one release
  ##   acts on and preview is shaped from.
  ##   Wedge is selection menu's button, moved.
  ##     Surface fill, hairline border, `--ink` label.
  ##     `--accent` border and `--accent-ink` label on one in force.
  ##     Rather than solid slab of choice's hue, which made two menus look like two things.
  ##     Label is catalogue notation `label` reads from `scene.notationSymbolic`.
  ##     Hues are taught in drawer's legend and still tint rubber-band.
  let
    centre = interaction.menu.get
    over = destination(interaction)
    highlighted = interaction.choosing
    is_pair_live =
        over.isSome and over.get != interaction.index_source and
        scene.isAlive(over.get) and scene.isAlive(interaction.index_source)

  # Draw over drawer and chips: wheel is control being steered, and no mark on anything.
  gui.drawOn(Layer.Above)
  defer: gui.drawOn(Layer.Scene)
  for choice in DragChoice:
    let
      label = label(choice)
      is_offered =
        choice == DragChoice.More or
        (is_pair_live and isOffered(
          choice, scene.geometryAt(interaction.index_source), scene.geometryAt(over.get)
        ))
      is_chosen = highlighted == some(choice)
      at = anchorWedge(centre, choice)
      alpha = if is_offered: ALPHA_MENU_WEDGE else: ALPHA_MENU_UNOFFERED
      width_label = Control.Wedge.widthLine(cstring(label))
      width = width_label + PADDING_MENU_WEDGE
      look = LUT_LOOK_BY_CONTROL[Control.Wedge]
    # Chosen wedge swaps border and words for accent.
    #   So highlight survives reader who cannot tell hues apart.
    var fill = LUT_RGBA_BY_TONE[look.fill]
    let border = LUT_RGBA_BY_TONE[if is_chosen: Tone.Accent else: look.border]
    fill.alpha *= float32(alpha)
    gui.wedge(
      cfloat(at.x - 0.5 * width), cfloat(at.y - 0.5 * HEIGHT_MENU_WEDGE), cfloat(width),
      HEIGHT_MENU_WEDGE, ROUNDING_MENU_WEDGE, fill.channels, border.channels, 1.0,
    )
    Control.Wedge.writeAt(
      at.x - 0.5 * width_label, at.y - 0.5 * look.height, cstring(label),
      LUT_RGBA_BY_TONE[if is_chosen: Tone.AccentBody else: look.ink],
      if is_offered: 1.0 else: ALPHA_MENU_WORDS_UNOFFERED,
    )
  # Middle is where nothing is chosen, and way out of menu that opened unasked.
  gui.ring(
    cfloat(centre.x), cfloat(centre.y), RADIUS_MENU_CENTRE, WIDTH_OUTLINE,
    LUT_RGBA_BY_TONE[Tone.Border].channels, 1.0,
  )


const  #  Fix places of scale bar, as `.ruler` of `shell.html` has them.
  MARGIN_RULER = 14.0  ## Stand bar this far in from view's left and bottom edges.
  HEIGHT_RULER_BAR = 5.0  ## Rise bar's end ticks this far.
  GAP_RULER = 3.0  ## Leave this much between bar and its words.


proc drawRuler(camera: Camera, height: int) =
  ## Draw scale bar in view's lower left corner: length of world at its true screen length.
  ##   Same span and label page shows, both read from `camera.rulerFor`, so two front-ends
  ##   claim one length for one view. Nothing where nothing is measured.
  ##   Bracket rather than filled block, as page's: ticks are where measurement starts and
  ##   stops. Words start under its left end.
  ##   Under drawer, which covers it: bar belongs to view that it measures.
  let (span, pixels) = camera.rulerFor(height)
  if span <= 0.0: return
  let
    y_label = float(height) - MARGIN_RULER - LUT_LOOK_BY_CONTROL[Control.Ruler].height
    y_bar = y_label - GAP_RULER - HEIGHT_RULER_BAR
  drawBox(
    MARGIN_RULER, y_bar, pixels, HEIGHT_RULER_BAR, 0.0, Tone.None, Tone.Faint,
    {Edge.Right, Edge.Bottom, Edge.Left},
  )
  var line: array[32, char]
  let label = buildChars(line, appendRuler(line, cursor, LANGUAGE_WINDOW, span))
  # Darken what stands under words, so they read over pale line of lattice as over dark sky.
  Control.Ruler.writeShadowed(MARGIN_RULER, y_label, label, Ink.Backdrop.colour)


proc drawInteractionOverlay(
  interaction: Interaction;
  scene: Scene;
  selection: Selection;
  camera: Camera;
  view_projection: Matrix4;
  width, height: int;
  scale: DrawExtent;
): int =
  ## Draw drag's rubber-band and hover's outline onto foreground layer; report how many outlines.
  ##   Off entirely during storyboard capture, where interaction is never enabled.
  if not interaction.is_enabled: return

  # Draw hover in selection's outline at lower opacity.
  #   Hovering line then previews rails selecting it draws.
  #   Keyboard focus wears same outline.
  #     Focus indicator WCAG 2.4.7 asks for is machinery already built and tested.
  #   Picked object wears selection's own, and fainter one over it would only brighten that.
  for index in [interaction.index_hover, interaction.index_focus]:
    if index.isNone or not scene.isAlive(index.get) or index.get in selection: continue
    if interaction.hold.isSome and interaction.hold.get.handle == index.get: continue
    var outline: Outline
    if outlineFor(
      placements[index.get],
      scene.radiusAt(index.get),
      scale,
      camera,
      view_projection,
      width,
      height,
      outline,
    ):
      drawOutline(outline, Ink.Outline.colour, ALPHA_OUTLINE_HOVER)
      result.inc

  if interaction.is_dragging:
    # Start band from where source is drawn, as frame placed it.
    #   Plane's disc is centred on creation anchor.
    #   Band leaving support leaves from point nowhere on circle.
    let anchor = anchorFor(placements[interaction.index_source], scale)
    if anchor.isSome:
      let screen = projectToScreen(view_projection, width, height, anchor.get)
      if screen.isInFront:
        # Tint by what releasing would do, same rule browser's rubber-band answers from.
        let tint = interaction.inkOfDrag(scene.inkNext).colour
        drawLine(screen, interaction.cursor, tint, ALPHA_BAND)
        # Draw which way round pair is taken, at end where answer lands.
        #   None while cursor rests on own source.
        let comet = cometFor(screen, interaction.cursor)
        if comet.isSome:
          var points: array[2*POINTS_OUTLINE_PULSE, cfloat]
          for i, point in comet.get:
            points[2*i] = cfloat(point.x)
            points[2*i+1] = cfloat(point.y)
          gui.ribbon(addr points[0], POINTS_OUTLINE_PULSE, tint.channels, ALPHA_BAND)
  if interaction.menu.isSome:
    drawChoiceMenu(interaction, scene)


func anchorOfSelection(
  panel: Panel;
  scene: Scene;
  view_projection: Matrix4;
  width, height: int;
  scale: DrawExtent;
  placed: PlacementsWhole;
): Option[tuple[x, y: cfloat]] =
  ## Say where most recently picked object sits on screen, for selection menu to follow.
  ##   Most recent rather than middle of them all, which would jump as membership changes.
  ##   Through same anchor-aware `mesh.anchorFor` rubber-band and browser's `nimAnchorScreen` use.
  ##     So menu, outline and drag line agree on where object is.
  ##   None where nothing is picked, object has no representative point, or stands behind
  ##   camera; see `layoutSelectionMenu`.
  ##   Plane at horizon goes to middle of view: it has no place in scene.
  ##     So its menu goes to centre of frame `outline.outlineFrame` draws around it.
  ##   Duplicated by constraint in `browser_bridge.nimAnchorScreen`; fix both or neither.
  ##   `placed` is frame's placements, which hold kind and anchor: nothing is classified again.
  if panel.selection.len == 0: return none(tuple[x, y: cfloat])
  let handle = panel.selection.at(panel.selection.len - 1)
  if not scene.isAlive(handle): return none(tuple[x, y: cfloat])
  if placed[handle].kind == Case.PlaneEverywhere:
    return some((x: cfloat(0.5 * float(width)), y: cfloat(0.5 * float(height))))
  let anchor = anchorFor(placed[handle], scale)
  if anchor.isNone: return none(tuple[x, y: cfloat])
  let screen = projectToScreen(view_projection, width, height, anchor.get)
  if not screen.isInFront: return none(tuple[x, y: cfloat])
  some((x: cfloat(screen.x), y: cfloat(screen.y)))


var SIZE_DRAWN: tuple[width, height: int]
  ## Hold size of last frame in pixels of screen, which image of it is read back at.
  ##   Mutable, since window changes size; `renderFrame` alone writes it.


proc renderFrame(
  window: Window,
  renderer: var Renderer,
  panel: var Panel,
  scene: var Scene,
  camera: var Camera,
  interaction: var Interaction,
  now: float,
  are_dimmed = default(array[OBJECTS_MAX, bool]),
  path_help = none(HelpPath),
  is_seen = true,
): (int, int) =
  ## Lay panels out, draw scene and interaction overlay, and report framebuffer size.
  ##   Panels run first, so edit made this frame reaches meshes assembled below.
  ##   Hover is recomputed here from same frame's transform.
  ##     So drag started next frame reads pick matching what was drawn.
  ##   `now` is this frame's clock; caller decides which clock, real or scripted.
  ##   `are_dimmed`, `path_help` and `is_seen` are forwarded untouched to `assembleMeshes`,
  ##   `layoutHelp` and `beginFrame`.
  # Lay out and pick in pixels of layout, and draw in those that screen has, as page does.
  SIZE_DRAWN = window.sizeDrawn
  let (width, height) = SIZE_DRAWN.sizeLaid(scaleScreen())

  TALLY_FRAME.enter(Stage.Ui)
  # Snapshot program arena and frame arenas before panel reading them draws.
  #   So it shows this frame's state.
  #   Shared by both run modes.
  panel.bytes_arena_program_used = ARENA_PROGRAM.used
  panel.bytes_arena_program_capacity = ARENA_PROGRAM.capacity
  panel.bytes_arena_frame_peak = ARENAS_FRAME.peakUsed
  panel.bytes_arena_frame_capacity = CAPACITY_ARENA_FRAME
  panel.bytes_memory_total = BYTES_MEMORY_TOTAL
  # Take samples since last frame into share's ring, and snapshot what ring pools.
  #   Drained every frame, sampling or not: three atomic exchanges, and nothing waits.
  let
    second_now = int(secondsNow())
    counts_drained = drainSamples()
  RING_SHARE.add(second_now, counts_drained)
  for owner in Owner: COUNTS_SHARE_RUN[owner] += counts_drained[owner]
  panel.counts_share = RING_SHARE.pooled(second_now)
  # Take values that crossed boundary since last frame, as this frame's, likewise.
  let crossings_drained = drainCrossings()
  RING_CROSSING.add(second_now, crossings_drained)
  for way in Crossing: COUNTS_CROSSING_RUN[way] += crossings_drained[way]
  panel.counts_crossing = RING_CROSSING.pooled(second_now)

  speech.hear()  # Before layout, so control answers in frame laid out now.
  gui.frameBegin(cfloat(scaleScreen()), now)
  # Consume step requests before layout, so sections preview scene that step restored.
  #   Key and button beside it both ask, and go through identical call.
  if panel.is_undo_requested or panel.is_redo_requested:
    let is_undo = panel.is_undo_requested
    (panel.is_undo_requested, panel.is_redo_requested) = (false, false)
    # Step that lands says nothing, as page's own does.
    #   Scene and view both move, and that is answer.
    #   Only refusal earns sentence, and only key can reach one.
    #     Either button greys out where its side of timeline is empty.
    if not stepHistory(panel, scene, camera, HISTORY_DESKTOP, is_undo):
      panel.say($words(if is_undo: NoteUndoEnd else: NoteRedoEnd), now)
  panel.openMarks(scene)
  # Lay sheets out from lowest to topmost, since each stands over those before it.
  layoutPanel(panel, scene, camera, HISTORY_DESKTOP, interaction.speedFlying, now)
  layoutMessage(panel, now)
  layoutChips(panel, scene, camera, HISTORY_DESKTOP, now)
  layoutHelp(panel, now, path_help)
  TALLY_FRAME.leave(Stage.Ui)

  # Advance tween before this frame's transforms are built, so frame draws where camera is.
  #   `offerCameraAim` sets goal this advance consumes next frame, one frame later by
  #   design.
  TALLY_FRAME.enter(Stage.Build)
  TALLY_FRAME.stage(Stage.Camera): panel.tween_camera.advance(camera, now, easeOutCubic)
  # Place every object first, so scene's reach is this frame's before extent reads far clip.
  TALLY_FRAME.stage(Stage.Place): placeScene(scene)
  TALLY_FRAME.enter(Stage.Camera)
  # Move view origin to eye, after ease moved camera, and read eye and frame about it once.
  #   Hand both to every reader: each `eye` or `frame` read lifts motor again; see
  #   `camera.drawExtentFor`.
  var (eye, frame) = camera.moveOriginView
  # Read local scale once for this frame, before extent reads clip planes off it.
  REACH_NEAR = reachNear(
    placements,
    scene,
    camera.viewSidesFor(
      eye, frame, float(width) / float(max(height, 1)), SIZE_DRAWN.height
    ),
  )
  camera.reach_near = REACH_NEAR

  # Derive extent aim reads, and keep motor before aim, so hold it makes is seen below.
  let
    # Measure widths of lines, least points and aim in pixels of screen, as page does.
    scale_drawn = camera.drawExtentFor(eye, frame, SIZE_DRAWN.height, REACH_SCENE)
    motor_offered = camera.motor
  offerCameraAim(
    panel,
    scene,
    camera,
    scale_drawn,
    now,
    SIZE_DRAWN.width,
    SIZE_DRAWN.height,
    interaction.isMovingCamera,
    placements,
  )
  # Read both again only where aim's hold moved camera, so transforms draw where it stands.
  if camera.motor != motor_offered: (eye, frame) = camera.sight
  TALLY_FRAME.leave(Stage.Camera)
  # Pick and mark in pixels of layout, which pointer is told in.
  let scale = scale_drawn.atHeight(height)
  # Run hover and drag reading it before meshes are assembled.
  #   Drag's preview is then this frame's.
  #   Transform they pick against needs only camera, already advanced.
  let view_projection =
    TALLY_FRAME.stage(Stage.Matrix): camera.initMatrixViewProjection(eye, frame, width / height)
  TALLY_FRAME.leave(Stage.Build)
  # Place floating menu here, with this frame's transform and before meshes are assembled.
  #   Delete pressed on it then leaves scene this frame draws.
  TALLY_FRAME.stage(Stage.Overlay):
    layoutSelectionMenu(
      panel,
      scene,
      camera,
      HISTORY_DESKTOP,
      anchorOfSelection(panel, scene, view_projection, int(width), int(height), scale, placements),
      now,
    )
  # Menu may have edited scene since it was placed; hover and meshes read it as it stands.
  TALLY_FRAME.stage(Stage.Build):
    TALLY_FRAME.stage(Stage.Place): placeEdited(scene)
  TALLY_FRAME.stage(Stage.Hover):
    # Pick nothing behind panel or menu, nor where pointer left window, as page does.
    #   Asked each frame, since control can open or go under still pointer.
    #   Finger hovers from landing to lift, and leaves nothing behind; see `fingers.rest`.
    #   Finger that tapped sheet moved Dear ImGui's pointer there, so mouse is asked by its place.
    if not panel.is_pointer_finger:
      let cursor = interaction.cursor
      interaction.is_cursor_away = panel.is_pointer_outside or (
        if gui.isTouched(): gui.isSheetAt(cfloat(cursor.x), cfloat(cursor.y)) else: gui.wantsMouse()
      )
    interaction.updateHover(
      scene, camera, scale, view_projection, int(width), int(height), placements
    )
    interaction.pruneFocus(scene)
    interaction.updateDrag(scene, now)
  TALLY_FRAME.stage(Stage.Build):
    assembleMeshes(
      panel,
      scene,
      interaction,
      camera,
      eye,
      frame,
      now,
      scale_drawn,
      SIZE_DRAWN.width,
      SIZE_DRAWN.height,
      are_dimmed,
    )
  # GPU takes same transform hover, menu and outlines read: all about view origin.
  TALLY_FRAME.stage(Stage.Upload):
    renderer.beginFrame(SIZE_DRAWN.width, SIZE_DRAWN.height, is_seen)
    renderer.drawMeshes(MESHES_FURNITURE, view_projection, scale_drawn, width / height)
    renderer.drawMeshes(MESHES_SCENE, view_projection, scale_drawn, width / height)
    renderer.endFrame()

  # Take one reading per frame, before any handle advances.
  #   Every selected object's comet then moves by same step.
  let seconds_step = CLOCK_PULSE.secondsStep(now)
  CLOCK_PULSE.tick(now)
  TALLY_FRAME.stage(Stage.Overlay):
    gui.drawOn(Layer.Scene)
    if panel.is_overlay_shown: drawSelectionOutline(
      scene,
      panel.selection,
      CLOCK_PULSE,
      camera,
      view_projection,
      int(width),
      int(height),
      scale,
      seconds_step,
      if interaction.hold.isSome: some(interaction.hold.get.handle) else: none(int),
    )
    if panel.is_overlay_shown: drawHoldOutline(
      interaction,
      scene,
      panel.selection,
      camera,
      view_projection,
      int(width),
      int(height),
      scale,
      now,
    )
    panel.count_outlines_hover =
      if not panel.is_overlay_shown: 0
      else: drawInteractionOverlay(
        interaction, scene, panel.selection, camera, view_projection, int(width), int(height),
        scale,
      )
    # Bar belongs to reader's view, and not to frame storyboard captures.
    if interaction.is_enabled: drawRuler(camera, int(height))
    gui.drawOn(Layer.Sheet)

  TALLY_FRAME.stage(Stage.Ui):
    drawTip()
    let (copied, chosen) = panel.settleMarks(scene, now)
    if copied.len > 0: sdl3.setClipboardText(cstring(copied))
    if chosen.len > 0: sdl3.setPrimarySelectionText(cstring(chosen))
    gui.frameEnd()
    speech.tell(window, TITLE)
  (int(width), int(height))


proc exportFrame(path: string): tuple[is_saved: bool, report: string] =
  ## Read framebuffer back and write it out as PNG, reporting what happened.
  ##   Must run before buffers are swapped, as back buffer is what was drawn into.
  ##   Reads into program arena's pixel buffer, and writes through export's scratch.
  ##     It overwrites that scratch from start.
  if len(path) == 0: return (false, $words(NoteExportPathEmpty))
  let
    (width, height) = SIZE_DRAWN
    count = width * height * 3
  if count > BYTES_EXPORT_MAX:
    return (
      false,
      imageTooLargeMessage(LANGUAGE_WINDOW, width, height, WIDTH_EXPORT_MAX, HEIGHT_EXPORT_MAX),
    )
  capturePixels(width, height, PIXELS_READBACK.toOpenArray(0, count - 1))
  ARENA_SCRATCH_EXPORT.reset()
  let is_saved = writePng(
    ARENA_SCRATCH_EXPORT, path, width, height, PIXELS_READBACK.toOpenArray(0, count - 1)
  )
  if is_saved: (true, imageWrittenMessage(LANGUAGE_WINDOW, path, width, height))
  else: (false, fileUnwrittenMessage(LANGUAGE_WINDOW, path))


proc exportFrameOrQuit(path: string): string =
  ## Write frame as `exportFrame` does, and end run that nobody attends where it cannot be.
  ##   So command that asked for picture learns of every reason that gave it none.
  let (is_saved, report) = exportFrame(path)
  if not is_saved: quit report
  report


proc serveFiles(
  window: Window; panel: var Panel; scene: var Scene; camera: Camera; is_attended: bool; now: float
) =
  ## Open dialog that menu asks for, and act on answer once person gives one.
  ##   Each act starts from path that last one took, so second save goes where first one went.
  ##   Dismissed dialog does nothing and says nothing. System with none takes path as it stands,
  ##       and so does run that nobody attends.
  const lut_words_by_asked = [
    Asked.SaveImage: (NameFileImage, cstring"png"),
    Asked.SaveScene: (NameFileScene, cstring"pgascene"),
    Asked.LoadScene: (NameFileScene, cstring"pgascene;rgascene"),
  ]
  proc act(panel: var Panel; scene: var Scene; asked: Asked) =
    ## Write or read file at path that panel now holds.
    case asked
    of Asked.SaveImage: panel.is_export_requested = true
    of Asked.SaveScene: panel.storeScene(scene, now)
    of Asked.LoadScene: panel.openScene(scene, camera, HISTORY_DESKTOP, now)
  if panel.file_asked.isSome:
    let
      asked = panel.file_asked.get
      (name, extensions) = lut_words_by_asked[asked]
      proposed =
        if asked == Asked.SaveImage: panel.path_export.toText else: panel.path_scene.toText
    panel.file_asked = none(Asked)
    if is_attended: ask(window, asked, words(name), extensions, proposed)
    else: panel.act(scene, asked)
  var path: array[PATH_MAX, char]
  let found = answered(path)
  if found.isNone or found.get.answer == Answer.Dismissed: return
  let asked = found.get.asked
  if found.get.answer == Answer.Chosen:
    # Give name without extension one that this program reads back.
    let chosen =
      if path.toText.splitFile.ext.len > 0 or asked == Asked.LoadScene: path.toText
      else: path.toText & (if asked == Asked.SaveImage: ".png" else: EXTENSION_SCENE)
    if asked == Asked.SaveImage: toChars(chosen, panel.path_export)
    else: toChars(chosen, panel.path_scene)
  panel.act(scene, asked)


func downsampleInto(
  destination: var openArray[uint8]; pixels: openArray[uint8]; width, height, stride: int
) =
  ## Keep every `stride`-th pixel in both directions.
  ##   GIF frame stays small without box filter costing time on diagnostic capture.
  let width_small = width div stride
  for row in 0 ..< height div stride:
    for column in 0..<width_small:
      let
        source = (row * stride * width + column * stride) * 3
        destination_at = (row * width_small + column) * 3
      destination[destination_at] = pixels[source]
      destination[destination_at+1] = pixels[source+1]
      destination[destination_at+2] = pixels[source+2]



#[ Input Handling ]#

const SCANCODES_PRESS = [
  uint32(Scancode.Space), uint32(Scancode.Return), uint32(Scancode.EnterKeypad)
]  ## List keys that press focused control.

func isKeyOfView(event: Event; is_typing, is_focused: bool): bool =
  ## Tell whether event is key press that program answers, and keeps from Dear ImGui.
  ##   Dear ImGui's own navigation walks one window alone, and its arrows leave browser's ways.
  ##     So `gui.tab` and `gui.key` move keyboard, and it answers only what presses control.
  ##   While reader types, it hears every key but Tab: arrows move caret, Escape leaves field.
  ##   Modifier always reaches it, so shortcut of field works in frame that opens it.
  ##   Every release passes, so Dear ImGui never holds key reader let go of.
  ##     Dear ImGui drops release of key it reads as up (`AddKeyAnalogEvent`), so it costs nothing.
  if event.kind != uint32(EventKind.KeyDown): return
  let scancode = event.key.scancode
  if scancode == uint32(Scancode.Tab): return true
  not is_typing and scancode notin SCANCODES_MODIFIER and
    not (is_focused and scancode in SCANCODES_PRESS)


func keyFor(scancode: uint32): Option[Key] =
  ## Translate one SDL scancode into key view knows it by, if it is one.
  ##   Only numbering is this build's own; what each key does is `interaction.actionFor`'s.
  ##     So both render paths and help answer from one table.
  if scancode == uint32(Scancode.W): some(Key.W)
  elif scancode == uint32(Scancode.A): some(Key.A)
  elif scancode == uint32(Scancode.S): some(Key.S)
  elif scancode == uint32(Scancode.D): some(Key.D)
  elif scancode == uint32(Scancode.Q): some(Key.Q)
  elif scancode == uint32(Scancode.E): some(Key.E)
  elif scancode == uint32(Scancode.F): some(Key.F)
  elif scancode == uint32(Scancode.ShiftLeft) or scancode == uint32(Scancode.ShiftRight):
    # Take either shift key, since reader holds whichever hand is free; see `Scancode`.
    some(Key.Shift)
  elif scancode == uint32(Scancode.Space): some(Key.Space)
  elif scancode == uint32(Scancode.ControlLeft) or
      scancode == uint32(Scancode.ControlRight):
    # Take either control key, on same reading as shift.
    some(Key.Control)
  elif scancode == uint32(Scancode.Left): some(Key.Left)
  elif scancode == uint32(Scancode.Right): some(Key.Right)
  elif scancode == uint32(Scancode.Up): some(Key.Up)
  elif scancode == uint32(Scancode.Down): some(Key.Down)
  elif scancode == uint32(Scancode.BracketLeft): some(Key.BracketLeft)
  elif scancode == uint32(Scancode.BracketRight): some(Key.BracketRight)
  elif scancode == uint32(Scancode.Minus): some(Key.Minus)
  elif scancode == uint32(Scancode.Equals): some(Key.Plus)
  elif scancode == uint32(Scancode.Return): some(Key.Enter)
  elif scancode == uint32(Scancode.Home): some(Key.Home)
  else: none(Key)


func toPointerButton(button: uint8): Option[PointerButton] =
  ## Name SDL mouse button in shared vocabulary.
  ##   Only numbering is this build's own: SDL counts 1/2/3 left/middle/right, DOM 0/1/2.
  ##   What button means is `interaction`'s.
  if button == uint8(MouseButton.Left): some(PointerButton.Left)
  elif button == uint8(MouseButton.Right): some(PointerButton.Right)
  elif button == uint8(MouseButton.Middle): some(PointerButton.Middle)
  else: none(PointerButton)


func armingFor(button: uint8): Option[MenuArming] =
  ## Say whether mouse button starts construction drag, and how it reaches its menu.
  let named = button.toPointerButton
  if named.isNone: none(MenuArming) else: arming(named.get)


func isPrinted(keycode: uint32, letter: char): bool =
  ## Report whether key event's keycode names `letter`, in either case.
  ##   Shift may raise case of keycode SDL reports; accelerator reads letter alone.
  keycode == uint32(ord(letter.toLowerAscii)) or keycode == uint32(ord(letter.toUpperAscii))


func isMenuRevealedFor(button: uint8): bool =
  ## Say whether click of this mouse button brings selection menu up with it.
  let named = button.toPointerButton
  named.isSome and isMenuRevealedOn(named.get)


proc adoptDragOutcome(
  outcome: DragOutcome;
  panel: var Panel;
  scene: Scene;
  camera: Camera;
  interaction: Interaction;
) =
  ## Pick what released construction drag built, or hand its pair to apply picker.
  ##   For mouse and finger alike, as page's `adoptDragResult` is.
  if outcome.index_created.isSome:
    panel.selection.selectOnly(outcome.index_created.get)
    panel.hideSelectionMenu()
    HISTORY_DESKTOP.recordEdit(scene, camera)
  elif outcome.choice == some(DragChoice.More) and outcome.operands.isSome:
    # Hand pair to apply picker, way out of three operations into other twenty-four.
    #   Both operands selected in drag order (m then n).
    #   Picker opened beside pointer that chose `more…`.
    #     Page's `openApplyPickerOnOperands` opens it same way.
    panel.selection.selectOnly(outcome.operands.get.source)
    panel.selection.toggle(outcome.operands.get.destination)
    panel.showSelectionMenuAt(interaction.cursor)
    panel.openSelectionMenuPicker()


proc toggleUnderFinger(panel: var Panel, handle: int, place: ScreenPosition) =
  ## Add object to selection or drop it, and hang menu beside finger where any is left.
  ##   For long press and for tap, as page's `toggleSelection` does for both.
  panel.pointer_pick = some(PointerPick(handle: handle))
  panel.selection.toggle(handle)
  if panel.selection.len > 0: panel.showSelectionMenuAt(place) else: panel.hideSelectionMenu()


proc hoverNow(
  camera: Camera; scene: Scene; interaction: var Interaction; width_frame, height_frame: int
) =
  ## Pick what stands under cursor now, through last frame's placements with any edit since.
  ##   Picked on spot, not in frame, where press decides whole gesture by what it came down on.
  placeEdited(scene)
  interaction.updateHover(
    scene,
    camera,
    camera.drawExtentFor(height_frame, REACH_SCENE),
    camera.initMatrixViewProjection(float(width_frame) / float(height_frame)),
    width_frame,
    height_frame,
    placements,
  )


proc handleFinger(
  event: Event;
  camera: var Camera;
  panel: var Panel;
  scene: var Scene;
  interaction: var Interaction;
  fingers: var Fingers;
  touch: var SheetTouch;
  is_mouse_held: bool;
  now: float;
  width_frame, height_frame: int;
) =
  ## Fold one event of finger into view, or into sheet that it landed on.
  ##   Each finger stays with what it landed on, as browser captures it.
  ##     So finger from view over drawer still turns view, and one from drawer still scrolls.
  ##   What finger on view asks is `fingers.nim`'s to say, as it is for page.
  ##   Finger that lands while mouse holds button does nothing, for reason that module gives.
  if event.finger.touch_id.touchDevice in
      [cint(TouchDevice.IndirectAbsolute), cint(TouchDevice.IndirectRelative)]: return
  let
    # Tell pen from finger too: each device counts its own from one.
    id = cast[int](event.finger.touch_id * 0x9E3779B97F4A7C15'u64 + event.finger.finger_id)
    place = ScreenPosition(
      x: float(event.finger.x) * float(width_frame), y: float(event.finger.y) * float(height_frame)
    )
    has_selection = panel.selection.len > 0

  case event.kind
  of uint32(EventKind.FingerDown):
    if is_mouse_held: return
    panel.leaveMenu(place)
    if gui.isSheetAt(cfloat(place.x), cfloat(place.y)):
      touch.land(id, place)
      return
    # Take hover from mouse, which finger on sheet leaves it: mouse still lies where it was.
    panel.is_pointer_finger = true
    gui.pressView()  # Leave field, as press on view does for mouse and on page.
    case fingers.land(interaction, id, place)
    of FingerLanding.Lone:
      hoverNow(camera, scene, interaction, width_frame, height_frame)
      fingers.press(interaction, now)
    of FingerLanding.Pair:
      panel.tween_camera.yieldOrHalt(has_selection)
      placeEdited(scene)
      interaction.grip = some(gripFingers(
        camera,
        scene,
        camera.drawExtentFor(height_frame, REACH_SCENE),
        camera.initMatrixViewProjection(float(width_frame) / float(height_frame)),
        width_frame,
        height_frame,
        fingers.pair.get,
        has_selection,
        placements,
        panel.tween_camera.reachAimed(camera),
      ))
    of FingerLanding.Crowd: discard
  of uint32(EventKind.FingerMotion):
    if not fingers.isStanding(id):
      touch.move(id, place)
      return
    let step = fingers.move(interaction, id, place, now)
    if step.motion == FingerMotion.Turning:
      panel.tween_camera.abandon()
      camera.turnFollowing(
        step.before,
        place,
        width_frame,
        height_frame,
        has_selection,
        panel.tween_camera.reachAimed(camera),
      )
  else:
    let is_cancelled = event.kind == uint32(EventKind.FingerCanceled)
    if not fingers.isStanding(id):
      touch.lift(id, is_cancelled)
      return
    case fingers.lift(interaction, id, now, is_cancelled)
    of FingerLifting.Built:
      let outcome = interaction.endDrag(scene, LANGUAGE_WINDOW, now)
      panel.say(outcome.message, now)
      adoptDragOutcome(outcome, panel, scene, camera, interaction)
    of FingerLifting.Tapped:
      interaction.updateCursor(fingers.place_pressed.x, fingers.place_pressed.y)
      hoverNow(camera, scene, interaction, width_frame, height_frame)
      case interaction.tapped(has_selection)
      of FingerTap.Clear:
        panel.selection.clear()
        panel.hideSelectionMenu()
      of FingerTap.Toggle:
        panel.toggleUnderFinger(interaction.index_hover.get, fingers.place_pressed)
      of FingerTap.Nothing: discard
    of FingerLifting.Nothing: discard
    fingers.rest(interaction)  # Last, since drag and tap both read what stands under finger.


proc takeMouse(
  place: ScreenPosition;
  camera: Camera;
  panel: var Panel;
  scene: Scene;
  interaction: var Interaction;
  width_frame, height_frame: int;
): bool =
  ## Give pointer back to mouse at `place`, where finger took it and mouse has not moved since;
  ##     report whether sheet stands under mouse.
  ##   Mouse tells where it is as it moves alone, so its click fell where finger was last.
  if not (panel.is_pointer_finger or gui.isTouched()): return gui.wantsMouse()
  panel.is_pointer_finger = false
  interaction.updateCursor(place.x, place.y)
  result = gui.isSheetAt(cfloat(place.x), cfloat(place.y))
  interaction.is_cursor_away = result
  hoverNow(camera, scene, interaction, width_frame, height_frame)


proc handleEvent(
  event: Event;
  camera: var Camera;
  panel: var Panel;
  scene: var Scene;
  interaction: var Interaction;
  fingers: var Fingers;
  touch: var SheetTouch;
  is_dragging_orbit, is_dragging_pan, is_running: var bool;
  button_dragging: var Option[uint8];
  now: float;
  width_frame, height_frame: int;
) =
  ## Fold one SDL3 event into camera placement, drag state, panel state or run state.
  ##   Mouse is ignored while GUI wants it, so dragging widget never turns view.
  ##   Case runs on raw kind rather than `EventKind`.
  ##     SDL3 sends kinds this binding never mirrored.
  ##     Converting those to sparse enum is undefined.
  ##   `now` is forwarded to drag's derived object, so it animates in.
  case event.kind
  of uint32(EventKind.Quit):
    is_running = false
  of uint32(EventKind.KeyDown):
    if event.key.scancode == uint32(Scancode.Tab):
      # Leave Tab under control, alt and command to system, as page does.
      if (event.key.modifiers and (MODIFIER_CONTROL or MODIFIER_ALT or MODIFIER_COMMAND)) == 0:
        gui.tab(is_back = (event.key.modifiers and MODIFIER_SHIFT) != 0)
      return
    if gui.isPopupOpen() and
        (event.key.modifiers and (MODIFIER_CONTROL or MODIFIER_COMMAND)) == 0:
      gui.key(cast[cint](event.key.keycode), (event.key.modifiers and MODIFIER_ALT) != 0)
    if gui.isTyping(): return
    # Accept control on every platform, and command as well, for macOS.
    #   Control's own press carries modifier it is, and alone it descends, as page's does;
    #   see `Key.Control`.
    let
      is_control_own = event.key.scancode in
        [uint32(Scancode.ControlLeft), uint32(Scancode.ControlRight)]
      modifiers_accelerator =
        if is_control_own: MODIFIER_COMMAND else: MODIFIER_CONTROL or MODIFIER_COMMAND
      is_accelerator = (event.key.modifiers and modifiers_accelerator) != 0
      is_shifted = (event.key.modifiers and MODIFIER_SHIFT) != 0
      # Refuse view keys under alt, as page does: alt belongs to system.
      is_alted = (event.key.modifiers and MODIFIER_ALT) != 0
    if event.key.scancode == uint32(Scancode.Escape):
      # Cancel what is in progress rather than quitting: one thing for each press.
      #   It is first of what stands in `interaction.BackOut`'s order.
      #   Page's `keyboard.ts` asks it too.
      #   Pressing twice to be sure would throw away unsaved scene; quitting is ctrl+Q.
      var standing: set[BackOut]
      if panel.help.is_open: standing.incl BackOut.Help
      if panel.is_menu_top_open: standing.incl BackOut.MenuTop
      if interaction.isGesturing: standing.incl BackOut.Gesture
      if panel.session.isSome: standing.incl BackOut.Edit
      if panel.is_menu_selection_shown: standing.incl BackOut.MenuSelection
      if len(panel.selection) > 0: standing.incl BackOut.Selection
      let shed = backOut(standing)
      if shed.isSome:
        case shed.get
        of BackOut.Help: panel.help.turn(is_open = false, now)
        of BackOut.MenuTop: panel.is_menu_top_open = false
        of BackOut.Gesture:
          if interaction.is_dragging:
            interaction.cancelDrag()
            panel.say($words(NoteCancelled), now)
          interaction.cancelHold()
        of BackOut.Edit: panel.session = none(EditSession)
        of BackOut.MenuSelection: panel.hideSelectionMenu()
        of BackOut.Selection: panel.selection.clear()
    elif is_accelerator and event.key.keycode.isPrinted('s'):
      # Take ctrl+S rather than bare S, by key printed, as undo is below.
      #   S slides view back, and movement key cannot also write PNG.
      # Write once for key held down, as page does.
      if not event.key.is_repeated: panel.is_export_requested = true
    elif is_accelerator and event.key.keycode.isPrinted('a') and not is_shifted and not is_alted:
      askAll()
    elif is_accelerator and event.key.keycode.isPrinted('c') and not is_shifted and not is_alted:
      askCopy()
    elif is_accelerator and event.key.scancode == uint32(Scancode.Q):
      is_running = false
    elif is_accelerator and event.key.keycode.isPrinted('z') and not is_shifted:
      # Read undo and redo by key printed, as page's `e.key` does.
      #   Control with Z is undo on every layout, and QWERTZ prints Z where QWERTY prints Y.
      panel.is_undo_requested = true
    elif is_accelerator and
        (event.key.keycode.isPrinted('y') or (event.key.keycode.isPrinted('z') and is_shifted)):
      panel.is_redo_requested = true
    elif not is_accelerator and not is_alted and event.key.keycode == uint32(ord('/')):
      # Search objects list from anywhere, as page's `/` does (`keyboard.ts`).
      #   Keycode rather than scancode: it names character printed.
      #     That is what reader looks for, as page reads `e.key` for it.
      panel.is_search_focus_wanted = true
    elif gui.isFocused():
      # Leave keys of view to control that Tab reached, as page's canvas does without focus.
      if not is_accelerator: gui.key(cast[cint](event.key.keycode), is_alted)
    elif not is_accelerator and not is_alted and not (is_control_own and isMarked()):
      # Answer keys 3D view binds, what makes canvas reachable without pointer.
      #   Chord that missed every branch above falls through rather than orbiting by
      #   accident.
      #   So does control while text is marked, since it opens `ctrl+c` then.
      let key = keyFor(event.key.scancode)
      if key.isNone: gui.key(cast[cint](event.key.keycode), is_alted = false)
      if key.isSome:
        # Hold key that moves view: `driveHeld` moves camera every frame until release.
        #   Key that acts does so once; auto-repeat is harmless, `holdKey` being
        #   idempotent.
        interaction.holdKey(key.get)
        let action = actionFor(key.get)
        if action.isSome:
          let index_selected = interaction.applyAction(
            camera, scene, action.get, width_frame, height_frame
          )
          if index_selected.isSome:
            # Add rather than replace under shift, as shift-click does.
            if is_shifted: panel.selection.toggle(index_selected.get)
            else: panel.selection.selectOnly(index_selected.get)
            # Show menu, only place keyboard gets at apply, edit, hide and delete.
            panel.showSelectionMenu()
          # Let go of goal standing offer holds; framing itself is `framing.offerAim`'s.
          #   See `interaction.applyAction`.
          if action.get == KeyAction.FrameSelection: panel.tween_camera.release()
          else: panel.tween_camera.abandon()
        else:
          # Abandon tween carrying camera somewhere, since key is moving it.
          panel.tween_camera.abandon()
  of uint32(EventKind.KeyUp):
    let key = keyFor(event.key.scancode)
    if key.isSome: interaction.releaseKey(key.get)
  of uint32(EventKind.WindowFocusLost):
    # Let go of everything held rather than moving camera forever.
    #   Releases for anything held go to whichever window took focus.
    interaction.releaseKeysAll()
    fingers.drop(interaction, now)
    touch = SheetTouch()
  of uint32(EventKind.WindowMouseLeave): panel.is_pointer_outside = true
  of uint32(EventKind.FingerDown), uint32(EventKind.FingerUp), uint32(EventKind.FingerMotion),
      uint32(EventKind.FingerCanceled):
    handleFinger(
      event,
      camera,
      panel,
      scene,
      interaction,
      fingers,
      touch,
      is_mouse_held = is_dragging_orbit or is_dragging_pan or button_dragging.isSome,
      now,
      width_frame,
      height_frame,
    )
  of uint32(EventKind.MouseButtonDown):
    if takeMouse(
      ScreenPosition(x: float(event.button.x), y: float(event.button.y)),
      camera, panel, scene, interaction, width_frame, height_frame,
    ): return
    # Note every press before anything is decided.
    #   Whether it was click is knowable only at release, and both branches can end in
    #   one.
    interaction.beginPress(now)
    # Start operation drag on pickable object; fall back to camera control on empty space.
    let arming = armingFor(event.button.button)
    if arming.isSome and interaction.beginDrag(arming.get, now):
      button_dragging = some(event.button.button)
    elif event.button.button == uint8(MouseButton.Left):
      is_dragging_orbit = true
    elif event.button.button == uint8(MouseButton.Right):
      is_dragging_pan = true
      # Hover reads what press came down on now, and goes off once camera moves.
      interaction.grabPan(
        camera,
        width_frame,
        height_frame,
        panel.selection.len > 0,
        panel.tween_camera.reachAimed(camera),
      )
  of uint32(EventKind.MouseButtonUp):
    let is_shifted = (sdl3.getModState() and MODIFIER_SHIFT) != 0
    if button_dragging == some(event.button.button):
      let outcome = interaction.endDrag(scene, LANGUAGE_WINDOW, now)
      panel.say(outcome.message, now)
      if outcome.index_clicked.isSome:
        # Select what press that never became drag came down on.
        #   Button decides whether menu comes with it; shift decides add or replace;
        #   independent; see `interaction.isMenuRevealedOn`.
        #   Unshifted, on selection standing with menu dismissed, click only brings menu
        #   back; see `isRevealingWithoutPicking`.
        if isMenuRevealedFor(event.button.button) and not is_shifted and
            isRevealingWithoutPicking(panel.selection.len > 0, panel.is_menu_selection_shown):
          panel.showSelectionMenuAt(interaction.cursor)
        else:
          if is_shifted: panel.selection.toggle(outcome.index_clicked.get)
          else: panel.selection.selectOnly(outcome.index_clicked.get)
          # Note pick for camera: what was clicked stays under pointer as view comes in.
          panel.pointer_pick =
            some(PointerPick(handle: outcome.index_clicked.get))
          if isMenuRevealedFor(event.button.button):
            panel.showSelectionMenuAt(interaction.cursor)
          else: panel.hideSelectionMenu()
      else: adoptDragOutcome(outcome, panel, scene, camera, interaction)
      button_dragging = none(uint8)
    elif event.button.button.toPointerButton.isSome and interaction.isClick(now):
      # Resolve plain click that began no drag.
      #   Landed on empty space, or on one thing that is empty space, plane at horizon.
      #     `beginDrag` refuses that plane so press could still become orbit.
      #   Clicking selects it, only way pointer can; both buttons, on same rule as branch
      #   above.
      if interaction.is_hover_backdrop and interaction.index_hover.isSome:
        let handle = interaction.index_hover.get
        if isMenuRevealedFor(event.button.button) and not is_shifted and
            isRevealingWithoutPicking(panel.selection.len > 0, panel.is_menu_selection_shown):
          panel.showSelectionMenuAt(interaction.cursor)
        else:
          if is_shifted: panel.selection.toggle(handle)
          else: panel.selection.selectOnly(handle)
          panel.pointer_pick = some(PointerPick(handle: handle))
          if isMenuRevealedFor(event.button.button):
            panel.showSelectionMenuAt(interaction.cursor)
          else: panel.hideSelectionMenu()
      elif event.button.button == uint8(MouseButton.Left) and not is_shifted:
        # Clear selection, mirroring browser; shift means "keep what I have".
        panel.selection.clear()
        panel.hideSelectionMenu()
    if event.button.button == uint8(MouseButton.Left): is_dragging_orbit = false
    if event.button.button == uint8(MouseButton.Right): is_dragging_pan = false
  of uint32(EventKind.MouseWheel):
    # Menu scrolls nothing, so wheel over it zooms view as over view itself.
    #   Sibling of page's `sumWheel` in `pointer.ts`; change both together.
    if takeMouse(
      ScreenPosition(x: float(event.wheel.mouse_x), y: float(event.wheel.mouse_y)),
      camera, panel, scene, interaction, width_frame, height_frame,
    ) and not panel.is_menu_selection_hovered: return
    # Free flight's zoom lands pivot on what cursor is over; see `yieldOrHalt`.
    panel.tween_camera.yieldOrHalt(panel.selection.len > 0)
    # Zoom toward whatever cursor is over; see `interaction.dollyAtCursor`.
    #   Frame's size is passed because sight ray needs it before frame reports it again.
    #   Pick reads last frame's placements, as hover does, with any edit since placed first.
    #   Each of SDL's turns counts pixels that browser gives page for it, by core's rule.
    #     Sibling of page's `bridge.nimNotchesWheel`.
    placeEdited(scene)
    interaction.dollyAtCursor(
      camera,
      scene,
      factorWheel(float(event.wheel.y) * notchesTurn()),
      camera.drawExtentFor(height_frame, REACH_SCENE),
      camera.initMatrixViewProjection(float(width_frame) / float(height_frame)),
      width_frame,
      height_frame,
      panel.selection.len > 0,
      placements,
    )
  of uint32(EventKind.MouseMotion):
    interaction.updateCursor(float(event.motion.x), float(event.motion.y))
    panel.is_pointer_outside = false
    panel.is_pointer_finger = false
    if is_dragging_orbit or is_dragging_pan:
      # Say camera is moving now, which hover rule asks; see `updateHover`.
      interaction.is_dragging_camera = true
    if is_dragging_orbit:
      panel.tween_camera.abandon()
      # Hold what is under pointer, as page does.
      #   Free flight holds sky, and selection point on sphere about pivot.
      #   See `interaction.turnFollowing`.
      camera.turnFollowing(
        ScreenPosition(
          x: float(event.motion.x - event.motion.xrel),
          y: float(event.motion.y - event.motion.yrel),
        ),
        ScreenPosition(x: float(event.motion.x), y: float(event.motion.y)),
        width_frame,
        height_frame,
        panel.selection.len > 0,
        panel.tween_camera.reachAimed(camera),
      )
    if is_dragging_pan:
      # Free flight's pan places pivot itself; see `yieldOrHalt`.
      panel.tween_camera.yieldOrHalt(panel.selection.len > 0)
      # Pass where pointer was and is, rather than how far it moved.
      #   Pan carries point it grabbed between both ends of step; see
      #   `interaction.panAcross`.
      camera.panAcross(
        ScreenPosition(
          x: float(event.motion.x - event.motion.xrel),
          y: float(event.motion.y - event.motion.yrel),
        ),
        ScreenPosition(x: float(event.motion.x), y: float(event.motion.y)),
        width_frame,
        height_frame,
        panel.selection.len > 0,
        interaction.depth_pan,
        interaction.pointPanNow(camera),
        panel.tween_camera.reachAimed(camera),
      )
  else: discard



#[ Run Modes ]#

proc reportTimings(milliseconds: var openArray[float32]) =
  ## Print frame-time statistics over completed `--timings` run.
  ##   Mean and deviation hide stutter percentile catches.
  ##     Rare slow frame among fast ones reports fine mean, so tail past `p95` answers "does
  ##     this stutter".
  let count = len(milliseconds)
  var total = 0.0
  for value in milliseconds: total += float(value)
  let mean = total / float(count)

  var variance = 0.0
  for value in milliseconds: variance += (float(value) - mean) * (float(value) - mean)
  let deviation = sqrt(variance / float(count))

  sort(milliseconds)

  template atPercentile(fraction: float): float32 =
    ## Read sorted frame time `fraction` of way through, clamped to last.
    milliseconds[min(count-1, int(fraction*float(count)))]

  let (p50, p90, p95, p99) =
    (atPercentile(0.50), atPercentile(0.90), atPercentile(0.95), atPercentile(0.99))

  echo &"Frame time over {count} frames, milliseconds (fps in parentheses):"
  echo &"  mean {mean:.3f} ({1000.0/mean:.1f})  stddev {deviation:.3f}"
  echo &"  min {milliseconds[0]:.3f}  p50 {p50:.3f} ({1000.0/float(p50):.1f})  " &
      &"p90 {p90:.3f} ({1000.0/float(p90):.1f})"
  echo &"  p95 {p95:.3f} ({1000.0/float(p95):.1f})  p99 {p99:.3f} ({1000.0/float(p99):.1f})  " &
      &"max {milliseconds[^1]:.3f} ({1000.0/float(milliseconds[^1]):.1f})"


proc reportStages() =
  ## Print what each stage took over frames that tally keeps, for `--timings` run.
  ##   Stage that never ran has no row, and measure that this build cannot count has no figure.
  proc cell(amount: Option[float], digits: int): string =
    ## Write one figure, or dash where there is none.
    if amount.isNone: "-" else: formatFloat(amount.get, ffDecimal, digits)

  echo &"Stages of frame over last {TALLY_FRAME.len(Unit.Frame)} frames, each frame's mean " &
      "but for median and longest:"
  echo &"""  {"stage":<16}{"ms":>9}{"median":>9}{"longest":>9}{"copies":>12}{"KiB copied":>12}"""
  for stage in Stage:
    let ms = TALLY_FRAME.mean(Unit.Frame, stage, Measure.Time, as_ran = true)
    if ms.isNone: continue
    let
      median = TALLY_FRAME.median(Unit.Frame, stage, Measure.Time, as_ran = true)
      longest = TALLY_FRAME.most(Unit.Frame, stage, Measure.Time)
      copies = TALLY_FRAME.mean(Unit.Frame, stage, Measure.Copies, as_ran = true)
      bytes = TALLY_FRAME.mean(Unit.Frame, stage, Measure.BytesCopied, as_ran = true)
      name = repeat("  ", stage.depth) & ($stage).toLowerAscii
      kibibytes = bytes.map(proc(amount: float): float = amount / 1024.0)
    echo &"  {name:<16}{cell(ms, 3):>9}{cell(median, 3):>9}{cell(longest, 3):>9}" &
        &"{cell(copies, 1):>12}{cell(kibibytes, 1):>12}"
  let slowest = TALLY_FRAME.slowest(Unit.Frame)
  if slowest.isSome:
    let rest = slowest.get.rest(Measure.Time)
    echo &"  Slowest frame {cell(slowest.get.whole[Measure.Time], 3)} ms, " &
        &"{cell(rest, 3)} of it in no stage."


const FRAME_RELEASE_MORE = 9
  ## Let `--drive-drag` go on `more…` at this frame, and read what opened as frame lays out.
  ##   Read then: later frames carry menu with its object while camera eases onto pair.


proc driveDrag(
  scene: Scene;
  interaction: Interaction;
  camera: Camera;
  width, height, count_drawn: int;
  scale: DrawExtent;
) =
  ## Drive right-button construction drag from first object onto second and out onto `more…`.
  ##   One step per frame, so headless run shows choice menu open and where its way out
  ##   lands; for `--drive-drag`.
  ##   Every step is posted to SDL's queue rather than handed to `handleEvent`.
  ##     Point is exercising wiring between two, and one bug survived test calling
  ##     handler straight.
  ##   Positions come from same `anchorFor`/`projectToScreen` pair overlay draws through.
  ##     So cursor lands where object was drawn.
  ##   Not reproducible frame for frame: real loop on real clock.
  ##     So every seed's birth animation stands wherever wall time put it.
  ##     Look at capture; do not byte-compare.
  const
    (frame_reach_source, frame_press, frame_reach_target) = (2, 3, 4)
    (frame_reach_more, frame_release) = (FRAME_RELEASE_MORE - 1, FRAME_RELEASE_MORE)
      #  Reach `more…` wedge two frames past menu opening, then let go on it.
      #    Shorter runs still capture open menu.
  if count_drawn == frame_reach_more or count_drawn == frame_release:
    # Aim at wedge itself, from same `anchorWedge` that drew it.
    #   Never pixel guessed from compass.
    let at = anchorWedge(interaction.menu.get(interaction.cursor), DragChoice.More)
    var reach = Event(kind: uint32(EventKind.MouseMotion))
    reach.motion.x = cfloat(at.x)
    reach.motion.y = cfloat(at.y)
    postEvent(reach)
    if count_drawn == frame_release:
      var release = Event(kind: uint32(EventKind.MouseButtonUp))
      release.button.button = uint8(MouseButton.Right)
      postEvent(release)
    return
  if count_drawn notin [frame_reach_source, frame_press, frame_reach_target]: return
  let handle = if count_drawn == frame_reach_target: 1 else: 0
  if not scene.isAlive(handle): return
  let anchor = anchorFor(scene[handle].geometry, scene[handle].anchorOverride, scale)
  if anchor.isNone: return
  let screen = projectToScreen(
    camera.initMatrixViewProjection(width / height), width, height, anchor.get
  )
  if not screen.isInFront: return

  var event = Event(kind: uint32(EventKind.MouseMotion))
  event.motion.x = cfloat(screen.x)
  event.motion.y = cfloat(screen.y)
  postEvent(event)
  if count_drawn == frame_press:
    var press = Event(kind: uint32(EventKind.MouseButtonDown))
    press.button.button = uint8(MouseButton.Right)
    postEvent(press)


func stepKey(scancode: Scancode, keycode: uint32, is_down = true): KeyStep =
  ## Name one scripted press or release.
  KeyStep(pressed: some((scancode: scancode, keycode: keycode)), is_down: is_down)


func stepHold(): KeyStep = KeyStep(pressed: none((Scancode, uint32)), is_down: false)
  ## Let frame pass with whatever is held still held, so hold covers real frames.


const  #  Name keycodes that scripted key runs send.
  KEYCODE_RIGHT = 1073741903'u32
  KEYCODE_UP = 1073741906'u32
  KEYCODE_CONTROL = 1073742048'u32
  KEYCODE_SHIFT = 1073742049'u32
  KEYCODE_ALT = 1073742050'u32
  KEYCODE_F4 = 1073741885'u32
    ## Name SDL's keycodes for keys that script sends and no letter names.
    ##   See `driveKeys` on why synthesised event needs one.

const KEYS_DRIVEN = [
  # Walk focus on twice and select what it lands on.
  stepKey(Scancode.BracketRight, uint32(ord(']'))),
  stepKey(Scancode.BracketRight, uint32(ord(']')), is_down = false),
  stepKey(Scancode.BracketRight, uint32(ord(']'))),
  stepKey(Scancode.BracketRight, uint32(ord(']')), is_down = false),
  stepKey(Scancode.Return, 13'u32),  # Return is ASCII carriage return.
  stepKey(Scancode.Return, 13'u32, is_down = false),
  # Hold W four frames and let go.
  #   Middle frames prove movement runs while key is down, release proves key-up wiring exists.
  #   Handler called directly would prove neither.
  stepKey(Scancode.W, uint32(ord('w'))),
  stepHold(), stepHold(), stepHold(),
  stepKey(Scancode.W, uint32(ord('w')), is_down = false),
  stepHold(),  # Nothing held: pivot must stand still across this frame.
  # Hold shift and W together, which must cover `FACTOR_HASTE` times ground.
  stepKey(Scancode.ShiftLeft, KEYCODE_SHIFT),
  stepKey(Scancode.W, uint32(ord('w'))),
  stepHold(), stepHold(), stepHold(),
  stepKey(Scancode.W, uint32(ord('w')), is_down = false),
  stepKey(Scancode.ShiftLeft, KEYCODE_SHIFT, is_down = false),
  # Orbit and dolly, each held frame, so both reach camera too.
  stepKey(Scancode.Right, KEYCODE_RIGHT), stepHold(),
  stepKey(Scancode.Right, KEYCODE_RIGHT, is_down = false),
  stepKey(Scancode.Equals, uint32(ord('='))), stepHold(),
  stepKey(Scancode.Equals, uint32(ord('=')), is_down = false),
  # Tab is ASCII horizontal tab: first lands on 3D view, and next on first control.
  stepKey(Scancode.Tab, 9'u32), stepKey(Scancode.Tab, 9'u32, is_down = false),
  stepKey(Scancode.Tab, 9'u32),
]  ## Schedule one keyboard step per frame for `--drive-keys`.
  ##   Walk focus, select, hold movement key, hold it hastened, orbit and dolly.
  ##   Touches every kind of binding, so one run says whether Dear ImGui's navigation has
  ##   swallowed lot.
  ##   Trailing Tab is opposite check: no control holds keyboard before it, and one does after.
  ##     That makes panels reachable.


proc pushKey(
  window: Window; scancode: Scancode; keycode: uint32; modifiers: uint16; is_down: bool;
  is_repeated = false
) =
  ## Post one key event onto SDL's queue, as reader's keyboard sends it to window.
  ##   Names window, as real key does.
  ##     Dear ImGui's SDL3 backend drops key naming none.
  ##     So scripted key would reach view and never panel.
  var event = Event(kind: uint32(if is_down: EventKind.KeyDown else: EventKind.KeyUp))
  event.key.window_id = sdl3.windowId(window)
  event.key.scancode = uint32(scancode)
  event.key.keycode = keycode
  event.key.is_down = is_down
  event.key.is_repeated = is_repeated
  event.key.modifiers = modifiers
  postEvent(event)


var PLACE_PUSHED: array[2, cfloat]
  ## Hold where last scripted motion left pointer, in units of SDL; next one says how far it goes.
  ##   Mutable, since system knows that of mouse, and queue takes event as it is told.

proc pushPointer(window: Window; x, y: cfloat) =
  ## Post one motion of pointer onto SDL's queue, as system posts it.
  ##   Units of SDL are read off window here, and not asked of `screen`, so each run that moves
  ##     pointer at another scale holds `takeEvent` to them.
  var
    width, height: cint
    reach = Event(kind: uint32(EventKind.MouseMotion))
  window.getWindowSize(addr width, addr height)
  reach.motion.window_id = sdl3.windowId(window)
  reach.motion.x = x * (cfloat(width) / gui.viewportWidth())
  reach.motion.y = y * (cfloat(height) / gui.viewportHeight())
  reach.motion.xrel = reach.motion.x - PLACE_PUSHED[0]
  reach.motion.yrel = reach.motion.y - PLACE_PUSHED[1]
  PLACE_PUSHED = [reach.motion.x, reach.motion.y]
  sdl3.pushEvent(addr reach)


proc driveKeys(window: Window; count_drawn: int; is_keyed_before_tab: var bool) =
  ## Push one scripted keyboard step per frame onto SDL's queue, for `--drive-keys`.
  ##   Posted to queue rather than handed to `handleEvent`, for reason `driveDrag` gives.
  ##   Records whether widget held keys as trailing Tab goes out (`is_keyed_before_tab`).
  const frame_first = 3  # Past startup, so first frame's layout has settled.
  let step = count_drawn - frame_first
  if step notin 0..<len(KEYS_DRIVEN): return
  if step == len(KEYS_DRIVEN) - 1: is_keyed_before_tab = gui.isFocused()
  let scripted = KEYS_DRIVEN[step]
  if scripted.pressed.isNone: return
  # Fill keycode, which Dear ImGui's backend reads rather than scancode.
  #   Event without one is invisible to it, and Tab above is aimed at exactly that.
  let pressed = scripted.pressed.get
  pushKey(window, pressed.scancode, pressed.keycode, 0, scripted.is_down)


const TEXT_SEARCH_DRIVEN = "ground"
  ## Spell label `--drive-search` types, which opening scene holds once and no kind word holds.


proc typeText(window: Window, text: cstring) =
  ## Post text onto SDL's queue, as reader's keyboard types it into field.
  ##   Stamped with this window, since Dear ImGui's backend drops event naming none of its own.
  var event = Event(kind: uint32(EventKind.TextInput))
  event.text.window_id = sdl3.windowId(window)
  event.text.text = text
  postEvent(event)


proc typeKeyed(window: Window, text: cstring) =
  ## Write text by key that goes down before it and up after it, as hand does.
  ##   Key of letter does things of its own: it takes words beside pointer away.
  ##   Names no place of key, since field reads text alone and view hears no key meanwhile.
  let keycode = if text.len == 1: uint32(ord(text[0])) else: 0'u32
  pushKey(window, default(Scancode), keycode, 0, is_down = true)
  window.typeText(text)
  pushKey(window, default(Scancode), keycode, 0, is_down = false)


proc driveSearch(window: Window, panel: var Panel, scene: Scene, count_drawn: int) =
  ## Pick object search will not match, press `/`, then type label, one step per frame,
  ##   for `--drive-search`.
  ##   Pick is made through panel rather than by click: claim is that search keeps it listed.
  ##     `--drive-select` holds clicks.
  ##   Keys posted to queue rather than handed to `handleEvent`, for reason `driveDrag` gives.
  ##   Typed as text event, which is what Dear ImGui reads into focused field.
  ##   Frame between `/` and text lets field take keyboard `/` handed it.
  const frame_first = 3  # Past startup, so first frame's layout has settled.
  if count_drawn == frame_first - 1:
    var handles: array[OBJECTS_MAX, int]
    for position in 0..<scene.handlesCreated(handles):
      if TEXT_SEARCH_DRIVEN notin scene[handles[position]].label.toText.toLowerAscii:
        panel.selection.selectOnly(handles[position])
        return
  case count_drawn - frame_first
  of 0, 1:
    pushKey(window, Scancode.Slash, uint32(ord('/')), 0, is_down = count_drawn == frame_first)
  of 3: window.typeText(TEXT_SEARCH_DRIVEN)
  else: discard


const  #  Fix place, radius and label of object `--drive-edit` edits.
  PLACE_EDIT_DRIVEN = Position(x: 698390.5003793767, y: -953804.3278982069, z: -2043454.9154813075)
    ## Place `--drive-edit` edits: two million units out, as demo's HD 222237 b stands.
    ##   `float32` steps eighth of unit there.
  RADIUS_EDIT_DRIVEN = 4.2635e-5  ## Give it radius demo's earth carries; `float32` rounds it.
  LABEL_EDIT_DRIVEN = "far"  ## Spell label it carries, for verdict to find it by.


proc driveEdit(panel: var Panel, scene: var Scene, camera: Camera, count_drawn: int, now: float) =
  ## Add object far out, open edit on it, and save it unchanged frames later, for `--drive-edit`.
  ##   Opened and saved through panel's own `beginSession` and `saveSession`, as row's buttons do.
  ##     Headless run has no pointer to press them with.
  ##     `--drive-search` likewise has none for its pick.
  ##   Frames between lay session's coefficient grid out, every widget bound to staged value.
  const (frame_open, frame_save) = (3, 8)  # Past startup, so first frame's layout has settled.
  if count_drawn == frame_open:
    let handle = scene.addObject(
      PLACE_EDIT_DRIVEN.toMultivector,
      LABEL_EDIT_DRIVEN,
      Ink.Rose,
      now,
      radius = RADIUS_EDIT_DRIVEN,
    )
    beginSession(panel, scene, some(handle))
  elif count_drawn == frame_save and panel.session.isSome:
    saveSession(panel, scene, camera, HISTORY_DESKTOP, now)


proc driveSelect(
  window: Window; scene: Scene; camera: Camera; width, height, count_drawn: int; scale: DrawExtent
) =
  ## Drive click, then two shift-clicks, on first three objects, then drag off menu's object.
  ##   Headless run then shows floating selection menu at each size; for `--drive-select`.
  ##     Run proves menu does not swallow next drag.
  ##   Clicks with button that reveals menu, read from `isMenuRevealedOn`.
  ##     Script clicking other button would screenshot empty screen.
  ##   Which state is captured is `--frames`' to choose.
  ##     Menu over one object by frame 5, two by 7, three by 9, drag resolved by 13.
  ##     One frame later than each step.
  ##       Dear ImGui hides auto-sized window for frame it measures it in.
  ##   Split across two frames per gesture: hover is recomputed inside `renderFrame`.
  ##     So press in same drain as its motion reads previous frame's pick.
  ##   Shift is set through `sdl3.setModState`: pushed event never reaches state
  ##   `getModState` reads.
  ##   Motion names this window, so Dear ImGui reads pointer over menu, and menu can swallow;
  ##   see `MouseMotionEvent`.
  ##   Shares `driveDrag`'s warning: look at capture; do not byte-compare.
  const
    frame_first = 2  # Past startup, so first frame's layout has settled.
    steps_click = 6  # Three clicks, each frame to reach and frame to press.
    lut_handle_by_step = [0, 0, 1, 1, 2, 2, 2, 2, 0, 0]
      #  Name which object each step aims at.
      #    Three clicks on 0, 1 and 2, then drag from 2 (one menu follows) onto 0.
  let step = count_drawn - frame_first
  if step notin 0..<len(lut_handle_by_step): return
  let
    handle = lut_handle_by_step[step]
    is_acting = (step mod 2) == 1
  if not scene.isAlive(handle): return
  let anchor = anchorFor(scene[handle].geometry, scene[handle].anchorOverride, scale)
  if anchor.isNone: return
  let screen = projectToScreen(
    camera.initMatrixViewProjection(width / height), width, height, anchor.get
  )
  if not screen.isInFront: return

  if not is_acting:
    var reach = Event(kind: uint32(EventKind.MouseMotion))
    reach.motion.window_id = sdl3.windowId(window)
    reach.motion.x = cfloat(screen.x)
    reach.motion.y = cfloat(screen.y)
    postEvent(reach)
    return
  # Pick alone on first click; two after it add, which is what shift means.
  sdl3.setModState(if handle == 0 and step == 1: 0'u16 else: MODIFIER_SHIFT)
  var event = Event(
    kind:
      if step < steps_click or step == steps_click + 1:
        uint32(EventKind.MouseButtonDown)
      else: uint32(EventKind.MouseButtonUp)
  )
  event.button.button =
    if isMenuRevealedOn(PointerButton.Right): uint8(MouseButton.Right)
    else: uint8(MouseButton.Left)
  postEvent(event)
  # Post click as press and release in one drain.
  #   Drag's two halves are frames apart, so cursor really travels between them.
  if step < steps_click:
    var release = Event(kind: uint32(EventKind.MouseButtonUp))
    release.button.button = event.button.button  # Button that pressed is one that lifts.
    postEvent(release)


const  #  Fix label, notches and inset that `--drive-wheel` uses.
  LABEL_WHEEL_DRIVEN = "b"  ## Spell label of object `--drive-wheel` picks, as `wheel.ts` does.
  NOTCHES_WHEEL_DRIVEN = 3  ## Count notches `--drive-wheel` turns over menu, as page's drive does.
  PIXELS_INSIDE_MENU = 12.0'f32
    ## Aim this far inside menu's top-left corner, past its border and onto its first button.


proc driveWheel(
  drive: var WheelDrive;
  window: Window;
  scene: Scene;
  camera: Camera;
  panel: Panel;
  width, height, count_drawn: int;
  scale: DrawExtent;
) =
  ## Pick object `b` with button that reveals menu, then turn wheel over menu,
  ##   for `--drive-wheel`.
  ##   Menu scrolls nothing, so wheel there should zoom view about pick, as on page.
  ##   Waits on pick's ease itself rather than frame count.
  ##     Menu rides object while ease carries it.
  ##     So pointer sent early could land beside menu.
  ##   Posted to SDL's queue, split across frames, for reasons `driveDrag` and `driveSelect` give.
  ##     Same warning about byte-comparing holds.
  ##   Pointer events name this window, since Dear ImGui must read pointer over menu as it
  ##     would; see `MouseMotionEvent`.
  const frame_first = 2  # Past startup, so first frame's layout has settled.
  if count_drawn == frame_first:
    var handles: array[OBJECTS_MAX, int]
    for position in 0..<scene.handlesCreated(handles):
      if scene[handles[position]].label.toText == LABEL_WHEEL_DRIVEN:
        drive.handle = some(handles[position])
  if drive.handle.isNone: return
  let handle = drive.handle.get

  # Reach object, then click it, frame each, so press reads hover that motion moved.
  if count_drawn <= frame_first + 1:
    let anchor = anchorFor(scene[handle].geometry, scene[handle].anchorOverride, scale)
    if anchor.isNone: return
    let screen = projectToScreen(
      camera.initMatrixViewProjection(width / height), width, height, anchor.get
    )
    if count_drawn == frame_first:
      var reach = Event(kind: uint32(EventKind.MouseMotion))
      reach.motion.window_id = sdl3.windowId(window)
      reach.motion.x = cfloat(screen.x)
      reach.motion.y = cfloat(screen.y)
      postEvent(reach)
      return
    var press = Event(kind: uint32(EventKind.MouseButtonDown))
    press.button.button =
      if isMenuRevealedOn(PointerButton.Right): uint8(MouseButton.Right)
      else: uint8(MouseButton.Left)
    postEvent(press)
    var release = Event(kind: uint32(EventKind.MouseButtonUp))
    release.button.button = press.button.button
    postEvent(release)
    return

  # Reach menu once pick's ease has run, where menu then stays.
  #   Menu hangs from its top-left corner, since pointer placed it; see `layoutSelectionMenu`.
  if drive.frame_menu.isNone:
    if not panel.tween_camera.is_arrived: drive.is_eased = true
    if not (drive.is_eased and panel.tween_camera.is_arrived and panel.is_menu_selection_shown):
      return
    drive.frame_menu = some(count_drawn)
    var reach = Event(kind: uint32(EventKind.MouseMotion))
    reach.motion.window_id = sdl3.windowId(window)
    reach.motion.x = panel.box_menu_selection[0] + PIXELS_INSIDE_MENU
    reach.motion.y = panel.box_menu_selection[1] + PIXELS_INSIDE_MENU
    postEvent(reach)
    return

  # Turn wheel frame after pointer arrived, once Dear ImGui has read pointer there.
  if count_drawn != drive.frame_menu.get + 2: return
  drive.camera_before = camera
  drive.is_over_menu = gui.wantsMouse() and panel.is_menu_selection_hovered
  for _ in 1..NOTCHES_WHEEL_DRIVEN:
    var notch = Event(kind: uint32(EventKind.MouseWheel))
    notch.wheel.window_id = sdl3.windowId(window)
    notch.wheel.y = 1.0  # Away from user, which zooms in.
    postEvent(notch)


proc driveBulk(
  drive: var BulkDrive; panel: var Panel; scene: var Scene; camera: var Camera; count_drawn: int;
  now: float
) =
  ## Pick first two objects, hide both from menu and undo once, then delete both and undo
  ##   once, for `--drive-bulk`.
  ##   Through panel's own `hideSelected` and `deleteSelected`, as menu's buttons call them.
  ##     Headless run has no pointer to press them with, as `--drive-edit` has none.
  ##   One act for each frame, read next frame, once its layout has run.
  const frame_first = 3  # Past startup, so first frame's layout has settled.
  let step = count_drawn - frame_first
  if step == 0:
    var handles: array[OBJECTS_MAX, int]
    if scene.handlesCreated(handles) < 2: return
    drive.picked = some([handles[0], handles[1]])
  if drive.picked.isNone: return
  let picked = drive.picked.get
  case step
  of 0, 2:
    if step == 2:
      for position, handle in picked: drive.shown_undone[position] = scene.isVisible(handle)
    panel.selection.selectOnly(picked[0])
    panel.selection.toggle(picked[1])
    panel.showSelectionMenu()
    if step == 0: panel.hideSelected(scene, camera, HISTORY_DESKTOP, now)
    else: panel.deleteSelected(scene, camera, HISTORY_DESKTOP, now)
  of 1:
    for position, handle in picked: drive.shown_hidden[position] = scene.isVisible(handle)
    discard panel.stepHistory(scene, camera, HISTORY_DESKTOP, is_undo = true)
  of 3:
    for position, handle in picked: drive.alive_deleted[position] = scene.isAlive(handle)
    discard panel.stepHistory(scene, camera, HISTORY_DESKTOP, is_undo = true)
  of 4:
    for position, handle in picked: drive.alive_undone[position] = scene.isAlive(handle)
  else: discard


const  #  Fix what `--drive-fields` types.
  RADII_FIELDS_DRIVEN = [0.0, -5.0, 1.0e12]  ## Give sizes past what edit form takes.
  NUMBERS_FIELDS_DRIVEN = [1.0e300, Inf]
    ## Give coefficients past what scene holds; field refuses `1e999`, so second skips field.

proc driveFields(
  drive: var FieldsDrive; panel: var Panel; scene: var Scene; camera: var Camera; count_drawn: int;
  now: float
) =
  ## Feed view section's field of view and distance values past their bounds, then size field
  ##   of edit form, for `--drive-fields`.
  ##   Then each of `NUMBERS_FIELDS_DRIVEN` into each coefficient of motor and of object.
  ##   Through panel's own `commitFieldOfView`, `commitDistance` and `commitMotor`, as fields
  ##   call them.
  ##     Headless run types into no Dear ImGui field, as `--drive-edit` presses no button.
  ##   Entry left empty never reaches either, since Dear ImGui keeps value field held.
  ##   Size is written into session, as Dear ImGui writes typed one, and read frame later.
  ##     So frame's own layout holds it, and save then takes what layout left.
  ##   Puts camera and object back, for what run draws after.
  const frame_first = 3  # Past startup, so first frame's layout has settled.
  let step = count_drawn - frame_first
  if step in 1 .. len(RADII_FIELDS_DRIVEN) + 2:
    if step - 2 in RADII_FIELDS_DRIVEN.low..RADII_FIELDS_DRIVEN.high:
      drive.radii[step-2] = panel.session.get.radius
    if step - 1 in RADII_FIELDS_DRIVEN.low..RADII_FIELDS_DRIVEN.high:
      panel.session.get.radius = RADII_FIELDS_DRIVEN[step-1]
    elif step == len(RADII_FIELDS_DRIVEN) + 1:
      panel.session.get.radius = 0.0
    else:
      let handle = panel.session.get.handle.get
      panel.saveSession(scene, camera, HISTORY_DESKTOP, now)
      drive.radius_saved = some(scene.radiusAt(handle))
      discard panel.stepHistory(scene, camera, HISTORY_DESKTOP, is_undo = true)
    return
  if step != 0: return
  for handle, _ in scene.pairs:
    panel.beginSession(scene, some(handle))
    break
  let camera_before = camera
  commitFieldOfView(camera, 200.0)
  drive.degrees_wide = camera.degrees_field_of_view
  commitFieldOfView(camera, 1.0)
  drive.degrees_narrow = camera.degrees_field_of_view
  panel.commitDistance(camera, 0.0)
  drive.distance_zero = camera.distance
  panel.commitDistance(camera, -5.0)
  drive.distance_below = camera.distance
  panel.commitDistance(camera, 1.0e12)
  drive.distance_past = camera.distance
  for number in NUMBERS_FIELDS_DRIVEN:
    for b in Basis:
      camera = camera_before
      panel.commitMotor(camera, b, number)
      discard camera.moveOriginView
      let turned = max(abs(norm(camera.frame.forward) - 1.0), abs(norm(camera.frame.axis_up) - 1.0))
      if turned < 1.0e-9: inc drive.count_motor_held
      let (handle, session) = (panel.session.get.handle.get, panel.session)
      panel.session.get.coefficients[b] = number
      panel.saveSession(scene, camera, HISTORY_DESKTOP, now)
      let
        geometry = scene.geometryAt(handle)
        is_held =
          if number.classify == fcInf: not geometry.isFinite and geometry.classify.isNone
          else:
            geometry.isFinite and
              (geometry.classify.isNone or
               geometry.coefficientLargest in COEFFICIENT_LEAST..COEFFICIENT_MOST)
      if is_held: inc drive.count_object_held
      discard panel.stepHistory(scene, camera, HISTORY_DESKTOP, is_undo = true)
      panel.session = session
  camera = camera_before
  drive.is_run = true


const  #  Fix frames that `--drive-hover` holds and waits.
  FRAMES_HELD_HOVER = 12
    ## Hold arrow key `--drive-hover` holds this many frames, reading hover in each.
  FRAMES_EASE_HOVER = 240
    ## Wait at most this many frames for pick's ease to arrive: two seconds of scripted clock.
  INSET_HOVER = 20.0  ## Stand corner of menu this far up and left of pointer, in pixels.

proc driveHover(
  drive: var HoverDrive;
  window: Window;
  panel: var Panel;
  interaction: Interaction;
  count_drawn: int;
) =
  ## Place pointer at middle of view, pick by keyboard, hold right arrow, then let go,
  ##   for `--drive-hover`.
  ##   Keyboard pick carries its object to middle, under pointer that never moves.
  ##     So hover must follow ease there.
  ##   Held arrow then orbits about pick, which stays under pointer.
  ##     So hover must drop for whole move and come back once it ends, as page's does.
  ##   Reads in each frame what frame before it picked, once its layout has run.
  ##   Pointer event names this window, so Dear ImGui reads pointer where view does.
  ##   Then menu of picks opens and shuts over pointer, and pointer leaves window.
  ##     View stands behind menu too, so pick there would find what menu covers.
  const
    frame_first = 2  # Past startup, so first frame's layout has settled.
    (middle_x, middle_y) = (cfloat(PIXELS_WIDTH div 2), cfloat(PIXELS_HEIGHT div 2))
  let step = count_drawn - frame_first
  case step
  of 0:
    window.pushPointer(middle_x, middle_y)
    return
  of 1, 2: pushKey(window, Scancode.BracketRight, uint32(ord(']')), 0, is_down = step == 1)
  of 3, 4: pushKey(window, Scancode.Return, 13'u32, 0, is_down = step == 3)  # Carriage return.
  else: discard
  if step <= 4: return

  # Hold arrow once pick's ease has arrived, reading what hover settled on first.
  if drive.frame_held.isNone:
    if not panel.tween_camera.is_arrived: drive.is_eased = true
    if step > FRAMES_EASE_HOVER: return
    if not (drive.is_eased and panel.tween_camera.is_arrived and len(panel.selection) == 1):
      return
    drive.picked = some(panel.selection.at(0))
    drive.hovered_eased = interaction.index_hover
    drive.outlines_eased = panel.count_outlines_hover
    drive.frame_held = some(count_drawn)
    pushKey(window, Scancode.Right, KEYCODE_RIGHT, 0, is_down = true)
    return
  let held = count_drawn - drive.frame_held.get
  if held in 1..FRAMES_HELD_HOVER and interaction.index_hover.isSome: inc drive.frames_lit
  if held == FRAMES_HELD_HOVER: pushKey(window, Scancode.Right, KEYCODE_RIGHT, 0, is_down = false)
  # Read hover three frames after each act, as after key that was let go.
  case held - FRAMES_HELD_HOVER
  of 3:
    drive.hovered_after = interaction.index_hover
    panel.showSelectionMenuAt(ScreenPosition(x: middle_x - INSET_HOVER, y: middle_y - INSET_HOVER))
  of 6:
    drive.hovered_menu = interaction.index_hover
    panel.hideSelectionMenu()
  of 9:
    drive.hovered_back = interaction.index_hover
    var leave = Event(kind: uint32(EventKind.WindowMouseLeave))
    postEvent(leave)
  of 12: drive.hovered_outside = interaction.index_hover
  else: discard


const RATIO_SCALE_MOST = 2.0
  ## Bound most that one frame of turn may move scale of grid, either way.
  ##   `tools/drive/turn.ts` holds same bound on page.
  ##   Fault: object beside eye set that scale, by depth that runs to nothing as view turns past it.

proc driveTurn(drive: var TurnDrive; window: Window; camera: Camera; count_drawn: int) =
  ## Hold shift and right arrow until view has turned once about eye, for `--drive-turn`.
  ##   Reads in each frame scale that frame before it drew by.
  ##   Shift turns fast enough for `FRAMES_DRIVEN`; page's run turns without it.
  const frame_first = 3  # Past startup, so first frame's layout has settled.
  if count_drawn < frame_first or drive.radians >= TAU: return
  let (azimuth, scale) = (camera.azimuth, camera.scaleLocal)
  if count_drawn == frame_first:
    drive.ratio_most = 1.0
    pushKey(window, Scancode.ShiftLeft, KEYCODE_SHIFT, 0, is_down = true)
    pushKey(window, Scancode.Right, KEYCODE_RIGHT, 0, is_down = true)
  else:
    let step = abs(azimuth - drive.azimuth)
    drive.radians += min(step, TAU - step)  # Azimuth starts again after whole turn.
    drive.ratio_most = max([drive.ratio_most, scale / drive.scale, drive.scale / scale])
    if camera.rulerFor(PIXELS_HEIGHT).span <= 0.0:
      inc drive.bars_lost
    inc drive.frames
  (drive.azimuth, drive.scale) = (azimuth, scale)
  if drive.radians >= TAU:
    pushKey(window, Scancode.Right, KEYCODE_RIGHT, 0, is_down = false)
    pushKey(window, Scancode.ShiftLeft, KEYCODE_SHIFT, 0, is_down = false)


const  #  Fix frames of `--drive-diagnostics`, and what its frame asks of each stage.
  FRAME_BRAND_DIAGNOSTICS = 3  ## Click name of application at this frame, which opens drawer.
  FRAME_SLID_DIAGNOSTICS = 54  ## Read whether drawer has slid in at this frame.
  FRAME_OPEN_DIAGNOSTICS = 58  ## Click heading at this frame, and at next two.
  FRAME_FOLDED_DIAGNOSTICS = 63  ## Count rows at this frame, before any of them is opened.
  STAGES_OPEN_DIAGNOSTICS = [Stage.Build, Stage.Scene, Stage.Furniture]
    ## Open these rows in this order, so name of each stands where last frame drew it.
  FRAME_SIDES_DIAGNOSTICS = 64
    ## Click name of second cut at this frame, and at next two, before rows above it push it out.
  FRAME_ROWS_DIAGNOSTICS = 69  ## Click first of those rows at this frame, and at next two.
  FRAMES_ROW_DIAGNOSTICS = 5  ## Click each next row so many frames later.
  FRAME_SWITCH_DIAGNOSTICS = 114  ## Click `log` switch at this frame, and at next two.
  FRAME_LOGARITHMIC_DIAGNOSTICS = 120  ## Read curve on log scale at this frame.
  FRAME_BACK_DIAGNOSTICS = 121  ## Click switch again at this frame, and at next two.
  FRAME_FOOT_DIAGNOSTICS = 130  ## Scroll to last rows at this frame, which open ones push out.
  FRAME_READ_DIAGNOSTICS = 156
    ## Read rows at this frame, once drawer has glided there: rows are taken five times in second of
    ##   scripted clock.
  FRAME_HEAD_DIAGNOSTICS = 157
    ## Scroll back at this frame, to heading that clicks after this one land on.
  FRAME_SHUT_DIAGNOSTICS = 184  ## Click heading again at this frame, and at next two.
  FRAME_LAST_DIAGNOSTICS = 190  ## Read whether tally still runs at this frame.
  FRAME_AGAIN_DIAGNOSTICS = 191  ## Click heading third time at this frame, and at next two.
  FRAME_STALE_DIAGNOSTICS = 198  ## Read rows at this frame, before their first figures.
  STAGE_TOLD_DIAGNOSTICS = Stage.Camera  ## Choose row whose modules are read.
  FRAME_RAMP_DIAGNOSTICS = 205  ## Move pointer to ramp of rows at this frame.
  FRAMES_TOLD_DIAGNOSTICS = 4  ## Read tooltip so many frames after that.
  FRAME_IDLE_DIAGNOSTICS = 215  ## End edit at this frame, after which no frame draws preview.
  FRAME_SETTLED_DIAGNOSTICS = 435
    ## Read row of that stage at this frame: past newest frames, and within frames that tally keeps.
    ##   Newest ones fill `MILLISECONDS_READING` of real time, so machine that draws one in
    ##       millisecond has no preview among them either.
  FRAME_AWAY_DIAGNOSTICS = 436  ## Click name again at this frame, which shuts drawer.
  FRAME_GONE_DIAGNOSTICS = 490  ## Read whether tallies still run at this frame.
  CALLS_STAGE_DIAGNOSTICS: array[Stage, int] = [
    Stage.Build: 3, Stage.Camera: 2, Stage.Place: 2, Stage.Furniture: 1, Stage.Grid: 1,
    Stage.Axes: 1, Stage.Scene: 1, Stage.Points: 5, Stage.Lines: 1, Stage.Planes: 1,
    Stage.Sky: 1, Stage.Preview: 1, Stage.Selected: 1, Stage.Matrix: 1, Stage.Flatten: 0,
    Stage.Hover: 1, Stage.Upload: 1, Stage.Overlay: 2, Stage.Ui: 2, Stage.Events: 1,
    Stage.Swap: 1,
  ]
    ## Count calls of each stage in one frame of scene that run sets up.
    ##   Opening scene holds four points and ground, which is picked; run adds one line, one plane,
    ##       one horizon plane and one point behind eye, and opens line for edit.
    ##   Others count how often frame comes back to stage: camera is read before placing and after.
  TALLIES_DIAGNOSTICS: array[Stage, string] = [
    Stage.Build: "", Stage.Camera: "", Stage.Place: "", Stage.Furniture: "", Stage.Grid: "",
    Stage.Axes: "", Stage.Scene: "", Stage.Points: "(4 of 5)", Stage.Lines: "(1)",
    Stage.Planes: "(1)", Stage.Sky: "(1)", Stage.Preview: "(1)", Stage.Selected: "(1)",
    Stage.Matrix: "", Stage.Flatten: "", Stage.Hover: "", Stage.Upload: "", Stage.Overlay: "",
    Stage.Ui: "", Stage.Events: "", Stage.Swap: "",
  ]
    ## Hold count that row of each stage says it drew, in that scene.
  HEIGHT_UNSEEN_DIAGNOSTICS = 200.0
    ## Stand point this high above scene, so high that it lies behind eye looking down on scene.
  SHARE_UNNAMED_MOST = 0.03
    ## Bound part of frame that no stage holds; figures of runs in `PROVENANCE.md`.

func isFigure(text: string): bool = text.len > 0 and text[0] in Digits
  ## Tell whether text opens with figure.


proc pushButton(
  window: Window; is_down: bool; button = MouseButton.Left; place = ScreenPosition()
) =
  ## Post one press or release of button onto SDL's queue.
  ##   `place` is where mouse stands, which matters after finger alone: motion tells it else.
  var press =
    Event(kind: uint32(if is_down: EventKind.MouseButtonDown else: EventKind.MouseButtonUp))
  press.button.window_id = sdl3.windowId(window)
  press.button.button = uint8(button)
  press.button.x = cfloat(place.x)
  press.button.y = cfloat(place.y)
  postEvent(press)


proc pushWheel(window: Window, notches: float) =
  ## Post one turn of wheel onto SDL's queue, away from reader where `notches` is above zero.
  var notch = Event(kind: uint32(EventKind.MouseWheel))
  notch.wheel.window_id = sdl3.windowId(window)
  notch.wheel.y = cfloat(notches)
  postEvent(notch)


proc pointAt(window: Window; box: array[4, cfloat]; at_x = 0.5'f32) =
  ## Move pointer into box, `at_x` of its width from left.
  window.pushPointer(box[0] + at_x * box[2], box[1] + 0.5'f32 * box[3])


const FRAMES_SLIDE_DRAWER = 48
  ## Wait so many frames of scripted clock for drawer to slide in or out, past `SECONDS_SLIDE`.

proc clickIn(window: Window; box: array[4, cfloat]; phase: int; at_x = 0.5'f32) =
  ## Move pointer into box, press left button there and let it go, over three frames.
  case phase
  of 0: window.pointAt(box, at_x)
  of 1, 2: window.pushButton(is_down = phase == 1)
  else: discard


const  #  Fix fingers and travel that `--drive-touch` uses.
  LABELS_TOUCH_DRIVEN = ["b", "a"]  ## Spell labels of objects it presses, taps and drags between.
  PIXELS_TOUCH_DRIVEN = 10.0  ## Move each finger this far in each frame that it moves.
  STEPS_TOUCH_DRIVEN = 12  ## Move it for this many frames, past slop of tap in second.
  FRAMES_TOUCH_READ = 4  ## Wait this many frames for what event did to be laid out.


func framesIn(seconds: float): int = int(ceil(seconds / SECONDS_FRAME_DRIVEN))
  ## Count frames of scripted clock that cover `seconds`.


proc pushFinger(window: Window; kind: EventKind; place: ScreenPosition; id = 1'u64) =
  ## Post one event of finger onto SDL's queue, its place as share of window, as SDL's own is.
  var event = Event(kind: uint32(kind))
  event.finger.finger_id = id
  event.finger.touch_id = 77  # Any device that SDL does not know: scripted finger has none.
  event.finger.window_id = sdl3.windowId(window)
  event.finger.x = cfloat(place.x) / gui.viewportWidth()
  event.finger.y = cfloat(place.y) / gui.viewportHeight()
  postEvent(event)


proc placeOfLabel(scene: Scene; camera: Camera; label: string): Option[ScreenPosition] =
  ## Find where object of that label stands on screen.
  var handles: array[OBJECTS_MAX, int]
  let
    scale = camera.drawExtentFor(PIXELS_HEIGHT, REACH_SCENE)
    view_projection = camera.initMatrixViewProjection(PIXELS_WIDTH / PIXELS_HEIGHT)
  for position in 0..<scene.handlesCreated(handles):
    let one = scene[handles[position]]
    if one.label.toText != label: continue
    let anchor = anchorFor(one.geometry, one.anchorOverride, scale)
    if anchor.isSome:
      return some(projectToScreen(view_projection, PIXELS_WIDTH, PIXELS_HEIGHT, anchor.get))


proc placeInView(scene: Scene; camera: Camera; is_bare: bool): Option[ScreenPosition] =
  ## Find place clear of sheets where no object is in reach, or where one is, from top right on.
  ##   Scanned, as `positionOverSky` is: which patch is bare depends on scene and camera.
  const step_scan = 40
  let
    scale = camera.drawExtentFor(PIXELS_HEIGHT, REACH_SCENE)
    view_projection = camera.initMatrixViewProjection(PIXELS_WIDTH / PIXELS_HEIGHT)
  for y in countup(4 * step_scan, PIXELS_HEIGHT - 4 * step_scan, step_scan):
    for x in countdown(PIXELS_WIDTH - 5 * step_scan, 5 * step_scan, step_scan):
      let at = ScreenPosition(x: float(x), y: float(y))
      if gui.isSheetAt(cfloat(x), cfloat(y)): continue
      let found =
        pickNearest(scene, camera, scale, view_projection, PIXELS_WIDTH, PIXELS_HEIGHT, at)
      if found.isNone == is_bare: return some(at)


proc driveTouch(
  drive: var TouchDrive;
  window: Window;
  panel: var Panel;
  scene: Scene;
  camera: Camera;
  interaction: Interaction;
  count_drawn: int;
  now: float;
) =
  ## Post fingers onto SDL's queue, one gesture after another, for `--drive-touch`.
  ##   Each stage reads what gesture before it left, and next one begins once camera has arrived.
  ##   Same gestures drive page in `tools/drive/touch.ts`, `finger.ts` and `construct.ts`, and
  ##     `--drive-alike` holds what each draws equal on both.
  const frame_first = 4  # Past startup, so first frame's layout has settled.
  if count_drawn < frame_first or drive.stage == TouchStage.high: return
  if drive.frame == 0: drive.frame = count_drawn
  let
    phase = count_drawn - drive.frame
    frames_fill = framesIn(SECONDS_SWELL_GROW + SECONDS_LONG_PRESS)
    source = placeOfLabel(scene, camera, LABELS_TOUCH_DRIVEN[0])
    target = placeOfLabel(scene, camera, LABELS_TOUCH_DRIVEN[1])
  var is_over = false
  if phase == 0:
    drive.camera_before = camera
    drive.count_before = len(scene)
    (drive.source, drive.target) = (source.get, target.get)
    let place_bare = placeInView(scene, camera, is_bare = true)
    drive.bare = if place_bare.isSome: place_bare.get else: ScreenPosition(x: 1.0, y: 1.0)

  template stepped(start: ScreenPosition, step: int): ScreenPosition =
    ## Place finger `step` steps along from start, up and to right.
    ScreenPosition(
      x: start.x + float(step) * PIXELS_TOUCH_DRIVEN,
      y: start.y - 0.5 * float(step) * PIXELS_TOUCH_DRIVEN,
    )

  case drive.stage
  of TouchStage.Hold:
    if phase == 0: window.pushFinger(EventKind.FingerDown, drive.source)
    if phase == frames_fill div 2:
      drive.progress_half = interaction.progressHold(now)
      drive.count_half = len(panel.selection)
    if phase == frames_fill + FRAMES_TOUCH_READ:
      drive.count_held = len(panel.selection)
      drive.swell_held = interaction.swellHold(now)
      drive.is_menu_held = panel.is_menu_selection_shown
      window.pushFinger(EventKind.FingerUp, drive.source)
    if phase == frames_fill + 2 * FRAMES_TOUCH_READ + framesIn(SECONDS_SWELL_SHRINK):
      drive.is_hold_left = interaction.hold.isSome or interaction.index_hover.isSome
      drive.count_lifted = len(panel.selection)
      is_over = true
  of TouchStage.Tap:
    if phase == 0: window.pushFinger(EventKind.FingerDown, drive.target)
    if phase == 3: window.pushFinger(EventKind.FingerUp, drive.target)
    if phase == 3 + FRAMES_TOUCH_READ:
      drive.count_tapped = len(panel.selection)
      is_over = true
  of TouchStage.Drop:
    if phase == 0: window.pushFinger(EventKind.FingerDown, drive.bare)
    if phase == 3: window.pushFinger(EventKind.FingerUp, drive.bare)
    if phase == 3 + FRAMES_TOUCH_READ:
      drive.count_dropped = len(panel.selection)
      drive.is_menu_dropped = panel.is_menu_selection_shown
      is_over = true
  of TouchStage.Build, TouchStage.Pause:
    # Carry finger from one object to other, and lift it there; second time rest, then lose it.
    let frames_rest =
      if drive.stage == TouchStage.Pause: framesIn(SECONDS_DWELL_MENU) + FRAMES_TOUCH_READ else: 0
    if phase == 0: window.pushFinger(EventKind.FingerDown, drive.source)
    if phase in 1..STEPS_TOUCH_DRIVEN:
      let share = phase / STEPS_TOUCH_DRIVEN
      window.pushFinger(EventKind.FingerMotion, ScreenPosition(
        x: drive.source.x + share * (drive.target.x - drive.source.x),
        y: drive.source.y + share * (drive.target.y - drive.source.y),
      ))
    if phase == STEPS_TOUCH_DRIVEN + 1:
      drive.is_dragging = interaction.is_dragging
      drive.has_turned = drive.has_turned or camera.motor != drive.camera_before.motor
    if phase == STEPS_TOUCH_DRIVEN + FRAMES_TOUCH_READ + frames_rest:
      drive.is_wheel_open = interaction.menu.isSome
      let kind =
        if drive.stage == TouchStage.Pause: EventKind.FingerCanceled else: EventKind.FingerUp
      window.pushFinger(kind, drive.target)
    if phase == STEPS_TOUCH_DRIVEN + 2 * FRAMES_TOUCH_READ + frames_rest:
      let count_made = len(scene) - drive.count_before
      if drive.stage == TouchStage.Build: drive.count_built = count_made
      else:
        drive.count_cancelled = count_made
        drive.is_drag_left = interaction.is_dragging or interaction.menu.isSome
      is_over = true
  of TouchStage.Beside:
    # Tap empty space by finger while mouse rests at end of its drag, which then builds.
    #   Motion of mouse after tap would hide what finger did to that drag.
    if phase == 0: window.pushPointer(cfloat(drive.source.x), cfloat(drive.source.y))
    if phase == 1: window.pushButton(is_down = true, place = drive.source)
    if phase in 2..STEPS_TOUCH_DRIVEN:
      let share = phase / STEPS_TOUCH_DRIVEN
      window.pushPointer(
        cfloat(drive.source.x + share * (drive.target.x - drive.source.x)),
        cfloat(drive.source.y + share * (drive.target.y - drive.source.y)),
      )
    if phase == STEPS_TOUCH_DRIVEN + 1: window.pushFinger(EventKind.FingerDown, drive.bare)
    if phase == STEPS_TOUCH_DRIVEN + 4: window.pushFinger(EventKind.FingerUp, drive.bare)
    if phase == STEPS_TOUCH_DRIVEN + 6: window.pushButton(is_down = false, place = drive.target)
    if phase == STEPS_TOUCH_DRIVEN + 6 + FRAMES_TOUCH_READ:
      drive.count_beside = len(scene) - drive.count_before
      is_over = true
  of TouchStage.Turn, TouchStage.Pinch:
    # Drop what drag built first: with object selected, view orbits it and zooms about it.
    let is_pair = drive.stage == TouchStage.Pinch
    if phase == 0:
      panel.selection.clear()
      window.pushFinger(EventKind.FingerDown, drive.bare)
      if is_pair: window.pushFinger(EventKind.FingerDown, stepped(drive.bare, -10), id = 2)
    if phase in 1..STEPS_TOUCH_DRIVEN:
      window.pushFinger(EventKind.FingerMotion, stepped(drive.bare, phase))
      if is_pair:
        window.pushFinger(EventKind.FingerMotion, stepped(drive.bare, -10 - phase), id = 2)
    if phase == STEPS_TOUCH_DRIVEN + 1:
      if is_pair: drive.is_gripped = interaction.grip.isSome
      window.pushFinger(EventKind.FingerUp, stepped(drive.bare, STEPS_TOUCH_DRIVEN))
      if is_pair:
        window.pushFinger(
          EventKind.FingerUp, stepped(drive.bare, -10 - STEPS_TOUCH_DRIVEN), id = 2
        )
    if phase == STEPS_TOUCH_DRIVEN + 1 + FRAMES_TOUCH_READ:
      let
        (was, eye) = (drive.camera_before.eyeWorld, camera.eyeWorld)
        moved = sqrt((eye.x - was.x)^2 + (eye.y - was.y)^2 + (eye.z - was.z)^2)
      if is_pair:
        # Read how far eye came along its sight, since spread zooms in and closing out.
        let sight = drive.camera_before.sight[1].forward
        drive.is_grip_left = interaction.grip.isSome or interaction.is_dragging_camera
        drive.travel_pinched = (eye.x - was.x) * float(sight.x) + (eye.y - was.y) * float(sight.y) +
            (eye.z - was.z) * float(sight.z)
      else:
        # Read turn off matrix, and check that eye stood: free aim looks, and goes nowhere.
        drive.has_aimed = camera.motor != drive.camera_before.motor
        drive.travel_aimed = moved
      is_over = true
  of TouchStage.Mouse:
    # Put mouse where object stands: it hovers, where finger left nothing.
    if phase == 0:
      drive.is_hover_left = interaction.index_hover.isSome
      drive.mouse = placeInView(scene, camera, is_bare = false).get
      window.pushPointer(cfloat(drive.mouse.x), cfloat(drive.mouse.y))
    if phase == FRAMES_TOUCH_READ:
      drive.hovered_mouse = interaction.index_hover
      is_over = true
  of TouchStage.Brand:
    # Open drawer by tap on its chip, then click that resting mouse, which has moved nothing since.
    #   Click falls where mouse is, and not on chip again.
    #   Sections are opened last, so that drawer has more than it shows.
    let place = ScreenPosition(
      x: panel.box_brand[0] + 0.5 * panel.box_brand[2],
      y: panel.box_brand[1] + 0.5 * panel.box_brand[3],
    )
    if phase == 0:
      drive.is_drawer_shut_before = not panel.drawer.is_open
      window.pushFinger(EventKind.FingerDown, place)
      window.pushFinger(EventKind.FingerUp, place)
    if phase == 2 * FRAMES_TOUCH_READ:
      drive.hovered_tapped = interaction.index_hover
      window.pushButton(is_down = true, place = drive.mouse)
    if phase == 2 * FRAMES_TOUCH_READ + 1: window.pushButton(is_down = false, place = drive.mouse)
    if phase == 4 * FRAMES_TOUCH_READ:
      drive.is_drawer_open = panel.drawer.is_open
      drive.count_clicked_sheet = len(panel.selection)
      for section in Section: panel.sections[section].turn(is_open = true, now)
    is_over = phase == 4 * FRAMES_TOUCH_READ + FRAMES_SLIDE_DRAWER
  of TouchStage.Scroll:
    # Drag drawer up by heading of its first section, which is button that tap would press.
    let box = panel.boxes_heading[Section.Apply]
    if phase == 0:
      drive.held = ScreenPosition(
        x: float(box[0]) + 0.5 * float(box[2]), y: float(box[1]) + 0.5 * float(box[3])
      )
      drive.top_before = panel.box_bar[1]
      window.pushFinger(EventKind.FingerDown, drive.held)
    if phase in 1..STEPS_TOUCH_DRIVEN:
      window.pushFinger(EventKind.FingerMotion, ScreenPosition(
        x: drive.held.x, y: drive.held.y - float(phase) * PIXELS_TOUCH_DRIVEN
      ))
    if phase == STEPS_TOUCH_DRIVEN + 1:
      drive.top_dragged = panel.box_bar[1]
      window.pushFinger(EventKind.FingerUp, drive.held)
    if phase == STEPS_TOUCH_DRIVEN + 1 + framesIn(2.0):
      drive.top_run = panel.box_bar[1]
      drive.is_section_open = panel.sections[Section.Apply].is_open
    if phase == STEPS_TOUCH_DRIVEN + 1 + framesIn(2.0) + 10:
      drive.top_rested = panel.box_bar[1]
      is_over = true
  of TouchStage.Click:
    # Tap empty space beside mouse at rest, then click it: it picks what stands under it.
    if phase == 0:
      drive.mouse = placeInView(scene, camera, is_bare = false).get
      window.pushPointer(cfloat(drive.mouse.x), cfloat(drive.mouse.y))
    if phase == FRAMES_TOUCH_READ: window.pushFinger(EventKind.FingerDown, drive.bare)
    if phase == FRAMES_TOUCH_READ + 3: window.pushFinger(EventKind.FingerUp, drive.bare)
    if phase == 2 * FRAMES_TOUCH_READ + 3:
      if panel.selection.len == 0: window.pushButton(is_down = true, place = drive.mouse)
    if phase == 2 * FRAMES_TOUCH_READ + 4: window.pushButton(is_down = false, place = drive.mouse)
    if phase == 3 * FRAMES_TOUCH_READ + 4:
      drive.count_clicked_view = len(panel.selection)
      is_over = true
  of TouchStage.Path:
    # Tap link above name, then step off it and back, and press each key that presses button.
    #   Frame loop of this run opens no browser, and leaves request standing.
    const lut_key_by_step = [
      (Scancode.Tab, 9'u32, 0'u16), (Scancode.Tab, 9'u32, MODIFIER_SHIFT),
      (Scancode.Space, 32'u32, 0'u16), (Scancode.Return, 13'u32, 0'u16),
    ]
    if phase == 0:
      let place = ScreenPosition(
        x: float(panel.box_path[0]) + 0.5 * float(panel.box_path[2]),
        y: float(panel.box_path[1]) + 0.5 * float(panel.box_path[3]),
      )
      window.pushFinger(EventKind.FingerDown, place)
      window.pushFinger(EventKind.FingerUp, place)
    let (step, frame) = (phase div FRAMES_TOUCH_READ - 2, phase mod FRAMES_TOUCH_READ)
    if step in 0..lut_key_by_step.high and frame in 0..1:
      let (scancode, keycode, modifiers) = lut_key_by_step[step]
      if frame == 0:
        if step == 0: drive.is_asked_tapped = panel.place_asked.isSome
        if step == 3: drive.is_asked_spaced = panel.place_asked.isSome
        panel.place_asked = none(int)
      window.pushKey(scancode, keycode, modifiers, is_down = frame == 0)
    if step > lut_key_by_step.high:
      drive.is_asked_entered = panel.place_asked.isSome
      is_over = true
  of TouchStage.Done: discard

  # Begin next gesture once this one is over, and view that it moved has come to rest.
  drive.is_over = drive.is_over or is_over
  if drive.is_over and (panel.tween_camera.goal.isNone or panel.tween_camera.is_arrived):
    inc drive.stage
    drive.is_over = false
    drive.frame = count_drawn + 1


type TextKept = object  ## Define one line of text that window drew: where, and what it says.
  x, y, width, height: float
  text: string

proc textsKept(): seq[TextKept] =
  ## Read each line of text that frame before drew, off log that shim kept of it.
  for line in ($gui.lookKept()).splitLines:
    let cells = line.split('\t')
    if cells.len < 9 or cells[0] != "text": continue
    result.add TextKept(
      x: cells[1].parseFloat, y: cells[2].parseFloat, width: cells[3].parseFloat,
      height: cells[4].parseFloat, text: cells[8],
    )


func rowBeside(texts: seq[TextKept], name: string): seq[string] =
  ## List what stands right of `name` on its own line; empty where nobody drew that name.
  for named in texts:
    if named.text != name: continue
    let middle = named.y + 0.5 * named.height
    for other in texts:
      if other.x <= named.x or other.x >= WIDTH_DRAWER: continue
      if abs(other.y + 0.5 * other.height - middle) < 4.0: result.add other.text
    return


proc driveDiagnostics(
  drive: var DiagnosticsDrive;
  window: Window;
  panel: var Panel;
  scene: var Scene;
  count_drawn: int;
  now: float;
) =
  ## Set scene up that asks for each stage, click heading of diagnostics, open each row that
  ##     folds others, and read curve and rows, for `--drive-diagnostics`.
  ##   `log` switch is clicked on and off again, and curve is read on each scale.
  ##   Then click heading twice more: rows of second opening start empty.
  ##   Then end edit, so one stage runs no more, and shut drawer.
  ##   Picked plane is ruled with lattice, so each stage of furniture runs.
  if count_drawn == FRAME_READ_DIAGNOSTICS - 1: gui.lookKeep(true)
  for frame in [FRAME_BRAND_DIAGNOSTICS, FRAME_AWAY_DIAGNOSTICS]:
    window.clickIn(panel.box_brand, count_drawn - frame)
  for frame in [FRAME_OPEN_DIAGNOSTICS, FRAME_SHUT_DIAGNOSTICS, FRAME_AGAIN_DIAGNOSTICS]:
    window.clickIn(panel.boxes_heading[Section.Diagnostics], count_drawn - frame)
  for index, stage in STAGES_OPEN_DIAGNOSTICS:
    let frame = FRAME_ROWS_DIAGNOSTICS + index * FRAMES_ROW_DIAGNOSTICS
    window.clickIn(panel.boxes_name[stage], count_drawn - frame)
  window.clickIn(panel.box_fold_sides, count_drawn - FRAME_SIDES_DIAGNOSTICS)
  for frame in [FRAME_SWITCH_DIAGNOSTICS, FRAME_BACK_DIAGNOSTICS]:
    window.clickIn(panel.box_log, count_drawn - frame)
  if count_drawn == FRAME_OPEN_DIAGNOSTICS + 1:
    drive.is_measuring_shut = TALLY_FRAME.isMeasuring
  case count_drawn
  of FRAME_OPEN_DIAGNOSTICS - 1:
    var points: array[3, Multivector]
    for index, place in [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)]:
      points[index] = toMultivector(Position(x: place[0], y: place[1], z: place[2]))
    let
      line = points[0] ∧ points[1]
      plane = line ∧ points[2]
      origin = toMultivector(Position())
    for handle, one in scene.pairs:
      if one.isVisible and placements[handle].kind == Case.PlaneOn:
        panel.selection.selectOnly(handle)
        break
    discard scene.addObject(plane, "plane", Ink.Rose, now)
    discard scene.addObject(⊖(origin ∧ plane), "sky", Ink.Rose, now)
    # Stand one point behind eye, which is counted but not drawn.
    discard scene.addObject(
      toMultivector(Position(z: HEIGHT_UNSEEN_DIAGNOSTICS)), "unseen", Ink.Rose, now
    )
    beginSession(panel, scene, some(scene.addObject(line, "line", Ink.Rose, now)))
  of FRAME_BRAND_DIAGNOSTICS: drive.is_shut_first = not panel.is_objects_open
  of FRAME_SLID_DIAGNOSTICS:
    drive.is_open_clicked = panel.is_objects_open and panel.box_drawer[0] == 0.0
  of FRAME_FOLDED_DIAGNOSTICS:
    drive.rows_folded = panel.rowsShown
    drive.tint_plain = panel.stages[Stage.Swap].tint
    drive.is_measuring_sides_shut = TALLY_SIDE.isMeasuring
  of FRAME_LOGARITHMIC_DIAGNOSTICS:
    drive.is_logarithmic = panel.curve.is_logarithmic
    drive.text_axis_logarithmic = panel.curve.text_axis.toText
  of FRAME_FOOT_DIAGNOSTICS, FRAME_HEAD_DIAGNOSTICS: window.pointAt(panel.box_scroller)
  of FRAME_HEAD_DIAGNOSTICS + 1: window.pushWheel(1.0e4)
  of FRAME_FOOT_DIAGNOSTICS + 1: window.pushWheel(-2.0)
  of FRAME_FOOT_DIAGNOSTICS + 2:
    # Leave rows, whose tooltip would stand among them.
    window.pushPointer(cfloat(PIXELS_WIDTH - 2), cfloat(PIXELS_HEIGHT div 2))
  of FRAME_READ_DIAGNOSTICS:
    drive.is_measuring_open = TALLY_FRAME.isMeasuring
    drive.rows_open = panel.rowsShown
    drive.curve = panel.curve
    drive.stages = panel.stages
    let reading = TALLY_FRAME.reading(Unit.Frame)
    if reading.isSome:
      for stage in Stage: drive.calls[stage] = reading.get.rows[stage].calls
    drive.copies_ui = panel.stages[Stage.Ui].copies
    # Take means over frames kept, since one frame on busy machine says little.
    var unnamed = TALLY_FRAME.mean(Unit.Frame, Measure.Time).get(0.0)
    let whole = unnamed
    for stage in STAGES_WINDOW:
      if stage.parent.isNone:
        unnamed -= TALLY_FRAME.mean(Unit.Frame, stage, Measure.Time).get(0.0)
    if whole > 0.0: drive.share_unnamed = unnamed / whole
    # Read rows as frame before drew them: name of stage, count of what it drew, then its time.
    drive.is_measuring_sides_open = TALLY_SIDE.isMeasuring
    let texts = textsKept()
    gui.lookKeep(false)
    for wording in [NamePhaseUnaccounted, NamePhasePlacing, NamePhaseEmitting]:
      if texts.rowBeside($words(wording)).anyIt(it.isFigure): inc drive.rows_cut
    for stage in STAGES_WINDOW:
      let row = texts.rowBeside($words(stage.toWording))
      if stage == STAGE_TOLD_DIAGNOSTICS and row.len > 0: drive.modules_told = row[0]
      for cell in row:
        if cell.startsWith("("): drive.tallies[stage] = cell
        elif cell.isFigure: inc drive.rows_drawn
  of FRAME_LAST_DIAGNOSTICS:
    drive.is_measuring_after = TALLY_FRAME.isMeasuring
    drive.is_kept_shut =
      panel.curve.span.isSome or panel.stages.anyIt(it.milliseconds.isSome)
  of FRAME_STALE_DIAGNOSTICS:
    drive.is_open_again = TALLY_FRAME.isMeasuring
    for stage in Stage:
      if panel.stages[stage].milliseconds.isSome: inc drive.rows_stale
    if panel.milliseconds_frame.isSome: inc drive.rows_stale
  of FRAME_RAMP_DIAGNOSTICS:
    gui.restSeconds(0.0)
    window.pointAt(panel.box_ramp)
  of FRAME_RAMP_DIAGNOSTICS + FRAMES_TOLD_DIAGNOSTICS: drive.told_ramp = $tipShown()
  of FRAME_IDLE_DIAGNOSTICS: panel.session = none(EditSession)
  of FRAME_SETTLED_DIAGNOSTICS:
    drive.shown_idle = panel.stages[Stage.Preview]
    drive.is_measuring_unfolded = TALLY_FRAME.isMeasuring and TALLY_SIDE.isMeasuring
  of FRAME_GONE_DIAGNOSTICS:
    drive.is_folded = not panel.drawer.is_open
    drive.is_measuring_folded = TALLY_FRAME.isMeasuring or TALLY_SIDE.isMeasuring
    drive.is_kept_folded =
      panel.curve.span.isSome or panel.stages.anyIt(it.milliseconds.isSome)
  else: discard


func stepBar(share: float): StepList = StepList(act: DragBar, share: share)
  ## Name step that drags bar of list to `share` of its height.

func stepWheel(notches: float): StepList = StepList(act: TurnWheel, notches: notches)
  ## Name step that scrolls list by wheel.

func stepPress(scancode: Scancode; keycode: uint32; modifiers = 0'u16): StepList =
  ## Name step that presses one key over list.
  StepList(act: PressKey, scancode: scancode, keycode: keycode, modifiers: modifiers)


const  #  Fix script of `--drive-list`, and frames and places that it uses.
  FRAME_FIRST_LIST = 150  ## Start here, once every object of filled scene has appeared.
  FRAMES_STEP_LIST = 6  ## Spend this many frames on each step, and more where list glides.
  FRAME_READ_LIST = 4  ## Read list this many frames into step, once its act has landed.
  INSET_TEXT_LIST = 40.0'f32  ## Turn wheel this far right of and below corner of list.
  ROW_OPENED_LIST = 5  ## Open row that stands this many rows below head.
  ROW_CLICKED_LIST = 2  ## Click row that so many stand above: first one is laid out always.
  OFFSET_NAME_ROW = [60.0'f32, 16.0'f32]
    ## Click this far right of and below corner of row: its name.
  SIZE_NAME_ROW = [20.0'f32, 10.0'f32]  ## Click middle of box of this width and height there.
  PIXELS_FIGURE_ROW = 24.0'f32  ## Click this far below name: figure of same row.
  PIXELS_DUST_LIST = 1e-6
    ## Take two lengths of list for one within this: at scale 1.5 rows are thirds of pixel, and
    ##   their sum depends on order that they are added in.
  MODIFIER_SHIFT_LEFT = 1'u16  ## Flag left shift, as SDL's bitmask has it.
  STEPS_LIST_LAYOUT = [
    # Change height of row that is off screen before each reading, in each way that one changes.
    stepBar(0.0), StepList(act: CompareWhole),
    StepList(act: EditRow), StepList(act: CompareWhole),
    stepBar(0.5), StepList(act: OpenRow), StepList(act: CompareWhole),
    stepBar(1.0), stepPress(Scancode.Escape, 27'u32), StepList(act: CompareWhole),
  ]
  STEPS_LIST_REACH = [
    # Bring keyboard to search of list, from wherever last pass left it.
    stepWheel(1.0e4), stepPress(Scancode.Slash, uint32(ord('/')))
  ]
  STEPS_LIST_KEYS = [
    # Enter list from its search, whose first row wheel took off screen. Walk past that row, then
    #   on and back from row that wheel took off screen.
    stepWheel(-60.0), stepPress(Scancode.Tab, 9'u32), stepPress(Scancode.Tab, 9'u32),
    stepPress(Scancode.Tab, 9'u32), stepPress(Scancode.Tab, 9'u32),
    stepPress(Scancode.Tab, 9'u32), stepWheel(-60.0), stepPress(Scancode.Tab, 9'u32),
    stepWheel(-60.0), stepPress(Scancode.Tab, 9'u32, MODIFIER_SHIFT_LEFT),
    stepPress(Scancode.Tab, 9'u32, MODIFIER_SHIFT_LEFT),
    # Scroll by keys, which leave keyboard where it is, then enter list from its foot, whose last
    #   row wheel took off screen.
    stepPress(Scancode.Down, 1073741905'u32), stepPress(Scancode.PageDown, 1073741902'u32),
    stepPress(Scancode.Home, 1073741898'u32), stepPress(Scancode.End, 1073741901'u32),
    StepList(act: ClickFoot), StepList(act: ClickFoot), stepWheel(60.0),
    stepPress(Scancode.Tab, 9'u32, MODIFIER_SHIFT_LEFT),
    stepWheel(60.0), stepPress(Scancode.Tab, 9'u32, MODIFIER_SHIFT_LEFT),
    stepPress(Scancode.Tab, 9'u32, MODIFIER_SHIFT_LEFT),
    stepPress(Scancode.Tab, 9'u32, MODIFIER_SHIFT_LEFT),
    stepPress(Scancode.Tab, 9'u32, MODIFIER_SHIFT_LEFT),
    # Go on from row that pointer pressed, once wheel took it off screen.
    stepWheel(1.0e4), StepList(act: ClickRow), stepWheel(-60.0), stepPress(Scancode.Tab, 9'u32),
  ]
  STEPS_LIST = @STEPS_LIST_LAYOUT & @STEPS_LIST_REACH & @STEPS_LIST_KEYS &
      @STEPS_LIST_REACH & @STEPS_LIST_KEYS
    ## Walk keyboard twice over same keys: rows left out, then every row laid out.
  STEP_KEYS_LIST = len(STEPS_LIST_LAYOUT) + len(STEPS_LIST_REACH)
  STEP_REACH_WHOLE_LIST = STEP_KEYS_LIST + len(STEPS_LIST_KEYS)
  STEP_KEYS_WHOLE_LIST = STEP_REACH_WHOLE_LIST + len(STEPS_LIST_REACH)

func frames(step: StepList): int =
  ## Say how many frames step takes: wheel and keys that scroll glide list first.
  ##   Each turn of wheel here goes far, which takes least time.
  let seconds =
    if step.act == TurnWheel: SECONDS_WHEEL_SHORT
    elif step.act == PressKey and
        step.scancode in [Scancode.Down, Scancode.PageDown, Scancode.Home, Scancode.End]:
      SECONDS_KEY
    else: 0.0
  FRAMES_STEP_LIST + framesIn(seconds)


func stepOfList(count_drawn: int): Option[tuple[index, phase: int]] =
  ## Find which step of `--drive-list` this frame belongs to, and how far into it frame stands.
  var count = count_drawn - FRAME_FIRST_LIST
  if count < 0: return
  for index, step in STEPS_LIST:
    if count < step.frames: return some((index: index, phase: count))
    count -= step.frames


proc driveList(
  window: Window; panel: var Panel; scene: var Scene; camera: var Camera; count_drawn: int
) =
  ## Take one frame of script over objects list, for `--drive-list`.
  ##   Bar, wheel and keys are pushed as events, as hand sends them.
  ##     Edit and open row go through scene and panel, as `--drive-edit` has them.
  ##   Pointer then leaves list, so no row is lit in either frame that `readList` compares.
  panel.is_list_whole = false
  let reached = stepOfList(count_drawn)
  if reached.isNone: return
  let
    (index, phase) = reached.get
    step = STEPS_LIST[index]
    box = panel.box_rows
    head = box[1] - cfloat(min(panel.top_rows, 0.0))  # Rows start under sections above list.
  # Leave rows out while list glides: laid out whole, each frame takes over half second there.
  const frames_edge = FRAMES_STEP_LIST div 2
  panel.is_list_whole =
    index >= STEP_REACH_WHOLE_LIST and phase notin frames_edge ..< step.frames - frames_edge
  case step.act
  of DragBar:
    # Press bar where it stands now, and let it go where step wants it.
    let
      bar = panel.box_bar
      (from_top, room) = (panel.box_scroller[1], panel.box_scroller[3] - bar[3])
    case phase
    of 0: window.pointAt(bar)
    of 1, 3: window.pushButton(is_down = phase == 1)
    of 2:
      window.pushPointer(
        bar[0] + 0.5'f32 * bar[2], from_top + cfloat(step.share) * room + 0.5'f32 * bar[3]
      )
    of 4: window.pushPointer(cfloat(PIXELS_WIDTH div 2), cfloat(PIXELS_HEIGHT - 2))
    else: discard
  of EditRow:
    if phase != 0: return
    var geometry: Multivector
    for b in Basis: geometry[b] = 1234.5678
    scene.setGeometryAt(panel.handles_shown[panel.count_shown div 2], geometry)
  of OpenRow:
    # Bring camera to opened object at once, since it shows through panel and moves pixels.
    if phase == 0:
      panel.beginSession(scene, some(panel.handles_shown[panel.count_shown-1-ROW_OPENED_LIST]))
    else: panel.tween_camera.settle(camera)
  of CompareWhole:
    if phase == FRAME_READ_LIST + 1: panel.is_list_whole = true
  of TurnWheel:
    case phase
    of 0: window.pushPointer(box[0] + INSET_TEXT_LIST, head + INSET_TEXT_LIST)
    of 1: window.pushWheel(step.notches)
    else: discard
  of ClickFoot: window.clickIn(panel.boxes_heading[Section.View], phase)
  of ClickRow:
    var top = head
    for at in 1..ROW_CLICKED_LIST:
      top += cfloat(panel.heights_row[panel.handles_shown[panel.count_shown-at]])
    window.clickIn(
      [box[0] + OFFSET_NAME_ROW[0], top + OFFSET_NAME_ROW[1], SIZE_NAME_ROW[0],
        SIZE_NAME_ROW[1]],
      phase,
    )
  of PressKey:
    # Let go of shift with its key: Dear ImGui turns wheel under shift sideways.
    if phase in 0..1:
      window.pushKey(
        step.scancode, step.keycode, (if phase == 0: step.modifiers else: 0), is_down = phase == 0
      )


func isListPictured(count_drawn: int): bool =
  ## Report whether `readList` reads pixels of frame under way.
  let reached = stepOfList(count_drawn)
  if reached.isNone: return false
  let (index, phase) = reached.get
  STEPS_LIST[index].act == CompareWhole and phase in FRAME_READ_LIST .. FRAME_READ_LIST+1


proc readList(drive: var ListDrive; panel: Panel; count_drawn: int) =
  ## Read what step of `--drive-list` left: region of list against whole one, or row with keyboard.
  ##   Runs after frame is drawn and before buffers swap, as `exportFrame` does.
  let reached = stepOfList(count_drawn)
  if reached.isNone: return
  let
    (index, phase) = reached.get
    is_whole = index >= STEP_REACH_WHOLE_LIST
    (width, height) = SIZE_DRAWN
    bytes = width * height * 3
    is_reaching = index < STEP_KEYS_LIST or index in STEP_REACH_WHOLE_LIST..<STEP_KEYS_WHOLE_LIST
  if STEPS_LIST[index].act == PressKey:
    if phase == STEPS_LIST[index].frames - 1 and not is_reaching:
      drive.handles_focused[is_whole].add panel.handle_focused
      drive.tops_keyed[is_whole].add panel.top_rows
    return

  # Read length again once rows out of view are left out, which first frame of next step does.
  if phase == 0 and index > 0 and STEPS_LIST[index-1].act == CompareWhole:
    drive.readings[^1].bottom_after = panel.bottom_rows
  if STEPS_LIST[index].act == TurnWheel and not is_reaching:
    if phase == 0: drive.top_wheeled = panel.top_rows
    elif phase == STEPS_LIST[index].frames - 1 and panel.top_rows == drive.top_wheeled:
      inc drive.count_wheels_still
  if STEPS_LIST[index].act != CompareWhole: return
  case phase
  of FRAME_READ_LIST:
    drive.readings.add ReadingList(
      rows_laid: panel.count_rows_laid,
      top: panel.top_rows,
      is_open: panel.session.isSome,
      drop_heading:
        float(panel.boxes_heading[Section.Objects][1] - panel.box_scroller[1]),
      is_foot_shown:
        panel.boxes_heading[Section.View][1] < panel.box_scroller[1] + panel.box_scroller[3],
    )
    capturePixels(width, height, PIXELS_READBACK.toOpenArray(0, bytes - 1))
  of FRAME_READ_LIST + 1:
    drive.readings[^1].rows_whole = panel.count_rows_laid
    drive.readings[^1].top_whole = panel.top_rows
    drive.readings[^1].bottom_whole = panel.bottom_rows
    capturePixels(width, height, PIXELS_READBACK.toOpenArray(bytes, 2 * bytes - 1))
    # Framebuffer counts its rows from bottom, and box of region from top.
    let box = panel.box_rows.mapIt(int(float(it) * scaleScreen()))
    for y in box[1] ..< box[1] + box[3]:
      for x in box[0] ..< box[0] + box[2]:
        let at = ((height - 1 - y) * width + x) * 3
        for channel in 0..2:
          if PIXELS_READBACK[at+channel] != PIXELS_READBACK[bytes+at+channel]:
            inc drive.readings[^1].pixels_apart
  else: discard


proc driveLoad(
  drive: var LoadDrive; panel: var Panel; scene: var Scene; camera: Camera; count_drawn: int;
  now: float
) =
  ## Stand up pick, edit and step of undo, load no file, then load scene, for `--drive-load`.
  ##   Before them, save scene and image into folder that does not stand.
  ##   Through panel's own `openScene`, as menu's button does: menu takes path from field.
  const frame_first = 3  # Past startup, so first frame's layout has settled.
  if count_drawn != frame_first: return
  # Path is longer than 255 bytes, in letters of two, and short enough for 260 of Windows.
  let
    directory = getTempDir() / "visualiser_drive_load_" & "é".repeat(100)
    path = directory / "visualiser_drive_load.pgascene"
    path_unwritten = getTempDir() / "visualiser_drive_absent" / "a"
  createDir directory
  defer: removeDir directory
  toChars(path_unwritten, panel.path_scene)
  panel.storeScene(scene, now)
  drive.messages_unwritten[0] = panel.message.toText
  let message = fileUnwrittenMessage(LANGUAGE_WINDOW, path_unwritten)
  drive.messages_unwritten[1] = exportFrame(path_unwritten).report
  drive.are_told = [
    # Panel cuts path at its end, so its words alone are read there.
    drive.messages_unwritten[0].startsWith(message[0..<message.find('`')]),
    drive.messages_unwritten[1] == message,
  ]
  toChars(path, panel.path_scene)
  panel.storeScene(scene, now)
  let handle = scene.addObject(Position().toMultivector, "added", Ink.Rose, now)
  HISTORY_DESKTOP.record(scene, camera)
  panel.selection.selectOnly(handle)
  panel.beginSession(scene, some(handle))

  toChars(path & ".absent", panel.path_scene)
  panel.openScene(scene, camera, HISTORY_DESKTOP, now)
  drive.message_refused = panel.message.toText
  drive.is_kept =
    handle in panel.selection and panel.session.isSome and HISTORY_DESKTOP.isUndoable

  toChars(path, panel.path_scene)
  panel.openScene(scene, camera, HISTORY_DESKTOP, now)
  drive.message_loaded = panel.message.toText
  drive.is_afresh =
    panel.selection.len == 0 and panel.session.isNone and not HISTORY_DESKTOP.isUndoable


const  #  Fix frames of `--drive-picks`, and where it clicks name of row.
  FRAMES_STEP_PICKS = framesIn(0.5) + 2
    ## Spend this many frames on each step: click takes three, and next one is no second of pair.
    ##   Window takes two clicks within 0.5 s for pair, which marks word of name.
  FRAMES_PAIR_PICKS = framesIn(0.45)
    ## Click figure again so long after: browser takes half second between two for pair.
  OPERATION_UNARY_PICKS = Operation.Unitize  ## Remember this as last one applied to one pick.
  OPERATION_BINARY_PICKS = Operation.WedgeAnti  ## Remember this as last one applied to two.

func boxName(panel: Panel): array[4, cfloat] =
  ## Locate name in row that heads list.
  let top = panel.box_rows[1] - cfloat(min(panel.top_rows, 0.0))
  [
    panel.box_rows[0] + OFFSET_NAME_ROW[0], top + OFFSET_NAME_ROW[1], SIZE_NAME_ROW[0],
    SIZE_NAME_ROW[1],
  ]


proc driveClicked(
  drive: var PicksDrive; window: Window; panel: var Panel; step, phase: int
) =
  ## Click name that heads list twice, reading picks and menu after each, for `--drive-picks`.
  window.clickIn(panel.boxName, phase)
  if phase < FRAMES_STEP_PICKS - 1: return
  drive.picks_named[step] = panel.selection.len
  drive.are_menus_named[step] = panel.is_menu_selection_shown


proc drivePicks(
  drive: var PicksDrive; window: Window; panel: var Panel; scene: var Scene; camera: Camera;
  count_drawn: int; now: float
) =
  ## Walk acts that menu of picks and `apply` follow, for `--drive-picks`.
  ##   Name in list and heading of `apply` are clicked, as hand clicks them.
  ##   Save and removal go through panel's own procs and scene, as `--drive-edit` has them.
  ##   Page's `tools/drive/picks.ts` and `driveNamePicks` hold same acts there.
  const frame_first = 3  # Past startup, so first frame's layout has settled.
  let count = count_drawn - frame_first
  if count notin 0 ..< 10*FRAMES_STEP_PICKS: return
  let
    (step, phase) = (count div FRAMES_STEP_PICKS, count mod FRAMES_STEP_PICKS)
    is_read = phase == FRAMES_STEP_PICKS - 1
  var handles: array[OBJECTS_MAX, int]
  discard scene.handlesCreated(handles)
  case step
  of 0, 1: drive.driveClicked(window, panel, step, phase)
  of 2:
    # Save object that `add` composed, with menu up over another pick.
    if phase == 0:
      panel.selection.selectOnly(handles[0])
      panel.showSelectionMenu()
      panel.openPanelTo(scene, none(int))
    elif phase == 4:
      drive.are_menus_added[0] = panel.is_menu_selection_shown
      panel.saveSession(scene, camera, HISTORY_DESKTOP, now)
    elif is_read:
      drive.are_menus_added[1] = panel.is_menu_selection_shown
      drive.is_added_picked =
        panel.selection.len == 1 and panel.selection.at(0) == handles[scene.len-1]
  of 3: window.clickIn(panel.boxes_heading[Section.Apply], phase)
  of 4, 5, 6:
    # Pick one, then two, then one: list turns with their count, on what was last applied there.
    #   First pick turns no list, so it leaves operation that section opened on.
    if phase == 0:
      panel.operations.remember(OPERATION_UNARY_PICKS)
      panel.operations.remember(OPERATION_BINARY_PICKS)
      panel.selection.selectOnly(handles[0])
      if step == 5: panel.selection.toggle(handles[1])
    elif is_read: drive.operations[step-4] = panel.operation_offered
  of 7, 8:
    # Remove object that is not picked, by its row, with menu down and then up.
    #   Then remove pick itself, with picker of its menu open.
    let is_up = step == 8
    if phase == 0:
      panel.selection.selectOnly(handles[0])
      panel.selection.toggle(handles[1])
      if is_up: panel.showSelectionMenu() else: panel.hideSelectionMenu()
      panel.removeRow(scene, camera, HISTORY_DESKTOP, handles[2], now)
    elif phase == 2:
      drive.are_menus_removed[is_up] = panel.is_menu_selection_shown
      if not is_up: return
      panel.openSelectionMenuPicker()
      drive.are_pickers_removed[0] = panel.is_menu_selection_picking
      panel.removeRow(scene, camera, HISTORY_DESKTOP, handles[1], now)
    elif is_read and is_up: drive.are_pickers_removed[1] = panel.is_menu_selection_picking
  of 9:
    var box = panel.boxName
    box[1] += PIXELS_FIGURE_ROW
    window.clickIn(box, if phase < FRAMES_PAIR_PICKS: phase else: phase - FRAMES_PAIR_PICKS)
    if is_read: drive.is_word_marked = isMarked()
  else: discard


proc driveActs(
  drive: var ActsDrive; window: Window; panel: var Panel; scene: var Scene; camera: Camera;
  count_drawn: int; now: float
) =
  ## Shut list and open diagnostics, then edit, undo, save, load and open list, for `--drive-acts`.
  ##   Headings are clicked, and undo is asked for as its key asks.
  ##   Save and load go through panel's own procs, as menu's buttons call them.
  ##   Rows are read some frames after last act, since each one ends as its frame is shown.
  const
    frame_brand = 3  # Past startup, so first frame's layout has settled.
    frame_first = frame_brand + 3 + FRAMES_SLIDE_DRAWER  # Drawer has slid in.
    frames_step = 8 + int(SECONDS_WHEEL_LONG / SECONDS_FRAME_DRIVEN)
      # Click takes three frames, and drawer glides after wheel.
  window.clickIn(panel.box_brand, count_drawn - frame_brand)
  let count = count_drawn - frame_first
  if count notin 0 ..< 13*frames_step: return
  let
    (step, phase) = (count div frames_step, count mod frames_step)
    path = getTempDir() / "visualiser_drive_acts.pgascene"
  case step
  of 0: window.clickIn(panel.boxes_heading[Section.Objects], phase)
  of 1: window.clickIn(panel.boxes_heading[Section.Diagnostics], phase)
  of 2:
    if phase == 0:
      discard scene.addObject(Position().toMultivector, "added", Ink.Rose, now)
      HISTORY_DESKTOP.recordEdit(scene, camera)
      panel.is_undo_requested = true
  of 3:
    case phase
    of 0:
      toChars(path, panel.path_scene)
      panel.storeScene(scene, now)
    of 4:
      panel.openScene(scene, camera, HISTORY_DESKTOP, now)
      removeFile(path)
    else: discard
  of 4:
    # Scroll drawer to its foot, since open rows push heading of list out of it.
    if phase == 0: window.pointAt(panel.box_scroller)
    elif phase == 1: window.pushWheel(-100.0)
    elif phase == frames_step - 1: drive.is_list_shut = not panel.is_objects_open
  of 5:
    window.clickIn(panel.boxes_heading[Section.Objects], phase)
    if phase == frames_step - 1: drive.milliseconds = MILLISECONDS_ACT
  of 6..12:
    # Shut drawer, which shuts section too.
    window.clickIn(panel.box_brand, count - 6*frames_step)
    if step == 12 and phase == frames_step - 1: drive.milliseconds_shut = MILLISECONDS_ACT
  else: discard


proc driveGlide(
  drive: var GlideDrive; window: Window; panel: Panel; camera: Camera; count_drawn: int
) =
  ## Scroll drawer by notch of wheel, by part of one and by arrow, for `--drive-glide`.
  ##   Two sections stand open, so drawer has way to go.
  ##     Diagnostics stays shut: figure in it that wraps moves field below, on slow machine.
  ##   Click on heading leaves pointer over drawer, and Tab after it brings keyboard into drawer.
  ##   Field of lens then opens at foot, leaves pointer as drawer goes up, and comes back under it.
  ##     Same run of wheel turns on there, and one more turn comes once that run has ended.
  ##     Frame then hears turn up and half of one down, which move neither number nor drawer.
  const
    frame_brand = 3  # Past startup, so first frame's layout has settled.
    frame_heading = frame_brand + 3 + FRAMES_SLIDE_DRAWER  # Drawer has slid in.
    sections = [Section.View, Section.Apply]  # Lower one first, both in view.
    frame_first = frame_heading + len(sections) * FRAMES_SLIDE_DRAWER
  window.clickIn(panel.box_brand, count_drawn - frame_brand)
  for index, section in sections:
    window.clickIn(
      panel.boxes_heading[section], count_drawn - frame_heading - index * FRAMES_SLIDE_DRAWER
    )
  let count = count_drawn - frame_first
  if count notin 0 ..< AskGlide.toSeq.len*FRAMES_GLIDE_DRIVEN: return

  # Read frame before, then ask in this one.
  let
    (asked, phase) = (AskGlide(count div FRAMES_GLIDE_DRIVEN), count mod FRAMES_GLIDE_DRIVEN)
    top = float(panel.boxes_heading[Section.Diagnostics][1])
  if phase == 0: drive.top = top
  drive.moves[asked][phase] = drive.top - top
  case asked
  of AskGlide.Notch:
    if phase == 0: window.pushWheel(-1.0)
  of AskGlide.Part:
    if phase == 0: window.pushWheel(-0.5)
  of AskGlide.Crumbs:
    if phase < CRUMBS_GLIDE_DRIVEN: window.pushWheel(-TURN_CRUMB_DRIVEN)
  of AskGlide.Tab:
    if phase in 0..1: window.pushKey(Scancode.Tab, 9'u32, 0, is_down = phase == 0)
  of AskGlide.Arrow:
    if phase in 0..1: window.pushKey(Scancode.Down, 1073741905'u32, 0, is_down = phase == 0)
  of AskGlide.Foot:
    if phase == 0: window.pushWheel(-100.0)
  of AskGlide.Lens:
    window.clickIn(panel.box_lens, phase)
    if phase < FRAMES_GLIDE_DRIVEN - 1: return
    (drive.box_lens, drive.degrees[0]) = (panel.box_lens, camera.degrees_field_of_view)
  of AskGlide.Up:
    if phase == 0: window.pointAt(drive.box_lens, at_x = -0.05)  # Beside field, still over drawer.
    elif phase == 1: window.pushWheel(1.0)
  of AskGlide.Back:
    if phase == 0: window.pointAt(drive.box_lens)
    elif phase == 1: window.pushWheel(-1.0)
  of AskGlide.Again:
    if phase == 0:
      drive.is_lens_back = panel.box_lens == drive.box_lens
      window.pushWheel(-1.0)
    drive.degrees[1] = camera.degrees_field_of_view
  of AskGlide.Rest: discard
  of AskGlide.Rested:
    if phase == FRAMES_GLIDE_DRIVEN div 2: window.pushWheel(-1.0)  # Well past end of run.
    drive.degrees[2] = camera.degrees_field_of_view
  of AskGlide.Tremble:
    if phase == 0:
      window.pushWheel(1.0)
      window.pushWheel(-0.5)
    drive.degrees[3] = camera.degrees_field_of_view


when defined(windows):
  proc driveOutside(
    drive: var OutsideDrive; window: Window; panel: Panel; camera: Camera; count_drawn: int
  ) =
    ## Open drawer, scroll it and step number by mouse of Windows, for `--drive-outside`.
    ##   Each ask waits for its change and for rest after it, since Windows carries acts between
    ##     frames. So no ask counts on frame that act arrives in.
    ##   Pointer reaches box some frames before button goes down, as hand brings it.
    const
      frame_first = 3  # Past startup, so first frame's layout has settled.
      frame_down = 8
      frame_up = 16
      frames_still = 30  # Take drawer that stood for so many as come to rest.
      frames_most = 300  # Wait so long for change, then give up.
    if count_drawn < frame_first or drive.is_over: return
    let
      read = ReadOutside(
        boxes: [panel.boxes_heading[Section.Diagnostics], panel.box_lens],
        degrees: camera.degrees_field_of_view, is_typing: gui.isTyping(),
      )

    # Keep what last ask changed, and begin next one once that came to rest.
    if drive.count_begun > 0:
      let ask = AskOutside(drive.count_begun - 1)
      inc drive.frames
      if read != drive.reads[ask][true]:
        if drive.frames_changed[ask][false] == 0: drive.frames_changed[ask][false] = drive.frames
        drive.frames_changed[ask][true] = drive.frames
        drive.reads[ask][true] = read
      let
        is_changed = drive.frames_changed[ask][false] > 0
        is_still = drive.frames - drive.frames_changed[ask][true] >= frames_still
      drive.is_over = (not is_changed and drive.frames >= frames_most) or
          (is_changed and is_still and ask == AskOutside.high)
      if drive.is_over: return
      if is_changed and is_still: (drive.count_begun, drive.frames) = (drive.count_begun + 1, 0)
    else: drive.count_begun = 1
    let ask = AskOutside(drive.count_begun - 1)
    if drive.frames == 0: drive.reads[ask] = [read, read]

    # Act by mouse of system: pointer first, then button or wheel.
    let box =
      case ask
      of AskOutside.Brand: panel.box_brand
      of AskOutside.View, AskOutside.Notch, AskOutside.Foot: panel.boxes_heading[Section.View]
      of AskOutside.Lens, AskOutside.Step: panel.box_lens
    if drive.frames == 0:
      let place = window.placeOnScreen(box[0] + 0.5 * box[2], box[1] + 0.5 * box[3])
      outside.movePointer(place.x, place.y)
    elif ask in {AskOutside.Notch, AskOutside.Foot, AskOutside.Step}:
      if drive.frames == frame_down: outside.turnWheel(if ask == AskOutside.Foot: -20 else: -1)
    elif drive.frames == frame_down:
      if ask == AskOutside.low:
        drive.is_behind = (window.getWindowFlags and WINDOW_INPUT_FOCUS) == 0
      outside.pressButton()
    elif drive.frames == frame_up: outside.releaseButton()


func quoted(node, key: string): string =
  ## Read text that node holds under key, as library quotes it; empty where it holds none.
  let at = node.find(key & ": \"")
  if at < 0: return
  var index = at + key.len + 3
  while index < node.len and node[index] != '"':
    if node[index] == '\\': inc index
    result.add node[index]
    inc index


func toNodes(tree: string): seq[NodeRead] =
  ## Read each node of tree that library wrote, e.g. `(#2, Node { role: Button, label: "grid" })`.
  const opening = ", Node { role: "
  for piece in tree.split("(#")[1..^1]:
    let at = piece.find(opening)
    if at < 0: continue
    let rest = piece[at+opening.len..^1]
    result.add (
      id: piece[0..<at].parseBiggestUInt, role: rest[0..<rest.find({',', ' '})],
      name: rest.quoted("label"), value: rest.quoted(" value"), told: rest.quoted("description"),
      rest: rest,
    )


func idsWithin(text, opening: string): seq[uint64] =
  ## Read names of nodes that follow words, as `#1, #2]`, up to end of their list.
  let at = text.find(opening)
  if at < 0: return
  for name in text[at+opening.len..^1].split(", "):
    if not name.startsWith('#'): return
    result.add name[1..^1].split({']', ' '})[0].parseBiggestUInt
    if ']' in name: return


func idFocused(tree: string): uint64 = tree.idsWithin("), focus: ")[0]
  ## Read which node of tree holds keyboard; bracket tells it from focus of selected text.


func strays(tree: string): seq[uint64] =
  ## Name each node that not exactly one other holds, and each that tree names and lacks.
  ##   Library refuses such tree by ending program, and only once screen reader listens.
  let nodes = tree.toNodes
  var held: Table[uint64, int]
  for id in tree.idsWithin("root: "): held[id] = 1
  for node in nodes:
    for id in node.rest.idsWithin("children: ["): held.mgetOrPut(id, 0) += 1
  for node in nodes:
    if held.getOrDefault(node.id) != 1: result.add node.id
    held.del node.id
  for id in held.keys: result.add id
  if nodes.countIt(it.id == tree.idFocused) != 1: result.add tree.idFocused


func roleTold(role: string): string =
  ## Name role as library does, from word that browser logs.
  case role
  of "button": "Button"
  of "Canvas": "Canvas"
  of "checkbox": "CheckBox"
  of "combobox": "ComboBox"
  of "dialog": "Dialog"
  of "group": "Group"
  of "image": "Image"
  of "link": "Link"
  of "navigation": "Navigation"
  of "searchbox": "SearchInput"
  of "spinbutton": "SpinButton"
  of "status": "Status"
  of "tab": "Tab"
  of "tablist": "TabList"
  of "textbox": "TextInput"
  of "tooltip": "Tooltip"
  else: role


func isSaid(node: NodeRead, cells: seq[string]): bool =
  ## Tell whether node says what line of log does: role, name, value, states and description.
  let (role, name, value, states, told) = (cells[5], cells[6], cells[7], cells[8], cells[9])
  # Notice is its own words, which library takes for its name.
  if role == "status": return node.role == role.roleTold and node.name == value
  if node.role != role.roleTold or (node.name, node.value, node.told) != (name, value, told):
    return
  for state in states.split(','):
    if state.len == 0: continue
    let
      (kind, is_on) = (state.split('=')[0], state.endsWith("=true"))
      said =
        case kind
        of "checked", "pressed": "toggled: " & (if is_on: "True" else: "False")
        of "disabled": "is_disabled: true"
        else: &"is_{kind}: {is_on}"
    if said notin node.rest: return
  true


proc saidApart(tree: string): seq[string] =
  ## Name each control that log of frame says and tree of it does not, and each stray of tree.
  let nodes = tree.toNodes
  for line in ($gui.lookKept()).splitLines:
    let cells = line.split('\t')
    if cells[0] == "said" and not nodes.anyIt(it.isSaid(cells)): result.add cells[5..^1].join(" ")
  for id in tree.strays: result.add &"stray {id}"
  # Page hides mark of path from reader, so no line of tree says it.
  if nodes.anyIt(MARK_PATH in [it.name, it.value]): result.add &"mark `{MARK_PATH}`"


const TEXT_HUGE_DRIVEN = "1e300"
  ## Write this into each field of number: double holds it, and not its square.

proc driveSpeech(
  drive: var SpeechDrive; window: Window; panel: Panel; camera: Camera; count_drawn: int
) =
  ## Take place of screen reader for `--drive-speech`: read tree, and ask by it.
  ##   Library writes each tree out, and answers no system here. So run needs no reader, and holds
  ##       neither its bus nor thread that real one asks on.
  const
    frame_first = 3  # Past startup, so first frame's layout has settled.
    frame_slid = frame_first + 2 + FRAMES_SLIDE_DRAWER
    frames_still = 20  # Longer than any reading that panel takes again by itself.
    frame_asked = frame_slid + 2 + frames_still
    frames_step = 5  # Asked in one, answered in it, and told by its end; click takes three.
    texts_refused = ["info", "1e999"]
  if count_drawn < frame_first: return
  if count_drawn == frame_first:
    speech.rehearse()
    return
  let
    tree = speech.treeRehearsed()
    nodes = tree.toNodes
  func named(nodes: seq[NodeRead], name: string): NodeRead =
    ## Find first node of this name; its id is 0 where tree has none.
    for node in nodes:
      if node.name == name: return node
  func numbered(nodes: seq[NodeRead]): NodeRead =
    ## Find first field of number.
    for node in nodes:
      if node.role == "SpinButton": return node
  proc ask(drive: var SpeechDrive; node: NodeRead; ask: gui.Ask; text = "") =
    ## Ask control for this, which `apart` names where tree lacks it.
    if node.id == 0: drive.apart.add &"asked {ask} at {count_drawn}"
    else: speech.askRehearsed(node.id, ask, cstring(text))

  # Open drawer, then hold tree of whole frame to its log, and count trees of still ones.
  case count_drawn
  of frame_first + 1: drive.ask(nodes.named($words(NameTitle)), gui.Ask.Press)
  of frame_slid: gui.lookKeep(true)
  of frame_slid + 1:
    (drive.count_nodes, drive.apart) = (nodes.len, drive.apart & tree.saidApart)
    drive.trees_still = speech.countRehearsed()
  of frame_asked - 1: drive.trees_still = speech.countRehearsed() - drive.trees_still
  else: discard
  if count_drawn < frame_asked: return

  # Ask one thing in each step, and read at next one what it did.
  let
    count = count_drawn - frame_asked
    (step, phase) = (count div frames_step, count mod frames_step)
    axes = nodes.named($words(NameChipAxes))
    search = nodes.named($words(SayListSearch))
    colour = nodes.named($words(NameRowInk))
    apply = nodes.named($words(NameHeadApply))
  if step == 14: window.clickIn(panel.box_bar, phase)
  if step in [12, 15] and phase in 0..1:
    window.pushKey(Scancode.Tab, 9'u32, 0, is_down = phase == 0)
  if phase != 0: return
  case step
  of 0, 1:
    drive.are_axes_shown[step] = panel.is_axes_shown
    drive.are_axes_said[step] = "toggled: True" in axes.rest
    if step == 0: drive.ask(axes, gui.Ask.Press) else: drive.ask(search, gui.Ask.Focus)
  of 2:
    # Type as person does, so what reader writes lands over text that field holds already.
    drive.is_focus_said = tree.idFocused == search.id
    drive.counts_shown[0] = panel.count_shown
    window.typeText("zz")
  of 3: drive.ask(search, gui.Ask.Write, TEXT_SEARCH_DRIVEN)
  of 4:
    (drive.counts_shown[1], drive.text_said) = (panel.count_shown, search.value)
    drive.ask(
      nodes.named(actSaid(LANGUAGE_WINDOW, NameRowEdit, TEXT_SEARCH_DRIVEN)), gui.Ask.Press
    )
  of 5..8:
    drive.values[step - 5] = nodes.numbered.value
    case step
    of 5: drive.ask(nodes.numbered, gui.Ask.Raise)
    of 6, 7: drive.ask(nodes.numbered, gui.Ask.Write, texts_refused[step - 6])
    else: drive.ask(colour, gui.Ask.Press)
  of 9, 10:
    drive.are_lists_open[step - 9] = "is_expanded: true" in colour.rest
    # Open longest section last, so drawer scrolls and wears thumb.
    drive.ask(
      if step == 9: colour else: nodes.named($words(NameHeadDiagnostics)), gui.Ask.Press
    )
  of 11, 13, 16:
    for node in nodes:
      if node.id == tree.idFocused and step > 11: drive.names_tabbed[ord(step == 16)] = node.name
    if step < 16: drive.ask(apply, gui.Ask.Focus)
    # Edit form stands open, so view section adds its own fields of number to that one's.
    else: drive.ask(nodes.named($words(NameHeadView)), gui.Ask.Press)
  of 12, 14, 15: discard
  else:
    # Write huge number into each field in turn, and read camera one step later.
    let fields = nodes.filterIt(it.role == "SpinButton")
    if step - 18 in 0..<fields.len:
      let eye = camera.eyeWorld
      if (eye.x + eye.y + eye.z).classify notin {fcNan, fcInf, fcNegInf}: inc drive.counts_huge[1]
    if step - 17 in 0..<fields.len:
      drive.ask(fields[step-17], gui.Ask.Write, TEXT_HUGE_DRIVEN)
      inc drive.counts_huge[0]


const PIXELS_ROUNDED_SCROLL = 0.5
  ## Bound how far head of list may stand past edge of its view, once it is brought there.
  ##   Dear ImGui scrolls by whole pixels, and rows above list can end within one.

proc driveReveal(
  drive: var RevealDrive; window: Window; panel: var Panel; scene: var Scene;
  camera: var Camera; count_drawn: int; now: float; is_under: bool
) =
  ## Shut list and drawer, press menu's `edit` over object far down list, then do same for `add`,
  ##     for `--drive-reveal`.
  ##   Each press is click on button's own box, so wiring is driven too.
  ##   `is_under` leaves both open, and opens diagnostics, which push list below foot of drawer.
  ##   Then fill scene while `add` still composes, and save, which has no room to land in.
  const
    frame_first = 150  # Once every object of filled scene has appeared.
    frames_step = FRAMES_SLIDE_DRAWER + 8  # Click takes three frames, and drawer slides after it.
  let step = count_drawn - frame_first
  if step notin 0..<9*frames_step: return
  let
    phase = step mod frames_step
    foot = panel.box_drawer[1] + panel.box_drawer[3]
  func isHidden(panel: Panel): bool =
    ## Tell whether reader sees no row before press.
    if is_under: panel.boxes_heading[Section.Objects][1] > foot
    else: not (panel.drawer.is_open or panel.sections[Section.Objects].is_open)
  proc read(drive: var RevealDrive; panel: Panel; is_adding: bool) =
    ## Read where row stands against view of list, once press has landed.
    drive.is_shown[is_adding] = panel.is_objects_open and panel.drawer.is_open
    let top = panel.top_rows
    drive.tops_view[is_adding] = [top, top + float(panel.box_rows[3])]
    drive.tops_row[is_adding] = if is_adding: [0.0, 0.0] else: panel.tops_row_open
    let region = panel.box_rows
    drive.is_answered[is_adding] =
      panel.frames_row_wanted == 0 and
          region[1] >= panel.box_scroller[1] and region[1] + region[3] <= foot
  case step div frames_step
  of 0:
    if not is_under: window.clickIn(panel.boxes_heading[Section.Objects], phase)
  of 1:
    if is_under: window.clickIn(panel.boxes_heading[Section.Diagnostics], phase)
  of 2:
    if not is_under: window.clickIn(panel.box_brand, phase)
  of 5:
    # Bring head of drawer back into view by wheel, over sections above list.
    if not is_under: window.clickIn(panel.boxes_heading[Section.Objects], phase)
    elif phase == 0: window.pointAt(panel.box_scroller)
    elif phase == 1: window.pushWheel(1.0e4)
  of 6:
    if not is_under: window.clickIn(panel.box_brand, phase)
  of 3:
    # Bring camera to pick at once, since menu follows picked object while view turns to it.
    panel.tween_camera.settle(camera)
    if phase != 0: return
    drive.is_hidden[false] = panel.isHidden
    # Oldest object stands in view, so menu hangs over it, and at foot of list.
    panel.selection.selectOnly(panel.handles_shown[0])
    panel.showSelectionMenu()
  of 4:
    window.clickIn(panel.box_menu_edit, phase)
    if phase < frames_step - 1: return
    drive.read(panel, is_adding = false)
    # Leave edit, and room for one object, for `add`.
    panel.session = none(EditSession)
    panel.selection.clear()
    scene.removeObject(panel.handles_shown[1])
  of 7:
    if phase == 0: drive.is_hidden[true] = panel.isHidden
    window.clickIn(panel.box_add, phase)
  of 8:
    if phase != 0: return
    drive.read(panel, is_adding = true)
    drive.is_shown[true] =
      drive.is_shown[true] and panel.session.isSome and panel.session.get.handle.isNone
    discard scene.addObject(Position().toMultivector, "last", Ink.Rose, now)
    panel.saveSession(scene, camera, HISTORY_DESKTOP, now)
    (drive.message_full, drive.is_composing_kept) = (panel.message.toText, panel.session.isSome)
  else: discard


const  #  Fix script of `--drive-alike`, and where pointer waits between its acts.
  FILE_SCRIPT_ALIKE = "script.txt"  ## Name script in directory that run is given.
  FRAMES_ACT_ALIKE = 60  ## Give each act half second of scripted clock, past every slide.
  PLACE_AWAY_ALIKE = [1200.0'f32, 120.0'f32]
    ## Hold pointer here, over sky that holds no object, so nothing is lit.
  TOP_AWAY_ALIKE = 90.0'f32  ## Hold it this far down narrower window, in middle of its width.
  FRAMES_TAB_ALIKE = 4  ## Give each press of Tab this many, for scroll and ring to land.
  KEYS_ALIKE = [
    ("Backspace", Scancode.Backspace, 8'u32), ("Escape", Scancode.Escape, 27'u32),
    ("/", Scancode.Slash, uint32(ord('/'))),
    ("Tab", Scancode.Tab, 9'u32), ("Enter", Scancode.Return, 13'u32),
    ("Home", Scancode.Home, 1073741898'u32), ("End", Scancode.End, 1073741901'u32),
    ("ArrowRight", Scancode.Right, 1073741903'u32), ("ArrowLeft", Scancode.Left, 1073741904'u32),
    ("ArrowDown", Scancode.Down, 1073741905'u32), ("ArrowUp", Scancode.Up, KEYCODE_UP),
    ("Delete", Scancode.Delete, 127'u32), ("F4", Scancode.F4, KEYCODE_F4),
    ("PageDown", Scancode.PageDown, 1073741902'u32), ("PageUp", Scancode.PageUp, 1073741899'u32),
    ("a", Scancode.A, uint32(ord('a'))), ("c", Scancode.C, uint32(ord('c'))),
    ("o", Scancode.O, uint32(ord('o'))), ("v", Scancode.V, uint32(ord('v'))),
    ("x", Scancode.X, uint32(ord('x'))),
    ("y", Scancode.Y, uint32(ord('y'))), ("z", Scancode.Z, uint32(ord('z'))),
  ]
    ## List keys that script names, as page's walk spells them, with code of each.
    ##   Letter goes with modifier, or finds entry of list: `Type` writes text into field.
  MODIFIERS_ALIKE = [
    ("Control+", Scancode.ControlLeft, KEYCODE_CONTROL, MODIFIER_CONTROL),
    ("Shift+", Scancode.ShiftLeft, KEYCODE_SHIFT, MODIFIER_SHIFT_LEFT),
    ("Alt+", Scancode.AltLeft, KEYCODE_ALT, MODIFIER_ALT),
  ]
    ## List what opens name of key that is pressed while modifier is held, in their order.
    ##   Modifier goes down before its key and up after it, as hand presses it.
    ##     Key that goes up with modifier alone leaves it held, and Dear ImGui then drops text.

func toSteps(script: string): seq[StepAlike] =
  ## Read script: one step to line, as act, text and index, parted by tabs.
  ##   Line of no act speaks to comparison alone, as `alone` does.
  for line in script.splitLines:
    let cells = line.split('\t')
    for act in ActAlike:
      if cells[0] != $act: continue
      result.add StepAlike(
        act: act, text: cells[1],
        index: if cells.len > 2 and cells[2].isFigure: cells[2].parseInt else: 0,
      )


proc boxesNamed(step: StepAlike): seq[array[4, cfloat]] =
  ## List each box that step can mean, among what frame before drew, from top left on.
  for line in ($gui.lookKept()).splitLines:
    let cells = line.split('\t')
    if step.act == ActAlike.Tick and cells[0] != "tick": continue
    if step.act != ActAlike.Tick and (cells[0] != "text" or cells[^1] != step.text): continue
    result.add [
      cfloat(cells[1].parseFloat), cfloat(cells[2].parseFloat), cfloat(cells[3].parseFloat),
      cfloat(cells[4].parseFloat),
    ]
  result.sort(proc(a, b: array[4, cfloat]): int = cmp((a[1], a[0]), (b[1], b[0])))


proc boxOfStep(step: StepAlike): Option[array[4, cfloat]] =
  ## Find box that step clicks.
  let boxes = step.boxesNamed
  if step.index in 0..boxes.high: some(boxes[step.index]) else: none(array[4, cfloat])


proc followBox(step: StepAlike, aimed: array[4, cfloat]): array[4, cfloat] =
  ## Find where box that pointer was aimed at stands now.
  ##   Figure over row can take second line between aim and press, and then row stands lower.
  result = aimed
  var apart_least = Inf
  for box in step.boxesNamed:
    let apart = hypot(float(box[0] - aimed[0]), float(box[1] - aimed[1]))
    if apart < apart_least: (result, apart_least) = (box, apart)


proc stopKept(index: int): string =
  ## Read ring that frame before drew as line for stop of keyboard, with no box where none stood.
  result = &"stop\t0\t0\t0\t0\t{index}\n"
  for line in ($gui.lookKept()).splitLines:
    let cells = line.split('\t')
    if cells[0] == "ring": result = "stop\t" & cells[1..4].join("\t") & &"\t{index}\n"


func miss(drive: var AlikeDrive, step: StepAlike) =
  ## Note step that found nothing: in log where chance wrote script, and as fault elsewhere.
  if drive.is_chance:
    drive.stops.add &"missed\t0\t0\t0\t0\t{step.act} {step.text} {step.index}\n"
  else: drive.missed.add &"{step.act} `{step.text}` {step.index}"


proc isTurning(step: StepAlike): bool =
  ## Tell whether step presses key that turns or slows view while it is held.
  ##   Control does neither while text is marked.
  const openings = ["Arrow", "Shift+Arrow", "Shift+Home"]
  step.act == ActAlike.Key and (
    openings.anyIt(step.text.startsWith(it)) or
    (step.text.startsWith("Control") and not isMarked())
  )


proc pushAway(window: Window) =
  ## Bring pointer to rest where nothing lights up, as page's walk does.
  let width = gui.viewportWidth()
  if width > PLACE_AWAY_ALIKE[0]: window.pushPointer(PLACE_AWAY_ALIKE[0], PLACE_AWAY_ALIKE[1])
  else: window.pushPointer(0.5'f32 * width, TOP_AWAY_ALIKE)


proc driveAlike(
  drive: var AlikeDrive; window: Window; panel: Panel; directory: string; count_drawn: int
) =
  ## Take one frame of script that page walks too, for `--drive-alike`.
  ##   Each act finds its place in log of frame before, by words that person reads there.
  ##   Step ends once its slides are over and camera has arrived.
  const frame_first = 4  # Past startup, so first frame's layout has settled.
  if count_drawn == 0:
    let script = readFile(directory / FILE_SCRIPT_ALIKE)
    drive.steps = script.toSteps
    drive.is_chance = script.startsWith("chance\t")  # `MARK_CHANCE` of `tools/alike.nim`.
    drive.frames_act = FRAMES_ACT_ALIKE
    gui.restSeconds(0.0)
    gui.caretBlinks(false)
    when speech.IS_SPEAKING: speech.rehearse()
  if count_drawn <= frame_first: drive.frame = frame_first + 1
  if drive.index > drive.steps.high: return
  let phase = count_drawn - drive.frame
  if phase < 0:
    if phase == -2: window.pushAway()
    gui.lookKeep(true)
    return
  let step = drive.steps[drive.index]
  # Keep key that turns view from it, where chance presses one: page holds it for no time.
  if phase == 0:
    drive.is_kept = drive.is_chance and step.isTurning and not gui.isTyping() and
      not gui.isFocused()
    if drive.is_kept: drive.miss(step)
  case (if drive.is_kept: ActAlike.Rest else: step.act)
  of ActAlike.Tap:
    if phase == 0:
      let box = boxOfStep(step)
      drive.is_met = box.isSome
      if box.isNone: drive.miss(step)
      else: drive.fingers = @[ScreenPosition(
        x: float(box.get[0] + 0.5 * box.get[2]), y: float(box.get[1] + 0.5 * box.get[3])
      )]
    if drive.is_met and phase in [0, 2]:
      window.pushFinger(
        if phase == 0: EventKind.FingerDown else: EventKind.FingerUp, drive.fingers[0]
      )
  of ActAlike.Touch, ActAlike.Slide, ActAlike.Raise:
    if phase == 0:
      if step.act != ActAlike.Raise:
        let places = step.text.splitWhitespace.mapIt(it.parseFloat)
        drive.fingers.setLen(places.len div 2)
        for index, finger in drive.fingers.mpairs:
          finger = ScreenPosition(x: places[2 * index], y: places[2 * index + 1])
      for index, finger in drive.fingers:
        let kind = case step.act
          of ActAlike.Touch: EventKind.FingerDown
          of ActAlike.Slide: EventKind.FingerMotion
          else: EventKind.FingerUp
        window.pushFinger(kind, finger, id = uint64(index + 1))
  of ActAlike.Click, ActAlike.Over, ActAlike.Tick:
    case phase
    of 0:
      let box = boxOfStep(step)
      if box.isSome: window.pointAt(box.get)
      else: drive.miss(step)
      drive.is_met = box.isSome
      drive.box_aimed = box.get(default(array[4, cfloat]))
    of 2, 3:
      if drive.is_met and step.act != ActAlike.Over:
        let box = step.followBox(drive.box_aimed)
        if box != drive.box_aimed: window.pointAt(box)
        drive.box_aimed = box
        window.pushButton(is_down = phase == 2)
    of 5:
      if drive.is_met and step.act != ActAlike.Over: window.pushAway()
    else: discard
  of ActAlike.Shut:
    if phase == 0:
      drive.is_met = gui.isPopupOpen()
      if not drive.is_met: drive.miss(step)
    if drive.is_met and phase in 0..1:
      pushKey(window, Scancode.Escape, 27'u32, 0, is_down = phase == 0)
  of ActAlike.Copy:
    if phase == 0: setClipboardText(cstring(step.text.replace("\\n", "\n")))
  of ActAlike.Key:
    var (name, modifiers) = (step.text, 0'u16)
    for (opening, scancode, keycode, modifier) in MODIFIERS_ALIKE:
      if not name.startsWith(opening): continue
      name.removePrefix(opening)
      modifiers = modifiers or modifier
      if phase == 0: pushKey(window, scancode, keycode, modifiers, is_down = true)
    let rank = KEYS_ALIKE.mapIt(it[0]).find(name)
    if phase == 0 and rank < 0: drive.missed.add &"key `{step.text}`"
    if phase in 0..1 and rank >= 0:
      let (_, scancode, keycode) = KEYS_ALIKE[rank]
      pushKey(window, scancode, keycode, modifiers, is_down = phase == 0)
    if phase == 1:
      for (_, scancode, keycode, modifier) in MODIFIERS_ALIKE:
        if (modifiers and modifier) == 0: continue
        modifiers = modifiers and not modifier
        pushKey(window, scancode, keycode, modifiers, is_down = false)
  of ActAlike.Type:
    # Type one letter in each frame, as page's walk and hand do; all at once where act is shorter.
    #   Field that opens list hears key, and one that takes text hears text.
    let count = step.text.runeLen
    if gui.isPopupOpen() or not gui.isTyping():
      let rank = if phase < count: KEYS_ALIKE.mapIt(it[0]).find($step.text[phase]) else: -1
      if rank >= 0:
        let (_, scancode, keycode) = KEYS_ALIKE[rank]
        for is_down in [true, false]: pushKey(window, scancode, keycode, 0, is_down = is_down)
    elif count > drive.frames_act:
      if phase == 0: window.typeKeyed(cstring(drive.steps[drive.index].text))
    elif phase < count:
      drive.letter = step.text.runeStrAtPos(phase)
      window.typeKeyed(cstring(drive.letter))
  of ActAlike.Move:
    let place = step.text.splitWhitespace.mapIt(cfloat(it.parseFloat))
    if phase == 0: window.pushPointer(place[0], place[1])
  of ActAlike.Wheel:
    if phase == 0: window.pushWheel(step.text.parseFloat)
  of ActAlike.Clicks:
    # Let each press stand two frames, so all fall within time that Dear ImGui counts as one.
    if phase < 4 * step.text.parseInt and phase mod 2 == 0:
      window.pushButton(is_down = phase mod 4 == 0)
  of ActAlike.Press, ActAlike.Lift:
    # Hold shift around press alone, as `left shift` asks: down frame before it, up frame after.
    let is_shifted = step.text.endsWith(" shift")
    drive.button =
      if step.text.startsWith("right"): MouseButton.Right
      elif step.text.startsWith("middle"): MouseButton.Middle
      else: MouseButton.Left
    if is_shifted and phase in [0, 2]:
      pushKey(
        window, Scancode.ShiftLeft, KEYCODE_SHIFT,
        (if phase == 0: MODIFIER_SHIFT_LEFT else: 0'u16), is_down = phase == 0,
      )
    if phase == ord(is_shifted):
      window.pushButton(is_down = step.act == ActAlike.Press, drive.button)
  of ActAlike.Travel:
    let
      count = step.text.parseInt
      (stop, frame) = (phase div FRAMES_TAB_ALIKE, phase mod FRAMES_TAB_ALIKE)
    if frame == 0 and stop > 0: drive.stops.add stopKept(drive.stops.len)
    if stop < abs(count) and frame in 0..1:
      # Let go of shift with its key, or next press of mouse would stretch what is marked.
      let is_shifted = count < 0 and frame == 0
      pushKey(
        window, Scancode.Tab, 9'u32, (if is_shifted: MODIFIER_SHIFT_LEFT else: 0'u16),
        is_down = frame == 0,
      )
  of ActAlike.Size:
    let size = step.text.splitWhitespace.mapIt(it.parseInt)
    if phase == 0: window.sizeWindow(size[0], size[1])
    if phase == drive.frames_act div 2: window.pushAway()
  of ActAlike.Pace, ActAlike.Rest, ActAlike.State: discard
  gui.lookKeep(true)


proc keepAlike(
  drive: var AlikeDrive; panel: Panel; scene: Scene; directory: string; count_drawn: int
) =
  ## Write log and picture of frame where script names state, and move on once step has ended.
  ##   Runs after frame is drawn and before buffers swap, as `exportFrame` does.
  if drive.index > drive.steps.high or count_drawn < drive.frame: return
  let
    step = drive.steps[drive.index]
    frames = case step.act
      of ActAlike.State: 0
      of ActAlike.Rest: step.text.parseInt
      of ActAlike.Travel: abs(step.text.parseInt) * FRAMES_TAB_ALIKE
      of ActAlike.Pace: 0
      else: drive.frames_act
    is_settled = drive.frames_act == FRAMES_ACT_ALIKE  # No slide is shown under way.
  # Wait for notice that goes by itself, since page's walk shows none under way either.
  if step.act == ActAlike.State and is_settled and
    panel.isMessageTurning(float(count_drawn) * SECONDS_FRAME_DRIVEN): return
  if step.act == ActAlike.Pace: drive.frames_act = step.text.parseInt
  if step.act == ActAlike.State:
    let keyed =
      if gui.isTyping() or gui.isFocused() or gui.isPopupOpen(): "control" else: "view"
    writeFile(
      directory / "window" / step.text & ".txt",
      $gui.lookKept() & &"pointer\t0\t0\t0\t0\t{gui.pointerShape()}\n" &
      &"keys\t0\t0\t0\t0\t{keyed}\n" &
      (if isMarked(): &"marked\t0\t0\t0\t0\t{panel.textMarked(scene).toLogged}\n" else: "") &
      drive.stops.join,
    )
    when speech.IS_SPEAKING:
      for said in speech.treeRehearsed().saidApart: drive.apart.add &"{step.text}: {said}"
    drive.stops.setLen(0)
    discard exportFrameOrQuit(directory / "window" / step.text & ".png")
  # Wait for camera to arrive, but where script asks to see it under way.
  let is_carried = is_settled and
    panel.tween_camera.goal.isSome and not panel.tween_camera.is_arrived
  if count_drawn - drive.frame < frames or is_carried: return
  inc drive.index
  drive.frame = count_drawn + 1


const KEYS_UNDO_DRIVEN = [
  (Scancode.Right, uint32(1073741903), 0'u16, true),  # SDLK_RIGHT, no modifier: orbit.
  (Scancode.Right, uint32(1073741903), 0'u16, false),
  (Scancode.Up, uint32(1073741906), 0'u16, true),  # SDLK_UP: rise.
  (Scancode.Up, uint32(1073741906), 0'u16, false),
  (Scancode.Z, uint32(ord('z')), MODIFIER_CONTROL, true),  # Undo under test.
  (Scancode.Z, uint32(ord('z')), MODIFIER_CONTROL, false),
]  ## List keys `--drive-undo` sends after construction lands.
  ##   Orbit and rise, held frame each, then undo.
  ##     Far enough that view left there cannot be mistaken for one construction was made from.
  ##   Scancode, keycode, modifiers, down or up.
  ##   Every press is paired with release: arrow left down orbits every frame.
  ##     So undo restores view and still-held key takes it away again.

proc driveUndo(
  window: Window; scene: Scene; camera: Camera; width, height, count_drawn: int; scale: DrawExtent
) =
  ## Drive construction drag onto second object, orbit well away, then undo, one step per frame.
  ##   For `--drive-undo`.
  ##   Point is view: undo puts camera back where construction was made from.
  ##     Only way to see that through key wiring, panel and tween is to look at frames.
  ##     Frame 6 shows view built from, 10 how far orbit went, 12 or later where undo left it.
  ##       Frames 6 and 12 should match.
  ##   Posted to SDL's queue, split across frames, for reasons `driveDrag` and `driveSelect` give.
  ##     Same warning about byte-comparing holds.
  const
    frame_first = 2  # Past startup, so first frame's layout has settled.
    steps_drag = 4  # Reach source, press, reach target, release.
    lut_handle_by_step = [0, 0, 1, 1]
  let step = count_drawn - frame_first
  if step < 0: return

  if step < steps_drag:
    let handle = lut_handle_by_step[step]
    if not scene.isAlive(handle): return
    let anchor = anchorFor(scene[handle].geometry, scene[handle].anchorOverride, scale)
    if anchor.isNone: return
    let screen = projectToScreen(
      camera.initMatrixViewProjection(width / height), width, height, anchor.get
    )
    if not screen.isInFront: return
    if (step mod 2) == 0:
      var reach = Event(kind: uint32(EventKind.MouseMotion))
      reach.motion.x = cfloat(screen.x)
      reach.motion.y = cfloat(screen.y)
      postEvent(reach)
      return
    var event = Event(
      kind:
        if step == 1: uint32(EventKind.MouseButtonDown)
        else: uint32(EventKind.MouseButtonUp)
    )
    # Press left button, not right.
    #   Right release commits wedge cursor stands in.
    #     Scripted cursor on its target stands in none; left takes proposal.
    event.button.button = uint8(MouseButton.Left)
    postEvent(event)
    return

  # Leave frame of slack after release.
  #   Construction is then committed and its camera aim armed before orbit that overrides
  #   it starts.
  let index = step - steps_drag - 1
  if index notin 0..<len(KEYS_UNDO_DRIVEN): return
  let (scancode, keycode, modifiers, is_down) = KEYS_UNDO_DRIVEN[index]
  pushKey(window, scancode, keycode, modifiers, is_down)


proc positionOverSky(
  scene: Scene; camera: Camera; view_projection: Matrix4; width, height: int
): Option[ScreenPosition] =
  ## Find point on screen where topmost thing under cursor is plane at horizon.
  ##   Scanned rather than hard-coded: which patch is bare sky depends on scene and camera.
  ##     Fixed pixel would quietly start testing something else.
  const step_scan = 40
  let scale = camera.drawExtentFor(height, REACH_SCENE)
  for y in countup(step_scan, height - step_scan, step_scan):
    for x in countup(step_scan, width - step_scan, step_scan):
      let
        at = ScreenPosition(x: float(x), y: float(y))
        handle = pickNearest(scene, camera, scale, view_projection, width, height, at)
      if handle.isSome and scene.geometryAt(handle.get).isHorizonPlane: return some(at)


proc driveSky(scene: var Scene; camera: Camera; width, height, count_drawn: int; now: float) =
  ## Drive left drag across bare sky, then plain click on it, one step per frame.
  ##   For `--drive-sky`.
  ##   Guards one regression pickable horizon plane could cause.
  ##     Drawn as dome over every direction, it is hovered wherever nothing else is.
  ##     Press on it starting drag would stop press on empty space falling through to camera.
  ##     Drag below must turn view and build nothing; click must select sky.
  ##   Posted to SDL's queue, for reason `driveDrag` gives.
  const
    frame_first = 2
    steps_drag = 5  # Reach, press, three frames of travel; release follows.
  # Build own precondition here.
  #   No sky in opening scene, so scan would find nothing and drive would silently do
  #   nothing.
  if count_drawn == frame_first - 1:
    var found_sky = false
    for handle in 0..<scene.bound:
      if scene.isAlive(handle) and scene.geometryAt(handle).isHorizonPlane: found_sky = true
    if not found_sky:
      discard scene.addObject(
        Direction(x: 1, y: 0, z: 0).toMultivector ∧
        Direction(x: 0, y: 1, z: 0).toMultivector ∧
        Direction(x: 0, y: 0, z: 1).toMultivector,
        "sky",
        Ink.Cobalt,
        now,
      )
    return
  let step = count_drawn - frame_first
  if step notin 0 .. steps_drag + 3: return
  let over_sky = positionOverSky(
    scene, camera, camera.initMatrixViewProjection(width / height), width, height
  )
  if over_sky.isNone: return

  var event: Event
  case step
  of 0, steps_drag + 1:  # Reach sky, for drag and then again for click.
    event = Event(kind: uint32(EventKind.MouseMotion))
    event.motion.x = cfloat(over_sky.get.x)
    event.motion.y = cfloat(over_sky.get.y)
  of 1, steps_drag + 2:
    event = Event(kind: uint32(EventKind.MouseButtonDown))
    event.button.button = uint8(MouseButton.Left)
  of steps_drag, steps_drag + 3:
    event = Event(kind: uint32(EventKind.MouseButtonUp))
    event.button.button = uint8(MouseButton.Left)
  else:  # Travel, which orbit reads as turning view.
    event = Event(kind: uint32(EventKind.MouseMotion))
    event.motion.x = cfloat(over_sky.get.x + float(40 * step))
    event.motion.y = cfloat(over_sky.get.y)
    event.motion.xrel = cfloat(40)
  postEvent(event)


const  #  Fix what `--drive-escape` and `--drive-chords` stand up, hold and send.
  LETTERS_STANDING = "HMGEPS"
    ## Spell what stands for Escape to shed, one letter each, in `interaction.BackOut`'s order.
    ##   Help, top menu, gesture, edit, selection menu (P for its pop-up), selection.
    ##     Order is as page's `escape.ts` spells it, so both runs report one sequence.
  LABEL_ESCAPE_DRAGGED = "o"
    ## Spell label of object `--drive-escape` drags from: origin, which opening view centres.
  FRAMES_HELD_CHORDS = 60
    ## Hold each key `--drive-chords` holds this many frames, from rest.
    ##   Half second at `SECONDS_FRAME_DRIVEN`, as page's `keys.ts` holds.


func lettersStanding(panel: Panel, interaction: Interaction): string =
  ## Spell what stands for Escape to shed, as `LETTERS_STANDING` does.
  let flags = [
    panel.help.is_open, panel.is_menu_top_open, interaction.isGesturing, panel.session.isSome,
    panel.is_menu_selection_shown, len(panel.selection) > 0,
  ]
  for i, is_standing in flags:
    if is_standing: result.add LETTERS_STANDING[i]


proc driveEscape(
  drive: var EscapeDrive;
  window: Window;
  panel: var Panel;
  scene: var Scene;
  camera: Camera;
  interaction: Interaction;
  width, height, count_drawn: int;
  scale: DrawExtent;
) =
  ## Stand up everything Escape sheds at once, then press it until nothing stands,
  ##   for `--drive-escape`.
  ##   Drag is real: pointer reaches `o` and presses on it, as reader's would.
  ##   Rest opens through panel's own entries, as `--drive-edit` opens its session.
  ##     Claim is order Escape sheds them in, and each control's way of opening one is check
  ##       of its own.
  ##   One press for each frame, read next frame, once its layout has run.
  ##   One press more than things standing, which must shed nothing.
  ##   Then edit stands again with its colour list open and no navigation cursor.
  ##     That is state pointer leaves it in.
  ##     One press must close list alone.
  const frame_first = 2  # Past startup, so first frame's layout has settled.
  let step = count_drawn - frame_first
  if step < 0: return
  var
    handles: array[OBJECTS_MAX, int]
    (dragged, picked) = (none(int), none(int))
  for position in 0..<scene.handlesCreated(handles):
    if scene[handles[position]].label.toText == LABEL_ESCAPE_DRAGGED:
      dragged = some(handles[position])
    elif picked.isNone:
      picked = some(handles[position])
  if dragged.isNone or picked.isNone: return
  let step_last = 5 + len(LETTERS_STANDING) + 1
  if step == 0:
    # Reach `o`, then press on it next frame, so press reads hover motion moved.
    let anchor = anchorFor(scene[dragged.get].geometry, scene[dragged.get].anchorOverride, scale)
    if anchor.isNone: return
    let screen = projectToScreen(
      camera.initMatrixViewProjection(width / height), width, height, anchor.get
    )
    var reach = Event(kind: uint32(EventKind.MouseMotion))
    reach.motion.window_id = sdl3.windowId(window)
    reach.motion.x = cfloat(screen.x)
    reach.motion.y = cfloat(screen.y)
    postEvent(reach)
  elif step == 1:
    var press = Event(kind: uint32(EventKind.MouseButtonDown))
    press.button.button = uint8(MouseButton.Left)
    postEvent(press)
  elif step == 2:
    panel.selection.selectOnly(picked.get)
    panel.showSelectionMenu()
    panel.beginSession(scene, picked)
    panel.help = initSlide(is_open = true)
    panel.is_menu_top_open = true
  elif step in 3..4: return  # Let layout of both settle.
  elif step <= step_last:
    drive.seen.add lettersStanding(panel, interaction)
    if step == step_last: return
    pushKey(window, Scancode.Escape, 27'u32, 0, true)  # Escape is ASCII escape.
    pushKey(window, Scancode.Escape, 27'u32, 0, false)
  elif step == step_last + 1:
    panel.selection.selectOnly(picked.get)
    panel.beginSession(scene, picked)
  elif step == step_last + 2:
    panel.is_list_ink_forced = true
  elif step == step_last + 3:
    panel.is_list_ink_forced = false  # Opened once; Escape must be what shuts it.
    drive.standing_list[0] = lettersStanding(panel, interaction)
    drive.is_list_open[0] = gui.isPopupOpen()
    pushKey(window, Scancode.Escape, 27'u32, 0, true)
    pushKey(window, Scancode.Escape, 27'u32, 0, false)
  elif step == step_last + 4:
    drive.standing_list[1] = lettersStanding(panel, interaction)
    drive.is_list_open[1] = gui.isPopupOpen()


proc driveChords(
  drive: var ChordDrive;
  window: Window;
  panel: var Panel;
  scene: var Scene;
  camera: Camera;
  count_drawn: int;
  now: float;
) =
  ## Hold space, then control alone, then W under alt, then undo, redo and save by key printed,
  ##   for `--drive-chords`.
  ##   Each hold from rest for `FRAMES_HELD_CHORDS` frames, read frame after its release.
  ##   Last frame of control's hold also reads whether Dear ImGui holds it.
  ##   QWERTZ prints Z where QWERTY prints Y.
  ##     Undo goes at Y's place with Z's print, and redo at Z's place with Y's print.
  ##       Page's `keys.ts` dispatches them same way.
  const
    frame_first = 3  # Past startup, so first frame's layout has settled.
    held = FRAMES_HELD_CHORDS
  let
    step = count_drawn - frame_first
    eye = camera.eyeWorld
    path_image = getTempDir() / "visualiser_drive_chords.png"
  if step == 0:
    removeFile(path_image)  # Drop what broken run left, so that file read is this run's.
    drive.eye_rest = eye
    pushKey(window, Scancode.Space, uint32(ord(' ')), 0, true)
  elif step == held:
    pushKey(window, Scancode.Space, uint32(ord(' ')), 0, false)
  elif step == held + 1:
    drive.eye_raised = eye
    pushKey(window, Scancode.ControlLeft, KEYCODE_CONTROL, MODIFIER_CONTROL, true)
  elif step == 2 * held:
    drive.is_control_read = gui.isControlHeld()
  elif step == 2 * held + 1:
    pushKey(window, Scancode.ControlLeft, KEYCODE_CONTROL, 0, false)
  elif step == 2 * held + 2:
    drive.eye_lowered = eye
    pushKey(window, Scancode.AltLeft, KEYCODE_ALT, MODIFIER_ALT, true)
    pushKey(window, Scancode.W, uint32(ord('w')), MODIFIER_ALT, true)
  elif step == 3 * held + 2:
    pushKey(window, Scancode.W, uint32(ord('w')), MODIFIER_ALT, false)
    pushKey(window, Scancode.AltLeft, KEYCODE_ALT, 0, false)
  elif step == 3 * held + 3:
    drive.eye_alted = eye
    discard scene.addObject(Position(x: 1.0, y: 1.0, z: 1.0).toMultivector, "added", Ink.Rose, now)
    HISTORY_DESKTOP.record(scene, camera)
    drive.count_added = len(scene)
  elif step == 3 * held + 4:
    pushKey(window, Scancode.Y, uint32(ord('z')), MODIFIER_CONTROL, true)
    pushKey(window, Scancode.Y, uint32(ord('z')), MODIFIER_CONTROL, false)
  elif step == 3 * held + 5:
    drive.count_undone = len(scene)
    pushKey(window, Scancode.Z, uint32(ord('y')), MODIFIER_CONTROL, true)
    pushKey(window, Scancode.Z, uint32(ord('y')), MODIFIER_CONTROL, false)
  elif step == 3 * held + 6:
    drive.count_redone = len(scene)
    toChars(path_image, panel.path_export)
    pushKey(window, Scancode.W, uint32(ord('s')), MODIFIER_CONTROL, true)
  elif step == 3 * held + 7:
    drive.is_image_written = fileExists(path_image)
    removeFile(path_image)
    pushKey(window, Scancode.W, uint32(ord('s')), MODIFIER_CONTROL, true, is_repeated = true)
    pushKey(window, Scancode.W, uint32(ord('s')), MODIFIER_CONTROL, false)
  elif step == 3 * held + 8:
    drive.is_image_again = fileExists(path_image)
    removeFile(path_image)


proc verdictDriven(
  options: Options;
  scene: Scene;
  camera, camera_opened, camera_before_slide: Camera;
  interaction: Interaction;
  panel: Panel;
  count_settled: int;
  found_dragging, found_menu_open, is_keyed_before_tab: bool;
  more_seen: MoreSeen;
  wheel_drive: WheelDrive;
  escape_drive: EscapeDrive;
  chord_drive: ChordDrive;
  bulk_drive: BulkDrive;
  fields_drive: FieldsDrive;
  hover_drive: HoverDrive;
  turn_drive: TurnDrive;
  speech_drive: SpeechDrive;
  touch_drive: TouchDrive;
  diagnostics_drive: DiagnosticsDrive;
  list_drive: ListDrive;
  load_drive: LoadDrive;
  picks_drive: PicksDrive;
  acts_drive: ActsDrive;
  glide_drive: GlideDrive;
  outside_drive: OutsideDrive;
  reveal_drive: RevealDrive;
  alike_drive: AlikeDrive;
): int =
  ## Judge what `--drive-*` run reached, and report every check pass or fail.
  ##   Answers with number that failed, for caller to exit on.
  ##   Rule wired to wrong event is invisible to suite calling rule directly; this guards
  ##   wiring.
  ##     `tools/drive/` is other half, reporting in same kind.
  ##   Each verdict belongs to one drive and is asked only where that drive ran.
  ##     What is checked comes from each drive's doc comment.
  var count_failed = 0

  proc report(name: string, is_passing: bool, detail: string) =
    ## Print verdict of one check with its detail, and count it where it fails.
    if not is_passing: inc count_failed
    echo (if is_passing: "  ok   " else: " FAIL  ") & name & " -- " & detail

  # Font face nobody installed is its own verdict, and fires only in run driven without one.
  #   Claim is that run did its scripted work anyway: focus moved.
  #     Focus moving is what `--drive-keys` is for.
  #     Dear ImGui meanwhile had no font face to set interface in.
  if not gui.isFontLoaded():
    report(
      "a font face nobody installed leaves the run standing, and names itself",
      interaction.index_focus.isSome and scene.bound > 0,
      &"focus {interaction.index_focus}, {scene.bound} objects, no font face loaded",
    )

  if options.is_search_driven:
    # Count objects labelled with what was typed, apart from `scene.handlesMatching`.
    #   So list is held to something other than rule it runs.
    #   Label typed is in no kind word, so labels alone are whole count.
    #   Pick made first is labelled otherwise, so it adds one.
    var
      handles: array[OBJECTS_MAX, int]
      labelled = 0
    for position in 0..<scene.handlesCreated(handles):
      if TEXT_SEARCH_DRIVEN in scene[handles[position]].label.toText.toLowerAscii:
        inc labelled
    let
      typed = panel.search.toText
      is_pick_listed = panel.selection.len == 1 and
          panel.selection.at(0) in panel.handles_shown.toOpenArray(0, panel.count_shown - 1)
    report(
      "pressing / and typing narrows the objects list to the objects that answer it",
      typed == TEXT_SEARCH_DRIVEN and labelled >= 1 and panel.count_matched == labelled,
      &"typed `{typed}`, matched {panel.count_matched}, labelled {labelled} of {scene.len}",
    )
    report(
      "an object picked before the search stays listed, though the search does not match it",
      is_pick_listed and panel.count_shown == labelled + 1,
      &"picked {panel.selection.len}, listed {is_pick_listed}, {panel.count_shown} rows",
    )

  # Menu is its own verdict, and fires only in run that opened it.
  #   Claim is that `☰` opens menu with its groups in it.
  #   Claim is also that demo group offers every size `orrery` has.
  #     It offers no sizes written out here.
  #     That keeps it level with browser's, built from `nimDemoScales`.
  if options.is_menu_driven:
    report(
      "the menu opens, and offers the demo at every size the orrery has",
      panel.count_demo_offered == ord(ScaleOrrery.high) + 1,
      &"{panel.count_demo_offered} sizes offered, {ord(ScaleOrrery.high) + 1} in `orrery`",
    )

  # Edit is its own verdict, and fires only in run that asked for it.
  #   Claim is that edit opened on object far out and saved unchanged writes back to bit.
  #     It writes back every coefficient and its radius.
  #   Exact, not approximate: nothing rounding is claim.
  if options.is_edit_driven:
    let expected = PLACE_EDIT_DRIVEN.toMultivector
    var
      found = none(int)
      count_moved = 0
    for handle in 0..<scene.bound:
      if scene.isAlive(handle) and scene[handle].label.toText == LABEL_EDIT_DRIVEN:
        found = some(handle)
    if found.isSome:
      for b in Basis:
        if scene.geometryAt(found.get)[b] != expected[b]: inc count_moved
    let (z_saved, radius_saved) =
      if found.isSome: (scene.geometryAt(found.get)[Basis.E3], scene.radiusAt(found.get))
      else: (NaN, NaN)
    report(
      "an edit opened far out and saved unchanged keeps every coefficient to the bit",
      found.isSome and panel.session.isNone and count_moved == 0 and
      radius_saved == RADIUS_EDIT_DRIVEN,
      &"{count_moved} coefficients moved, z {z_saved:.10f} for {expected[Basis.E3]:.10f}, " &
      &"radius {radius_saved:.10g} for {RADIUS_EDIT_DRIVEN:.10g}",
    )

  # Font faces are their own verdict, and fire only in run that asked for them.
  #   Claim is that every codepoint each role sets draws from glyph, never from `.notdef`.
  #     Glyph comes from some font face merged into that role's (Article X.8).
  #   Each role is asked for every text build writes.
  if options.is_font_faces_driven:
    let codepoints_shown = codepointsShown()
    for face in Face:
      var missing: seq[string]
      for codepoint in codepoints_shown:
        if not gui.hasGlyph(face, uint32(codepoint)): missing.add &"U+{codepoint:04X}"
      let named = if missing.len == 0: "none" else: missing.join(", ")
      report(
        &"every codepoint the {face} font face sets has a glyph, and none draws as .notdef",
        missing.len == 0,
        &"{codepoints_shown.len} codepoints asked, missing {named}",
      )

  # Four roles, four font faces, and every run says so.
  #   Claim is that each role got font face of its own.
  #     It did not fall back to interface font face.
  #   Fallback draws readable panel.
  #     It silently loses distinction between heading, body and notation.
  #     That is exactly failure nobody would see in headless run.
  #   Skipped where interface font face itself is absent, since that run is already reported above.
  #     Asking two questions about one missing directory says nothing new.
  if gui.isFontLoaded():
    let absent = Face.toSeq.filterIt(not gui.isFontFaceLoaded(it))
    report(
      "each type role is drawn in a font face of its own", absent.len == 0,
      &"{absent} of {Face.toSeq} took another one",
    )

  if options.is_key_driven:
    # Check menu Enter opened, with no pointer, hangs centred above its object.
    #   Page's `menus.ts` holds same: bottom middle of box laid out on point core names.
    let
      box = panel.box_menu_selection
      hung = pointMenuHung(
        ScreenPosition(x: panel.anchor_menu_selection[0], y: panel.anchor_menu_selection[1]),
        gui.viewportWidth(),
        gui.viewportHeight(),
        box[2],
        box[3],
      )
      (middle, bottom) = (box[0] + 0.5 * box[2], box[1] + box[3])
    report(
      "a menu opened with no pointer hangs centred above its object",
      panel.is_menu_selection_shown and abs(middle - hung.x) < 1.0 and abs(bottom - hung.y) < 1.0,
      &"bottom middle at ({middle:.1f}, {bottom:.1f}), point hung from " &
        &"({hung.x:.1f}, {hung.y:.1f})",
    )
    # Check traversal, selection and every kind of camera motion.
    #   Through queue and past Dear ImGui's navigation.
    report(
      "the scripted keys reached the view", interaction.index_focus.isSome and
          len(panel.selection) >= 1 and
          abs(camera.azimuth - camera_opened.azimuth) > 1.0e-6 and
          abs(camera.distance - camera_opened.distance) > 1.0e-6,
      &"focus {interaction.index_focus}, selected {len(panel.selection)}, " &
      &"azimuth {camera.azimuth:.4f}, distance {camera.distance:.4f}",
    )
    # Check trailing Tab lands on panel widget, as reader's Tab does; view binds Tab to nothing.
    #   No widget held keys before it, or Tab would not be what landed.
    report(
      "the trailing Tab lands on a panel widget",
      not is_keyed_before_tab and gui.isFocused(),
      &"control focused {is_keyed_before_tab} before, then {gui.isFocused()}",
    )
    # Where pick put pivot is read off ease's own destination, not where slide started.
    #   First held key can land while ease still carries.
    #     Ease then finishes carrying pivot onto what was picked underneath orbit.
    #     See `camera.abandon`.
    #   Read about camera's own view origin, since destination is held about its own.
    let
      destination = panel.tween_camera.destination
      pivot_picked =
        camera.placed(destination).pivot.rebased(destination.origin, camera.originView)
    report(
      "a held key orbited the view, and left the pivot where the pick put it",
      # Script selects before it holds anything, so every held key here orbits.
      #   Both axes are asked for: `w` raises and sideways key turns.
      #     One alone would pass on camera that had lost other.
      #   Orbit after pick must not move pivot off what was picked at all.
      abs(camera.azimuth - camera_before_slide.azimuth) > 1.0e-6 and
      abs(camera.elevation - camera_before_slide.elevation) > 1.0e-6 and
      norm(camera.pivot - pivot_picked) < 1.0e-6,
      &"azimuth {camera_before_slide.azimuth:.4f} -> {camera.azimuth:.4f}, " &
      &"elevation {camera_before_slide.elevation:.4f} -> {camera.elevation:.4f}, " &
      &"pivot {norm(camera.pivot - pivot_picked):.6f} from where pick put it",
    )
    report(
      "every scripted key was let go of again",
      interaction.keys_held.len == 0,
      &"{interaction.keys_held.len} still held",
    )
  if options.is_sky_driven:
    # Check regression pickable horizon plane could cause; see `driveSky`.
    report(
      "a drag across bare sky still turns the view",
      abs(camera.azimuth - camera_opened.azimuth) > 1.0e-6,
      &"azimuth {camera_opened.azimuth:.4f} -> {camera.azimuth:.4f}",
    )
    report(
      "a drag across bare sky builds nothing",
      len(scene) == count_settled,
      &"{len(scene)} objects, settled at {count_settled}",
    )
    report(
      "a click on bare sky selects it",
      len(panel.selection) == 1,
      &"{len(panel.selection)} selected",
    )
  if options.is_undo_driven:
    # Check undo's point, which is view.
    #   Camera back where construction was made from, through key wiring, panel and tween
    #   it has to survive.
    report(
      "undo took the construction back",
      len(scene) == count_settled,
      &"{len(scene)} objects, settled at {count_settled}",
    )
    report(
      "undo brought the view back to where it built from",
      abs(camera.azimuth - camera_opened.azimuth) < 0.2,
      &"azimuth {camera_opened.azimuth:.4f} -> {camera.azimuth:.4f}",
    )
  if options.is_select_driven:
    # Check menu at one, two and three objects, then drag off object it sits over.
    #   Menu swallowing its next press would break that drag.
    report(
      "clicking objects selects them",
      len(panel.selection) >= 1,
      &"{len(panel.selection)} selected",
    )
    report(
      "the menu did not swallow the drag after it",
      found_dragging,
      &"a drag began after the clicks: {found_dragging}",
    )
  if options.is_drag_driven:
    # Check drag caught mid-gesture by design: menu is open, or it has already committed.
    report(
      "a drag from one object onto another opens its choice menu",
      found_dragging and found_menu_open,
      &"dragged {found_dragging}, menu opened {found_menu_open}",
    )
    # Check `more…` opens picker beside pointer that chose it, as page's `menus.ts` holds.
    let wanted = [
      cfloat(more_seen.cursor.x + PIXELS_INSET_MENU_POINTER),
      cfloat(more_seen.cursor.y + PIXELS_INSET_MENU_POINTER),
    ]
    report(
      "more… opens the operation picker beside the pointer that chose it",
      more_seen.is_picking and abs(more_seen.corner[0] - wanted[0]) < 1.0 and
        abs(more_seen.corner[1] - wanted[1]) < 1.0,
      &"picker open {more_seen.is_picking}, corner at ({more_seen.corner[0]:.1f}, " &
        &"{more_seen.corner[1]:.1f}), pointer and inset at ({wanted[0]:.1f}, {wanted[1]:.1f})",
    )
  if options.is_escape_driven:
    # Check one thing shed for each press, in order page's `escape.ts` holds too.
    #   After press k stands what stood before, less first k.
    var (is_ordered, readings) = (len(escape_drive.seen) == len(LETTERS_STANDING) + 2, "")
    for k, letters in escape_drive.seen:
      if letters != LETTERS_STANDING.substr(k): is_ordered = false
      readings.add (if k > 0: " -> " else: "") & (if len(letters) == 0: "-" else: letters)
    report(
      "escape sheds one thing for each press: help, top menu, drag, edit, selection menu, " &
        "selection",
      is_ordered,
      readings,
    )
    # Check Escape closes list pointer opened, and sheds nothing standing under it.
    let (standing, is_open) = (escape_drive.standing_list, escape_drive.is_list_open)
    report(
      "escape closes a list the pointer opened, and sheds nothing under it",
      is_open[0] and not is_open[1] and len(standing[0]) > 0 and standing[1] == standing[0],
      &"list open {is_open[0]} then {is_open[1]}, standing {standing[0]} then {standing[1]}",
    )
  if options.is_chords_driven:
    # Check control alone lowers and alt refuses, and undo and redo read key printed, as
    #   page's `keys.ts` holds. Rate within tenth, as page allows for its own frames.
    let
      raised = chord_drive.eye_raised - chord_drive.eye_rest
      lowered = chord_drive.eye_lowered - chord_drive.eye_raised
      (span_raised, span_lowered) = (norm(raised), norm(lowered))
      cosine = dot(raised, lowered) / (span_raised * span_lowered)
      span_alted = norm(chord_drive.eye_alted - chord_drive.eye_lowered)
    report(
      "control held alone lowers the view, opposite to where space raises it and at its rate",
      span_lowered > 1e-3 and cosine < -1.0 + 1e-9 and abs(span_lowered / span_raised - 1.0) < 0.1,
      &"space {span_raised:.4f} units, control {span_lowered:.4f}, cosine between {cosine:.12f}",
    )
    report(
      "Dear ImGui reads control that the view holds, as control-click into a field needs",
      chord_drive.is_control_read,
      &"gui.isControlHeld {chord_drive.is_control_read}",
    )
    report(
      "a view key held under alt moves nothing",
      span_alted < 1e-9,
      &"eye moved {span_alted:.2e} units",
    )
    report(
      "control with the key printed z undoes, and with the key printed y redoes, on any layout",
      chord_drive.count_undone == chord_drive.count_added - 1 and
        chord_drive.count_redone == chord_drive.count_added,
      &"added to {chord_drive.count_added}, undone to {chord_drive.count_undone}, " &
        &"redone to {chord_drive.count_redone}",
    )
    report(
      "control with the key printed s saves the image, on any layout, and once while it is held",
      chord_drive.is_image_written and not chord_drive.is_image_again,
      &"written {chord_drive.is_image_written}, again {chord_drive.is_image_again}",
    )
  if options.is_wheel_driven:
    # Check wheel over menu zooms view about pick, as page's `wheel.ts` holds.
    #   Pivot read against object's own point in world, so pick and wheel are both judged.
    let
      scale = camera.drawExtentFor(PIXELS_HEIGHT, REACH_SCENE)
      anchor =
        if wheel_drive.handle.isSome:
          anchorFor(
            scene[wheel_drive.handle.get].geometry,
            scene[wheel_drive.handle.get].anchorOverride,
            scale,
          )
        else: none(Position)
      off =
        if anchor.isSome: norm(camera.pivotWorld - anchor.get.toWorld(scale.origin))
        else: Inf
      (before, after) = (wheel_drive.camera_before.distance, camera.distance)
    report(
      "a wheel over the selection menu zooms the view, about the point picked",
      wheel_drive.frame_menu.isSome and wheel_drive.is_over_menu and after < 0.8 * before and
      off < 1.0e-4,
      &"menu reached {wheel_drive.frame_menu.isSome}, pointer over menu " &
      &"{wheel_drive.is_over_menu}; distance {before:.3f} -> {after:.3f}, " &
      &"pivot off the point by {off:.2e}",
    )
    # Check three turns scale distance to pivot by core's rule, as page's `wheel.ts` does.
    #   Browser gives page as many pixels for each as it scrolls panel by.
    let ratio_rule = factorWheel(float(NOTCHES_WHEEL_DRIVEN) * PIXELS_TURN_DRIVEN / PIXELS_NOTCH)
    report(
      "and three turns zoom the desktop as far as the page on the same system",
      before > 0.0 and abs(after / before / ratio_rule - 1.0) < 1.0e-6,
      &"distance to pivot scaled by {after / before:.9f}, rule {ratio_rule:.9f}",
    )
  if options.is_bulk_driven:
    # Check each act on two picked objects is one step of undo, as page's `acts.ts` holds.
    let
      shown_hidden = bulk_drive.shown_hidden
      shown_undone = bulk_drive.shown_undone
    report(
      "hiding two picked objects takes one step of undo, as on the page",
      bulk_drive.picked.isSome and not (shown_hidden[0] or shown_hidden[1]) and
          shown_undone[0] and shown_undone[1],
      &"picked {bulk_drive.picked}; shown after hide {shown_hidden}, after one undo " &
        &"{shown_undone}",
    )
    report(
      "deleting two picked objects takes one step of undo, as on the page",
      bulk_drive.picked.isSome and
          not (bulk_drive.alive_deleted[0] or bulk_drive.alive_deleted[1]) and
          bulk_drive.alive_undone[0] and bulk_drive.alive_undone[1],
      &"standing after delete {bulk_drive.alive_deleted}, after one undo " &
        &"{bulk_drive.alive_undone}",
    )
  if options.is_fields_driven:
    # Check view section's fields hold values past bounds as page's `acts.ts` holds its own.
    #   Dolly scales distance by ratio, so landing reads near limit to rounding of it.
    let
      (zero, below) = (fields_drive.distance_zero, fields_drive.distance_below)
      slack = DISTANCE_LIMIT_NEAR * 1.0e-9
    report(
      "a typed field of view is held inside 10 to 120 degrees, as on the page",
      fields_drive.is_run and fields_drive.degrees_wide == DEGREES_FIELD_OF_VIEW_MOST and
          fields_drive.degrees_narrow == DEGREES_FIELD_OF_VIEW_LEAST,
      &"200 reads {fields_drive.degrees_wide}, 1 reads {fields_drive.degrees_narrow}",
    )
    report(
      "a typed distance at zero or below lands on the near limit, as on the page",
      fields_drive.is_run and abs(zero - DISTANCE_LIMIT_NEAR) <= slack and
          abs(below - DISTANCE_LIMIT_NEAR) <= slack,
      &"0 reads {zero:.6e}, -5 reads {below:.6e}, near limit {DISTANCE_LIMIT_NEAR:.6e}",
    )
    report(
      "and a typed distance past the far limit lands there, as on the page",
      fields_drive.is_run and
          abs(fields_drive.distance_past / DISTANCE_LIMIT_FAR - 1.0) <= 1.0e-9,
      &"1e12 reads {fields_drive.distance_past:.6e}, far limit {DISTANCE_LIMIT_FAR:.6e}",
    )
    report(
      "a typed size is held inside what an object takes, and saves, as on the page",
      fields_drive.radii == [RADIUS_OBJECT_LEAST, RADIUS_OBJECT_LEAST, RADIUS_OBJECT_MOST] and
          fields_drive.radius_saved == some(RADIUS_OBJECT_LEAST),
      &"{RADII_FIELDS_DRIVEN} read {fields_drive.radii}, and 0 saves {fields_drive.radius_saved}",
    )
    const count_numbers_driven = len(NUMBERS_FIELDS_DRIVEN) * (ord(Basis.high) + 1)
    report(
      "a huge number in any coefficient leaves the camera standing, and the object in range " &
        "or marked as no number",
      fields_drive.count_motor_held == count_numbers_driven and
          fields_drive.count_object_held == count_numbers_driven,
      &"camera at {fields_drive.count_motor_held} and object at " &
        &"{fields_drive.count_object_held} of {count_numbers_driven} numbers typed",
    )
  if options.is_hover_driven:
    # Check hover follows ease under still pointer, and drops for whole of held key's move.
    #   Page's `acts.ts` holds same sequence.
    report(
      "hover follows what the camera eases under a still pointer, as on the page",
      hover_drive.picked.isSome and hover_drive.hovered_eased == hover_drive.picked,
      &"picked {hover_drive.picked}, hovered {hover_drive.hovered_eased} once settled",
    )
    report(
      "and an object that is picked wears no second outline for it, as on the page",
      hover_drive.picked.isSome and hover_drive.outlines_eased == 0,
      &"{hover_drive.outlines_eased} outlines of hover and focus",
    )
    report(
      "a held key hides hover for its whole move, and it comes back once the move ends",
      hover_drive.frame_held.isSome and hover_drive.frames_lit == 0 and
          hover_drive.hovered_after == hover_drive.picked,
      &"{hover_drive.frames_lit} of {FRAMES_HELD_HOVER} frames lit mid-move, hovered " &
        &"{hover_drive.hovered_after} after",
    )
    report(
      "the mouse hovers nothing while it is on a control over the view, as on the page",
      hover_drive.hovered_back == hover_drive.picked and hover_drive.hovered_menu.isNone and
          hover_drive.hovered_outside.isNone,
      &"under the menu {hover_drive.hovered_menu}, back {hover_drive.hovered_back}, outside the " &
        &"window {hover_drive.hovered_outside}",
    )
  if options.is_touch_driven:
    let drive = touch_drive
    report(
      "every gesture of the touch run was made",
      drive.stage == TouchStage.high,
      &"reached {drive.stage}",
    )
    report(
      "a finger held on an object fills its outline, then selects it and shows its menu",
      drive.progress_half > 0.1 and drive.progress_half < 0.9 and drive.count_half == 0 and
          drive.count_held == 1 and drive.swell_held == 1.0 and drive.is_menu_held,
      &"half way {drive.progress_half:.2f} full with {drive.count_half} selected, then " &
        &"{drive.count_held}, swollen {drive.swell_held:.2f}, menu {drive.is_menu_held}",
    )
    report(
      "and the selection stands once the finger has lifted, with no hold or hover left",
      drive.count_lifted == 1 and not drive.is_hold_left,
      &"{drive.count_lifted} selected, hold or hover left {drive.is_hold_left}",
    )
    report(
      "a tap adds another object, and a tap on empty space drops them all",
      drive.count_tapped == 2 and drive.count_dropped == 0 and not drive.is_menu_dropped,
      &"{drive.count_tapped} after the tap, {drive.count_dropped} after the next, menu " &
        &"{drive.is_menu_dropped}",
    )
    report(
      "a finger dragged from one object to another builds, and never turns the view",
      drive.is_dragging and drive.count_built == 1 and not drive.has_turned,
      &"dragging {drive.is_dragging}, {drive.count_built} built, view turned {drive.has_turned}",
    )
    report(
      "a finger that rests there opens the wheel, and one that the system takes builds nothing",
      drive.is_wheel_open and drive.count_cancelled == 0 and not drive.is_drag_left,
      &"wheel {drive.is_wheel_open}, {drive.count_cancelled} built, drag left " &
        &"{drive.is_drag_left}",
    )
    report(
      "a finger that taps while the mouse carries a drag leaves that drag alone, and it builds",
      drive.count_beside == 1,
      &"{drive.count_beside} built",
    )
    report(
      "one finger over empty space looks around, and leaves the eye where it stands",
      drive.has_aimed and drive.travel_aimed < 1.0e-9,
      &"turned {drive.has_aimed}, eye moved {drive.travel_aimed:.3g}",
    )
    report(
      "two fingers that part bring the eye in along its sight, and let go of it as they lift",
      drive.is_gripped and drive.travel_pinched > 0.1 and not drive.is_grip_left,
      &"gripped {drive.is_gripped}, eye came {drive.travel_pinched:.3f} in, grip left " &
        &"{drive.is_grip_left}",
    )
    report(
      "a tap on a chip presses it",
      drive.is_drawer_shut_before and drive.is_drawer_open,
      &"drawer shut {drive.is_drawer_shut_before}, then open {drive.is_drawer_open}",
    )
    report(
      "a finger dragged over a heading scrolls the drawer, and presses nothing",
      drive.top_dragged > drive.top_before and drive.is_section_open,
      &"thumb {drive.top_before:.1f} -> {drive.top_dragged:.1f}, section open " &
        &"{drive.is_section_open}",
    )
    report(
      "the drawer runs on once the finger lets go, and comes to rest",
      drive.top_run > drive.top_dragged and drive.top_rested == drive.top_run,
      &"thumb {drive.top_dragged:.1f} -> {drive.top_run:.1f} -> {drive.top_rested:.1f}",
    )
    report(
      "a mouse hovers again after fingers, which leave no hover behind",
      not drive.is_hover_left and drive.hovered_mouse.isSome,
      &"hover left {drive.is_hover_left}, mouse hovers {drive.hovered_mouse}",
    )
    report(
      "that hover stands while a finger taps a control beside it",
      drive.hovered_tapped == drive.hovered_mouse,
      &"{drive.hovered_mouse} -> {drive.hovered_tapped}",
    )
    report(
      "a mouse that has not moved since a finger still clicks where it stands",
      drive.count_clicked_sheet == 1 and drive.count_clicked_view == 1,
      &"{drive.count_clicked_sheet} selected after a tap on a control, " &
        &"{drive.count_clicked_view} after one on empty space",
    )
    report(
      "a tap or Enter on the path above the name asks for the page of the repository, and no Space",
      drive.is_asked_tapped and drive.is_asked_entered and not drive.is_asked_spaced,
      &"asked by a tap {drive.is_asked_tapped}, by Enter {drive.is_asked_entered}, by Space " &
        &"{drive.is_asked_spaced}",
    )
  if options.is_turn_driven:
    # Check object beside eye never sets scale; page's `turn.ts` holds same.
    report(
      "a whole turn of the view leaves the scale standing, as on the page",
      turn_drive.radians >= TAU and turn_drive.ratio_most <= RATIO_SCALE_MOST and
          turn_drive.bars_lost == 0,
      &"turned {turn_drive.radians:.2f} rad in {turn_drive.frames} frames; one frame moved " &
        &"the scale by {turn_drive.ratio_most:.3g} times at most, and {turn_drive.bars_lost} " &
        "drew no bar",
    )
  if options.is_speech_driven:
    # Check what screen reader reads, and that its asks reach controls through library's own names.
    let drive = speech_drive
    report(
      "a screen reader is told each control as the log holds it to the page, under one other",
      drive.count_nodes > 0 and drive.apart.len == 0,
      &"{drive.count_nodes} nodes, apart {drive.apart}",
    )
    report(
      "a still window tells it nothing again",
      drive.trees_still == 0,
      &"{drive.trees_still} trees told while nothing changed",
    )
    report(
      "a switch that it presses turns, and says so",
      drive.are_axes_shown[0] != drive.are_axes_shown[1] and
          drive.are_axes_said == drive.are_axes_shown,
      &"axes drawn {drive.are_axes_shown}, said {drive.are_axes_said}",
    )
    report(
      "the search takes the keyboard that it asks for, and its text over what was typed there",
      drive.is_focus_said and drive.text_said == TEXT_SEARCH_DRIVEN and
          drive.counts_shown[1] in 1..<drive.counts_shown[0],
      &"focus said {drive.is_focus_said}, text said `{drive.text_said}`, " &
        &"rows {drive.counts_shown[0]} -> {drive.counts_shown[1]}",
    )
    report(
      "a number that it raises moves to the next step, and text that is none leaves it",
      drive.values[0].isFigure and drive.values[1].isFigure and
          drive.values[1].parseFloat > drive.values[0].parseFloat and
          drive.values[2] == drive.values[1] and drive.values[3] == drive.values[1],
      drive.values.join(" -> "),
    )
    report(
      "a list that it presses opens, and shuts at the next press",
      drive.are_lists_open == [true, false],
      &"open {drive.are_lists_open}",
    )
    report(
      "Tab goes on from the control that a person left, past a click on the bar beside it",
      drive.names_tabbed[0].len > 0 and drive.names_tabbed[0] != $words(NameHeadApply) and
          drive.names_tabbed[1] == drive.names_tabbed[0],
      &"reached `{drive.names_tabbed[0]}`, then `{drive.names_tabbed[1]}`",
    )
    report(
      "each field of number takes huge one, and the camera stands somewhere, as on the page",
      drive.counts_huge[0] > 2 * (ord(Basis.high) + 1) and
          drive.counts_huge[1] == drive.counts_huge[0],
      &"{TEXT_HUGE_DRIVEN} into {drive.counts_huge[0]} fields, camera stands after " &
        &"{drive.counts_huge[1]}",
    )
  if options.is_diagnostics_driven:
    # Check stages are measured while section is open, and never else (Article VII.3).
    report(
      "the diagnostics measure the frame only while their section is open",
      not diagnostics_drive.is_measuring_shut and diagnostics_drive.is_measuring_open and
          not diagnostics_drive.is_measuring_after,
      &"shut {diagnostics_drive.is_measuring_shut}, open {diagnostics_drive.is_measuring_open}, " &
        &"shut again {diagnostics_drive.is_measuring_after}",
    )
    var stages_apart: set[Stage]
    for stage in Stage:
      if diagnostics_drive.calls[stage] != CALLS_STAGE_DIAGNOSTICS[stage]:
        stages_apart.incl stage
    report(
      "each stage runs as often as the scene asks for it, and leaves little of the frame unnamed",
      stages_apart == {} and diagnostics_drive.share_unnamed in 0.0..SHARE_UNNAMED_MOST,
      &"calls apart in {stages_apart}, {100.0 * diagnostics_drive.share_unnamed:.1f}% in no stage",
    )
    report(
      "each stage is drawn in a row with its time",
      diagnostics_drive.rows_drawn == STAGES_WINDOW.card,
      &"{diagnostics_drive.rows_drawn} of {STAGES_WINDOW.card} rows",
    )
    # Tallier counts copies on Linux alone, so another system must show none, and no zero.
    report(
      if defined(linux): "the text of the panels has a count of its copies"
      else: "no stage has a count of copies, which this system does not count",
      if defined(linux): diagnostics_drive.copies_ui.get(0.0) > 0.0
      else: diagnostics_drive.copies_ui.isNone,
      &"{diagnostics_drive.copies_ui} copies",
    )
    report(
      "the rows that hold others are shut at first, and a click opens each",
      diagnostics_drive.rows_folded == Stage.countIt(it.parent.isNone) and
          diagnostics_drive.rows_open == STAGES_WINDOW.card,
      &"{diagnostics_drive.rows_folded} rows at first, then {diagnostics_drive.rows_open}",
    )
    report(
      "what no stage names has a row, and so has each side, timed only while its rows show",
      diagnostics_drive.rows_cut == 3 and not diagnostics_drive.is_measuring_sides_shut and
          diagnostics_drive.is_measuring_sides_open,
      &"{diagnostics_drive.rows_cut} of 3 rows, timed while shut " &
        &"{diagnostics_drive.is_measuring_sides_shut}, while open " &
        &"{diagnostics_drive.is_measuring_sides_open}",
    )
    # Hold curve to frames it was drawn from: how fast this machine is decides no verdict.
    let
      curve = diagnostics_drive.curve
      span = curve.span.get((first: 0, last: -1))
      text_axis = curve.text_axis.toText
    var
      speeds_wanted: set[Speed]
      lines_reached: set[0..LINES_REFERENCE.high]
    for bucket in span.first..span.last:
      speeds_wanted.incl speedAt(float(bucket) * MILLISECONDS_BUCKET)
    for index, line in LINES_REFERENCE:
      if line.milliseconds <= curve.axis.milliseconds: lines_reached.incl index
    report(
      "the curve of frame times is drawn whole, against its reference lines and in its colours",
      curve.span.isSome and curve.count_points == span.last - span.first + 2 and
          curve.speeds == speeds_wanted and curve.lines <= lines_reached and
          lines_reached.toSeq[^1] in curve.lines,
      &"{curve.count_points} points over buckets {span.first} to {span.last}, bands " &
        &"{curve.speeds}, lines {curve.lines} of {lines_reached} that the axis reaches",
    )
    report(
      "the plot of last frames starts at the first one since the section opened, as on the page",
      curve.count_times in 1..FRAME_READ_DIAGNOSTICS,
      &"{curve.count_times} frames drawn at frame {FRAME_READ_DIAGNOSTICS}, of {FRAMES_HISTORY} " &
        "that it can hold",
    )
    report(
      "a click on its switch turns the scale, the axis says so, and a second click turns it back",
      diagnostics_drive.is_logarithmic and not curve.is_logarithmic and
          diagnostics_drive.text_axis_logarithmic.len > 0 and text_axis.len > 0 and
          diagnostics_drive.text_axis_logarithmic != text_axis,
      &"`{diagnostics_drive.text_axis_logarithmic}`, then `{text_axis}`",
    )
    # Read split back as reader does, against times that panel kept of that frame.
    let
      stages_own = Stage.toSeq.filterIt(it.parent.isNone and it != Stage.Swap)
      own_slowest = stages_own.mapIt(curve.milliseconds_slowest[it]).sum
      stages_due = stages_own.filterIt(
        curve.milliseconds_slowest[it] >= SHARE_STAGE_NAMED * own_slowest
      )
      sides = curve.text_split.toText.split(" · ")
      parts = sides[0].split({'(', ',', ')'}).mapIt(it.strip).filterIt(it.len > 0)
      times = parts.mapIt(it.split(' ')[^1].parseFloat)
    report(
      "the slowest frame names each stage that took a tenth of the program's own part of it",
      own_slowest > 0.0 and sides.len == 2 and parts.len == stages_due.len + 1 and
          times[1..^1].isSorted(Descending) and abs(times[0] - own_slowest) <= 0.06,
      &"`{curve.text_slowest.toText}`, `{curve.text_split.toText}`; {stages_due} due of " &
        &"{own_slowest:.2f} ms",
    )
    # Hold counts to scene that run sets up; lattice's own follows from fog.
    var tallies_apart: set[Stage]
    for stage in Stage:
      let tally = diagnostics_drive.tallies[stage]
      if tally != TALLIES_DIAGNOSTICS[stage] and (stage != Stage.Grid or tally in ["", "(0)"]):
        tallies_apart.incl stage
    report(
      "a row that draws a kind says how many it drew",
      tallies_apart == {},
      &"counts apart in {tallies_apart}, {diagnostics_drive.tallies}",
    )
    # Compare rows that ran for shortest and for longest, which stand apart on ramp.
    #   Wait for display wears no colour, so it stands out of both.
    var (stage_least, stage_most) = (Stage.low, Stage.low)
    for stage in STAGES_WINDOW:
      if stage == Stage.Swap: continue
      let milliseconds = diagnostics_drive.stages[stage].milliseconds.get(0.0)
      if milliseconds < diagnostics_drive.stages[stage_least].milliseconds.get(0.0):
        stage_least = stage
      if milliseconds > diagnostics_drive.stages[stage_most].milliseconds.get(0.0):
        stage_most = stage
    let (tint_least, tint_most) =
      (diagnostics_drive.stages[stage_least].tint, diagnostics_drive.stages[stage_most].tint)
    report(
      "a row takes its colour by its share of the frame, and the wait for the display takes none",
      tint_most.red > tint_least.red + 0.1'f32 and
          diagnostics_drive.stages[Stage.Swap].tint == diagnostics_drive.tint_plain,
      &"{stage_most} is {tint_most.red:.2f} red, {stage_least} {tint_least.red:.2f}, and " &
        &"{Stage.Swap} {diagnostics_drive.stages[Stage.Swap].tint.red:.2f}",
    )
    report(
      "the rows of a second opening start empty",
      diagnostics_drive.is_open_again and diagnostics_drive.rows_stale == 0,
      &"open {diagnostics_drive.is_open_again}, {diagnostics_drive.rows_stale} rows with a figure",
    )
    report(
      "a section that is shut keeps no curve and no figure, so the next opening draws none of them",
      not diagnostics_drive.is_kept_shut,
      &"kept {diagnostics_drive.is_kept_shut}",
    )
    report(
      "the window waits for each frame before it draws the next but one",
      diagnostics_drive.count_unawaited == 0,
      &"{diagnostics_drive.count_unawaited} frames that nothing waited for",
    )
    report(
      "a stage that no late frame ran keeps its settled figure, as on the page",
      diagnostics_drive.shown_idle.milliseconds.isSome and
          diagnostics_drive.shown_idle.milliseconds ==
          diagnostics_drive.shown_idle.milliseconds_median,
      &"{diagnostics_drive.shown_idle.milliseconds} beside " &
        &"{diagnostics_drive.shown_idle.milliseconds_median}",
    )
    report(
      "the drawer is shut at first, and a click on the name of the application opens it",
      diagnostics_drive.is_shut_first and diagnostics_drive.is_open_clicked,
      &"shut {diagnostics_drive.is_shut_first}, then open {diagnostics_drive.is_open_clicked}",
    )
    report(
      "a shut drawer measures nothing and keeps no figure, as on the page",
      diagnostics_drive.is_measuring_unfolded and diagnostics_drive.is_folded and
          not (diagnostics_drive.is_measuring_folded or diagnostics_drive.is_kept_folded),
      &"measuring {diagnostics_drive.is_measuring_unfolded}, then shut " &
        &"{diagnostics_drive.is_folded}, measuring {diagnostics_drive.is_measuring_folded}, " &
        &"kept {diagnostics_drive.is_kept_folded}",
    )
    report(
      "a row names its modules beside its name, and the ramp says what the rows hold",
      diagnostics_drive.modules_told == $STAGE_TOLD_DIAGNOSTICS.modules and
          diagnostics_drive.told_ramp == $words(TipDiagnosticsStages),
      &"`{diagnostics_drive.modules_told}` beside the name, `{diagnostics_drive.told_ramp}` over " &
        "the ramp",
    )
  if options.is_list_driven:
    # Check list costs what stands in its view, and looks as if it cost every row.
    #   Row holds two lines of text at least, so view holds no more rows than this.
    #   Beside those stand one row at each edge, both ends of list, three about keyboard, and
    #       open one.
    let
      rows_most = int(panel.box_rows[3] / heightRowLeast()) + 2 + 2 + 3 + 1
      readings = list_drive.readings
      count_read = STEPS_LIST_LAYOUT.countIt(it.act == CompareWhole)
      focused = list_drive.handles_focused
      oldest = panel.handles_shown[0]
      newest = panel.handles_shown[panel.count_shown-1]
    report(
      "the objects list lays out the rows in its view alone, and its reference lays out each one",
      len(readings) == count_read and scene.len > 10 * rows_most and
          readings.allIt(it.rows_laid in 1..rows_most and it.rows_whole == scene.len),
      &"{readings.mapIt(it.rows_laid)} rows of {scene.len} laid out, {rows_most} at most, and " &
        &"{readings.mapIt(it.rows_whole)} in the reference",
    )
    report(
      "and it shows the same pixels there as with every row laid out",
      readings.allIt(it.pixels_apart == 0 and it.top == it.top_whole) and
          readings[0].top <= 0.0 and readings[1].top < readings[2].top and
          readings[2].top < readings[3].top,
      &"{readings.mapIt(it.pixels_apart)} bytes apart, scrolled to {readings.mapIt(it.top)}",
    )
    report(
      "and it stays as long once rows leave the view, after an edit, an open row and a shut one",
      readings.allIt(it.bottom_after == it.bottom_whole) and
          readings[1].bottom_whole > readings[0].bottom_whole and
          readings[2].bottom_whole > readings[1].bottom_whole and
          abs(readings[3].bottom_whole - readings[1].bottom_whole) < PIXELS_DUST_LIST and
          readings.mapIt(it.is_open) == @[false, false, true, false],
      &"{readings.mapIt(it.bottom_after)} against {readings.mapIt(it.bottom_whole)}",
    )
    report(
      "the heading of a list scrolled past stays at the top, and its end shows what follows",
      readings[2..^1].allIt(it.drop_heading == 0.0) and
          readings.mapIt(it.is_foot_shown) == @[false, false, false, true],
      &"{readings.mapIt(it.drop_heading)} px under it, next heading in view " &
        &"{readings.mapIt(it.is_foot_shown)}",
    )
    report(
      "the keyboard moves to the same rows as with every row laid out, at each end and off screen",
      focused[false] == focused[true] and
          len(focused[false]) == STEPS_LIST_KEYS.countIt(it.act == PressKey) and
          focused[false][0] == some(newest) and some(oldest) in focused[false] and
          focused[false][^1] == some(panel.handles_shown[panel.count_shown-1-ROW_CLICKED_LIST]) and
          focused[false].deduplicate.len == 5 and list_drive.count_wheels_still == 0,
      &"rows {focused[false].mapIt(it.get(-1))} against {focused[true].mapIt(it.get(-1))}, " &
        &"{list_drive.count_wheels_still} turns of the wheel moved nothing",
    )
    let tops = list_drive.tops_keyed
    report(
      "and it scrolls the list as far as there: to each row it reaches, and by the page or the end",
      tops[false] == tops[true] and tops[false].deduplicate.len >= 4,
      &"scrolled to {tops[false]} against {tops[true]}",
    )
  if options.is_load_driven:
    report(
      "a file that is refused leaves the pick, the edit and the undo that stood",
      load_drive.is_kept,
      &"kept {load_drive.is_kept}, `{load_drive.message_refused}`",
    )
    report(
      "a loaded scene starts afresh: no pick, no edit and nothing to undo, as on the page",
      load_drive.is_afresh,
      &"afresh {load_drive.is_afresh}, `{load_drive.message_loaded}`",
    )
    report(
      "a scene and an image that cannot be written say so, and the program goes on",
      load_drive.are_told == [true, true],
      &"{load_drive.messages_unwritten}",
    )
  if options.is_acts_driven:
    report(
      "an edit, an undo, a save, a load and the list as it opens each have a time, as on the page",
      acts_drive.is_list_shut and acts_drive.milliseconds.allIt(it.get(0.0) > 0.0),
      &"list shut before {acts_drive.is_list_shut}, {acts_drive.milliseconds}",
    )
    report(
      "and a shut section forgets them",
      acts_drive.milliseconds_shut.allIt(it.isNone),
      &"{acts_drive.milliseconds_shut}",
    )
  if options.is_glide_driven:
    # Read frame `n` after glide set out at `n + 1`, since script reads frame before.
    #   Key is heard once frame is laid out, so its glide sets out one frame later.
    let
      moves = glide_drive.moves
      notch = [1, 13, 25].mapIt(moves[AskGlide.Notch][it])
      part = [1, 25].mapIt(moves[AskGlide.Part][it])
      arrow = [2, 11, 20].mapIt(moves[AskGlide.Arrow][it])
      crumbs = moves[AskGlide.Crumbs][^1]
      way_crumbs = float(CRUMBS_GLIDE_DRIVEN) * TURN_CRUMB_DRIVEN * PIXELS_TURN_DRIVEN
    func isNear(moved, pixels: float): bool = abs(moved - pixels) <= 1.0
      ## Allow pixel, since drawer stands at whole ones.
    report(
      "a notch of the wheel glides the drawer over a fifth of a second, as on the page",
      notch[0] == 0.0 and notch[1].isNear(0.5 * PIXELS_TURN_DRIVEN) and
          notch[2].isNear(PIXELS_TURN_DRIVEN),
      &"{notch} px in the first frame, half way and at the end",
    )
    report(
      "a part of a notch, as a touchpad sends, moves it at once",
      part.allIt(it.isNear(0.5 * PIXELS_TURN_DRIVEN)),
      &"{part} px in the first frame and at the end",
    )
    report(
      "and parts that are each less than a pixel move it by their sum",
      crumbs.isNear(way_crumbs),
      &"{crumbs} px of {way_crumbs:.2f}",
    )
    report(
      "an arrow glides it over 150 ms",
      arrow[0] == 0.0 and arrow[1].isNear(20.0) and arrow[2].isNear(40.0),
      &"{arrow} px in the first frame, half way and at the end",
    )
    let degrees = glide_drive.degrees
    report(
      "a number that comes under a wheel that turns on stays, and a later turn steps it",
      glide_drive.is_lens_back and degrees[1] == degrees[0] and degrees[2] == degrees[0] - 1.0,
      &"field back under the pointer {glide_drive.is_lens_back}, lens {degrees[0..2]}",
    )
    let way = moves[AskGlide.Tremble][^1]
    report(
      "a frame that hears a turn up and half of one down moves neither that number nor the drawer",
      way == 0.0 and degrees[3] > 0.0 and degrees[3] == degrees[2],
      &"{way} px, lens {degrees[3]}",
    )
  if options.is_outside_driven:
    let
      (reads, frames) = (outside_drive.reads, outside_drive.frames_changed)
      unheard = AskOutside.toSeq.filterIt(frames[it][false] == 0)
      way = reads[AskOutside.Notch][false].boxes[0][1] - reads[AskOutside.Notch][true].boxes[0][1]
      frames_glide = frames[AskOutside.Notch][true] - frames[AskOutside.Notch][false] + 1
      steps = reads[AskOutside.Step][true].degrees - reads[AskOutside.Step][false].degrees
      is_drawer_still =
        reads[AskOutside.Step][true].boxes == reads[AskOutside.Step][false].boxes
    report(
      "the mouse of the system opens the drawer from behind another window, and takes up a number",
      unheard.len == 0 and outside_drive.is_behind and reads[AskOutside.Lens][true].is_typing,
      &"nothing changed on {unheard}, first change after " &
      &"{AskOutside.toSeq.mapIt(frames[it][false])} frames, began behind " &
      &"{outside_drive.is_behind}, took number up {reads[AskOutside.Lens][true].is_typing}",
    )
    # Drawer stands at whole pixels, so first and last frame of glide can show none of it.
    report(
      "a notch of its wheel over the drawer glides it over a fifth of a second",
      abs(way - PIXELS_TURN_DRIVEN) <= 1.0 and
          frames_glide in framesIn(SECONDS_WHEEL_LONG) - 3 .. framesIn(SECONDS_WHEEL_LONG),
      &"{way} px in {frames_glide} frames of {1000.0 * SECONDS_FRAME_DRIVEN:.1f} ms",
    )
    report(
      "a notch of it over the number in use steps that by one, and leaves the drawer",
      steps == -1.0 and is_drawer_still,
      &"{steps} degrees, drawer still {is_drawer_still}",
    )
  if options.is_picks_driven:
    report(
      "a click on a name in the list picks it with its menu, and a second one drops both",
      picks_drive.picks_named == [1, 0] and picks_drive.are_menus_named == [true, false],
      &"{picks_drive.picks_named} picked, menu {picks_drive.are_menus_named}",
    )
    report(
      "a saved new object is picked alone, and no menu stands over it, as on the page",
      picks_drive.are_menus_added == [true, false] and picks_drive.is_added_picked,
      &"menu {picks_drive.are_menus_added}, picked {picks_drive.is_added_picked}",
    )
    report(
      "`apply` turns to what was last applied to as many picks, as on the page",
      picks_drive.operations == [
        some(OPERATION_FIRST_UNARY), some(OPERATION_BINARY_PICKS), some(OPERATION_UNARY_PICKS)
      ],
      &"{picks_drive.operations}",
    )
    report(
      "deleting another object by its row leaves the menu of the picks as it was, down or up",
      picks_drive.are_menus_removed == [false, true],
      &"menu {picks_drive.are_menus_removed}",
    )
    report(
      "and deleting an operand shuts the picker that would have applied to it",
      picks_drive.are_pickers_removed == [true, false],
      &"picker {picks_drive.are_pickers_removed}",
    )
    report(
      "two clicks within half a second of each other mark a word, as in a browser",
      picks_drive.is_word_marked, &"marked {picks_drive.is_word_marked}",
    )
  if options.is_reveal_driven:
    for is_adding in [false, true]:
      let
        (row, view) = (reveal_drive.tops_row[is_adding], reveal_drive.tops_view[is_adding])
        name = if is_adding: "`add`" else: "the menu's `edit`"
      report(
        if options.is_reveal_under: &"{name} brings its row into view, under open diagnostics"
        else: &"{name} opens the drawer and the list, and brings its row into view",
        reveal_drive.is_hidden[is_adding] and reveal_drive.is_shown[is_adding] and
            reveal_drive.is_answered[is_adding] and
            row[0] >= view[0] - 1.0 and row[0] < view[1] and
            (if is_adding: view[0] <= PIXELS_ROUNDED_SCROLL else: view[0] > 0.0),
        &"hidden before {reveal_drive.is_hidden[is_adding]}, shown after " &
          &"{reveal_drive.is_shown[is_adding]}, list in the drawer " &
          &"{reveal_drive.is_answered[is_adding]}, row at {row}, view over {view}",
      )
    report(
      "a composed object that a full scene has no room for stays open, and the message says why",
      reveal_drive.is_composing_kept and
          reveal_drive.message_full == $words(NoteSceneFull),
      &"kept {reveal_drive.is_composing_kept}, `{reveal_drive.message_full}`",
    )
  if options.directory_alike.len > 0:
    report(
      "the script of states that the page walks too finds each control that it names",
      alike_drive.missed.len == 0 and alike_drive.index > alike_drive.steps.high,
      &"missed {alike_drive.missed}, ended step {alike_drive.index} of {alike_drive.steps.len}",
    )
    report(
      "a screen reader is told in each state of it what the log holds to the page",
      alike_drive.apart.len == 0,
      &"apart {alike_drive.apart}",
    )
  if options.path_help_driven.isSome:
    report(
      "the help tab asked for opened, with rows in it",
      panel.help.is_open and countEntries(options.path_help_driven.get) > 0,
      &"open {panel.help.is_open}, " &
      &"{countEntries(options.path_help_driven.get)} rows in " &
      &"`{identifier(options.path_help_driven.get)}`",
    )
    report(
      "and no action in it runs into its outcome",
      panel.count_help_crossed == 0,
      &"{panel.count_help_crossed} rows cross",
    )
  count_failed


proc sizeOpening(window: Window, options: Options): Extent =
  ## Read size that window opens at, in pixels of layout: opening view is framed for it.
  ##   Screen can hold less than was asked for. Scripted run is asked for one size alone, and
  ##     counts on it though system is late to give it.
  if options.is_hidden or options.isDriven: (PIXELS_WIDTH, PIXELS_HEIGHT)
  else: window.sizeDrawn.sizeLaid(scaleScreen())


proc runInteractive(
  window: Window,
  renderer: var Renderer,
  options: Options,
  panel: var Panel,
  scene: var Scene,
  camera: var Camera,
) =
  ## Draw frames, folding input in, until user or command line asks to stop.
  ##   Exceeds sixty-line default.
  ##     Sequential per-frame state machine threading dozen mutable locals through one loop body.
  ##     Splitting would pass most by `var` across new boundary, trading readable loop for
  ##     indirection.
  let size_opening = window.sizeOpening(options)
  var
    interaction = Interaction(
      is_enabled: true, speed_ship: speedOpening(size_opening.width, size_opening.height)
    )
    fingers: Fingers
    touch = SheetTouch()
    button_dragging = none(uint8)
    is_running = true
    is_dragging_orbit = false
    is_dragging_pan = false
    is_vsync_active = panel.is_vsync_enabled  # Matches swap interval already set.
    count_drawn = 0
    ticks_previous_frame = getMonoTime().ticks
    total_vertices = 0

  # Hold drawable's size as last frame reported it.
  #   Window's size at open until one has been drawn; events read it, so it cannot
  #   wait for frame.
  var (width_frame, height_frame) = size_opening

  # Record what scene and camera were before any event.
  #   `--drive-assert`'s verdicts read against it: every one is statement about what
  #   scripted gesture changed.
  let
    count_opened = len(scene)
    camera_opened = camera
  # Record two gestures that prove themselves by having happened, not by what they left.
  #   Drag is released before run ends, and right release at menu's centre commits
  #   nothing.
  var
    found_dragging = false
    found_menu_open = false
    # Record what `more…` opened, frame after `--drive-drag` lets go on it.
    more_seen = MoreSeen()
    # Record camera as first held motion key found it.
    #   Picking turns orbit about what was picked, and script selects before it slides.
    #     So opening placement is not what slide starts from.
    #   Ease gives way round up by first held frame, so from there height is slide's own.
    camera_before_slide = camera_opened
    is_slide_started = false
    # Record scene as gestures found it, after drives' setup frame.
    #   `--drive-sky` builds horizon plane it needs.
    #     Counting before that would make precondition look like something drag built.
    #   No gesture commits this early.
    count_settled = count_opened
    # Record what `--drive-wheel` learns between its frames; see `driveWheel`.
    wheel_drive = WheelDrive()
    # Record whether widget held keys as `--drive-keys` sent its trailing Tab.
    is_keyed_before_tab = false
    # Record what `--drive-escape` and `--drive-chords` read between their frames.
    escape_drive = EscapeDrive()
    chord_drive = ChordDrive()
    # Record what `--drive-bulk`, `--drive-fields` and `--drive-hover` read, likewise.
    bulk_drive = BulkDrive()
    fields_drive = FieldsDrive()
    hover_drive = HoverDrive()
    # Record what `--drive-turn` reads in each frame.
    turn_drive = TurnDrive()
    # Record what `--drive-speech` reads of tree, and what its asks did.
    speech_drive = SpeechDrive()
    # Record what `--drive-touch` reads after each gesture.
    touch_drive = TouchDrive()
    # Record what `--drive-diagnostics` reads between its clicks.
    diagnostics_drive = DiagnosticsDrive()
    # Record what `--drive-list` reads at each place.
    list_drive = ListDrive()
    # Record what `--drive-load` and `--drive-reveal` read.
    load_drive = LoadDrive()
    picks_drive = PicksDrive()
    acts_drive = ActsDrive()
    # Record what `--drive-glide` reads.
    glide_drive = GlideDrive()
    # Record what `--drive-outside` reads after each act of mouse.
    outside_drive = OutsideDrive()
    reveal_drive = RevealDrive()
    # Record how far `--drive-alike` has walked its script.
    alike_drive = AlikeDrive()

  # Slide drawer in for runs that act in it, and leave its own click to runs that drive that.
  if options.is_list_driven or options.is_picks_driven or options.is_edit_driven or
      options.is_fields_driven or options.is_escape_driven or options.is_reveal_driven:
    panel.drawer = initSlide(is_open = true)

  while is_running:
    # Close last frame's reading and open this one's, before anything of this frame runs.
    TALLY_FRAME.frame()
    TALLY_SIDE.frame()

    # Take one reading per frame, shared by every drag completing this frame and by render.
    #   Both then agree on "now". Scripted run reads its own clock; see `SECONDS_FRAME_DRIVEN`.
    let now =
      if options.isDriven: float(count_drawn) * SECONDS_FRAME_DRIVEN
      else: secondsNow()

    # Measure against previous iteration's start.
    #   Covers everything real frame pays for: events, tessellation, render, swap that
    #   blocked on vsync.
    #   Always taken, since held key moves by it.
    let ticks_frame_start = getMonoTime().ticks
    var seconds_frame = 0.0
    if count_drawn > 0:
      let delta_milliseconds = float32(ticks_frame_start - ticks_previous_frame) / 1_000_000.0
      # Restate same measurement in units held key's rates are stated in.
      #   Zero on first frame.
      seconds_frame = float(delta_milliseconds) / 1000.0
      if options.is_timed:
        doAssert count_drawn - 1 < FRAMES_TIMING_MAX,
          &"Timing run must stay within its {FRAMES_TIMING_MAX}-frame bound, raise " &
          &"`FRAMES_TIMING_MAX` or shorten `--frames`; got `{count_drawn}`."
        TIMINGS_FRAME_MILLISECONDS[count_drawn-1] = delta_milliseconds
      # Held key moves by scripted clock's step, as everything else in scripted run does.
      if options.isDriven: seconds_frame = SECONDS_FRAME_DRIVEN
    ticks_previous_frame = ticks_frame_start

    if options.is_key_driven: driveKeys(window, count_drawn, is_keyed_before_tab)
    if options.is_search_driven: driveSearch(window, panel, scene, count_drawn)
    if options.is_edit_driven: driveEdit(panel, scene, camera, count_drawn, now)
    if options.is_sky_driven:
      driveSky(scene, camera, PIXELS_WIDTH, PIXELS_HEIGHT, count_drawn, now)
    if options.is_drag_driven or options.is_select_driven or options.is_undo_driven:
      let scale_driven = camera.drawExtentFor(PIXELS_HEIGHT, REACH_SCENE)
      if options.is_drag_driven:
        driveDrag(
          scene,
          interaction,
          camera,
          PIXELS_WIDTH,
          PIXELS_HEIGHT,
          count_drawn,
          scale_driven,
        )
      elif options.is_select_driven:
        driveSelect(window, scene, camera, PIXELS_WIDTH, PIXELS_HEIGHT, count_drawn, scale_driven)
      else:
        driveUndo(window, scene, camera, PIXELS_WIDTH, PIXELS_HEIGHT, count_drawn, scale_driven)
    if options.is_wheel_driven:
      driveWheel(
        wheel_drive,
        window,
        scene,
        camera,
        panel,
        PIXELS_WIDTH,
        PIXELS_HEIGHT,
        count_drawn,
        camera.drawExtentFor(PIXELS_HEIGHT, REACH_SCENE),
      )
    if options.is_escape_driven:
      driveEscape(
        escape_drive,
        window,
        panel,
        scene,
        camera,
        interaction,
        PIXELS_WIDTH,
        PIXELS_HEIGHT,
        count_drawn,
        camera.drawExtentFor(PIXELS_HEIGHT, REACH_SCENE),
      )
    if options.is_chords_driven:
      driveChords(chord_drive, window, panel, scene, camera, count_drawn, now)
    if options.is_bulk_driven: driveBulk(bulk_drive, panel, scene, camera, count_drawn, now)
    if options.is_fields_driven:
      driveFields(fields_drive, panel, scene, camera, count_drawn, now)
    if options.is_hover_driven: driveHover(hover_drive, window, panel, interaction, count_drawn)
    if options.is_turn_driven: driveTurn(turn_drive, window, camera, count_drawn)
    if options.is_speech_driven: driveSpeech(speech_drive, window, panel, camera, count_drawn)
    if options.is_touch_driven:
      driveTouch(touch_drive, window, panel, scene, camera, interaction, count_drawn, now)
    if options.is_diagnostics_driven:
      driveDiagnostics(diagnostics_drive, window, panel, scene, count_drawn, now)
    if options.is_list_driven: driveList(window, panel, scene, camera, count_drawn)
    if options.is_load_driven: driveLoad(load_drive, panel, scene, camera, count_drawn, now)
    if options.is_picks_driven:
      drivePicks(picks_drive, window, panel, scene, camera, count_drawn, now)
    if options.is_acts_driven:
      driveActs(acts_drive, window, panel, scene, camera, count_drawn, now)
    if options.is_glide_driven: driveGlide(glide_drive, window, panel, camera, count_drawn)
    when defined(windows):
      if options.is_outside_driven:
        driveOutside(outside_drive, window, panel, camera, count_drawn)
        if outside_drive.is_over: is_running = false
    if options.is_reveal_driven:
      driveReveal(
        reveal_drive, window, panel, scene, camera, count_drawn, now, options.is_reveal_under
      )

    if options.directory_alike.len > 0:
      driveAlike(alike_drive, window, panel, options.directory_alike, count_drawn)

    TALLY_FRAME.enter(Stage.Events)
    window.followScale(WIDTH_WINDOW_LEAST, HEIGHT_WINDOW_LEAST)
    var event: Event
    while takeEvent(event):
      # Tell sheets where mouse is before its button, where finger tapped them last.
      if gui.isTouched():
        case event.kind
        of uint32(EventKind.MouseButtonDown), uint32(EventKind.MouseButtonUp):
          gui.mouseAt(event.button.x, event.button.y)
        of uint32(EventKind.MouseWheel): gui.mouseAt(event.wheel.mouse_x, event.wheel.mouse_y)
        else: discard
      if event.kind in [uint32(EventKind.KeyDown), uint32(EventKind.MouseButtonDown)]: hushTip()
      if not event.isKeyOfView(gui.isTyping(), gui.isFocused()): gui.processEvent(addr event)
      handleEvent(
        event,
        camera,
        panel,
        scene,
        interaction,
        fingers,
        touch,
        is_dragging_orbit,
        is_dragging_pan,
        is_running,
        button_dragging,
        now,
        width_frame,
        height_frame,
      )

    # Clear camera-drag flag here only, so release taking early return cannot leave it set.
    #   Raised by motion that turns or slides camera, never by press.
    #     Press that never moves is click, and click has to know what it came down on.
    #   Fingers on view raise and clear it themselves; see `fingers.nim`.
    if not (is_dragging_orbit or is_dragging_pan or fingers.count > 0):
      interaction.is_dragging_camera = false

    # Carry camera by two fingers, once both have reported in this frame.
    let pair = fingers.takePair
    if pair.isSome and interaction.grip.isSome:
      panel.tween_camera.yieldOrHalt(panel.selection.len > 0)
      carryGrip(interaction.grip.get, camera, pair.get, width_frame, height_frame)
    touch.settle(seconds_frame)
    # Select what long press has filled, in frame that shows it full.
    let handle_matured = fingers.mature(interaction, now)
    if handle_matured.isSome:
      panel.toggleUnderFinger(handle_matured.get, fingers.place_pressed)

    # Move camera by one frame's worth of whatever is held, after events and before drawing.
    #   Elapsed time is frame time measured above, so hold travels same distance however
    #   fast machine draws.
    #   Control or field that takes keys lets go of what view held, as page's `focusin` does.
    if gui.isTyping() or gui.isFocused(): interaction.releaseKeysAll()
    elif interaction.keys_held.len > 0:
      interaction.driveHeld(camera, seconds_frame, panel.selection.len > 0)
      panel.tween_camera.abandon()
    TALLY_FRAME.leave(Stage.Events)

    # Turn frame arenas over, after every event and before frame places scene.
    #   This frame carves into block reclaimed here.
    #   Previous frame's block stays readable until next turn.
    #   Events above read last frame's placements, which they picked against.
    turnFrame()
    let
      # Scripted run looks at frames that it reads pixels of, and person looks at each one shown.
      #   Run over diagnostics reads which part of whole frame its stages take, so it draws each.
      is_seen = not (options.isDriven and options.is_hidden) or options.is_timed or
        options.is_diagnostics_driven or options.path_screenshot.len > 0 or
        panel.is_export_requested or options.is_load_driven or alike_drive.isPictured or
        (options.is_list_driven and count_drawn.isListPictured)
      (width, height) = renderFrame(
        window,
        renderer,
        panel,
        scene,
        camera,
        interaction,
        now,
        path_help = options.path_help_driven,
        is_seen = is_seen,
      )
    serveFiles(
      window, panel, scene, camera, not (options.is_hidden or options.isDriven), now
    )
    # Leave request standing in run that nobody attends, so it opens no browser there.
    if panel.place_asked.isSome and not (options.is_hidden or options.isDriven):
      let address = PLACES_PATH[panel.place_asked.get].address
      panel.place_asked = none(int)
      if not openAddress(cstring(address)): panel.say($words(NoteAddressUnopened), now)
    if options.is_list_driven: readList(list_drive, panel, count_drawn)
    if options.directory_alike.len > 0:
      keepAlike(alike_drive, panel, scene, options.directory_alike, count_drawn)
      if alike_drive.index > alike_drive.steps.high: is_running = false
    if options.isDriven:
      if not is_slide_started and interaction.isMovingCamera:
        # Record first frame key that moves camera is held, not merely any bound key.
        #   Taken after this frame's motion and `abandon`. Ease may still carry pivot, but
        #   never way round, so angles from here are slide's own doing.
        is_slide_started = true
        camera_before_slide = camera
      found_dragging = found_dragging or interaction.is_dragging
      found_menu_open = found_menu_open or interaction.menu.isSome
      if count_drawn == 2: count_settled = len(scene)
      if options.is_drag_driven and count_drawn == FRAME_RELEASE_MORE:
        more_seen = MoreSeen(
          is_picking: panel.is_menu_selection_shown and panel.is_menu_selection_picking,
          corner: [panel.box_menu_selection[0], panel.box_menu_selection[1]],
          cursor: interaction.cursor,
        )
    # Carry size into next iteration's events, which need it to cast sight ray.
    (width_frame, height_frame) = (int(width), int(height))
    if options.is_timed: total_vertices += panel.count_vertices

    # Sample only while someone reads share: diagnostics open, or `--timings` run.
    let is_share_read = options.is_timed or panel.is_diagnostics_open
    if is_share_read and not isSampling(): discard startSampling()
    elif not is_share_read and isSampling(): stopSampling()
    setCountingCrossings(is_share_read)
    # Measure stages of frame for same readers, and start each time from no reading.
    if is_share_read: TALLY_FRAME.start() else: TALLY_FRAME.stop()
    measureActs(panel.is_diagnostics_open)
    # Time both sides of boundary only while their rows show: they read clock for each object.
    if panel.is_diagnostics_open and panel.is_sides_open: TALLY_SIDE.start(is_counting = false)
    else: TALLY_SIDE.stop()

    # Change swap interval only when checkbox flips, not every frame.
    if panel.is_vsync_enabled != is_vsync_active:
      is_vsync_active = panel.is_vsync_enabled
      sdl3.glSetSwapInterval(if is_vsync_active: 1 else: 0)

    # Export on final frame of bounded run, so build can be checked without screen.
    inc count_drawn
    let is_final = options.count_frames > 0 and count_drawn >= options.count_frames
    if is_final and len(options.path_screenshot) > 0: panel.is_export_requested = true

    # Let image that is asked for while nobody looks wait for next frame, which is then drawn.
    if panel.is_export_requested and is_seen:
      panel.is_export_requested = false
      let
        path = panel.path_export.toText
        report = if is_final: exportFrameOrQuit(path) else: exportFrame(path).report
      panel.say(report, now)
      echo report

    TALLY_FRAME.stage(Stage.Swap):
      sdl3.glSwapWindow(window)
      renderer.awaitFrame()
    for act in Act: finishAct(act)  # Result of each that began in this frame now stands on screen.
    if is_final: is_running = false

  echo &"Drew {count_drawn} frames."
  if options.is_key_driven:
    # Report what scripted keys reached.
    #   "Dear ImGui swallowed them" is then reading rather than suspicion.
    echo &"Keys: focus {interaction.index_focus}, selected {len(panel.selection)}, " &
        &"azimuth {camera.azimuth:.4f}, elevation {camera.elevation:.4f}, " &
        &"distance {camera.distance:.4f}, " &
        &"pivot ({camera.pivotWorld.x:.3f}, {camera.pivotWorld.y:.3f}, " &
        &"{camera.pivotWorld.z:.3f}), " &
        &"held {len(interaction.keys_held)}; control focused {gui.isFocused()}."
  diagnostics_drive.count_unawaited = count_drawn - 1 - renderer.count_frames_awaited
  if options.isDriven:
    let count_failed = verdictDriven(
      options,
      scene,
      camera,
      camera_opened,
      camera_before_slide,
      interaction,
      panel,
      count_settled,
      found_dragging,
      found_menu_open,
      is_keyed_before_tab,
      more_seen,
      wheel_drive,
      escape_drive,
      chord_drive,
      bulk_drive,
      fields_drive,
      hover_drive,
      turn_drive,
      speech_drive,
      touch_drive,
      diagnostics_drive,
      list_drive,
      load_drive,
      picks_drive,
      acts_drive,
      glide_drive,
      outside_drive,
      reveal_drive,
      alike_drive,
    )
    if count_failed > 0:
      echo &"\n{count_failed} driven check(s) failed."
      quit(1)
    echo "\nEvery driven check passed."
  if options.is_timed and count_drawn > 1:
    reportTimings(TIMINGS_FRAME_MILLISECONDS.toOpenArray(0, count_drawn - 2))
    reportStages()
    echo &"  {total_vertices div count_drawn} vertices/frame."
    let busy = COUNTS_SHARE_RUN.busy
    if busy > 0:
      echo &"  PGA share {COUNTS_SHARE_RUN.percent(Owner.Pga):.1f}%, algebra " &
          &"{COUNTS_SHARE_RUN.percent(Owner.Algebra):.1f}%, boundary " &
          &"{COUNTS_SHARE_RUN.percent(Owner.Boundary):.1f}%, euclidean " &
          &"{COUNTS_SHARE_RUN.percent(Owner.Euclidean):.1f}%, of {busy} busy samples."
    else:
      let reason = if IS_SAMPLER_BUILT: NoteDiagnosticsShareWaiting
        elif defined(linux): NoteDiagnosticsShareFrames
        else: NoteDiagnosticsShareLinux
      echo &"  PGA share: {words(reason)}"
    if COUNTS_CROSSING_RUN[Crossing.Frames] > 0:
      echo &"  Values per frame: euclidean → algebra " &
          &"{COUNTS_CROSSING_RUN.perFrame(Crossing.ToAlgebra):.1f}, algebra → euclidean " &
          &"{COUNTS_CROSSING_RUN.perFrame(Crossing.ToEuclidean):.1f}, " &
          &"over {COUNTS_CROSSING_RUN[Crossing.Frames]} frames."


proc runStoryboard(
  window: Window,
  renderer: var Renderer,
  directory: string,
  panel: var Panel,
  scene: var Scene,
  camera: var Camera,
) =
  ## Apply each scripted step in turn, writing one settled frame after each, plus one GIF.
  ##   GIF sweeps through every step's appear-in animation.
  ##   Every step runs through same catalogue GUI's apply button does.
  ##   `clock` is synthetic, so animation sweeps at exact, reproducible pace.
  ##   Exceeds sixty-line default for same reason `runInteractive` does.
  createDir(directory)
  var
    interaction_disabled = Interaction()  # is_enabled defaults false; no picking, no overlay.
    dims_gif = (0, 0)
    count_frames_gif = 0
    clock = 0.0
    are_dimmed: array[OBJECTS_MAX, bool]  #  Start every handle un-dimmed.
      #    Right for seeds-only frame captured below.

  template renderAt(now: float): (int, int) =
    ## Render one frame of scene at `now`, after turning frame arenas over, and report its size.
    # Turn frame arenas over here as interactive loop turns them.
    #   Each render carves its own `DrawScratch`, and capture run that never turns overflows
    #   arena within few sub-frames. Turn carves placements render places into.
    turnFrame()
    renderFrame(window, renderer, panel, scene, camera, interaction_disabled, now, are_dimmed)

  template captureGif(now: float) =
    ## Render one frame at `now`, downsample it, and append it to GIF's frames.
    ##   Frames collect in program arena, since all must survive to single `writeGif`.
    ##   Readback there too, overwritten by each capture.
    block:
      let (width, height) = renderAt(now)
      doAssert width == PIXELS_WIDTH and height == PIXELS_HEIGHT,
        "Storyboard capture assumes a " & $PIXELS_WIDTH & "x" & $PIXELS_HEIGHT &
        " framebuffer; got `" & $width & "x" & $height & "`."
      dims_gif = (width div STRIDE_GIF, height div STRIDE_GIF)
      doAssert count_frames_gif < COUNT_GIF_FRAMES_MAX,
        &"Storyboard must fit the {COUNT_GIF_FRAMES_MAX} GIF frames reserved; got " &
        &"`{count_frames_gif}`."
      capturePixels(width, height, PIXELS_READBACK.toOpenArray(0, width * height * 3 - 1))
      let frame_size = dims_gif[0] * dims_gif[1] * 3
      downsampleInto(
        GIF_FRAMES.toOpenArray(
          count_frames_gif * frame_size,
          (count_frames_gif + 1) * frame_size - 1,
        ),
        PIXELS_READBACK.toOpenArray(0, width * height * 3 - 1),
        width,
        height,
        STRIDE_GIF,
      )
      inc count_frames_gif

  template captureStep(stem: string) =
    ## Sweep this step's objects from freshly born to settled into GIF, then write its PNG.
    ##   Holds on settled result, then settles widget layout; stills never show
    ##   mid-animation.
    ##   Template rather than nested proc: scene and panel arrive by `var`, which closure
    ##   may not capture.
    block:
      let now_settled = clock + 2.0 * ANIMATION_SECONDS
      for sub in 0..<FRAMES_GIF_GROW:
        captureGif(clock + ANIMATION_SECONDS * (float(sub) / float(FRAMES_GIF_GROW - 1)))
      for _ in 1..FRAMES_GIF_HOLD:
        captureGif(now_settled)

      for _ in 1..FRAMES_SETTLE: discard renderAt(now_settled)
      echo exportFrameOrQuit(directory / (stem & ".png"))
      sdl3.glSwapWindow(window)

  scene.restoreFrom initScene()
  addSeeds(scene, clock)
  let count_seeds = scene.len
  panel.say($words(NoteSeedsPlaced), clock)
  captureStep("00_seeds")

  # Keep every object visible once added, dimming by recency.
  #   Seeds are pinned at full colour throughout.
  #   Derived object reads at full colour for step creating it and one after.
  #     It grays out once two steps have passed.
  #   Only step's real operands count: unary operation's second index is placeholder (see
  #   `Step.index_second`).
  let heading_default = camera.frame.forward
  # Hold which handles this step and one before read or wrote, as flags per handle.
  #   Same fixed-capacity kind `are_dimmed` has, so loop allocates nothing.
  var are_operative_previous: array[OBJECTS_MAX, bool]
  for index, step in STEPS:
    clock += 1.0
    let derived = applyStep(scene, step, clock)

    var are_operative: array[OBJECTS_MAX, bool]
    are_operative[step.index_first] = true
    are_operative[count_seeds+index] = true
    if LUT_ARITY_BY_OPERATION[step.operation] == Arity.Two:
      are_operative[step.index_second] = true
    for handle, _ in scene.pairs:
      are_dimmed[handle] =
        not (handle < count_seeds or are_operative[handle] or are_operative_previous[handle])
    are_operative_previous = are_operative

    # Aim capture at horizon object, then restore default after.
    #   Finite object is anchored where default heading frames it.
    #   Horizon object stands wherever construction landed it.
    #   Representative point for line's great circle.
    #     Aiming along normal puts ring at frame's edge.
    #   Plane at horizon needs no aiming; lens stays default.
    camera = camera.placed(stanceFacing(
      camera.pivot + -camera.distance * heading_default, camera.pivot, camera.originView
    ))
    # Settle instantly, not eased: captured frame must never show half-finished pan.
    #   Same `framing` rule interactive path uses.
    if isHorizon(derived):
      panel.tween_camera.offerAimAt(camera, derived, PIXELS_WIDTH, PIXELS_HEIGHT, 0.0, 0.0)
      panel.tween_camera.settle(camera)

    let kind = kindText(LANGUAGE_WINDOW, derived)
    panel.say(derivedMessage(LANGUAGE_WINDOW, step.label, kind), clock)
    panel.selection.selectOnly(count_seeds + index)
    captureStep(step.stem)

  let
    path_gif = directory / "storyboard.gif"
    frame_size_gif = dims_gif[0] * dims_gif[1] * 3
  ARENA_SCRATCH_EXPORT.reset()
  let is_saved = writeGif(
    ARENA_SCRATCH_EXPORT,
    path_gif,
    dims_gif[0],
    dims_gif[1],
    GIF_FRAMES.toOpenArray(0, count_frames_gif * frame_size_gif - 1),
    count_frames_gif,
    CENTISECONDS_GIF_DELAY,
  )
  if not is_saved: quit fileUnwrittenMessage(LANGUAGE_WINDOW, path_gif)
  echo &"Wrote {count_frames_gif} frames to `{path_gif}`."
  echo &"Wrote {len(STEPS) + 1} frames to `{directory}`."


func fillSceneForBenchmark(scene: var Scene, now: float) =
  ## Fill scene to capacity with synthetic points, lines and planes.
  ##   `--timings` then measures heaviest load this scene reaches.
  ##   Positions walk helix, so no two are collinear and every join is well formed.
  ##   Own point buffer backs each join: earlier handles may hold demo's seeds.
  var
    points: array[OBJECTS_MAX, Multivector]
    index = 0
  while not scene.isFull:
    let angle = float(index) * 0.7
    points[index] = toMultivector(
      Position(x: 6.0 * cos(angle), y: 6.0 * sin(angle), z: -3.0 + 0.15 * float(index)),
    )
    let ink = inkCycled(index)
    case index mod 3
    of 0: scene.addObject(points[index], &"fill{index}", ink, now)
    of 1: scene.addObject(points[index] ∧ points[index-1], &"fill{index}", ink, now)
    else:
      scene.addObject(points[index] ∧ points[index-1] ∧ points[index-2], &"fill{index}", ink, now)
    inc index



#[ Entry Point ]#

proc main() =
  ## Open window, run mode command line asked for, then tear down in order.
  ##   Kept whole past sixty lines: each `defer` undoes setup above it, and splitting
  ##   would hide that order.
  let options = parseOptions()
  doAssert sdl3.init(INIT_VIDEO), &"SDL3 must start; got `{sdl3.getError()}`."
  defer: sdl3.quit()

  # Ask for core profile, whose GLSL 3.30 `shaders` opens each source in.
  sdl3.glSetAttribute(GL_CONTEXT_MAJOR_VERSION, 3)
  sdl3.glSetAttribute(GL_CONTEXT_MINOR_VERSION, 3)
  sdl3.glSetAttribute(GL_CONTEXT_PROFILE_MASK, GL_CONTEXT_PROFILE_CORE)
  sdl3.glSetAttribute(GL_DOUBLEBUFFER, 1)
  # Make window hidden, since what answers screen reader has to stand before it shows.
  var flags = WINDOW_OPENGL or WINDOW_RESIZABLE or WINDOW_HIDDEN
  # Storyboard is one size on every machine, so it asks for no pixels past those of its window.
  if len(options.path_storyboard) == 0: flags = flags or WINDOW_HIGH_PIXEL_DENSITY

  # Ask for no samples: scene is drawn on canvas that has them (`renderer.beginFrame`).
  #   Depth serves frames of scripted run alone, which skip that canvas.
  sdl3.glSetAttribute(GL_DEPTH_SIZE, 24)
  # Take fingers and pens as themselves: SDL would send first of them as mouse too.
  sdl3.setHint(HINT_TOUCH_MOUSE, "0")
  sdl3.setHint(HINT_PEN_MOUSE, "0")
  # Let click out of other program act at once, as browser does, and not bring window forward alone.
  sdl3.setHint(HINT_CLICK_FOCUS, "1")
  let window = sdl3.createWindow(TITLE, PIXELS_WIDTH, PIXELS_HEIGHT, flags)
  doAssert window != nil, &"SDL3 must open a window; got `{sdl3.getError()}`."
  defer: sdl3.destroyWindow(window)
  if not options.is_hidden:
    if not options.isDriven: speech.open(window)
    sdl3.showWindow(window)
  defer: speech.close()
  sdl3.setWindowMinimumSize(window, WIDTH_WINDOW_LEAST, HEIGHT_WINDOW_LEAST)
  # Storyboard is one size on every machine, so it follows no scale.
  if len(options.path_storyboard) == 0 and
      window.followScale(WIDTH_WINDOW_LEAST, HEIGHT_WINDOW_LEAST):
    window.sizeWindow(PIXELS_WIDTH, PIXELS_HEIGHT)
  if not (options.is_hidden or options.isDriven): window.fitScreen(PIXELS_WIDTH, PIXELS_HEIGHT)
  if options.is_outside_driven:
    window.fitScreen(SIZE_OUTSIDE_DRIVEN.width, SIZE_OUTSIDE_DRIVEN.height)
    sdl3.setWindowAlwaysOnTop(window, true)  # Mouse goes to whatever window stands on top.
    # Hand keyboard to other window, as where person clicks here out of other program.
    doAssert sdl3.createWindow(TITLE, 64, 64, 0) != nil,
      &"SDL3 must open a second window; got `{sdl3.getError()}`."
  # Let button go, where run stops between press and its end: whole machine would drag else.
  defer:
    when defined(windows):
      if options.is_outside_driven: outside.releaseButton()

  let context = sdl3.glCreateContext(window)
  doAssert context != nil, &"SDL3 must make an OpenGL context; got `{sdl3.getError()}`."
  defer: sdl3.glDestroyContext(context)
  gl.loadEntries()
  sdl3.glSetSwapInterval(if options.is_novsync: 0 else: 1)
  echo &"OpenGL: {gl.getString(gl.VERSION)}"

  let
    path_font = fontFaceAt(ENV_FONT, FONT_FACE)
    path_font_math = fontFaceAt(ENV_FONT_MATH, FONT_FACE_MATH)
    path_font_symbol = fontFaceAt(ENV_FONT_SYMBOL, FONT_FACE_SYMBOL)
    path_font_strong = fontFaceAt(ENV_FONT_STRONG, FONT_FACE_STRONG)
    path_font_title = fontFaceAt(ENV_FONT_TITLE, FONT_FACE_TITLE)
    path_font_mono = fontFaceAt(ENV_FONT_MONO, FONT_FACE_MONO)
  # Conversion is explicit, since implicit one from `let` is warned on and will be error.
  #   Four bindings outlive call, and Dear ImGui copies each path before returning.
  #     So no pointer here outlives string behind it.
  doAssert gui.init(
    window,
    context,
    cstring(path_font),
    cstring(path_font_strong),
    cstring(path_font_title),
    cstring(path_font_mono),
    cstring(path_font_math),
    cstring(path_font_symbol),
  ), "Dear ImGui must start; got `false` from `gui.init`."
  defer: gui.shutdown()
  gui.restSeconds(cfloat(MILLISECONDS_TIP) / 1000.0)
  gui.setTones(
    LUT_RGBA_BY_TONE[Tone.Accent].channels, LUT_RGBA_BY_TONE[Tone.SurfaceSolid].channels,
    LUT_RGBA_BY_TONE[Tone.Border].channels, LUT_RGBA_BY_TONE[Tone.Body].channels,
  )
  # Second line only where there was file to load.
  #   Absent one is already reported by `fontFaceAt`, with what to do about it.
  #   Repeating it with empty path says less.
  if not gui.isFontLoaded() and path_font.len > 0:
    echo &"Font face `{path_font}` would not load; operator notation will draw as boxes."

  let size_opening = window.sizeOpening(options)
  var
    renderer = initRenderer()
    scene = initScene()
    camera = initCameraDefault(size_opening.width, size_opening.height)
    panel = initPanel(
      if len(options.path_screenshot) > 0: options.path_screenshot
      else: PATH_EXPORT_DEFAULT,
    )
  panel.is_vsync_enabled = not options.is_novsync
  # Open help panel where command line asked for tab in it.
  if options.path_help_driven.isSome: panel.help = initSlide(is_open = true)
  # Open top menu where command line asked for it, for reason help's tab is opened.
  panel.is_menu_top_open = options.is_menu_driven

  # Open on storyboard's seeds alone, unless saved scene or demo was asked for instead.
  #   Window and script then agree on where construction starts.
  # Scripted run starts its own clock at zero, so opening scene is born at frame zero.
  let now_startup = if options.isDriven: 0.0 else: secondsNow()
  doAssert not (options.scale_demo.isSome and len(options.path_load_scene) > 0),
    &"`--demo` and `--load-scene` each replace the opening scene, ask for one; got " &
    &"`{options.scale_demo}` with `{options.path_load_scene}`."
  if options.scale_demo.isSome:
    # Frame for window this run opens at; reader who resizes reframes by looking.
    let (width_drawn, height_drawn) = window.sizeDrawn
    showOrrery(scene, camera, width_drawn, height_drawn, options.scale_demo.get, now_startup)
  elif len(options.path_load_scene) > 0:
    echo loadScene(scene, options.path_load_scene, LANGUAGE_WINDOW, now_startup)
  else:
    # Replay rather than place whole, as loaded scene and browser's opening are.
    #   Not inside `addSeeds`, because `runStoryboard` sweeps each step's animation
    #   on clock of its own.
    addSeeds(scene, now_startup)
    scene.replayFrom(now_startup)
  if options.is_filled: fillSceneForBenchmark(scene, now_startup)
  HISTORY_DESKTOP.initHistory(scene, camera)

  if len(options.path_storyboard) > 0:
    runStoryboard(window, renderer, options.path_storyboard, panel, scene, camera)
  else:
    runInteractive(window, renderer, options, panel, scene, camera)


when not defined(guiapp): main()
else:
  proc mainUnseen() =
    ## Run `main`, and write why it stopped where run that nobody attends is read.
    ##   Program without console has Nim show that in box, which nobody clicks in such run.
    try: main()
    except Exception as failure:
      stderr.write "Error: " & failure.msg & "\n"
      quit(1)

  if commandLineParams().anyIt(it in ["--drive-outside", "--hidden"]): mainUnseen()
  else: main()
