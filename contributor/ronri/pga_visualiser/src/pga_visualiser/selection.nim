## Hold which objects are picked right now, as ordered fixed-capacity list of handles.
##
## Order is whole point, and reason this is list rather than set.
##   Operation reads operands positionally, so first handle picked is `m` and second is `n`.
## Selection is deliberately not part of `Scene`: view of scene, not content.
##   Never saved to scene file, never recorded on undo timeline.
##   Step across timeline keeps each pick that still names same object; see `keepNaming`.
## Plain fixed-size value type with no refs, like `History` beside it.
##   Copying one is value copy, so it can live in GUI's own state struct without allocator.
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.
##   Browser drives it through `bridge`'s `nimSelect*` exports.
##     It keeps no parallel list in JavaScript.
##     So every rule about membership, order and arity is written once.

{.experimental: "strictFuncs".}

import std/options

import ./[marker, scene]



#[ Type Definitions ]#

type  #  Define picked handles, and clock of each selected object's pulse.
  Selection* = object  ## Define handles picked, in order they were picked.
    handles: array[OBJECTS_MAX, int]  ## List picked handles, oldest pick first.
      ##   First `count` are live.
    count: int  ## Count handles picked so far, <= `OBJECTS_MAX`.
    count_changes: int  ## Count how many times membership or order has changed; see `revision`.

  PulseClock* = object  ## Define each selected object's orientation pulse between frames.
    ##   Travel in screen pixels per handle, integrated and reduced, not position computed from
    ##     clock.
    ##   Two faults decided this; second is why units are pixels, not fraction.
    ##     Phase read off time meant `frac(now·speed ÷ around)`.
    ##       Outline's length changes whenever camera moves.
    ##       After few laps one-percent change in length throws answer most of lap.
    ##       So comet teleports.
    ##     Carrying phase across frames fixed that.
    ##       But phase is *fraction of outline measured this frame*.
    ##       Phase is turned back into position by current length from current first point.
    ##       For line both are viewport-clip artefacts, so head still slid under camera.
    ##     Carried now is distance travelled from outline's anchor, in pixels.
    ##       Advanced by `speed·seconds` with no camera quantity in advance, so fixed screen pace
    ##         is true by construction.
    ##   Travel is reduced into current lap every frame, load-bearing.
    ##     Unbounded travel read as `travelled mod lap` amplifies one-percent change in lap.
    ##       Factor is laps accumulated: first fault in new units.
    ##     Reduced each frame amplification is exactly one.
    ##       Only discontinuity left is lap arriving up to one frame's shrink early.
    ##     Where clip edge recedes faster than comet, that early lap recurs each frame.
    ##       Head then rides wrap seam with edge.
    ##   Reduced about outline's anchor, signed, not from lap's start; see `travelAdvanced`.
    ##   Plain fixed array, like `Scene` and `Meshes`, not arena allocation.
    ##     One float per handle with compile-time bound and program-long lifetime needs no arena.
    ##       See `arena.nim` header.
    ##     Not double buffered either: update reads and writes one handle and consults no
    ##       neighbour.
    ##     `arena.nim` is desktop-only in any case.
    ##   Here rather than `marker.nim` because indexed by *handle*, over exactly selected set.
    ##     Selected set is view of scene this module already is.
    travels: array[OBJECTS_MAX, float]  ## Track each handle's travel along its marker's outline.
      ##   In screen pixels from outline's anchor, signed: from minus lap behind it to lap ahead.
    seconds_last: Option[float]  ## Record clock reading `tick` last saw, for step between frames.



#[ Reading Selection ]#

func len*(selection: Selection): int = selection.count
  ## Count handles picked.


func revision*(selection: Selection): int = selection.count_changes
  ## Report how many times this selection has changed.
  ##   Front-end holding last frame's meshes compares this, never whole selection.
  ##     Two selections compared as values walk `OBJECTS_MAX` ints.
  ##     Copying one to remember it is `OBJECTS_MAX` more, per frame, whatever is picked.


func at*(selection: Selection, position: int): int = selection.handles[position]
  ## Read handle picked at position, oldest pick first.
  ##   Position 0 is operand `m`, position 1 is `n`; callers bound themselves against `len`.


func contains*(selection: Selection, handle: int): bool =
  ## Report whether handle is picked.
  ##   Walks picks; loop asking per object marks once instead (`markOnto`).
  for position in 0..<selection.count:
    if selection.handles[position] == handle: return true
  false


func markOnto*(selection: Selection, marks: var openArray[bool], is_marked = true) =
  ## Set mark of each picked handle in `marks` to `is_marked`, at cost of picks alone.
  ##   Frame loop asks per object whether it is picked, and `contains` walks picks per ask:
  ##   loop then costs objects times picks, which select all at capacity squares.
  ##   Loop marks once, reads one mark per object, then clears same marks with `false`.
  ##     So neither walk reaches capacity, and marks need no reset of their own.
  for position in 0..<selection.count: marks[selection.handles[position]] = is_marked


func impliedArity*(selection: Selection): Arity =
  ## Read arity selection implies.
  ##   One handle names unary operation's operand; two or more name binary operation's `m`
  ##   and `n`.
  ##   Two *or more*: picker offering `m` and `n` still acts on first two of longer selection.
  ##     Reverting to unary would silently drop second operand.
  ##   Empty selection implies nothing.
  ##     It reports unary only because `Arity` cannot say neither; callers check `len` first.
  if selection.count >= 2: Arity.Two else: Arity.One


func isAllHidden*(selection: Selection, scene: Scene): bool =
  ## Report whether every picked object is hidden.
  ##   Lets control acting on whole selection name what it would do: `show` where all
  ##   hidden, `hide` otherwise.
  ##   Rule about selection rather than about either object.
  ##     So it lives here instead of each front-end folding `isVisible` its own way.
  ##   Empty selection is not hidden: nothing there to show.
  if selection.count == 0: return false
  for position in 0..<selection.count:
    if scene.isVisible(selection.handles[position]): return false
  true



#[ Editing Selection ]#

func clear*(selection: var Selection) =
  ## Drop every pick.
  if selection.count == 0: return
  selection.count = 0
  inc selection.count_changes


func selectOnly*(selection: var Selection, handle: int) =
  ## Replace whole selection with one handle.
  if selection.count == 1 and selection.handles[0] == handle: return
  selection.handles[0] = handle
  selection.count = 1
  inc selection.count_changes


func addAll*(selection: var Selection, handles: openArray[int]) =
  ## Add each of `handles` not yet picked to end of selection, in order given.
  ##   Earlier picks keep their places, so operands `m` and `n` stay where reader picked them.
  ##     Objects list hands over every row its search shows.
  ##     Rows it keeps include selection itself.
  ##       So replacing selection would reorder picks reader made.
  ##   One change however many handles, so front-end redraws once rather than once per pick.
  ##   Handle already picked, or given twice, is picked once, where it first stands.
  ##   Nothing new to add changes nothing, so revision stands, as `selectOnly`'s does.
  var is_picked: array[OBJECTS_MAX, bool]
  for position in 0..<selection.count: is_picked[selection.handles[position]] = true
  let count_before = selection.count
  for handle in handles:
    if is_picked[handle]: continue
    is_picked[handle] = true
    selection.handles[selection.count] = handle
    inc selection.count
  if selection.count != count_before: inc selection.count_changes


func toggle*(selection: var Selection, handle: int) =
  ## Add handle to end of selection, or drop it where already picked.
  ##   Appending is what makes order meaningful: two objects picked become `m` and `n` in
  ##   order picked.
  for position in 0..<selection.count:
    if selection.handles[position] != handle: continue
    for shift in position ..< selection.count - 1:
      selection.handles[shift] = selection.handles[shift+1]
    selection.count.dec
    inc selection.count_changes
    return
  if selection.count >= OBJECTS_MAX: return  # Every handle already picked; nothing to add.
  selection.handles[selection.count] = handle
  selection.count.inc
  inc selection.count_changes


func pruneDead*(selection: var Selection, scene: Scene) =
  ## Drop every picked handle scene no longer holds, keeping rest in pick order.
  ##   Call after removing object: freed handle is handed straight to next add.
  ##     So stale pick would silently reattach to unrelated new object.
  var kept = 0
  for position in 0..<selection.count:
    if not scene.isAlive(selection.handles[position]): continue
    selection.handles[kept] = selection.handles[position]
    kept.inc
  if kept == selection.count: return
  selection.count = kept
  inc selection.count_changes


func keepNaming*(selection: var Selection; before, after: Scene) =
  ## Drop every pick `after` holds as other object than `before` did, or not at all.
  ##   For step across undo timeline, from scene `before` to restored `after`.
  ##   Handle alone does not say: freed handle is refilled by next add.
  ##     So step across remove and add hands one handle two objects.
  ##   Creation ordinal does, since no two objects along one timeline share one.
  var kept = 0
  for position in 0..<selection.count:
    let handle = selection.handles[position]
    if not (before.isAlive(handle) and after.isAlive(handle)): continue
    if before.orderAt(handle) != after.orderAt(handle): continue
    selection.handles[kept] = handle
    kept.inc
  if kept == selection.count: return
  selection.count = kept
  inc selection.count_changes



#[ Acting on Picks ]#

func setVisibleAll*(selection: Selection, scene: var Scene, is_visible: bool) =
  ## Show or hide every picked object, as one act.
  ##   Caller records act once on undo timeline, so one undo brings all of it back.
  ##   Both front-ends' selection menus act through here (repository issue 632).
  for position in 0..<selection.count:
    scene.setVisible(selection.handles[position], is_visible)


func removeAll*(selection: var Selection, scene: var Scene) =
  ## Remove every picked object, as one act, and drop every pick with it.
  ##   Recorded once by caller, as `setVisibleAll` is.
  ##   Picks go too: freed handle goes straight to next add.
  ##     So pick left behind would reattach to unrelated new object.
  for position in 0..<selection.count:
    scene.removeObject(selection.handles[position])
  selection.clear()



#[ Pulse Clock ]#

const SECONDS_STEP_PULSE_MAX* = 0.1
  ## Treat any gap longer than this as absence rather than frame, for pulse.
  ##   Six frames at sixty per second.
  ##     Long enough that no honestly slow frame is clipped.
  ##     Short enough for tab returning from background.
  ##       Such tab does not hand comet whole minute of travel in one step.


func tick*(clock: var PulseClock, now: float) =
  ## Take frame's clock reading, so `advance` knows how long step was.
  ##   Call once per frame, before advancing any handle.
  ##   First call establishes reading and advances nothing.
  clock.seconds_last = some(now)


func secondsStep*(clock: PulseClock, now: float): float =
  ## Report seconds passed since reading `tick` last took.
  ##   Zero before first tick and for step that ran backwards.
  ##     Caller restarting clock can produce such step, and no pulse should answer it by rewinding.
  ##   Capped at `SECONDS_STEP_PULSE_MAX`.
  ##     Longer gap is backgrounded tab or moved clock.
  ##     Carrying it would land comet somewhere arbitrary, teleport this clock exists to prevent.
  if clock.seconds_last.isNone: return 0.0
  min(SECONDS_STEP_PULSE_MAX, max(0.0, now - clock.seconds_last.get))


func advance*(clock: var PulseClock; handle: int; marker: Marker; seconds: float) =
  ## Carry one handle's pulse forward by pixels `seconds` is worth, reduced into marker's lap.
  ##   Lap is what `marker` just shaped measured (`Marker.lap`).
  ##   It enters only reduction, never step.
  ##     Step is `SPEED_MARKER_PULSE*seconds` whatever camera does.
  ##   Takes marker rather than its lap, so lap and its part behind come from one shaping.
  ##   Reducing here keeps carried travel below one lap; see type's doc for why that is
  ##   load-bearing.
  if handle < 0 or handle >= OBJECTS_MAX: return
  clock.travels[handle] =
    travelAdvanced(clock.travels[handle], marker.lap, marker.lap_behind, seconds)


func travelAt*(clock: PulseClock, handle: int): float =
  ## Read one handle's pulse travel, in screen pixels from outline's anchor.
  if handle < 0 or handle >= OBJECTS_MAX: 0.0 else: clock.travels[handle]


func forget*(clock: var PulseClock, handle: int) =
  ## Send handle's pulse back to start of its lap.
  ##   Call where handle is handed to fresh object, so new selection begins comet at head.
  ##     Comet does not inherit wherever since-removed object had got to.
  if handle < 0 or handle >= OBJECTS_MAX: return
  clock.travels[handle] = 0.0
