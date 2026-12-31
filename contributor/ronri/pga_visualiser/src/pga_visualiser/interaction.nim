## Track drag gesture from one scene object to another, and apply operation it makes.
##
## Press pivot chooses scheme; button chooses whether reader is asked.
##   Drag begins only when press lands on pickable object.
##   Press on empty space is left for camera orbit or pan, so two schemes never compete
##   for one click.
##   Left button decides, right asks, over same set of choices; neither reaches anything
##   other cannot.
## What drag applies is decided at release, from operands, not from button that started it.
##   `proposalFor` reads two grades, and drag shows its answer as preview before committing.
## Preview is always what letting go right now would commit.
##   Wedge cursor stands in once wheel is open and entered.
##   `proposalFor`'s answer stands where none is, dwell wheel nobody has entered included.
##   See `endDrag`.
##   `Interaction.proposal` holds that one answer, and `endDrag` obeys it.
##   `ReleaseEffect` names three things it can amount to, i.e. nothing, refusal, object.
##     It tints rubber-band.
## Hover is tracked independently of dragging, every frame.
##   Object drag would start from shows before any button is pressed.
## Hold is touch counterpart, with no buttons to name operation.
##   Press object, keep still, and once press has lasted `SECONDS_LONG_PRESS` it selects object.
##   Elapsed fraction lives here rather than in either presentation layer.
##     How long hold takes and whether one is due are rules about gesture.
##   Both drive object's marker drawn part-built, which is what makes wait bearable.
##
## Shared between desktop (`main.nim`) and browser (`bridge.nim`) render paths;
## see PROVENANCE.md's "Render paths".

{.experimental: "strictFuncs".}

import std/[math, options, strutils]

import pga
import ./[boundary, camera, format, picking, scene, tessellate, wording]



#[ Gesture Configuration ]#

# Take every `now` in seconds, on whatever monotonic clock caller owns.
#   Same clock `scene.addObject` records birth on.
#     One reading threaded through whole release rather than two that could disagree.
#   Named in constants below, since browser's own clock reads milliseconds.

const  #  Fix timings, slops, wheel notch and reach of menu, for pointer and touch.
  SECONDS_DWELL_MENU* = 0.75
    ## Hold drag still over pivot this long and choice menu opens.
    ##   On pointer armed `MenuArming.OnDwell`, which means touch alone.
    ##   Still, not merely present.
    ##     Clock restarts whenever cursor moves further than `PIXELS_TAP_SLOP` from where it last
    ##         settled.
    ##     On presence alone, slow finger crossing ground plane tripped it mid-drag.
    ##     So construction built nothing.
    ##   Longer than threshold triggered on its own would dare be.
    ##     Only has to be slow enough never to fire on hesitation.
    ##     Usual failure of dwell menu is popping up at someone still moving.
    ##   Above `SECONDS_LONG_PRESS`, so stationary finger's two thresholds race in right
    ##   order.

  SECONDS_LONG_PRESS* = 0.50
    ## Hold touch this long on object to select it.
    ##   Long enough that tap, or first instant of drag meant to orbit camera, never matures.
    ##   Short enough that deliberate hold does not feel stuck.
    ##   Tolerable only because it is shown.
    ##     `progressHold` drives object's marker drawn part-built.
    ##     So hold reads as filling rather than as nothing happening.

  SECONDS_SWELL_GROW* = 0.12
    ## Take this long to swell touched object's marker clear of finger, before its fill begins.
    ##   Own phase ahead of fill, so marker is already at size it fills at.
    ##     Bar that grows and fills at once is two motions saying one thing, and growing wins.
    ##   Quick enough to read as marker getting out of way rather than delay.
    ##   Lengthens press end to end, to `SECONDS_SWELL_GROW + SECONDS_LONG_PRESS`.
    ##     Fill keeps whole duration, so part reader watches is unchanged.

  SECONDS_SWELL_SHRINK* = 0.15
    ## Take this long to settle swollen marker back to true size after finger lifts.
    ##   Slower than grow: grow is getting out of way.
    ##     This is marker arriving at what it stays as.
    ##     Outline that snaps reads as second marker replacing first.

  FRACTION_STRETCH_LEAST* = 0.05
    ## Read pointer no nearer pivot's row than this share of canvas height, on right drag
    ##   with selection.
    ##   Stretch zooms by ratio of pointer's heights over that row, which runs away near it:
    ##     pixel off row asks for zoom without bound.
    ##   Floor bounds it to tenfold over half height, on every canvas, since it is share and
    ##     not pixels.
    ##   Inside band, vertical does nothing, and what drag holds slips; see `panAcross`.

  PIXELS_TAP_SLOP* = 12.0
    ## Move press further than this and it stops being press.
    ##   Which scheme gesture enters.
    ##     Press staying inside matures into selection.
    ##     Press leaving becomes construction drag where it landed on object, camera move where it
    ##         did not.
    ##   Sized for fingertip: finger rolls few pixels on contact even held still.
    ##     Threshold tight enough for mouse makes long-press unreachable on touchscreen.
    ##   Two fingers zoom only once their gap has changed by more; see `fingersHeld`.
  RADIANS_TWIST_SLOP* = 0.21
    ## Turn two fingers further than this, in radians, and their twist begins to roll.
    ##   Twelve degrees: pinch and pan both wander few degrees without meaning to.
    ##     Reader who means to roll turns much further than that.
    ##   See `fingersHeld`.

  PIXELS_CLICK_SLOP* = 6.0
    ## Move pointer press further than this and it stops being click.
    ##   Not `PIXELS_TAP_SLOP`: mouse resting on desk does not roll, so pointer that wandered
    ##   this far was moved on purpose.
    ##   Fingertip's allowance would swallow short deliberate drags.
    ##     Such drags run between two objects overlapping on screen.

  # Bound click by distance alone, never by time.
  #   Time bound dropped clicks hand lingered on; see `isClick`.

  FACTOR_DOLLY_NOTCH* = 1.12
    ## Scale distance to pivot by this for each notch of wheel, on both front-ends.
    ##   See `factorWheel`.
  PIXELS_NOTCH* = 100.0
    ## Count this much of wheel's travel as one notch.
    ##   Page reads pixels. Window reads turns from SDL, and takes for each as many pixels as
    ##     browser of same system reports; see `controls.notchesTurn`.
    ##   So both zoom by one step for turn on Windows, and by 1.2 on Linux.
  LINES_NOTCH* = 3.0
    ## Count this many lines of page's wheel travel as one notch, for browser counting lines.
    ##   Expected, not measured, as `PIXELS_NOTCH` is: three lines is usual scroll of one notch.

  PIXELS_MENU_REACH* = 76.0
    ## Set reach from menu's centre to centre of each of its four wedges.
    ##   Wide enough that wedge clears cursor and object under it.
    ##   Each is past WCAG 2.5.8's 24-pixel pivot once `PIXELS_MENU_DEADZONE` is subtracted.
    ##   Short enough to stay one wrist movement, since menu opens mid-drag.

  PIXELS_MENU_DEADZONE* = 26.0
    ## Choose nothing while cursor stands inside this distance of menu's centre.
    ##   Way out of opened menu without committing.
    ##   Reason dwell menu is safe to open unasked: it opens centred on cursor.
    ##     So reader who did not want it is already in deadzone.

  PIXELS_MENU_CORNER_FURTHEST* = 103.9
    ## Record furthest any wedge's outer corner sits from menu centre, measured.
    ##   Not derivable here: wedge is as wide as its label.
    ##     Only render path knows what its font face laid that out as.
    ##     Read off drawn rects in browser build; all four labels are fixed, so one number.
    ##   Kept beside constant it justifies.
    ##     So wider label or longer reach surfaces as number no longer clearing
    ##         `PIXELS_MENU_DISENGAGE`.
    ##     It does not surface as menu closing on wedge.

  PIXELS_MENU_DISENGAGE* = 150.0
    ## Let open menu go of drag entirely past this distance from its centre.
    ##   Makes wheel opened on wrong object recoverable.
    ##     It closes, and drag stops being latched to that destination.
    ##     Travelling on to another object opens it there.
    ##     Source is never touched, so pair re-aims rather than chains.
    ##   Bounds `choiceAt`'s overshoot, unbounded on purpose for fast throw.
    ##     Both cannot hold; re-aiming was chosen.
    ##   Sited off `PIXELS_MENU_CORNER_FURTHEST`, leaving clearance past furthest point throw
    ##   could aim at.

const  #  Fix size, padding, rounding and opacity of menu's wedges.
  HEIGHT_MENU_WEDGE* = 30.0
    ## Set size of one wedge's short axis, in pixels.
    ##   Past WCAG 2.5.8's 24-pixel pivot on short axis, which binds.
    ##   Long axis comes from label, measured by render path drawing it.
  PADDING_MENU_WEDGE* = 22.0  ## Pad wedge's label, so short name still reads as button.
  ROUNDING_MENU_WEDGE* = 8.0
    ## Round wedge's corners by this radius.
    ##   Selection menu's own button radius: this menu and that one are same control in two
    ##   postures.
  WIDTH_MENU_WEDGE_BORDER* = 1.0
    ## Stroke hairline round wedge this thick, matching selection menu's buttons.
  RADIUS_MENU_CENTRE* = 5.0
    ## Mark menu's centre, where nothing is chosen, with dot of this radius.
    ##   Well inside `PIXELS_MENU_DEADZONE`, so it reads as mark rather than boundary.
  ALPHA_MENU_WEDGE* = 0.96
    ## Fill choosable wedge at this opacity.
    ##   Near-solid: surface behind is popover tone.
    ##     Chip must read as standing on scene rather than tint over it.
  ALPHA_MENU_UNOFFERED* = 0.45
    ## Fill wedge that makes nothing at this opacity, drawn rather than dropped.
    ##   Gap is unreadable, and point of fixed compass is that choice never moves.
    ##   High enough that dark chip still reads against dark scene.
  ALPHA_MENU_WORDS_UNOFFERED* = 0.6  ## Write words of that wedge at this opacity.


const  #  Bound solve of two fingers' grip, and place selection menu.
  ITERATIONS_GRIP* = 12
    ## Let one step of two fingers' grip try this many corrections; see `slideGripped`.
    ##   Each step starts from last one's answer, which fingers moved little from.
    ##     So one or two settle it; twelve bound frame when fingers jump.
  PIXELS_GRIP_SETTLED* = 0.01  ## Stop grip's solve once each finger misses by less.
  STEP_GRIP_DERIVATIVE = 1.0e-6
    ## Step each of grip's four unknowns by this for its derivative.
    ##   Unknowns are radians, log of dolly and slides in units of `GripFingers.reach`, so
    ##   one step size serves all four.
  DAMPING_GRIP_START = 1.0e-3  ## Damp grip's first correction of each step by this.
  DAMPING_GRIP_LEAST = 1.0e-6  ## Damp no correction less: kept near Gauss-Newton.
  DAMPING_GRIP_MOST = 1.0e8  ## Give up correction once damping passes this.
  HALVINGS_GRIP_FLOOR = 20
    ## Halve step this often to find how far grip may go before eye passes floor.
  DOUBLINGS_GRIP_DOLLY = 6
    ## Widen bracket on log of dolly this often at most, from one quarter.
    ##   Sixteen either way, tenfold seven times over, which no frame of fingers asks.
    ##   See `orbitGripped`.
  HALVINGS_GRIP_DOLLY = 48
    ## Halve bracket on log of dolly this often to bring places' gap to fingers'.
    ##   Bracket spans sixteen at most, so 48 halvings leave less than 1e-13 of it.
  FRACTION_GRIP_GAIN = 1.0e-9
    ## Take grip's correction only where it cuts misses by more than this part of them.
    ##   Finite derivative of unknown fingers cannot move carries rounding.
    ##     Correction it asked for cut nothing but rounding.
    ##     It rolled view 1.3e-9 radians where fingers asked no roll.

  PIXELS_LIFT_MENU_SELECTION* = 46.0
    ## Lift selection menu opened with no pointer this far above object it follows.
    ##   Above rather than on: menu straddling its object would swallow next drag off it.
  PIXELS_INSET_MENU_POINTER* = 8.0
    ## Stand corner of menu pointer opened this far from pointer: beside it, not under it.
  PIXELS_MARGIN_MENU_SELECTION* = 8.0
    ## Keep selection menu at least this far inside view, all of it where no pointer opened it.
  PIXELS_MENU_SELECTION_WIDEST = 300.0
    ## Keep this much of view right of menu that pointer opened: picker opens rightward from it.
  PIXELS_MENU_SELECTION_TALL = 60.0  ## Keep this much under it, for menu itself.

  STEP_COEFFICIENT* = 0.1  ## Move coefficient, or size of point, by this much for each arrow key.
  STEP_DISTANCE* = 0.5  ## Move distance of camera by this much, likewise, in units of scene.
  STEP_LENS* = 1.0  ## Move field of view by this much, likewise, in degrees.
  STEPS_NUMBER_MOST = 1.0e15
    ## Let arrow key move number under this many steps, which fifteen figures of text tell apart.
  SHARE_TEXT_APART = 1.0e-7
    ## Take number of field for one that its text says where they part by this share at most.
    ##   Owner can hold it in single precision, or derive it again, as camera does its distance.
    ##     Single precision parts them by up to 6e-8, and four figures show no such difference.
  PIXELS_STEP_DRAG* = 10.0  ## Move number by one step for each this many pixels it is dragged.
  PIXELS_DRAG_LEAST* = 6.0  ## Take press on number for drag once pointer has moved this far.

  MILLISECONDS_TIP* = 500  ## Say what control does once pointer has rested on it this long.
  PIXELS_TIP_RIGHT = 12.0  ## Stand those words this far right of pointer.
  PIXELS_TIP_BELOW = 18.0  ## Stand them this far under it, clear of its arrow.
  PIXELS_TIP_ABOVE = 10.0  ## Stand them this far over it, where view has no room under it.



#[ Type Definitions ]#

type  #  Define words of drag, key and button, and state interaction holds between frames.
  DragOperation* {.pure.} = enum  ## Define operation released drag may apply.
    Join,  ## Mark wedge: object through both operands.
    Meet,  ## Mark antiwedge: where two operands cross.
    Project,  ## Mark orthogonal projection of object dragged from onto one dragged to.

  DragChoice* {.pure.} = enum  ## Define everything released drag may resolve to.
    ##   Three operations plus way out to rest of catalogue.
    ##     Separate from `DragOperation` because `More` applies nothing itself: hands both
    ##       operands to apply section.
    Join, Meet, Project, More

  MenuArming* {.pure.} = enum  ## Define how drag in progress may come to open its menu.
    ##   What pointer chose at press, held for drag's whole life.
    ##     Three states rather than "forced" flag.
    ##       Mouse's left button takes pair's answer and is never interrupted by menu.
    ##       Right button asks.
    ##       Only finger, with no second button, waits.
    Never,  ## Take proposal on release; no menu, however long drag stands still.
    OnDwell,  ## Open after `SECONDS_DWELL_MENU` of standing still over pivot.
      ##   Wheel invites itself under finger pausing to aim, which also covers it.
      ##     Until first entered it may not veto release; see `endDrag`.
    Always  ## Open moment drag arrives over pivot.

  Compass* {.pure.} = enum  ## Define where choice sits in menu, always.
    ##   Fixed position per choice; unoffered ones are gaps, never packed out.
    ##     Menu whose objects move is one nobody learns to reach without reading.
    North, East, South, West

  Key* {.pure.} = enum  ## Define key 3D view itself reacts to, in neither backend's naming.
    ##   Both render paths name physical key (SDL scancode, DOM `KeyboardEvent.code`).
    ##     Each translates into this and asks `motionFor` or `actionFor`.
    ##       Each translates its mouse-button numbering into `PointerButton` likewise.
    ##     Physical so W is same key under hand on every layout.
    ##   Only keys view reacts to.
    ##     Accelerators reaching timeline and panels stay where they are, reached from anywhere.
    ##   `Shift` is key rather than flag threaded through every call.
    ##     Held exactly as movement keys are, so one mechanism carries direction and speed.
    W, A, S, D, Q, E, F,
    Left, Right, Up, Down, BracketLeft, BracketRight, Minus, Plus, Enter, Home, Shift,
    Space, Control

  Motion* {.pure.} = enum  ## Define way view keeps moving while key is held.
    ##   Separate from `KeyAction`.
    ##     Motion is applied every frame its key is down, by `driveHeld`.
    ##     Action happens once, at press.
    Forward, Back, Left, Right, Down, Up,
    RollLeft, RollRight,
    OrbitLeft, OrbitRight, OrbitUp, OrbitDown,
    DollyIn, DollyOut  ## Dolly with selection, and quicken or slow ship's speed without.

  KeyAction* {.pure.} = enum  ## Define what one press of key does to view.
    FocusPrevious, FocusNext,
    SelectFocused,  ## Select focused object alone, or add it to selection where shift is held.
    FrameSelection,  ## Bring selection into view, through framing rule.
    ViewHome  ## Return camera to placement both builds open at.

  BackOut* {.pure.} = enum  ## Define what one press of Escape sheds, in order it sheds them.
    ##   First one standing goes, one for each press, on both front-ends; see `backOut`.
    ##     Each goes before what it stands on: menu before gesture under it.
    ##       Edit and menu go before selection they were opened on.
    ##     Page reads ordinals through `bridge.nimBackOut`, and names through declarations
    ##       build derives from here.
    Help,  ## Mark help panel.
    MenuTop,  ## Mark menu `☰` opens.
    Gesture,  ## Mark drag, or hold under finger.
    Edit,  ## Mark edit session open on one object.
    MenuSelection,  ## Mark menu hung from selection.
    Selection  ## Mark selection itself.

  Hold* = object  ## Define press that selects its object once it has lasted long enough.
    handle*: int  ## Name object pressed, whose marker fills as press matures.
    started*: float  ## Record when press landed, on clock every caller passes as `now`.
    is_taken*: bool  ## Tell whether this hold's maturity has been acted on.
      ##   One-shot lives here because hold outlives its release.
      ##     Flag release handler resets goes stale while hold settles.
      ##     Maturity test then stays true, and selection fires second time and undoes itself.
    released*: Option[float]  ## Record when finger lifted, if it has.
      ##   Marker stays swollen while finger is down, and settles only once this says it may.
      ##     Swell as function of fill was back to true size exactly when selection landed.

  GripFinger* = object  ## Define what one of two fingers holds, from landing to lift.
    place*: Position  ## Place in world finger holds.
      ##   On finger's own ray, at depth of what stands under it, as right drag holds depth.
      ##     Not object's own point: two fingers on one star would hold one point, and no
      ##       spread zoom.
      ##     Over nothing, where `gripFingers` says.
    floor*: float  ## Bound least depth along sight place held may come to; zero over nothing.
      ##   Object's own, where wheel stops at it, and no nearer than place stood at landing.
      ##     Depth, not reach: place off object's own ray stands beside it.
      ##       So its reach never fell to object's and eye went on past fill.

  GripFingers* = object  ## Define two fingers' grip on what each touched.
    ##   Taken as second finger lands.
    ##   Free flight is solved afresh from `stance` at every step.
    ##     So fingers back where they landed put camera back where it stood.
    stance*: Camera  ## Record camera as second finger landed.
    fingers*: array[2, GripFinger]  ## Record what each finger holds, in order they landed.
    landed*: array[2, ScreenPosition]  ## Record pixels fingers landed on, in order they landed.
    gap_from*: Option[float]  ## Record gap zoom counts from, once fingers part or close past slop.
      ##   Slop's edge, not gap read as it was crossed.
      ##     So step crossing it zooms what lies past it alone, at any frame rate.
      ##     See `fingersHeld`.
    angle_from*: Option[float]  ## Record angle twist counts from, once fingers turn past slop.
    is_orbit*: bool  ## Tell whether grip orbits selection, rather than slides camera.
    is_open*: bool  ## Tell whether free flight's places stand at distance to pivot over nothing.
      ##   No object stands under either finger nor near pivot's depth to name theirs.
    reach_selection*: float  ## Measure selection's reach from pivot, which orbit's sphere takes.
    middle_last*: ScreenPosition  ## Record fingers' middle as orbit last carried it.
    reach*: float  ## Measure length one unit of free flight's slide stands for: mean reach of
      ##   places held.
    solution*: array[4, float]  ## Keep free flight's last answer, which next solve starts from.
    is_retaken*: bool  ## Tell whether fingers have passed slop, and places were held at reach.
      ##   Once, as fingers first close or part past slop; see `retakeClosing`.

  Interaction* = object  ## Define cursor, drag and press state held between frames.
    is_enabled*: bool  ## Tell whether picking and overlay run at all.
      ##   Off during storyboard capture.
    cursor*: ScreenPosition  ## Record last known cursor position, in window pixels.
    is_cursor_away*: bool  ## Tell whether cursor stands on control over view, or outside view.
      ##   Nothing is hovered then, though `cursor` keeps last position; see `isHoverPicking`.
    index_hover*: Option[int]  ## Name object nearest cursor this frame, regardless of dragging.
    is_hover_backdrop*: bool  ## Tell whether hovered object is backdrop.
      ##   Backdrop is horizon plane, finite plane whose disc fills view, or point filling it.
      ##   See `picking.isBackdropUnder`.
      ##   Horizon plane is whole sky, which every ray meets.
      ##     So true wherever nothing else is under cursor and sky is in scene.
      ##   Recorded at `updateHover`, where scene is in hand.
      ##     So `beginDrag` and `endDrag` refuse it without being handed scene.
      ##   Refusing keeps camera working.
      ##     Press on empty space becomes orbit because `beginDrag` fails when nothing is hovered.
      ##     Sky is hovered everywhere.
    count_hover_rivals*: int  ## Bound how many objects of hovered object's rank were in reach.
      ##   `picking.PickReport.count_rivals_most`; one where hover is unambiguous, and zero where
      ##     nothing is hovered.
      ##   Touch reads it through `isConstructibleByTouch`.
    index_focus*: Option[int]  ## Name object keyboard stands on.
      ##   Drawn with hover's marker, so reader without pointer sees where they are.
      ##   Separate from `index_hover`: `updateHover` recomputes hover every frame.
      ##     So focus stored there would be erased before drawn once.
    is_dragging*: bool  ## Tell whether construction drag is in progress.
      ##   Not `Option[DragOperation]`: what drag applies is decided at release.
      ##     So field holding operation could only hold placeholder.
      ##     Placeholder is sentinel smuggled into value's range.
    index_source*: int  ## Name object drag started from; meaningful only while `is_dragging`.
    index_destination*: Option[int]  ## Name object drag points at, latched moment its menu opens.
      ##   Readers ask `destination` instead.
    pressed*: ScreenPosition  ## Record where last pointer press landed, whatever it became.
    started*: float  ## Record when that press landed, on clock every caller passes as `now`.
      ##   Read only through `isClick`.
    is_press_still*: bool  ## Tell whether last press has stayed inside `PIXELS_CLICK_SLOP` of
      ##   where it landed.
      ##   Latched rather than recomputed: pointer that swung out and came back was still
      ##     dragged.
      ##   Stated as still so default is false: press that never went through `beginPress` is
      ##     never mistaken for click.
    hold*: Option[Hold]  ## Track press maturing into selection, if one is in progress.
    is_over_target*: bool  ## Tell whether drag points at object that is not its source.
      ##   Distinct from `proposal` being none, which it also is over pair making nothing.
      ##     Those two want opposite feedback, neutral versus warning.
    proposal*: Option[DragChoice]  ## Say what release right now would commit.
      ##   Wedge cursor stands in while menu is open, `proposalFor`'s answer where none is.
      ##     Resolved in order `endDrag` resolves it, so preview and commit cannot come apart.
      ##   None where release commits nothing: over no pivot, or at centre of menu that may veto.
      ##     Unentered dwell wheel may not, so pair's answer stands; see `endDrag`.
    preview*: Option[Preview]  ## Say what proposal would make, for each render path to preview.
      ##   `scene.Preview`, same construction both apply pickers offer.
      ##   None over nothing, over own source, and over `More`, which builds nothing itself.
      ##   None over pair making nothing (only warning before refused release).
    arming*: MenuArming  ## Say how this drag may open its menu, as pointer chose at press.
    entered*: float  ## Record when cursor last settled over pivot, for dwell to run from.
      ##   Restarted when hovered object changes and when cursor moves away from `settled`.
    settled*: ScreenPosition  ## Record where cursor was when `entered` was last restarted.
    menu*: Option[ScreenPosition]  ## Mark where choice menu is open, if it is.
    is_menu_entered*: bool  ## Tell whether cursor has stood in any wedge of open menu since it
      ##   opened, offered or not.
      ##   Separates two cases.
      ##     First is "lifted at centre without engaging wheel".
      ##     Second is "walked into wedge and came back to cancel".
      ##     First may not veto dwell wheel's release, second always does; see `endDrag`.
      ##   Reset each time menu opens.
    is_dragging_camera*: bool  ## Tell whether pointer gesture is moving camera right now.
      ##   Orbit or pan drag, or two fingers on canvas.
      ##     Each render path owns its drag state and says so here.
      ##   Distinct from `is_dragging`, construction drag that keeps hovering.
    depth_pointer*: Option[float]  ## Measure depth of what pointer is over, from eye along sight.
      ##   Depth right drag holds in free flight as it begins; see `grabPan`.
      ##     None where pointer is over nothing.
      ##   Stamped in `updateHover`, where scene is in hand, while camera stands.
    depth_pan*: float  ## Measure depth right drag holds under pointer, from eye along sight.
      ##   Taken when drag begins, by `grabPan`.
      ##     Hover is off while camera moves, so `depth_pointer` is gone by second step.
    point_pan*: Option[Position]  ## Place point right drag with selection holds under pointer.
      ##   Taken when drag begins, by `grabPan`, on sphere left drag's orbit holds.
      ##     Kept, not asked again at each step: zoom resizes that sphere.
      ##       So point asked again is other point.
      ##       Zoom would then turn on how many steps pointer sent.
      ##   About `origin_pan`, view origin it was taken about; read through `pointPanNow`.
      ##   None in free flight.
    grip*: Option[GripFingers]  ## Hold two fingers' grip on what they touched, while both are down.
      ##   Taken by `gripFingers` as second lands, carried by `carryGrip`, dropped at lift.
    origin_pan*: Position  ## Give view origin `point_pan` is held about, as world position.
      ##   View origin follows camera every frame while drag moves it.
      ##   Point held about world origin would land on world's step far out.
    speed_ship*: float  ## Set ship's own speed key flight climbs toward, in units per second.
      ##   Camera's alone, as ship's is: no object, no pointer and no pivot sets it (repository
      ##     issue 535).
      ##   Opens at `camera.speedOpening`.
      ##   Only plus and minus change it, within `SPEED_FLOOR` and `SPEED_CEILING`.
      ##     See `driveHeld`.
    seconds_travelling*: float  ## Measure how long current travel hold has lasted, in seconds.
      ##   Speed climbs with this, and resets to zero on frame no travel key is held.
      ##     See `driveHeld`.
      ##     Held here rather than per key, so releasing W and pressing S keeps speed up:
      ##       what reader means by turning round mid-flight.
    keys_held*: set[Key]  ## List physical keys down right now, which `driveHeld` moves camera by
      ##   once per frame.
      ##   Set so two keys held together compose without enumerating pairs.
      ##   Emptied by `releaseKeysAll` whenever view stops receiving key releases.
      ##     Key left here moves camera forever.
    index_disengaged*: Option[int]  ## Name pivot menu let go of while cursor is still over it.
      ##   Without it wheel re-opens on same object next frame, since `MenuArming.Always` is due
      ##     every frame over pivot.
      ##   Cleared moment hover reports anything else.

  PointerButton* {.pure.} = enum  ## Define physical mouse button, however numbered.
    ##   SDL counts 1/2/3 and DOM 0/1/2 for left/middle/right.
    ##     Each render path translates into this and asks `arming`, so which button does what
    ##       is stated once.
    Left, Middle, Right

  ReleaseEffect* {.pure.} = enum  ## Define what letting go right now would do.
    ##   Three outcomes, not two.
    ##     Release that quietly does nothing and one that refuses want opposite feedback.
    ##     Once menu is open both are reachable over same pair.
    Nothing,  ## End gesture and build nothing, with nothing to warn about.
      ##   Over empty space, over drag's own source, or back at open menu's centre.
    Refused,  ## Reach pair that makes nothing drawable, and say so.
    Builds,  ## Add object; or, for `More`, hand pair to apply picker.
      ##   Picker takes very hue wheel has been showing.

  DragOutcome* = object  ## Define everything released drag did, for caller to act on.
    message*: string  ## Say what happened, whether or not anything was built.
    index_created*: Option[int]  ## Name object added, where one was.
      ##   None for refusal, for release choosing nothing, and for `More`.
    choice*: Option[DragChoice]  ## Say what release resolved to.
      ##   So caller recognises `More`, otherwise indistinguishable from refusal.
    operands*: Option[tuple[source, destination: int]]  ## Name two objects, where both were alive
      ##   and distinct.
      ##   What `More` hands to apply section; drag's state is cleared by time caller reads this.
    index_clicked*: Option[int]  ## Name object press that never became drag came down on, for
      ##   caller to select.
      ##   None for every actual drag.



#[ Operation Vocabulary ]#

func motionFor*(key: Key): Option[Motion] =
  ## Say which way one key keeps moving view while held, or none where it moves nothing.
  ##   Half of binding table; `actionFor` is other half.
  ##     `help.nim` renders keyboard rows out of both, so rebinding key rewrites help.
  ##   WASD travels, arrows orbit.
  ##     Every editor binding WASD (Unity, Unreal, Godot, Blender fly mode) means "move" by it.
  ##     Space and control raise and lower, and Q and E roll.
  ##     Q and E lowered and raised before roll had key.
  ##     Roll is sixth degree of freedom free flight opens.
  ##     Q and E are only pair of keys either hand already rests on.
  ##     Shift changes no direction; it multiplies every rate by `FACTOR_HASTE`; see
  ##     `driveHeld`.
  ##   Total by construction: every key answers, so suite can walk whole table.
  case key
  of Key.W: some(Motion.Forward)
  of Key.S: some(Motion.Back)
  of Key.A: some(Motion.Left)
  of Key.D: some(Motion.Right)
  of Key.Q: some(Motion.RollLeft)
  of Key.E: some(Motion.RollRight)
  of Key.Space: some(Motion.Up)
  of Key.Control: some(Motion.Down)
  of Key.Left: some(Motion.OrbitLeft)
  of Key.Right: some(Motion.OrbitRight)
  of Key.Up: some(Motion.OrbitUp)
  of Key.Down: some(Motion.OrbitDown)
  of Key.Minus: some(Motion.DollyOut)
  of Key.Plus: some(Motion.DollyIn)
  of Key.F, Key.BracketLeft, Key.BracketRight, Key.Enter, Key.Home, Key.Shift:
    none(Motion)


const MOTIONS_TRAVEL* = {
  Motion.Forward, Motion.Back, Motion.Left, Motion.Right, Motion.Up, Motion.Down
}
  ## Name every motion speed curve drives, as against turns and dollies at flat rates.
  ##   Read through `isTravelling`, so binding table above stays only place saying which
  ##   key is which motion.


func actionFor*(key: Key): Option[KeyAction] =
  ## Say what one press of key does to view, or none where it does nothing at press.
  ##   Every key that moves view instead; see `motionFor`.
  ##   Tab is absent: cycling objects with it risks keyboard trap (WCAG 2.1.2).
  ##     So traversal took brackets and Tab keeps meaning "next control".
  ##   F frames selection, as Unity, Godot and Blender (numpad `.`) bind.
  ##   Home stays placement both builds open at.
  case key
  of Key.BracketLeft: some(KeyAction.FocusPrevious)
  of Key.BracketRight: some(KeyAction.FocusNext)
  of Key.Enter: some(KeyAction.SelectFocused)
  of Key.F: some(KeyAction.FrameSelection)
  of Key.Home: some(KeyAction.ViewHome)
  of Key.W, Key.A, Key.S, Key.D, Key.Q, Key.E, Key.Left, Key.Right, Key.Up, Key.Down,
      Key.Minus, Key.Plus, Key.Shift, Key.Space, Key.Control:
    none(KeyAction)


func nameSpoken*(language: Language, key: Key): string =
  ## Name key as reader would say it, for help table.
  ##   Key that prints one character is that character, in every language.
  case key
  of Key.W: "w"
  of Key.A: "a"
  of Key.S: "s"
  of Key.D: "d"
  of Key.Q: "q"
  of Key.E: "e"
  of Key.F: "f"
  of Key.Shift: $wordingText(language, TermKeyShift)
  of Key.Left: $wordingText(language, TermKeyLeft)
  of Key.Right: $wordingText(language, TermKeyRight)
  of Key.Up: $wordingText(language, TermKeyUp)
  of Key.Down: $wordingText(language, TermKeyDown)
  of Key.BracketLeft: "["
  of Key.BracketRight: "]"
  of Key.Minus: "-"
  of Key.Plus: "+"
  of Key.Enter: $wordingText(language, TermKeyEnter)
  of Key.Home: $wordingText(language, TermKeyHome)
  of Key.Space: $wordingText(language, TermKeySpace)
  of Key.Control: $wordingText(language, TermKeyControl)


func nameSpoken*(language: Language, button: PointerButton): string =
  ## Name mouse button as reader would say it, for help table.
  $wordingText(
    language,
    case button
    of PointerButton.Left: TermButtonLeft
    of PointerButton.Middle: TermButtonMiddle
    of PointerButton.Right: TermButtonRight
  )


func backOut*(standing: set[BackOut]): Option[BackOut] =
  ## Name what one press of Escape sheds: first of `standing`, in `BackOut`'s order.
  ##   None where nothing stands, so press does nothing.
  for one in BackOut:
    if one in standing: return some(one)


func isGesturing*(interaction: Interaction): bool =
  ## Report whether drag or hold under finger is in progress, which Escape abandons.
  ##   Released hold only settles its marker, and is no gesture.
  interaction.is_dragging or
      (interaction.hold.isSome and interaction.hold.get.released.isNone)


func arming*(button: PointerButton): Option[MenuArming] =
  ## Say whether button starts construction drag, and how that drag reaches its menu.
  ##   None for button starting no drag.
  ##     Middle is such button: hardware most trackpads lack, so nothing lives behind it.
  ##   Mouse never waits: left takes whatever pair makes; right asks from moment it arrives.
  ##     Same operations, differing only in whether reader is asked.
  ##       Redundancy for different expertise, not mode split.
  ##   `MenuArming.OnDwell` is reachable from no button; touch alone; see `MenuArming`.
  case button
  of PointerButton.Left: some(MenuArming.Never)
  of PointerButton.Right: some(MenuArming.Always)
  of PointerButton.Middle: none(MenuArming)


func isMenuRevealedOn*(button: PointerButton): bool =
  ## Say whether click of this button brings up selection menu on what it picked.
  ##   Left selects and nothing more.
  ##     Doing both left reader who only wanted to pick dismissing menu they never asked
  ##     for.
  ##   Right carries it, where every other tool keeps context menu.
  ##   Stated here so both render paths and help answer from one rule.
  button == PointerButton.Right


func isRevealingWithoutPicking*(has_selection, is_menu_shown: bool): bool =
  ## Say whether menu-revealing click should only reveal, leaving selection alone.
  ##   Selection standing with menu dismissed is reader who wants menu back.
  ##     So click reveals and picks nothing.
  ##   With menu already up, same click picks what it landed on.
  ##     Right-click once for menu, again to repivot.
  ##   Shift never comes here: shifted click always adds or drops, then reveals.
  ##     Caller applies that, knowing modifier.
  has_selection and not is_menu_shown


func pointMenuHung*(
  anchor: ScreenPosition, width, height, width_menu, height_menu: float
): ScreenPosition =
  ## Place point selection menu hangs from by its bottom middle, where no pointer opened it.
  ##   Centred `PIXELS_LIFT_MENU_SELECTION` above object it follows; both front-ends hang it here.
  ##   Near edge, moved only as far as keeps whole menu `PIXELS_MARGIN_MENU_SELECTION` inside
  ##   view. Lower bound wins, so menu larger than view keeps its left and top edges inside.
  ##   Written field by field, never assigned whole: page hangs menu every frame it shows.
  ##     Object built into `result` is copy on JS backend (read in emitted JS).
  let
    margin = PIXELS_MARGIN_MENU_SELECTION
    half = width_menu / 2
  result.x = max(margin + half, min(width - margin - half, anchor.x))
  result.y = max(margin + height_menu, min(height - margin, anchor.y - PIXELS_LIFT_MENU_SELECTION))


func pointMenuBeside*(corner: ScreenPosition; width, height: float): ScreenPosition =
  ## Hold top left corner of menu that pointer opened inside view, with room for its widest state.
  ##   Written field by field, never assigned whole, as `pointMenuHung` is.
  let margin = PIXELS_MARGIN_MENU_SELECTION
  result.x = max(margin, min(corner.x, width - PIXELS_MENU_SELECTION_WIDEST))
  result.y = max(margin, min(corner.y, height - PIXELS_MENU_SELECTION_TALL))


func pointTipBeside*(
  pointer: ScreenPosition; width, height, width_tip, height_tip: float
): ScreenPosition =
  ## Place top left corner of words that say what control under pointer does.
  ##   Under pointer, and over it where view ends too soon; whole box stays inside view.
  ##   Written field by field, never assigned whole, as `pointMenuHung` is.
  let
    margin = PIXELS_MARGIN_MENU_SELECTION
    below = pointer.y + PIXELS_TIP_BELOW
  # Stand on whole pixels, so border of box is sharp.
  result.x = floor(max(margin, min(pointer.x + PIXELS_TIP_RIGHT, width - margin - width_tip)))
  result.y = floor(
    if below + height_tip <= height - margin: below
    else: max(margin, pointer.y - PIXELS_TIP_ABOVE - height_tip)
  )


func stepped*(number, step: float, is_up: bool): float =
  ## Find next multiple of `step` over `number`, or under it, as number field of browser does.
  ##   Number that misses multiple by last bits alone goes to neighbour of that one.
  ##     No double holds tenth, so 1000.1 off text and off product part there.
  ##   Past `STEPS_NUMBER_MOST` steps, number stays as it is.
  if not (abs(number) < STEPS_NUMBER_MOST * step): return number
  let
    steps = number / step
    nearest = round(steps)
    slack = abs(number) / STEPS_NUMBER_MOST
  step * (
    if abs(nearest * step - number) <= slack: nearest + (if is_up: 1.0 else: -1.0)
    elif is_up: ceil(steps)
    else: floor(steps)
  )


func isLetterTaken*(left, right: string, letter: char): bool =
  ## Tell whether number field takes `letter` where these parts of its text stand beside caret.
  ##   Rule of field of Chromium, whose page needs none (`FilterBeforeTextInserted` in
  ##       `number_input_type.cc`, read on 2026-12-28).
  const (powers, signs) = ({'e', 'E'}, {'+', '-'})
  let
    has_point = '.' in left or '.' in right
    has_power = left.contains(powers) or right.contains(powers)
    is_after_power = left.len > 0 and left[^1] in powers
    is_before_sign = right.len > 0 and right[0] in signs
  case letter
  of '0'..'9': not (is_before_sign and (left.len == 0 or is_after_power))
  of 'e', 'E': not has_power and '.' notin right
  of '.':
    var has_sign_right = false
    for i, one in right:
      if one in signs and (i == 0 or right[i-1] notin powers): has_sign_right = true
    not (has_point or has_sign_right or left.contains(powers))
  of '+', '-':
    var count_signs = 0
    for one in left & right:
      if one in signs: inc count_signs
    count_signs < 2 and not is_before_sign and
      (not has_power or is_after_power or (left.len == 0 and letter == '-'))
  else: false


func isStanding*(said, number: float): bool = abs(said - number) <= SHARE_TEXT_APART * abs(said)
  ## Tell whether text of field that says one number still stands for number that owner holds.
  ##   Text of no number is not-a-number, and stands for none.


func toDrag*(choice: DragChoice): Option[DragOperation] =
  ## Read choice as operation it applies, if it applies one.
  case choice
  of DragChoice.Join: some(DragOperation.Join)
  of DragChoice.Meet: some(DragOperation.Meet)
  of DragChoice.Project: some(DragOperation.Project)
  of DragChoice.More: none(DragOperation)


func toOperation*(drag: DragOperation): Operation =
  ## Translate drag's vocabulary to library's operation catalogue.
  case drag
  of DragOperation.Join: Operation.Wedge
  of DragOperation.Meet: Operation.WedgeAnti
  of DragOperation.Project: Operation.ProjectOrthogonal


func compass*(choice: DragChoice): Compass =
  ## Place choice in menu, fixed for life of program; see `Compass`.
  ##   North is default plain release takes most often, nearest cursor's resting direction.
  case choice
  of DragChoice.Join: Compass.North
  of DragChoice.Meet: Compass.East
  of DragChoice.Project: Compass.South
  of DragChoice.More: Compass.West


func label*(choice: DragChoice): string =
  ## Name choice as its wedge says it, in catalogue's symbols.
  ##   Very text apply picker offers, through `scene.notationSymbolic`.
  ##     Wheel and picker are same control in two postures.
  ##       So whichever reader meets first teaches other.
  ##     Words are taught once, in help's drag tab.
  ##   Projection's notation (`𝐧 ∨ (𝐦 ∧ 𝐧☆)`) is near twice width of word it replaces.
  ##     Affordable only at `Compass.South`, clear of two wedges it could collide with.
  ##     Moving choice to different compass point is decision about this label too.
  ##   `More` takes bare ellipsis: beside three pieces of notation word is odd one out.
  ##   `proc` for reason `scene.notationSymbolic` is one: table it reads is `let`.
  case choice
  of DragChoice.Join, DragChoice.Meet, DragChoice.Project:
    notationSymbolic(choice.toDrag.get.toOperation)
  of DragChoice.More: "…"


func word*(language: Language, choice: DragChoice): string =
  ## Name choice in words, for one place each is taught rather than offered.
  ##   Wedge wears notation alone (see `label`), readable only once told it is `join`.
  ##   Telling is `help.description(HelpPath.Drag)`, which both UIs render and which reads this.
  ##     That keeps teaching line and help table naming three same way.
  $wordingText(
    language,
    case choice
    of DragChoice.Join: TermChoiceJoin
    of DragChoice.Meet: TermChoiceMeet
    of DragChoice.Project: TermChoiceProject
    of DragChoice.More: TermChoiceMore
  )


func ink*(choice: DragChoice): Ink =
  ## Tint choice, for its wedge and for rubber-band pointing at it.
  ##   Here rather than in either render path, so neither keeps copy of this table.
  case choice
  of DragChoice.Join: Ink.Jade
  of DragChoice.Meet: Ink.Rose
  of DragChoice.Project: Ink.Olive
  of DragChoice.More: Ink.Guide


func offset(compass: Compass): tuple[x, y: float] =
  ## Give offset from menu's centre toward one wedge, one reach away, in screen pixels.
  ##   Screen y grows downward, so south is positive.
  case compass
  of Compass.North: (0.0, -PIXELS_MENU_REACH)
  of Compass.East: (PIXELS_MENU_REACH, 0.0)
  of Compass.South: (0.0, PIXELS_MENU_REACH)
  of Compass.West: (-PIXELS_MENU_REACH, 0.0)


func anchorWedge*(centre: ScreenPosition, choice: DragChoice): ScreenPosition =
  ## Place one wedge on screen, given where its menu opened.
  let offset = offset(compass(choice))
  ScreenPosition(x: centre.x + offset.x, y: centre.y + offset.y, depth: centre.depth)


func choiceAt*(centre, cursor: ScreenPosition): Option[DragChoice] =
  ## Say which wedge of menu opened at `centre` cursor stands in, if any.
  ##   Wedges are quadrants rather than discs.
  ##     Every direction outside deadzone belongs to exactly one.
  ##     No gap is left to release into by accident.
  ##   Distance is unbounded, so overshooting wedge still picks it, which makes fast
  ##   confident throw work.
  let
    offset_x = cursor.x - centre.x
    offset_y = cursor.y - centre.y
  if offset_x * offset_x + offset_y * offset_y < PIXELS_MENU_DEADZONE * PIXELS_MENU_DEADZONE:
    return none(DragChoice)
  let compass =
    if abs(offset_x) > abs(offset_y): (if offset_x > 0.0: Compass.East else: Compass.West)
    else: (if offset_y > 0.0: Compass.South else: Compass.North)
  for choice in DragChoice:
    if compass(choice) == compass: return some(choice)
  none(DragChoice)


func outcome*(choice: DragChoice; m, n: Multivector): Option[Multivector] =
  ## Compute what choice would make of these two operands, if it makes anything.
  ##   None for `More`, and none wherever result has no drawable shape.
  ##     One test covers both ways construction comes to nothing.
  ##       One way is wrong grades landing on scalar or antiscalar.
  ##       Other way is pair lying on each other giving zero.
  ##     `scene.applyOperation` answers zero for rounding of it, judged against operands.
  ##     `objects.classify` reads zero as no shape; line metre long still reads as line.
  let drag = choice.toDrag
  if drag.isNone: return
  let derived = applyOperation(drag.get.toOperation, m, n)
  if classify(derived).isNone: return
  some(derived)


func isOffered*(choice: DragChoice; m, n: Multivector): bool =
  ## Report whether choice would make something of these two operands.
  ##   `More` is always offered: only route from this gesture to rest of catalogue.
  choice == DragChoice.More or outcome(choice, m, n).isSome


func proposalFor*(m, n: Multivector): Option[DragChoice] =
  ## Choose what plain release should make of these two operands, if anything.
  ##   Order, not ranking.
  ##     Over every ordered pair of point, line and plane, at most one of join and meet is ever
  ##         drawable.
  ##     So there is never tie, and `project` picks up pairs where neither is.
  ##     Suite pins that; it is whole reason this is order rather than table of nine cases.
  ##   None for pair making nothing (plane dragged onto point).
  ##     So release refuses rather than inventing something to add.
  for choice in [DragChoice.Join, DragChoice.Meet, DragChoice.Project]:
    if isOffered(choice, m, n): return some(choice)
  none(DragChoice)


func choosing*(interaction: Interaction): Option[DragChoice] =
  ## Say which wedge of open menu cursor stands in.
  ##   None where no menu is open and none where cursor has come back to open one's centre.
  ##   One statement of which wedge.
  ##     Highlight each front-end draws, preview `updateDrag` shapes and object `endDrag` commits
  ##         read it.
  ##     So they are never three opinions.
  if interaction.menu.isNone: return none(DragChoice)
  choiceAt(interaction.menu.get, interaction.cursor)


func effectRelease*(interaction: Interaction): ReleaseEffect =
  ## Resolve what letting go right now would do, from drag's own state.
  ##   Reads `proposal` and `preview`, which `updateDrag` resolved in `endDrag`'s order.
  ##     Not re-derived: second derivation is second answer waiting to disagree.
  if not interaction.is_over_target: return ReleaseEffect.Nothing
  if interaction.proposal.isNone:
    # Tell two ways to have no answer apart.
    #   At centre of wheel that may veto, gesture is being called off.
    #   Everywhere else pair makes nothing, refusal to warn about.
    #   Unentered dwell wheel already carries pair's answer, so none there means pair makes
    #   nothing.
    return
      if interaction.menu.isSome and
          (interaction.is_menu_entered or interaction.arming != MenuArming.OnDwell):
        ReleaseEffect.Nothing
      else: ReleaseEffect.Refused
  if interaction.proposal.get == DragChoice.More: return ReleaseEffect.Builds
  if interaction.preview.isSome: ReleaseEffect.Builds else: ReleaseEffect.Refused


func inkOfDrag*(interaction: Interaction, ink_next: Ink): Ink =
  ## Tint rubber-band of drag in progress by what releasing it would do.
  ##   One state per `ReleaseEffect`.
  ##     Neutral, reserved `Ink.Invalid` magenta for refusal, and hue new object will actually be
  ##         for build.
  ##     Warning arrives before release, and never by colour alone.
  ##       Preview simultaneously fails to appear.
  ##   With wheel open all three are reachable without leaving pivot.
  ##     Centre is neutral where wheel may veto.
  ##     Unentered dwell wheel's centre keeps build hue, since lifting there builds; see `endDrag`.
  ##     Greyed wedge magenta, offered wedge new object's hue.
  ##   `ink_next` is `scene.inkNext`, passed in since this has no scene.
  ##     Operation's own colour would say nothing about object reader is about to have.
  case interaction.effectRelease
  of ReleaseEffect.Nothing: Ink.Guide
  of ReleaseEffect.Refused: Ink.Invalid
  of ReleaseEffect.Builds: ink_next



#[ Cursor And Hover ]#

func updateCursor*(interaction: var Interaction; x, y: float) =
  ## Record cursor's latest window position, and note whether press has become drag.
  interaction.cursor = ScreenPosition(x: x, y: y, depth: 0.0)
  interaction.is_cursor_away = false
  if interaction.is_press_still:
    let
      offset_x = interaction.cursor.x - interaction.pressed.x
      offset_y = interaction.cursor.y - interaction.pressed.y
    if offset_x * offset_x + offset_y * offset_y > PIXELS_CLICK_SLOP * PIXELS_CLICK_SLOP:
      interaction.is_press_still = false


func isMovingCamera*(interaction: Interaction): bool =
  ## Report whether camera is being moved right now, by pointer or by key.
  ##   Key half answered here since `keys_held` is this module's.
  ##   `Key.Shift` alone is not movement, so this asks `motionFor` rather than counting
  ##   keys.
  if interaction.is_dragging_camera: return true
  for key in interaction.keys_held:
    if motionFor(key).isSome: return true
  false


func isHoverPicking*(interaction: Interaction): bool =
  ## Report whether hover picks object under cursor now.
  ##   I.e. interaction is enabled, camera stands still, and cursor is over view.
  ##   `updateHover` reads extent, view and placements only then; page's hover step derives them
  ##     only then.
  interaction.is_enabled and not interaction.is_cursor_away and not interaction.isMovingCamera


func leaveView*(interaction: var Interaction) =
  ## Drop hover, since cursor went onto control or outside view.
  ##   `updateCursor` brings hover back once cursor moves over view.
  interaction.is_cursor_away = true
  interaction.index_hover = none(int)


func isTravelling*(interaction: Interaction): bool =
  ## Report whether key driving speed curve is held right now.
  ##   Turns and dollies run at flat rates and are not travel; see `MOTIONS_TRAVEL`.
  for key in interaction.keys_held:
    let motion = motionFor(key)
    if motion.isSome and motion.get in MOTIONS_TRAVEL: return true
  false


proc updateHover*(
  interaction: var Interaction;
  scene: Scene;
  camera: Camera;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  placed: PlacementsHeld = PlacementsNone();
) =
  ## Recompute object nearest cursor, so overlay and drag-start agree on what stands under it.
  ##   Nothing is hovered while camera is moving.
  ##     Hover is recomputed every frame.
  ##     So pan drag would highlight across every object it sweeps.
  ##     Held W would light up whatever slides under still cursor.
  ##     Ring comes back frame move ends.
  if interaction.isHoverPicking:
    let report = pickAt(
      scene,
      camera,
      scale,
      view_projection,
      width,
      height,
      interaction.cursor,
      placed,
    )
    interaction.index_hover = report.handle
    interaction.count_hover_rivals = report.count_rivals_most
    interaction.depth_pointer = none(float)
    if report.handle.isSome:
      let found = positionUnderPointerOn(
        scene,
        report.handle.get,
        camera,
        scale,
        width,
        height,
        interaction.cursor,
        placed,
      )
      # Depth along sight, not distance: right drag slides square to sight.
      #   What it holds keeps that depth.
      if found.isSome:
        interaction.depth_pointer = some(depthAlong(scale.eye, scale.forward, found.get))
  else:
    interaction.index_hover = none(int)
    interaction.count_hover_rivals = 0
    interaction.depth_pointer = none(float)
  # Note backdrop here, where scene is in hand; see `is_hover_backdrop`.
  interaction.is_hover_backdrop =
      interaction.index_hover.isSome and
      isBackdropUnder(scene, interaction.index_hover.get, scale, width, height, placed)



#[ Keyboard ]#

func onRayAtDepth(eye, place: Position; forward: Direction; depth: float): Position =
  ## Read point on eye's ray through `place`, at `depth` along sight.
  let along = depth / depthAlong(eye, forward, place)
  Position(
    x: eye.x + along * (place.x - eye.x),
    y: eye.y + along * (place.y - eye.y),
    z: eye.z + along * (place.z - eye.z),
  )


proc dollyAbout*(
  camera: var Camera;
  scene: Scene;
  factor: float;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  placed: PlacementsHeld = PlacementsNone();
) =
  ## Zoom camera by `factor` about pivot, as selection's wheel does.
  ##   Pivot stands on what is picked, so orbit stays on it however far wheel goes in or out.
  ##     Not toward object under pointer, which slides sight, and pivot on it, off what is picked.
  ##   Stops where object standing in middle of frame fills frame.
  ##     Free flight's wheel stops at object it comes in to likewise; see `camera.travelToward`.
  ##   Pivot stands on what is picked, so that object is mostly what is picked.
  ##     Floor is reach, and object in middle stands on sight, where reach is depth.
  ##     Floor never pushes eye out: eye already nearer stays, and only zooms out.
  let anchor = anchorZoomAt(
    scene,
    camera,
    scale,
    view_projection,
    width,
    height,
    ScreenPosition(x: 0.5 * float(width), y: 0.5 * float(height)),
    placed,
    is_banded = true,
  )
  var settled = factor
  if anchor.isSome and anchor.get.is_standing and camera.distance > 0.0:
    let
      (eye, frame) = camera.sight
      depth = depthAlong(eye, frame.forward, anchor.get.at)
    if depth > 0.0:
      settled = max(factor, min(1.0, 1.0 - (depth - anchor.get.floor_reach) / camera.distance))
  camera.dolly(settled)


proc dollyAt*(
  camera: var Camera;
  scene: Scene;
  factor: float;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  cursor: ScreenPosition;
  has_selection: bool;
  placed: PlacementsHeld = PlacementsNone();
) =
  ## Zoom camera by `factor`, in whichever way its state reads; see `dollyAtCursor`.
  ##   Two states, as `driveHeld` has.
  ##     Free flight comes in to object nearest eye within fingertip's reach of pointer.
  ##       It comes in at whatever depth object stands, floored where point fills frame.
  ##       See `picking.Rank.Eye`.
  ##       Not pointer's ray at distance to pivot, which notches over empty sky scale toward floor.
  ##     Over nothing it does nothing: wheel refers to object.
  ##       With none there it has nothing to come in to (repository issue 535).
  ##     Its zoom out takes that object within `FACTOR_ANCHOR_DEPTH` of reach to point last zoom
  ##         took.
  ##       Past it, zoom out holds that reach on pointer's ray; see `camera.pointTaken`.
  ##       Not object at any depth.
  ##         Far star under pointer carried eye out of solar system in one notch (repository
  ##             issue 846).
  ##       Zoom in still comes to it (issue 745).
  ##     Selection dollies about pivot, which stands on what is picked, wherever pointer stands.
  ##       So orbit stays on it; see `dollyAbout`.
  if has_selection:
    camera.dollyAbout(scene, factor, scale, view_projection, width, height, placed)
    return
  # Take caller's extent and matrix, not fresh derivations per notch; see
  #   `picking.anchorZoomAt`.
  let anchor = anchorZoomAt(
    scene,
    camera,
    scale,
    view_projection,
    width,
    height,
    cursor,
    placed,
    is_banded = false,
  )
  if anchor.isNone: return
  var
    at = anchor.get.at
    floor = anchor.get.floor_reach
  block:
    let
      (eye, frame) = camera.sight
      reach = camera.reachTaken
    if factor > 1.0 and depthAlong(eye, frame.forward, at) > FACTOR_ANCHOR_DEPTH * reach:
      at = onRayAtDepth(eye, at, frame.forward, reach)
      floor = 0.0
  let taken = at.toWorld(camera.originView)
  camera.travelToward(factor, at, floor)
  # Distance to pivot follows anchor's own depth, so frustum's scale tracks flight.
  #   Crossing as well as standing object: free flight has no orbit for pivot to anchor.
  #   So depth here is scale and nothing else.
  let
    (eye, frame) = camera.sight
    depth = depthAlong(eye, frame.forward, at)
  if depth > 0.0: camera.repivotToDepth(depth)
  camera.takePoint(taken)


func yieldOrHalt*(tween: var CameraTween, has_selection: bool) =
  ## Give camera's ease up to wheel, right drag or two fingers, in whichever way state reads.
  ##   Free flight's lands pivot on what pointer or fingers are over.
  ##     So ease stops where camera stands; see `camera.halt`.
  ##   Selection's turns, dollies and rolls about pivot it already has.
  ##     So pivot finishes arriving on what is picked; see `camera.abandon`.
  ##     Not halt there, which leaves pivot short of point picked for every zoom and turn after.
  ##   One statement for both front-ends, as `dollyAtCursor` is.
  if has_selection: tween.abandon() else: tween.halt()


func factorWheel*(notches: float): float =
  ## Scale distance to pivot for `notches` turned away from reader, i.e. `FACTOR_DOLLY_NOTCH⁻ⁿ`.
  ##   One rule for both front-ends, so one turn zooms same on page as on desktop.
  ##     Each counts pixels that wheel gives, over `PIXELS_NOTCH`; see `bridge.nimNotchesWheel`.
  pow(FACTOR_DOLLY_NOTCH, -notches)


proc dollyAtCursor*(
  interaction: Interaction;
  camera: var Camera;
  scene: Scene;
  factor: float;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  has_selection: bool;
  placed: PlacementsHeld = PlacementsNone();
) =
  ## Zoom camera by `factor`, toward whatever cursor is over.
  ##   One statement of what wheel notch does, so both front-ends zoom same way.
  ##   `picking.anchorZoomAt` decides what "over" means.
  ##     In free flight, object nearest eye within fingertip's reach.
  ##     With selection, object nearest cursor, and nothing else.
  ##   Over nothing, free flight does nothing; see `dollyAt`.
  ##   Where anchor is point or line, pivot then follows its depth along sight line.
  ##     See `camera.repivotToDepth` and `picking.AnchorZoom`.
  dollyAt(camera, scene, factor, scale, view_projection, width, height, interaction.cursor,
    has_selection, placed)


func turnFollowing*(
  camera: var Camera;
  before, after: ScreenPosition;
  width, height: int;
  has_selection: bool;
  reach_selection = 0.0;
) =
  ## Turn camera by left drag, finger's or either mouse's, from pixel it left to pixel it
  ##   reached.
  ##   Free flight turns as turntable does, about world up and level across.
  ##     So it leaves no roll: touch has no roll key beside it, and finger wanders in curves.
  ##   Orbit turns as trackball does, by least turn about pivot, by ruling of 2026-10-18.
  ##     It turns alike at every height, over top too.
  ##     Its loop leaves roll by solid angle it encloses, as held keys' `orbit` does.
  ##       See `camera.orbitCarrying`.
  ##   Both carry what finger holds with finger, pixel for pixel.
  ##     Drag that comes back brings camera back.
  ##     Not rate: no rate matches field of view at every pixel.
  ##   Free flight holds sky; see `camera.lookCarrying`.
  ##   Selection holds point on sphere about pivot, of selection's `reach_selection` or more.
  ##     See `camera.radiusHeld`, `camera.pointHeld` and `camera.orbitCarrying`.
  ##     Pivot itself never moves under orbit, so point there is nothing to hold.
  let
    (eye, frame) = camera.sight
    left = camera.headingThrough(frame, width, height, before)
    reached = camera.headingThrough(frame, width, height, after)
  if not has_selection:
    camera.lookCarrying(held = left, under = reached)
    return
  let
    radius = camera.radiusHeld(width, height, reach_selection)
    pivot = eye + camera.distance * frame.forward
  camera.orbitCarrying(
    held = pointHeld(eye, pivot, left, radius) - pivot,
    under = pointHeld(eye, pivot, reached, radius) - pivot,
    pivot = pivot,
  )


func grabPan*(
  interaction: var Interaction;
  camera: Camera;
  width, height: int;
  has_selection: bool;
  reach_selection = 0.0;
) =
  ## Take what right drag holds, as it begins, under pointer where press came down.
  ##   Free flight holds depth of what pointer is over.
  ##     Over nothing, it holds reach of point last zoom took, as zoom out and pinch read it.
  ##     See `camera.pointTaken`.
  ##     Not pivot's depth, which key flight carries along.
  ##       So pan over empty sky crawled after flight away from what reader looked at (repository
  ##           issue 910).
  ##   Selection holds point on sphere left drag's orbit holds; see `turnFollowing`.
  interaction.depth_pan = interaction.depth_pointer.get(camera.reachTaken)
  interaction.point_pan = none(Position)
  if not has_selection: return
  let (eye, frame) = camera.sight
  interaction.origin_pan = camera.originView
  interaction.point_pan = some(pointHeld(
    eye,
    camera.pivot,
    camera.headingThrough(frame, width, height, interaction.cursor),
    camera.radiusHeld(width, height, reach_selection),
  ))


func pointPanNow*(interaction: Interaction, camera: Camera): Option[Position] =
  ## Read point right drag holds, about camera's view origin as it stands now.
  ##   Rebased from origin it was taken about, so nearby pair cancels exactly.
  if interaction.point_pan.isNone: return
  some(interaction.point_pan.get.rebased(interaction.origin_pan, camera.originView))


func stretchAcross(
  camera: var Camera;
  before, after: ScreenPosition;
  width, height: int;
  point_held: Option[Position];
  reach_selection: float;
) =
  ## Move camera by right drag with selection: across turns, and up and down zooms.
  ##   Across turns as left drag along pivot's row turns, for same travel; see
  ##   `turnFollowing`. So turn per pixel is left drag's own, wherever press landed.
  ##     Not point press took: above pivot, each pixel across asks great yaw, so drift spins view.
  ##   Up and down then dollies, so point held's height over pivot's row scales as pointer's does.
  ##     That is pinch with one finger fixed on pivot.
  ##   Away from row zooms in, on either side of it.
  ##     From height turn left point at, so level drag zooms nothing.
  ##     Vertical one holds point on pointer's height exactly.
  ##     Heights are read no nearer row than `FRACTION_STRETCH_LEAST` of canvas, on side
  ##     pixel drag left stands on. Inside band, vertical does nothing.
  ##   Vertical drag turns nothing, and point drifts toward or from middle column as zoom scales it.
  ##   Not turn chasing pointer's column: near line above pivot it needs great yaw.
  ##     That turn spun view and levelled it.
  ##   Point is one `grabPan` took, or one under pixel drag left where caller took none.
  let
    (eye, frame) = camera.sight
    aspect = float(width) / float(height)
    held = point_held.get(pointHeld(
      eye,
      eye + camera.distance * frame.forward,
      camera.headingThrough(frame, width, height, before),
      camera.radiusHeld(width, height, reach_selection),
    ))
    seen = projectToScreen(camera.initMatrixViewProjection(aspect), width, height, held)
    row = 0.5 * float(height)
    side = if before.y <= row: 1.0 else: -1.0
    least = FRACTION_STRETCH_LEAST * float(height)
  if not seen.isInFront: return
  if after.x != before.x:
    camera.turnFollowing(
      ScreenPosition(x: before.x, y: row),
      ScreenPosition(x: after.x, y: row),
      width,
      height,
      has_selection = true,
      reach_selection,
    )
  let
    (eye_turned, frame_turned) = camera.sight
    turned = projectToScreen(camera.initMatrixViewProjection(aspect), width, height, held)
    depth = depthAlong(eye_turned, frame_turned.forward, held)
    ratio = max(side * (row - before.y), least) / max(side * (row - after.y), least)
  if not turned.isInFront or depth <= 0.0 or ratio == 1.0: return
  # Eye comes in by what leaves held depth at `ratio` of itself.
  #   So held height scales by its inverse; distance to pivot gives up same length.
  camera.dolly((camera.distance - depth * (1.0 - ratio)) / camera.distance)


func panAcross*(
  camera: var Camera;
  before, after: ScreenPosition;
  width, height: int;
  has_selection: bool;
  depth_held: float;
  point_held = none(Position);
  reach_selection = 0.0;
) =
  ## Move camera by right drag, in whichever way its state reads.
  ##   Free flight strafes along camera's own across and up.
  ##     So point at `depth_held` under pixel drag left comes to stand under pixel it reached.
  ##     That holds pixel for pixel, as left drag holds its own.
  ##     See `grabPan`.
  ##     One pixel at that depth spans `2*depth*tan(half field)/height` of world, so camera
  ##     slides that far against drag. Slide is square to sight, so depth held stays held.
  ##     Not rate: fraction of distance to pivot for each pixel matches cursor at one canvas
  ##     height alone.
  ##   Selection zooms on vertical and orbits on horizontal.
  ##     So one drag reaches both without asking for second button.
  ##   It holds `point_held` as free flight holds depth; see `stretchAcross`.
  ##     Not rates: fixed angle and fixed factor for each pixel match cursor nowhere.
  if has_selection:
    camera.stretchAcross(before, after, width, height, point_held, reach_selection)
    return
  let
    across = after.x - before.x
    up = after.y - before.y
    per_pixel =
      2.0 * depth_held * tan(0.5 * degToRad(camera.degrees_field_of_view)) / float(height)
  camera.travel(0.0, -per_pixel * across, per_pixel * up)


func holdKey*(interaction: var Interaction, key: Key) =
  ## Note key as held, so `driveHeld` moves camera by it every frame until released.
  ##   Harmless on key already held, which is what auto-repeat sends.
  interaction.keys_held.incl(key)


func releaseKey*(interaction: var Interaction, key: Key) =
  ## Note key as let go of.
  ##   Harmless on key not held, which is what release arriving after `releaseKeysAll` is.
  ##   Drops speed curve's age once last travel key is up.
  ##     So flight taken up again after pause starts from rest rather than from speed it left
  ##         off at.
  interaction.keys_held.excl(key)
  if not interaction.isTravelling: interaction.seconds_travelling = 0.0


func releaseKeysAll*(interaction: var Interaction) =
  ## Let go of every held key at once, for view that has stopped being told about releases.
  ##   Window losing focus, reader tabbing into panel.
  ##   Not nicety: release of key held at that moment is delivered elsewhere.
  ##     So without this camera moves forever.
  interaction.keys_held = {}
  interaction.seconds_travelling = 0.0


func speedFlying*(interaction: Interaction): float =
  ## Read ship's own speed key flight climbs toward, in units per second.
  ##   Panel's reading: speed `driveHeld` steps toward, haste included while shift is held.
  ##     So figure shown is figure plus and minus set.
  let haste = if Key.Shift in interaction.keys_held: FACTOR_HASTE else: 1.0
  interaction.speed_ship * haste


func driveHeld*(
  interaction: var Interaction, camera: var Camera, seconds: float, has_selection: bool
) =
  ## Move camera by every key currently held, for one frame of `seconds`.
  ##   Called once per frame by both render paths rather than at each key event.
  ##     Makes hold read as continuous movement rather than OS auto-repeat.
  ##     Lets two keys held together compose without enumerating pairs.
  ##   Every rate is per second, multiplied by `seconds`.
  ##     So travel depends on how long key was held rather than how fast machine draws.
  ##     Dolly compounds, so it takes `FACTOR_DOLLY_SECOND` to power of elapsed seconds.
  ##     Travel integrates its own speed curve; see `camera.distanceTravelled`.
  ##     Shift multiplies every rate by `FACTOR_HASTE`.
  ##   Two states, and `has_selection` picks between them.
  ##     Empty selection flies as ship does: travel and turn are about camera's own axes.
  ##       Travel climbs toward ship's own speed, `speed_ship`.
  ##       Plus and minus scale that speed as they scale distance to pivot with selection.
  ##       Nothing else sets it.
  ##       Not depth under pointer, nor distance to pivot, which runs down each step until
  ##       flight stalls. Travel carries pivot along, so distance to pivot stays as it was.
  ##     Selection orbits centroid instead.
  ##       W and space rise over it, S and control fall, and sideways keys swing round it.
  ##       Frame rule holds eye clear either way.
  ##       Slide across ground stood here, and it had no reading once camera stopped being
  ##       tied to that plane.
  ##     Roll reaches either state, because `camera.orbit` composes motion and carries
  ##     roll through.
  # Age travel hold before reading it, so speed climbs across frames.
  #   Drop it to zero frame no travel key is held.
  let age_before = interaction.seconds_travelling
  interaction.seconds_travelling =
    if interaction.isTravelling: age_before + seconds else: 0.0
  if interaction.keys_held.len == 0: return
  let
    haste = if Key.Shift in interaction.keys_held: FACTOR_HASTE else: 1.0
    turn = TURN_SECOND * haste * seconds
    rise = RISE_SECOND * haste * seconds
    spin = ROLL_SECOND * haste * seconds
    dolly = pow(FACTOR_DOLLY_SECOND, haste * seconds)
    # One step for this frame, integrated across hold's own two ages.
    step = distanceTravelled(
      age_before, interaction.seconds_travelling, interaction.speed_ship * haste
    )
  for key in interaction.keys_held:
    let motion = motionFor(key)
    if motion.isNone: continue
    case motion.get
    of Motion.Forward:
      if has_selection: camera.orbit(0.0, rise) else: camera.travel(step, 0.0, 0.0)
    of Motion.Back:
      if has_selection: camera.orbit(0.0, -rise) else: camera.travel(-step, 0.0, 0.0)
    of Motion.Left:
      if has_selection: camera.orbit(-turn, 0.0) else: camera.travel(0.0, -step, 0.0)
    of Motion.Right:
      if has_selection: camera.orbit(turn, 0.0) else: camera.travel(0.0, step, 0.0)
    of Motion.Down:
      # Control mirrors S, and space mirrors W, so either hand orbits sphere.
      if has_selection: camera.orbit(0.0, -rise) else: camera.travel(0.0, 0.0, -step)
    of Motion.Up:
      if has_selection: camera.orbit(0.0, rise) else: camera.travel(0.0, 0.0, step)
    of Motion.RollLeft: camera.roll(-spin)
    of Motion.RollRight: camera.roll(spin)
    of Motion.OrbitLeft:
      if has_selection: camera.orbit(-turn, 0.0) else: camera.look(-turn, 0.0)
    of Motion.OrbitRight:
      if has_selection: camera.orbit(turn, 0.0) else: camera.look(turn, 0.0)
    of Motion.OrbitUp:
      if has_selection: camera.orbit(0.0, rise) else: camera.look(0.0, rise)
    of Motion.OrbitDown:
      if has_selection: camera.orbit(0.0, -rise) else: camera.look(0.0, -rise)
    of Motion.DollyIn:
      if has_selection: camera.dolly(1.0 / dolly)
      else: interaction.speed_ship =
          clamp(interaction.speed_ship * dolly, SPEED_FLOOR, SPEED_CEILING)
    of Motion.DollyOut:
      if has_selection: camera.dolly(dolly)
      else: interaction.speed_ship =
          clamp(interaction.speed_ship / dolly, SPEED_FLOOR, SPEED_CEILING)


func applyAction*(
  interaction: var Interaction;
  camera: var Camera;
  scene: Scene;
  action: KeyAction;
  width, height: int;
): Option[int] =
  ## Carry out one keyboard action, and report which object caller should select.
  ##   `width` x `height` is frame drawn now, which `ViewHome` fits opening to.
  ##   Moves camera and focus, both its own state.
  ##   Does not touch selection, which each render path owns differently.
  ##     Reporting handle leaves caller to read shift state.
  ##     Caller decides between replacing selection and adding; see `KeyAction.SelectFocused`.
  ##   None for every action but select, and for select with nothing focused.
  ##   `FrameSelection` does nothing here.
  ##     Framing reads selection, and both paths already offer camera aim over it once per
  ##     frame (`framing.offerAim`).
  ##     Key only clears goal that offer holds, via `CameraTween.release` on each path's
  ##     tween.
  case action
  of KeyAction.FocusPrevious: interaction.index_focus = scene.handleStepped(
    interaction.index_focus, -1
  )
  of KeyAction.FocusNext: interaction.index_focus = scene.handleStepped(interaction.index_focus, 1)
  of KeyAction.SelectFocused:
    if interaction.index_focus.isSome and scene.isAlive(interaction.index_focus.get):
      return interaction.index_focus
  of KeyAction.FrameSelection: discard
  of KeyAction.ViewHome:
    # Return to placement both builds open at, so "home" means same as starting again.
    #   Stance alone: lens is reader's setting, as history's step keeps it.
    #   Fitted to frame as it stands now, as opening was to frame it opened on.
    camera = camera.placed(initCameraDefault(width, height).stance)
  none(int)


func pruneFocus*(interaction: var Interaction, scene: Scene) =
  ## Drop keyboard focus whose object has gone, same guard selection keeps.
  ##   Handle carried across frames may be freed by any other input path.
  ##     Focus left pointing at dead one would have marker drawn off freed storage.
  if interaction.index_focus.isSome and not scene.isAlive(interaction.index_focus.get):
    interaction.index_focus = none(int)



#[ Two Fingers ]#

func stanceGripped(grip: GripFingers, solution: array[4, float]): Camera =
  ## Build camera free flight's grip `solution` names, from stance fingers landed on.
  ##   Slides across, up and ahead, in units of `reach`, and rolls (repository issue 592).
  result = grip.stance
  result.travel(grip.reach * solution[2], grip.reach * solution[0], grip.reach * solution[1])
  result.roll(solution[3])


func gapAndAngle(fingers: array[2, ScreenPosition]): (float, float) =
  ## Read pixels between two fingers, and angle of line from first to second.
  let (across, down) = (fingers[1].x - fingers[0].x, fingers[1].y - fingers[0].y)
  (hypot(across, down), arctan2(down, across))


func middle(fingers: array[2, ScreenPosition]): ScreenPosition =
  ## Read pixel halfway between two fingers.
  ScreenPosition(x: 0.5 * (fingers[0].x + fingers[1].x), y: 0.5 * (fingers[0].y + fingers[1].y))


func noteSlop(grip: var GripFingers, fingers: array[2, ScreenPosition]) =
  ## Note whether fingers have parted, closed or turned past slop since they landed.
  ##   Edge of slop each crossed is what zoom and twist count from; see `fingersHeld`.
  let
    (gap_landed, angle_landed) = gapAndAngle(grip.landed)
    (gap, angle) = gapAndAngle(fingers)
    turned = wrapAngle(angle - angle_landed)
  if grip.gap_from.isNone and abs(gap - gap_landed) > PIXELS_TAP_SLOP:
    grip.gap_from = some(gap_landed + copySign(PIXELS_TAP_SLOP, gap - gap_landed))
  if grip.angle_from.isNone and abs(turned) > RADIANS_TWIST_SLOP:
    grip.angle_from = some(angle_landed + copySign(RADIANS_TWIST_SLOP, turned))


func fingersHeld*(grip: GripFingers, fingers: array[2, ScreenPosition]): array[2, ScreenPosition] =
  ## Place pixels grip holds what each finger took at: fingers as they stand, less slop.
  ##   Middle is fingers' own, so slide follows them from first pixel.
  ##   Gap and angle stand as fingers landed until each passes its slop; see `noteSlop`.
  ##   Then each counts from slop's edge, so slop itself neither zooms nor rolls.
  ##     Crossing it jumps nothing.
  ##     Two fingers carried together never hold gap to pixel or angle to degree.
  ##     Grip without slop read every wobble as zoom and roll.
  ##     Cost is slop's: finger slips off what it holds by slop's share of gap.
  ##       It also slips by twelve degrees of arc about fingers' middle.
  let
    (gap_landed, angle_landed) = gapAndAngle(grip.landed)
    (gap, angle) = gapAndAngle(fingers)
    gap_held =
      if grip.gap_from.isNone: gap_landed
      else: gap_landed * max(gap, 1.0) / grip.gap_from.get
    angle_held =
      if grip.angle_from.isNone: angle_landed
      else: angle_landed + angle - grip.angle_from.get
    (across, down) = (0.5 * gap_held * cos(angle_held), 0.5 * gap_held * sin(angle_held))
    middle = middle(fingers)
  [
    ScreenPosition(x: middle.x - across, y: middle.y - down),
    ScreenPosition(x: middle.x + across, y: middle.y + down),
  ]


func placesSeen(
  grip: GripFingers; camera: Camera; width, height: int
): Option[array[2, ScreenPosition]] =
  ## Read pixels `camera` shows both places grip holds at.
  ##   None where either stands behind eye: no motion may carry grip there.
  let (eye, frame) = camera.sight
  var seen: array[2, ScreenPosition]
  for index, held in grip.fingers:
    let at = camera.pixelThrough(frame, width, height, held.place.toView(camera.originView) - eye)
    if at.isNone: return
    seen[index] = at.get
  some(seen)


func missesGripped(
  grip: GripFingers; camera: Camera; width, height: int; fingers: array[2, ScreenPosition]
): Option[array[4, float]] =
  ## Measure, in pixels, how far `camera` sees each held place from where its finger holds it.
  let seen = grip.placesSeen(camera, width, height)
  if seen.isNone: return
  some(
    [
      seen.get[0].x - fingers[0].x,
      seen.get[0].y - fingers[0].y,
      seen.get[1].x - fingers[1].x,
      seen.get[1].y - fingers[1].y,
    ],
  )


func isClearOfFloors(grip: GripFingers, solution: array[4, float]): bool =
  ## Report whether camera `solution` names sees no place held nearer than its floor.
  let
    camera = stanceGripped(grip, solution)
    (eye, frame) = camera.sight
  for held in grip.fingers:
    if depthAlong(eye, frame.forward, held.place.toView(camera.originView)) < held.floor:
      return false
  true


func sumSquares(misses: array[4, float]): float =
  ## Add squares of four misses, which grip's solve makes small.
  for miss in misses: result += miss * miss


func solveFour(matrix: array[4, array[4, float]], vector: array[4, float]): array[4, float] =
  ## Solve four linear equations by elimination, largest pivot first.
  ##   Caller damps diagonal, so no pivot is zero.
  var
    rows = matrix
    sides = vector
  for column in 0..3:
    var pivot = column
    for row in column + 1 .. 3:
      if abs(rows[row][column]) > abs(rows[pivot][column]): pivot = row
    swap(rows[column], rows[pivot])
    swap(sides[column], sides[pivot])
    for row in column + 1 .. 3:
      let factor = rows[row][column] / rows[column][column]
      for k in column..3: rows[row][k] -= factor * rows[column][k]
      sides[row] -= factor * sides[column]
  for row in countdown(3, 0):
    var sum = sides[row]
    for k in row + 1 .. 3: sum -= rows[row][k] * result[k]
    result[row] = sum / rows[row][row]


func placeShownNearest(
  scene: Scene;
  camera: Camera;
  width, height: int;
  pixel: ScreenPosition;
  placed: PlacementsHeld = PlacementsNone();
): Option[tuple[depth, floor: float]] =
  ## Read depth along sight, and drawn radius, of object shown nearest `pixel`.
  ##   Only objects standing within `FACTOR_ANCHOR_DEPTH` of pivot's depth count.
  ##   Finite kinds alone, at their own placement's point, as `framing.reachNear` reads them.
  ##   Band about pivot, as selection's wheel keeps, so pinch scales what view is about.
  ##     Not nearest ahead, which far out is star off to side, not what fingers are on.
  ##     Not nearest shown at any depth, which far out is background star thousand times deeper.
  let
    (eye, frame) = camera.sight
    view_projection = camera.initMatrixViewProjection(float(width) / float(height))
  var off_least = Inf
  for handle in 0..<scene.bound:
    if not scene.isAlive(handle) or not scene.isVisible(handle): continue
    let place = placementAt(placed, scene, handle)
    if place.kind notin {Case.PointAt, Case.LineThrough, Case.PlaneOn}: continue
    let
      at = place.at.toView(camera.originView)
      depth = depthAlong(eye, frame.forward, at)
    if depth < camera.distance / FACTOR_ANCHOR_DEPTH or
        depth > camera.distance * FACTOR_ANCHOR_DEPTH:
      continue
    let
      seen = projectToScreen(view_projection, width, height, at)
      off = hypot(seen.x - pixel.x, seen.y - pixel.y)
    if off < off_least:
      off_least = off
      result = some((depth: depth, floor: min(scene.radiusAt(handle), depth)))


func reachPinch*(fingers: array[2, ScreenPosition]): float =
  ## Read how far, in pixels, each finger of pinch reaches for object it takes, nothing selected.
  ##   Fingertip past middle of two fingers, and never less than two fingertips.
  ##     Pinch lands each finger beside object reader means, not on it.
  ##     Fingertip's reach alone took star behind finger (repository issue 745).
  ##   Past fingertip, only object within `picking.FACTOR_ANCHOR_DEPTH` of distance to pivot
  ##       answers.
  ##   Wheel keeps fingertip.
  let gap = hypot(fingers[1].x - fingers[0].x, fingers[1].y - fingers[0].y)
  RADIUS_CROWD_TOUCH + max(RADIUS_CROWD_TOUCH, 0.5 * gap)


proc gripFingers*(
  camera: Camera;
  scene: Scene;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  fingers: array[2, ScreenPosition];
  has_selection: bool;
  placed: PlacementsHeld = PlacementsNone();
  reach_selection = 0.0;
): GripFingers =
  ## Take what each of two fingers holds, as second lands (repository issue 592).
  ##   Place under finger at depth of object there, as wheel's anchor reads it.
  ##     In free flight, object nearest eye within `reachPinch`.
  ##     With selection, object nearest finger inside selection's band.
  ##   Over nothing, selection holds point on sphere about pivot, as left drag's orbit does.
  ##   Free flight holds place at depth of other finger's object.
  ##     Where neither finger stands on one, depth is that of object shown nearest fingers' middle.
  ##       Only objects near pivot's depth count.
  ##       Where none stands there, depth is pivot's own; see `placeShownNearest`.
  ##     Not sky itself, which no slide moves, so pinch on sky after zoom out moves nothing.
  ##     Pivot follows what fingers hold; see `slideGripped`.
  ##   Every place stands on its finger's ray, so first step starts at no miss.
  ##   Free flight reads pivot's depth as reach to point last zoom took, as its zoom out
  ##   does; see `dollyAt`.
  var camera = camera
  if not has_selection: camera.repivotToDepth(camera.reachTaken)
  let (eye, frame) = camera.sight
  result = GripFingers(
    stance: camera,
    landed: fingers,
    is_orbit: has_selection,
    reach_selection: reach_selection,
    middle_last: middle(fingers),
  )
  var anchors: array[2, Option[AnchorZoom]]
  let reach_eye = reachPinch(fingers)
  for index, finger in fingers:
    anchors[index] = anchorZoomAt(
      scene,
      camera,
      scale,
      view_projection,
      width,
      height,
      finger,
      placed,
      is_banded = has_selection,
      reach_eye = reach_eye,
    )
  # Depth and floor fingers over nothing hold, in free flight.
  var open = none(tuple[depth, floor: float])
  for anchor in anchors:
    if anchor.isSome:
      let depth = depthAlong(eye, frame.forward, anchor.get.at)
      open = some((depth: depth, floor: 0.0))
      break
  if open.isNone and not has_selection:
    open = placeShownNearest(scene, camera, width, height, middle(fingers), placed)
    result.is_open = open.isNone
  var reaches = 0.0
  for index, finger in fingers:
    let heading = camera.headingThrough(frame, width, height, finger)
    var place: Position
    if anchors[index].isSome:
      # Heading's forward part is one, so depth along sight scales it to place.
      #   Anchor's floor is reach to anchor, so depth over reach turns it to depth.
      let
        anchor = anchors[index].get
        depth = depthAlong(eye, frame.forward, anchor.at)
      place = eye + depth * heading
      result.fingers[index].floor =
        min(anchor.floor_reach * depth / norm(anchor.at - eye), depth)
    elif has_selection:
      place = pointHeld(
        eye, camera.pivot, heading, camera.radiusHeld(width, height, reach_selection)
      )
    else:
      let held = open.get((depth: camera.distance, floor: 0.0))
      place = eye + held.depth * heading
      result.fingers[index].floor = held.floor
    result.fingers[index].place = place.toWorld(camera.originView)
    reaches += norm(place - eye)
  result.reach = 0.5 * reaches


func slideGripped(
  grip: var GripFingers; camera: var Camera; held: array[2, ScreenPosition]; width, height: int
) =
  ## Slide and roll camera in free flight so each place stands under pixel `held` names.
  ##   Four unknowns against four pixel coordinates; see `stanceGripped` for which four.
  ##   Levenberg-Marquardt from last step's answer, with finite derivatives.
  ##     Damped toward where it stands, so unknown no finger can move stays put.
  ##     Where fingers ask for more than four unknowns reach, nearest fit stands.
  ##   Eye stops at each place's floor, as wheel stops; past it, fingers slip.
  ##   Once fingers zoom, pivot stands at depth of nearer place held, as wheel's zoom lands it on
  ##       object.
  ##     So next pinch scales same thing and repeated zoom out grows by fingers' ratio.
  ##   Slide alone carries pivot along at its own depth.
  ##     Places over nothing at all never draw pivot in: pinch in there carries it along.
  ##     No pinch runs distance to pivot down (repository issue 535).
  ##   Camera's own nearest reach survives: frame that owns scene stamps it.
  let start = grip.solution
  var
    solution = start
    misses = missesGripped(grip, stanceGripped(grip, solution), width, height, held)
  if misses.isNone: return
  var
    cost = sumSquares(misses.get)
    damping = DAMPING_GRIP_START
  for _ in 1..ITERATIONS_GRIP:
    if cost <= PIXELS_GRIP_SETTLED * PIXELS_GRIP_SETTLED: break
    var jacobian: array[4, array[4, float]]  # Rows are misses, columns unknowns.
    for unknown in 0..3:
      var stepped = solution
      stepped[unknown] += STEP_GRIP_DERIVATIVE
      let moved = missesGripped(grip, stanceGripped(grip, stepped), width, height, held)
      if moved.isNone: continue
      for row in 0..3:
        jacobian[row][unknown] = (moved.get[row] - misses.get[row]) / STEP_GRIP_DERIVATIVE
    var
      normal: array[4, array[4, float]]
      descent: array[4, float]
    for i in 0..3:
      for j in 0..3:
        for row in 0..3: normal[i][j] += jacobian[row][i] * jacobian[row][j]
      for row in 0..3: descent[i] -= jacobian[row][i] * misses.get[row]
    var is_better = false
    while damping <= DAMPING_GRIP_MOST:
      var damped = normal
      for i in 0..3: damped[i][i] += damping * (normal[i][i] + 1.0)
      let correction = solveFour(damped, descent)
      var tried = solution
      for i in 0..3: tried[i] += correction[i]
      let trial = missesGripped(grip, stanceGripped(grip, tried), width, height, held)
      if trial.isSome and sumSquares(trial.get) < (1.0 - FRACTION_GRIP_GAIN) * cost:
        (solution, misses, cost) = (tried, trial, sumSquares(trial.get))
        damping = max(0.25 * damping, DAMPING_GRIP_LEAST)
        is_better = true
        break
      damping *= 4.0
    if not is_better: break
  # Floor bounds step from last answer, which stood clear of every floor.
  if not grip.isClearOfFloors(solution):
    var (clear, past) = (0.0, 1.0)
    for _ in 1..HALVINGS_GRIP_FLOOR:
      let
        middle = 0.5 * (clear + past)
        tried = [
          start[0] + middle * (solution[0] - start[0]),
          start[1] + middle * (solution[1] - start[1]),
          start[2] + middle * (solution[2] - start[2]),
          start[3] + middle * (solution[3] - start[3]),
        ]
      if grip.isClearOfFloors(tried): clear = middle else: past = middle
    for i in 0..3: solution[i] = start[i] + clear * (solution[i] - start[i])
  # Step that moves nothing leaves camera as it stands, every field of it.
  if solution == start: return
  grip.solution = solution
  let reach_near = camera.reach_near
  camera = stanceGripped(grip, solution)
  camera.reach_near = reach_near
  if grip.gap_from.isNone: return
  let (eye, frame) = camera.sight
  var
    depth_held = Inf
    nearer = grip.fingers[0].place
  for place in grip.fingers:
    let depth = depthAlong(eye, frame.forward, place.place.toView(camera.originView))
    if depth < depth_held:
      depth_held = depth
      nearer = place.place
  if grip.is_open: depth_held = max(depth_held, grip.stance.distance)
  if depth_held > 0.0 and depth_held < Inf: camera.repivotToDepth(depth_held)
  # Nearer place is what pinch zooms about, as wheel's anchor is; see `camera.pointTaken`.
  camera.takePoint(nearer)


func gapDollied(grip: GripFingers; camera: Camera; width, height: int; along: float): float =
  ## Read pixels between both places once `camera` dollies by `exp(along)`.
  ##   Infinite where either stands behind eye, as eye past it sees it nearer than any.
  var dollied = camera
  dollied.dolly exp(along)
  let seen = grip.placesSeen(dollied, width, height)
  if seen.isNone: Inf else: gapAndAngle(seen.get)[0]


func orbitGripped(
  grip: var GripFingers; camera: var Camera; held: array[2, ScreenPosition]; width, height: int
) =
  ## Orbit, dolly and roll about selection, so pivot stays on what is picked (repository
  ##   issue 592).
  ##   Fingers' middle orbits as one finger's drag does.
  ##     Point on sphere about pivot under pixel it left comes under pixel it reached.
  ##     See `turnFollowing`.
  ##   Dolly then brings places' gap to `held`'s, and roll brings their angle.
  ##     Not one solve of four unknowns: turn foreshortens, so solve spends it on gap and turns.
  ##   Dolly scales about pivot, in middle of frame.
  ##     So what fingers' middle holds drifts toward middle of frame as view zooms out.
  ##     It drifts away from it as view zooms in.
  ##   Eye stops at each place's floor, as wheel stops; past it, fingers slip.
  let middle = middle(held)
  camera.turnFollowing(
    grip.middle_last, middle, width, height, has_selection = true, grip.reach_selection
  )
  grip.middle_last = middle
  # Dolly: gap falls as eye backs away, so bisect log of factor between reaches either side.
  #   Floor bounds log from below: eye comes in by what distance to pivot gives up.
  let (eye, frame) = camera.sight
  var least = NegInf
  for place in grip.fingers:
    let rest = 1.0 - (depthAlong(eye, frame.forward, place.place.toView(camera.originView)) -
        place.floor) / camera.distance
    if rest > 0.0: least = max(least, ln(rest))
  let wanted = gapAndAngle(held)[0]
  var (nearer, farther) = (0.0, 0.0)
  if grip.gapDollied(camera, width, height, 0.0) > wanted:
    farther = 0.25
    for _ in 1..DOUBLINGS_GRIP_DOLLY:
      if grip.gapDollied(camera, width, height, farther) <= wanted: break
      nearer = farther
      farther *= 2.0
  else:
    nearer = max(-0.25, least)
    for _ in 1..DOUBLINGS_GRIP_DOLLY:
      if grip.gapDollied(camera, width, height, nearer) >= wanted or nearer <= least: break
      farther = nearer
      nearer = max(2.0 * nearer, least)
  var along = 0.0
  if grip.gapDollied(camera, width, height, nearer) < wanted: along = nearer
  elif grip.gapDollied(camera, width, height, farther) > wanted: along = farther
  else:
    for _ in 1..HALVINGS_GRIP_DOLLY:
      let middle_along = 0.5 * (nearer + farther)
      if grip.gapDollied(camera, width, height, middle_along) > wanted: nearer = middle_along
      else: farther = middle_along
    along = 0.5 * (nearer + farther)
  if along != 0.0: camera.dolly(exp(along))
  # Roll turns picture about middle of frame, so line between places turns by it exactly.
  #   Negated: screen angle grows clockwise, since y grows down.
  #   Positive roll carries view anticlockwise.
  let seen = grip.placesSeen(camera, width, height)
  if seen.isNone: return
  let turned = wrapAngle(gapAndAngle(held)[1] - gapAndAngle(seen.get)[1])
  if turned != 0.0: camera.roll(-turned)


func retakeClosing(grip: var GripFingers; fingers: array[2, ScreenPosition]) =
  ## Hold places past twice pivot's depth at it on their rays, in free flight.
  ##   Done as fingers first close past slop.
  ##   Pinch takes places as second finger lands, before it knows its direction.
  ##     Pinch in about far star carried eye out of solar system (repository issue 846).
  ##   Pinch out keeps star, as wheel's zoom in does.
  ##   Pivot's depth is reach to point last zoom took here; see `gripFingers`.
  if grip.is_orbit or grip.is_retaken or grip.gap_from.isNone: return
  grip.is_retaken = true
  let
    (gap_landed, _) = gapAndAngle(grip.landed)
    (gap, _) = gapAndAngle(fingers)
  if gap >= gap_landed: return
  let
    (eye, frame) = grip.stance.sight
    reach = grip.stance.distance
    origin = grip.stance.originView
  var reaches = 0.0
  for finger in grip.fingers.mitems:
    var held = finger.place.toView(origin)
    if depthAlong(eye, frame.forward, held) > FACTOR_ANCHOR_DEPTH * reach:
      held = onRayAtDepth(eye, held, frame.forward, reach)
      finger.floor = 0.0
    finger.place = held.toWorld(origin)
    reaches += norm(held - eye)
  let reach_held = 0.5 * reaches
  if reach_held <= 0.0 or grip.reach <= 0.0: return
  # Slide already solved is in units of `reach`, so it stays where it stood.
  for unknown in 0..2: grip.solution[unknown] *= grip.reach / reach_held
  grip.reach = reach_held


func carryGrip*(
  grip: var GripFingers; camera: var Camera; fingers: array[2, ScreenPosition]; width, height: int
) =
  ## Move camera so each of two fingers stays on what it took as it landed, less slop.
  ##   Slop first: fingers carried together slide alone until they part, close or turn
  ##   past it; see `fingersHeld`.
  ##   Free flight slides and rolls, and selection orbits, dollies and rolls about pivot.
  ##     See `slideGripped` and `orbitGripped`.
  grip.noteSlop(fingers)
  grip.retakeClosing(fingers)
  let held = grip.fingersHeld(fingers)
  if grip.is_orbit: grip.orbitGripped(camera, held, width, height)
  else: grip.slideGripped(camera, held, width, height)



#[ Hold Lifecycle ]#

func beginHold*(interaction: var Interaction, handle: int, now: float) =
  ## Start press on `handle` that selects it once it has lasted long enough.
  interaction.hold = some(
    Hold(handle: handle, started: now, is_taken: false, released: none(float)),
  )


func releaseHold*(interaction: var Interaction, now: float) =
  ## Note that finger has lifted, starting marker's settle back to true size.
  ##   Distinct from `cancelHold`: press ending as press is meant to settles.
  ##     Press that stopped being one (moved into camera gesture, second finger, escape) snaps away.
  ##   Records moment rather than clearing hold: swell still has phase to run.
  ##     `swellHold` retires hold once spent.
  if interaction.hold.isNone or interaction.hold.get.released.isSome: return
  interaction.hold.get.released = some(now)


func cancelHold*(interaction: var Interaction) =
  ## Abandon press in progress, selecting nothing.
  ##   For finger moved into camera gesture, second finger landing, early release, escape.
  interaction.hold = none(Hold)


func progressHold*(interaction: Interaction, now: float): float =
  ## Report how far press in progress has matured, 0 at press to 1 once due.
  ##   Zero with no press.
  ##   Clamped at both ends, so caller may keep asking after due and after clock jumps.
  ##   Linear, not through `tessellate.easeOutCubic`.
  ##     This is clock being shown.
  ##     Eased clock reads as stalling just before it fires.
  ##       There reader decides whether hold works.
  ##   Starts only once `SECONDS_SWELL_GROW` has passed, so marker is at size it fills at
  ##   before filling; see `swellHold`.
  if interaction.hold.isNone: return 0.0
  let elapsed = now - interaction.hold.get.started - SECONDS_SWELL_GROW
  max(0.0, min(1.0, elapsed / SECONDS_LONG_PRESS))


func swellHold*(interaction: Interaction, now: float): float =
  ## Report how far touched object's marker is swollen clear of finger, 0 to 1.
  ##   Zero at true size, one fully out, zero with no press.
  ##   Own clock, not fill's, in four phases:
  ##
  ##   | Phase  | While                                        | Swell           |
  ##   |--------|----------------------------------------------|-----------------|
  ##   | grow   | first `SECONDS_SWELL_GROW`                   | 0 rising to 1   |
  ##   | fill   | `SECONDS_LONG_PRESS` after that              | 1               |
  ##   | held   | however long finger stays down past maturity | 1               |
  ##   | settle | `SECONDS_SWELL_SHRINK` after lift            | 1 falling to 0  |
  ##
  ##   Held phase is point of arrangement.
  ##     Swell as half sine over fill put marker back at true size exactly when selection landed.
  ##     Marker stays out until finger says otherwise.
  ##   Eased at both ends through `tessellate.easeOutCubic`, unlike `progressHold`: these
  ##   are transitions, that is clock.
  if interaction.hold.isNone: return 0.0
  let hold = interaction.hold.get
  if hold.released.isSome:
    let settling = (now - hold.released.get) / SECONDS_SWELL_SHRINK
    return 1.0 - easeOutCubic(clamp(settling, 0.0, 1.0))
  easeOutCubic(clamp((now - hold.started) / SECONDS_SWELL_GROW, 0.0, 1.0))


func isHoldSpent*(interaction: Interaction, now: float): bool =
  ## Report whether released hold has finished settling and may be forgotten.
  ##   Asked by caller owning frame loop, so hold retires on frame boundary.
  ##   Hold under finger is never spent.
  ##   Stated against `swellHold` rather than against `SECONDS_SWELL_SHRINK` again, as
  ##   `isHoldMature` does.
  ##     Two comparisons against one duration are two chances to disagree, and here they would.
  ##       Subtracting two large timestamps loses precision.
  ##       So elapsed time measures hair under duration itself.
  interaction.hold.isSome and interaction.hold.get.released.isSome and
      swellHold(interaction, now) <= 0.0


func isHoldMature*(interaction: Interaction, now: float): bool =
  ## Report whether press in progress has lasted long enough to select its object.
  ##   Stated against `progressHold`, so moment marker finishes filling is moment
  ##   selection lands.
  interaction.hold.isSome and progressHold(interaction, now) >= 1.0


func takeHold*(interaction: var Interaction, now: float): Option[int] =
  ## Report handle matured hold selects, exactly once, and nothing on later calls.
  ##   None while hold is filling, none with no hold.
  ##   Replaces "is it mature" beside caller's "have I acted" flag.
  ##     Those stopped agreeing once hold outlived its release.
  ##       Caller cleared flag on lift while hold was settling and still mature.
  ##       So next frame selected object again and toggled it off.
  ##   Taking does not end hold; what is spent is selection, not gesture.
  if interaction.hold.isNone or interaction.hold.get.is_taken: return
  if not isHoldMature(interaction, now): return
  interaction.hold.get.is_taken = true
  some(interaction.hold.get.handle)



#[ Drag Lifecycle ]#

func destination*(interaction: Interaction): Option[int] =
  ## Say which object drag in progress points at, for its release to build with.
  ##   Hover while no menu is open; object menu opened over once one is.
  ##     Menu opens centred on cursor, so reaching wedge takes cursor off object.
  ##     Destination read from hover would go none exactly when release needs it.
  ##   None over sky, same refusal `beginDrag` makes.
  ##     Release over backdrop stays "nothing done" rather than taking whole sky as operand.
  if interaction.menu.isSome: interaction.index_destination
  elif interaction.is_hover_backdrop: none(int)
  else: interaction.index_hover


func beginPress*(interaction: var Interaction, now: float) =
  ## Note where and when pointer press landed, whatever that press turns out to be.
  ##   Every press goes through this, because `isClick` answers same question about all.
  ##     Click on object selects, click on empty space clears, neither is drag.
  ##   Call at press, before `beginDrag`, not from inside it.
  ##     Touch path reaches `beginDrag` once finger has travelled past tap.
  ##     Re-anchoring there would let short deliberate drag report itself as click.
  ##   Forgetting fails safe: `is_press_still` is false until this raises it.
  interaction.pressed = interaction.cursor
  interaction.started = now
  interaction.is_press_still = true


func isClick*(interaction: Interaction, now: float): bool =
  ## Report whether press in progress is still click rather than drag.
  ##   Distance alone decides: press within `PIXELS_CLICK_SLOP` of where it landed is
  ##   click however long held.
  ##     Asked at release by whichever path resolves press.
  ##   No deadline, deliberately.
  ##     Dwell is touch-only and mouse wheel opens on arriving over another object.
  ##     So deadline could only drop clicks hand lingered on.
  ##   `now` still taken, so caller need not know answer stopped needing it.
  discard now
  interaction.is_press_still


func isConstructibleByTouch*(interaction: Interaction): bool =
  ## Report whether press where finger stands may become construction drag.
  ##   Hovered, not sky, and unambiguous: exactly one object of winning rank in reach.
  ##   Finger sees no hover ring before it lands.
  ##     So over crowd it cannot know which of several it is dragging.
  ##     Where gesture is ambiguous, movement wins, and reader zooms in until it is not.
  ##   Mouse keeps its drag: ring showed it which one.
  ##   Asked by `beginDrag` at slop and by `fingers.press` as press lands, so both agree.
  interaction.index_hover.isSome and not interaction.is_hover_backdrop and
      interaction.count_hover_rivals <= 1


func beginDrag*(interaction: var Interaction, arming: MenuArming, now: float): bool =
  ## Start construction drag from object currently hovered.
  ##   Reports whether one started, so caller knows whether to fall back to camera.
  ##   `arming` is what pointer chose; see `MenuArming` and `arming`.
  ##   Expects `beginPress` to have run for same press.
  ##   Backdrop is click and hold pivot, never drag handle; see `is_hover_backdrop`.
  ##     Horizon plane is drawn as dome over every direction, hovered wherever nothing else is.
  ##       Press on it starting drag would stop press on empty space falling through to camera.
  ##     Plane filling view leaves no empty space at all, so press on it starting drag left view
  ##         unmovable.
  ##     Dragging backdrop is moving view.
  ##   Touch, `MenuArming.OnDwell`, also refuses crowd; see `isConstructibleByTouch`.
  if interaction.index_hover.isNone or interaction.is_hover_backdrop: return false
  if arming == MenuArming.OnDwell and not interaction.isConstructibleByTouch: return false
  interaction.is_dragging = true
  interaction.index_source = interaction.index_hover.get
  interaction.index_destination = none(int)
  interaction.arming = arming
  interaction.entered = now
  interaction.settled = interaction.cursor
  interaction.menu = none(ScreenPosition)
  interaction.is_menu_entered = false
  interaction.index_disengaged = none(int)  # Fresh drag holds nothing at arm's length.
  interaction.is_over_target = false
  interaction.proposal = none(DragChoice)
  interaction.preview = none(Preview)
  true


func cancelDrag*(interaction: var Interaction) =
  ## Abandon drag in progress without applying anything.
  interaction.is_dragging = false
  interaction.menu = none(ScreenPosition)
  interaction.is_menu_entered = false
  interaction.index_disengaged = none(int)  # Or next drag opens no menu over that object.
  interaction.is_over_target = false
  interaction.proposal = none(DragChoice)
  interaction.preview = none(Preview)


func updateDrag*(interaction: var Interaction, scene: Scene, now: float) =
  ## Recompute what drag in progress would make and whether its menu should be open.
  ##   For frame about to draw.
  ##   Called after `updateHover`, which decides where drag points.
  ##   Preview is whatever release would commit.
  ##     Wedge cursor stands in while menu is open, `proposalFor`'s answer where none is.
  ##     One rule, drawn then obeyed.
  ##     Previewing plain-release answer under open wheel had reader aiming at `meet` watch preview
  ##         of `join`.
  if not interaction.is_dragging:
    interaction.is_over_target = false
    interaction.proposal = none(DragChoice)
    interaction.preview = none(Preview)
    interaction.menu = none(ScreenPosition)
    return

  # Let go of menu cursor has left.
  #   Wheel opened on wrong object then costs movement rather than whole gesture.
  #   Everything after reads `menu` again, so clearing it is whole of re-aiming.
  #   `index_source` is never touched; see `PIXELS_MENU_DISENGAGE`.
  if interaction.menu.isSome:
    let
      offset_x_menu = interaction.cursor.x - interaction.menu.get.x
      offset_y_menu = interaction.cursor.y - interaction.menu.get.y
    if offset_x_menu * offset_x_menu + offset_y_menu * offset_y_menu >
        PIXELS_MENU_DISENGAGE * PIXELS_MENU_DISENGAGE:
      interaction.menu = none(ScreenPosition)
      interaction.index_disengaged = interaction.index_destination
      interaction.entered = now
      interaction.settled = interaction.cursor

  # Latch what drag points at while no menu is open, so one that opens acts on it.
  if interaction.menu.isNone: interaction.index_destination = interaction.index_hover

  # Stop holding pivot at arm's length once drag has left it.
  if interaction.index_disengaged.isSome and
      interaction.index_hover != interaction.index_disengaged:
    interaction.index_disengaged = none(int)

  let over = destination(interaction)
  interaction.is_over_target =
      over.isSome and over.get != interaction.index_source and
      scene.isAlive(over.get) and scene.isAlive(interaction.index_source)
  if not interaction.is_over_target:
    # Restart dwell wherever drag next arrives, having left pivot.
    interaction.proposal = none(DragChoice)
    interaction.preview = none(Preview)
    interaction.entered = now
    interaction.settled = interaction.cursor
    return

  # Restart dwell on movement, so it measures being still.
  #   On presence alone, slow drag over plane's disc spanning phone screen opened menu mid-gesture.
  #   It built nothing.
  let
    offset_x = interaction.cursor.x - interaction.settled.x
    offset_y = interaction.cursor.y - interaction.settled.y
  if offset_x * offset_x + offset_y * offset_y > PIXELS_TAP_SLOP * PIXELS_TAP_SLOP:
    interaction.entered = now
    interaction.settled = interaction.cursor

  # Open menu before resolving release, since with one open answer is wedge cursor stands in.
  #   Resolved after, opening frame previewed plain-release answer under wheel.
  #   Wheel was already standing over centre, which chooses nothing.
  let is_menu_due = case interaction.arming
    of MenuArming.Never: false
    of MenuArming.OnDwell: now - interaction.entered >= SECONDS_DWELL_MENU
    of MenuArming.Always: true
  if interaction.menu.isNone and is_menu_due and interaction.index_disengaged.isNone:
    interaction.menu = some(interaction.cursor)
    interaction.is_menu_entered = false

  let
    m = scene.geometryAt(interaction.index_source)
    n = scene.geometryAt(over.get)
  # Resolve in `endDrag`'s order.
  #   Wheel answers where open, `proposalFor` where none.
  #   Except dwell wheel nobody has entered answers nothing at centre, so pair's answer stands.
  if interaction.menu.isSome and interaction.choosing.isSome:
    interaction.is_menu_entered = true
  interaction.proposal =
    if interaction.menu.isNone: proposalFor(m, n)
    elif interaction.choosing.isNone and not interaction.is_menu_entered and
        interaction.arming == MenuArming.OnDwell:
      proposalFor(m, n)
    else: interaction.choosing
  # Preview through `scene.previewApplying`, same call both apply pickers offer from.
  #   Gesture's preview and picker's preview are one thing, anchor included; `More` previews
  #   nothing.
  let drag = if interaction.proposal.isSome: interaction.proposal.get.toDrag
    else: none(DragOperation)
  interaction.preview =
    if drag.isSome:
      scene.previewApplying(drag.get.toOperation, interaction.index_source, over.get)
    else: none(Preview)


func commitChoice*(
  interaction: var Interaction,
  scene: var Scene,
  language: Language,
  choice: DragChoice,
  now: float,
): DragOutcome =
  ## Apply one choice between drag's source and whatever it points at.
  ##   Split out of `endDrag` so menu choice and plain-release proposal reach scene through
  ##   identical path.
  ##   Refuses rather than adding object that draws nothing: message and no object.
  ##     That is why `index_created` is `Option`.
  ##     Menu greys wedges this would refuse.
  let over = destination(interaction)
  # Stay silent as `endDrag` is.
  #   Reachable only through menu whose pivot went away under it.
  if over.isNone: return DragOutcome()
  if over.get == interaction.index_source:
    return DragOutcome(message: $wordingText(language, NoteDragSource))
  if not (scene.isAlive(interaction.index_source) and scene.isAlive(over.get)):
    return DragOutcome(message: $wordingText(language, NoteDragGone))

  let
    label_source = scene.labelAt(interaction.index_source).toText
    label_destination = scene.labelAt(over.get).toText
    m = scene.geometryAt(interaction.index_source)
    n = scene.geometryAt(over.get)
    operands = some((source: interaction.index_source, destination: over.get))
  if choice == DragChoice.More:
    return DragOutcome(
      message: operandsReadyMessage(language, label_source, label_destination),
      choice: some(choice),
      operands: operands,
    )

  # Name through catalogue's notation, as panel's apply button names same pair.
  #   Drag and panel apply then produce byte-identical labels.
  let
    operation = choice.toDrag.get.toOperation
    label = notationSubstituted(operation, label_source, label_destination)
    derived = outcome(choice, m, n)
  if derived.isNone:
    return DragOutcome(
      message: undrawableMessage(language, label),
      choice: some(choice),
      operands: operands,
    )

  # Refuse gesture on full scene rather than asserting through it.
  #   Every panel path checks `isFull`; drag commits here in shared code, and preset can
  #   fill scene in one click.
  if scene.isFull:
    return DragOutcome(
      message: sceneHoldsMessage(language, OBJECTS_MAX, label),
      choice: some(choice),
      operands: operands,
    )

  let
    anchor = creationAnchor(operation, m, n, derived.get)
    index_created =
      scene.addObject(derived.get, label, scene.takeInk(), now, anchor)
  DragOutcome(
    message: derivedMessage(language, label, kindText(language, derived.get)),
    index_created: some(index_created),
    choice: some(choice),
    operands: operands,
  )


func endDrag*(
  interaction: var Interaction, scene: var Scene, language: Language, now = 0.0
): DragOutcome =
  ## End drag in progress, applying whatever release resolved to.
  ##   One release rule: release commits whatever is under cursor.
  ##     With menu open, wedge cursor stands in, nothing at centre.
  ##       Not so where menu is dwell wheel nobody entered, which may not veto.
  ##       There release takes `proposalFor`'s answer as if wheel never opened.
  ##     With no menu, `proposalFor`'s answer.
  ##     Either way what `interaction.proposal` holds and what preview has previewed.
  ##     `updateDrag` resolves in same order, off `choosing`.
  ##   Wedge resolved here rather than in each render path.
  ##     So neither can disagree about which wedge release landed in.
  ##   Always clears drag state; message names outcome even where nothing was done.
  let was_dragging = interaction.is_dragging
  defer:
    # Step palette whether or not gesture built.
    #   Offering same colour to next attempt reads as gesture never registering.
    #   Release that built took hue through `takeInk`.
    #   Click is excluded (selecting is not constructing).
    #   `More` is excluded, since apply picker it opens takes hue wheel previewed.
    if was_dragging and result.index_clicked.isNone and result.index_created.isNone and
        result.choice != some(DragChoice.More):
      scene.skipInk()
    interaction.cancelDrag()
  if not interaction.is_dragging: return DragOutcome()

  # Treat press that never moved as click, which selects what it came down on.
  #   Answered here because drag it abandons was begun here.
  #   Press over object starts drag eagerly, and whether it was one is knowable only at release.
  #   Open menu excludes click, not arming: wheel opens only over pivot other than source.
  #   So right press that never left its object opened none.
  #   Refusing it would leave right button doing nothing on plain click.
  if interaction.menu.isNone and interaction.isClick(now):
    return
      if scene.isAlive(interaction.index_source):
        DragOutcome(index_clicked: some(interaction.index_source))
      else:
        DragOutcome()  # Removed under press; nothing to select and nothing to say.

  if interaction.menu.isSome:
    let choice = interaction.choosing
    if choice.isSome: return commitChoice(interaction, scene, language, choice.get, now)
    # Let wheel reader summoned veto release, never one that invited itself.
    #   Right press asked for wheel, so lifting at centre withdraws.
    #   So does lifting there after walking into wedge on any wheel.
    #   Dwell wheel arrives unasked under finger pausing to aim, covered by that finger.
    #   Reading release as "chose nothing" before first entry eats build preview promised.
    #   Pausing before lifting is common touch release, and it built nothing every time.
    if interaction.is_menu_entered or interaction.arming != MenuArming.OnDwell:
      return DragOutcome(message: $wordingText(language, NoteDragUnchosen))

  let over = destination(interaction)
  # Say nothing about release over nothing.
  #   Reader can see no object arrived.
  #   Message on every abandoned gesture fires on commonest thing reader does.
  #   Refusals below landed on something and still built nothing, which reader cannot read
  #   off screen.
  if over.isNone: return DragOutcome()
  if over.get == interaction.index_source:
    return DragOutcome(message: $wordingText(language, NoteDragSource))
  if not (scene.isAlive(interaction.index_source) and scene.isAlive(over.get)):
    return DragOutcome(message: $wordingText(language, NoteDragGone))

  let proposal = proposalFor(scene.geometryAt(interaction.index_source), scene.geometryAt(over.get))
  if proposal.isNone:
    let
      label_source = scene.labelAt(interaction.index_source).toText
      label_destination = scene.labelAt(over.get).toText
    return DragOutcome(
      message: pairUndrawableMessage(language, label_source, label_destination),
      operands: some((source: interaction.index_source, destination: over.get)),
    )
  commitChoice(interaction, scene, language, proposal.get, now)
