## Undo and redo over scene-content edits, as one timeline ring plus cursor.
##
## `Scene` and `Camera` are plain fixed-size value types.
## So recording step is value copy, not diff or inverse-operation log.
##   One ring holding whole timeline plus one cursor does both jobs.
##     Entry at cursor always equals live state.
##     Undo and redo move cursor and copy entry back out.
##     Fresh edit truncates redo-able future before appending.
##   `handleAt` is only place timeline position becomes array index.
##   Cost: `CAPACITY_HISTORY` whole scenes of fixed reservation; see that constant.
## Camera's stance rides along, never moves timeline by itself.
##   Each step records where camera stood when its edit was made.
##     So undoing construction puts view back where it was made from.
##   Stance alone, never whole camera value: lens is reader's setting.
##     Speed is no part of camera at all.
##   Stance about world origin (`camera.stanceWorld`), as scene is stored: view origin is
##       stored nowhere.
##     Cost: step restored far out lands on world's doubles.
##       Doubles there step by 17 to 35 m two million units out.
## Selection rides across step where caller hands it over, kept wherever it names same object.
##   See `keepNaming` in `selection.nim`.
##   Step's camera belongs to *edit*, not state.
##     Stepping off step and stepping back onto it restore that one camera.
##     Restoring camera of state arrived at hands back view *previous* edit was made from.
##   First entry is exception: no edit leads into seeded state, so its camera is never
##   restored. Kept anyway, so `Step` means one thing everywhere.
##   Orbit is not own undoable step: timeline is about scene content.
##     Camera gesture emits event per pixel, so recording one needs settle rule.
##     Cost: accidental orbit is not undoable on its own.
## Scoped to discrete scene-content edits.
##   They are add, apply-operation, remove, visibility toggle and ink recolour.
##   Not covered: live label editing and coefficient drags.
##     They are continuous inputs with no clean commit boundary.
##     Recording every keystroke would flood timeline.
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.

{.experimental: "strictFuncs".}

import std/strformat

import ./[camera, scene, selection]



#[ History Configuration ]#

const CAPACITY_HISTORY* {.define: "visualiser.history_capacity".} = 32
  ## Fix how many steps of timeline are retained.
  ##   Costs `CAPACITY_HISTORY * sizeof(Step)` of fixed reservation.
  ##     `Step` is whole `Scene`, so this scales with `scene.OBJECTS_MAX`: not cheap.
  ##     Largest reservation binary makes, counted by `main.BYTES_MEMORY_TOTAL`;
  ##     figures in `PROVENANCE.md`.
  ##   Kept at 32: depth costs nothing per edit (see `record`).
  ##     So what remains is flat reservation, linear per step.
  ##   One lever to pull if page must be lighter.
  ##   Settable beside `visualiser.objects_max` and `visualiser.label_max`.
  ##     So suite runs once at defaults and once at capacities small enough that test reaches them.
  ##       E.g. `--define:visualiser.history_capacity=8`.

static:
  doAssert CAPACITY_HISTORY >= 2,
    &"History must hold an initial state and one edit; got `{CAPACITY_HISTORY}`."



#[ Type Definitions ]#

type  #  Define committed step, and ring timeline that holds steps.
  Step* = object  ## Define one committed edit: scene it produced, and where camera stood.
    scene*: Scene
    stance*: CameraStance  ## Record where view stood as *this* step's edit was made, about world.
      ##   Stance to restore in either direction across this step, not on arriving at its scene.
      ##   First entry's is never restored: no edit leads into it.

  History* = object  ## Define fixed-capacity timeline of steps, with cursor onto live one.
    ##   Array is ring: `count` and `cursor` are timeline positions.
    ##     `first` says which handle holds oldest, and `handleAt` alone relates them.
    ##     Dropping oldest step moves one integer; see `record`.
    entries: array[CAPACITY_HISTORY, Step]  ## Store snapshot per committed edit, in ring order.
      ##   Reach one through `handleAt`, never by indexing directly.
    first: int  ## Give array handle holding oldest step, timeline position 0.
    count: int  ## Count valid timeline entries so far, <= `CAPACITY_HISTORY`.
    cursor: int  ## Give timeline position of entry equal to live scene right now.



#[ Ring Indexing ]#

func handleAt(history: History, position: int): int =
  ## Report array handle holding step at `position` along timeline, 0 being oldest retained.
  ##   Every read and write of `entries` goes through here.
  ##     Position is not array index, and two must never be spelled same way.
  (history.first + position) mod CAPACITY_HISTORY



#[ History Editing ]#

func initHistory*(history: var History, scene: Scene, camera: Camera) =
  ## Start fresh one-entry timeline anchored at current state.
  ##   Call whenever scene is reset (program start, load, clear).
  ##     So undo never reaches earlier than tracking began.
  ##   Fills timeline caller holds, field by field.
  ##     Returning `History` deep-copies every retained scene on JS backend.
  ##     `Step` literal copies scene twice; caller owning storage is Art. IV.6.
  ##   `camera` completes entry rather than being read back; see `Step.stance`.
  history.entries[0].scene = scene
  history.entries[0].stance = camera.stanceWorld
  history.first = 0
  history.count = 1
  history.cursor = 0


func record*(history: var History, scene: Scene, camera: Camera) =
  ## Commit current state as timeline's new latest entry, discarding redo-able future.
  ##   Call once, right after edit settles.
  ##   `camera` is where view stood as edit was made; it never appends step of own.
  history.cursor.inc
  if history.cursor >= CAPACITY_HISTORY:
    # Retire oldest entry by advancing `first`, handing its handle to step about to be written.
    #   Shifting every entry down instead was one scene copy per retained step per edit.
    history.first = (history.first + 1) mod CAPACITY_HISTORY
    history.cursor = CAPACITY_HISTORY - 1
  # Copy scene once, field by field; see `initHistory`.
  let handle = history.handleAt(history.cursor)
  history.entries[handle].scene = scene
  history.entries[handle].stance = camera.stanceWorld
  history.count = history.cursor + 1


func isUndoable*(history: History): bool = history.cursor > 0
  ## Report whether earlier entry exists to undo back to.


func isRedoable*(history: History): bool = history.cursor < history.count - 1
  ## Report whether later entry exists to redo forward to.


func undo*(history: var History, scene: var Scene, camera: var Camera): bool
  {.discardable.} =
  ## Move cursor one entry earlier and copy that entry's scene back out.
  ##   Camera restored is one step just undone was made from.
  ##   Reports whether earlier entry existed.
  ##   Scene and camera come from *different* entries on purpose.
  ##     Scene is earlier state.
  ##     Camera belongs to step being stepped off, view whatever vanished was last visible in.
  ##   Caller holding camera tween has it adopt next aim as delivered.
  ##     Otherwise standing aim carries view straight back off restored placement.
  ##     See `CameraTween.adoptNext`.
  ##   Stance alone crosses, never whole camera value.
  ##     Lens is reader's setting, and `camera.CameraStance` says nothing aiming camera may
  ##     rewrite it. Whole-value assignment handed back lens of step arrived at.
  if not history.isUndoable: return false
  camera = camera.placed(history.entries[history.handleAt(history.cursor)].stance)
  history.cursor.dec
  # Restore through `restoreFrom`, never assignment: revision must pass every one drawn.
  scene.restoreFrom(history.entries[history.handleAt(history.cursor)].scene)
  true


func redo*(history: var History, scene: var Scene, camera: var Camera): bool
  {.discardable.} =
  ## Move cursor one entry later and copy it back into scene and camera.
  ##   Reports whether later entry existed. Same tween caveat as `undo`.
  ##   Both come from entry arrived at, same step `undo` reads its camera from.
  ##     So crossing one step either way puts view in same place.
  ##   Stance alone crosses, as in `undo`.
  if not history.isRedoable: return false
  history.cursor.inc
  scene.restoreFrom(history.entries[history.handleAt(history.cursor)].scene)
  camera = camera.placed(history.entries[history.handleAt(history.cursor)].stance)
  true


func undo*(
  history: var History, scene: var Scene, camera: var Camera, picked: var Selection
): bool {.discardable.} =
  ## Undo, keeping every pick that still names object it named.
  ##   Entry left is live scene as it stood, so it says what each pick named.
  let left = history.handleAt(history.cursor)
  result = history.undo(scene, camera)
  if result: picked.keepNaming(history.entries[left].scene, scene)


func redo*(
  history: var History, scene: var Scene, camera: var Camera, picked: var Selection
): bool {.discardable.} =
  ## Redo, keeping every pick that still names object it named; see `undo`.
  let left = history.handleAt(history.cursor)
  result = history.redo(scene, camera)
  if result: picked.keepNaming(history.entries[left].scene, scene)
