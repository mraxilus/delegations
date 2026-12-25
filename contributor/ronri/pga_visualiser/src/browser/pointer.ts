// Pointer, touch and wheel input; not Nim because these reach browser APIs Nim's JS backend does
//   not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Pointer input.                                                          */
/*   One invariant across every pointer: PRESS TARGET CHOOSES SCHEME.      */
/*   Press that lands on object constructs; one that lands on              */
/*   empty space moves camera. Mirrors `main.handleEvent`.                 */
/*   Mouse: left-drag takes whatever two objects make and is never         */
/*   interrupted, right-drag opens choice menu on arrival. From empty      */
/*   space, left orbits, right pans, wheel dollies.                        */
/*   Touch: same, with dwell as only way to open menu --                   */
/*   there is no second button to force it with. Finger that presses       */
/*   object and stays still selects it instead (long-press), so            */
/*   first movement past `TAP_MAX_MOVE` is what decides between two.       */
/*   Two fingers hold what each touched, and cancel any drag.             */
/* ---------------------------------------------------------------------- */

/** Hold element that takes view's pointer, wheel and menu input: canvas, or layer over it on host.
 *    Claude's artifact host samples each canvas that drag starts on, through listeners of its own.
 *      At first move, and 100 ms after release, it reads canvas back from GPU, i.e.
 *          `getImageData`, which waits for GPU's whole queue.
 *      On phone, each read held its frame to 25 ms, twice in each drag (repository issue 1562).
 *      Measured in system trace of 2026-12-21, and read in host's `_runtime/_transforms.js`.
 *    It finds canvas through `elementsFromPoint`, which skips element whose pointer events are off.
 *      Measured in Chromium 153.
 *      So on host alone, canvas takes none, and layer over it takes them all.
 *      Elsewhere no sampler runs, so canvas stays its own input, and page holds no layer.
 *    Cost: host keeps no sample of canvas, and what it does with samples is unknown.
 *      Its sampler also hears `afterprint`, so printed page may lose canvas; unverified.
 *    Cost: one test of host at load selects element (Article IV.8); every listener is shared.
 */
const SURFACE_INPUT: HTMLElement = HOST_CLAUDE === undefined ? canvas : layerOver(canvas);


/** Lay transparent layer over canvas that takes its input, and turn canvas's own input off.
 *    Press keeps keys' focus on canvas, which `keyboard` reads.
 *      Layer takes no focus, so press would move focus off canvas, whose `blur` lets go of
 *          every held key; press focuses canvas instead, as press on canvas did.
 *      No ring, since press on canvas showed none; Tab still shows it.
 *    Cost: press on layer starts no text selection, and clears none elsewhere on page.
 *    Cost: screen reader that explores by touch may land on layer, which has no name; inferred.
 */
function layerOver(beneath: HTMLCanvasElement): HTMLElement {
  // Stand layer over canvas, under everything after it, and take its pointer from it.
  const layer = document.createElement('div');
  layer.id = 'layer-input';
  beneath.after(layer);
  beneath.style.pointerEvents = 'none';

  // Keep focus on canvas through each press, mouse or tap.
  layer.addEventListener('mousedown', (e) => {
    e.preventDefault();
    beneath.focus({ focusVisible: false, preventScroll: true });
  });
  return layer;
}


SURFACE_INPUT.addEventListener('contextmenu', (e) => e.preventDefault());

// Live pointers by their own id, so two fingers are read at once.
const pointers = new Map<number, PointLocal>();
// Ids of two fingers holding what they touched, in order they landed, or null.
//   Order is grip's: each finger is solved against what it took; see `settleTwoFingers`.
let ids_gripped: [number, number] | null = null;
// Whether two fingers have moved since frame loop last read them.
//   Each finger's move arrives as its own `pointermove`, so between two of them one
//   finger is new and other old: grip solved there chased half of each step. Read once
//   per frame instead, in `settleTwoFingers`, after both have reported.
let is_two_fingers_pending = false;
// Button held for camera orbit/pan fallback, while no operation drag is active.
// Mouse button dragging object, or camera scheme press fell back to, or `null`.
let button_mouse_drag: number | 'orbit' | 'pan' | null = null;
let cursor_last: PointLocal | null = null;
// **What pointer asked for, for frame loop to answer once.** Pick and dolly.
//   both walk whole scene, and pointer or trackpad reports several times between two
//   frames; see frame loop, which is where each of these is spent.
let is_hover_stale = false;
// Whether pointer last on canvas is mouse, whose cursor stays where it was left.
//   Frame loop then picks in every frame, as desktop's does, so hover follows what slides
//   under still cursor (repository issue 632). Finger leaves no cursor; see `nimClearHover`.
let is_cursor_mouse = false;
let notches_wheel = 0; // Summed wheel notches awaiting one dolly; `sumWheel` says why.

// Touch long-press-to-select / tap-to-toggle / drag-to-construct state.
let touch_down_at: number | null = null;
let position_touch_down: PointLocal | null = null;
let has_touch_moved = false;
let has_long_press_fired = false;
// Object finger came down on, and whether that press has become construction drag.
//   `handle_touch_down` is read once at pointerdown, while hover still holds it -- picking
//   again later would report whatever finger has since moved over.
let handle_touch_down = -1, is_touch_dragging = false;
// Whether press landed on something drag may be built from, decided at press and.
//   held for gesture. **Press that can construct never moves camera, not even
//   over pixels before slop is crossed** -- that is press-target rule mouse
//   already follows by choosing its scheme at button. Touch reached same place by
//   different road and got it wrong: finger that eased into its drag orbited for frame
//   or two before slop, which latched `nimSetCameraDragging`, and hover is suppressed
//   while camera moves -- so construction drag that armed moment later ran blind
//   for rest of gesture, previewing nothing and building nothing. Flick that cleared
//   slop in one event armed before any of that and worked, which is what made fault
//   read as intermittent.
let is_touch_press_constructing = false;
// How far press may move and still be press comes from `interaction.PIXELS_TAP_SLOP`:
//   it decides which scheme gesture enters, which is rule about gesture, not
//   presentation number. Tap *timeout* stays here -- that one really is local.
const TAP_MAX_MS = 350, TAP_MAX_MOVE = nimTapSlop();
// How finger's construction drag comes to offer wheel. Mouse reads this off.
//   button it pressed; touch has no second button, so it names one arming that waits.
const ARMING_DRAG_TOUCH = nimDragArmingOnDwell();

// Tell mouse click from drag: plain click selects or shift-selects, drag builds.
//   Whether press stayed click is `interaction.isClick`'s to say.
//   All that is left here is which button went down, which is this layer's own
//   numbering.
let button_mouse_down: number | null = null;

SURFACE_INPUT.addEventListener('pointerdown', (e) => {
  SURFACE_INPUT.setPointerCapture(e.pointerId);
  // Every gesture starts by saying it is not camera move; branches below say so where.
  //   they are one. Cleared here rather than only at release because release can go
  //   missing -- pointer cancelled, touch sequence browser tears down -- and flag
  //   left true stops hover ring working for rest of session, with nothing on
  //   screen to say why. Same failure held keys have, handled same way.
  if (pointers.size === 0) nimSetCameraDragging(false);
  const rect = canvas.getBoundingClientRect();
  const local = { x: e.clientX - rect.left, y: e.clientY - rect.top };
  pointers.set(e.pointerId, { x: e.clientX, y: e.clientY });
  is_cursor_mouse = e.pointerType === 'mouse';

  if (e.pointerType === 'mouse') {
    nimUpdateCursor(local.x, local.y);
    nimUpdateHover(canvas.clientWidth, canvas.clientHeight);
    // Note press before anything is decided about it: whether it was click is only.
    //   knowable at release, and both branches below can end in one.
    nimBeginPress(now());
    button_mouse_down = e.button;
    // Read off button whether drag decides for you or asks.
    //   What it builds is read off operands at release; mirrors `main.armingFor`.
    const arming_drag = nimDragKindForButton(e.button);
    if (arming_drag >= 0 && nimBeginDrag(arming_drag, now())) {
      button_mouse_drag = e.button;
    } else if (e.button === 0) {
      button_mouse_drag = 'orbit';
    } else if (e.button === 2) {
      button_mouse_drag = 'pan';
      // Hover above reads what press came down on; pan holds what it took from here.
      nimCameraPanGrab(canvas.clientWidth, canvas.clientHeight);
    }
    return;
  }

  // Touch/pen:
  //   track for existing multi-touch orbit/pinch/pan gesture, for single-finger tap that toggles
  //   selection membership once selection exists, for long-press that starts one, and for drag off
  //   object that constructs.
  if (pointers.size === 1) {
    touch_down_at = performance.now();
    position_touch_down = local;
    has_touch_moved = false;
    has_long_press_fired = false;
    // Pick object under finger now and hand press to Nim, which owns how long.
    //   hold takes and whether one is due. Frame loop asks it both, which is also what
    //   fills object's own marker -- timer firing on its own could not draw anything.
    //   Handle is kept as well: it is what decides, on first movement, whether this
    //   press was construction drag or camera orbit.
    nimUpdateCursor(local.x, local.y);
    nimUpdateHover(canvas.clientWidth, canvas.clientHeight);
    // Noted like any other press, so that finger's own construction drag is measured.
    //   against where finger landed rather than against last mouse press.
    nimBeginPress(now());
    handle_touch_down = nimHoverHandle();
    // Whether this press *can* become construction drag, decided here at press and.
    //   not re-asked -- same question `interaction.beginDrag` answers when slop is
    //   finally crossed, asked early because moves before that have to know which
    //   scheme they belong to. Sky is hovered wherever nothing else is and is refused
    //   there, so press on it still falls through to camera; so is crowd, several
    //   objects in reach of one finger, which moves view instead; see
    //   `interaction.isConstructibleByTouch`.
    is_touch_press_constructing = nimCanTouchConstruct();
    if (handle_touch_down >= 0) nimBeginHold(handle_touch_down, now());
  } else {
    touch_down_at = null; // Second finger landed; this is pinch/pan gesture, not tap.
    nimCancelHold();
    // ...and not construction either. Drag reader has visibly abandoned must not.
    //   commit on whichever finger happens to lift first.
    if (is_touch_dragging) { nimCancelDrag(); is_touch_dragging = false; }
    handle_touch_down = -1;
    is_touch_press_constructing = false;
  }
  if (pointers.size === 2) {
    // Each finger takes what lies under it, as mouse takes what it grabs, and holds it
    //   until one lifts; see `interaction.gripFingers`.
    const [id_first, id_second] = [...pointers.keys()];
    const first = id_first === undefined ? undefined : pointers.get(id_first);
    const second = id_second === undefined ? undefined : pointers.get(id_second);
    if (id_first !== undefined && id_second !== undefined && first && second) {
      ids_gripped = [id_first, id_second];
      nimGripFingers(
        first.x - rect.left, first.y - rect.top, second.x - rect.left, second.y - rect.top,
        canvas.clientWidth, canvas.clientHeight,
      );
    }
  }
});

SURFACE_INPUT.addEventListener('pointermove', (e) => {
  const rect = canvas.getBoundingClientRect();
  cursor_last = { x: e.clientX - rect.left, y: e.clientY - rect.top };

  if (e.pointerType === 'mouse') {
    is_cursor_mouse = true;
    nimUpdateCursor(cursor_last.x, cursor_last.y);
    if (button_mouse_drag !== null && typeof button_mouse_drag === 'number') {
      // Re-check hover for drag's own destination preview -- next frame, not now; see.
      //   `is_hover_stale`.
      is_hover_stale = true;
      return;
    }
    const prev = pointers.get(e.pointerId);
    if (prev === undefined) {
      // No button down: cursor alone moved, so hover reads it next frame; see `is_hover_stale`.
      is_hover_stale = true;
      return;
    }
    const current = { x: e.clientX, y: e.clientY };
    pointers.set(e.pointerId, current);
    // Camera gesture is not hover, said at *move* rather than at press:
    //   press that never moves is click, and click has to know what it came down on.
    if (button_mouse_drag === 'orbit' || button_mouse_drag === 'pan') nimSetCameraDragging(true);
    if (button_mouse_drag === 'orbit') {
      // Mouse holds what is under it, as finger does; see `interaction.turnFollowing`.
      nimCameraTurnAt(
        prev.x - rect.left, prev.y - rect.top, current.x - rect.left, current.y - rect.top,
        canvas.clientWidth, canvas.clientHeight,
      );
    } else if (button_mouse_drag === 'pan') {
      // Where pointer was and where it is, not how far it moved:
      //   pan carries point it grabbed from one to other, which needs both ends of step.
      nimCameraPanAt(
        prev.x - rect.left, prev.y - rect.top,
        current.x - rect.left, current.y - rect.top,
        canvas.clientWidth, canvas.clientHeight,
      );
    }
    is_hover_stale = true;
    return;
  }

  const prev = pointers.get(e.pointerId);
  if (prev === undefined) return;
  const current = { x: e.clientX, y: e.clientY };
  pointers.set(e.pointerId, current);
  const reach_touch = position_touch_down &&
    Math.hypot(cursor_last.x - position_touch_down.x, cursor_last.y - position_touch_down.y);
  if ((reach_touch ?? 0) > TAP_MAX_MOVE && !has_touch_moved) {
    // One moment this press stops being press. Decided once, here, and never.
    //   revisited: press target chooses scheme, so finger that came down on
    //   object constructs and one that came down on empty space moves camera.
    //   `nimBeginDrag` reads hover reading, which still holds touch-down handle
    //   because touch pointermove has not updated cursor yet -- so it must run before
    //   two lines below start following finger.
    has_touch_moved = true;
    nimCancelHold(); // Moved, so this press will never mature into selection.
    if (handle_touch_down >= 0 && pointers.size === 1) {
      // Finger has no second button to ask wheel for, so it is one pointer that.
      //   still reaches wheel by standing still; see `interaction.MenuArming`.
      is_touch_dragging = nimBeginDrag(ARMING_DRAG_TOUCH, now());
    }
  }

  if (is_touch_dragging) {
    // Follow finger and let frame loop's own `nimUpdateDrag` do rest:
    //   preview, dwell, and menu are all already driven from there. Returning
    //   here is what keeps construction drag from also orbiting camera under it.
    nimUpdateCursor(cursor_last.x, cursor_last.y);
    is_hover_stale = true;
    return;
  }

  if (pointers.size === 1) {
    // One finger that is not constructing and not holding is orbiting, which hover.
    //   ring should sit out; two branches above return before reaching here.
    //   Press that came down on object is not orbiting even now, before its slop is
    //   crossed: it is construction press waiting to become drag, and moving
    //   camera under it would both jerk view and put out hover drag needs.
    if (is_touch_press_constructing) return;
    nimSetCameraDragging(true);
    // Where finger was and where it is, not how far it moved: free aim carries sky under
    //   one pixel to other; see `interaction.turnFollowing`.
    nimCameraTurnAt(
      prev.x - rect.left, prev.y - rect.top, current.x - rect.left, current.y - rect.top,
      canvas.clientWidth, canvas.clientHeight,
    );
  } else if (pointers.size === 2) {
    nimSetCameraDragging(true); // Two fingers move view; neither points at anything.
    is_two_fingers_pending = true; // Read by frame loop; see `settleTwoFingers`.
  }
});

// Move camera by two fingers' travel since frame loop last looked.
//   Run from `frame` before it draws, once per frame both fingers have reported in;
//   see `is_two_fingers_pending`.
function settleTwoFingers() {
  if (!is_two_fingers_pending) return;
  is_two_fingers_pending = false;
  if (pointers.size !== 2 || ids_gripped === null) return;
  const first = pointers.get(ids_gripped[0]);
  const second = pointers.get(ids_gripped[1]);
  if (first === undefined || second === undefined) return;
  // Each finger stays on what it took as it landed, less slop: one call moves camera for
  //   spread, slide and twist at once, and zooms and rolls nothing until fingers part,
  //   close or turn past slop; see `interaction.carryGrip`.
  const rect = canvas.getBoundingClientRect();
  nimCarryGrip(
    first.x - rect.left, first.y - rect.top, second.x - rect.left, second.y - rect.top,
    canvas.clientWidth, canvas.clientHeight,
  );
}

function endMouseDrag(e: PointerEvent) {
  if (typeof button_mouse_drag === 'number') {
    // `nimEndDrag` resolves press itself: click over object comes back as.
    //   `clicked_handle` with eagerly-begun drag already abandoned, actual drag as
    //   whatever it built. Which of two it was is `interaction.endDrag`'s answer, so
    //   this build and desktop cannot come to disagree about where line is.
    const result = nimEndDrag(now());
    if (result.clicked_handle >= 0) {
      pickOnClick(result.clicked_handle, button_mouse_drag, e.shiftKey);
    } else {
      toast(result.message);
      if (result.created_handle >= 0) adoptConstructionSelection();
      else if (result.is_more) openApplyPickerOnOperands(cursor_last);
    }
  } else if (button_mouse_down !== null && nimIsClick(now())) {
    // Plain click that began no drag to end -- so it landed on empty space, or on one.
    //   thing that *is* empty space: horizon plane, which nimBeginDrag refuses so this
    //   press could still have become orbit or pan. Clicking it selects it, which is
    //   only way pointer can, since it can never be dragged from. **Either button**,
    //   on same rule as above: right click on sky behaving unlike right click on
    //   anything else would be rule with hole in it.
    if (nimIsHoverBackdrop() && nimHoverHandle() >= 0) {
      pickOnClick(nimHoverHandle(), button_mouse_down, e.shiftKey);
    } else if (button_mouse_down === 0 && !e.shiftKey) {
      // Mirrors touch's own "tapping empty space always cancels" rule. Shift+click over.
      //   empty space is left no-op, not clear -- shift means "preserve what I have" --
      //   and so is right click, whose job on empty space is to pan.
      clearSelection();
    }
  }

  button_mouse_drag = null;
  button_mouse_down = null;
  nimSetCameraDragging(false);
}

function releasePointer(e: PointerEvent) {
  if (e.pointerType === 'mouse') {
    endMouseDrag(e);
    pointers.delete(e.pointerId);
    return;
  }

  // Touch:
  //   tap is same-finger down+up within time/distance bounds, with no second finger ever joining
  //   and no long-press already having fired -- resolves into selection toggle (see `handleTap`).
  //   Released, whether or not hold had matured; frame that matured it has already
  //   selected object. Hold itself lives on for one settle, which is what shrinks
  //   marker back -- `nimIsHoldSpent` retires it in draw loop.
  nimReleaseHold(now());
  if (is_touch_dragging) {
    // Construction drag ends exactly as mouse's own does -- same call, same three.
    //   outcomes -- because it *is* same gesture reached by different pointer.
    //   Drag is never also tap, so this branch runs instead of `handleTap`.
    //   `pointercancel` is browser saying it has taken gesture over, which is not
    //   release: it cancels rather than building something reader never let go of.
    if (e.type === 'pointercancel') {
      nimCancelDrag();
    } else {
      const result = nimEndDrag(now());
      toast(result.message);
      if (result.created_handle >= 0) adoptConstructionSelection();
      else if (result.is_more) openApplyPickerOnOperands(cursor_last);
    }
    is_touch_dragging = false;
  } else if (!has_long_press_fired && touch_down_at !== null && !has_touch_moved &&
      pointers.size === 1 && performance.now() - touch_down_at < TAP_MAX_MS) {
    if (position_touch_down !== null) handleTap(position_touch_down);
  }
  touch_down_at = null;
  has_long_press_fired = false;
  handle_touch_down = -1;
  pointers.delete(e.pointerId);
  if (pointers.size < 2) {
    // Grip goes with either finger: one finger left turns view as one finger does, and
    //   third lifting back to two would solve against grip two fingers ago took.
    ids_gripped = null;
    nimReleaseGrip();
    is_two_fingers_pending = false;
  }
  if (pointers.size === 0) nimSetCameraDragging(false);
  if (pointers.size === 0) nimClearHover(); // No finger left touching canvas -- there's
    // no cursor position left to be "hovering" anything, so don't let last touch-down's
    // own hover reading linger and draw its ring forever.
}
SURFACE_INPUT.addEventListener('pointerup', releasePointer);
SURFACE_INPUT.addEventListener('pointercancel', releasePointer);
SURFACE_INPUT.addEventListener('pointerleave', (e) => {
  if (e.buttons !== 0) return;
  releasePointer(e);
  // Frame loop picks at last cursor in every frame, so core is told that cursor went.
  nimLeaveView();
});

/** Sum one wheel event for frame loop to apply, from canvas or from menu lying over it. */
function sumWheel(e: WheelEvent): void {
  e.preventDefault();
  // Toward what pointer is over, way map zooms.
  //   Where that is comes from cursor this build already tracks, so wheel says it same way picking
  //   does.
  const rect = canvas.getBoundingClientRect();
  nimUpdateCursor(e.clientX - rect.left, e.clientY - rect.top);
  // Menu is control over view: wheel there zooms toward pointer, which still hovers nothing.
  if (e.currentTarget !== SURFACE_INPUT) nimLeaveView();
  // **Summed here, applied once by frame loop.** Trackpad reports several notches between
  //   two frames, and each dolly runs `picking.anchorZoomAt`, full pick over every live handle.
  //   Notches compose (`interaction.factorWheel`), so one dolly of their sum is same zoom.
  // Count notches by core's rule, as desktop counts SDL's; see `bridge.nimNotchesWheel`.
  //   `deltaY` read before `deltaMode`: Firefox reports lines to page that reads mode first.
  notches_wheel += nimNotchesWheel(e.deltaY, e.deltaMode);
}
SURFACE_INPUT.addEventListener('wheel', sumWheel, { passive: false });

/* ---- Touch tap-to-toggle / mouse click-to-select ---- */
/*   Long-pressing (touch) or plain-clicking (mouse) object selects it; further         */
/*   tap or shift-click toggles another object into/out of same selection.               */
/*   selection menu's own content depends purely on how many objects are selected --     */
/*   see `refreshSelectionMenu` -- 1 or 2 offer apply (revealing unary/binary catalogue   */
/*   dropdown) plus hide/delete; 3+ offer only hide/delete, bulk-acting on every          */
/*   selected handle at once. Tapping/clicking empty space, or menu's own close            */
/*   button, always clears whole selection.                                              */

function handleTap(position_local: PointLocal) {
  const rect = canvas.getBoundingClientRect();
  nimUpdateCursor(position_local.x, position_local.y);
  nimUpdateHover(canvas.clientWidth, canvas.clientHeight);
  const hovered = nimHoverHandle();

  // Sky counts as empty space to *tap*, deliberately, though mouse click selects.
  //   it: tapping empty space is only way finger has to dismiss selection, and
  //   spending it on selecting backdrop would take that away. Touch reaches sky
  //   through long-press instead -- which is where its marker fills anyway.
  if (hovered < 0 || nimIsHoverBackdrop()) {
    clearSelection(); // Tapping empty space always cancels.
    return;
  }
  if (handles_selection.length === 0) return; // Not in select mode yet -- only long-press
    // starts one; plain tap before that is no-op, same as before this feature.
  pickByPointer(hovered);
  toggleSelection(hovered, position_local);
}

const menu_selection = elementById('selection-menu');
// Menu scrolls nothing, so wheel over it zooms view as over canvas.
//   Sibling of desktop's wheel in `main.handleEvent`, which passes menu's on; change both together.
menu_selection.addEventListener('wheel', sumWheel, { passive: false });
const menu_selection_apply = elementById('selection-menu-apply');
const menu_selection_edit = elementById('selection-menu-edit');
const menu_selection_hide = elementById('selection-menu-hide');
const menu_selection_delete = elementById('selection-menu-delete');
const menu_selection_reveal = elementById('selection-menu-reveal');
const menu_selection_select = elementById<HTMLSelectElement>('selection-menu-select');
const menu_selection_back = elementById('selection-menu-back');
const menu_selection_close = elementById('selection-menu-close');
// Same sentences window's floating menu hangs on same seven controls.
menu_selection_apply.title = nimWording(Wording.TipPickApply);
menu_selection_select.title = nimWording(Wording.TipPickOperation);
menu_selection_back.title = nimWording(Wording.TipPickBack);
menu_selection_edit.title = nimWording(Wording.TipPickEdit);
menu_selection_hide.title = nimWording(Wording.TipPickVisible);
menu_selection_delete.title = nimWording(Wording.TipPickDelete);
menu_selection_close.title = nimWording(Wording.TipPickClose);
let arity_menu_last = -1; // Arity last used to rebuild selection-menu-select's own
  // <option> list -- like drawer's own populateOperations, only rebuilds when it
  // actually changes, not on every reveal.

function populateSelectionMenuOptions(arity: number) {
  if (arity === arity_menu_last) return;
  arity_menu_last = arity;
  menu_selection_select.innerHTML = '';
  const count = nimOperationCount();
  for (let i = 0; i < count; i++) {
    if (nimOperationArity(i) !== arity) continue;
    const option = document.createElement('option');
    option.value = String(i);
    option.textContent = nimOperationNotation(i);
    menu_selection_select.appendChild(option);
  }
}

function openSelectionMenuOperation() {
  // "apply" itself never moves -- it stays leftmost element of one single row.
  //   throughout; this only animates picker+back group open immediately to its
  //   right (see .selection-menu-reveal's own max-width transition). hide/delete step
  //   aside while picking operation, matching old two-row design's own behaviour
  //   (its second row never carried them either) -- ✕ stays, as it always did.
  const arity = nimSelectionArity();
  populateSelectionMenuOptions(arity);
  // Open on whatever was last applied at this arity, and preview it straight away.
  //   Rather than on head of list; picker's answer is worth seeing while choosing, not
  //   only once apply is pressed.
  menu_selection_select.value = String(nimOperationRemembered(arity));
  menu_selection_reveal.classList.add('open');
  refreshPreview();
  menu_selection_edit.style.display = 'none';
  menu_selection_hide.style.display = 'none';
  menu_selection_delete.style.display = 'none';
}

function refreshPreview() {
  // Preview what control in view would build: menu's picker while it is open, else drawer's own.
  //   Window lays drawer out first and menu over it each frame, so menu's answer stands there too.
  //   Asked again on each change of picks and of scene, since operand may have moved.
  if (menu_selection_reveal.classList.contains('open')) previewSelectionMenuOperation();
  else previewDrawerOperation();
}

function previewSelectionMenuOperation() {
  // Both operands come from selection in pick order, exactly as apply reads them.
  const first = handles_selection[0];
  const second = handles_selection.length > 1 ? handles_selection[1] : handles_selection[0];
  if (first === undefined || second === undefined) return;
  nimPreviewOperation(parseInt(menu_selection_select.value, 10), first, second);
}

function closeSelectionMenuOperation() {
  // Nothing is being chosen here any more, so drawer's own section speaks again where it is open.
  menu_selection_reveal.classList.remove('open');
  refreshPreview();
  menu_selection_edit.style.display = handles_selection.length === 1 ? '' : 'none';
  menu_selection_hide.style.display = '';
  menu_selection_delete.style.display = '';
}

menu_selection_select.addEventListener('change', previewSelectionMenuOperation);

function labelSelectionMenu() {
  // Offer what picks standing now take, under words that say what each would do.
  //   `edit` stands aside while operation is being picked, as `hide` and `delete` do.
  const n = handles_selection.length;
  const is_picking = menu_selection_reveal.classList.contains('open');
  menu_selection_apply.style.display = (n === 1 || n === 2) ? '' : 'none'; // 3+: no apply --
    // this menu has no operand pickers, so it cannot say which two of three it would use.
  // One object has one editor.
  menu_selection_edit.style.display = n === 1 && !is_picking ? '' : 'none';
  menu_selection_hide.textContent = visibilityLabel(
    !nimSelectionAllHidden(), Wording.NamePickHide, Wording.NamePickShow,
  );
}

function relabelSelectionMenu() {
  // Follow act that picked nothing, as `hide` or `remove` of row: menu never opens or moves for
  //   it, and goes only where nothing is picked any more. Window lays its own out every frame.
  if (!isSelectionMenuShown()) return;
  if (handles_selection.length === 0) hideSelectionMenu(); else labelSelectionMenu();
}

function refreshSelectionMenu(position_local: PointLocal | null) {
  if (handles_selection.length === 0) { hideSelectionMenu(); return; }
  labelSelectionMenu();
  closeSelectionMenuOperation(); // Any fresh selection change resets picker closed.
  if (position_local) {
    positionSelectionMenuAt(position_local);
  } else {
    offset_menu_selection = null; // Opened with no pointer: above object, as ever.
    updateSelectionMenuPosition();
  }
  menu_selection.classList.add('show');
}

// Whether floating selection menu is currently up. Its own reader because it is now.
//   question click rule asks (see `pickOnClick`), not just class this file toggles.
function isSelectionMenuShown() {
  return menu_selection.classList.contains('show');
}

function hideSelectionMenu() {
  menu_selection.classList.remove('show');
  closeSelectionMenuOperation();
  arity_menu_last = -1;
  offset_menu_selection = null;
}

// Where menu's top-left corner stands from last-picked object's anchor, in canvas pixels,.
//   while pointer placed it; null where it was opened with no pointer and sits above
//   object instead. Offset rather than fixed spot, so orbiting carries menu with object
//   instead of snapping it back to object's centre next frame -- what every frame used
//   to do, one frame after click had placed it.
let offset_menu_selection: PointLocal | null = null;

// Read where last-picked object stands on canvas, or null off screen or behind eye.
function anchorOfSelectionMenu() {
  if (handles_selection.length === 0) return null;
  const handle_anchor = handles_selection[handles_selection.length - 1];
  if (handle_anchor === undefined) return null;
  const anchor = nimAnchorScreen(handle_anchor, canvas.clientWidth, canvas.clientHeight);
  return (anchor[2] ?? 0) > 0.5
    ? { x: anchor[0] ?? 0, y: anchor[1] ?? 0 }
    : null;
}

// Put menu's top-left corner at canvas-local point, kept inside window.
function placeSelectionMenu(corner_local: PointLocal) {
  const rect = canvas.getBoundingClientRect();
  // Reserved right margin covers widest state this popover reaches: op-picker.
  //   row (select sized to its own longest notation, e.g. "𝐧 ∨ (𝐦 ∧ 𝐧☆)", plus "apply"/
  //   "back") now that select's own width is content-sized rather than truncated.
  menu_selection.style.left =
    Math.max(8, Math.min(rect.left + corner_local.x, window.innerWidth - 300)) + 'px';
  menu_selection.style.top =
    Math.max(8, Math.min(rect.top + corner_local.y, window.innerHeight - 60)) + 'px';
}

// Hang menu by its bottom middle above object, where no pointer opened it.
//   Point is `interaction.pointMenuHung`'s, which desktop hangs its own from too.
function hangSelectionMenu(anchor: PointLocal) {
  const [width, height] = [menu_selection.offsetWidth, menu_selection.offsetHeight];
  const hung = nimMenuHung(
    anchor.x, anchor.y, canvas.clientWidth, canvas.clientHeight, width, height,
  );
  const rect = canvas.getBoundingClientRect();
  menu_selection.style.left = rect.left + (hung[0] ?? 0) - width / 2 + 'px';
  menu_selection.style.top = rect.top + (hung[1] ?? 0) - height + 'px';
}

// Open menu beside pointer, and remember where that is from object it is about.
function positionSelectionMenuAt(position_local: PointLocal) {
  const inset = nimInsetMenuPointer();
  const corner = { x: position_local.x + inset, y: position_local.y + inset };
  const anchor = anchorOfSelectionMenu();
  offset_menu_selection = anchor ? { x: corner.x - anchor.x, y: corner.y - anchor.y } : null;
  placeSelectionMenu(corner);
}

function updateSelectionMenuPosition() {
  // Keep menu with most-recently-selected handle every frame it's open: at offset pointer.
  //   left it, or above object where no pointer opened it. Most recent rather than
  //   average across all selected, which would jump around as membership changes.
  if (!menu_selection.classList.contains('show') || handles_selection.length === 0) return;
  const anchor = anchorOfSelectionMenu();
  if (anchor === null) return; // Off-screen -- leave menu at its last valid spot.
  if (offset_menu_selection !== null) {
    placeSelectionMenu({
      x: anchor.x + offset_menu_selection.x, y: anchor.y + offset_menu_selection.y,
    });
  } else {
    hangSelectionMenu(anchor);
  }
}

menu_selection_apply.addEventListener('click', () => {
  // Serve both roles with one button: first press opens picker, second commits.
  //   Picker animates open to this same button's own right; button itself never moves
  //   or relabels.
  //   Second press commits with whatever operation is currently selected, instead of
  //   separate "go" button appearing once picker opens.
  if (!menu_selection_reveal.classList.contains('open')) {
    openSelectionMenuOperation();
    return;
  }
  const n = handles_selection.length;
  if (n !== 1 && n !== 2) return; // Guard only -- apply is hidden for 0/3+ anyway.
  if (nimSceneCount() >= nimSceneCapacity()) {
    toast(nimWording(Wording.NoteSceneFull));
    return;
  }
  const first = handles_selection[0];
  const second = n === 2 ? handles_selection[1] : first; // Unary ignores second operand.
  if (first === undefined || second === undefined) return;
  const result = nimApplyOperation(
    parseInt(menu_selection_select.value, 10), first, second, now());
  toast(result.message);
  adoptConstructionSelection();
});
menu_selection_edit.addEventListener('click', () => {
  // Offer edit here, since reaching object's editor otherwise means hunting its row.
  //   Even with that object already picked and its own menu on screen.
  if (handles_selection.length !== 1) return; // Guard only -- hidden for 0 and 2+ anyway.
  openPanelTo(handles_selection[0] ?? null);
  hideSelectionMenu(); // Panel owns interaction now; pick itself stays.
});

menu_selection_back.addEventListener('click', closeSelectionMenuOperation);

menu_selection_hide.addEventListener('click', () => {
  // Whichever way button reads is what it does, so objects it hid can be brought.
  //   back from same place -- `nimSelectionAllHidden` owns what "hidden" means for
  //   whole selection, way row button reads `nimObjectVisible` for one object.
  const show = nimSelectionAllHidden();
  nimSetSelectionVisible(show); // One step of undo for whole selection, as desktop takes.
  toast(nimVisibilityMessage(handles_selection.length, show));
  relabelSelectionMenu();
  refreshObjectsUI(); // Selection itself is kept -- hiding doesn't invalidate handle.
});

menu_selection_delete.addEventListener('click', () => {
  const n = handles_selection.length;
  // Session against one of these has nothing left to commit to, as desktop's menu holds.
  if (handles_selection.some((handle) => isEditing(handle))) endEditSession();
  nimRemoveSelection(); // One step of undo for whole selection, as desktop takes.
  toast(nimDeletedMessage(n));
  clearSelection();
  refreshObjectsUI();
});

menu_selection_close.addEventListener('click', clearSelection);

document.addEventListener('pointerdown', (e) => {
  // **Picks and their menu are dismissed by press on view alone**, as on desktop.
  //   View's own release decides it, in `handleTap` and `endMouseDrag`. Everything else page
  //   shows is control, and reader who opens help or saves still wants what they picked.
  // **Help is not dismissed by tap outside it**, unlike two popovers either side.
  //   of this. It is opened to be read *while* doing thing it describes -- that is
  //   whole reason it is cut by way of working rather than by kind of control -- and
  //   first touch of that thing used to close it, including touch on canvas. It goes
  //   when reader says so: its own close button, `?` that opened it, or escape.
  // Top menu: same shape of guard, its own state/target -- tap landing outside.
  //   popover and outside its own trigger button closes it.
  if (menu_top.classList.contains('show') && !menu_top.contains(e.target as Node | null)
      && e.target !== button_menu
      && !button_menu.contains(e.target as Node | null)) {
    menu_top.classList.remove('show');
    button_menu.classList.remove('on');
  }
});
