## Read what fingers on view ask for: press, tap, drag, turn, or two fingers together.
##
## Press target chooses scheme, as it does for mouse.
##   Finger that comes down on lone object holds it, and builds from it once it moves.
##   Finger that comes down on anything else turns view.
##   Second finger ends both, and two of them carry what each took; see `interaction.carryGrip`.
## Front-end hands each event over in order it came, and does what answer names.
##   One module decides for both, so finger means one thing on page and in window.
##     Page's script held these rules alone before window took fingers.
##   Cost: each side asks hover between `land` and `press`, since pick needs its frame's view.
##     Core holds neither view nor placements, and either as parameter would be passed through.
## Table maps event to calls, in order that front-end makes them:
##
##   | event  | calls                                                           |
##   |--------|-----------------------------------------------------------------|
##   | down   | `land`; `Lone`: hover, `press`; `Pair`: `gripFingers` of `pair` |
##   | move   | `move`; `Building`: hover once in frame; `Turning`: turn view   |
##   | up     | `lift`; `Built`: `endDrag`; `Tapped`: hover, `tapped`; `rest`   |
##   | cancel | `lift` with `is_cancelled`; `rest`                              |
##   | frame  | `takePair`: `carryGrip`; `mature`: select what it names         |
##
## Finger that lands while mouse holds button is not handed over at all, by either side.
##   Core tells no finger from cursor of drag, and both would steer one.
##
## Shared between desktop (`main.nim`) and browser (`bridge.nim`) render paths.

{.experimental: "strictFuncs".}

import std/options

import ./[interaction, picking]



#[ Finger Configuration ]#

const  #  Bound fingers followed, and time of tap.
  FINGERS_MAX* = 10  ## Follow this many fingers at once; later one is not followed at all.
  SECONDS_TAP* = 0.35
    ## Take press lifted sooner than this for tap, where it neither moved nor selected.
    ##   Under `SECONDS_LONG_PRESS`, so no press is both.



#[ Type Definitions ]#

type  #  Define fingers on view, and what each event of one asks.
  FingerLanding* {.pure.} = enum  ## Define what finger that came down begins.
    Lone,  ## Begin press: pick what stands under it, then call `press`.
    Pair,  ## Begin grip of two: take what each finger holds.
    Crowd  ## Begin nothing: view rests while three fingers stand or more.

  FingerMotion* {.pure.} = enum  ## Define what finger that moved asks.
    Nothing,  ## Ask nothing: press may yet become drag, or pair is read once in frame.
    Building,  ## Carry construction drag, whose hover must be picked again.
    Turning  ## Turn view from where finger was to where it is.

  FingerLifting* {.pure.} = enum  ## Define what finger that went up ends with.
    Nothing,  ## End gesture that has done its work already.
    Built,  ## Release construction drag, which `interaction.endDrag` resolves.
    Tapped  ## End tap at `place_pressed`, which `tapped` resolves.

  FingerTap* {.pure.} = enum  ## Define what tap does to selection.
    Nothing,  ## Leave it: long press starts selection, and tap alone does not.
    Clear,  ## Drop it, since empty space is only way finger has to let go of it.
    Toggle  ## Add object under finger, or drop it.

  Finger = object  ## Define one finger that stands on view.
    id: int
    place: ScreenPosition

  Press = object  ## Define press of finger that stands alone.
    started: float  ## Record when it landed, on clock every caller passes as `now`.
    handle: Option[int]  ## Name object it came down on.
    is_drag_possible: bool  ## Tell whether that object is one drag can start from.
      ##   Decided as press lands and never again: press that can build never turns view.
      ##     Finger that eased into its drag turned view for frame or two before slop.
      ##       Hover rests while camera moves, so drag that followed built nothing.
    has_moved: bool  ## Tell whether it left `PIXELS_TAP_SLOP`, and so stopped being press.
    has_selected: bool  ## Tell whether it matured, so that lift is no tap.

  Fingers* = object  ## Define fingers that stand on view, in order they landed.
    standing: array[FINGERS_MAX, Finger]
    count: int  ## Bound every walk over `standing`.
    pressing: Option[Press]  ## Hold press, while one finger stands that never stood with another.
    place_pressed*: ScreenPosition  ## Record where last lone press landed.
    is_building: bool  ## Tell whether that press became construction drag.
    gripped: Option[array[2, int]]  ## Name two fingers of grip by their ids, in landing order.
      ##   Order is grip's: each finger is solved against what it took.
    is_pair_moved*: bool  ## Tell whether either has moved since `takePair` last answered.
      ##   Read by page before it asks: empty pair of places is copied there in each frame.
    has_stood: bool  ## Tell whether any finger stood on view since `rest` last left it.



#[ Standing Fingers ]#

func count*(fingers: Fingers): int = fingers.count
  ## Count fingers that stand on view.


func find(fingers: Fingers, id: int): Option[int] =
  ## Find where finger `id` stands in landing order.
  for index in 0..<fingers.count:
    if fingers.standing[index].id == id: return some(index)


func isStanding*(fingers: Fingers, id: int): bool = fingers.find(id).isSome
  ## Tell whether finger `id` landed on view and stands on it yet; one on sheet never does.


func pair*(fingers: Fingers): Option[array[2, ScreenPosition]] =
  ## Read places of two fingers that grip, in order they landed; none unless just they stand.
  if fingers.count != 2 or fingers.gripped.isNone: return
  let
    first = fingers.find(fingers.gripped.get[0])
    second = fingers.find(fingers.gripped.get[1])
  if first.isNone or second.isNone: return
  some([fingers.standing[first.get].place, fingers.standing[second.get].place])


func takePair*(fingers: var Fingers): Option[array[2, ScreenPosition]] =
  ## Read that pair where either finger has moved since last asked, once in each frame.
  ##   Each finger's move is event of its own, so between two of them one place is new and other
  ##     old: grip solved there chased half of each step.
  if not fingers.is_pair_moved: return
  fingers.is_pair_moved = false
  fingers.pair



#[ Events ]#

func dropCancelled(fingers: var Fingers, interaction: Interaction) =
  ## Forget drag that Escape ended under finger, so its lift builds nothing.
  if not interaction.is_dragging: fingers.is_building = false


func land*(
  fingers: var Fingers; interaction: var Interaction; id: int; place: ScreenPosition
): FingerLanding =
  ## Take finger that came down, and say what it begins.
  ##   Gesture starts by saying that it moves no camera, since release before it can go missing.
  if fingers.count == 0: interaction.is_dragging_camera = false
  fingers.has_stood = true
  let index = fingers.find(id)
  if index.isSome:
    # Its lift went missing, so drag of its last press ends here and builds nothing.
    fingers.standing[index.get].place = place
    if fingers.is_building: interaction.cancelDrag()
    fingers.is_building = false
  elif fingers.count < FINGERS_MAX:
    fingers.standing[fingers.count] = Finger(id: id, place: place)
    inc fingers.count
  if fingers.count == 1:
    fingers.place_pressed = place
    interaction.updateCursor(place.x, place.y)
    return FingerLanding.Lone

  # End press and drag of first finger, since reader has visibly left both.
  fingers.pressing = none(Press)
  interaction.cancelHold()
  if fingers.is_building:
    interaction.cancelDrag()
    fingers.is_building = false
  if fingers.count != 2: return FingerLanding.Crowd
  fingers.gripped = some([fingers.standing[0].id, fingers.standing[1].id])
  FingerLanding.Pair


func press*(fingers: var Fingers, interaction: var Interaction, now: float) =
  ## Begin press of lone finger on what stands under it, once hover has been picked there.
  interaction.beginPress(now)
  fingers.pressing = some(Press(
    started: now,
    handle: interaction.index_hover,
    is_drag_possible: interaction.isConstructibleByTouch,
  ))
  if interaction.index_hover.isSome: interaction.beginHold(interaction.index_hover.get, now)


func move*(
  fingers: var Fingers;
  interaction: var Interaction;
  id: int;
  place: ScreenPosition;
  now: float;
): tuple[motion: FingerMotion, before: ScreenPosition] =
  ## Follow finger that moved, and say what it asks, with place it came from.
  let index = fingers.find(id)
  if index.isNone: return
  fingers.dropCancelled(interaction)
  result.before = fingers.standing[index.get].place
  fingers.standing[index.get].place = place

  # Decide once whether press is one: hover still reads object that it came down on.
  if fingers.pressing.isSome and not fingers.pressing.get.has_moved:
    let
      offset_x = place.x - fingers.place_pressed.x
      offset_y = place.y - fingers.place_pressed.y
    if offset_x * offset_x + offset_y * offset_y > PIXELS_TAP_SLOP * PIXELS_TAP_SLOP:
      fingers.pressing.get.has_moved = true
      interaction.cancelHold()
      if fingers.pressing.get.handle.isSome:
        # Wait before wheel opens: finger has no second button to ask for it with.
        fingers.is_building = interaction.beginDrag(MenuArming.OnDwell, now)

  if fingers.is_building:
    interaction.updateCursor(place.x, place.y)
    result.motion = FingerMotion.Building
  elif fingers.count == 1:
    if fingers.pressing.isSome and fingers.pressing.get.is_drag_possible: return
    interaction.is_dragging_camera = true
    result.motion = FingerMotion.Turning
  elif fingers.count == 2:
    interaction.is_dragging_camera = true
    fingers.is_pair_moved = true


func lift*(
  fingers: var Fingers; interaction: var Interaction; id: int; now: float; is_cancelled = false
): FingerLifting =
  ## Take finger away, and say what it ends with.
  ##   Call `rest` once that is done: `endDrag` still reads what stands under finger.
  ##   `is_cancelled` says that system took finger, which is no release: it builds and taps nothing.
  let index = fingers.find(id)
  if index.isNone: return
  fingers.dropCancelled(interaction)
  interaction.releaseHold(now)
  if fingers.is_building:
    fingers.is_building = false
    if is_cancelled: interaction.cancelDrag() else: result = FingerLifting.Built
  elif fingers.pressing.isSome and not is_cancelled:
    let pressing = fingers.pressing.get
    if not pressing.has_moved and not pressing.has_selected and
        now - pressing.started < SECONDS_TAP:
      result = FingerLifting.Tapped
  fingers.pressing = none(Press)

  # Close gap, so that those left keep order they landed in.
  dec fingers.count
  for later in index.get ..< fingers.count: fingers.standing[later] = fingers.standing[later + 1]
  if fingers.count < 2:
    # Drop grip with either finger: one left turns view as one does, and third that lands
    #   later takes new grip rather than this one.
    fingers.gripped = none(array[2, int])
    fingers.is_pair_moved = false
    interaction.grip = none(GripFingers)


func rest*(fingers: var Fingers, interaction: var Interaction) =
  ## Leave view once no finger stands on it: finger leaves no cursor behind to hover with.
  ##   Does nothing where none stood there, so mouse that turns or hovers goes on.
  if fingers.count > 0 or not fingers.has_stood: return
  fingers.has_stood = false
  interaction.is_dragging_camera = false
  interaction.leaveView()


func drop*(fingers: var Fingers, interaction: var Interaction, now: float) =
  ## Let go of every finger, as if system took each: their lifts go to whoever took window over.
  while fingers.count > 0:
    discard fingers.lift(
      interaction, fingers.standing[fingers.count-1].id, now, is_cancelled = true
    )
  fingers.rest(interaction)



#[ Selection ]#

func mature*(fingers: var Fingers, interaction: var Interaction, now: float): Option[int] =
  ## Say which object press selects, once and in frame its outline fills, and retire spent hold.
  result = interaction.takeHold(now)
  if result.isSome and fingers.pressing.isSome: fingers.pressing.get.has_selected = true
  if interaction.isHoldSpent(now): interaction.cancelHold()


func tapped*(interaction: Interaction, has_selection: bool): FingerTap =
  ## Say what tap does, once hover has been picked where it fell.
  ##   Backdrop counts as empty space, though click selects it: long press reaches it instead.
  if interaction.index_hover.isNone or interaction.is_hover_backdrop: FingerTap.Clear
  elif has_selection: FingerTap.Toggle
  else: FingerTap.Nothing
